@echo off
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0run\rejouer_oracle.ps1" %*
set "resultat=%errorlevel%"
if "%~1"=="" pause
exit /b %resultat%
