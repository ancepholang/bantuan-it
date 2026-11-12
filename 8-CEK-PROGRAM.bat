@echo off
title Cek Program Tidak Bisa Dibuka
color 1F
echo ==================================================
echo   CEK PROGRAM TIDAK BISA DIBUKA
echo   Aman: hanya MEMERIKSA file, tidak mengubah apa pun
echo ==================================================
echo.
set "TARGET_FILE=%~1"
if not "%TARGET_FILE%"=="" goto CEK
echo  Seret / drag file program .exe yang error ke jendela
echo  ini, lalu tekan Enter.
echo.
echo  Atau klik kanan file - Copy as path, lalu klik kanan
echo  di jendela ini untuk menempel, lalu Enter.
echo.
set /p "TARGET_FILE=File: "
:CEK
set "TARGET_FILE=%TARGET_FILE:"=%"
if "%TARGET_FILE%"=="" goto :eof
echo.
echo Memeriksa, mohon tunggu...
echo.
powershell -NoProfile -ExecutionPolicy Bypass -Command "$s=[IO.File]::ReadAllText('%~f0'); Invoke-Expression $s.Substring($s.IndexOf('#'+'PSMULAI'))"
echo.
pause
goto :eof

#PSMULAI
$ErrorActionPreference = 'SilentlyContinue'
$f = $env:TARGET_FILE
$lap = Join-Path ([Environment]::GetFolderPath('Desktop')) 'Laporan-Cek-Program.txt'
Set-Content -Path $lap -Value ('CEK PROGRAM  -  ' + (Get-Date).ToString('dd/MM/yyyy HH:mm') + '  -  ' + $env:COMPUTERNAME)

function Tulis($t, $c) { if (-not $c) { $c = 'White' }; Write-Host $t -ForegroundColor $c; Add-Content -Path $lap -Value $t }
function Masalah($t) { $script:jml++; Tulis ('  [X] ' + $t) 'Red' }
function Bagus($t) { Tulis ('  [OK] ' + $t) 'Green' }
function Info($t) { Tulis ('  ' + $t) 'Gray' }
function U16($o) { [BitConverter]::ToUInt16($script:b, $o) }
function U32($o) { [BitConverter]::ToUInt32($script:b, $o) }
function NamaWin($v) {
  switch ($v) { '5.0' {'Windows 2000'} '5.1' {'Windows XP'} '5.2' {'Windows XP 64-bit / Server 2003'} '6.0' {'Windows Vista'} '6.1' {'Windows 7'} '6.2' {'Windows 8'} '6.3' {'Windows 8.1'} '10.0' {'Windows 10'} default {'Windows ' + $v} }
}

