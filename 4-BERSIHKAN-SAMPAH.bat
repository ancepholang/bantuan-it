@echo off
title Bersihkan File Sementara
color 1F
echo ==================================================
echo   BERSIHKAN FILE SEMENTARA - komputer lambat
echo.
echo   Hanya menghapus isi folder TEMP milik Anda.
echo   Dokumen, foto, aplikasi, dan pengaturan AMAN.
echo.
echo   TUTUP dulu semua aplikasi sebelum lanjut.
echo ==================================================
echo.
pause
echo.
echo Membersihkan... file yang sedang dipakai akan dilewati.
del /f /s /q "%TEMP%\*" >nul 2>&1
for /d %%d in ("%TEMP%\*") do rd /s /q "%%d" >nul 2>&1
echo.
echo  [OK] Selesai. Sebaiknya restart komputer sekarang.
echo.
pause
