@echo off
setlocal
title Instalacion de Peluditos
if not exist "%~dp0herramientas\instalar-proyecto.ps1" (
    echo Primero extrae todo el ZIP y abre este archivo desde la carpeta extraida.
    pause
    exit /b 1
)
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0herramientas\instalar-proyecto.ps1"
set "resultado=%ERRORLEVEL%"
if not "%resultado%"=="0" (
    echo.
    echo Instalacion interrumpida. Revisa el mensaje anterior.
)
pause
exit /b %resultado%
