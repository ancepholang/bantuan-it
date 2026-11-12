@echo off
title Perbaiki AnyDesk
color 1F
net session >nul 2>&1
if errorlevel 1 (
  echo Meminta izin Administrator... klik YES
  powershell -NoProfile -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
  exit /b
)
echo ==================================================
echo   PERBAIKI ANYDESK - tidak tersambung / "Waiting
echo   for image" / IT tidak bisa meremote komputer ini
echo.
echo   Yang dilakukan: menutup lalu menyalakan ulang
echo   AnyDesk dan layanannya.
echo.
echo   AMAN: ID AnyDesk, password akses tanpa pengawasan,
echo   dan pengaturan TIDAK diubah.
echo ==================================================
echo.
pause
echo.
set "ADEXE="
if exist "%ProgramFiles(x86)%\AnyDesk\AnyDesk.exe" set "ADEXE=%ProgramFiles(x86)%\AnyDesk\AnyDesk.exe"
if exist "%ProgramFiles%\AnyDesk\AnyDesk.exe" set "ADEXE=%ProgramFiles%\AnyDesk\AnyDesk.exe"
echo Menutup AnyDesk...
net stop AnyDesk >nul 2>&1
taskkill /f /im AnyDesk.exe >nul 2>&1
timeout /t 3 /nobreak >nul
echo Menyalakan layanan AnyDesk...
net start AnyDesk >nul 2>&1
if errorlevel 1 echo  - Layanan AnyDesk tidak ada - kemungkinan AnyDesk versi portable.
timeout /t 2 /nobreak >nul
if defined ADEXE (
  start "" "%ADEXE%"
) else (
  echo  - AnyDesk terpasang tidak ditemukan. Buka AnyDesk dari Desktop secara manual.
)
echo.
set "ADID="
for %%f in ("%ProgramData%\AnyDesk\system.conf" "%APPDATA%\AnyDesk\system.conf") do (
  if exist "%%~f" for /f "tokens=2 delims==" %%i in ('findstr /b "ad.anynet.id=" "%%~f"') do set "ADID=%%i"
)
if defined ADID echo  ID AnyDesk komputer ini: %ADID%
echo.
echo  [OK] Selesai. Tunggu 30 detik sampai status AnyDesk
echo       "Ready" / "Siap", lalu minta IT mencoba lagi.
echo.
echo  Masih gagal? Cek internet dengan "Cek Internet".
echo.
pause
