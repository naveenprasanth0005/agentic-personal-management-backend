# Agentic Personal Management Backend

Backend API for the Agentic Personal Management application.

## Requirements

- Python 3.12
- uv

## Install dependencies

```powershell
uv sync --all-groups
```

## Run backend

```powershell
uv run uvicorn app.main:app --reload
```

## API documentation

- Swagger UI: http://127.0.0.1:8000/docs
- ReDoc: http://127.0.0.1:8000/redoc

## Run tests

```powershell
uv run pytest
```

## Code quality

```powershell
uv run ruff check .
uv run ruff format --check .
uv run mypy app
```
