cmake_minimum_required(VERSION 3.20)
project(RcaCaptureDriver VERSION 1.0.0 LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

# Windows 10 1903+ / Windows 11 (required for WinUSB isoch API)
add_compile_definitions(
    WINVER=0x0A00
    _WIN32_WINNT=0x0A00
    NTDDI_VERSION=0x0A000007   # 1903
    WIN32_LEAN_AND_MEAN
    NOMINMAX
    _CRT_SECURE_NO_WARNINGS
)

# -----------------------------------------------------------------------
# Common include path
# -----------------------------------------------------------------------
set(COMMON_INCLUDE ${CMAKE_SOURCE_DIR}/include)

# -----------------------------------------------------------------------
# RcaCapture.dll  –  DirectShow source filter
# -----------------------------------------------------------------------
set(DS_SOURCES
    src/usb_device.cpp
    src/stk1160.cpp
    src/emp2861.cpp
    src/capture_device.cpp
    src/directshow/ds_capture_filter.cpp
    src/directshow/ds_output_pin.cpp
    src/directshow/dllmain.cpp
)

add_library(RcaCapture SHARED ${DS_SOURCES})

target_include_directories(RcaCapture PRIVATE
    ${COMMON_INCLUDE}
    src/directshow
)

target_link_libraries(RcaCapture PRIVATE
    winusb
    setupapi
    strmiids    # DirectShow GUIDs (MEDIATYPE_Video etc.)
    uuid        # StringFromGUID2
    ole32
    oleaut32
)

# Export the four DLL entry points required by regsvr32
set_target_properties(RcaCapture PROPERTIES
    OUTPUT_NAME "RcaCapture"
    LINK_FLAGS  "/DEF:\"${CMAKE_SOURCE_DIR}/RcaCapture.def\""
)

# -----------------------------------------------------------------------
# Module-definition file (so regsvr32 finds the exports)
# -----------------------------------------------------------------------
file(WRITE ${CMAKE_SOURCE_DIR}/RcaCapture.def
"LIBRARY RcaCapture
EXPORTS
    DllGetClassObject   PRIVATE
    DllCanUnloadNow     PRIVATE
    DllRegisterServer   PRIVATE
    DllUnregisterServer PRIVATE
")

# -----------------------------------------------------------------------
# Install rules (used by CPack to build the package)
# -----------------------------------------------------------------------
install(TARGETS RcaCapture RUNTIME DESTINATION .)
install(FILES driver/rca_capture.inf              DESTINATION .)
install(FILES installer/install.bat
              installer/uninstall.bat             DESTINATION .)

# -----------------------------------------------------------------------
# CPack – NSIS installer  (cmake --build . --config Release --target package)
# -----------------------------------------------------------------------
set(CPACK_PACKAGE_NAME              "RCA Capture")
set(CPACK_PACKAGE_VENDOR            "RCA Capture Open Driver")
set(CPACK_PACKAGE_VERSION           "${PROJECT_VERSION}")
set(CPACK_PACKAGE_DESCRIPTION_SUMMARY
    "Driver open-source per convertitore USB video VHS/RCA")
set(CPACK_PACKAGE_INSTALL_DIRECTORY "RCA Capture")

set(CPACK_GENERATOR "NSIS")

# NSIS-specific settings
set(CPACK_NSIS_DISPLAY_NAME      "RCA Capture ${PROJECT_VERSION}")
set(CPACK_NSIS_PACKAGE_NAME      "RCA Capture")
set(CPACK_NSIS_CONTACT           "https://github.com/AngelusGi/rca_adapter_driver")
set(CPACK_NSIS_ENABLE_UNINSTALL_BEFORE_INSTALL ON)
set(CPACK_NSIS_MODIFY_PATH       OFF)
set(CPACK_NSIS_INSTALL_ROOT      "$PROGRAMFILES64")

# Run our custom NSIS script instead of the auto-generated one.
# CMake will still wrap it with the standard directory/uninstall boilerplate.
set(CPACK_NSIS_EXTRA_INSTALL_COMMANDS "
    ; Remove existing (malicious) driver
    nsExec::ExecToLog 'pnputil /remove-driver rca_capture.inf'

    ; Install WinUSB INF
    nsExec::ExecToLog 'pnputil /add-driver \\\"$INSTDIR\\\\rca_capture.inf\\\" /install'

    ; Register DirectShow filter
    CopyFiles /SILENT \\\"$INSTDIR\\\\RcaCapture.dll\\\" \\\"$SYSDIR\\\\RcaCapture.dll\\\"
    ExecWait 'regsvr32 /s \\\"$SYSDIR\\\\RcaCapture.dll\\\"'
")

set(CPACK_NSIS_EXTRA_UNINSTALL_COMMANDS "
    ExecWait 'regsvr32 /s /u \\\"$SYSDIR\\\\RcaCapture.dll\\\"'
    Delete \\\"$SYSDIR\\\\RcaCapture.dll\\\"
    nsExec::ExecToLog 'pnputil /remove-driver rca_capture.inf'
")

# Output filename
set(CPACK_OUTPUT_FILE_PREFIX     "${CMAKE_BINARY_DIR}/installer")
set(CPACK_PACKAGE_FILE_NAME      "RcaCapture-Setup-${PROJECT_VERSION}")

include(CPack)

# -----------------------------------------------------------------------
# Build notes printed at configure time
# -----------------------------------------------------------------------
message(STATUS "")
message(STATUS "=== RCA Capture Driver ===")
message(STATUS "Build DLL:       cmake --build . --config Release")
message(STATUS "Build installer: cmake --build . --config Release --target package")
message(STATUS "")
message(STATUS "Output installer: build/installer/RcaCapture-Setup-1.0.0.exe")
message(STATUS "")
message(STATUS "User just double-clicks RcaCapture-Setup-1.0.0.exe")
message(STATUS "  → Avanti → Installa → Fine → apre OBS")
message(STATUS "")
