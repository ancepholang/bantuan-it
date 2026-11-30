@echo off
title Perbaiki Jaringan Kantor
color 1F
net session >nul 2>&1
if errorlevel 1 (
  echo Meminta izin Administrator... klik YES
  powershell -NoProfile -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
  exit /b
)
echo ==================================================
echo   PERBAIKI JARINGAN KANTOR
echo   Folder bersama / printer jaringan / komputer lain
echo   tidak terlihat atau tidak bisa dibuka.
echo.
echo   Yang dilakukan: membersihkan catatan alamat
echo   sementara dan menyalakan ulang layanan pencarian
echo   perangkat jaringan.
echo   AMAN: IP, router, VPN, dan sertifikat TIDAK diubah.
echo ==================================================
echo.
pause
echo.
echo Membersihkan catatan alamat sementara...
ipconfig /flushdns >nul 2>&1
nbtstat -R >nul 2>&1
nbtstat -RR >nul 2>&1
arp -d * >nul 2>&1
echo Menyalakan ulang layanan pencarian perangkat...
net stop FDResPub /y >nul 2>&1
net stop fdPHost /y >nul 2>&1
net start fdPHost >nul 2>&1
net start FDResPub >nul 2>&1
echo.
echo  [OK] Selesai.
echo.
echo  Drive jaringan di komputer ini:
net use | findstr /i ":" | findstr /v /i "new connections"
echo.
echo  Jika ada drive bertanda Unavailable / Disconnected:
echo  buka File Explorer lalu klik drive itu sekali.
echo  Masih gagal? Jalankan "Cek Server Kantor" - mungkin
echo  servernya yang bermasalah.
echo.
pause
