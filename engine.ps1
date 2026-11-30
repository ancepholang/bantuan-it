# ==========================================================
#  Bantuan IT - mesin diagnosa  (by Ance Pholang)
#  Kompatibel PowerShell 2.0 (Windows 7) s/d Windows 11.
#  Dipanggil tersembunyi oleh aplikasi:  -Act <aksi> -Out <file> [-Arg <nilai>]
#  Hasil ditulis sebagai JSON (Unicode) ke <file>, lalu <file>.done
# ==========================================================
param([string]$Act = '', [string]$Out = '', [string]$Arg = '')
$ErrorActionPreference = 'SilentlyContinue'
$ALAT = Split-Path -Parent $MyInvocation.MyCommand.Path
$ROOT = Split-Path -Parent $ALAT
$INV = [Globalization.CultureInfo]::InvariantCulture

# ---------------- JSON (PowerShell 2.0 tidak punya ConvertTo-Json) ----------------
function J($v) {
  if ($null -eq $v) { return 'null' }
  if ($v -is [bool]) { if ($v) { return 'true' } else { return 'false' } }
  if ($v -is [int] -or $v -is [long] -or $v -is [double] -or $v -is [single] -or $v -is [decimal] -or $v -is [uint32] -or $v -is [uint64] -or $v -is [int16] -or $v -is [uint16] -or $v -is [byte]) { return $v.ToString($INV) }
  if ($v -is [hashtable]) {
    $p = @(); foreach ($k in $v.Keys) { $p += (J ([string]$k)) + ':' + (J $v[$k]) }
    return '{' + ($p -join ',') + '}'
  }
  if ($v -is [array] -or $v -is [Collections.ArrayList]) {
    $p = @(); foreach ($x in $v) { $p += (J $x) }
    return '[' + ($p -join ',') + ']'
  }
  $s = [string]$v
  $s = $s.Replace('\', '\\').Replace('"', '\"').Replace("`r", '\r').Replace("`n", '\n').Replace("`t", '\t')
  $s = [regex]::Replace($s, '[\x00-\x1f]', ' ')
  return '"' + $s + '"'
}
function Selesai($obj) {
  if (-not $Out) { Write-Output (J $obj); return }
  [IO.File]::WriteAllText($Out, (J $obj), [Text.Encoding]::Unicode)
  [IO.File]::WriteAllText($Out + '.done', 'ok')
}

# ---------------- utilitas ----------------
function Pengaturan {
  $h = @{ github = ''; folder = '' }
  $f = Join-Path $ALAT 'pengaturan.txt'
  if (-not (Test-Path $f)) { $f = Join-Path $ROOT 'pengaturan.txt' }
  if (Test-Path $f) {
    foreach ($b in (Get-Content $f)) {
      $t = $b.Trim(); if ($t -eq '' -or $t.StartsWith('#')) { continue }
      $i = $t.IndexOf('='); if ($i -lt 1) { continue }
      $h[$t.Substring(0, $i).Trim().ToLower()] = $t.Substring($i + 1).Trim()
    }
  }
  return $h
}
function Nic {
  $all = @(Get-WmiObject Win32_NetworkAdapterConfiguration -Filter 'IPEnabled=TRUE')
  $n = $all | Where-Object { $_.DefaultIPGateway } | Select-Object -First 1
  if (-not $n) { $n = $all | Select-Object -First 1 }
  return $n
}
function IPv4($list) { return ($list | Where-Object { $_ -match '^\d+\.\d+\.\d+\.\d+$' } | Select-Object -First 1) }
function PingSekali($h, $ms) {
  try { $r = (New-Object Net.NetworkInformation.Ping).Send($h, $ms); if ($r.Status -eq 'Success') { return [int]$r.RoundtripTime } } catch {}
  return -1
}
function TesPort($h, $port, $ms) {
  try {
    $c = New-Object Net.Sockets.TcpClient
    $a = $c.BeginConnect($h, [int]$port, $null, $null)
    $ok = $a.AsyncWaitHandle.WaitOne($ms, $false) -and $c.Connected
    $c.Close(); return [bool]$ok
  } catch { return $false }
}
function Tls12 { try { [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]3072 -bor [Net.SecurityProtocolType]768 -bor [Net.SecurityProtocolType]192 } catch {} }

# ================= AKSI =================

# --- Dashboard server: ping + port semua server di servers.txt ---
function Aksi-Ping {
  $nic = Nic; $gw = IPv4 $nic.DefaultIPGateway; $me = IPv4 $nic.IPAddress
  $daftar = @()
  if ($gw) { $daftar += @{ nama = 'Gateway'; host = $gw; port = ''; jenis = 'gateway' } }
  $cfg = Join-Path $ALAT 'servers.txt'
  if (Test-Path $cfg) {
    foreach ($b in (Get-Content $cfg)) {
      $t = $b.Trim(); if ($t -eq '' -or $t.StartsWith('#')) { continue }
      $k = $t.Split('|'); if ($k.Count -lt 2) { continue }
      $port = ''; if ($k.Count -ge 3) { $port = $k[2].Trim() }; if ($port -eq '-') { $port = '' }
      $jenis = 'server'; if ($k.Count -ge 4 -and $k[3].Trim()) { $jenis = $k[3].Trim().ToLower() }
      $daftar += @{ nama = $k[0].Trim(); host = $k[1].Trim(); port = $port; jenis = $jenis }
    }
  }
  $hasil = @()
  foreach ($d in $daftar) {
    $ok = 0; $tot = 0; $n = 3
    for ($i = 0; $i -lt $n; $i++) { $r = PingSekali $d.host 1000; if ($r -ge 0) { $ok++; $tot += $r } }
    $avg = 0; if ($ok) { $avg = [int][math]::Round($tot / $ok) }
    $loss = [int][math]::Round(100 * ($n - $ok) / $n)
    $buka = @(); $tutup = @()
    if ($d.port) {
      foreach ($pt in $d.port.Split(',')) { $pt = $pt.Trim(); if (-not $pt) { continue }; if (TesPort $d.host $pt 1200) { $buka += $pt } else { $tutup += $pt } }
    } elseif ($ok -eq 0) {
      foreach ($pt in @(3389, 1433, 3306, 443, 80, 445)) { if (TesPort $d.host $pt 700) { $buka += [string]$pt; break } }
    }
    if ($ok -eq 0) { if ($buka.Count) { $st = 'pingblok' } else { $st = 'mati' } }
    elseif ($tutup.Count) { $st = 'layanan' }
    elseif ($loss -gt 0) { $st = 'putus' }
    elseif ($avg -gt 300) { $st = 'lambat' }
    else { $st = 'ok' }
    $hasil += @{ nama = $d.nama; host = $d.host; jenis = $d.jenis; st = $st; ms = $avg; loss = $loss; buka = ($buka -join ','); tutup = ($tutup -join ',') }
  }
  Selesai @{ host = $env:COMPUTERNAME; ip = $me; gw = $gw; waktu = (Get-Date).ToString('HH:mm:ss'); data = $hasil }
}

# --- IP scanner jaringan lokal (/24) ---
function Aksi-Scan {
  $nic = Nic; $me = IPv4 $nic.IPAddress; $gw = IPv4 $nic.DefaultIPGateway
  if (-not $me) { Selesai @{ error = 'Komputer ini tidak punya alamat IP.' }; return }
  $o = $me.Split('.'); $pre = $o[0] + '.' + $o[1] + '.' + $o[2] + '.'
  $pool = [runspacefactory]::CreateRunspacePool(1, 64); $pool.Open()
  $sb = {
    param($ip)
    try { $r = (New-Object Net.NetworkInformation.Ping).Send($ip, 600) } catch { return }
    if ($r.Status -ne 'Success') { return }
    $nm = ''
    try { $ar = [Net.Dns]::BeginGetHostEntry($ip, $null, $null); if ($ar.AsyncWaitHandle.WaitOne(1500, $false)) { $nm = [Net.Dns]::EndGetHostEntry($ar).HostName } } catch {}
    if ($nm -eq $ip) { $nm = '' }
    return ($ip + '|' + $r.RoundtripTime + '|' + $nm)
  }
  $jobs = @()
  for ($i = 1; $i -le 254; $i++) {
    $ps = [powershell]::Create(); $ps.RunspacePool = $pool
    [void]$ps.AddScript($sb).AddArgument($pre + $i)
    $jobs += New-Object PSObject -Property @{ P = $ps; H = $ps.BeginInvoke() }
  }
  $hidup = @{}
  foreach ($j in $jobs) { foreach ($x in $j.P.EndInvoke($j.H)) { if ($x) { $hidup[$x.Split('|')[0]] = $x } }; $j.P.Dispose() }
  $pool.Close()
  $mac = @{}
  foreach ($l in (arp -a)) { if ($l -match '^\s*(\d+\.\d+\.\d+\.\d+)\s+([0-9a-fA-F-]{17})') { $mac[$matches[1]] = $matches[2].ToUpper() } }
  $list = @()
  foreach ($k in ($hidup.Keys | Sort-Object { [int]($_.Split('.')[3]) })) {
    $f = $hidup[$k].Split('|')
    $list += @{ ip = $f[0]; ms = [int]$f[1]; nama = $f[2]; mac = [string]$mac[$f[0]]; saya = ($f[0] -eq $me); gw = ($f[0] -eq $gw) }
  }
  Selesai @{ jaringan = ($pre + '0/24'); ip = $me; gw = $gw; data = $list }
}

# --- Traceroute ---
function Aksi-Trace {
  $h = $Arg.Trim()
  if ($h -notmatch '^[A-Za-z0-9.\-]{1,100}$') { Selesai @{ error = 'Alamat tidak valid.' }; return }
  $out = tracert -d -h 20 -w 900 $h
  $hops = @(); $ip = ''
  foreach ($l in $out) {
    if ($l -match '^\s*(\d+)\s+(.+)$') {
      $n = [int]$matches[1]; $rest = $matches[2]
      $t = @([regex]::Matches($rest, '(<?\d+)\s*ms') | ForEach-Object { [int]($_.Groups[1].Value.Replace('<', '')) })
      $a = [regex]::Matches($rest, '\d{1,3}(\.\d{1,3}){3}')
      $hip = ''; if ($a.Count) { $hip = $a[$a.Count - 1].Value }
      $avg = -1; if ($t.Count) { $avg = [int](($t | Measure-Object -Average).Average) }
      $hops += @{ n = $n; ip = $hip; ms = $avg; rto = ($t.Count -eq 0) }
    } elseif (-not $ip -and $l -match '\[(\d{1,3}(\.\d{1,3}){3})\]') { $ip = $matches[1] }
  }
  if (-not $ip) { $ip = $h }
  Selesai @{ target = $h; ip = $ip; data = $hops; sampai = (@($hops | Where-Object { $_.ip -eq $ip }).Count -gt 0) }
}

# --- Cek keamanan Windows ---
function Aksi-Keamanan {
  $script:it = @()
  function Tambah($nama, $st, $det, $saran) { $script:it += @{ nama = $nama; st = $st; det = $det; saran = $saran } }
  $os = Get-WmiObject Win32_OperatingSystem
  $cap = [string]$os.Caption; $build = [int]$os.BuildNumber

  # versi Windows
  if ($cap -match 'Windows (XP|Vista|7|8)\b' -or $cap -match 'Server 20(03|08|12)') {
    Tambah 'Versi Windows' 'bad' ($cap + ' sudah tidak mendapat update keamanan dari Microsoft.') 'Rencanakan upgrade ke Windows 10/11 atau ganti komputer.'
  } elseif ($cap -match 'Windows 10') {
    Tambah 'Versi Windows' 'warn' ($cap + ' (build ' + $build + '). Dukungan keamanan Windows 10 berakhir Oktober 2025, kecuali ikut program ESU.') 'Rencanakan upgrade ke Windows 11 bila hardware mendukung.'
  } else { Tambah 'Versi Windows' 'ok' ($cap + ' (build ' + $build + ')') '' }

  # firewall (registry, tidak bergantung bahasa Windows)
  $base = 'HKLM:\SYSTEM\CurrentControlSet\Services\SharedAccess\Parameters\FirewallPolicy'
  $pol = 'HKLM:\SOFTWARE\Policies\Microsoft\WindowsFirewall'
  $mati = @()
  foreach ($p in @(@('DomainProfile', 'Domain'), @('StandardProfile', 'Private'), @('PublicProfile', 'Public'))) {
    $v = (Get-ItemProperty (Join-Path $pol $p[0])).EnableFirewall
    if ($null -eq $v) { $v = (Get-ItemProperty (Join-Path $base $p[0])).EnableFirewall }
    if ($v -eq 0) { $mati += $p[1] }
  }
  $fwsvc = Get-WmiObject Win32_Service -Filter "Name='MpsSvc'"
  if ($fwsvc -and $fwsvc.State -ne 'Running') { Tambah 'Pelindung jaringan (Firewall)' 'bad' 'Layanan Firewall tidak berjalan.' 'IT: aktifkan layanan Windows Defender Firewall.' }
  elseif ($mati.Count -eq 3) { Tambah 'Pelindung jaringan (Firewall)' 'bad' 'Firewall MATI di semua profil.' 'IT: nyalakan firewall (kecuali ada firewall lain yang dikelola IT).' }
  elseif ($mati.Count) { Tambah 'Pelindung jaringan (Firewall)' 'warn' ('Firewall mati di profil: ' + ($mati -join ', ')) 'IT: periksa apakah memang disengaja.' }
  else { Tambah 'Pelindung jaringan (Firewall)' 'ok' 'Firewall aktif di semua profil.' '' }

  # antivirus
  $av = @(Get-WmiObject -Namespace root\SecurityCenter2 -Class AntiVirusProduct)
  if ($av.Count -eq 0) {
    Tambah 'Antivirus' 'warn' 'Status antivirus tidak bisa dibaca (umum di Windows Server).' 'IT: periksa antivirus secara manual.'
  } else {
    $aktif = @(); $lama = @(); $nonaktif = @()
    foreach ($a in $av) {
      $hx = '{0:X6}' -f [int]$a.productState
      $on = @('10', '11') -contains $hx.Substring(2, 2)
      $upd = $hx.Substring(4, 2) -eq '00'
      if ($on) { $aktif += $a.displayName; if (-not $upd) { $lama += $a.displayName } } else { $nonaktif += $a.displayName }
    }
    if (-not $aktif.Count) { Tambah 'Antivirus' 'bad' ('Tidak ada antivirus yang aktif. Terdeteksi: ' + ($nonaktif -join ', ')) 'Hubungi IT segera.' }
    elseif ($lama.Count) { Tambah 'Antivirus' 'warn' ('Aktif tetapi database virus belum diperbarui: ' + ($lama -join ', ')) 'Pastikan internet tersambung lalu update antivirus.' }
    else { Tambah 'Antivirus' 'ok' ('Aktif & terbaru: ' + ($aktif -join ', ')) '' }
  }

  # windows update
  $wu = Get-WmiObject Win32_Service -Filter "Name='wuauserv'"
  $hf = @(Get-HotFix | Where-Object { $_.InstalledOn } | Sort-Object InstalledOn -Descending)
  $hari = -1; if ($hf.Count) { try { $hari = [int]((Get-Date) - [datetime]$hf[0].InstalledOn).TotalDays } catch {} }
  if ($wu -and $wu.StartMode -eq 'Disabled') { Tambah 'Update Windows' 'bad' 'Layanan Windows Update DIMATIKAN.' 'IT: aktifkan kembali agar komputer mendapat perbaikan keamanan.' }
  elseif ($hari -gt 60) { Tambah 'Update Windows' 'warn' ('Update terakhir terpasang ' + $hari + ' hari lalu.') 'Jalankan Windows Update.' }
  elseif ($hari -ge 0) { Tambah 'Update Windows' 'ok' ('Update terakhir ' + $hari + ' hari lalu.') '' }
  else { Tambah 'Update Windows' 'warn' 'Riwayat update tidak terbaca.' 'IT: periksa Windows Update.' }

  # UAC
  $uac = (Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System').EnableLUA
  if ($uac -eq 0) { Tambah 'Izin aplikasi (UAC)' 'warn' 'UAC dimatikan - program bisa berjalan dengan hak penuh tanpa izin.' 'IT: aktifkan kembali UAC.' }
  else { Tambah 'Izin aplikasi (UAC)' 'ok' 'UAC aktif.' '' }

  # disk C
  $c = Get-WmiObject Win32_LogicalDisk -Filter "DeviceID='C:'"
  if ($c -and $c.Size) {
    $pct = [int](100 * $c.FreeSpace / $c.Size); $gb = [math]::Round($c.FreeSpace / 1GB, 1)
    if ($pct -lt 10) { Tambah 'Ruang disk C:' 'bad' ('Sisa ' + $gb + ' GB (' + $pct + '%).') 'Bersihkan file sementara; hubungi IT.' }
    elseif ($pct -lt 20) { Tambah 'Ruang disk C:' 'warn' ('Sisa ' + $gb + ' GB (' + $pct + '%).') 'Hapus file yang tidak perlu.' }
    else { Tambah 'Ruang disk C:' 'ok' ('Sisa ' + $gb + ' GB (' + $pct + '%).') '' }
  }

  # uptime
  $boot = $os.ConvertToDateTime($os.LastBootUpTime); $up = (Get-Date) - $boot
  if ($up.TotalDays -gt 7) { Tambah 'Restart terakhir' 'warn' ('Komputer menyala terus ' + [int]$up.TotalDays + ' hari.') 'Restart komputer agar update terpasang & lebih ringan.' }
  else { Tambah 'Restart terakhir' 'ok' ('Menyala ' + [int]$up.TotalDays + ' hari ' + $up.Hours + ' jam.') '' }

  # RDP masuk ke komputer ini
  $rdp = (Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\Terminal Server').fDenyTSConnections
  if ($rdp -eq 0) { Tambah 'Akses remote ke komputer ini' 'info' 'Komputer ini bisa diremote lewat RDP.' 'Pastikan memang dibutuhkan IT dan password kuat.' }
  else { Tambah 'Akses remote ke komputer ini' 'ok' 'Tidak menerima RDP dari luar.' '' }

  Selesai @{ data = $script:it }
}

# --- Info sistem ---
function Aksi-Sysinfo {
  $os = Get-WmiObject Win32_OperatingSystem; $cs = Get-WmiObject Win32_ComputerSystem
  $cpu = Get-WmiObject Win32_Processor | Select-Object -First 1; $bios = Get-WmiObject Win32_BIOS
  $nic = Nic
  $boot = $os.ConvertToDateTime($os.LastBootUpTime); $up = (Get-Date) - $boot
  $disk = @(); foreach ($d in @(Get-WmiObject Win32_LogicalDisk -Filter 'DriveType=3')) { $disk += ($d.DeviceID + ' ' + [math]::Round($d.FreeSpace / 1GB, 1) + ' GB kosong dari ' + [math]::Round($d.Size / 1GB) + ' GB') }
  $any = ''
  foreach ($f in @("$env:ProgramData\AnyDesk\system.conf", "$env:APPDATA\AnyDesk\system.conf")) {
    if (Test-Path $f) { foreach ($l in (Get-Content $f)) { if ($l -match '^ad\.anynet\.id=(\d+)') { $any = $matches[1] } } }
    if ($any) { break }
  }
  $arch = '32-bit'; if ($env:PROCESSOR_ARCHITECTURE -eq 'AMD64' -or $env:PROCESSOR_ARCHITEW6432 -eq 'AMD64') { $arch = '64-bit' }
  $ram = [math]::Round($cs.TotalPhysicalMemory / 1GB, 1); $free = [math]::Round($os.FreePhysicalMemory / 1MB, 1)
  $dom = $cs.Domain; if (-not $cs.PartOfDomain) { $dom = $cs.Workgroup + ' (workgroup)' }
  $data = @(
    @{ k = 'Nama komputer'; v = $env:COMPUTERNAME },
    @{ k = 'Pengguna'; v = $env:USERDOMAIN + '\' + $env:USERNAME },
    @{ k = 'Domain'; v = [string]$dom },
    @{ k = 'Alamat IP'; v = [string](IPv4 $nic.IPAddress) },
    @{ k = 'Gateway'; v = [string](IPv4 $nic.DefaultIPGateway) },
    @{ k = 'DNS'; v = (($nic.DNSServerSearchOrder | Where-Object { $_ }) -join ', ') },
    @{ k = 'MAC'; v = [string]$nic.MACAddress },
    @{ k = 'DHCP'; v = $(if ($nic.DHCPEnabled) { 'Ya (otomatis)' } else { 'Tidak (IP statis)' }) },
    @{ k = 'Windows'; v = ([string]$os.Caption).Trim() + ' ' + $arch + ' (build ' + $os.BuildNumber + ')' },
    @{ k = 'Prosesor'; v = ([string]$cpu.Name).Trim() + ' (' + $cpu.NumberOfCores + ' core)' },
    @{ k = 'RAM'; v = ([string]$ram + ' GB, terpakai ' + [math]::Round($ram - $free, 1) + ' GB') },
    @{ k = 'Disk'; v = ($disk -join '; ') },
    @{ k = 'Menyala sejak'; v = $boot.ToString('dd/MM/yyyy HH:mm') + ' (' + [int]$up.TotalDays + ' hari ' + $up.Hours + ' jam)' },
    @{ k = 'Merek / model'; v = ([string]$cs.Manufacturer).Trim() + ' ' + ([string]$cs.Model).Trim() },
    @{ k = 'Nomor seri'; v = ([string]$bios.SerialNumber).Trim() },
    @{ k = 'ID AnyDesk'; v = $(if ($any) { $any } else { '-' }) }
  )
  Selesai @{ data = $data }
}

# --- Daftar aplikasi terpasang ---
function Aksi-Apps {
  $keys = @('HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*', 'HKLM:\SOFTWARE\Wow6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*', 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*')
  $seen = @{}; $list = @()
  foreach ($k in $keys) {
    foreach ($a in @(Get-ItemProperty $k)) {
      $n = [string]$a.DisplayName
      if (-not $n -or $a.SystemComponent -eq 1 -or $a.ParentKeyName -or $n -match '^(Security Update|Update for|Hotfix for)') { continue }
      $id = $n + '|' + $a.DisplayVersion; if ($seen[$id]) { continue }; $seen[$id] = 1
      $tgl = [string]$a.InstallDate; if ($tgl -match '^(\d{4})(\d{2})(\d{2})$') { $tgl = $matches[3] + '/' + $matches[2] + '/' + $matches[1] }
      $list += @{ n = $n.Trim(); v = [string]$a.DisplayVersion; p = ([string]$a.Publisher).Trim(); d = $tgl }
    }
  }
  $list = @($list | Sort-Object { $_.n })
  $f = Join-Path ([Environment]::GetFolderPath('Desktop')) 'Daftar-Aplikasi.txt'
  $txt = @('DAFTAR APLIKASI - ' + $env:COMPUTERNAME + ' - ' + (Get-Date).ToString('dd/MM/yyyy HH:mm'), '')
  foreach ($x in $list) { $txt += ($x.n + '  |  ' + $x.v + '  |  ' + $x.p) }
  Set-Content -Path $f -Value $txt
  Selesai @{ data = $list; file = $f }
}


# --- Tes jalur kantor: kualitas ke router, internet, VPN, dan tiap server (untuk RDP/SIP) ---
function Aksi-Jalur {
  $nic = Nic; $gw = IPv4 $nic.DefaultIPGateway; $me = IPv4 $nic.IPAddress
  $daftar = @()
  if ($gw) { $daftar += ('Router kantor|' + $gw + '||gateway') }
  $daftar += 'Internet|8.8.8.8||internet'
  $cfg = Join-Path $ALAT 'servers.txt'
  if (Test-Path $cfg) {
    foreach ($b in (Get-Content $cfg)) {
      $t = $b.Trim(); if ($t -eq '' -or $t.StartsWith('#')) { continue }
      $k = $t.Split('|'); if ($k.Count -lt 2) { continue }
      $j = 'server'; if ($k.Count -ge 4 -and $k[3].Trim()) { $j = $k[3].Trim().ToLower() }
      if ($j -eq 'internet') { continue }
      $port = ''; if ($k.Count -ge 3) { $port = $k[2].Trim() }; if ($port -eq '-') { $port = '' }
      $daftar += ($k[0].Trim() + '|' + $k[1].Trim() + '|' + $port + '|' + $j)
    }
  }
  $sb = {
    param($baris)
    $f = $baris.Split('|'); $nama = $f[0]; $h = $f[1]; $port = $f[2]; $jenis = $f[3]
    $p = New-Object Net.NetworkInformation.Ping
    $n = 20; $ok = 0; $rt = @()
    for ($i = 0; $i -lt $n; $i++) {
      try { $r = $p.Send($h, 1000); if ($r.Status -eq 'Success') { $ok++; $rt += [int]$r.RoundtripTime } } catch {}
      Start-Sleep -Milliseconds 150
    }
    $loss = [int](100 * ($n - $ok) / $n); $avg = -1; $min = -1; $max = -1; $jit = 0
    if ($rt.Count) {
      $avg = [int](($rt | Measure-Object -Average).Average); $min = ($rt | Measure-Object -Minimum).Minimum; $max = ($rt | Measure-Object -Maximum).Maximum
      if ($rt.Count -gt 1) { $d = 0; for ($i = 1; $i -lt $rt.Count; $i++) { $d += [math]::Abs($rt[$i] - $rt[$i - 1]) }; $jit = [int]($d / ($rt.Count - 1)) }
    }
    # waktu sambung TCP ke port layanan (RDP / database / aplikasi)
    $tcpPort = ''; $tcpAvg = -1; $tcpGagal = 0
    if ($jenis -eq 'server' -or $jenis -eq 'vpn') {
      $calon = @(); if ($port) { $calon += $port.Split(',')[0].Trim() } else { $calon = @('3389', '1433', '3306', '443', '80') }
      foreach ($c in $calon) {
        try { $tc = New-Object Net.Sockets.TcpClient; $a = $tc.BeginConnect($h, [int]$c, $null, $null); $w = $a.AsyncWaitHandle.WaitOne(1500, $false) -and $tc.Connected; $tc.Close() } catch { $w = $false }
        if ($w) { $tcpPort = $c; break }
        if ($port) { $tcpPort = $c; break }
      }
      if ($tcpPort) {
        $tt = @()
        for ($i = 0; $i -lt 5; $i++) {
          $sw = [Diagnostics.Stopwatch]::StartNew()
          try { $tc = New-Object Net.Sockets.TcpClient; $a = $tc.BeginConnect($h, [int]$tcpPort, $null, $null); $w = $a.AsyncWaitHandle.WaitOne(2000, $false) -and $tc.Connected; $tc.Close() } catch { $w = $false }
          $sw.Stop(); if ($w) { $tt += [int]$sw.ElapsedMilliseconds } else { $tcpGagal++ }
        }
        if ($tt.Count) { $tcpAvg = [int](($tt | Measure-Object -Average).Average) }
      }
    }
    # paket besar (MTU) melewati jalur? penting untuk RDP lewat VPN
    $mtu = -1
    if (($jenis -eq 'server' -or $jenis -eq 'vpn') -and $ok -gt 0) {
      $opt = New-Object Net.NetworkInformation.PingOptions(64, $true)
      foreach ($sz in @(1472, 1440, 1400, 1360, 1300, 1200, 1000, 600)) {
        $lolos = $false
        for ($u = 0; $u -lt 2 -and -not $lolos; $u++) { try { $r = $p.Send($h, 1200, (New-Object byte[] $sz), $opt); if ($r.Status -eq 'Success') { $lolos = $true } } catch {} }
        if ($lolos) { $mtu = $sz + 28; break }
      }
    }
    return ($nama + '|' + $h + '|' + $jenis + '|' + $loss + '|' + $avg + '|' + $min + '|' + $max + '|' + $jit + '|' + $tcpPort + '|' + $tcpAvg + '|' + $tcpGagal + '|' + $mtu)
  }
  $pool = [runspacefactory]::CreateRunspacePool(1, 6); $pool.Open(); $jobs = @()
  foreach ($d in $daftar) { $ps = [powershell]::Create(); $ps.RunspacePool = $pool; [void]$ps.AddScript($sb).AddArgument($d); $jobs += New-Object PSObject -Property @{ P = $ps; H = $ps.BeginInvoke() } }
  $hasil = @()
  foreach ($j in $jobs) {
    foreach ($x in $j.P.EndInvoke($j.H)) {
      if (-not $x) { continue }; $f = ([string]$x).Split('|')
      $hasil += @{ nama = $f[0]; host = $f[1]; jenis = $f[2]; loss = [int]$f[3]; avg = [int]$f[4]; min = [int]$f[5]; max = [int]$f[6]; jit = [int]$f[7]; port = $f[8]; tcp = [int]$f[9]; tcpgagal = [int]$f[10]; mtu = [int]$f[11] }
    }
    $j.P.Dispose()
  }
  $pool.Close()
  Selesai @{ host = $env:COMPUTERNAME; ip = $me; gw = $gw; waktu = (Get-Date).ToString('HH:mm:ss'); data = $hasil }
}

# --- Speedtest (perkiraan) ---
function Aksi-Speed {
  $p = @(); for ($i = 0; $i -lt 5; $i++) { $r = PingSekali '8.8.8.8' 1500; if ($r -ge 0) { $p += $r } }
  $ping = -1; $jit = 0
  if ($p.Count) { $ping = [int](($p | Measure-Object -Average).Average); $jit = [int](($p | Measure-Object -Maximum).Maximum - ($p | Measure-Object -Minimum).Minimum) }
  Tls12
  $urls = @('https://speed.cloudflare.com/__down?bytes=50000000', 'http://speedtest.tele2.net/100MB.zip')
  $hasil = $null
  foreach ($u in $urls) {
    try {
      $req = [Net.HttpWebRequest]::Create($u); $req.Timeout = 8000; $req.UserAgent = 'BantuanIT'
      $res = $req.GetResponse(); $st = $res.GetResponseStream()
      $buf = New-Object byte[] 65536; $total = 0
      $sw = [Diagnostics.Stopwatch]::StartNew()
      while ($sw.Elapsed.TotalSeconds -lt 10) { $n = $st.Read($buf, 0, $buf.Length); if ($n -le 0) { break }; $total += $n }
      $sw.Stop(); $st.Close(); $res.Close()
      if ($total -gt 100000) {
        $mbps = [math]::Round(($total * 8 / 1000000) / $sw.Elapsed.TotalSeconds, 1)
        $hasil = @{ mbps = $mbps; mb = [math]::Round($total / 1MB, 1); detik = [math]::Round($sw.Elapsed.TotalSeconds, 1); sumber = ([uri]$u).Host }
        break
      }
    } catch {}
  }
  if (-not $hasil) { Selesai @{ ping = $ping; jitter = $jit; error = 'Tes unduh gagal (internet putus, diblokir, atau Windows terlalu lama).' }; return }
  Selesai @{ ping = $ping; jitter = $jit; mbps = $hasil.mbps; mb = $hasil.mb; detik = $hasil.detik; sumber = $hasil.sumber }
}

# --- Update aplikasi (GitHub atau folder bersama) ---
function Versi($s) { try { return [Version]($s.Trim()) } catch { return [Version]'0.0' } }
function Aksi-Update($pasang) {
  $cfg = Pengaturan; $dariFolder = $false; $man = $null; $sumber = ''
  if ($cfg.folder -and (Test-Path (Join-Path $cfg.folder 'update.txt'))) {
    $man = Get-Content (Join-Path $cfg.folder 'update.txt'); $dariFolder = $true; $sumber = $cfg.folder
  } elseif ($cfg.github -and $cfg.github -notmatch 'USERNAME') {
    Tls12
    $base = 'https://raw.githubusercontent.com/' + $cfg.github + '/main/'
    try { $wc = New-Object Net.WebClient; $wc.Encoding = [Text.Encoding]::UTF8; $man = ($wc.DownloadString($base + 'update.txt?t=' + [DateTime]::Now.Ticks)) -split "`r?`n"; $sumber = 'GitHub ' + $cfg.github } catch { $man = $null }
  } else { Selesai @{ st = 'belum'; pesan = 'Sumber update belum diatur (pengaturan.txt).' }; return }
  if (-not $man) { Selesai @{ st = 'gagal'; pesan = 'Tidak bisa menghubungi sumber update. Windows lama: atur folder bersama di pengaturan.txt.' }; return }

  $versi = ''; $catatan = ''; $files = @()
  foreach ($l in $man) {
    $t = $l.Trim(); if ($t -eq '' -or $t.StartsWith('#')) { continue }
    if ($t -match '^versi=(.+)$') { $versi = $matches[1].Trim(); continue }
    if ($t -match '^catatan=(.*)$') { $catatan = $matches[1].Trim(); continue }
    $k = $t.Split('|'); if ($k.Count -ge 2) { $files += @{ f = $k[0].Trim(); h = $k[1].Trim().ToLower() } }
  }
  if (-not $versi) { Selesai @{ st = 'gagal'; pesan = 'File update.txt tidak valid.' }; return }
  if ((Versi $versi) -le (Versi $Arg)) { Selesai @{ st = 'terbaru'; versi = $versi; sumber = $sumber }; return }
  if (-not $pasang) { Selesai @{ st = 'ada'; versi = $versi; catatan = $catatan; sumber = $sumber }; return }

  # unduh + cocokkan SHA256
  $tmp = Join-Path $env:TEMP ('bantuanit_upd_' + [DateTime]::Now.Ticks); New-Item -ItemType Directory -Path $tmp | Out-Null
  $sha = [Security.Cryptography.SHA256]::Create()
  foreach ($x in $files) {
    $nama = $x.f
    if ($nama -notmatch '^[A-Za-z0-9._\-]+$') { Selesai @{ st = 'gagal'; pesan = ('Nama file tidak valid: ' + $nama) }; return }
    if ($nama -eq 'pengaturan.txt' -or ($nama -eq 'servers.txt' -and -not $dariFolder)) { continue }
    $tujuan = Join-Path $tmp $nama
    try {
      if ($dariFolder) { Copy-Item (Join-Path $cfg.folder $nama) $tujuan -Force }
      else { (New-Object Net.WebClient).DownloadFile($base + $nama + '?t=' + [DateTime]::Now.Ticks, $tujuan) }
    } catch {}
    if (-not (Test-Path $tujuan)) { Selesai @{ st = 'gagal'; pesan = ('Gagal mengunduh ' + $nama) }; return }
    $h = -join ($sha.ComputeHash([IO.File]::ReadAllBytes($tujuan)) | ForEach-Object { $_.ToString('x2') })
    if ($h -ne $x.h) { Selesai @{ st = 'gagal'; pesan = ('Kode pengaman tidak cocok: ' + $nama + '. Update dibatalkan, tidak ada yang diubah.') }; return }
  }
  # semua cocok -> pasang
  foreach ($x in $files) {
    $src = Join-Path $tmp $x.f; if (-not (Test-Path $src)) { continue }
    if ($x.f -match '\.(hta|ico)$') { $dst = Join-Path $ROOT $x.f } else { $dst = Join-Path $ALAT $x.f }
    try { Copy-Item $src $dst -Force } catch { Selesai @{ st = 'gagal'; pesan = ('Tidak bisa menulis ' + $x.f + ' (izin folder).') }; return }
  }
  Remove-Item $tmp -Recurse -Force
  Selesai @{ st = 'terpasang'; versi = $versi; catatan = $catatan; sumber = $sumber }
}

try {
  switch ($Act) {
    'ping'      { Aksi-Ping }
    'jalur'     { Aksi-Jalur }
    'scan'      { Aksi-Scan }
    'trace'     { Aksi-Trace }
    'keamanan'  { Aksi-Keamanan }
    'sysinfo'   { Aksi-Sysinfo }
    'apps'      { Aksi-Apps }
    'speed'     { Aksi-Speed }
    'cekupdate' { Aksi-Update $false }
    'update'    { Aksi-Update $true }
    default     { Selesai @{ error = ('Aksi tidak dikenal: ' + $Act) } }
  }
} catch { Selesai @{ error = ('' + $_) } }
