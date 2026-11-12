@echo off
title Cek Server Kantor
color 1F
mode con cols=100 lines=50 >nul 2>&1
echo ==========================================================
echo   CEK SERVER KANTOR - RDP / SIP / aplikasi tidak terbuka
echo   Aman: hanya MENGETES koneksi, tidak mengubah apa pun
echo ==========================================================
echo.
set "ALAT_DIR=%~dp0"
if exist "%~dp0servers.txt" goto ADA
echo  Daftar server belum ada - file servers.txt tidak ditemukan.
echo  Hubungi IT.
echo.
pause
exit /b
:ADA
if exist "%TEMP%\bantuanit_pantau.txt" del "%TEMP%\bantuanit_pantau.txt"
echo  Mengetes semua server, mohon tunggu 1-2 menit...
echo.
powershell -NoProfile -ExecutionPolicy Bypass -Command "$s=[IO.File]::ReadAllText('%~f0'); Invoke-Expression $s.Substring($s.IndexOf('#'+'PSMULAI'))"
if not exist "%TEMP%\bantuanit_pantau.txt" goto SELESAI
set /p PIP=<"%TEMP%\bantuanit_pantau.txt"
del "%TEMP%\bantuanit_pantau.txt"
echo.
choice /c YN /m "  Untuk IT: pantau terus server %PIP% - ping -t"
if errorlevel 2 goto SELESAI
echo.
echo  Tekan Ctrl+C untuk berhenti.
ping -t %PIP%
:SELESAI
echo.
pause
goto :eof

#PSMULAI
$ErrorActionPreference = 'SilentlyContinue'
$cfg = Join-Path $env:ALAT_DIR 'servers.txt'
$lap = Join-Path ([Environment]::GetFolderPath('Desktop')) 'Laporan-Cek-Server.txt'
$N = 10
$PORT_UMUM = @(3389, 1433, 3306, 80, 443, 445, 8080, 5432, 1521, 22)
Set-Content -Path $lap -Value ('CEK SERVER KANTOR  -  ' + (Get-Date).ToString('dd/MM/yyyy HH:mm') + '  -  ' + $env:COMPUTERNAME)

function Tulis($t, $c) { if (-not $c) { $c = 'White' }; Write-Host $t -ForegroundColor $c; Add-Content -Path $lap -Value $t }

function TesPing($h, $n) {
  $p = New-Object System.Net.NetworkInformation.Ping
  $ok = 0; $tot = 0; $max = 0; $dns = $true
  if ($h -notmatch '^\d+\.\d+\.\d+\.\d+$') { try { [void][Net.Dns]::GetHostAddresses($h) } catch { $dns = $false } }
  if ($dns) {
    for ($i = 0; $i -lt $n; $i++) {
      try { $r = $p.Send($h, 1000); if ($r.Status -eq 'Success') { $ok++; $tot += $r.RoundtripTime; if ($r.RoundtripTime -gt $max) { $max = $r.RoundtripTime } } } catch {}
      Write-Host -NoNewline '.'
    }
  }
  $avg = 0; if ($ok -gt 0) { $avg = [math]::Round($tot / $ok) }
  $loss = 100; if ($n -gt 0 -and $dns) { $loss = [math]::Round(100 * ($n - $ok) / $n) }
  New-Object PSObject -Property @{ Ok = $ok; Loss = $loss; Avg = $avg; Max = $max; Dns = $dns }
}

function TesPort($h, $port) {
  try {
    $c = New-Object Net.Sockets.TcpClient
    $a = $c.BeginConnect($h, [int]$port, $null, $null)
    $w = $a.AsyncWaitHandle.WaitOne(1500, $false)
    $hasil = ($w -and $c.Connected)
    $c.Close()
    return $hasil
  } catch { return $false }
}

