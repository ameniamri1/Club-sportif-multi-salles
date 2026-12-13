@echo off
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0run\rejouer_nosql.ps1"
set "resultat=%errorlevel%"
pause
exit /b %resultat%
