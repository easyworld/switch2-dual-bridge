@echo off
setlocal
cd /d "%~dp0"
if exist ".venv\Scripts\pythonw.exe" (
    start "" "%~dp0.venv\Scripts\pythonw.exe" "%~dp0start-dual.pyw"
    exit /b 0
)
where.exe pythonw.exe >nul 2>&1
if not errorlevel 1 (
    start "" pythonw.exe "%~dp0start-dual.pyw"
    exit /b 0
)
for /d %%D in ("%APPDATA%\uv\python\cpython-3.*-windows-*") do (
    if exist "%%~fD\pythonw.exe" (
        start "" "%%~fD\pythonw.exe" "%~dp0start-dual.pyw"
        exit /b 0
    )
)
where.exe pyw.exe >nul 2>&1
if not errorlevel 1 (
    start "" pyw.exe -3 "%~dp0start-dual.pyw"
    exit /b 0
)
echo Python not found. Install Python 3 with Tcl/Tk and add it to PATH.
pause
exit /b 1
