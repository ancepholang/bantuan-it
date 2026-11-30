@echo off
title Perbaikan Otomatis - RDP / SIP
color 1F
mode con cols=100 lines=45 >nul 2>&1
echo ==================================================
echo   PERBAIKAN OTOMATIS - RDP / SIP TIDAK TERBUKA
echo   Mengecek server kantor, lalu memperbaiki RDP bila
echo   servernya normal. Mohon tunggu 1-2 menit...
echo   Aman: daftar server dan password RDP tidak dihapus.
echo ==================================================
echo.
set "ALAT_DIR=%~dp0"
if exist "%TEMP%\bit_rdpok.txt" del "%TEMP%\bit_rdpok.txt"
powershell -NoProfile -ExecutionPolicy Bypass -Command "$s=[IO.File]::ReadAllText('%~f0'); Invoke-Expression $s.Substring($s.IndexOf('#'+'PSMULAI'))"
if not exist "%TEMP%\bit_rdpok.txt" goto SELESAI
del "%TEMP%\bit_rdpok.txt"
echo.
echo  Server normal - memperbaiki Remote Desktop di komputer ini...
taskkill /f /im mstsc.exe >nul 2>&1
taskkill /f /im msrdc.exe >nul 2>&1
timeout /t 2 /nobreak >nul
if exist "%LOCALAPPDATA%\Microsoft\Terminal Server Client\Cache" del /f /q "%LOCALAPPDATA%\Microsoft\Terminal Server Client\Cache\*" >nul 2>&1
ipconfig /flushdns >nul
echo  [OK] Remote Desktop dibersihkan. Silakan buka lagi RDP / SIP.
:SELESAI
echo.
pause
goto :eof

#PSMULAI
function TesPing($h) { $p = New-Object Net.NetworkInformation.Ping; $ok = 0; $tot = 0; for ($i = 0; $i -lt 4; $i++) { try { $r = $p.Send($h, 1000); if ($r.Status -eq 'Success') { $ok++; $tot += $r.RoundtripTime } } catch {} }; return $ok }
function TesPort($h, $port) { try { $c = New-Object Net.Sockets.TcpClient; $a = $c.BeginConnect($h, [int]$port, $null, $null); $w = $a.AsyncWaitHandle.WaitOne(1000, $false) -and $c.Connected; $c.Close(); return [bool]$w } catch { return $false } }
$cfg = Join-Path $env:ALAT_DIR 'servers.txt'
if (-not (Test-Path $cfg)) { Write-Host '  Daftar server belum ada. Hubungi IT.' -ForegroundColor Yellow; return }
$net = $false; try { $net = ((New-Object Net.NetworkInformation.Ping).Send('8.8.8.8', 1500).Status -eq 'Success') } catch {}
$mati = @(); $hidup = 0; $vpnMati = $false
foreach ($b in (Get-Content $cfg)) {
  $t = $b.Trim(); if ($t -eq '' -or $t.StartsWith('#')) { continue }
  $k = $t.Split('|'); if ($k.Count -lt 2) { continue }
  $j = 'server'; if ($k.Count -ge 4 -and $k[3].Trim()) { $j = $k[3].Trim().ToLower() }
  if ($j -ne 'server' -and $j -ne 'vpn') { continue }
  $nama = $k[0].Trim(); $h = $k[1].Trim(); $port = ''; if ($k.Count -ge 3) { $port = $k[2].Trim() }; if ($port -eq '-') { $port = '' }
  Write-Host -NoNewline ('  ' + $nama.PadRight(16) + ' ')
  $ok = (TesPing $h) -gt 0
  if (-not $ok) { foreach ($pt in (@($port, 3389, 1433, 3306, 443) | Where-Object { $_ })) { if (TesPort $h $pt) { $ok = $true; break } } }
  elseif ($port) { foreach ($pt in $port.Split(',')) { if (-not (TesPort $h $pt.Trim())) { $ok = $false } } }
  if ($ok) { Write-Host 'Normal' -ForegroundColor Green; if ($j -eq 'server') { $hidup++ } }
  else { Write-Host 'TIDAK MERESPONS' -ForegroundColor Red; $mati += $nama; if ($j -eq 'vpn') { $vpnMati = $true } }
}
Write-Host ''
Write-Host '  ================= HASIL =================' -ForegroundColor Cyan
if (-not $net -and $hidup -eq 0) {
  Write-Host '  [X] Internet komputer / cabang ini PUTUS.' -ForegroundColor Red
  Write-Host '      Pakai menu "Internet mati" di aplikasi.' -ForegroundColor Yellow
} elseif ($hidup -eq 0) {
  Write-Host '  [X] Internet jalan, tetapi SEMUA server kantor tidak terjangkau.' -ForegroundColor Red
  Write-Host '      Jalur VPN ke pusat kemungkinan putus. Hubungi IT, jangan ubah router.' -ForegroundColor Yellow
} elseif ($mati.Count -gt 0) {
  Write-Host ('  [X] Server bermasalah: ' + ($mati -join ', ')) -ForegroundColor Red
  Write-Host '      Masalah ada di server, BUKAN di komputer ini.' -ForegroundColor Yellow
  Write-Host '      Hubungi IT pusat. Aplikasi yang memakai server itu belum bisa dibuka.' -ForegroundColor Yellow
} else {
  Write-Host '  [OK] Semua server kantor NORMAL.' -ForegroundColor Green
  Set-Content -Path (Join-Path $env:TEMP 'bit_rdpok.txt') -Value 'ok'
}
