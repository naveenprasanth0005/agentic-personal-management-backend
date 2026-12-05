from fastapi import HTTPException, status
from sqlalchemy import select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from app.core.security import hash_password
from app.database.exceptions.users_exceptions import UserAlreadyExistsException
from app.database.models.users import User
from app.database.modules.users.customer.schema import SignUpResquest


def create_user(db: Session, user_data: SignUpResquest) -> int:
    existing_user = db.scalar(select(User).where(User.email == str(user_data.email)))
    if existing_user:
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail=f"User with email {user_data.email} already exists",
        )
    hashed_password = hash_password(user_data.password)

    new_user = User(
        name=user_data.name,
        email=str(user_data.email),
        password_hash=hashed_password,
    )
    try:
        db.add(new_user)
        db.commit()
        db.refresh(new_user)
        return new_user.id
    except HTTPException:
        raise

    except IntegrityError as exc:
        db.rollback()
        raise UserAlreadyExistsException(user_data.email) from exc
