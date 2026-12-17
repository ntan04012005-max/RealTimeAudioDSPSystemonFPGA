@echo off
REM ------------------------------------------------------------------
REM  Bien dich project bang Quartus (tong hop + fit + tao .sof + timing).
REM  Can Quartus co mo hinh "final" cho 5CSXFC6 (Quartus Prime 16.0 tro len)
REM  thi moi xuat duoc file .sof. Quartus II 13.0 van bien dich duoc nhung
REM  KHONG tao file nap (thong bao "No programming file will be generated").
REM ------------------------------------------------------------------
cd /d "%~dp0"

set QSH=
if exist "D:\primequartus\quartus\bin64\quartus_sh.exe" set QSH=D:\primequartus\quartus\bin64\quartus_sh.exe
for %%V in (24.1std 23.1std 22.1std 21.1 20.1 19.1 18.1 18.0 17.1 17.0 16.1 16.0) do (
    if not defined QSH if exist "C:\intelFPGA_lite\%%V\quartus\bin64\quartus_sh.exe" set QSH=C:\intelFPGA_lite\%%V\quartus\bin64\quartus_sh.exe
    if not defined QSH if exist "C:\intelFPGA\%%V\quartus\bin64\quartus_sh.exe" set QSH=C:\intelFPGA\%%V\quartus\bin64\quartus_sh.exe
    if not defined QSH if exist "D:\intelFPGA_lite\%%V\quartus\bin64\quartus_sh.exe" set QSH=D:\intelFPGA_lite\%%V\quartus\bin64\quartus_sh.exe
)
if not defined QSH if exist "D:\altera\quartus\bin64\quartus_sh.exe" set QSH=D:\altera\quartus\bin64\quartus_sh.exe
if not defined QSH set QSH=quartus_sh

echo Dung: %QSH%
"%QSH%" --flow compile wavegen
echo.
if exist output_files\wavegen.sof (
    echo ===== XONG: output_files\wavegen.sof da san sang de nap =====
) else (
    echo ===== Khong co file .sof - xem compile log / README muc "Quartus 13.0" =====
)
pause
