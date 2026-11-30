@echo off
title Pantau Koneksi
color 1F
echo ==================================================
echo   PANTAU KONEKSI - internet / aplikasi putus-putus
echo   Mencatat KAPAN dan DI MANA koneksi terputus.
echo   Aman: hanya MENGETES, tidak mengubah apa pun.
echo ==================================================
echo.
echo   Berapa lama dipantau?
echo     1 = 5 menit     2 = 15 menit     3 = 60 menit
echo.
choice /c 123 /n /m "  Pilih 1, 2, atau 3: "
set "MENIT=5"
if errorlevel 2 set "MENIT=15"
if errorlevel 3 set "MENIT=60"
set "ALAT_DIR=%~dp0"
echo.
echo  Memantau %MENIT% menit. Biarkan jendela ini terbuka, boleh tetap bekerja.
echo.
powershell -NoProfile -ExecutionPolicy Bypass -Command "$s=[IO.File]::ReadAllText('%~f0'); Invoke-Expression $s.Substring($s.IndexOf('#'+'PSMULAI'))"
echo.
pause
goto :eof

#PSMULAI
$menit = [int]$env:MENIT
$lap = Join-Path ([Environment]::GetFolderPath('Desktop')) 'Pantau-Koneksi.txt'
$nic = Get-WmiObject Win32_NetworkAdapterConfiguration -Filter 'IPEnabled=TRUE' | Where-Object { $_.DefaultIPGateway } | Select-Object -First 1
$gw = $nic.DefaultIPGateway | Where-Object { $_ -match '^\d+\.\d+\.\d+\.\d+$' } | Select-Object -First 1
$target = @()
if ($gw) { $target += New-Object PSObject -Property @{ Nama = 'Router kantor'; Host = $gw; Putus = 0; Total = 0; Lama = 0; Kini = 0; Maks = 0 } }
$target += New-Object PSObject -Property @{ Nama = 'Internet'; Host = '8.8.8.8'; Putus = 0; Total = 0; Lama = 0; Kini = 0; Maks = 0 }
$cfg = Join-Path $env:ALAT_DIR 'servers.txt'
if (Test-Path $cfg) {
  foreach ($b in (Get-Content $cfg)) {
    $t = $b.Trim(); if ($t -eq '' -or $t.StartsWith('#')) { continue }
    $k = $t.Split('|'); if ($k.Count -lt 2) { continue }
    $j = 'server'; if ($k.Count -ge 4 -and $k[3].Trim()) { $j = $k[3].Trim().ToLower() }
    if ($j -eq 'server' -or $j -eq 'vpn') { $target += New-Object PSObject -Property @{ Nama = $k[0].Trim(); Host = $k[1].Trim(); Putus = 0; Total = 0; Lama = 0; Kini = 0; Maks = 0 }; break }
  }
}
$catat = @('PANTAU KONEKSI - ' + $env:COMPUTERNAME + ' - mulai ' + (Get-Date).ToString('dd/MM/yyyy HH:mm:ss') + ' - ' + $menit + ' menit', '')
$p = New-Object Net.NetworkInformation.Ping
$akhir = (Get-Date).AddMinutes($menit)
while ((Get-Date) -lt $akhir) {
  $baris = '  ' + (Get-Date).ToString('HH:mm:ss') + '  '
  foreach ($x in $target) {
    $ok = $false
    try { $r = $p.Send($x.Host, 1000); $ok = ($r.Status -eq 'Success') } catch {}
    $x.Total = $x.Total + 1
    if ($ok) {
      if ($x.Kini -gt 0) { $catat += ((Get-Date).ToString('HH:mm:ss') + '  ' + $x.Nama + ' TERSAMBUNG lagi setelah putus +-' + ($x.Kini * 2) + ' detik') }
      $x.Kini = 0
    } else {
      if ($x.Kini -eq 0) { $catat += ((Get-Date).ToString('HH:mm:ss') + '  ' + $x.Nama + ' (' + $x.Host + ') PUTUS') }
      $x.Putus = $x.Putus + 1; $x.Kini = $x.Kini + 1; if ($x.Kini -gt $x.Maks) { $x.Maks = $x.Kini }
    }
    $st = 'OK'; if (-not $ok) { $st = 'PUTUS' }
    $baris += $x.Nama + ': ' + $st + '   '
  }
  $sisa = [int](($akhir - (Get-Date)).TotalMinutes) + 1
  Write-Host -NoNewline ("`r" + $baris + ' sisa ' + $sisa + ' mnt   ')
  Start-Sleep -Milliseconds 1500
}
Write-Host ''
Write-Host ''
Write-Host '  ================= HASIL =================' -ForegroundColor Cyan
$catat += ''; $catat += 'RINGKASAN:'
foreach ($x in $target) {
  $pct = 0; if ($x.Total) { $pct = [math]::Round(100 * $x.Putus / $x.Total, 1) }
  $t = '  ' + $x.Nama.PadRight(16) + ' putus ' + $pct + '% dari waktu, terlama +-' + ($x.Maks * 2) + ' detik'
  $c = 'Green'; if ($pct -gt 0) { $c = 'Yellow' }; if ($pct -ge 5) { $c = 'Red' }
  Write-Host $t -ForegroundColor $c; $catat += $t
}
$r = $target | Where-Object { $_.Nama -eq 'Router kantor' } | Select-Object -First 1
$i = $target | Where-Object { $_.Nama -eq 'Internet' } | Select-Object -First 1
$s = $target | Where-Object { $_.Nama -ne 'Router kantor' -and $_.Nama -ne 'Internet' } | Select-Object -First 1
Write-Host ''
if ($r -and $r.Putus -gt 0) { $k = 'Koneksi komputer ke ROUTER yang putus-putus: cek kabel LAN / sinyal WiFi komputer ini.' }
elseif ($i.Putus -gt 0 -and $s -and $s.Putus -gt 0) { $k = 'Internet cabang (dari penyedia) putus-putus. Laporkan ke IT agar dicek ke ISP.' }
elseif ($i.Putus -gt 0) { $k = 'Internet umum putus-putus, tetapi server kantor aman.' }
elseif ($s -and $s.Putus -gt 0) { $k = 'Internet normal, tetapi jalur ke SERVER KANTOR putus-putus (VPN/server). Laporkan ke IT.' }
else { $k = 'Tidak ada koneksi putus selama dipantau. Koneksi stabil.' }
Write-Host ('  KESIMPULAN: ' + $k) -ForegroundColor Cyan
$catat += ''; $catat += ('KESIMPULAN: ' + $k)
Set-Content -Path $lap -Value $catat
Write-Host ''
Write-Host '  Catatan lengkap di Desktop: Pantau-Koneksi.txt - kirim ke IT.' -ForegroundColor Cyan
