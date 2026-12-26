import secrets, uuid
from datetime import datetime, timedelta, timezone
from passlib.context import CryptContext
from jose import jwt, JWTError
from .config import settings

pwd_ctx = CryptContext(schemes=["bcrypt"], deprecated="auto", bcrypt__rounds=12)
pin_ctx = CryptContext(schemes=["bcrypt"], deprecated="auto", bcrypt__rounds=settings.pin_bcrypt_rounds)

def hash_password(p: str) -> str: return pwd_ctx.hash(p)
def verify_password(p: str, h: str) -> bool:
    try: return pwd_ctx.verify(p, h)
    except Exception: return False

def hash_pin(p: str) -> str: return pin_ctx.hash(p)
def verify_pin(p: str, h: str) -> bool:
    try: return pin_ctx.verify(p, h)
    except Exception: return False

def make_access(user_id: str, role: str) -> str:
    now = datetime.now(timezone.utc)
    payload = {"sub": user_id, "role": role, "typ": "access",
               "iat": int(now.timestamp()),
               "exp": int((now + timedelta(minutes=settings.access_token_minutes)).timestamp())}
    return jwt.encode(payload, settings.jwt_secret, algorithm=settings.algorithm)

def make_refresh(user_id: str) -> tuple[str, str, datetime]:
    jti = uuid.uuid4().hex
    exp = datetime.now(timezone.utc) + timedelta(days=settings.refresh_token_days)
    token = jwt.encode({"sub": user_id, "typ": "refresh", "jti": jti,
                        "exp": int(exp.timestamp())},
                       settings.jwt_secret, algorithm=settings.algorithm)
    return token, jti, exp.replace(tzinfo=None)

def decode_token(token: str) -> dict | None:
    try: return jwt.decode(token, settings.jwt_secret, algorithms=[settings.algorithm])
    except JWTError: return None

def gen_wallet_number() -> str:
    return "SY" + "".join(str(secrets.randbelow(10)) for _ in range(12))

def gen_ref_number() -> str:
    return datetime.utcnow().strftime("T%y%m%d") + secrets.token_hex(3).upper()

def gen_otp() -> str:
    return f"{secrets.randbelow(1000000):06d}"
