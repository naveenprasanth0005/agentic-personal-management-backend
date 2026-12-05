from typing import Annotated

from fastapi import APIRouter, Depends, status
from sqlalchemy.orm import Session

from app.core.database import get_db
from app.database.modules.users.customer.schema import SignUpResponse, SignUpResquest
from app.database.modules.users.customer.service import create_user

router = APIRouter(
    prefix="/auth",
    tags=["Authentication"],
)


@router.post(
    "/signup",
    response_model=SignUpResponse,
    status_code=status.HTTP_201_CREATED,
)
def signup(
    user_data: SignUpResquest,
    db: Annotated[Session, Depends(get_db)],
):
    user_id = create_user(db, user_data)

    return SignUpResponse(id=user_id)
