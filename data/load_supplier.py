#!/usr/bin/env python3
"""
load_supplier.py — Carica dati di un nuovo fornitore nel sistema

Uso:
  python3 load_supplier.py --fornitore NUOVO --fatturato fatturato.xlsx
  python3 load_supplier.py --fornitore NUOVO --liquidazioni docs.xlsx
  python3 load_supplier.py --fornitore NUOVO --interventi interventi.xlsx
  python3 load_supplier.py --status          (mostra stato tutti i fornitori)
"""
import argparse
import sqlite3
import os
import sys
import uuid
import pandas as pd
from decimal import Decimal, ROUND_HALF_UP

sys.path.insert(0, os.path.dirname(os.path.dirname(__file__)))
from db.init_db import DB_PATH

def D(v):
    return Decimal(str(v)).quantize(Decimal("0.01"), rounding=ROUND_HALF_UP)

def get_conn():
    conn = sqlite3.connect(DB_PATH)
    conn.execute("PRAGMA foreign_keys = ON")
    conn.row_factory = sqlite3.Row
    return conn

# ─────────────────────────────────────────────────────────────
# CARICAMENTO FATTURATO CONTABILE
# ─────────────────────────────────────────────────────────────

def load_fatturato(supplier_id: str, filepath: str):
    """
    Formato atteso Excel (da Spark contabilità):
    Colonne: tipo_documento | data | numero | imponibile
    tipo_documento: TD01 = fattura acquisto, TD04 = nota credito
    """
    print(f"\n  Caricamento fatturato: {filepath}")
    df = pd.read_excel(filepath, dtype=str)
    df.columns = [c.strip().lower().replace(' ','_') for c in df.columns]

    # Normalizza nomi colonne comuni da Spark
    rename_map = {
        'tipo':'tipo_documento', 'tipo_doc':'tipo_documento',
        'importo':'imponibile', 'valore':'imponibile',
        'data_doc':'data', 'data_fattura':'data'
    }
    df = df.rename(columns={k:v for k,v in rename_map.items() if k in df.columns})

    acquisti = 0.0
    nc = 0.0

    if 'imponibile' in df.columns:
        df['imponibile'] = pd.to_numeric(df['imponibile'].str.replace(',','.'), errors='coerce').fillna(0)

    if 'tipo_documento' in df.columns:
        mask_acq = df['tipo_documento'].str.upper().str.contains('TD01|FATTURA|ACQ', na=False)
        mask_nc  = df['tipo_documento'].str.upper().str.contains('TD04|NOTA|NC', na=False)
        acquisti = float(df.loc[mask_acq, 'imponibile'].sum())
        nc       = float(df.loc[mask_nc, 'imponibile'].sum()) * -1  # negativo
    else:
        # Se non c'è colonna tipo, assume tutto fatture acquisto
        acquisti = float(df['imponibile'].sum()) if 'imponibile' in df.columns else 0.0

    netto = acquisti + nc  # nc è già negativo

    conn = get_conn()
    conn.execute("""
        INSERT OR REPLACE INTO fatturato_contabile
        (id, supplier_id, anno, totale_acquisti, totale_nc, fatturato_netto,
         fonte, data_estrazione)
        VALUES (?,?,2025,?,?,?,'SPARK_CONTABILE',date('now'))
    """, (f"FC_{supplier_id}_2025", supplier_id, acquisti, nc, netto))
    conn.commit()
    conn.close()

    print(f"  ✓ Fatture acquisto: €{acquisti:,.2f}")
    print(f"  ✓ Note credito:     €{nc:,.2f}")
    print(f"  ✓ Fatturato netto:  €{netto:,.2f}")

# ─────────────────────────────────────────────────────────────
# CARICAMENTO LIQUIDAZIONI
# ─────────────────────────────────────────────────────────────

