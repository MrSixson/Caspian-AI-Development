@echo off
setlocal
set "SCRIPT_DIR=%~dp0"
powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%SCRIPT_DIR%src\Caspian.Orchestrator.ps1"
if errorlevel 1 (
  echo.
  echo Orchestrator stopped with an error.
  pause
)
endlocal
