; rca_capture.nsi
; NSIS installer script for RCA Capture Driver
; Build: makensis rca_capture.nsi   (run from the installer/ directory after
;        placing RcaCapture.dll and rca_capture.inf alongside this file)
;
; Output: RcaCapture-Setup.exe  — a single double-clickable installer.

Unicode True

; ── Basic metadata ───────────────────────────────────────────────────────
!define PRODUCT_NAME      "RCA Capture"
!define PRODUCT_VERSION   "1.0.0"
!define PRODUCT_PUBLISHER "RCA Capture Open Driver"
!define PRODUCT_REG_KEY   "Software\Microsoft\Windows\CurrentVersion\Uninstall\RcaCapture"
!define PRODUCT_DLL       "RcaCapture.dll"
!define PRODUCT_INF       "rca_capture.inf"

Name          "${PRODUCT_NAME} ${PRODUCT_VERSION}"
OutFile       "RcaCapture-Setup.exe"
InstallDir    "$PROGRAMFILES64\RCA Capture"
InstallDirRegKey HKLM "${PRODUCT_REG_KEY}" "InstallLocation"
RequestExecutionLevel admin   ; UAC prompt automatically
BrandingText  " "

; ── Modern UI 2 ──────────────────────────────────────────────────────────
!include "MUI2.nsh"
!include "LogicLib.nsh"
!include "WinVer.nsh"

; Appearance
!define MUI_ABORTWARNING
!define MUI_ICON   "${NSISDIR}\Contrib\Graphics\Icons\modern-install.ico"
!define MUI_UNICON "${NSISDIR}\Contrib\Graphics\Icons\modern-uninstall.ico"

; Welcome page
!define MUI_WELCOMEPAGE_TITLE  "Benvenuto nel programma di installazione$\ndi ${PRODUCT_NAME}"
!define MUI_WELCOMEPAGE_TEXT   "Questo wizard installerà il driver open-source per il tuo \
convertitore USB video (VHS → digitale).$\n$\n\
Il driver sostituirà il software incluso nella confezione e renderà \
il dispositivo disponibile in OBS Studio come sorgente video.$\n$\n\
Clicca Avanti per continuare."

; Finish page
!define MUI_FINISHPAGE_TITLE   "Installazione completata"
!define MUI_FINISHPAGE_TEXT    "Il driver è stato installato.$\n$\n\
Apri OBS Studio → Sorgenti → + → Video Capture Device$\n\
e seleziona «${PRODUCT_NAME}».$\n$\n\
Se il dispositivo non compare, scollega e ricollega il cavo USB."
!define MUI_FINISHPAGE_LINK        "Apri OBS Studio (se installato)"
!define MUI_FINISHPAGE_LINK_LOCATION "$PROGRAMFILES64\obs-studio\bin\64bit\obs64.exe"

; Pages
!insertmacro MUI_PAGE_WELCOME
!insertmacro MUI_PAGE_COMPONENTS
!insertmacro MUI_PAGE_INSTFILES
!insertmacro MUI_PAGE_FINISH

!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES

; Languages (system locale auto-selects)
!insertmacro MUI_LANGUAGE "Italian"
!insertmacro MUI_LANGUAGE "English"

; ── Version info embedded in the .exe ────────────────────────────────────
VIProductVersion "${PRODUCT_VERSION}.0"
VIAddVersionKey /LANG=0 "ProductName"     "${PRODUCT_NAME}"
VIAddVersionKey /LANG=0 "ProductVersion"  "${PRODUCT_VERSION}"
VIAddVersionKey /LANG=0 "CompanyName"     "${PRODUCT_PUBLISHER}"
VIAddVersionKey /LANG=0 "FileDescription" "${PRODUCT_NAME} Installer"
VIAddVersionKey /LANG=0 "FileVersion"     "${PRODUCT_VERSION}"
VIAddVersionKey /LANG=0 "LegalCopyright"  "MIT License"

; ── Sections ─────────────────────────────────────────────────────────────

