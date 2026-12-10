@echo off
:: Self-elevate to Administrator if not already elevated
net session >nul 2>&1
if %errorlevel% neq 0 (
    powershell -NoProfile -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
    exit /b
)

echo Cleaning superseded Windows Update components...
Dism.exe /online /Cleanup-Image /StartComponentCleanup

echo.
echo Cleanup complete.
pause