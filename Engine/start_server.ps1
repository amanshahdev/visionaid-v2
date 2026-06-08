Write-Host "Starting VisionAID Backend Server..." -ForegroundColor Green

# Activate virtual environment
& ".\vaenv\Scripts\Activate.ps1"

# Start the server
python main.py 