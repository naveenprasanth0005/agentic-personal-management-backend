from pydantic import BaseModel, EmailStr


class SignUpResquest(BaseModel):
    name: str
    email: EmailStr
    password: str


class SignUpResponse(BaseModel):
    id: int
    message: str = "Account created successfull"


class LoginRequest(BaseModel):
    email: EmailStr
    password: str


class LoginResponse(BaseModel):
    access_token: str
    token_type: str = "bearer"
    expires_in: int
    message: str = "Login sucessfull"
