@echo off
title Cek Kabel LAN / WiFi
color 1F
echo ==================================================
echo   CEK KABEL LAN / WIFI
echo   Kabel lepas atau rusak, sinyal WiFi lemah
echo   Aman: hanya MEMBACA status jaringan
echo ==================================================
echo.
if exist "%TEMP%\bit_ssid.txt" del "%TEMP%\bit_ssid.txt"
powershell -NoProfile -ExecutionPolicy Bypass -Command "$s=[IO.File]::ReadAllText('%~f0'); Invoke-Expression $s.Substring($s.IndexOf('#'+'PSMULAI'))"
if not exist "%TEMP%\bit_ssid.txt" goto SELESAI
set /p SSID=<"%TEMP%\bit_ssid.txt"
del "%TEMP%\bit_ssid.txt"
echo.
choice /c YN /m "  Sambung ulang ke WiFi yang sama"
if errorlevel 2 goto SELESAI
echo.
netsh wlan disconnect >nul 2>&1
timeout /t 3 /nobreak >nul
netsh wlan connect name="%SSID%" >nul 2>&1
timeout /t 8 /nobreak >nul
echo  [OK] Selesai. Coba buka internet lagi.
:SELESAI
echo.
pause
goto :eof

#PSMULAI
function OK($t) { Write-Host ('  [OK] ' + $t) -ForegroundColor Green }
function W($t) { Write-Host ('  [!] ' + $t) -ForegroundColor Yellow }
function X($t) { Write-Host ('  [X] ' + $t) -ForegroundColor Red }
function Saran($t) { Write-Host ('      ' + $t) -ForegroundColor Yellow }

# ---------- KABEL LAN ----------
$lan = @(Get-WmiObject Win32_NetworkAdapter -Filter 'PhysicalAdapter=TRUE' | Where-Object { $_.NetConnectionID -and ($_.Name + ' ' + $_.NetConnectionID) -notmatch 'Wireless|Wi-?Fi|WLAN|802\.11|Bluetooth|Virtual|VPN|TAP|Miniport' })
Write-Host '  KABEL LAN' -ForegroundColor Cyan
if (-not $lan.Count) { Write-Host '  Komputer ini tidak punya port kabel LAN.' -ForegroundColor Gray }
$lanOk = $false
foreach ($a in $lan) {
  if ($a.NetConnectionStatus -eq 2) {
    $mb = 0; try { $mb = [int]([double]$a.Speed / 1000000) } catch {}
    if ($mb -ge 1000) { OK ('Kabel tersambung, kecepatan ' + $mb + ' Mbps (bagus)'); $lanOk = $true }
    elseif ($mb -ge 100) { OK ('Kabel tersambung, kecepatan ' + $mb + ' Mbps (normal)'); $lanOk = $true }
    elseif ($mb -gt 0) { X ('Kabel tersambung tapi kecepatan hanya ' + $mb + ' Mbps'); Saran 'Tanda kabel LAN / colokan RJ45 / port switch bermasalah.'; Saran 'Coba colokkan ke port lain di switch, atau minta IT ganti kabel.'; $lanOk = $true }
    else { OK 'Kabel tersambung.'; $lanOk = $true }
  } elseif ($a.NetConnectionStatus -eq 7) {
    X 'Kabel LAN TIDAK terdeteksi (lepas atau rusak).'
    Saran 'Cabut-colok kabel di belakang komputer sampai bunyi klik.'
    Saran 'Lampu kecil di port harus menyala. Cek juga ujung kabel di switch/router.'
  } elseif ($a.NetConnectionStatus -eq 0) {
    W ('Port LAN dimatikan (' + $a.NetConnectionID + '). Hubungi IT.')
  }
}
$err = 0
foreach ($p in @(Get-WmiObject Win32_PerfRawData_Tcpip_NetworkInterface | Where-Object { $_.Name -notmatch 'isatap|teredo|loopback|wireless|wi-fi|802' })) { $err += [int64]$p.PacketsReceivedErrors }
if ($lanOk) { if ($err -gt 100) { W ('Ada ' + $err + ' paket data rusak sejak komputer menyala.'); Saran 'Kemungkinan kabel / colokan kurang bagus. Laporkan ke IT bila sering putus.' } else { OK 'Tidak ada paket data rusak.' } }

# ---------- WIFI ----------
$t = @(netsh wlan show interfaces 2>$null)
$ssidLine = $t | Where-Object { $_ -match '^\s*SSID\s*:\s*(.+)$' } | Select-Object -First 1
if ($ssidLine) {
  Write-Host ''
  Write-Host '  WIFI' -ForegroundColor Cyan
  $ssid = ($ssidLine -replace '^\s*SSID\s*:\s*', '').Trim()
  $sig = -1; foreach ($l in $t) { if ($l -match ':\s*(\d{1,3})\s*%\s*$') { $sig = [int]$matches[1]; break } }
  Write-Host ('  Nama WiFi: ' + $ssid + '   Sinyal: ' + $sig + '%')
  if ($sig -ge 70) { OK 'Sinyal WiFi kuat.' }
  elseif ($sig -ge 40) { W 'Sinyal WiFi sedang - bisa putus-putus. Dekatkan ke router.' }
  elseif ($sig -ge 0) { X 'Sinyal WiFi LEMAH. Dekatkan ke router atau pakai kabel LAN.' }
  Set-Content -Path (Join-Path $env:TEMP 'bit_ssid.txt') -Value $ssid -Encoding ASCII
} elseif (-not $lanOk -and -not $lan.Count) {
  Write-Host ''
  X 'Komputer tidak tersambung lewat kabel maupun WiFi.'
}