def load_liquidazioni(supplier_id: str, filepath: str):
    """
    Formato atteso Excel:
    Colonne: tipo_documento | numero | data | imponibile | causale | periodo_da | periodo_a
    """
    print(f"\n  Caricamento liquidazioni: {filepath}")
    df = pd.read_excel(filepath, dtype=str)
    df.columns = [c.strip().lower().replace(' ','_') for c in df.columns]

    rename_map = {
        'tipo':'tipo_documento','importo':'imponibile',
        'data_doc':'data','causale_raw':'causale',
        'num':'numero','n_doc':'numero'
    }
    df = df.rename(columns={k:v for k,v in rename_map.items() if k in df.columns})

    conn = get_conn()
    n = 0
    for _, row in df.iterrows():
        try:
            imp_raw = str(row.get('imponibile',0)).replace(',','.')
            imp = float(imp_raw) if imp_raw not in ('','nan') else 0.0
            if imp == 0:
                continue

            tipo = str(row.get('tipo_documento','FT')).upper().strip()
            data = str(row.get('data','')).strip()[:10] or '2025-12-31'
            anno = int(data[:4]) if len(data) >= 4 else 2025
            num  = str(row.get('numero','')).strip()
            caus = str(row.get('causale','')).strip()
            p_da = str(row.get('periodo_da','')).strip()[:10] or None
            p_a  = str(row.get('periodo_a', '')).strip()[:10] or None

            doc_id = f"LIQ_{supplier_id}_{num or uuid.uuid4().hex[:8]}"
            conn.execute("""
                INSERT OR REPLACE INTO liquidation_doc
                (id, supplier_id, numero_documento, tipo_documento, data_documento,
                 imponibile, causale_raw, periodo_rif_da, periodo_rif_a, anno_rif, fonte)
                VALUES (?,?,?,?,?,?,?,?,?,?,'EXCEL')
            """, (doc_id, supplier_id, num, tipo, data, imp, caus, p_da, p_a, anno))
            n += 1
        except Exception as e:
            print(f"  ⚠ Riga saltata: {e}")

    conn.commit()
    conn.close()
    print(f"  ✓ {n} documenti caricati")

# ─────────────────────────────────────────────────────────────
# CARICAMENTO INTERVENTI SPARK (PF1/PN1/LF1/AD1)
# ─────────────────────────────────────────────────────────────

def load_interventi(supplier_id: str, filepath: str):
    """
    Formato: export Spark Interventi_2025
    Colonne attese (come dai PDF già analizzati):
    Id Prodotto | Descrizione | Tipo Sconto | Valore Percentuale |
    Valore Sconto Ordinato | Valore Sconto Consegnato | Valore Liquidato |
    Differenza | Data Creazione Documento | Numero Documento
    """
    print(f"\n  Caricamento interventi Spark: {filepath}")

    # Prova a leggere Excel o CSV
    if filepath.endswith('.csv'):
        df = pd.read_csv(filepath, dtype=str, sep=None, engine='python')
    else:
        df = pd.read_excel(filepath, dtype=str)

    df.columns = [c.strip().lower()
                   .replace(' ','_')
                   .replace('.','_')
                   .replace('/','_') for c in df.columns]

    # Mapping colonne Spark → schema
    col_map = {
        'id_prodotto':'codice_articolo',
        'descrizione_prodotto':'descrizione_articolo',
        'tipo_sconto':'tipo_sconto_raw',
        'valore_percentuale':'valore_pct',
        'valore_sconto_ordinato':'valore_ordinato',
        'valore_sconto_consegnato':'valore_consegnato',
        'valore_liquidato':'valore_liquidato',
        'differenza':'differenza',
        'data_creazione_documento':'data_documento',
        'numero_documento':'numero_documento',
        'erogato_con_nota_credito':'erogato_nc'
    }
    df = df.rename(columns={k:v for k,v in col_map.items() if k in df.columns})

    conn = get_conn()
    n = 0
    tot_diff = 0.0

    for _, row in df.iterrows():
        try:
            tipo_raw = str(row.get('tipo_sconto_raw','')).strip()
            # Estrai codice tipo (es. "PN1 - PN1-SC.% CON N. CREDITO" → "PN1")
            tipo = tipo_raw.split('-')[0].strip().upper()[:10] if tipo_raw else 'UNK'

            def parse_num(col):
                v = str(row.get(col,0)).replace(',','.').strip()
                return float(v) if v not in ('','nan','None') else 0.0

            diff = parse_num('differenza')
            tot_diff += diff

            int_id = f"INT_{supplier_id}_{uuid.uuid4().hex[:12]}"
            conn.execute("""
                INSERT OR REPLACE INTO spark_intervention
                (id, supplier_id, codice_articolo, descrizione_articolo,
                 tipo_sconto, valore_pct, valore_ordinato, valore_consegnato,
                 valore_liquidato, differenza, data_documento, numero_documento, anno)
                VALUES (?,?,?,?,?,?,?,?,?,?,?,?,2025)
            """, (
                int_id, supplier_id,
                str(row.get('codice_articolo','')).strip(),
                str(row.get('descrizione_articolo','')).strip(),
                tipo,
                parse_num('valore_pct'),
                parse_num('valore_ordinato'),
                parse_num('valore_consegnato'),
                parse_num('valore_liquidato'),
                diff,
                str(row.get('data_documento','')).strip()[:10],
                str(row.get('numero_documento','')).strip()
            ))
            n += 1
        except Exception as e:
            print(f"  ⚠ Riga saltata: {e}")

    conn.commit()
    conn.close()
    print(f"  ✓ {n} interventi caricati")
    print(f"  ✓ Totale differenza (da liquidare): €{tot_diff:,.2f}")

