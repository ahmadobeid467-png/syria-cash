from fastapi import APIRouter, Depends
from pydantic import BaseModel, Field
from sqlalchemy.orm import Session
from ..deps import get_db, current_user
from ..models import SupportTicket, User

router = APIRouter(prefix="/api/support", tags=["support"])

class TicketIn(BaseModel):
    type: str = Field(pattern="^(inquiry|complaint)$")
    subject: str = Field(min_length=2, max_length=160)
    body: str = Field(min_length=4)

@router.post("")
def create(body: TicketIn, user: User = Depends(current_user), db: Session = Depends(get_db)):
    t = SupportTicket(user_id=user.id, type=body.type,
                      subject=body.subject, body=body.body)
    db.add(t); db.commit()
    return {"ok": True, "id": t.id}

@router.get("/mine")
def mine(user: User = Depends(current_user), db: Session = Depends(get_db)):
    rows = db.query(SupportTicket).filter(SupportTicket.user_id == user.id).all()
    return [{"id": t.id, "type": t.type, "subject": t.subject,
             "status": t.status, "created_at": t.created_at.isoformat()} for t in rows]
