@echo off
REM Build script for blink.asm  (W65C134SXB LED counter demo)
REM Tools required: WDCTools (WDC02AS, WDCLN, WDCSYM, WDCOBJ, EasySXB)
REM Install WDCTools from https://wdc65xx.com/downloads/

echo Cleaning old build artifacts...
del /q *.bin *.obj *.lst *.hex *.s28 *.sym 2>nul

echo.
echo Assembling blink.asm...
WDC02AS -g -l -DUSING_134 blink.asm
if errorlevel 1 (
    echo ASSEMBLY FAILED
    pause
    exit /b 1
)

echo.
echo Linking (Intel HEX)...
WDCLN -g -sz -t -HI blink
if errorlevel 1 (
    echo LINK FAILED
    pause
    exit /b 1
)

echo.
echo Linking (Motorola S28)...
WDCLN -g -sz -t -HM28 blink

echo.
echo Linking (binary)...
WDCLN -g -sz -t -HZ blink

echo.
echo Generating symbol and object listings...
WDCSYM -A -L blink.sym > blink_sym.txt
WDCOBJ blink       > blink_obj.txt

echo.
echo === Build complete! ===
echo Load blink.hex into EasySXB, then jump to $2000
echo.

echo Launching EasySXB...
easysxb.exe

pause
