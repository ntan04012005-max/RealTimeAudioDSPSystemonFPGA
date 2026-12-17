@echo off
REM ------------------------------------------------------------------
REM  Nap output_files\wavegen.sof vao kit DE10-Standard qua cap USB-Blaster II.
REM  Chuoi JTAG cua DE10-Standard co 2 chip: @1 = HPS (ARM), @2 = FPGA 5CSXFC6D6.
REM  File .sof chi ton tai den khi tat nguon board: bat lai nguon thi phai nap lai.
REM ------------------------------------------------------------------
cd /d "%~dp0"
set QBIN=D:\primequartus\quartus\bin64
if not exist "%QBIN%\quartus_pgm.exe" set QBIN=

if not exist output_files\wavegen.sof (
    echo Chua co output_files\wavegen.sof - hay chay build.bat truoc.
    pause
    exit /b 1
)

echo [1/2] Tim cap nap (board phai duoc cam nguon + cap USB vao cong USB-Blaster)...
"%QBIN%\jtagconfig"
echo.
echo [2/2] Dang nap wavegen.sof vao chip so 2 (FPGA)...
"%QBIN%\quartus_pgm" -c 1 -m JTAG -o "p;output_files\wavegen.sof@2"
echo.
if errorlevel 1 (
    echo ===== NAP THAT BAI - xem muc "Xu ly su co" trong file Huong_dan_nap_kit_DE10.docx =====
) else (
    echo ===== NAP THANH CONG - kiem tra den LEDR4, LEDR0 sang, LEDR2 nhay =====
)
pause
