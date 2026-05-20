# Audit Scontistiche Fornitori — American Cash S.r.l.
**Progetto BIP × American Cash | Anno 2025**

---

## Struttura cartella

```
audit_system/
├── db/
│   ├── audit.db          ← DATABASE (non aprire direttamente)
│   ├── schema.sql        ← struttura tabelle
│   ├── seed_data.sql     ← dati 8 fornitori già analizzati
│   └── init_db.py        ← inizializza il DB (solo prima volta)
├── engine/
│   └── rules_engine.py   ← motore di calcolo
├── data/
│   └── load_supplier.py  ← carica nuovi fornitori
├── reports/
│   └── report_2025.py    ← report riconciliazione completo
└── README.md             ← questo file
```

---

## Setup iniziale (una volta sola per PC)

### 1. Installa Python
Scarica da https://www.python.org/downloads/ — versione 3.8 o superiore.
Durante l'installazione spunta **"Add Python to PATH"**.

### 2. Installa le dipendenze
Apri il Prompt dei comandi (cmd) e digita:
```
pip install pandas openpyxl
```

### 3. Inizializza il database
Dalla cartella audit_system:
```
python db\init_db.py
```
Risposta attesa: `✓ Database inizializzato`

### 4. Verifica che tutto funzioni
```
python reports\report_2025.py
```
Deve apparire il report con gli 8 fornitori.

---

## Uso quotidiano

### Vedere lo stato di tutti i fornitori
```
python data\load_supplier.py --status
```

### Caricare un nuovo fornitore (quando arrivano i file da American Cash)

**Passo 1 — fatturato contabile da Spark:**
```
python data\load_supplier.py --fornitore NOMEID --fatturato percorso\file.xlsx
```

**Passo 2 — documenti di liquidazione (FT/NC/ND):**
```
python data\load_supplier.py --fornitore NOMEID --liquidazioni percorso\file.xlsx
```

**Passo 3 — interventi articolo Spark (PF1/PN1/LF1):**
```
python data\load_supplier.py --fornitore NOMEID --interventi percorso\file.xlsx
```

**Passo 4 — aggiorna il report:**
```
python reports\report_2025.py
```

### ID fornitori attivi nel sistema
| ID | Ragione sociale | Stato |
|----|----------------|-------|
| FHP | FHP di R. Freudenberg SAS | Quasi chiuso |
| ZUEGG | Zuegg S.p.A. | ✓ Chiuso |
| 3M | 3M Italia S.r.l. | Parziale — anomalia aperta |
| SUTTER | A. Sutter S.p.A. | Quasi chiuso — anomalia aperta |
| HALEON | Haleon Italy S.r.l. | Quasi chiuso |
| FERRERO | Ferrero Commerciale Italia | In attesa dati |
| PURINA | Nestlé Purina Commerciale Italia | In attesa dati |
| UNILEVER | Unilever Home Care | In attesa dati |

---

## Formati file attesi da Spark

### Fatturato contabile
Export da Spark contabilità. Colonne minime:
`tipo_documento` | `data` | `numero` | `imponibile`

I tipo_documento TD01 = fatture acquisto, TD04 = note credito.

### Documenti liquidazione
Lista FT/NC/ND ricevute/emesse. Colonne minime:
`tipo_documento` | `numero` | `data` | `imponibile` | `causale`

Opzionali ma utili: `periodo_da` | `periodo_a`

### Interventi articolo
Export Spark "Interventi_2025" — stesso formato dei PDF già analizzati.
Colonne: come da export standard Spark (Id Prodotto, Tipo Sconto, ecc.)

---

## Regola operativa SharePoint

⚠️ **Non lavorare sul database contemporaneamente.**
Il file `audit.db` è condiviso — se due persone lo modificano nello stesso momento
i dati possono corrompersi. Coordinatevi via chat prima di caricare nuovi dati.

Flusso consigliato:
1. Sincronizza la cartella SharePoint (aspetta che OneDrive finisca)
2. Fai le tue modifiche (carica dati, esegui report)
3. Salva — OneDrive sincronizza automaticamente
4. Avvisa il team su Teams che hai finito

---

## Anomalie aperte al 31/12/2025

| Fornitore | Voce | Delta | Azione |
|-----------|------|-------|--------|
| 3M Italia | Interventi Spark PF1 | −€51.422 | Verificare se già inclusi nelle FT trimestrali al 49% |
| A. Sutter | Interventi Spark PN1 | −€3.968 | Richiedere saldo integrativo o conferma calcolo |

---

## Contatti progetto BIP
- Federico Licheri — responsabile di progetto
- Dario Canzi — attività operative
- Michelangelo Mastromartino — attività operative
- Margherita Losa — senior manager

*Versione sistema: 1.0 | Ultimo aggiornamento: maggio 2026*
