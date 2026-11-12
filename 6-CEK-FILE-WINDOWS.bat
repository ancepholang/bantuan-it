@echo off
title Periksa dan Perbaiki File Windows
color 1F
net session >nul 2>&1
if errorlevel 1 (
  echo Meminta izin Administrator... klik YES
  powershell -NoProfile -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
  exit /b
)
echo ==================================================
echo   PERIKSA FILE WINDOWS - sering error / blue screen
echo.
echo   Memeriksa file sistem Windows yang rusak dan
echo   memperbaikinya dari salinan asli Windows.
echo   Data dan pengaturan TIDAK diubah.
echo.
echo   Butuh 15-30 menit. JANGAN matikan komputer.
echo ==================================================
echo.
pause
sfc /scannow
echo.
echo  Selesai. Restart komputer setelah ini.
echo  Jika ada tulisan "could not fix" atau "tidak dapat
echo  memperbaiki", foto layar ini dan kirim ke IT.
echo.
pause
