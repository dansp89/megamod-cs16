@echo off
title Compilando plugins MegaMod...
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0compilar.ps1" %*
pause
