from datetime import datetime, timedelta
from fastapi import APIRouter, Depends, HTTPException, Request
from sqlalchemy import select
from sqlalchemy.orm import Session
from ..deps import get_db, current_user, client_ip
from ..models import (User, Wallet, OTPCode, RefreshToken, AuditLog,
                      UserStatus, UserRole)
from ..schemas import (RegisterIn, VerifyOTPIn, SetPinIn, LoginIn,
                       RefreshIn, ChangePinIn, ChangePasswordIn)
from ..security import (hash_password, verify_password, hash_pin, verify_pin,
                        make_access, make_refresh, decode_token,
                        gen_wallet_number, gen_otp)

router = APIRouter(prefix="/api/auth", tags=["auth"])

def _audit(db, actor_id, action, ip="", meta=None):
    db.add(AuditLog(actor_id=actor_id, actor_role="user", action=action, ip=ip, meta=meta or {}))

@router.post("/register")
def register(body: RegisterIn, request: Request, db: Session = Depends(get_db)):
    if db.scalar(select(User).where(User.phone == body.phone)):
        raise HTTPException(409, "phone already registered")
    user = User(phone=body.phone, full_name=body.full_name,
                password_hash=hash_password(body.password),
                wallet_number=gen_wallet_number(),
                role=UserRole.user, status=UserStatus.pending)
    db.add(user); db.flush()
    db.add(Wallet(user_id=user.id, wallet_number=user.wallet_number))
    code = gen_otp()
    db.add(OTPCode(phone=user.phone, code_hash=hash_password(code),
                   purpose="register", expires_at=datetime.utcnow() + timedelta(minutes=5)))
    _audit(db, user.id, "register", client_ip(request))
    db.commit()
    return {"ok": True, "otp_demo": code}

@router.post("/verify-otp")
def verify_otp(body: VerifyOTPIn, db: Session = Depends(get_db)):
    otp = db.scalar(select(OTPCode).where(OTPCode.phone == body.phone,
                                          OTPCode.used_at.is_(None))
                    .order_by(OTPCode.expires_at.desc()))
    if not otp or otp.expires_at < datetime.utcnow(): raise HTTPException(400, "otp expired")
    if otp.attempts >= 5: raise HTTPException(429, "too many attempts")
    otp.attempts += 1
    if not verify_password(body.code, otp.code_hash):
        db.commit(); raise HTTPException(400, "wrong code")
    otp.used_at = datetime.utcnow()
    user = db.scalar(select(User).where(User.phone == body.phone))
    pin_code = None
    if user:
        user.phone_verified = True
        pin_code = gen_otp()
        db.add(OTPCode(phone=user.phone, code_hash=hash_password(pin_code),
                       purpose="set_pin", expires_at=datetime.utcnow() + timedelta(minutes=5)))
    db.commit()
    return {"ok": True, "pin_demo": pin_code}

@router.post("/set-pin")
def set_pin(body: SetPinIn, db: Session = Depends(get_db)):
    otp = db.scalar(select(OTPCode).where(OTPCode.phone == body.phone,
                                          OTPCode.purpose == "set_pin",
                                          OTPCode.used_at.is_(None))
                    .order_by(OTPCode.expires_at.desc()))
    if not otp or otp.expires_at < datetime.utcnow(): raise HTTPException(400, "code expired")
    if not verify_password(body.code, otp.code_hash): raise HTTPException(400, "wrong code")
    user = db.scalar(select(User).where(User.phone == body.phone))
    if not user: raise HTTPException(404, "user not found")
    user.pin_hash = hash_pin(body.pin); user.status = UserStatus.active
    otp.used_at = datetime.utcnow(); db.commit()
    return {"ok": True}

@router.post("/login")
def login(body: LoginIn, request: Request, db: Session = Depends(get_db)):
    user = db.scalar(select(User).where(User.phone == body.phone))
    if not user or not verify_password(body.password, user.password_hash):
        raise HTTPException(401, "invalid credentials")
    if user.status != UserStatus.active: raise HTTPException(403, "account not active")
    access = make_access(user.id, user.role.value)
    refresh, jti, exp = make_refresh(user.id)
    db.add(RefreshToken(user_id=user.id, jti=jti, expires_at=exp))
    _audit(db, user.id, "login", client_ip(request)); db.commit()
    return {"access": access, "refresh": refresh, "user": {
        "id": user.id, "phone": user.phone, "full_name": user.full_name,
        "wallet_number": user.wallet_number, "role": user.role.value}}

@router.post("/refresh")
def refresh(body: RefreshIn, db: Session = Depends(get_db)):
    payload = decode_token(body.refresh_token)
    if not payload or payload.get("typ") != "refresh":
        raise HTTPException(401, "invalid refresh")
    rt = db.scalar(select(RefreshToken).where(RefreshToken.jti == payload["jti"]))
    if not rt or rt.revoked or rt.expires_at < datetime.utcnow():
        raise HTTPException(401, "refresh revoked")
    rt.revoked = True
    user = db.get(User, rt.user_id)
    if not user: raise HTTPException(401, "user gone")
    access = make_access(user.id, user.role.value)
    new_refresh, jti, exp = make_refresh(user.id)
    db.add(RefreshToken(user_id=user.id, jti=jti, expires_at=exp))
    db.commit()
    return {"access": access, "refresh": new_refresh}

@router.post("/logout")
def logout(body: RefreshIn, db: Session = Depends(get_db)):
    payload = decode_token(body.refresh_token)
    if payload:
        rt = db.scalar(select(RefreshToken).where(RefreshToken.jti == payload.get("jti")))
        if rt: rt.revoked = True
        db.commit()
    return {"ok": True}

@router.post("/pin/change")
def change_pin(body: ChangePinIn, user: User = Depends(current_user), db: Session = Depends(get_db)):
    if not user.pin_hash or not verify_pin(body.current_pin, user.pin_hash):
        raise HTTPException(400, "current pin wrong")
    user.pin_hash = hash_pin(body.new_pin); db.commit()
    return {"ok": True}

@router.post("/password/change")
def change_password(body: ChangePasswordIn, user: User = Depends(current_user), db: Session = Depends(get_db)):
    if not verify_password(body.current_password, user.password_hash):
        raise HTTPException(400, "current password wrong")
    user.password_hash = hash_password(body.new_password); db.commit()
    return {"ok": True}
