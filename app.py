#!/usr/bin/env python3
"""
app.py — Web app Audit Scontistiche Fornitori
American Cash S.r.l. × BIP

Avvio:
    pip install flask
    python app.py
Poi apri: http://localhost:5000
"""
import os, sys, json, sqlite3, uuid
from datetime import datetime
from flask import Flask, render_template, jsonify, request, redirect, url_for

sys.path.insert(0, os.path.dirname(__file__))
from db.init_db import DB_PATH, init
from engine.rules_engine import RulesEngine

# Inizializza DB se non esiste
if not os.path.exists(DB_PATH):
    init(DB_PATH)

app     = Flask(__name__, template_folder='templates', static_folder='static')
engine  = RulesEngine(DB_PATH)

def get_conn():
    conn = sqlite3.connect(DB_PATH)
    conn.execute("PRAGMA foreign_keys = ON")
    conn.row_factory = sqlite3.Row
    return conn

# ─────────────────────────────────────────────────────────────
# HELPERS
# ─────────────────────────────────────────────────────────────

def stato_color(stato):
    return {
        'CHIUSO':   'success',
        'APERTO':   'warning',
        'ANOMALIA': 'danger',
        'PENDENTE': 'secondary',
        'ECCESSO':  'info',
    }.get(stato, 'secondary')

def fmt_eur(v):
    if v is None: return '—'
    return f"€ {float(v):,.2f}".replace(',', 'X').replace('.', ',').replace('X', '.')

# ─────────────────────────────────────────────────────────────
# ROUTES
# ─────────────────────────────────────────────────────────────

@app.route('/')
def dashboard():
    conn = get_conn()

    # KPI globali
    kpi = conn.execute("""
        SELECT
            SUM(atteso_totale)    as tot_atteso,
            SUM(liquidato_totale) as tot_liquidato,
            SUM(delta)            as tot_delta,
            SUM(CASE WHEN stato='CHIUSO'   THEN 1 ELSE 0 END) as n_chiusi,
            SUM(CASE WHEN stato='APERTO'   THEN 1 ELSE 0 END) as n_aperti,
            SUM(CASE WHEN stato='ANOMALIA' THEN 1 ELSE 0 END) as n_anomalie,
            COUNT(*) as n_tot
        FROM reconciliation WHERE anno=2025
    """).fetchone()

    # Fornitori con stato aggregato
    suppliers = conn.execute("""
        SELECT s.id, s.ragione_sociale, s.codice_vegé, s.note,
               f.fatturato_netto,
               COUNT(DISTINCT r.id) as n_voci,
               SUM(r.atteso_totale)    as tot_atteso,
               SUM(r.liquidato_totale) as tot_liquidato,
               SUM(r.delta)            as tot_delta,
               MAX(CASE WHEN r.stato='ANOMALIA' THEN 3
                        WHEN r.stato='APERTO'   THEN 2
                        WHEN r.stato='CHIUSO'   THEN 1
                        ELSE 0 END) as stato_rank
        FROM supplier s
        LEFT JOIN fatturato_contabile f ON f.supplier_id=s.id AND f.anno=2025
        LEFT JOIN reconciliation r ON r.supplier_id=s.id AND r.anno=2025
        GROUP BY s.id
        ORDER BY stato_rank DESC, s.ragione_sociale
    """).fetchall()

    def stato_label(rank):
        return {3:'ANOMALIA', 2:'APERTO', 1:'CHIUSO', 0:'IN ATTESA'}.get(rank, 'IN ATTESA')

    rows = []
    for s in suppliers:
        rank  = s['stato_rank'] or 0
        stato = stato_label(rank)
        rows.append({
            'id':            s['id'],
            'nome':          s['ragione_sociale'],
            'contratto':     f"{s['codice_vegé'] or '?'}/25",
            'fatturato':     fmt_eur(s['fatturato_netto']),
            'atteso':        fmt_eur(s['tot_atteso']),
            'liquidato':     fmt_eur(s['tot_liquidato']),
            'delta':         fmt_eur(s['tot_delta']),
            'delta_raw':     float(s['tot_delta'] or 0),
            'stato':         stato,
            'stato_color':   stato_color(stato),
            'n_voci':        s['n_voci'] or 0,
        })

    conn.close()
    return render_template('dashboard.html',
        kpi=dict(kpi), rows=rows,
        tot_atteso=fmt_eur(kpi['tot_atteso']),
        tot_liquidato=fmt_eur(kpi['tot_liquidato']),
        tot_delta=fmt_eur(kpi['tot_delta']),
        anno=2025)

