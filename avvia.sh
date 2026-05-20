#!/bin/bash
echo ""
echo "============================================================"
echo "  Audit Scontistiche Fornitori - American Cash x BIP"
echo "============================================================"
echo ""

# Controlla Python
if ! command -v python3 &> /dev/null; then
    echo "ERRORE: Python 3 non trovato."
    echo "Installa Python da https://www.python.org/downloads/"
    exit 1
fi

# Installa dipendenze se necessario
python3 -c "import flask" 2>/dev/null || {
    echo "Installazione dipendenze..."
    pip3 install flask pandas openpyxl
}

echo ""
echo "  Apri il browser su: http://localhost:5000"
echo "  Per chiudere premi CTRL+C"
echo ""

# Apri browser (Mac)
if [[ "$OSTYPE" == "darwin"* ]]; then
    sleep 1 && open "http://localhost:5000" &
fi

python3 app.py
