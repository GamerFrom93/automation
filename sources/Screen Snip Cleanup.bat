@echo off
setlocal
set "SCREENSHOT_DIR=C:\Users\Michael\Pictures\Screenshots"
set "PREVIEW=0"
if /i "%~1"=="/preview" set "PREVIEW=1"

powershell.exe -NoProfile -Command ^
  "$ErrorActionPreference = 'Stop';" ^
  "$files = @(Get-ChildItem -LiteralPath $env:SCREENSHOT_DIR -File -Force);" ^
  "if ($files.Count -eq 0) { Write-Host 'No files found.'; exit 0 };" ^
  "if ($env:PREVIEW -eq '1') { $files | Select-Object -ExpandProperty FullName; exit 0 };" ^
  "Add-Type -AssemblyName Microsoft.VisualBasic;" ^
  "$failed = 0;" ^
  "foreach ($file in $files) {" ^
  "  try {" ^
  "    [Microsoft.VisualBasic.FileIO.FileSystem]::DeleteFile($file.FullName, 'OnlyErrorDialogs', 'SendToRecycleBin', 'ThrowException');" ^
  "    Write-Host ('Recycled: ' + $file.Name)" ^
  "  } catch {" ^
  "    $failed++; Write-Warning ('Could not recycle ' + $file.FullName + ': ' + $_.Exception.Message)" ^
  "  }" ^
  "};" ^
  "if ($failed -gt 0) { exit 1 }; exit 0"

set "RESULT=%ERRORLEVEL%"
if not "%RESULT%"=="0" pause
exit /b %RESULT%
