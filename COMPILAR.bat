@echo off
cd /d "%~dp0"

where pyw >nul 2>&1
if %errorlevel%==0 (
    start "" pyw "%~dp0compilar_gui.pyw"
    exit /b
)

where pythonw >nul 2>&1
if %errorlevel%==0 (
    start "" pythonw "%~dp0compilar_gui.pyw"
    exit /b
)

where py >nul 2>&1
if %errorlevel%==0 (
    start "" py -3 "%~dp0compilar_gui.pyw"
    exit /b
)

where python >nul 2>&1
if %errorlevel%==0 (
    start "" python "%~dp0compilar_gui.pyw"
    exit /b
)

echo ============================================================
echo   No se ha encontrado Python 3 en este ordenador.
echo   Descargalo desde: https://www.python.org/downloads/
echo   (Marca la casilla "Add python.exe to PATH" al instalar)
echo ============================================================
pause
