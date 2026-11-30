@echo off
title Perbaikan Otomatis - Cek Virus
color 1F
net session >nul 2>&1
if errorlevel 1 (
  echo Meminta izin Administrator... klik YES
  powershell -NoProfile -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
  exit /b
)
echo ==================================================
echo   CEK VIRUS OTOMATIS
echo.
echo   ADA PESAN MINTA TEBUSAN / FILE TERKUNCI?
echo   TUTUP jendela ini, CABUT KABEL LAN, HUBUNGI IT!
echo.
echo   Selain itu: pemindaian cepat 5-15 menit.
echo ==================================================
echo.
powershell -NoProfile -ExecutionPolicy Bypass -Command "$s=[IO.File]::ReadAllText('%~f0'); Invoke-Expression $s.Substring($s.IndexOf('#'+'PSMULAI'))"
echo.
pause
goto :eof

#PSMULAI
$av = @(Get-WmiObject -Namespace root\SecurityCenter2 -Class AntiVirusProduct -ErrorAction SilentlyContinue)
$aktif = @(); foreach ($a in $av) { $hx = '{0:X6}' -f [int]$a.productState; if (@('10', '11') -contains $hx.Substring(2, 2)) { $aktif += $a.displayName } }
$lain = @($aktif | Where-Object { $_ -notmatch 'Defender' })
$mp = Join-Path $env:ProgramFiles 'Windows Defender\MpCmdRun.exe'
if ($lain.Count) {
  Write-Host ('  Antivirus terpasang: ' + ($lain -join ', ')) -ForegroundColor Cyan
  Write-Host '  Buka antivirus itu dari ikon di pojok kanan bawah, lalu pilih Scan.' -ForegroundColor Yellow
} elseif (Test-Path $mp) {
  Write-Host '  > Memperbarui database virus...' -ForegroundColor Gray
  & $mp -SignatureUpdate | Out-Null
  Write-Host '  > Memindai cepat (Windows Defender)... mohon tunggu' -ForegroundColor Gray
  $o = & $mp -Scan -ScanType 1 2>&1 | Out-String
  if ($o -match 'found no threats|tidak menemukan') { Write-Host '  [OK] Tidak ditemukan virus.' -ForegroundColor Green }
  elseif ($o -match 'threat|ancaman') { Write-Host '  [X] Ditemukan ancaman! Windows Defender sudah menanganinya. Laporkan ke IT.' -ForegroundColor Red }
  else { Write-Host '  [i] Pemindaian selesai. Lihat Windows Security - Protection history.' -ForegroundColor Gray }
} else {
  Write-Host '  [X] Tidak ada antivirus aktif di komputer ini. Hubungi IT.' -ForegroundColor Red
}
Write-Host ''
Write-Host '  > Memeriksa tanda-tanda lain...' -ForegroundColor Gray
$px = Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Internet Settings'
if ($px.ProxyEnable -eq 1) { Write-Host ('  [!] Proxy internet aktif: ' + $px.ProxyServer + ' - jika bukan dari IT, laporkan.') -ForegroundColor Yellow }
else { Write-Host '  [OK] Tidak ada proxy aneh.' -ForegroundColor Green }
$st = @(Get-WmiObject Win32_StartupCommand | Select-Object -ExpandProperty Name)
Write-Host ('  Program yang otomatis jalan saat Windows mulai: ' + $st.Count) -ForegroundColor Gray
Write-Host ('      ' + (($st | Select-Object -First 10) -join ', ')) -ForegroundColor Gray
Write-Host ''
Write-Host '  Jangan klik pop-up "komputer Anda terinfeksi" dan jangan buka' -ForegroundColor Yellow
Write-Host '  flashdisk yang isinya berubah jadi shortcut.' -ForegroundColor Yellow
