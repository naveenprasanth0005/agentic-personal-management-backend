
from contextlib import asynccontextmanager

from fastapi import FastAPI

from app.core.config import settings
from app.core.database import engine


@asynccontextmanager
async def lifespan(app: FastAPI):
    # Startup
    print("Starting application...")

    try:
        with engine.connect() as connection:
            print("Database connected successfully!")
    except Exception as exc:
        print(f"Database connection failed: {exc}")
        raise

    yield

    # Shutdown
    engine.dispose()
    print("Database connection pool closed.")


app = FastAPI(
    title=settings.APP_NAME,
    version=settings.APP_VERSION,
    debug=settings.DEBUG,
    lifespan=lifespan,
)


@app.get("/")
def root():
    return {
        "message": "Personal Life Management API is running",
        "version": settings.APP_VERSION,
    }


@app.get("/health")
def health():
    return {"status": "healthy"}
