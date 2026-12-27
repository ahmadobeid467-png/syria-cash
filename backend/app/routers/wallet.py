from decimal import Decimal
from datetime import datetime
from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy import select, desc
from sqlalchemy.orm import Session
from ..deps import get_db, current_user
from ..security import gen_ref_number
from ..config import settings
from ..models import (User, Wallet, LedgerEntry, Transaction, Notification,
                      TxType, TxStatus, LedgerDirection)

router = APIRouter(prefix="/api/wallet", tags=["wallet"])

@router.get("/me")
def me(user: User = Depends(current_user), db: Session = Depends(get_db)):
    w = db.scalar(select(Wallet).where(Wallet.user_id == user.id))
    return {"wallet_number": w.wallet_number, "balance": str(w.balance), "currency": w.currency}

@router.get("/ledger")
def ledger(limit: int = 50, user: User = Depends(current_user), db: Session = Depends(get_db)):
    w = db.scalar(select(Wallet).where(Wallet.user_id == user.id))
    rows = db.scalars(select(LedgerEntry).where(LedgerEntry.wallet_id == w.id)
                      .order_by(desc(LedgerEntry.created_at)).limit(min(limit, 200))).all()
    return [{"id": e.id, "direction": e.direction.value, "amount": str(e.amount),
             "balance_after": str(e.balance_after), "description": e.description,
             "tx_id": e.tx_id, "created_at": e.created_at.isoformat()} for e in rows]

@router.get("/transactions")
def transactions(limit: int = 50, user: User = Depends(current_user), db: Session = Depends(get_db)):
    w = db.scalar(select(Wallet).where(Wallet.user_id == user.id))
    rows = db.scalars(select(Transaction).where(
        (Transaction.from_wallet_id == w.id) | (Transaction.to_wallet_id == w.id))
        .order_by(desc(Transaction.created_at)).limit(min(limit, 200))).all()
    return [{"id": t.id, "ref": t.ref_number, "type": t.type.value, "status": t.status.value,
             "amount": str(t.amount), "fee": str(t.fee),
             "direction": "out" if t.from_wallet_id == w.id else "in",
             "description": t.description, "created_at": t.created_at.isoformat(),
             "completed_at": t.completed_at.isoformat() if t.completed_at else None} for t in rows]

@router.get("/notifications")
def notifications(user: User = Depends(current_user), db: Session = Depends(get_db)):
    rows = db.scalars(select(Notification).where(Notification.user_id == user.id)
                      .order_by(desc(Notification.created_at)).limit(100)).all()
    return [{"id": n.id, "type": n.type, "title": n.title, "body": n.body,
             "read": n.read_at is not None, "created_at": n.created_at.isoformat()} for n in rows]


def _mask_phone(phone: str) -> str:
    if len(phone) < 8:
        return phone
    return phone[:6] + '****' + phone[-3:]

@router.get("/resolve")
def resolve(q: str, user: User = Depends(current_user), db: Session = Depends(get_db)):
    q = (q or "").strip()
    if not q:
        raise HTTPException(400, "empty")
    target = db.scalar(select(User).where(User.phone == q)) \
             or db.scalar(select(User).where(User.wallet_number == q))
    if not target:
        raise HTTPException(404, "المستلم غير موجود")
    if target.id == user.id:
        raise HTTPException(400, "لا يمكن التحويل إلى نفسك")
    return {
        "wallet_number": target.wallet_number,
        "full_name": target.full_name,
        "phone_masked": _mask_phone(target.phone),
    }


@router.post("/demo-deposit")
def demo_deposit(body: dict, user: User = Depends(current_user), db: Session = Depends(get_db)):
    max_amt = float(getattr(settings, "demo_deposit_max", 0) or 0)
    if max_amt <= 0:
        raise HTTPException(403, "demo deposit disabled")
    try:
        amt = Decimal(str(body.get("amount", 0))).quantize(Decimal("0.01"))
    except Exception:
        raise HTTPException(400, "invalid amount")
    if amt <= 0 or float(amt) > max_amt:
        raise HTTPException(400, f"amount must be 0 < x <= {max_amt}")
    w = db.scalar(select(Wallet).where(Wallet.user_id == user.id))
    if not w:
        raise HTTPException(400, "wallet missing")
    w.balance = w.balance + amt
    tx = Transaction(ref_number=gen_ref_number(), type=TxType.deposit,
                     status=TxStatus.completed, to_wallet_id=w.id,
                     amount=amt, fee=Decimal("0.00"),
                     description="demo deposit",
                     completed_at=datetime.utcnow())
    db.add(tx); db.flush()
    db.add(LedgerEntry(wallet_id=w.id, tx_id=tx.id,
                       direction=LedgerDirection.credit, amount=amt,
                       balance_after=w.balance, description="demo deposit"))
    db.commit()
    return {"ok": True, "balance": str(w.balance), "ref": tx.ref_number}
