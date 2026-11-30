@echo off
title Perbaikan Otomatis - Windows Error / Layar Biru
color 1F
net session >nul 2>&1
if errorlevel 1 (
  echo Meminta izin Administrator... klik YES
  powershell -NoProfile -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
  exit /b
)
echo ==================================================
echo   PERBAIKAN OTOMATIS - WINDOWS ERROR / LAYAR BIRU
echo   Memeriksa dan memperbaiki file Windows.
echo   Butuh 15-30 menit. JANGAN matikan komputer.
echo   Aman: data dan pengaturan tidak diubah.
echo ==================================================
echo.
powershell -NoProfile -ExecutionPolicy Bypass -Command "$s=[IO.File]::ReadAllText('%~f0'); Invoke-Expression $s.Substring($s.IndexOf('#'+'PSMULAI'))"
echo.
echo  - Memeriksa dan memperbaiki file Windows (sfc)...
echo.
sfc /scannow
echo.
echo  ================= HASIL =================
echo  Baca tulisan sfc di atas:
echo   - "did not find any integrity violations" = file Windows normal
echo   - "found corrupt files and successfully repaired" = sudah diperbaiki,
echo     RESTART komputer sekarang
echo   - "found corrupt files but was unable to fix" = hubungi IT
echo.
pause
goto :eof

#PSMULAI
Write-Host '  > Mencari catatan layar biru / mati mendadak 30 hari terakhir...' -ForegroundColor Gray
$batas = (Get-Date).AddDays(-30)
$ev = @(Get-EventLog -LogName System -After $batas -ErrorAction SilentlyContinue | Where-Object { $_.EventID -eq 1001 -and $_.Source -match 'BugCheck' -or $_.EventID -eq 41 -or $_.EventID -eq 6008 } | Select-Object -First 8)
if (-not $ev.Count) { Write-Host '  [OK] Tidak ada catatan layar biru / mati mendadak.' -ForegroundColor Green }
else {
  Write-Host ('  [!] Ditemukan ' + $ev.Count + ' kejadian:') -ForegroundColor Yellow
  foreach ($e in $ev) {
    $j = 'Mati mendadak'; if ($e.EventID -eq 1001) { $j = 'LAYAR BIRU' } elseif ($e.EventID -eq 6008) { $j = 'Mati tidak normal' }
    Write-Host ('      ' + $e.TimeGenerated.ToString('dd/MM HH:mm') + '  ' + $j) -ForegroundColor Yellow
  }
  Write-Host '      Sering terjadi = kemungkinan RAM / hardisk / listrik. Laporkan ke IT.' -ForegroundColor Yellow
}
Write-Host ''
