@echo off
title Perbaiki Antrean Printer
color 1F
net session >nul 2>&1
if errorlevel 1 (
  echo Meminta izin Administrator... klik YES
  powershell -NoProfile -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
  exit /b
)
echo ==================================================
echo   PERBAIKI ANTREAN PRINTER - printer macet / tidak
echo   mau mencetak
echo.
echo   Yang dilakukan: menghapus dokumen yang tersangkut
echo   di antrean cetak, lalu menyalakan ulang layanan
echo   printer.
echo   Driver dan pengaturan printer TIDAK diubah.
echo   Dokumen yang belum tercetak harus dicetak ulang.
echo ==================================================
echo.
pause
echo.
echo Menghentikan layanan printer...
net stop spooler /y
echo Menghapus antrean yang tersangkut...
del /q /f "%systemroot%\System32\spool\PRINTERS\*.*" >nul 2>&1
echo Menyalakan layanan printer...
net start spooler
echo.
echo  [OK] Selesai. Silakan cetak ulang dokumen Anda.
echo       Jika masih gagal: matikan printer 30 detik,
echo       nyalakan lagi, lalu coba cetak.
echo.
pause
