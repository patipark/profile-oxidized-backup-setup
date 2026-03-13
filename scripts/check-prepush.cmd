@echo off
setlocal

powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0check-prepush.ps1"
exit /b %ERRORLEVEL%
