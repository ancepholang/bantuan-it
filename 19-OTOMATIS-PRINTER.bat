@echo off
title Perbaikan Otomatis - Printer
color 1F
net session >nul 2>&1
if errorlevel 1 (
  echo Meminta izin Administrator... klik YES
  powershell -NoProfile -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
  exit /b
)
echo ==================================================
echo   PERBAIKAN OTOMATIS - PRINTER TIDAK MAU MENCETAK
echo   Mohon tunggu...
echo   Aman: driver dan pengaturan printer tidak diubah.
echo   Dokumen yang tersangkut perlu dicetak ulang.
echo ==================================================
echo.
echo  - Menghentikan layanan printer...
net stop spooler /y >nul 2>&1
echo  - Menghapus antrean yang tersangkut...
del /q /f "%systemroot%\System32\spool\PRINTERS\*.*" >nul 2>&1
echo  - Menyalakan layanan printer...
net start spooler >nul 2>&1
timeout /t 3 /nobreak >nul
powershell -NoProfile -ExecutionPolicy Bypass -Command "$s=[IO.File]::ReadAllText('%~f0'); Invoke-Expression $s.Substring($s.IndexOf('#'+'PSMULAI'))"
echo.
pause
goto :eof

#PSMULAI
Write-Host '  > Memeriksa printer...' -ForegroundColor Gray
$sp = Get-WmiObject Win32_Service -Filter "Name='Spooler'"
$pr = @(Get-WmiObject Win32_Printer | Where-Object { $_.Name -notmatch 'PDF|XPS|OneNote|Fax|Microsoft Print' })
$online = @()
foreach ($p in $pr) { if ($p.WorkOffline) { try { $p.WorkOffline = $false; [void]$p.Put(); $online += $p.Name } catch {} } }
Write-Host ''
Write-Host '  ================= HASIL =================' -ForegroundColor Cyan
if ($sp.State -eq 'Running') { Write-Host '  [OK] Layanan printer berjalan, antrean sudah dibersihkan.' -ForegroundColor Green }
else { Write-Host '  [X] Layanan printer tidak mau menyala. Hubungi IT.' -ForegroundColor Red }
foreach ($n in $online) { Write-Host ('  [OK] ' + $n + ' dikembalikan dari mode Offline.') -ForegroundColor Green }
if (-not $pr.Count) { Write-Host '  [X] Tidak ada printer terpasang di komputer ini. Hubungi IT.' -ForegroundColor Red; return }
foreach ($p in $pr) {
  $port = [string]$p.PortName; $ip = ''
  if ($port -match '(\d{1,3}\.\d{1,3}\.\d{1,3}\.\d{1,3})') { $ip = $matches[1] }
  $tanda = ''; if ($p.Default) { $tanda = '  (printer utama)' }
  if ($ip) {
    $ok = $false; try { $ok = ((New-Object Net.NetworkInformation.Ping).Send($ip, 1500).Status -eq 'Success') } catch {}
    if ($ok) { Write-Host ('  [OK] ' + $p.Name + $tanda + ' - terjangkau') -ForegroundColor Green }
    else { Write-Host ('  [X] ' + $p.Name + $tanda + ' - TIDAK terjangkau (' + $ip + ')') -ForegroundColor Red; Write-Host '      Cek printer menyala dan kabel LAN / WiFi printer.' -ForegroundColor Yellow }
  } elseif ($p.Default) { Write-Host ('  [i] ' + $p.Name + $tanda) -ForegroundColor Gray }
}
Write-Host ''
Write-Host '  Silakan cetak ulang dokumennya.' -ForegroundColor Cyan
Write-Host '  Masih gagal? Matikan printer 30 detik, nyalakan, lalu cetak lagi.' -ForegroundColor Yellow
Write-Host '  Kertas macet / tinta habis / lampu error berkedip = cek fisik printer.' -ForegroundColor Yellow
