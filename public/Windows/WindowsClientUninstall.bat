@echo off
title RustDesk - Uninstall Agent
echo Memulai uninstall RustDesk, mohon tunggu...
echo Jika muncul jendela "User Account Control", klik Yes untuk melanjutkan.
echo.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0WindowsClientUninstall.ps1"
echo.
echo Selesai. Tekan tombol apa saja untuk menutup jendela ini.
pause > nul
