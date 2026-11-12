@echo off
title Cek Koneksi Internet
color 1F
echo ==================================================
echo   CEK KONEKSI INTERNET
echo   Aman: hanya MEMERIKSA, tidak mengubah pengaturan
echo ==================================================
echo.
echo Mohon tunggu sekitar 1 menit...
echo.

set "LAP=%USERPROFILE%\Desktop\Laporan-Internet.txt"
set "GW="
set "OK_GW=0"
set "OK_NET=0"
set "OK_DNS=0"

for /f "usebackq delims=" %%g in (`powershell -NoProfile -Command "(@(Get-NetRoute -DestinationPrefix '0.0.0.0/0' -ErrorAction SilentlyContinue))[0].NextHop"`) do set "GW=%%g"

if defined GW ping -n 2 -w 2000 %GW% | find "TTL=" >nul && set "OK_GW=1"
ping -n 2 -w 3000 8.8.8.8 | find "TTL=" >nul && set "OK_NET=1"
ping -n 2 -w 3000 google.com | find "TTL=" >nul && set "OK_DNS=1"

> "%LAP%" echo Waktu    : %date% %time%
>>"%LAP%" echo Komputer : %COMPUTERNAME%   User: %USERNAME%
>>"%LAP%" echo Gateway  : %GW%
>>"%LAP%" echo Hasil    : router=%OK_GW% internet=%OK_NET% dns=%OK_DNS%
>>"%LAP%" echo.
>>"%LAP%" echo ===== IPCONFIG /ALL =====
ipconfig /all >>"%LAP%"
>>"%LAP%" echo ===== PING 8.8.8.8 =====
ping -n 4 8.8.8.8 >>"%LAP%"
>>"%LAP%" echo ===== NSLOOKUP google.com =====
nslookup google.com >>"%LAP%" 2>&1

echo ==================================================
echo   HASIL PEMERIKSAAN
echo ==================================================
if "%OK_GW%"=="0" goto GAGAL_ROUTER
if "%OK_NET%"=="0" goto GAGAL_ISP
if "%OK_DNS%"=="0" goto GAGAL_DNS
echo  [OK] Komputer tersambung ke router.
echo  [OK] Internet berjalan normal.
echo.
echo  Jika aplikasi kantor tetap tidak bisa tersambung,
echo  kemungkinan masalah di jalur VPN kantor.
echo  JANGAN ubah apa pun - hubungi IT.
goto SELESAI

:GAGAL_ROUTER
echo  [X] Komputer TIDAK tersambung ke router.
echo.
echo  Coba:
echo   - Cek kabel LAN di belakang komputer, cabut lalu colok lagi
echo   - Jika pakai WiFi, pastikan WiFi kantor tersambung
echo   - Restart komputer
goto SELESAI

:GAGAL_ISP
echo  [OK] Komputer tersambung ke router.
echo  [X] Internet dari penyedia - ISP - terputus.
echo.
echo  Coba:
echo   - Cek lampu modem: jika ada lampu MERAH, gangguan dari ISP
echo   - Matikan modem: cabut LISTRIKNYA 30 detik, lalu colok lagi
echo   - JANGAN tekan tombol RESET / lubang kecil di router
goto SELESAI

:GAGAL_DNS
echo  [OK] Komputer tersambung ke router.
echo  [OK] Internet tersambung.
echo  [X] Nama situs tidak bisa dibuka - masalah DNS.
echo.
echo  Buka aplikasi Bantuan IT, jalankan: Perbaiki DNS
goto SELESAI

:SELESAI
echo.
echo  Laporan lengkap disimpan di Desktop:
echo  Laporan-Internet.txt  - kirim ke IT bila perlu
echo.
pause
