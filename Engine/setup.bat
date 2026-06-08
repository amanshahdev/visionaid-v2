@echo off
echo Setting up VisionAID Backend...

REM Check if virtual environment exists
if not exist "vaenv" (
    echo Creating virtual environment...
    python -m venv vaenv
)

REM Activate virtual environment
echo Activating virtual environment...
call vaenv\Scripts\activate.bat

REM Upgrade pip
echo Upgrading pip...
python -m pip install --upgrade pip

REM Install requirements
echo Installing requirements...
pip install -r requirements.txt

echo Setup complete!
echo To start the server, run: python main.py
pause 