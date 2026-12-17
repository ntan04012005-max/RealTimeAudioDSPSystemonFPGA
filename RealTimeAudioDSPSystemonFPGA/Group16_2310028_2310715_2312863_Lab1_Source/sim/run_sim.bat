@echo off
REM ------------------------------------------------------------------
REM  Chay toan bo mo phong roi ve "may hien song ao".
REM  Double-click file nay. Ket qua: sim\out\plots\*.png
REM ------------------------------------------------------------------
chcp 65001 >nul
cd /d "%~dp0"
set PYTHONIOENCODING=utf-8

set VSIM=D:\altera\modelsim_ase\win32aloem\vsim.exe
if not exist "%VSIM%" set VSIM=C:\altera\13.1\modelsim_ase\win32aloem\vsim.exe
if not exist "%VSIM%" set VSIM=vsim

if not exist out mkdir out
echo [1/2] Dang chay ModelSim (khoang 30 giay)...
"%VSIM%" -c -l out\sim.log -do run_all.do >nul

echo [2/2] Dang ve do thi...
python ..\scripts\plot_results.py

echo.
echo Mo thu muc anh: %~dp0out\plots
if not "%NOSTART%"=="1" start "" "%~dp0out\plots"
pause
