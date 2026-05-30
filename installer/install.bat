@echo off
:: install.bat — Fallback installer (click-destro > Esegui come amministratore)
:: Usare solo se RcaCapture-Setup.exe non è disponibile.
::
:: Posizionare questo file nella stessa cartella di:
::   RcaCapture.dll
::   rca_capture.inf

setlocal EnableDelayedExpansion
chcp 65001 > nul
title RCA Capture — Installazione driver

:: ── Controllo privilegi ───────────────────────────────────────────────────
net session > nul 2>&1
if %errorLevel% neq 0 (
    echo.
    echo  ERRORE: questo script deve essere eseguito come Amministratore.
    echo  Click-destro sul file ^> "Esegui come amministratore"
    echo.
    pause
    exit /b 1
)

:: ── Percorso dello script ─────────────────────────────────────────────────
set "DIR=%~dp0"
set "INF=%DIR%rca_capture.inf"
set "DLL=%DIR%RcaCapture.dll"

if not exist "%INF%" (
    echo ERRORE: rca_capture.inf non trovato in %DIR%
    pause & exit /b 1
)
if not exist "%DLL%" (
    echo ERRORE: RcaCapture.dll non trovato in %DIR%
    echo Compila prima il progetto con Visual Studio oppure scarica il pacchetto release.
    pause & exit /b 1
)

echo.
echo ========================================================
echo   RCA Capture Driver — Installazione
echo ========================================================
echo.

:: ── Rimozione driver precedente ───────────────────────────────────────────
echo [1/3] Rimozione del driver precedente (se presente)...
pnputil /remove-driver rca_capture.inf > nul 2>&1
echo       OK

:: ── Installazione WinUSB ─────────────────────────────────────────────────
echo [2/3] Installazione driver WinUSB...
pnputil /add-driver "%INF%" /install
if %errorLevel% neq 0 (
    if %errorLevel% neq 3010 (
        echo.
        echo  ATTENZIONE: pnputil ha restituito il codice %errorLevel%.
        echo  Il driver potrebbe non essere installato correttamente.
    )
)
echo       OK

:: ── Registrazione DLL DirectShow ─────────────────────────────────────────
echo [3/3] Registrazione filtro DirectShow in OBS...
copy /Y "%DLL%" "%SystemRoot%\System32\RcaCapture.dll" > nul
regsvr32 /s "%SystemRoot%\System32\RcaCapture.dll"
if %errorLevel% neq 0 (
    echo.
    echo  ERRORE: regsvr32 fallito ^(codice %errorLevel%^).
    echo  Prova a eseguire manualmente:
    echo    regsvr32 %SystemRoot%\System32\RcaCapture.dll
    pause & exit /b 1
)
echo       OK

:: ── Completato ────────────────────────────────────────────────────────────
echo.
echo ========================================================
echo   Installazione completata!
echo ========================================================
echo.
echo   Passi successivi:
echo   1. Scollega e ricollega il dispositivo USB
echo   2. Apri OBS Studio
echo   3. Sorgenti ^> + ^> Video Capture Device
echo   4. Seleziona "RCA Capture (STK1160/EMP2861)"
echo.
echo   Per disinstallare: esegui uninstall.bat come Amministratore
echo.
pause
