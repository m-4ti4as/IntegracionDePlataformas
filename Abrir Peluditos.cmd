@echo off
setlocal
title Peluditos Pet Chile
if not exist "%~dp0herramientas\abrir-proyecto.ps1" (
    echo Primero extrae todo el ZIP y abre este archivo desde la carpeta extraida.
    pause
    exit /b 1
)
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0herramientas\abrir-proyecto.ps1"
set "resultado=%ERRORLEVEL%"
if not "%resultado%"=="0" pause
exit /b %resultado%
