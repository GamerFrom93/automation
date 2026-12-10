@echo off
setlocal
title Spicetify Setup Manager

:: Check if Spicetify is installed in PATH or default LocalAppData location
where spicetify >nul 2>nul
if %errorLevel% == 0 goto :UpdateSpicetify

if exist "%LOCALAPPDATA%\spicetify\spicetify.exe" (
    set "PATH=%LOCALAPPDATA%\spicetify;%PATH%"
    goto :UpdateSpicetify
)

goto :InstallSpicetify

:InstallSpicetify
echo =========================================
echo Spicetify is NOT installed. Installing...
echo =========================================

echo Installing core Spicetify CLI...
powershell -NoProfile -ExecutionPolicy Bypass -Command "iwr -useb https://raw.githubusercontent.com/spicetify/cli/main/install.ps1 | iex"
if errorlevel 1 (
    echo Failed to install Spicetify CLI.
    goto :EndScript
)

if exist "%LOCALAPPDATA%\spicetify\spicetify.exe" (
    set "PATH=%LOCALAPPDATA%\spicetify;%PATH%"
)

echo.
echo Installing Spicetify Marketplace...
powershell -NoProfile -ExecutionPolicy Bypass -Command "iwr -useb https://raw.githubusercontent.com/spicetify/marketplace/main/resources/install.ps1 | iex"

echo.
echo Initial installation complete!
echo NOTE: Because this is a fresh install, you may need to restart Command Prompt before typing 'spicetify' manually works.
goto :EndScript


:UpdateSpicetify
echo =========================================
echo Spicetify is already installed. Updating...
echo =========================================

echo Checking for Spotify client updates...
where winget >nul 2>nul
if %errorLevel% == 0 (
    winget upgrade --id Spotify.Spotify --exact --accept-source-agreements --accept-package-agreements
) else (
    echo WinGet not found; skipping Spotify client update check.
)

echo.
echo Updating core Spicetify CLI...
call spicetify upgrade

echo.
echo Checking Spicetify Marketplace...
powershell -NoProfile -ExecutionPolicy Bypass -Command ^
  "$ErrorActionPreference = 'Stop';" ^
  "$userData = (& spicetify path userdata 2>$null | Out-String).Trim();" ^
  "if (-not $userData) { $userData = Join-Path $env:APPDATA 'spicetify' };" ^
  "$marketApp = Join-Path $userData 'CustomApps\marketplace';" ^
  "if (-not (Test-Path -LiteralPath $marketApp)) {" ^
  "  Write-Host 'Marketplace not found. Installing...';" ^
  "  iwr -useb https://raw.githubusercontent.com/spicetify/marketplace/main/resources/install.ps1 | iex;" ^
  "} else {" ^
  "  Write-Host 'Updating Spicetify Marketplace...';" ^
  "  $zip = Join-Path $env:TEMP 'spicetify-marketplace.zip';" ^
  "  $tmp = Join-Path $env:TEMP 'spicetify-marketplace-extract';" ^
  "  if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp -Recurse -Force };" ^
  "  Invoke-WebRequest -UseBasicParsing -Uri 'https://github.com/spicetify/marketplace/releases/latest/download/marketplace.zip' -OutFile $zip;" ^
  "  Expand-Archive -Path $zip -DestinationPath $tmp -Force;" ^
  "  $dist = Join-Path $tmp 'marketplace-dist';" ^
  "  if (-not (Test-Path -LiteralPath $dist)) { $dist = $tmp };" ^
  "  Copy-Item -Path (Join-Path $dist '*') -Destination $marketApp -Recurse -Force;" ^
  "  Remove-Item -LiteralPath $zip, $tmp -Recurse -Force -ErrorAction SilentlyContinue;" ^
  "  Write-Host 'Marketplace updated.'" ^
  "}"

echo.
echo Applying Spicetify to the Spotify client...
call spicetify apply
if errorlevel 1 (
    echo.
    echo Apply failed ^(Spotify may have updated^). Running backup and apply...
    call spicetify backup apply
)
goto :EndScript


:EndScript
echo.
echo All tasks complete! Press any key to exit.
pause
endlocal
