@echo off
setlocal
powershell.exe -NoLogo -NoProfile -File "%~dp0restore.ps1" %*
set "rc=%ERRORLEVEL%"
if not "%rc%"=="0" (
    echo FAILED - exit code %rc%. Check the messages above.
) else (
    echo Finished. Check the messages above.
)
pause
exit /b %rc%
