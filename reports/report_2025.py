#!/usr/bin/env python3
"""
report_2025.py — Report riconciliazione completa 2025
Eseguibile da riga di comando: python3 report_2025.py
"""
import sys
import os
sys.path.insert(0, os.path.dirname(os.path.dirname(__file__)))

import sqlite3
from engine.rules_engine import RulesEngine, D
from db.init_db import init, DB_PATH

SEP = "─" * 68

def fmt_eur(v):
    return f"€{v:>12,.2f}"

def fmt_delta(v):
    if abs(v) < 0.05:
        return f"  {'€0,00':>12}"
    sign = "+" if v > 0 else ""
    return f"  {sign}€{v:>10,.2f}"

def stato_icon(s):
    return {"CHIUSO":"✓","APERTO":"⚠","ANOMALIA":"🔴","ECCESSO":"⬆"}.get(s, "?")

def run_report():
    # Init DB
    if not os.path.exists(DB_PATH):
        print("Inizializzazione database...")
        init(DB_PATH)

    engine = RulesEngine(DB_PATH)
    conn = sqlite3.connect(DB_PATH)
    conn.row_factory = sqlite3.Row

    # Genera accrual per fornitori con fatturato
    FORNITORI_FF = ['FHP', 'ZUEGG', '3M', 'SUTTER', 'HALEON']
    for sup in FORNITORI_FF:
        accruals = engine.compute_ff_on_annual_revenue(sup, 2025)
        if accruals:
            engine.save_accruals(accruals)

    print()
    print("=" * 68)
    print("  AUDIT SCONTISTICHE FORNITORI — American Cash S.r.l.")
    print("  Anno: 2025  |  Elaborato il:", __import__('datetime').date.today())
    print("=" * 68)

    # Totali globali da tabella reconciliation (dati analisi manuale)
    recs = conn.execute("""
        SELECT * FROM reconciliation
        WHERE anno = 2025
        ORDER BY supplier_id, rule_type_codice
    """).fetchall()

    # Raggruppa per fornitore
    from collections import defaultdict
    by_sup = defaultdict(list)
    for r in recs:
        by_sup[r['supplier_id']].append(dict(r))

    tot_atteso = tot_liquidato = tot_delta = 0
    n_chiusi = n_aperti = n_anomalie = 0

    for sup_id in ['FHP','ZUEGG','3M','SUTTER','HALEON','HALEON','PURINA','FERRERO','UNILEVER']:
        if sup_id not in by_sup:
            continue
        righe = by_sup.pop(sup_id, [])
        if not righe:
            continue

        # Dati fornitore
        sup = conn.execute(
            "SELECT * FROM supplier WHERE id=?", (sup_id,)
        ).fetchone()
        fat = conn.execute(
            "SELECT fatturato_netto FROM fatturato_contabile WHERE supplier_id=? AND anno=2025",
            (sup_id,)
        ).fetchone()

        print()
        print(SEP)
        rag = sup['ragione_sociale'] if sup else sup_id
        fat_str = f"  |  Fatt. netto: {fmt_eur(fat['fatturato_netto'])}" if fat else ""
        print(f"  {rag}{fat_str}")
        print(f"  Contratto: {sup['codice_vegé'] or '?'}/25  |  Stato: {sup['note'] or '?'}")
        print(SEP)

        # Header tabella
        print(f"  {'Voce':<28} {'Atteso':>12}  {'Liquidato':>12}  {'Delta':>12}  Stato")
        print(f"  {'-'*28} {'-'*12}  {'-'*12}  {'-'*12}  -----")

        sup_atteso = sup_liquidato = sup_delta = 0
        for r in righe:
            att = r['atteso_totale']
            liq = r['liquidato_totale']
            delta = r['delta']
            stato = r['stato']
            icon = stato_icon(stato)

            voce = r['rule_type_codice'].replace('_',' ').title()[:28]
            print(f"  {voce:<28} {fmt_eur(att)}  {fmt_eur(liq)} {fmt_delta(delta)}  {icon} {stato}")

            sup_atteso += att
            sup_liquidato += liq
            sup_delta += (delta or 0)

            if stato == 'CHIUSO':    n_chiusi += 1
            elif stato == 'APERTO':  n_aperti += 1
            elif stato == 'ANOMALIA':n_anomalie += 1

        print(f"  {'─'*28} {'─'*12}  {'─'*12}  {'─'*12}")
        print(f"  {'TOTALE FORNITORE':<28} {fmt_eur(sup_atteso)}  {fmt_eur(sup_liquidato)} {fmt_delta(sup_delta)}")

        tot_atteso    += sup_atteso
        tot_liquidato += sup_liquidato
        tot_delta     += sup_delta

    # Fornitori parziali (senza riconciliazione numerica)
    for sup_id, note in [('PURINA','Parziale'),('FERRERO','Parziale'),('UNILEVER','Parziale')]:
        sup = conn.execute("SELECT * FROM supplier WHERE id=?", (sup_id,)).fetchone()
        if not sup:
            continue
        print()
        print(SEP)
        print(f"  {sup['ragione_sociale']}")
        print(f"  Contratto: {sup['codice_vegé'] or '?'}/25  |  Stato: {sup['note'] or note}")
        print(SEP)
        print(f"  ⚠  Analisi in corso — dati non ancora riconciliati numericamente")
        print(f"     Dati mancanti: fatturato contabile da Spark, acconti bimestrali")

    # RIEPILOGO GLOBALE
    print()
    print("=" * 68)
    print("  RIEPILOGO GLOBALE 2025")
    print("=" * 68)
    print(f"  {'Totale atteso':.<40} {fmt_eur(tot_atteso)}")
    print(f"  {'Totale liquidato':.<40} {fmt_eur(tot_liquidato)}")
    print(f"  {'Delta (liquidato − atteso)':.<40} {fmt_delta(tot_delta)}")
    print()
    n_tot = n_chiusi + n_aperti + n_anomalie
    print(f"  Voci chiuse:   {n_chiusi:>3} / {n_tot}")
    print(f"  Voci aperte:   {n_aperti:>3} / {n_tot}   ← attesa documentazione")
    print(f"  Anomalie:      {n_anomalie:>3} / {n_tot}   ← richiede analisi")
    print()

    # ANOMALIE DETTAGLIO
    anomalie = conn.execute("""
        SELECT r.*, s.ragione_sociale
        FROM reconciliation r
        JOIN supplier s ON r.supplier_id = s.id
        WHERE r.anno = 2025 AND r.stato = 'ANOMALIA'
        ORDER BY abs(r.delta) DESC
    """).fetchall()

    if anomalie:
        print(SEP)
        print("  ANOMALIE APERTE — azione richiesta")
        print(SEP)
        for a in anomalie:
            print(f"\n  🔴 {a['ragione_sociale']} — {a['rule_type_codice']}")
            print(f"     Atteso:    {fmt_eur(a['atteso_totale'])}")
            print(f"     Liquidato: {fmt_eur(a['liquidato_totale'])}")
            print(f"     Delta:    {fmt_delta(a['delta'])}  ({a['delta_pct']:.2f}%)")
            if a['note']:
                print(f"     Nota: {a['note']}")

    print()
    print("=" * 68)
    print("  Fornitori in perimetro: 8  |  Dati al: 31/12/2025")
    print("  Sistema: Audit Scontistiche v1.0 — BIP × American Cash")
    print("=" * 68)
    print()

    conn.close()

if __name__ == '__main__':
    run_report()
