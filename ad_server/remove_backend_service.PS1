# Remove Pass Generator Service
# Assumes this script is run from ad_server directory (root dir)

$serviceName = 'PassGeneratorService'

Write-Host ""
Write-Host "========================================" -ForegroundColor Red
Write-Host "  Remove Pass Generator Service" -ForegroundColor Red
Write-Host "========================================" -ForegroundColor Red
Write-Host ""

# Check if nssm.exe exists
if (-not (Test-Path ".\nssm.exe")) {
    Write-Host "ERROR: nssm.exe not found in current directory!" -ForegroundColor Red
    Write-Host "Make sure you're running this from the ad_server directory." -ForegroundColor Yellow
    exit 1
}

# Check if service exists
$service = Get-Service -Name $serviceName -ErrorAction SilentlyContinue
if (-not $service) {
    Write-Host "Service '$serviceName' not found. Nothing to remove." -ForegroundColor Yellow
    exit 0
}

Write-Host "Service found: $serviceName" -ForegroundColor White
Write-Host "Current status: $($service.Status)" -ForegroundColor White
Write-Host ""

# Stop the service if running
if ($service.Status -eq 'Running') {
    Write-Host "Stopping service..." -ForegroundColor Yellow
    .\nssm stop $serviceName
    Start-Sleep -Seconds 2
    Write-Host "✓ Service stopped" -ForegroundColor Green
}

# Remove the service
Write-Host "Removing service..." -ForegroundColor Yellow
.\nssm remove $serviceName confirm
Start-Sleep -Seconds 1

# Verify removal
$serviceCheck = Get-Service -Name $serviceName -ErrorAction SilentlyContinue
if (-not $serviceCheck) {
    Write-Host ""
    Write-Host "✓ Service removed successfully!" -ForegroundColor Green
    Write-Host ""
} else {
    Write-Host ""
    Write-Host "✗ Failed to remove service. Try running as Administrator." -ForegroundColor Red
    Write-Host ""
    exit 1
}