function Main {
  # info komputer ini
  $nic = Get-WmiObject Win32_NetworkAdapterConfiguration -Filter 'IPEnabled=TRUE' | Where-Object { $_.DefaultIPGateway } | Select-Object -First 1
  $myip = $nic.IPAddress | Where-Object { $_ -match '^\d+\.\d+\.\d+\.\d+$' } | Select-Object -First 1
  $gw = $nic.DefaultIPGateway | Where-Object { $_ -match '^\d+\.\d+\.\d+\.\d+$' } | Select-Object -First 1
  Tulis ('  Komputer: ' + $env:COMPUTERNAME + '   Alamat: ' + $myip + '   Router: ' + $gw) 'Gray'
  Tulis ''

  # daftar target
  $daftar = @()
  if ($gw) { $daftar += New-Object PSObject -Property @{ Nama = 'Router-kantor'; Host = $gw; Port = ''; Jenis = 'gateway' } }
  foreach ($baris in (Get-Content $cfg)) {
    $t = $baris.Trim()
    if ($t -eq '' -or $t.StartsWith('#')) { continue }
    $k = $t.Split('|')
    if ($k.Count -lt 2) { continue }
    $port = ''; if ($k.Count -ge 3) { $port = $k[2].Trim() }; if ($port -eq '-') { $port = '' }
    $jenis = 'server'; if ($k.Count -ge 4 -and $k[3].Trim() -ne '') { $jenis = $k[3].Trim().ToLower() }
    $daftar += New-Object PSObject -Property @{ Nama = $k[0].Trim(); Host = $k[1].Trim(); Port = $port; Jenis = $jenis }
  }

  $hasil = @()
  foreach ($d in $daftar) {
    Write-Host -NoNewline ('  ' + $d.Nama.PadRight(16) + ' ' + $d.Host.PadRight(17))
    $pg = TesPing $d.Host $N
    $ports = @(); if ($d.Port) { $ports = @($d.Port.Split(',') | ForEach-Object { $_.Trim() } | Where-Object { $_ }) }
    $buka = @(); $tutup = @()
    if ($ports.Count -gt 0) {
      foreach ($pt in $ports) { if (TesPort $d.Host $pt) { $buka += $pt } else { $tutup += $pt } }
    } elseif ($pg.Loss -eq 100 -and $pg.Dns) {
      foreach ($pt in $PORT_UMUM) { if (TesPort $d.Host $pt) { $buka += $pt; break } }
    }
    if (-not $pg.Dns) { $st = 'DNS' }
    elseif ($pg.Loss -eq 100) { if ($buka.Count -gt 0) { $st = 'PINGBLOK' } else { $st = 'MATI' } }
    elseif ($tutup.Count -gt 0) { $st = 'LAYANAN' }
    elseif ($pg.Loss -gt 0) { $st = 'PUTUS' }
    elseif ($pg.Avg -gt 300) { $st = 'LAMBAT' }
    else { $st = 'OK' }

    switch ($st) {
      'OK'       { $txt = '[OK] Normal'; $tek = 'ping ' + $pg.Avg + ' ms'; $c = 'Green' }
      'LAMBAT'   { $txt = '[!] Lambat'; $tek = 'ping rata-rata ' + $pg.Avg + ' ms'; $c = 'Yellow' }
      'PUTUS'    { $txt = '[!] Putus-putus / tidak stabil'; $tek = $pg.Loss + '% RTO, ' + $pg.Avg + ' ms'; $c = 'Yellow' }
      'PINGBLOK' { $txt = '[OK] Aktif'; $tek = 'ping diblokir, port ' + ($buka -join ',') + ' terbuka'; $c = 'Green' }
      'LAYANAN'  { $txt = '[X] Server hidup, tetapi aplikasinya tidak jalan'; $tek = 'port ' + ($tutup -join ',') + ' tertutup'; $c = 'Red' }
      'MATI'     { $txt = '[X] TIDAK MERESPONS'; $tek = 'Request timed out, port tertutup'; $c = 'Red' }
      'DNS'      { $txt = '[X] Nama server tidak dikenali'; $tek = 'DNS gagal'; $c = 'Red' }
    }
    Write-Host ''
    Write-Host ('      ' + $txt) -ForegroundColor $c
    Add-Content -Path $lap -Value ('  ' + $d.Nama.PadRight(16) + ' ' + $d.Host.PadRight(17) + ' ' + $txt + '  (' + $tek + ')')
    $hasil += New-Object PSObject -Property @{ Nama = $d.Nama; Host = $d.Host; Jenis = $d.Jenis; St = $st; Port = ($tutup -join ',') }
  }

  # kesimpulan
  $hidup = { param($x) $x.St -ne 'MATI' -and $x.St -ne 'DNS' }
  $g   = @($hasil | Where-Object { $_.Jenis -eq 'gateway' })
  $net = @($hasil | Where-Object { $_.Jenis -eq 'internet' })
  $vpn = @($hasil | Where-Object { $_.Jenis -eq 'vpn' })
  $srv = @($hasil | Where-Object { $_.Jenis -eq 'server' })
  $adaHidup = @($hasil | Where-Object { & $hidup $_ }).Count -gt 0
  $gOk = ($g.Count -eq 0) -or (@($g | Where-Object { & $hidup $_ }).Count -gt 0) -or $adaHidup
  $netOk = ($net.Count -eq 0) -or (@($net | Where-Object { & $hidup $_ }).Count -gt 0)
  $vpnOk = ($vpn.Count -eq 0) -or (@($vpn | Where-Object { & $hidup $_ }).Count -gt 0)
  $srvHidup = @($srv | Where-Object { & $hidup $_ })
  $srvMati = @($srv | Where-Object { -not (& $hidup $_) })
  $srvLay = @($srv | Where-Object { $_.St -eq 'LAYANAN' })
  $goyang = @($hasil | Where-Object { $_.St -eq 'PUTUS' -or $_.St -eq 'LAMBAT' })

  Tulis ''
  Tulis '  ================= KESIMPULAN =================' 'Cyan'
  $pantau = $null
  if (-not $gOk) {
    Tulis '  [X] Komputer ini TIDAK tersambung ke jaringan kantor.' 'Red'
    Tulis '      Cek kabel LAN / WiFi, lalu restart komputer.' 'Yellow'
  } elseif (-not $netOk -and $srvHidup.Count -eq 0) {
    Tulis '  [X] Internet cabang PUTUS - semua tujuan tidak merespons.' 'Red'
    Tulis '      Cek lampu modem. Matikan modem: cabut LISTRIK 30 detik, colok lagi.' 'Yellow'
    Tulis '      JANGAN tekan tombol RESET di router.' 'Yellow'
  } elseif (-not $vpnOk -and $srvHidup.Count -eq 0) {
    Tulis '  [X] Internet JALAN, tetapi jalur VPN ke kantor pusat PUTUS.' 'Red'
    Tulis '      Semua server pusat tidak terjangkau. Hubungi IT.' 'Yellow'
    $pantau = $vpn[0].Host
  } elseif ($srv.Count -gt 0 -and $srvHidup.Count -eq 0) {
    Tulis '  [X] SEMUA server kantor tidak terjangkau.' 'Red'
    Tulis '      Kemungkinan jalur VPN atau jaringan pusat bermasalah. Hubungi IT.' 'Yellow'
    $pantau = $srv[0].Host
  } elseif ($srvMati.Count -gt 0 -or $srvLay.Count -gt 0) {
    Tulis '  [OK] Internet dan jalur VPN ke pusat NORMAL.' 'Green'
    foreach ($s in $srvMati) {
      Tulis ('  [X] ' + $s.Nama + ' - ' + $s.Host + ' TIDAK MERESPONS.') 'Red'
      if (-not $pantau) { $pantau = $s.Host }
    }
    foreach ($s in $srvLay) { Tulis ('  [X] ' + $s.Nama + ' hidup, tetapi layanan port ' + $s.Port + ' tidak jalan.') 'Red' }
    Tulis '      Masalah ada di server tersebut, BUKAN di komputer atau jaringan cabang.' 'Yellow'
    Tulis '      Aplikasi / RDP yang memakai server itu tidak akan bisa dibuka.' 'Yellow'
    Tulis '      Hubungi IT pusat dan kirim laporan ini.' 'Yellow'
  } elseif ($goyang.Count -gt 0) {
    Tulis '  [!] Semua server terjangkau, tetapi koneksi TIDAK STABIL / lambat ke:' 'Yellow'
    foreach ($s in $goyang) { Tulis ('      - ' + $s.Nama + ' ' + $s.Host) 'Yellow' }
    Tulis '      Aplikasi bisa terputus-putus. Laporkan ke IT bila berlanjut.' 'Yellow'
    $pantau = $goyang[0].Host
  } else {
    Tulis '  [OK] Semua server NORMAL.' 'Green'
    Tulis '      Jika RDP / aplikasi tetap tidak terbuka, masalahnya ada di aplikasi' 'Yellow'
    Tulis '      atau akun - cari pesan errornya di menu KAMUS ERROR.' 'Yellow'
  }
  Tulis ''
  Tulis '  Laporan tersimpan di Desktop: Laporan-Cek-Server.txt' 'Cyan'
  if ($pantau) { Set-Content -Path (Join-Path $env:TEMP 'bantuanit_pantau.txt') -Value $pantau -Encoding ASCII }
}
Main
