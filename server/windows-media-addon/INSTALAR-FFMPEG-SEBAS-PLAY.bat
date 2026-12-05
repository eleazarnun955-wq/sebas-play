@echo off
title SEBAS PLAY - Complemento FFmpeg
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0INSTALAR-FFMPEG-SEBAS-PLAY.ps1"
if errorlevel 1 (
  echo No se pudo completar la instalacion.
) else (
  echo Complemento instalado. Reinicia Windows antes de probar Roku.
)
pause
