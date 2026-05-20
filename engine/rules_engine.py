#!/usr/bin/env python3
"""
rules_engine.py — Motore di calcolo competenze attese
"""
import sqlite3
import json
import uuid
from datetime import date, datetime
from decimal import Decimal, ROUND_HALF_UP
from typing import Optional

def D(v):
    return Decimal(str(v)).quantize(Decimal("0.01"), rounding=ROUND_HALF_UP)

class RulesEngine:

    def __init__(self, db_path: str):
        self.db_path = db_path

    def _conn(self):
        conn = sqlite3.connect(self.db_path)
        conn.execute("PRAGMA foreign_keys = ON")
        conn.row_factory = sqlite3.Row
        return conn

    # ─────────────────────────────────────────────────────────
    # RISOLUZIONE VERSIONE ACCORDO
    # ─────────────────────────────────────────────────────────

    def get_active_version(self, supplier_id: str, data: str) -> Optional[dict]:
        """
        Trova la versione accordo valida per una data.
        Se non esiste versione esplicita, applica proroga tacita
        usando l'ultima versione scaduta.
        """
        conn = self._conn()
        # Cerca versione esplicita
        row = conn.execute("""
            SELECT av.*, a.supplier_id, a.codice_contratto, a.anno
            FROM agreement_version av
            JOIN agreement a ON av.agreement_id = a.id
            WHERE a.supplier_id = ?
              AND av.valid_from <= ?
              AND (av.valid_to IS NULL OR av.valid_to >= ?)
              AND av.status != 'SUPERSEDED'
            ORDER BY av.valid_from DESC
            LIMIT 1
        """, (supplier_id, data, data)).fetchone()

        if row:
            conn.close()
            return dict(row) | {'tacit': False}

        # Proroga tacita — ultima versione scaduta
        row = conn.execute("""
            SELECT av.*, a.supplier_id, a.codice_contratto, a.anno
            FROM agreement_version av
            JOIN agreement a ON av.agreement_id = a.id
            WHERE a.supplier_id = ?
              AND av.valid_to < ?
              AND av.status != 'SUPERSEDED'
            ORDER BY av.valid_to DESC
            LIMIT 1
        """, (supplier_id, data)).fetchone()

        conn.close()
        if row:
            return dict(row) | {'tacit': True}
        return None

    # ─────────────────────────────────────────────────────────
    # REGOLE PER VERSIONE
    # ─────────────────────────────────────────────────────────

    def get_rules(self, version_id: str, data: str, linea: str = None) -> list:
        conn = self._conn()
        rows = conn.execute("""
            SELECT r.*, rt.categoria, rt.metodo_calcolo, rt.codice as tipo_codice
            FROM rule r
            JOIN rule_type rt ON r.rule_type_id = rt.id
            WHERE r.agreement_version_id = ?
              AND (r.linea IS NULL OR r.linea = ?)
              AND (r.valid_from IS NULL OR r.valid_from <= ?)
              AND (r.valid_to IS NULL OR r.valid_to >= ?)
            ORDER BY r.priorita ASC
        """, (version_id, linea or '', data, data)).fetchall()
        conn.close()
        return [dict(r) for r in rows]

    # ─────────────────────────────────────────────────────────
    # CALCOLO FF SU FATTURATO ANNUO (metodo aggregato)
    # ─────────────────────────────────────────────────────────

    def compute_ff_on_annual_revenue(
        self,
        supplier_id: str,
        anno: int,
        iteration: int = 1
    ) -> list:
        """
        Calcola le competenze FF attese sul fatturato netto annuo.
        Usato per fornitori con FF liquidati annualmente (FHP, Zuegg ecc.)
        """
        conn = self._conn()

        # Fatturato netto
        fat = conn.execute("""
            SELECT fatturato_netto FROM fatturato_contabile
            WHERE supplier_id = ? AND anno = ?
        """, (supplier_id, anno)).fetchone()

        if not fat:
            conn.close()
            print(f"  ⚠️  Nessun fatturato contabile per {supplier_id} {anno}")
            return []

        fatturato_netto = D(fat['fatturato_netto'])

        # Versione accordo al 31/12 dell'anno
        data_ref = f"{anno}-12-31"
        version = self.get_active_version(supplier_id, data_ref)

        if not version:
            conn.close()
            print(f"  ⚠️  Nessuna versione accordo per {supplier_id} al {data_ref}")
            return []

        rules = self.get_rules(version['id'], data_ref)
        ff_rules = [r for r in rules if r['tipo_liquidazione'] in ('FT', 'NC', 'ND')]

        accruals = []
        for r in ff_rules:
            valore = (fatturato_netto * D(r['valore_pct'] / 100)).quantize(
                Decimal("0.01"), rounding=ROUND_HALF_UP
            ) if r['valore_pct'] > 0 else D(r['valore_eur'])

            tacit_note = " [PROROGA TACITA]" if version.get('tacit') else ""
            accrual_id = f"ACC_{supplier_id}_{anno}_{r['id']}_I{iteration}"

            accruals.append({
                'id': accrual_id,
                'supplier_id': supplier_id,
                'rule_id': r['id'],
                'rule_type_codice': r['tipo_codice'],
                'agreement_version_id': version['id'],
                'periodo_competenza': f"{anno}-01/{anno}-12",
                'anno': anno,
                'base_calcolo': float(fatturato_netto),
                'valore_atteso': float(valore),
                'tipo_liquidazione': r['tipo_liquidazione'],
                'condizionata': r['condizionata'],
                'stato': 'PENDING',
                'iteration': iteration,
                'note_calcolo': (
                    f"{version['codice_contratto']} v{version['numero_versione']}"
                    f"{tacit_note} | base={fatturato_netto} | "
                    f"{r['valore_pct']}%"
                )
            })

        conn.close()
        return accruals

    # ─────────────────────────────────────────────────────────
    # SALVATAGGIO ACCRUAL
    # ─────────────────────────────────────────────────────────

    def save_accruals(self, accruals: list):
        if not accruals:
            return
        conn = self._conn()
        for a in accruals:
            conn.execute("""
                INSERT OR REPLACE INTO expected_accrual
                (id, supplier_id, rule_id, rule_type_codice, agreement_version_id,
                 periodo_competenza, anno, base_calcolo, valore_atteso,
                 tipo_liquidazione, condizionata, stato, iteration, note_calcolo)
                VALUES
                (:id,:supplier_id,:rule_id,:rule_type_codice,:agreement_version_id,
                 :periodo_competenza,:anno,:base_calcolo,:valore_atteso,
                 :tipo_liquidazione,:condizionata,:stato,:iteration,:note_calcolo)
            """, a)
        conn.commit()
        conn.close()

    # ─────────────────────────────────────────────────────────
    # RICONCILIAZIONE
    # ─────────────────────────────────────────────────────────

    def reconcile(
        self,
        supplier_id: str,
        anno: int,
        tolleranza_eur: float = 5.0,
        tolleranza_pct: float = 0.1
    ) -> list:
        """
        Confronta atteso vs liquidato per fornitore × anno.
        Raggruppa per tipo_liquidazione.
        """
        conn = self._conn()

        # Atteso per tipo
        attesi = conn.execute("""
            SELECT rule_type_codice, tipo_liquidazione,
                   SUM(valore_atteso) as totale_atteso
            FROM expected_accrual
            WHERE supplier_id = ? AND anno = ?
              AND iteration = (
                  SELECT MAX(iteration) FROM expected_accrual e2
                  WHERE e2.supplier_id = expected_accrual.supplier_id
                    AND e2.anno = expected_accrual.anno
                    AND e2.rule_type_codice = expected_accrual.rule_type_codice
              )
            GROUP BY rule_type_codice, tipo_liquidazione
        """, (supplier_id, anno)).fetchall()

        # Liquidato per tipo documento
        liquidati = conn.execute("""
            SELECT tipo_documento, SUM(imponibile) as totale_liquidato
            FROM liquidation_doc
            WHERE supplier_id = ? AND anno_rif = ?
            GROUP BY tipo_documento
        """, (supplier_id, anno)).fetchall()

        liq_map = {r['tipo_documento']: D(r['totale_liquidato']) for r in liquidati}
        tot_liquidato = sum(liq_map.values()) if liq_map else D(0)

        results = []
        for row in attesi:
            atteso = D(row['totale_atteso'])
            tipo_liq = row['tipo_liquidazione']
            liquidato = liq_map.get(tipo_liq, D(0))
            delta = liquidato - atteso
            delta_pct = float(abs(delta) / atteso * 100) if atteso != 0 else 0

            if abs(float(delta)) <= tolleranza_eur or delta_pct <= tolleranza_pct:
                stato = 'CHIUSO'
            elif delta < 0 and delta_pct >= 5:
                stato = 'ANOMALIA'
            elif delta < 0:
                stato = 'APERTO'
            else:
                stato = 'ECCESSO'

            results.append({
                'supplier_id': supplier_id,
                'anno': anno,
                'rule_type_codice': row['rule_type_codice'],
                'tipo_liquidazione': tipo_liq,
                'atteso': float(atteso),
                'liquidato': float(liquidato),
                'delta': float(delta),
                'delta_pct': round(delta_pct, 3),
                'stato': stato
            })

        conn.close()
        return results
