Write-Host "Setting up VisionAID Backend..." -ForegroundColor Green

# Check if virtual environment exists
if (-not (Test-Path "vaenv")) {
    Write-Host "Creating virtual environment..." -ForegroundColor Yellow
    python -m venv vaenv
}

# Activate virtual environment
Write-Host "Activating virtual environment..." -ForegroundColor Yellow
& ".\vaenv\Scripts\Activate.ps1"

# Upgrade pip
Write-Host "Upgrading pip..." -ForegroundColor Yellow
python -m pip install --upgrade pip

# Install requirements
Write-Host "Installing requirements..." -ForegroundColor Yellow
pip install -r requirements.txt

Write-Host "Setup complete!" -ForegroundColor Green
Write-Host "To start the server, run: python main.py" -ForegroundColor Cyan
Read-Host "Press Enter to continue" 