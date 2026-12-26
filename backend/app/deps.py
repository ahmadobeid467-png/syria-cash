from fastapi import Depends, Header, HTTPException, Request
from sqlalchemy.orm import Session
from .db import SessionLocal
from .security import decode_token
from .models import User, UserRole

def get_db():
    db = SessionLocal()
    try: yield db
    finally: db.close()

def _extract_token(auth: str | None) -> str:
    if not auth or not auth.startswith("Bearer "): raise HTTPException(401, "missing bearer")
    return auth.split(" ", 1)[1]

def current_user(authorization: str | None = Header(default=None),
                 db: Session = Depends(get_db)) -> User:
    payload = decode_token(_extract_token(authorization))
    if not payload or payload.get("typ") != "access": raise HTTPException(401, "invalid token")
    user = db.get(User, payload["sub"])
    if not user or user.status.value == "suspended": raise HTTPException(401, "user inactive")
    return user

def require_roles(*roles: UserRole):
    def _wrap(user: User = Depends(current_user)) -> User:
        if user.role not in roles: raise HTTPException(403, "forbidden")
        return user
    return _wrap

def client_ip(request: Request) -> str:
    xff = request.headers.get("x-forwarded-for")
    if xff: return xff.split(",")[0].strip()
    return request.client.host if request.client else ""
