from fastapi import APIRouter

from app.database.modules.users.customer.router import router as customer_auth_router

router = APIRouter(prefix="/api/v1")
router.include_router(customer_auth_router)