Section "Driver WinUSB (obbligatorio)" SecDriver
    SectionIn RO   ; cannot be deselected

    ; ── OS check ─────────────────────────────────────────────────────────
    ${IfNot} ${AtLeastWin10}
        MessageBox MB_ICONSTOP "Questo driver richiede Windows 10 o superiore."
        Abort
    ${EndIf}

    ; ── Extract files ─────────────────────────────────────────────────────
    SetOutPath "$INSTDIR"
    File "${PRODUCT_INF}"
    File "${PRODUCT_DLL}"

    ; ── Remove existing (possibly malicious) driver ───────────────────────
    DetailPrint "Rimozione del driver precedente (se presente)..."
    nsExec::ExecToLog 'pnputil /remove-device /subtree /deviceid "USB\VID_05E1&PID_0408"'
    nsExec::ExecToLog 'pnputil /remove-device /subtree /deviceid "USB\VID_EB1A&PID_2861"'
    nsExec::ExecToLog 'pnputil /remove-device /subtree /deviceid "USB\VID_EB1A&PID_2860"'

    ; ── Install WinUSB INF ────────────────────────────────────────────────
    DetailPrint "Installazione driver WinUSB..."
    nsExec::ExecToLog 'pnputil /add-driver "$INSTDIR\${PRODUCT_INF}" /install'
    Pop $0
    ${If} $0 != "0"
    ${AndIf} $0 != "3010"   ; 3010 = reboot required (still OK)
        MessageBox MB_ICONEXCLAMATION \
            "Installazione driver WinUSB fallita (codice $0).$\n$\n\
Possibili cause:$\n\
• Il file INF non è valido per questa versione di Windows$\n\
• Il driver è già installato$\n$\n\
L'installazione continuerà comunque."
    ${EndIf}

    ; ── Register DirectShow DLL ───────────────────────────────────────────
    DetailPrint "Registrazione filtro DirectShow..."
    CopyFiles /SILENT "$INSTDIR\${PRODUCT_DLL}" "$SYSDIR\${PRODUCT_DLL}"
    ExecWait 'regsvr32 /s "$SYSDIR\${PRODUCT_DLL}"' $0
    ${If} $0 != "0"
        MessageBox MB_ICONEXCLAMATION \
            "Registrazione DLL fallita (codice $0).$\n\
Prova a eseguire manualmente:$\n\
regsvr32 $SYSDIR\${PRODUCT_DLL}"
    ${EndIf}

    ; ── Write uninstaller ─────────────────────────────────────────────────
    WriteUninstaller "$INSTDIR\uninstall.exe"

    ; ── Add entry in "Programmi e funzionalità" ───────────────────────────
    WriteRegStr   HKLM "${PRODUCT_REG_KEY}" "DisplayName"     "${PRODUCT_NAME} ${PRODUCT_VERSION}"
    WriteRegStr   HKLM "${PRODUCT_REG_KEY}" "DisplayVersion"  "${PRODUCT_VERSION}"
    WriteRegStr   HKLM "${PRODUCT_REG_KEY}" "Publisher"       "${PRODUCT_PUBLISHER}"
    WriteRegStr   HKLM "${PRODUCT_REG_KEY}" "InstallLocation" "$INSTDIR"
    WriteRegStr   HKLM "${PRODUCT_REG_KEY}" "UninstallString" '"$INSTDIR\uninstall.exe"'
    WriteRegDWORD HKLM "${PRODUCT_REG_KEY}" "NoModify"        1
    WriteRegDWORD HKLM "${PRODUCT_REG_KEY}" "NoRepair"        1
    WriteRegStr   HKLM "${PRODUCT_REG_KEY}" "DisplayIcon"     "$SYSDIR\${PRODUCT_DLL}"

    DetailPrint "Installazione completata."

SectionEnd

; ── Optional: test-signing (for unsigned builds) ─────────────────────────
Section /o "Abilita Test-Signing (solo build non firmate)" SecTestSign
    MessageBox MB_YESNO|MB_ICONQUESTION \
        "Il Test-Signing consente di caricare DLL non firmate.$\n\
Verrà mostrata una filigrana 'Test Mode' sul desktop.$\n$\n\
Abilitare? (Richiede riavvio)" IDNO skip_testsign
    ExecWait "bcdedit /set testsigning on"
    MessageBox MB_ICONINFORMATION \
        "Test-Signing abilitato.$\nRiavvia Windows per rendere effettiva la modifica."
    skip_testsign:
SectionEnd

; ── Section descriptions ─────────────────────────────────────────────────
!insertmacro MUI_FUNCTION_DESCRIPTION_BEGIN
    !insertmacro MUI_DESCRIPTION_TEXT ${SecDriver} \
        "Installa il driver WinUSB e registra il filtro DirectShow per OBS."
    !insertmacro MUI_DESCRIPTION_TEXT ${SecTestSign} \
        "Necessario solo se usi una build compilata autonomamente non firmata con certificato EV."
!insertmacro MUI_FUNCTION_DESCRIPTION_END

; ── Uninstaller ───────────────────────────────────────────────────────────
Section "Uninstall"
    DetailPrint "Rimozione filtro DirectShow..."
    ExecWait 'regsvr32 /s /u "$SYSDIR\${PRODUCT_DLL}"'
    Delete "$SYSDIR\${PRODUCT_DLL}"

    DetailPrint "Rimozione driver WinUSB..."
    nsExec::ExecToLog 'pnputil /remove-driver "${PRODUCT_INF}"'

    Delete "$INSTDIR\${PRODUCT_DLL}"
    Delete "$INSTDIR\${PRODUCT_INF}"
    Delete "$INSTDIR\uninstall.exe"
    RMDir  "$INSTDIR"

    DeleteRegKey HKLM "${PRODUCT_REG_KEY}"

    DetailPrint "Disinstallazione completata."
SectionEnd
