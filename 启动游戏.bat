@echo off
setlocal enabledelayedexpansion
cd /d "%~dp0"

rem ============================================================
rem  Shanhaifumolu launcher
rem  (kept ASCII-only so it runs under any console codepage)
rem
rem    double click                  -> run the game
rem    launch.bat --editor           -> open the Godot editor
rem    launch.bat --headless --quit  -> self check
rem
rem  Engine lookup order:
rem    1) GODOT_PATH environment variable
rem    2) godot_path.txt next to this file (remembered answer)
rem    3) common install folders
rem    4) "godot" on PATH
rem    5) ask you to paste / drag the .exe path, then remember it
rem ============================================================

if not exist "project.godot" (
    echo [ERROR] project.godot not found next to this script.
    echo         Put this .bat inside the project folder and run it again.
    pause
    exit /b 1
)

rem ---- precompute, so no %ProgramFiles(x86)% inside a block ----
set "PF86=%ProgramFiles(x86)%"
set "USER_HOME=%USERPROFILE%"

set "GODOT_EXE="

rem 1) environment variable (quotes tolerated)
if defined GODOT_PATH (
    call :trim "%GODOT_PATH%"
    if exist "!TRIM_RESULT!" set "GODOT_EXE=!TRIM_RESULT!"
)

rem 2) remembered answer
if not defined GODOT_EXE if exist "godot_path.txt" (
    for /f "usebackq delims=" %%P in ("godot_path.txt") do (
        if not defined GODOT_EXE (
            call :trim "%%~P"
            if exist "!TRIM_RESULT!" set "GODOT_EXE=!TRIM_RESULT!"
        )
    )
)

rem 3) common install folders
if not defined GODOT_EXE call :scan_common

rem 4) PATH
if not defined GODOT_EXE for /f "delims=" %%G in ('where godot 2^>nul') do (
    if not defined GODOT_EXE set "GODOT_EXE=%%G"
)

rem 5) ask the user
if not defined GODOT_EXE call :ask_engine

if not defined GODOT_EXE goto :no_engine

rem ---- console twin, so import errors are actually visible ----
for %%A in ("%GODOT_EXE%") do (
    set "EXE_DIR=%%~dpA"
    set "EXE_BASE=%%~nA"
)
set "IMPORT_EXE=%GODOT_EXE%"
set "CONSOLE_EXE=!EXE_DIR!!EXE_BASE!_console.exe"
if exist "!CONSOLE_EXE!" set "IMPORT_EXE=!CONSOLE_EXE!"

rem ---- a fresh copy has no .godot/ (it is gitignored) -> import once ----
set "NEED_IMPORT="
if not exist ".godot\imported" set "NEED_IMPORT=1"
if not exist ".godot\uid_cache.bin" set "NEED_IMPORT=1"

echo Engine : %GODOT_EXE%
echo Project: %~dp0
if defined NEED_IMPORT echo Import : first run, importing assets, this takes a while ...
echo.

if defined NEED_IMPORT (
    "%IMPORT_EXE%" --headless --path "%~dp0." --import
    if not exist ".godot\imported" (
        echo.
        echo [WARN] Asset import did not finish; pictures may be missing.
        echo        If this repeats, make sure the engine is Godot 4.x.
        echo.
    )
)

"%GODOT_EXE%" --path "%~dp0." %*
set "RC=%ERRORLEVEL%"
if not "%RC%"=="0" (
    echo.
    echo [ERROR] Exited with code %RC%.
    pause
)
exit /b %RC%

rem ------------------------------------------------------------
:scan_common
for %%D in (
    "!USER_HOME!\AppData\Local\Programs\Godot"
    "!USER_HOME!\AppData\Local\Programs"
    "C:\Godot"
    "D:\Godot"
    "D:\rj\godot"
    "D:\rj"
    "C:\Program Files\Godot"
    "%PF86%\Godot"
    "!USER_HOME!\Downloads"
    "!USER_HOME!\Desktop"
    "C:\Tools\Godot"
    "D:\Tools\Godot"
    "E:\Godot"
    "E:\rj\godot"
) do (
    if not defined GODOT_EXE if exist "%%~D\" call :scan_dir "%%~D"
)
exit /b 0

:scan_dir
if not defined GODOT_EXE for /f "delims=" %%F in ('dir /b /s "%~1\Godot_v4*.exe" 2^>nul') do (
    if not defined GODOT_EXE set "GODOT_EXE=%%F"
)
if not defined GODOT_EXE for /f "delims=" %%F in ('dir /b /s "%~1\godot*.exe" 2^>nul') do (
    if not defined GODOT_EXE set "GODOT_EXE=%%F"
)
exit /b 0

:ask_engine
echo.
echo [INFO] Godot 4 was not found automatically.
echo        Paste the full path of the Godot .exe and press Enter.
echo        You can also drag the .exe file into this window.
echo        Example: C:\Godot\Godot_v4.7.2-stable_win64.exe
echo.
set "ANSWER="
set /p "ANSWER=Godot path: "
if not defined ANSWER exit /b 0
call :trim "!ANSWER!"
set "ANSWER=!TRIM_RESULT!"
if exist "!ANSWER!\" (
    for /f "delims=" %%F in ('dir /b /s "!ANSWER!\Godot_v4*.exe" 2^>nul') do (
        if not defined GODOT_EXE set "GODOT_EXE=%%F"
    )
) else if exist "!ANSWER!" (
    set "GODOT_EXE=!ANSWER!"
)
if defined GODOT_EXE (
    > "godot_path.txt" echo !GODOT_EXE!
    echo [OK] Path remembered in godot_path.txt
)
exit /b 0

rem strip quotes and surrounding spaces: %~1 -> !TRIM_RESULT!
:trim
set "TRIM_RESULT=%~1"
set "TRIM_RESULT=!TRIM_RESULT:"=!"
:trim_loop
if not defined TRIM_RESULT exit /b 0
if "!TRIM_RESULT:~-1!"==" " (
    set "TRIM_RESULT=!TRIM_RESULT:~0,-1!"
    goto :trim_loop
)
if "!TRIM_RESULT:~0,1!"==" " (
    set "TRIM_RESULT=!TRIM_RESULT:~1!"
    goto :trim_loop
)
exit /b 0

:no_engine
echo [ERROR] Godot 4 executable not found.
echo.
echo Fix it in any of these ways:
echo   1^) install Godot 4 and run this file again; or
echo   2^) set GODOT_PATH first, for example:
echo        set GODOT_PATH=C:\Godot\Godot_v4.7.2-stable_win64.exe
echo        (or set it once in the Windows environment variables)
echo   3^) write the full .exe path into godot_path.txt next to this file.
pause
exit /b 1