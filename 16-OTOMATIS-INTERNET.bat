@echo off
title Perbaikan Otomatis - Internet Mati
color 1F
echo ==================================================
echo   PERBAIKAN OTOMATIS - INTERNET MATI
echo   Memeriksa dan memperbaiki, mohon tunggu...
echo   Aman: router, VPN, dan IP tidak diubah.
echo ==================================================
echo.
powershell -NoProfile -ExecutionPolicy Bypass -Command "$s=[IO.File]::ReadAllText('%~f0'); Invoke-Expression $s.Substring($s.IndexOf('#'+'PSMULAI'))"
echo.
pause
goto :eof

#PSMULAI
function Ping1($h) { try { $r = (New-Object Net.NetworkInformation.Ping).Send($h, 1500); return ($r.Status -eq 'Success') } catch { return $false } }
function Langkah($t) { Write-Host ('  > ' + $t) -ForegroundColor Gray }
function OK($t) { Write-Host ('  [OK] ' + $t) -ForegroundColor Green }
function X($t) { Write-Host ('  [X] ' + $t) -ForegroundColor Red }
function Saran($t) { Write-Host ('      ' + $t) -ForegroundColor Yellow }

Langkah 'Memeriksa kabel LAN...'
$lan = @(Get-WmiObject Win32_NetworkAdapter -Filter 'PhysicalAdapter=TRUE' | Where-Object { $_.NetConnectionID -and ($_.Name + ' ' + $_.NetConnectionID) -notmatch 'Wireless|Wi-?Fi|WLAN|802\.11|Bluetooth|Virtual|VPN|TAP|Miniport' })
$kabelLepas = @($lan | Where-Object { $_.NetConnectionStatus -eq 7 }).Count -gt 0 -and @($lan | Where-Object { $_.NetConnectionStatus -eq 2 }).Count -eq 0
$lambatLink = $false; foreach ($a in $lan) { if ($a.NetConnectionStatus -eq 2) { try { $mb = [double]$a.Speed / 1000000; if ($mb -gt 0 -and $mb -lt 100) { $lambatLink = $true } } catch {} } }
$nic = @(Get-WmiObject Win32_NetworkAdapterConfiguration -Filter 'IPEnabled=TRUE' | Where-Object { $_.IPAddress })
$ip = ''; foreach ($n in $nic) { foreach ($a in $n.IPAddress) { if ($a -match '^\d+\.\d+\.\d+\.\d+$' -and -not $ip) { $ip = $a; $gw = ($n.DefaultIPGateway | Where-Object { $_ -match '^\d+\.' } | Select-Object -First 1) } } }
Langkah 'Membersihkan catatan alamat situs (DNS)...'
ipconfig /flushdns | Out-Null
Langkah 'Mengetes router, internet, dan nama situs...'
$okGw = $false; if ($gw) { $okGw = Ping1 $gw }
$okNet = Ping1 '8.8.8.8'; if (-not $okNet) { $okNet = Ping1 '1.1.1.1' }
$okDns = $false; try { [void][Net.Dns]::GetHostAddresses('google.com'); $okDns = $true } catch {}
$wifi = @(netsh wlan show interfaces 2>$null); $sig = -1
foreach ($l in $wifi) { if ($l -match ':\s*(\d{1,3})\s*%\s*$') { $sig = [int]$matches[1]; break } }

Write-Host ''
Write-Host '  ================= HASIL =================' -ForegroundColor Cyan
if ($kabelLepas) {
  X 'Kabel LAN TIDAK terdeteksi (lepas atau rusak).'
  Saran 'Cabut-colok kabel di belakang komputer sampai bunyi klik. Lampu port harus menyala.'
  Saran 'Cek juga ujung kabel di switch/router. Masih mati? Hubungi IT.'
} elseif (-not $ip) {
  X 'Komputer TIDAK tersambung ke jaringan.'
  Saran 'Cabut lalu colok lagi kabel LAN di belakang komputer sampai bunyi klik,'
  Saran 'atau klik ikon WiFi di pojok kanan bawah lalu pilih WiFi kantor.'
} elseif ($ip -like '169.254.*') {
  X 'Komputer tidak mendapat alamat dari router.'
  Saran 'Cabut LISTRIK router/modem 30 detik, colok lagi, tunggu 5 menit, lalu restart komputer.'
  Saran 'JANGAN tekan tombol RESET di router.'
} elseif (-not $okGw -and -not $okNet) {
  X 'Komputer tidak bisa menghubungi router.'
  Saran 'Cek kabel LAN / WiFi. Tanya rekan: kalau semua komputer mati, router/modem bermasalah.'
} elseif (-not $okNet) {
  OK 'Komputer tersambung ke router.'
  X 'Internet dari penyedia (ISP) PUTUS.'
  Saran 'Cabut LISTRIK modem 30 detik, colok lagi, tunggu 5 menit.'
  Saran 'JANGAN tekan tombol RESET. Kalau tetap mati, hubungi IT.'
} elseif (-not $okDns) {
  OK 'Internet tersambung.'
  X 'Nama situs belum bisa dibuka (DNS) walau sudah dibersihkan.'
  Saran 'Restart komputer. Kalau tetap gagal, hubungi IT.'
} else {
  OK 'Internet NORMAL. Catatan DNS sudah dibersihkan.'
  Saran 'Silakan buka lagi situs / aplikasinya.'
  Saran 'Hanya aplikasi kantor (RDP/SIP) yang gagal? Pakai menu RDP / SIP di aplikasi.'
}
if ($lambatLink) { Write-Host ''; X 'Kecepatan kabel LAN hanya 10 Mbps - kabel / colokan / port switch bermasalah. Laporkan ke IT.' }
if ($sig -ge 0 -and $sig -lt 40) { Write-Host ''; X ('Sinyal WiFi LEMAH (' + $sig + '%). Dekatkan ke router atau pakai kabel LAN.') }