@app.route('/fornitore/<supplier_id>')
def fornitore(supplier_id):
    conn = get_conn()

    sup = conn.execute("SELECT * FROM supplier WHERE id=?", (supplier_id,)).fetchone()
    if not sup:
        return redirect(url_for('dashboard'))

    fat = conn.execute(
        "SELECT * FROM fatturato_contabile WHERE supplier_id=? AND anno=2025",
        (supplier_id,)
    ).fetchone()

    voci = conn.execute("""
        SELECT * FROM reconciliation
        WHERE supplier_id=? AND anno=2025
        ORDER BY rule_type_codice
    """, (supplier_id,)).fetchall()

    docs = conn.execute("""
        SELECT * FROM liquidation_doc
        WHERE supplier_id=? AND anno_rif=2025
        ORDER BY data_documento DESC
    """, (supplier_id,)).fetchall()

    interventi = conn.execute("""
        SELECT tipo_sconto,
               COUNT(*) as n_righe,
               SUM(valore_ordinato)    as tot_ordinato,
               SUM(valore_consegnato)  as tot_consegnato,
               SUM(valore_liquidato)   as tot_liquidato,
               SUM(differenza)         as tot_differenza
        FROM spark_intervention
        WHERE supplier_id=? AND anno=2025
        GROUP BY tipo_sconto
    """, (supplier_id,)).fetchall()

    acc = conn.execute("""
        SELECT a.codice_contratto, av.numero_versione,
               av.valid_from, av.valid_to, av.status,
               COUNT(r.id) as n_regole
        FROM agreement_version av
        JOIN agreement a ON av.agreement_id=a.id
        LEFT JOIN rule r ON r.agreement_version_id=av.id
        WHERE a.supplier_id=?
        GROUP BY av.id
        ORDER BY av.valid_from
    """, (supplier_id,)).fetchall()

    # Totali fornitore
    tot_att = sum(float(v['atteso_totale'] or 0)    for v in voci)
    tot_liq = sum(float(v['liquidato_totale'] or 0) for v in voci)
    tot_del = tot_liq - tot_att

    # Stato globale fornitore
    stati = set(v['stato'] for v in voci)
    if 'ANOMALIA' in stati:   stato_glob = 'ANOMALIA'
    elif 'APERTO' in stati:   stato_glob = 'APERTO'
    elif voci:                stato_glob = 'CHIUSO'
    else:                     stato_glob = 'IN ATTESA'

    voci_list = []
    for v in voci:
        att   = float(v['atteso_totale'] or 0)
        liq   = float(v['liquidato_totale'] or 0)
        delta = float(v['delta'] or 0)
        voci_list.append({
            'voce':      v['rule_type_codice'].replace('_',' ').title(),
            'tipo_liq':  v['tipo_liquidazione'],
            'atteso':    fmt_eur(att),
            'liquidato': fmt_eur(liq),
            'delta':     fmt_eur(delta),
            'delta_raw': delta,
            'delta_pct': f"{abs(float(v['delta_pct'] or 0)):.2f}%",
            'stato':     v['stato'],
            'stato_color': stato_color(v['stato']),
            'note':      v['note'] or '',
        })

    docs_list = [{
        'numero':    d['numero_documento'] or '—',
        'tipo':      d['tipo_documento'],
        'data':      d['data_documento'],
        'importo':   fmt_eur(d['imponibile']),
        'causale':   (d['causale_raw'] or '')[:80],
        'periodo':   f"{d['periodo_rif_da'] or ''} → {d['periodo_rif_a'] or ''}",
    } for d in docs]

    int_list = [{
        'tipo':          i['tipo_sconto'],
        'n_righe':       i['n_righe'],
        'tot_ordinato':  fmt_eur(i['tot_ordinato']),
        'tot_consegnato':fmt_eur(i['tot_consegnato']),
        'tot_liquidato': fmt_eur(i['tot_liquidato']),
        'tot_diff':      fmt_eur(i['tot_differenza']),
        'diff_raw':      float(i['tot_differenza'] or 0),
        'alert':         abs(float(i['tot_differenza'] or 0)) > 5,
    } for i in interventi]

    acc_list = [{
        'contratto':   a['codice_contratto'],
        'versione':    a['numero_versione'],
        'dal':         a['valid_from'],
        'al':          a['valid_to'] or 'aperto',
        'status':      a['status'],
        'n_regole':    a['n_regole'],
    } for a in acc]

    conn.close()
    return render_template('fornitore.html',
        sup=dict(sup),
        fat=dict(fat) if fat else None,
        fat_fmt=fmt_eur(fat['fatturato_netto']) if fat else '—',
        voci=voci_list,
        docs=docs_list,
        interventi=int_list,
        accordi=acc_list,
        tot_atteso=fmt_eur(tot_att),
        tot_liquidato=fmt_eur(tot_liq),
        tot_delta=fmt_eur(tot_del),
        delta_raw=tot_del,
        stato_glob=stato_glob,
        stato_color=stato_color(stato_glob),
        anno=2025)

