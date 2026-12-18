@echo off
rem ==== UR5e solar cell layup: one-click start (double-click this file) ====
rem 1. gets the latest project version  2. clears MATLAB's cached Webots files
rem 3. checks that no other Webots is open  4. opens the world and starts it running
cd /d "%~dp0"
echo.
echo [1/4] Getting the latest project version...
git pull
echo.
echo [2/4] Clearing cached MATLAB-Webots files...
del /q "%TEMP%\protofile_matlab_*" 2>nul
del /q "%TEMP%\libController_thunk_*" 2>nul
echo.
echo [3/4] Checking for another Webots...
tasklist /fi "imagename eq webots-bin.exe" | find /i "webots-bin.exe" >nul
if not errorlevel 1 (
  echo Another Webots is still open. Close it ^(save nothing^), then double-click this file again.
  pause
  exit /b 1
)
echo.
echo [4/4] Starting Webots...
set "WB=C:\Program Files\Webots\msys64\mingw64\bin\webotsw.exe"
if not exist "%WB%" set "WB=%LOCALAPPDATA%\Programs\Webots\msys64\mingw64\bin\webotsw.exe"
if not exist "%WB%" (
  echo Webots not found. Open Webots yourself and use File, Open World:
  echo %~dp0webots\worlds\solar_cell_layup.wbt
  pause
  exit /b 1
)
start "" "%WB%" --mode=realtime "%~dp0webots\worlds\solar_cell_layup.wbt"
echo.
echo Webots is starting. MATLAB opens by itself after 10-30 s, then the robot runs.
echo Results: %~dp0webots\controllers\layup_matlab\results\results.txt
timeout /t 8 >nul
