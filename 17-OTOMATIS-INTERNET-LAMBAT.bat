@echo off
title Perbaikan Otomatis - Internet Lambat
color 1F
echo ==================================================
echo   PEMERIKSAAN OTOMATIS - INTERNET LAMBAT / PUTUS-PUTUS
echo   Mengukur selama +-1 menit, mohon tunggu...
echo   Aman: hanya mengetes.
echo ==================================================
echo.
set "ALAT_DIR=%~dp0"
powershell -NoProfile -ExecutionPolicy Bypass -Command "$s=[IO.File]::ReadAllText('%~f0'); Invoke-Expression $s.Substring($s.IndexOf('#'+'PSMULAI'))"
echo.
pause
goto :eof

#PSMULAI
function OK($t) { Write-Host ('  [OK] ' + $t) -ForegroundColor Green }
function W($t) { Write-Host ('  [!] ' + $t) -ForegroundColor Yellow }
function X($t) { Write-Host ('  [X] ' + $t) -ForegroundColor Red }
function Saran($t) { Write-Host ('      ' + $t) -ForegroundColor Yellow }
function Ukur($h, $n) {
  $p = New-Object Net.NetworkInformation.Ping; $ok = 0; $tot = 0
  for ($i = 0; $i -lt $n; $i++) { try { $r = $p.Send($h, 1000); if ($r.Status -eq 'Success') { $ok++; $tot += $r.RoundtripTime } } catch {}; Start-Sleep -Milliseconds 300; Write-Host -NoNewline '.' }
  $avg = 0; if ($ok) { $avg = [int]($tot / $ok) }
  return New-Object PSObject -Property @{ Loss = [int](100 * ($n - $ok) / $n); Avg = $avg }
}
$nic = Get-WmiObject Win32_NetworkAdapterConfiguration -Filter 'IPEnabled=TRUE' | Where-Object { $_.DefaultIPGateway } | Select-Object -First 1
$gw = $nic.DefaultIPGateway | Where-Object { $_ -match '^\d+\.' } | Select-Object -First 1
$srv = ''; $srvNama = ''
$cfg = Join-Path $env:ALAT_DIR 'servers.txt'
if (Test-Path $cfg) { foreach ($b in (Get-Content $cfg)) { $t = $b.Trim(); if ($t -eq '' -or $t.StartsWith('#')) { continue }; $k = $t.Split('|'); if ($k.Count -ge 4 -and $k[3].Trim().ToLower() -eq 'server') { $srvNama = $k[0].Trim(); $srv = $k[1].Trim(); break } } }
$lan = @(Get-WmiObject Win32_NetworkAdapter -Filter 'PhysicalAdapter=TRUE' | Where-Object { $_.NetConnectionStatus -eq 2 -and ($_.Name + ' ' + $_.NetConnectionID) -notmatch 'Wireless|Wi-?Fi|WLAN|802\.11|Bluetooth|Virtual|VPN|TAP|Miniport' })
$linkMb = 0; foreach ($a in $lan) { try { $linkMb = [int]([double]$a.Speed / 1000000) } catch {} }
$err = 0; foreach ($q in @(Get-WmiObject Win32_PerfRawData_Tcpip_NetworkInterface | Where-Object { $_.Name -notmatch 'isatap|teredo|loopback|wireless|wi-fi|802' })) { $err += [int64]$q.PacketsReceivedErrors }
$wifi = @(netsh wlan show interfaces 2>$null); $sig = -1
foreach ($l in $wifi) { if ($l -match ':\s*(\d{1,3})\s*%\s*$') { $sig = [int]$matches[1]; break } }
Write-Host -NoNewline '  Router  '; $r = $null; if ($gw) { $r = Ukur $gw 30 }; Write-Host ''
Write-Host -NoNewline '  Internet'; $i = Ukur '8.8.8.8' 30; Write-Host ''
$s = $null; if ($srv) { Write-Host -NoNewline ('  ' + $srvNama + ' '); $s = Ukur $srv 30; Write-Host '' }
Write-Host ''
Write-Host '  ================= HASIL =================' -ForegroundColor Cyan
if ($lan.Count) { if ($linkMb -gt 0 -and $linkMb -lt 100) { X ('Kabel LAN hanya ' + $linkMb + ' Mbps - kabel / port bermasalah') } else { OK ('Kabel LAN tersambung ' + $linkMb + ' Mbps') }; if ($err -gt 100) { W ('Ada ' + $err + ' paket data rusak - kabel / colokan kurang bagus') } }
if ($sig -ge 0) { if ($sig -lt 40) { X ('Sinyal WiFi LEMAH ' + $sig + '%') } elseif ($sig -lt 70) { W ('Sinyal WiFi sedang ' + $sig + '%') } else { OK ('Sinyal WiFi kuat ' + $sig + '%') } }
if ($r) { if ($r.Loss -gt 0) { X ('Koneksi ke router putus ' + $r.Loss + '%') } else { OK ('Koneksi ke router stabil (' + $r.Avg + ' ms)') } }
if ($i.Loss -ge 100) { X 'Internet TIDAK tersambung' } elseif ($i.Loss -gt 0) { X ('Internet putus-putus ' + $i.Loss + '%, jeda ' + $i.Avg + ' ms') } elseif ($i.Avg -gt 150) { W ('Internet lambat, jeda ' + $i.Avg + ' ms') } else { OK ('Internet stabil (' + $i.Avg + ' ms)') }
if ($s) { if ($s.Loss -ge 100) { X ($srvNama + ' tidak merespons') } elseif ($s.Loss -gt 0) { X ($srvNama + ' putus-putus ' + $s.Loss + '%') } else { OK ($srvNama + ' stabil (' + $s.Avg + ' ms)') } }
Write-Host ''
Write-Host '  KESIMPULAN:' -ForegroundColor Cyan
if ($lan.Count -and (($linkMb -gt 0 -and $linkMb -lt 100) -or $err -gt 100)) { Saran 'Penyebab utama: kabel LAN / colokan / port switch kurang bagus. Minta IT cek kabelnya.' }
elseif ($sig -ge 0 -and $sig -lt 40) { Saran 'Penyebab utama: sinyal WiFi lemah. Dekatkan ke router atau pakai kabel LAN.' }
elseif ($r -and $r.Loss -gt 0) { Saran 'Masalah di kabel / WiFi komputer ini ke router. Cek kabel LAN.' }
elseif ($i.Loss -gt 0 -or $i.Avg -gt 150) { Saran 'Internet dari penyedia sedang tidak stabil / lambat.'; Saran 'Cabut LISTRIK modem 30 detik. Kalau berlanjut, laporkan ke IT.' }
elseif ($s -and $s.Loss -gt 0) { Saran 'Internet normal, tetapi jalur ke server kantor (VPN) tidak stabil. Laporkan ke IT.' }
else { Saran 'Koneksi normal saat ini. Lambat mungkin karena banyak yang memakai /'; Saran 'ada unduhan besar. Coba Tes Kecepatan di aplikasi.' }
