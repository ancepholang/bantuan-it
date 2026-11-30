@echo off
title Perbaiki Jam Komputer
color 1F
net session >nul 2>&1
if errorlevel 1 (
  echo Meminta izin Administrator... klik YES
  powershell -NoProfile -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
  exit /b
)
echo ==================================================
echo   PERBAIKI JAM / TANGGAL KOMPUTER
echo   Jam salah bisa membuat situs, email, dan aplikasi
echo   kantor error - misalnya peringatan sertifikat.
echo   Aman: hanya menyamakan jam dengan server waktu.
echo ==================================================
echo.
echo  Jam komputer sekarang: %date% %time%
echo.
pause
echo.
net start w32time >nul 2>&1
w32tm /resync /force >nul 2>&1
if errorlevel 1 (
  w32tm /config /update >nul 2>&1
  w32tm /resync /rediscover >nul 2>&1
)
echo  Jam komputer setelah disamakan: %date% %time%
powershell -NoProfile -Command "Write-Host ('  Jam sekarang: ' + (Get-Date).ToString('dddd, dd MMMM yyyy  HH:mm:ss'))"
echo.
echo  Jika jamnya masih salah:
echo   - Klik kanan jam di pojok kanan bawah - Adjust date/time
echo   - Zona waktu: UTC+07:00 Bangkok, Hanoi, Jakarta
echo   - Jam selalu mundur setiap komputer dinyalakan =
echo     baterai kecil di motherboard habis. Lapor ke IT.
echo.
pause
