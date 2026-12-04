
$ErrorActionPreference = "Stop"

Write-Host ""
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "       BACKEND SETUP STARTED"
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

# --------------------------------------------------
# 1. Resolve paths
# --------------------------------------------------

$BackendPath = (Resolve-Path $PSScriptRoot).Path

$RepoRoot = (git -C $BackendPath rev-parse --show-toplevel 2>$null)

if ($LASTEXITCODE -ne 0 -or -not $RepoRoot) {
    throw "Git repository not found. Initialize Git first."
}

$RepoRoot = $RepoRoot.Trim()
$ResolvedRoot = [System.IO.Path]::GetFullPath($RepoRoot).TrimEnd('\')
$ResolvedBackend = [System.IO.Path]::GetFullPath($BackendPath).TrimEnd('\')

if ($ResolvedBackend.Equals($ResolvedRoot, [System.StringComparison]::OrdinalIgnoreCase)) {
    $ProjectPath = "."
}
elseif ($ResolvedBackend.StartsWith(
    $ResolvedRoot + "\",
    [System.StringComparison]::OrdinalIgnoreCase
)) {
    $ProjectPath = $ResolvedBackend.Substring($ResolvedRoot.Length).TrimStart('\').Replace('\', '/')
}
else {
    throw "Backend directory must be inside the Git repository."
}

Write-Host "Repository root: $ResolvedRoot"
Write-Host "Backend path:    $ResolvedBackend"
Write-Host "Project path:    $ProjectPath"
Write-Host ""

# --------------------------------------------------
# 2. Locate or install uv
# --------------------------------------------------

$UvCommand = Get-Command uv -ErrorAction SilentlyContinue

if ($UvCommand) {
    $UvExecutable = $UvCommand.Source
}
else {
    Write-Host "Installing uv..." -ForegroundColor Yellow

    Invoke-RestMethod https://astral.sh/uv/install.ps1 | Invoke-Expression

    $UvCandidates = @(
        (Join-Path $env:USERPROFILE ".local\bin\uv.exe"),
        (Join-Path $env:USERPROFILE ".cargo\bin\uv.exe")
    )

    $UvExecutable = $UvCandidates |
        Where-Object { Test-Path $_ } |
        Select-Object -First 1

    if (-not $UvExecutable) {
        $UvCommand = Get-Command uv -ErrorAction SilentlyContinue

        if ($UvCommand) {
            $UvExecutable = $UvCommand.Source
        }
        else {
            throw "uv installation failed. Could not locate uv.exe."
        }
    }
}

$UvDirectory = Split-Path $UvExecutable -Parent

if ($env:PATH -notlike "*$UvDirectory*") {
    $env:PATH = "$UvDirectory;$env:PATH"
}

Write-Host "uv: $UvExecutable" -ForegroundColor Green

# --------------------------------------------------
# 3. Create project directories
# --------------------------------------------------

$Directories = @(
    "app",
    "app\api",
    "app\core",
    "app\models",
    "app\schemas",
    "app\services",
    "tests"
)

foreach ($Directory in $Directories) {
    $Path = Join-Path $BackendPath $Directory

    New-Item -ItemType Directory -Path $Path -Force | Out-Null
}

# --------------------------------------------------
# 4. Create pyproject.toml
# --------------------------------------------------

$PyProjectPath = Join-Path $BackendPath "pyproject.toml"

if (-not (Test-Path $PyProjectPath)) {

    $PyProject = @'
[project]
name = "agentic-personal-management-backend"
version = "0.1.0"
description = "Backend API for Agentic Personal Management"
readme = "README.md"
requires-python = ">=3.12"
dependencies = [
    "fastapi>=0.115",
    "uvicorn[standard]>=0.34",
    "pydantic-settings>=2.7"
]

[dependency-groups]
dev = [
    "ruff>=0.11",
    "mypy>=1.15",
    "pytest>=8.3",
    "httpx>=0.28",
    "pre-commit>=4.2",
    "bandit>=1.8",
    "pip-audit>=2.8"
]

[tool.ruff]
line-length = 100
target-version = "py312"

[tool.ruff.lint]
select = ["E", "F", "I", "B", "UP"]

[tool.ruff.format]
quote-style = "double"

[tool.pytest.ini_options]
testpaths = ["tests"]
pythonpath = ["."]
addopts = "-ra"

[tool.mypy]
python_version = "3.12"
warn_return_any = true
warn_unused_configs = true
check_untyped_defs = true
disallow_untyped_defs = true
ignore_missing_imports = true

[tool.bandit]
exclude_dirs = ["tests"]
'@

    [System.IO.File]::WriteAllText(
        $PyProjectPath,
        $PyProject,
        [System.Text.UTF8Encoding]::new($false)
    )
}

# Normalize an existing pyproject.toml as UTF-8 without a BOM.
# This also fixes files created earlier by Windows PowerShell Set-Content -Encoding UTF8.
$PyProjectContent = [System.IO.File]::ReadAllText($PyProjectPath)
[System.IO.File]::WriteAllText(
    $PyProjectPath,
    $PyProjectContent,
    [System.Text.UTF8Encoding]::new($false)
)

# --------------------------------------------------
# 5. Create Python version file
# --------------------------------------------------

Set-Content `
    -Path (Join-Path $BackendPath ".python-version") `
    -Value "3.12" `
    -Encoding ASCII

# --------------------------------------------------
# 6. Create .gitignore
# --------------------------------------------------

$GitIgnorePath = Join-Path $BackendPath ".gitignore"

if (-not (Test-Path $GitIgnorePath)) {

    $GitIgnore = @'
.venv/
__pycache__/
*.py[cod]
.pytest_cache/
.mypy_cache/
.ruff_cache/
.coverage
htmlcov/
.env
.env.*
!.env.example
dist/
build/
*.egg-info/
'@

    Set-Content -Path $GitIgnorePath -Value $GitIgnore -Encoding UTF8
}

# --------------------------------------------------
# 7. Create README
# --------------------------------------------------

$ReadmePath = Join-Path $BackendPath "README.md"

if (-not (Test-Path $ReadmePath)) {

    $Readme = @'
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
'@

    Set-Content -Path $ReadmePath -Value $Readme -Encoding UTF8
}

# --------------------------------------------------
# 8. Create Python package files
# --------------------------------------------------

$InitFiles = @(
    "app\__init__.py",
    "app\api\__init__.py",
    "app\core\__init__.py",
    "app\models\__init__.py",
    "app\schemas\__init__.py",
    "app\services\__init__.py"
)

foreach ($File in $InitFiles) {

    $FilePath = Join-Path $BackendPath $File

    if (-not (Test-Path $FilePath)) {
        New-Item -ItemType File -Path $FilePath -Force | Out-Null
    }
}

# --------------------------------------------------
# 9. Create FastAPI application
# --------------------------------------------------

$MainPyPath = Join-Path $BackendPath "app\main.py"

if (-not (Test-Path $MainPyPath)) {

    $MainPy = @'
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
'@

    [System.IO.File]::WriteAllText(
        $MainPyPath,
        $MainPy,
        [System.Text.UTF8Encoding]::new($false)
    )
}

# --------------------------------------------------
# 10. Create starter tests
# --------------------------------------------------

$TestPath = Join-Path $BackendPath "tests\test_main.py"

if (-not (Test-Path $TestPath)) {

    $TestMain = @'
from fastapi.testclient import TestClient

from app.main import app

client = TestClient(app)


def test_root_endpoint() -> None:
    response = client.get("/")

    assert response.status_code == 200
    assert response.json() == {"message": "Backend is running"}


def test_health_endpoint() -> None:
    response = client.get("/health")

    assert response.status_code == 200
    assert response.json() == {"status": "healthy"}
'@

    [System.IO.File]::WriteAllText(
        $TestPath,
        $TestMain,
        [System.Text.UTF8Encoding]::new($false)
    )
}

# --------------------------------------------------
# 11. Create pre-commit configuration
# --------------------------------------------------

$PreCommitConfigPath = Join-Path $ResolvedRoot ".pre-commit-config.yaml"

if (-not (Test-Path $PreCommitConfigPath)) {

    if ($ProjectPath -eq ".") {
        $PythonFilePattern = '.*\.py$'
    }
    else {
        $EscapedProjectPath = [regex]::Escape($ProjectPath)
        $PythonFilePattern = "^$EscapedProjectPath/.+\.py$"
    }

    $PreCommitConfig = @"
repos:
  - repo: local
    hooks:
      - id: ruff-check
        name: Ruff lint
        entry: uv run --project $ProjectPath ruff check --fix
        language: system
        types: [python]
        files: '$PythonFilePattern'

      - id: ruff-format
        name: Ruff format
        entry: uv run --project $ProjectPath ruff format
        language: system
        types: [python]
        files: '$PythonFilePattern'
"@

    Set-Content -Path $PreCommitConfigPath -Value $PreCommitConfig -Encoding UTF8
}

# --------------------------------------------------
# 12. Install Python and dependencies
# --------------------------------------------------

Write-Host ""
Write-Host "Installing Python 3.12..." -ForegroundColor Cyan

& $UvExecutable python install 3.12

if ($LASTEXITCODE -ne 0) {
    throw "Python installation failed."
}

Push-Location $BackendPath

try {

    Write-Host ""
    Write-Host "Creating lock file..." -ForegroundColor Cyan

    & $UvExecutable lock

    if ($LASTEXITCODE -ne 0) {
        throw "uv lock failed."
    }

    Write-Host ""
    Write-Host "Installing dependencies..." -ForegroundColor Cyan

    & $UvExecutable sync --all-groups

    if ($LASTEXITCODE -ne 0) {
        throw "Dependency installation failed."
    }

    # --------------------------------------------------
    # 13. Run code quality checks and tests
    # --------------------------------------------------

    Write-Host ""
    Write-Host "Running Ruff lint..." -ForegroundColor Cyan

    & $UvExecutable run ruff check app tests

    if ($LASTEXITCODE -ne 0) {
        throw "Ruff lint failed."
    }

    # Automatically format Python files before checking them.
    Write-Host ""
    Write-Host "Formatting Python files..." -ForegroundColor Cyan

    & $UvExecutable run ruff format app tests

    if ($LASTEXITCODE -ne 0) {
        throw "Ruff formatting failed."
    }

    # Verify that all Python files are formatted.
    Write-Host ""
    Write-Host "Running Ruff format check..." -ForegroundColor Cyan

    & $UvExecutable run ruff format --check app tests

    if ($LASTEXITCODE -ne 0) {
        throw "Ruff format check failed."
    }

    Write-Host ""
    Write-Host "Running MyPy..." -ForegroundColor Cyan

    & $UvExecutable run mypy app

    if ($LASTEXITCODE -ne 0) {
        throw "MyPy check failed."
    }

    Write-Host ""
    Write-Host "Running tests..." -ForegroundColor Cyan

    & $UvExecutable run pytest

    if ($LASTEXITCODE -ne 0) {
        throw "Tests failed."
    }
}
finally {
    Pop-Location
}

# --------------------------------------------------
# 14. Install pre-commit Git hook
# --------------------------------------------------

Write-Host ""
Write-Host "Installing pre-commit Git hook..." -ForegroundColor Cyan

Push-Location $ResolvedRoot

try {

    & $UvExecutable run --project $BackendPath pre-commit install --config .pre-commit-config.yaml

    if ($LASTEXITCODE -ne 0) {
        throw "Pre-commit installation failed."
    }

    Write-Host ""
    Write-Host "Validating pre-commit hooks..." -ForegroundColor Cyan

    if ($ProjectPath -eq ".") {
        $FilesToCheck = @(
            "app/main.py",
            "tests/test_main.py"
        )
    }
    else {
        $FilesToCheck = @(
            "$ProjectPath/app/main.py",
            "$ProjectPath/tests/test_main.py"
        )
    }

    & $UvExecutable run --project $BackendPath pre-commit run --files $FilesToCheck --config .pre-commit-config.yaml

    if ($LASTEXITCODE -ne 0) {
        throw "Pre-commit validation failed."
    }
}
finally {
    Pop-Location
}

# --------------------------------------------------
# 15. Setup completed
# --------------------------------------------------

Write-Host ""
Write-Host "========================================" -ForegroundColor Green
Write-Host "       BACKEND SETUP COMPLETED"
Write-Host "========================================" -ForegroundColor Green
Write-Host ""

Write-Host "Backend location: $BackendPath"
Write-Host ""
Write-Host "Start backend:"
Write-Host "  cd `"$BackendPath`""
Write-Host "  uv run uvicorn app.main:app --reload"
Write-Host ""
Write-Host "API documentation:"
Write-Host "  http://127.0.0.1:8000/docs"
Write-Host ""
Write-Host "Run tests:"
Write-Host "  uv run pytest"
Write-Host ""
Write-Host "Run lint:"
Write-Host "  uv run ruff check ."
Write-Host ""
Write-Host "Run formatter:"
Write-Host "  uv run ruff format ."
Write-Host ""
