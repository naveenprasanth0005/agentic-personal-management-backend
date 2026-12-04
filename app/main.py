from fastapi import FastAPI

app = FastAPI(
    title="Agentic Personal Management API",
    description="Backend API for Agentic Personal Management",
    version="0.1.0",
)


@app.get("/")
def root() -> dict[str, str]:
    return {"message": "Backend is running"}


@app.get("/health")
def health_check() -> dict[str, str]:
    return {"status": "healthy"}
