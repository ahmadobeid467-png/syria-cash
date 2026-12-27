import re
from decimal import Decimal
from pydantic import BaseModel, Field, field_validator

_PHONE_RE = re.compile(r"^\+?963\d{9}$")

class RegisterIn(BaseModel):
    phone: str
    full_name: str = Field(min_length=2, max_length=120)
    password: str = Field(min_length=8, max_length=72)
    @field_validator("phone")
    @classmethod
    def _p(cls, v):
        v = v.strip().replace(" ", "")
        if not _PHONE_RE.match(v): raise ValueError("phone must be +963XXXXXXXXX")
        return v

class VerifyOTPIn(BaseModel):
    phone: str; code: str = Field(min_length=6, max_length=6)

class SetPinIn(BaseModel):
    phone: str; pin: str = Field(min_length=4, max_length=6); code: str = Field(min_length=6, max_length=6)

class LoginIn(BaseModel):
    phone: str; password: str

class RefreshIn(BaseModel):
    refresh_token: str

class TransferIn(BaseModel):
    idempotency_key: str = Field(min_length=8, max_length=64)
    to: str
    amount: Decimal = Field(gt=Decimal("0"))
    description: str | None = Field(default=None, max_length=200)
    pin: str = Field(min_length=4, max_length=6)
    to_name: str | None = Field(default=None, max_length=120)

class ChangePinIn(BaseModel):
    current_pin: str; new_pin: str = Field(min_length=4, max_length=6)

class ChangePasswordIn(BaseModel):
    current_password: str; new_password: str = Field(min_length=8, max_length=72)
