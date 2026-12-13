@echo off
setlocal
cd /d "%~dp0..\.."
set "LIMIT=%ProgramFiles%\Git\usr\bin\timeout.exe"
if not exist "%LIMIT%" (
  echo Install Git for Windows or use the command in tools\shop_trial\README.md.
  pause
  exit /b 1
)
if not defined GODOT set "GODOT=%CD%\.copies\godot-win\Godot_v4.7.2-stable_win64.exe"
if not exist "%GODOT%" (
  echo Set GODOT to the full path to the Godot 4.7.2 editor.
  pause
  exit /b 1
)
if not exist ".godot\global_script_class_cache.cfg" (
  "%LIMIT%" -k 10 300 "%GODOT%" --headless --import
  if errorlevel 1 goto failed
)
if /i "%~1"=="--check" (
  "%LIMIT%" -k 10 120 "%GODOT%" --headless --fixed-fps 15 res://tools/shop_trial/trial.tscn -- --trial shift --relief --autoplay
  if errorlevel 1 exit /b 1
  exit /b 0
)
"%LIMIT%" -k 10 43200 "%GODOT%" --windowed --resolution 1440x810 res://tools/shop_trial/trial.tscn -- %*
if errorlevel 1 goto failed
exit /b 0
:failed
echo Bramble could not finish the shop trial. Check your Godot log.
pause
exit /b 1
