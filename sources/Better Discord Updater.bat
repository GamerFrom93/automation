@echo off
:: Check for administrative privileges
net session >nul 2>&1
if %errorLevel% == 0 (
    echo Administrative privileges confirmed.
    goto :main
) else (
    echo Requesting administrative privileges...
    goto :UACPrompt
)

:UACPrompt
    echo Set UAC = CreateObject^("Shell.Application"^) > "%temp%\getadmin.vbs"
    echo UAC.ShellExecute "cmd.exe", "/c ""%~s0""", "", "runas", 1 >> "%temp%\getadmin.vbs"
    "%temp%\getadmin.vbs"
    del "%temp%\getadmin.vbs"
    exit /B

:main
:: Run your installation commands
echo Installing/updating BetterDiscord CLI via WinGet...
winget install betterdiscord.cli --accept-source-agreements --accept-package-agreements

call :InstallChannel "Stable" "stable" "%LOCALAPPDATA%\Discord" "Discord.exe"
call :InstallChannel "PTB" "ptb" "%LOCALAPPDATA%\DiscordPTB" "DiscordPTB.exe"
call :InstallChannel "Canary" "canary" "%LOCALAPPDATA%\DiscordCanary" "DiscordCanary.exe"

echo.
echo Installation complete! Press any key to close.
pause
goto :eof

:InstallChannel
echo.
dir /b /ad "%~3\app-*" >nul 2>&1
if errorlevel 1 (
    echo Discord %~1 is not installed. Skipping.
    goto :eof
)
echo Discord %~1 detected.
tasklist /fi "imagename eq %~4" 2>nul | find /i "%~4" >nul
if not errorlevel 1 (
    echo Closing running Discord %~1 process...
    taskkill /f /im "%~4" >nul 2>&1
    timeout /t 2 /nobreak >nul
)
echo Installing BetterDiscord for %~1 channel...
call bdcli install --channel %~2
goto :eof