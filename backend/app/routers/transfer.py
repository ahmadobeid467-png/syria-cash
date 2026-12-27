from decimal import Decimal, ROUND_HALF_UP
from datetime import datetime
from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy import select
from sqlalchemy.orm import Session
from ..deps import get_db, current_user
from ..models import (User, Wallet, Transaction, LedgerEntry, AuditLog,
                      TxType, TxStatus, LedgerDirection, Notification)
from ..schemas import TransferIn
from ..security import verify_pin, gen_ref_number
from ..config import settings

router = APIRouter(prefix="/api/transfer", tags=["transfer"])

def _fee(amount: Decimal) -> Decimal:
    if settings.transfer_fee_pct <= 0: return Decimal("0.00")
    f = (amount * Decimal(str(settings.transfer_fee_pct)) / Decimal("100")).quantize(
        Decimal("0.01"), ROUND_HALF_UP)
    return max(f, Decimal(str(settings.transfer_fee_min)))

@router.post("")
def do_transfer(body: TransferIn, user: User = Depends(current_user), db: Session = Depends(get_db)):
    existing = db.scalar(select(Transaction).where(Transaction.idempotency_key == body.idempotency_key))
    if existing:
        return {"ok": True, "ref": existing.ref_number, "status": existing.status.value,
                "idempotent_replay": True, "tx_id": existing.id}
    if not user.pin_hash or not verify_pin(body.pin, user.pin_hash):
        raise HTTPException(403, "invalid pin")

    target = body.to.strip()
    tu = db.scalar(select(User).where(User.phone == target)) \
         or db.scalar(select(User).where(User.wallet_number == target))
    if not tu: raise HTTPException(404, "recipient not found")
    if tu.id == user.id: raise HTTPException(400, "cannot transfer to self")
    if body.to_name and body.to_name.strip() != tu.full_name:
        raise HTTPException(409, "recipient_mismatch: الاسم غير مطابق — تحقق قبل التحويل")

    src = db.scalar(select(Wallet).where(Wallet.user_id == user.id))
    dst = db.scalar(select(Wallet).where(Wallet.user_id == tu.id))
    if not src or not dst: raise HTTPException(400, "wallet missing")

    ids = sorted([src.id, dst.id])
    locked = {w.id: w for w in db.scalars(select(Wallet).where(Wallet.id.in_(ids))
                                          ).all()}
    src, dst = locked[src.id], locked[dst.id]

    fee = _fee(body.amount)
    total_debit = body.amount + fee
    if src.balance < total_debit: raise HTTPException(400, "insufficient balance")

    tx = Transaction(ref_number=gen_ref_number(), type=TxType.transfer,
                     status=TxStatus.completed,
                     from_wallet_id=src.id, to_wallet_id=dst.id,
                     amount=body.amount, fee=fee, description=body.description,
                     idempotency_key=body.idempotency_key, pin_verified=True,
                     completed_at=datetime.utcnow())
    db.add(tx); db.flush()
    src.balance -= total_debit; dst.balance += body.amount
    db.add(LedgerEntry(wallet_id=src.id, tx_id=tx.id, direction=LedgerDirection.debit,
                       amount=total_debit, balance_after=src.balance,
                       description=f"transfer to {tu.wallet_number}"))
    db.add(LedgerEntry(wallet_id=dst.id, tx_id=tx.id, direction=LedgerDirection.credit,
                       amount=body.amount, balance_after=dst.balance,
                       description=f"transfer from {user.wallet_number}"))
    db.add(Notification(user_id=user.id, type="transfer_sent",
                        title="تم إرسال حوالة",
                        body=f"{body.amount} SYP إلى {tu.full_name} — {tx.ref_number}"))
    db.add(Notification(user_id=tu.id, type="transfer_received",
                        title="استلمت حوالة",
                        body=f"{body.amount} SYP من {user.full_name} — {tx.ref_number}"))
    db.add(AuditLog(actor_id=user.id, actor_role="user", action="transfer",
                    target_type="transaction", target_id=tx.id,
                    meta={"amount": str(body.amount), "fee": str(fee)}))
    db.commit()
    return {"ok": True, "ref": tx.ref_number, "tx_id": tx.id, "status": "completed",
            "amount": str(body.amount), "fee": str(fee),
            "from_balance_after": str(src.balance), "to_wallet": dst.wallet_number}
