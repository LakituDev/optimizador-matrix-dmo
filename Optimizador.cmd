@echo off
if not exist "%~dp0src\Interfaz.ps1" (
  echo Primero extrae el ZIP completo y abre este archivo desde la carpeta extraida.
  echo Primeiro extraia o ZIP inteiro e abra este arquivo na pasta extraida.
  echo Extract the whole ZIP first, then open this file from the extracted folder.
  echo Ekstrak seluruh ZIP dulu, lalu buka file ini dari folder hasil ekstrak.
  pause
  exit /b 1
)
start "" powershell.exe -NoProfile -STA -WindowStyle Hidden -ExecutionPolicy Bypass -File "%~dp0src\Interfaz.ps1"
