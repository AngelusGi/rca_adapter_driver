@echo off
:: uninstall.bat — Rimozione completa del driver RCA Capture
:: Eseguire come Amministratore.

setlocal
chcp 65001 > nul
title RCA Capture — Disinstallazione

net session > nul 2>&1
if %errorLevel% neq 0 (
    echo ERRORE: eseguire come Amministratore.
    pause & exit /b 1
)

echo.
echo ========================================================
echo   RCA Capture Driver — Disinstallazione
echo ========================================================
echo.

echo [1/3] Rimozione filtro DirectShow...
regsvr32 /s /u "%SystemRoot%\System32\RcaCapture.dll"
del /f /q "%SystemRoot%\System32\RcaCapture.dll" > nul 2>&1
echo       OK

echo [2/3] Rimozione driver WinUSB...
pnputil /remove-driver rca_capture.inf > nul 2>&1
echo       OK

echo [3/3] Pulizia registro...
reg delete "HKLM\Software\Microsoft\Windows\CurrentVersion\Uninstall\RcaCapture" /f > nul 2>&1
echo       OK

echo.
echo Disinstallazione completata.
echo Scollega e ricollega il dispositivo se vuoi usarlo con un altro driver.
echo.
pause
