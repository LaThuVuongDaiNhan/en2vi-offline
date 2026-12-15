@echo off
cd /d "%~dp0"
echo ==================================================
echo   CAI DAT DICH OFFLINE (Argos Translate) cho DichAnh
echo   Can Internet cho lan cai nay, tai khoang 1 GB.
echo ==================================================
echo.

where py >nul 2>nul
if errorlevel 1 (
    echo Chua cai Python.
    echo Tai Python 3.12 tai: https://www.python.org/downloads/
    echo Khi cai, nho tick o "Add python.exe to PATH".
    pause
    exit /b 1
)

echo [1/2] Cai thu vien argostranslate...
py -m pip install --upgrade pip
py -m pip install argostranslate
if errorlevel 1 (
    echo.
    echo Cai argostranslate THAT BAI. Neu ban dung Python moi nhat,
    echo hay thu cai Python 3.12 roi chay lai file nay.
    pause
    exit /b 1
)

echo.
echo [2/2] Tai goi dich Anh - Viet...
py argos_server.py --install
if errorlevel 1 (
    pause
    exit /b 1
)

echo.
echo HOAN TAT! Mo lai DichAnh.ahk de dung che do offline.
pause
