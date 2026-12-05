from contextlib import asynccontextmanager

from fastapi import FastAPI

from app.api.v1.router import router as api_router
from app.core.base import Base
from app.core.config import settings
from app.core.database import engine


@asynccontextmanager
async def lifespan(app: FastAPI):
    print("Starting application...")

    try:
        Base.metadata.create_all(bind=engine)
        print("Database connected and tables created successfully!")
    except Exception as exc:
        print(f"Database initialization failed: {exc}")
        raise

    yield

    engine.dispose()
    print("Database connection pool closed.")


app = FastAPI(
    title=settings.APP_NAME,
    version=settings.APP_VERSION,
    debug=settings.DEBUG,
    lifespan=lifespan,
)

app.include_router(api_router)


@app.get("/")
def root():
    return {
        "message": "Personal Life Management API is running",
        "version": settings.APP_VERSION,
    }


@app.get("/health")
def health():
    return {"status": "healthy"}
