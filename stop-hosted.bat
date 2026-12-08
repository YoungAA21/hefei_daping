@echo off
setlocal
chcp 65001 >nul
set "JIFANG_STOP_SCRIPT=%~f0"
powershell.exe -NoProfile -Command ^
    "$ErrorActionPreference = 'Stop';" ^
    "$principal = [Security.Principal.WindowsPrincipal]::new([Security.Principal.WindowsIdentity]::GetCurrent());" ^
    "if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {" ^
    "    Start-Process -FilePath $env:JIFANG_STOP_SCRIPT -Verb RunAs; exit 10" ^
    "};" ^
    "$taskName = 'JifangDashboard-4173';" ^
    "$task = Get-ScheduledTask -TaskName $taskName -TaskPath '\';" ^
    "$projectRoot = Split-Path -LiteralPath $env:JIFANG_STOP_SCRIPT;" ^
    "if ($task.Actions[0].WorkingDirectory -ne $projectRoot) { throw 'This scheduled task belongs to another project folder.' };" ^
    "Disable-ScheduledTask -TaskName $taskName -TaskPath '\' | Out-Null;" ^
    "Stop-ScheduledTask -TaskName $taskName -TaskPath '\';" ^
    "if ((Get-ScheduledTask -TaskName $taskName -TaskPath '\').State -ne 'Disabled') { throw 'Could not confirm that the task is disabled.' }"

set "stopExit=%ERRORLEVEL%"
if "%stopExit%"=="10" exit /b 0
if "%stopExit%"=="0" (
    echo 大屏已停止，开机自启和退出后自动重启已禁用。
) else (
    echo 停止或禁用失败，请查看上方报错。
)
pause
exit /b %stopExit%
