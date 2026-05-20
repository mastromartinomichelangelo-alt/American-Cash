@echo off
echo.
echo ============================================================
echo   Audit Scontistiche Fornitori - American Cash x BIP
echo ============================================================
echo.

:: Controlla Python
python --version > nul 2>&1
if errorlevel 1 (
    echo ERRORE: Python non trovato.
    echo Scarica Python da https://www.python.org/downloads/
    echo Durante l'installazione spunta "Add Python to PATH"
    pause
    exit /b 1
)

:: Installa dipendenze se necessario
echo Verifica dipendenze...
python -c "import flask" > nul 2>&1
if errorlevel 1 (
    echo Installazione Flask...
    pip install flask pandas openpyxl
)

:: Avvia l'app
echo.
echo  Apertura browser su http://localhost:5000
echo  Per chiudere premi CTRL+C in questa finestra
echo.
start "" "http://localhost:5000"
python app.py

pause
