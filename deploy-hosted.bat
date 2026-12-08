@echo off
chcp 65001 >nul
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0deploy-hosted.ps1"
set "deployExit=%ERRORLEVEL%"
pause
exit /b %deployExit%
