@echo off
echo Starting VisionAID Backend Server...

REM Activate virtual environment
call vaenv\Scripts\activate.bat

REM Start the server
python main.py

pause 