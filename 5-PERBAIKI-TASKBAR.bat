@echo off
title Perbaiki Taskbar / Layar Hang
color 1F
echo ==================================================
echo   PERBAIKI TASKBAR / START MENU / LAYAR HANG
echo.
echo   Menyalakan ulang tampilan Windows - Explorer.
echo   Layar akan berkedip sebentar. Tidak ada data
echo   atau pengaturan yang dihapus.
echo ==================================================
echo.
pause
taskkill /f /im explorer.exe >nul 2>&1
timeout /t 2 /nobreak >nul
start explorer.exe
echo.
echo  [OK] Selesai. Jika masih hang, restart komputer.
echo.
pause