# ─────────────────────────────────────────────────────────────
# STATUS FORNITORI
# ─────────────────────────────────────────────────────────────

def show_status():
    conn = get_conn()
    print("\n" + "="*68)
    print("  STATO FORNITORI NEL SISTEMA")
    print("="*68)
    print(f"  {'Fornitore':<30} {'Fatturato':>14} {'Liq.docs':>8} {'Interventi':>10} {'Stato'}")
    print(f"  {'-'*30} {'-'*14} {'-'*8} {'-'*10} -----")

    suppliers = conn.execute("SELECT * FROM supplier ORDER BY id").fetchall()
    for s in suppliers:
        fat = conn.execute(
            "SELECT fatturato_netto FROM fatturato_contabile WHERE supplier_id=? AND anno=2025",
            (s['id'],)
        ).fetchone()
        n_liq = conn.execute(
            "SELECT COUNT(*) FROM liquidation_doc WHERE supplier_id=? AND anno_rif=2025",
            (s['id'],)
        ).fetchone()[0]
        n_int = conn.execute(
            "SELECT COUNT(*) FROM spark_intervention WHERE supplier_id=? AND anno=2025",
            (s['id'],)
        ).fetchone()[0]
        n_agr = conn.execute(
            "SELECT COUNT(*) FROM agreement WHERE supplier_id=?",
            (s['id'],)
        ).fetchone()[0]

        fat_str = f"€{fat['fatturato_netto']:>12,.0f}" if fat else f"{'—':>14}"
        agr_ok  = "✓" if n_agr > 0 else "✗"
        print(f"  {s['ragione_sociale']:<30} {fat_str} {n_liq:>8} {n_int:>10}  {agr_ok} {s['note'] or ''}")

    conn.close()
    print()

# ─────────────────────────────────────────────────────────────
# MAIN
# ─────────────────────────────────────────────────────────────

if __name__ == '__main__':
    parser = argparse.ArgumentParser(
        description='Carica dati fornitore nel sistema audit scontistiche'
    )
    parser.add_argument('--fornitore',    help='ID fornitore (es. FHP, ZUEGG)')
    parser.add_argument('--fatturato',    help='File Excel fatturato contabile da Spark')
    parser.add_argument('--liquidazioni', help='File Excel documenti liquidazione')
    parser.add_argument('--interventi',   help='File Excel interventi Spark (PF1/PN1/LF1)')
    parser.add_argument('--status',       action='store_true', help='Mostra stato tutti i fornitori')
    args = parser.parse_args()

    if args.status:
        show_status()
        sys.exit(0)

    if not args.fornitore:
        print("Errore: specificare --fornitore oppure --status")
        parser.print_help()
        sys.exit(1)

    sup = args.fornitore.upper()

    if args.fatturato:
        load_fatturato(sup, args.fatturato)
    if args.liquidazioni:
        load_liquidazioni(sup, args.liquidazioni)
    if args.interventi:
        load_interventi(sup, args.interventi)

    if not any([args.fatturato, args.liquidazioni, args.interventi]):
        print(f"  Nessun file specificato per {sup}")
        print("  Usa --fatturato, --liquidazioni, --interventi")

    print("\n  Aggiorna il report con: python3 reports/report_2025.py\n")
