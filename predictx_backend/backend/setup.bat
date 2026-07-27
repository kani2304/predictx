@echo off
echo ============================================
echo    PredictX Backend Setup
echo ============================================
echo.

REM Check Python
python --version >nul 2>&1
if %errorlevel% neq 0 (
    echo ERROR: Python not found. Install from python.org
    pause
    exit /b 1
)

REM Create virtual environment
echo [1/4] Creating virtual environment...
python -m venv venv
call venv\Scripts\activate.bat

REM Install dependencies
echo [2/4] Installing dependencies...
pip install -r requirements.txt

REM Check for firebase credentials
echo [3/4] Checking Firebase credentials...
if not exist "firebase-credentials.json" (
    echo.
    echo  IMPORTANT: firebase-credentials.json not found!
    echo  You need to download it from:
    echo  Firebase Console ^> Project Settings ^> Service Accounts
    echo  ^> Generate new private key ^> Save as firebase-credentials.json
    echo  in this backend folder.
    echo.
)

REM Create .env from example
echo [4/4] Setting up environment...
if not exist ".env" (
    copy .env.example .env
    echo  Created .env file - edit it with your settings
)

echo.
echo ============================================
echo  Setup complete! To start the server run:
echo    venv\Scripts\activate
echo    uvicorn main:app --reload --port 8000
echo ============================================
pause
