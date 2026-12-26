from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy import select, func, desc
from sqlalchemy.orm import Session
from ..deps import get_db, require_roles
from ..models import (User, Wallet, Transaction, AuditLog, SupportTicket,
                      UserRole, UserStatus)

router = APIRouter(prefix="/api/admin", tags=["admin"])

@router.get("/stats")
def stats(_: User = Depends(require_roles(UserRole.admin, UserRole.support)),
          db: Session = Depends(get_db)):
    return {
        "users": db.scalar(select(func.count(User.id))),
        "wallets": db.scalar(select(func.count(Wallet.id))),
        "transactions": db.scalar(select(func.count(Transaction.id))),
        "total_volume": str(db.scalar(select(func.coalesce(func.sum(Transaction.amount), 0)))),
        "pending_users": db.scalar(select(func.count(User.id)).where(User.status == UserStatus.pending)),
    }

@router.get("/users")
def list_users(q: str = "", limit: int = 100,
               _: User = Depends(require_roles(UserRole.admin, UserRole.support)),
               db: Session = Depends(get_db)):
    stmt = select(User).order_by(desc(User.created_at)).limit(limit)
    if q: stmt = stmt.where(User.phone.contains(q) | User.full_name.contains(q))
    return [{"id": u.id, "phone": u.phone, "full_name": u.full_name,
             "wallet_number": u.wallet_number, "status": u.status.value,
             "role": u.role.value, "created_at": u.created_at.isoformat()}
            for u in db.scalars(stmt).all()]

@router.post("/users/{uid}/approve")
def approve_user(uid: str, admin: User = Depends(require_roles(UserRole.admin)),
                 db: Session = Depends(get_db)):
    u = db.get(User, uid)
    if not u: raise HTTPException(404, "not found")
    u.status = UserStatus.active
    db.add(AuditLog(actor_id=admin.id, actor_role="admin", action="user_approve",
                    target_type="user", target_id=uid)); db.commit()
    return {"ok": True}

@router.post("/users/{uid}/suspend")
def suspend_user(uid: str, admin: User = Depends(require_roles(UserRole.admin)),
                 db: Session = Depends(get_db)):
    u = db.get(User, uid)
    if not u: raise HTTPException(404, "not found")
    u.status = UserStatus.suspended
    db.add(AuditLog(actor_id=admin.id, actor_role="admin", action="user_suspend",
                    target_type="user", target_id=uid)); db.commit()
    return {"ok": True}

@router.get("/transactions")
def list_tx(limit: int = 200, _: User = Depends(require_roles(UserRole.admin, UserRole.support)),
            db: Session = Depends(get_db)):
    rows = db.scalars(select(Transaction).order_by(desc(Transaction.created_at)).limit(limit)).all()
    return [{"id": t.id, "ref": t.ref_number, "type": t.type.value, "status": t.status.value,
             "amount": str(t.amount), "fee": str(t.fee),
             "from": t.from_wallet_id, "to": t.to_wallet_id,
             "created_at": t.created_at.isoformat()} for t in rows]

@router.get("/audit")
def audit(limit: int = 200, _: User = Depends(require_roles(UserRole.admin)),
          db: Session = Depends(get_db)):
    rows = db.scalars(select(AuditLog).order_by(desc(AuditLog.created_at)).limit(limit)).all()
    return [{"id": a.id, "actor": a.actor_id, "role": a.actor_role, "action": a.action,
             "target": f"{a.target_type}:{a.target_id}" if a.target_type else None,
             "meta": a.meta, "ip": a.ip, "created_at": a.created_at.isoformat()} for a in rows]

@router.get("/tickets")
def tickets(_: User = Depends(require_roles(UserRole.admin, UserRole.support)),
            db: Session = Depends(get_db)):
    rows = db.scalars(select(SupportTicket).order_by(desc(SupportTicket.created_at)).limit(200)).all()
    return [{"id": t.id, "user_id": t.user_id, "type": t.type,
             "subject": t.subject, "body": t.body, "status": t.status,
             "created_at": t.created_at.isoformat()} for t in rows]