function Main {
  $script:jml = 0
  Tulis ('File   : ' + $f)
  if (-not (Test-Path -LiteralPath $f)) { Masalah 'File tidak ditemukan. Pastikan alamat file benar.'; return }
  $fi = Get-Item -LiteralPath $f
  if ($fi.PSIsContainer) { Masalah 'Yang dipilih adalah folder, bukan file program.'; return }

  $os = Get-WmiObject Win32_OperatingSystem
  $ov = [Version]$os.Version
  $osKey = '' + $ov.Major + '.' + $ov.Minor
  $os64 = ($env:PROCESSOR_ARCHITECTURE -eq 'AMD64') -or ($env:PROCESSOR_ARCHITEW6432 -eq 'AMD64')
  $bit = '32-bit'; if ($os64) { $bit = '64-bit' }
  Info ('Ukuran : ' + [math]::Round($fi.Length / 1KB) + ' KB   Tanggal: ' + $fi.LastWriteTime.ToString('dd/MM/yyyy HH:mm'))
  Info ('Komputer: ' + $os.Caption + ' ' + $bit)
  Tulis ''

  if ($fi.Length -eq 0) { Masalah 'File KOSONG (0 KB). File rusak - minta salinan baru ke IT/pembuat program.'; return }

  try { $script:b = [IO.File]::ReadAllBytes($fi.FullName) }
  catch { Masalah 'File tidak bisa dibaca: sedang dipakai, akses ditolak, atau diblokir antivirus. Hubungi IT.'; return }
  $n = $script:b.Length

  # isi kosong (semua nol)?
  $cek = [Math]::Min($n, 65536); $nol = $true
  for ($i = 0; $i -lt $cek; $i++) { if ($script:b[$i] -ne 0) { $nol = $false; break } }
  if ($nol) { Masalah 'Isi file KOSONG (hanya berisi nol). File rusak - biasanya copy/update terputus atau dikosongkan antivirus. Minta salinan baru.'; return }

  if (-not ($script:b[0] -eq 0x4D -and $script:b[1] -eq 0x5A)) { Masalah 'Ini BUKAN file program yang valid, atau file rusak. Minta salinan baru ke IT/pembuat program.'; return }
  $pe = U32 0x3C
  if ($pe -le 0 -or ($pe + 0x100) -gt $n -or -not ($script:b[$pe] -eq 0x50 -and $script:b[$pe+1] -eq 0x45 -and $script:b[$pe+2] -eq 0 -and $script:b[$pe+3] -eq 0)) {
    Masalah 'Struktur program rusak (bagian awal file tidak lengkap). Minta salinan baru.'; return
  }
  Bagus 'Bagian awal file program normal.'

  # arsitektur
  $m = U16 ($pe + 4)
  switch ($m) {
    0x14C  { Bagus 'Program 32-bit - bisa jalan di Windows 32-bit maupun 64-bit.' }
    0x8664 { if ($os64) { Bagus 'Program 64-bit, Windows komputer ini juga 64-bit.' } else { Masalah 'Program ini versi 64-bit, tetapi Windows komputer ini 32-bit. Minta versi 32-bit ke pembuat program, atau komputer perlu Windows 64-bit.' } }
    0xAA64 { Masalah 'Program ini untuk prosesor ARM64, tidak bisa jalan di komputer ini. Minta versi biasa (x86/x64).' }
    0x1C4  { Masalah 'Program ini untuk prosesor ARM, tidak bisa jalan di komputer ini.' }
    default { Masalah ('Jenis program tidak dikenal (kode ' + ('{0:X}' -f $m) + '). Kemungkinan file rusak.') }
  }

  # file terpotong?
  $nsec = U16 ($pe + 6); $optSz = U16 ($pe + 20); $sec = $pe + 24 + $optSz; $akhir = 0
  for ($i = 0; $i -lt $nsec; $i++) {
    $o = $sec + 40 * $i
    if (($o + 40) -gt $n) { break }
    $e = (U32 ($o + 20)) + (U32 ($o + 16))
    if ($e -gt $akhir) { $akhir = $e }
  }
  if ($akhir -gt $n) {
    Masalah ('File TIDAK UTUH / terpotong: seharusnya minimal ' + [math]::Round($akhir / 1KB) + ' KB, tetapi hanya ' + [math]::Round($n / 1KB) + ' KB. Biasanya karena copy/download/update terputus. Minta salinan baru.')
  } else { Bagus 'Ukuran file utuh (tidak terpotong).' }

  # bagian akhir kosong?
  if ($n -gt 131072) {
    $nol2 = $true
    for ($i = $n - 65536; $i -lt $n; $i++) { if ($script:b[$i] -ne 0) { $nol2 = $false; break } }
    if ($nol2 -and $akhir -gt ($n - 65536)) { Masalah 'Bagian akhir file berisi nol semua - kemungkinan file rusak saat dicopy. Minta salinan baru.' }
  }

  # versi Windows minimal
  $opt = $pe + 24
  $req = '' + (U16 ($opt + 48)) + '.' + (U16 ($opt + 50))
  try {
    if ([Version]($req + '.0') -gt [Version]($osKey + '.0')) {
      Masalah ('Program ini butuh ' + (NamaWin $req) + ' atau lebih baru, sedangkan komputer ini ' + (NamaWin $osKey) + '. Minta versi yang cocok ke pembuat program.')
    } else { Bagus ('Versi Windows memenuhi syarat minimal program (' + (NamaWin $req) + ').') }
  } catch {}

  # .NET
  $magic = U16 $opt
  $dd = $opt + 96; if ($magic -eq 0x20B) { $dd = $opt + 112 }
  $clr = 0; if (($dd + 120) -le $n) { $clr = U32 ($dd + 14 * 8) }
  if ($clr -ne 0) {
    $txt = [Text.Encoding]::ASCII.GetString($script:b)
    $net4 = Test-Path 'HKLM:\SOFTWARE\Microsoft\NET Framework Setup\NDP\v4\Full'
    $net35 = (Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\NET Framework Setup\NDP\v3.5').Install -eq 1
    $net2 = (Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\NET Framework Setup\NDP\v2.0.50727').Install -eq 1
    if ($txt.Contains('v4.0.30319')) {
      if ($net4) { Bagus 'Program .NET 4 - .NET Framework 4 sudah terpasang.' } else { Masalah 'Program ini butuh .NET Framework 4 (disarankan 4.8) yang belum terpasang. Hubungi IT.' }
    } elseif ($txt.Contains('v2.0.50727')) {
      if ($net35 -or $net2) { Bagus 'Program .NET 2.0/3.5 - .NET Framework 3.5 sudah terpasang.' } else { Masalah 'Program ini butuh .NET Framework 3.5 yang belum aktif. IT: Turn Windows features on/off - .NET Framework 3.5.' }
    } else { Info 'Program .NET (versi tidak terdeteksi).' }
  }

  # tanda tangan digital
  $sig = Get-AuthenticodeSignature -FilePath $fi.FullName
  if ($sig) {
    $st = '' + $sig.Status
    if ($st -eq 'HashMismatch') { Masalah 'Tanda tangan digital program TIDAK COCOK - file sudah berubah/rusak, atau terkena virus. Jangan dijalankan, hubungi IT.' }
    elseif ($st -eq 'Valid') { Bagus ('Bertanda tangan resmi: ' + $sig.SignerCertificate.GetNameInfo('SimpleName', $false)) }
    elseif ($st -eq 'NotSigned') { Info 'Program tidak bertanda tangan digital (wajar untuk program lama/buatan sendiri).' }
  }

  # diblokir karena dari internet / komputer lain?
  $dir = cmd /c dir /r ('"' + $fi.FullName + '"') 2>$null | Out-String
  if ($dir -match 'Zone\.Identifier') { Masalah 'File ditandai berasal dari internet/komputer lain dan bisa diblokir Windows. IT: klik kanan file - Properties - centang Unblock.' }

  Tulis ''
  if ($script:jml -eq 0) {
    Tulis '  KESIMPULAN: File program terlihat UTUH dan COCOK dengan komputer ini.' 'Green'
    Tulis '  Jika tetap tidak bisa dibuka, kemungkinan penyebab lain:' 'Yellow'
    Tulis '   - Komponen pendukung belum terpasang (Visual C++ / .DLL / .OCX)' 'Yellow'
    Tulis '   - Diblokir antivirus, atau hak akses kurang' 'Yellow'
    Tulis '   - File pengaturan (.ini) program hilang/salah' 'Yellow'
    Tulis '  Cari pesan errornya di menu KAMUS ERROR aplikasi Bantuan IT.' 'Yellow'
  } else {
    Tulis ('  KESIMPULAN: ditemukan ' + $script:jml + ' masalah (lihat tanda [X] di atas).') 'Red'
  }
  Tulis ''
  Tulis '  Laporan tersimpan di Desktop: Laporan-Cek-Program.txt' 'Cyan'
}
Main
