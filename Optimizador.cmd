@echo off
if not exist "%~dp0src\Interfaz.ps1" (
  echo Primero extrae el ZIP completo y abre este archivo desde la carpeta extraida.
  pause
  exit /b 1
)
start "" powershell.exe -NoProfile -STA -WindowStyle Hidden -ExecutionPolicy Bypass -File "%~dp0src\Interfaz.ps1"
