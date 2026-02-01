# Install and start Pass Generator Service using NSSM
# This script creates a Windows service for the pass_server.exe
# MUST BE RUN AS ADMINISTRATOR

# Check if running as administrator
$isAdmin = ([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)

if (-not $isAdmin) {
    Write-Host ""
    Write-Host "========================================" -ForegroundColor Red
    Write-Host "  ADMINISTRATOR ACCESS REQUIRED" -ForegroundColor Red
    Write-Host "========================================" -ForegroundColor Red
    Write-Host ""
    Write-Host "This script must be run as Administrator to install a Windows service." -ForegroundColor Yellow
    Write-Host ""
    Write-Host "Please:" -ForegroundColor White
    Write-Host "1. Right-click on PowerShell" -ForegroundColor White
    Write-Host "2. Select 'Run as Administrator'" -ForegroundColor White
    Write-Host "3. Navigate to: $pwd" -ForegroundColor White
    Write-Host "4. Run: .\StartService.ps1" -ForegroundColor White
    Write-Host ""
    
    $response = Read-Host "Attempt to restart as Administrator? (Y/N)"
    if ($response -eq 'Y' -or $response -eq 'y') {
        Start-Process powershell -Verb RunAs -ArgumentList "-NoExit", "-Command", "cd '$pwd'; .\StartService.ps1"
        exit
    } else {
        Write-Host "Installation cancelled." -ForegroundColor Red
        exit 1
    }
}

$serviceName = 'PassGeneratorService'
$logFileName = 'logfile.log'
$exePath = "$pwd\pass_server.exe"
$configPath = "$pwd\config.json"

# Check if nssm.exe exists
if (-not (Test-Path ".\nssm.exe")) {
    Write-Host "ERROR: nssm.exe not found in current directory!" -ForegroundColor Red
    Write-Host "Download NSSM from: https://nssm.cc/download" -ForegroundColor Yellow
    exit 1
}

# Check if pass_server.exe exists
if (-not (Test-Path $exePath)) {
    Write-Host "ERROR: pass_server.exe not found!" -ForegroundColor Red
    Write-Host "Please compile the server first using: dart compile exe ..\bin\server.dart -o pass_server.exe" -ForegroundColor Yellow
    exit 1
}

# Check if config.json exists
if (-not (Test-Path $configPath)) {
    Write-Host "WARNING: config.json not found. It will be created on first run." -ForegroundColor Yellow
}

# Create log file
New-Item -ItemType File -Path $pwd\$logFileName -Force | Out-Null

Write-Host "Installing service: $serviceName" -ForegroundColor Cyan

# Remove service if it already exists
$existingService = Get-Service -Name $serviceName -ErrorAction SilentlyContinue
if ($existingService) {
    Write-Host "Service already exists. Removing old service..." -ForegroundColor Yellow
    .\nssm stop $serviceName
    .\nssm remove $serviceName confirm
    Start-Sleep -Seconds 2
}

# Install the service
.\nssm install $serviceName $exePath

# Configure service
.\nssm set $serviceName AppDirectory $pwd
.\nssm set $serviceName AppStdout $pwd\$logFileName
.\nssm set $serviceName AppStderr $pwd\$logFileName
.\nssm set $serviceName Description "Digital Pass Generator Web Server - Generates Apple Wallet passes from Active Directory"
.\nssm set $serviceName DisplayName "Pass Generator Service"
.\nssm set $serviceName Start SERVICE_AUTO_START

# Set environment variables if needed (e.g., custom port)
# .\nssm set $serviceName AppEnvironmentExtra PORT=8080

Write-Host "Starting service..." -ForegroundColor Green
.\nssm start $serviceName

# Wait a moment for service to start
Start-Sleep -Seconds 2

# Check service status
$service = Get-Service $serviceName
Write-Host ""
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Service Status" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Name:        $($service.Name)" -ForegroundColor White
Write-Host "Status:      $($service.Status)" -ForegroundColor $(if ($service.Status -eq 'Running') { 'Green' } else { 'Red' })
Write-Host "Start Type:  $($service.StartType)" -ForegroundColor White
Write-Host ""
Write-Host "Server URL:  http://localhost:8080" -ForegroundColor Cyan
Write-Host "Admin Panel: http://localhost:8080/admin" -ForegroundColor Cyan
Write-Host "Log File:    $pwd\$logFileName" -ForegroundColor Gray
Write-Host ""

if ($service.Status -eq 'Running') {
    Write-Host "Success! Service installed and started successfully!" -ForegroundColor Green
} else {
    Write-Host "Warning: Service installed but not running. Check the log file for errors." -ForegroundColor Red
    Write-Host "View logs: Get-Content $logFileName -Tail 20" -ForegroundColor Yellow
}
