@echo off
title Perbaiki DNS - Situs Tidak Bisa Dibuka
color 1F
echo ==================================================
echo   PERBAIKI DNS
echo   Aman: hanya menghapus catatan alamat situs
echo   sementara. Pengaturan jaringan dan VPN TIDAK
echo   diubah.
echo ==================================================
echo.
pause
echo.
ipconfig /flushdns
echo.
echo Menguji ulang...
ping -n 2 -w 3000 google.com | find "TTL=" >nul
if errorlevel 1 (
  echo  [X] Masih belum bisa. Restart komputer, lalu coba lagi.
  echo      Jika tetap gagal, hubungi IT.
) else (
  echo  [OK] Berhasil. Silakan coba buka situs lagi.
)
echo.
pause
