@echo off
title Perbaiki Remote Desktop (RDP)
color 1F
echo ==================================================
echo   PERBAIKI REMOTE DESKTOP - RDP macet / layar hitam
echo   / sering "Reconnecting" / internal error
echo.
echo   Yang dilakukan:
echo    - menutup semua jendela Remote Desktop
echo    - menghapus cache gambar RDP - file sementara
echo    - membersihkan catatan DNS sementara
echo.
echo   AMAN: daftar server RDP, nama pengguna, dan
echo   password yang tersimpan TIDAK dihapus.
echo   Simpan dulu pekerjaan di dalam RDP sebelum lanjut.
echo ==================================================
echo.
pause
echo.
echo Menutup Remote Desktop...
taskkill /f /im mstsc.exe >nul 2>&1
taskkill /f /im msrdc.exe >nul 2>&1
timeout /t 2 /nobreak >nul
echo Menghapus cache RDP...
if exist "%LOCALAPPDATA%\Microsoft\Terminal Server Client\Cache" del /f /q "%LOCALAPPDATA%\Microsoft\Terminal Server Client\Cache\*" >nul 2>&1
echo Membersihkan DNS sementara...
ipconfig /flushdns >nul
echo.
echo  [OK] Selesai. Buka lagi Remote Desktop / SIP seperti biasa.
echo.
echo  Jika tetap tidak bisa tersambung, jalankan
echo  "Cek Server Kantor" di aplikasi Bantuan IT untuk
echo  melihat apakah servernya yang bermasalah.
echo.
pause
