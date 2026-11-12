@echo off
title Buat Laporan untuk IT
color 1F
echo ==================================================
echo   BUAT LAPORAN UNTUK IT
echo   Aman: hanya MENGUMPULKAN info, tidak mengubah apa pun
echo ==================================================
echo.
echo Mohon tunggu 1-2 menit...
set "LAP=%USERPROFILE%\Desktop\Laporan-untuk-IT.txt"

> "%LAP%" echo LAPORAN KOMPUTER UNTUK IT
>>"%LAP%" echo Waktu    : %date% %time%
>>"%LAP%" echo Komputer : %COMPUTERNAME%   User: %USERNAME%
>>"%LAP%" echo.
>>"%LAP%" echo ===== INFO SISTEM =====
systeminfo >>"%LAP%" 2>&1
>>"%LAP%" echo ===== RUANG DISK =====
powershell -NoProfile -Command "Get-CimInstance Win32_LogicalDisk -Filter 'DriveType=3' | Select-Object DeviceID,@{n='Total_GB';e={[math]::Round($_.Size/1GB,1)}},@{n='Sisa_GB';e={[math]::Round($_.FreeSpace/1GB,1)}} | Format-Table -AutoSize | Out-String" >>"%LAP%" 2>&1
>>"%LAP%" echo ===== JARINGAN =====
ipconfig /all >>"%LAP%" 2>&1
>>"%LAP%" echo ===== PROGRAM BERJALAN - memori terbesar =====
powershell -NoProfile -Command "Get-Process | Sort-Object WorkingSet -Descending | Select-Object -First 15 Name,@{n='RAM_MB';e={[math]::Round($_.WorkingSet/1MB)}} | Format-Table -AutoSize | Out-String" >>"%LAP%" 2>&1
>>"%LAP%" echo ===== PROGRAM STARTUP =====
powershell -NoProfile -Command "Get-CimInstance Win32_StartupCommand | Select-Object Name,Command | Format-List | Out-String" >>"%LAP%" 2>&1
>>"%LAP%" echo ===== 20 ERROR SISTEM TERAKHIR =====
powershell -NoProfile -Command "Get-WinEvent -FilterHashtable @{LogName='System';Level=1,2} -MaxEvents 20 -ErrorAction SilentlyContinue | Format-List TimeCreated,ProviderName,Id,Message | Out-String -Width 200" >>"%LAP%" 2>&1

echo.
echo  [OK] Laporan tersimpan di Desktop:
echo       Laporan-untuk-IT.txt
echo.
echo  Kirim file itu ke IT lewat WhatsApp atau email.
echo.
pause
