@echo off
title Server Lokal - Financial Freedom Planner
echo ================================================================
echo   SERVER LOKAL FINANCIAL FREEDOM PLANNER (WI-FI / HOTSPOT HP)
echo ================================================================
echo.
echo Pastikan HP dan Laptop tersambung ke Wi-Fi atau Hotspot yang sama.
echo Alamat IP aktif Laptop Anda (abaikan selain ini):
echo.
for /f "tokens=2 delims=:" %%a in ('ipconfig ^| findstr /c:"IPv4" ^| findstr /v "169.254."') do (
    for /f "tokens=* delims= " %%b in ("%%a") do (
        echo   --^>  http://%%b:8000
    )
)
echo.
echo Catatan Penting:
echo 1. Jika muncul jendela Windows Defender Firewall, centang Private ^& Public lalu klik Allow!
echo 2. Masukkan alamat http://... di atas ke tombol ikon Server di kanan atas aplikasi HP.
echo    (Aplikasi versi terbaru juga punya Mesin Mandiri, jadi tetap jalan walau tanpa server!)
echo ================================================================
echo.
cd /d "%~dp0"
python api/main.py
pause
