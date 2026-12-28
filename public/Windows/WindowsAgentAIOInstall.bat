@echo off
title RustDesk - Install Agent
echo Memulai instalasi RustDesk, mohon tunggu...
echo Jika muncul jendela "User Account Control", klik Yes untuk melanjutkan.
echo.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0WindowsAgentAIOInstall.ps1"
echo.
echo Selesai. Tekan tombol apa saja untuk menutup jendela ini.
pause > nul