@app.route('/carica', methods=['GET','POST'])
def carica():
    """Pagina caricamento file — fatturato, liquidazioni, interventi."""
    conn  = get_conn()
    supps = conn.execute(
        "SELECT id, ragione_sociale FROM supplier ORDER BY ragione_sociale"
    ).fetchall()
    conn.close()

    messaggio = None
    if request.method == 'POST':
        sup_id   = request.form.get('supplier_id','').upper()
        tipo     = request.form.get('tipo_file')
        file_obj = request.files.get('file')

        if file_obj and sup_id and tipo:
            import tempfile, pandas as pd
            with tempfile.NamedTemporaryFile(suffix='.xlsx', delete=False) as tmp:
                file_obj.save(tmp.name)
                tmp_path = tmp.name

            try:
                from data.load_supplier import (
                    load_fatturato, load_liquidazioni, load_interventi
                )
                if tipo == 'fatturato':
                    load_fatturato(sup_id, tmp_path)
                    messaggio = ('success', f'Fatturato caricato per {sup_id}')
                elif tipo == 'liquidazioni':
                    load_liquidazioni(sup_id, tmp_path)
                    messaggio = ('success', f'Documenti liquidazione caricati per {sup_id}')
                elif tipo == 'interventi':
                    load_interventi(sup_id, tmp_path)
                    messaggio = ('success', f'Interventi Spark caricati per {sup_id}')

                # Ricalcola accrual e riconciliazione
                accruals = engine.compute_ff_on_annual_revenue(sup_id, 2025)
                if accruals:
                    engine.save_accruals(accruals)

            except Exception as e:
                messaggio = ('danger', f'Errore: {str(e)}')
            finally:
                os.unlink(tmp_path)

    return render_template('carica.html',
        suppliers=supps, messaggio=messaggio)

@app.route('/anomalie')
def anomalie():
    conn = get_conn()
    rows = conn.execute("""
        SELECT r.*, s.ragione_sociale, s.codice_vegé
        FROM reconciliation r
        JOIN supplier s ON r.supplier_id=s.id
        WHERE r.anno=2025 AND r.stato IN ('ANOMALIA','APERTO')
        ORDER BY abs(r.delta) DESC
    """).fetchall()

    items = [{
        'fornitore':   r['ragione_sociale'],
        'sup_id':      r['supplier_id'],
        'voce':        r['rule_type_codice'].replace('_',' ').title(),
        'atteso':      fmt_eur(r['atteso_totale']),
        'liquidato':   fmt_eur(r['liquidato_totale']),
        'delta':       fmt_eur(r['delta']),
        'delta_raw':   float(r['delta'] or 0),
        'delta_pct':   f"{abs(float(r['delta_pct'] or 0)):.2f}%",
        'stato':       r['stato'],
        'stato_color': stato_color(r['stato']),
        'note':        r['note'] or '',
    } for r in rows]

    conn.close()
    return render_template('anomalie.html', items=items, anno=2025)

@app.route('/api/kpi')
def api_kpi():
    """JSON per refresh asincrono KPI."""
    conn = get_conn()
    kpi = conn.execute("""
        SELECT SUM(atteso_totale) as att, SUM(liquidato_totale) as liq,
               SUM(delta) as delta,
               SUM(CASE WHEN stato='CHIUSO'   THEN 1 ELSE 0 END) as chiusi,
               SUM(CASE WHEN stato='ANOMALIA' THEN 1 ELSE 0 END) as anomalie,
               COUNT(*) as tot
        FROM reconciliation WHERE anno=2025
    """).fetchone()
    conn.close()
    return jsonify(dict(kpi))

if __name__ == '__main__':
    print("\n" + "="*52)
    print("  Audit Scontistiche — American Cash × BIP")
    print("  Apri il browser su: http://localhost:5000")
    print("="*52 + "\n")
    app.run(debug=False, port=5000, host='0.0.0.0')
