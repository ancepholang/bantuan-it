@echo off
title Perbaikan Otomatis - Komputer Lambat
color 1F
echo ==================================================
echo   PERBAIKAN OTOMATIS - KOMPUTER LAMBAT
echo   Membersihkan file sampah dan mencari penyebabnya.
echo   Aman: dokumen dan program tidak dihapus.
echo ==================================================
echo.
echo  - Membersihkan file sampah sementara...
del /f /s /q "%TEMP%\*" >nul 2>&1
for /d %%d in ("%TEMP%\*") do rd /s /q "%%d" >nul 2>&1
powershell -NoProfile -ExecutionPolicy Bypass -Command "$s=[IO.File]::ReadAllText('%~f0'); Invoke-Expression $s.Substring($s.IndexOf('#'+'PSMULAI'))"
echo.
pause
goto :eof

#PSMULAI
Write-Host '  > Memeriksa memori, penyimpanan, dan program berat...' -ForegroundColor Gray
$os = Get-WmiObject Win32_OperatingSystem
$ramPct = [int](100 - 100 * $os.FreePhysicalMemory / $os.TotalVisibleMemorySize)
$boot = $os.ConvertToDateTime($os.LastBootUpTime); $hari = [int]((Get-Date) - $boot).TotalDays
$c = Get-WmiObject Win32_LogicalDisk -Filter "DeviceID='C:'"; $disk = 100; if ($c.Size) { $disk = [int](100 * $c.FreeSpace / $c.Size) }
$cpu = [int](Get-WmiObject Win32_Processor | Measure-Object -Property LoadPercentage -Average).Average
$berat = @(Get-Process | Where-Object { $_.ProcessName -notmatch '^(Idle|System|svchost|MsMpEng|dwm|csrss|lsass|explorer|wininit|services|smss|Memory Compression|Registry)$' } | Group-Object ProcessName | ForEach-Object { New-Object PSObject -Property @{ N = $_.Name; M = [int](($_.Group | Measure-Object WorkingSet -Sum).Sum / 1MB) } } | Sort-Object M -Descending | Select-Object -First 4)
Write-Host ''
Write-Host '  ================= HASIL =================' -ForegroundColor Cyan
Write-Host '  [OK] File sampah sementara sudah dibersihkan.' -ForegroundColor Green
$m = 'Green'; if ($ramPct -ge 85) { $m = 'Red' } elseif ($ramPct -ge 70) { $m = 'Yellow' }
Write-Host ('  Memori terpakai   : ' + $ramPct + '%') -ForegroundColor $m
$m = 'Green'; if ($disk -lt 10) { $m = 'Red' } elseif ($disk -lt 20) { $m = 'Yellow' }
Write-Host ('  Penyimpanan C:    : sisa ' + $disk + '%') -ForegroundColor $m
$m = 'Green'; if ($hari -ge 3) { $m = 'Yellow' }
Write-Host ('  Tidak di-restart  : ' + $hari + ' hari') -ForegroundColor $m
Write-Host ('  Beban prosesor    : ' + $cpu + '%')
Write-Host ('  Program terberat  : ' + (($berat | ForEach-Object { $_.N + ' ' + $_.M + 'MB' }) -join ', '))
Write-Host ''
Write-Host '  YANG PERLU DILAKUKAN:' -ForegroundColor Cyan
$ada = $false
if ($hari -ge 3) { Write-Host '   - RESTART komputer sekarang (paling ampuh).' -ForegroundColor Yellow; $ada = $true }
if ($ramPct -ge 85) { Write-Host ('   - Tutup program yang tidak dipakai, terutama: ' + (($berat | Select-Object -First 2 | ForEach-Object { $_.N }) -join ', ')) -ForegroundColor Yellow; $ada = $true }
if ($disk -lt 10) { Write-Host '   - Penyimpanan hampir penuh: hapus file di Downloads & kosongkan Recycle Bin.' -ForegroundColor Yellow; $ada = $true }
if (-not $ada) { Write-Host '   - Komputer dalam kondisi wajar. Jika tetap lambat, hubungi IT.' -ForegroundColor Green }
