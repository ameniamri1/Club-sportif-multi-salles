@echo off
where python >nul 2>nul
if errorlevel 1 (
    echo Installer Python 3 et ajouter python au PATH.
    pause
    exit /b 1
)
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0run\rejouer_oracle.ps1" %*
set "resultat=%errorlevel%"
if "%resultat%"=="0" (
    powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0run\rejouer_nosql.ps1"
    if errorlevel 1 set "resultat=1"
)
pause
exit /b %resultat%
