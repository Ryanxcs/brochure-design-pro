@echo off
setlocal
powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%~dp0skills\brochure-design-pro\tools\Generate-CDR.ps1" -OutputRoot "%~dp0Generated" %*
set "BDP_RESULT=%ERRORLEVEL%"
echo.
if not "%BDP_RESULT%"=="0" echo CorelDRAW output failed. Review the message above, or use the included SVG templates.
pause
exit /b %BDP_RESULT%
