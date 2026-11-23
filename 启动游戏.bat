@echo off
setlocal
cd /d "%~dp0"

rem ============================================================
rem  Shanhaifumolu launcher
rem  Usage:
rem    double click      -> run the game
rem    launch.bat --editor   -> open Godot editor
rem    launch.bat --headless --quit  -> self check
rem  Set GODOT_PATH to override the engine path.
rem ============================================================

set "GODOT_EXE="

if not "%GODOT_PATH%"=="" if exist "%GODOT_PATH%" set "GODOT_EXE=%GODOT_PATH%"
if not defined GODOT_EXE if exist "D:\rj\godot\Godot_v4.7.2-stable_win64.exe" set "GODOT_EXE=D:\rj\godot\Godot_v4.7.2-stable_win64.exe"
if not defined GODOT_EXE if exist "C:\Program Files\Godot\Godot_v4.7.2-stable_win64.exe" set "GODOT_EXE=C:\Program Files\Godot\Godot_v4.7.2-stable_win64.exe"
if not defined GODOT_EXE if exist "C:\Program Files (x86)\Godot\Godot_v4.7.2-stable_win64.exe" set "GODOT_EXE=C:\Program Files (x86)\Godot\Godot_v4.7.2-stable_win64.exe"
if not defined GODOT_EXE for /f "delims=" %%G in ('where godot 2^>nul') do if not defined GODOT_EXE set "GODOT_EXE=%%G"

if not defined GODOT_EXE goto :no_engine

echo Engine : %GODOT_EXE%
echo Project: %~dp0
echo.

"%GODOT_EXE%" --path "%~dp0." %*
set "RC=%ERRORLEVEL%"
if not "%RC%"=="0" (
    echo.
    echo [ERROR] Exited with code %RC%.
    pause
)
exit /b %RC%

:no_engine
echo [ERROR] Godot executable not found.
echo Set GODOT_PATH first, for example:
echo     set GODOT_PATH=D:\rj\godot\Godot_v4.7.2-stable_win64.exe
pause
exit /b 1
