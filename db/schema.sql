-- ============================================================
-- AUDIT SCONTISTICHE FORNITORI — American Cash S.r.l.
-- Schema SQLite v1.0
-- ============================================================

PRAGMA foreign_keys = ON;
PRAGMA journal_mode = WAL;

-- ─────────────────────────────────────────────────────────────
-- FORNITORI
-- ─────────────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS supplier (
    id              TEXT PRIMARY KEY,   -- es. "FHP", "ZUEGG"
    ragione_sociale TEXT NOT NULL,
    p_iva           TEXT,
    codice_spark    TEXT,               -- Id Partner Spark
    codice_vegé     TEXT,               -- codice contratto base
    email_referente TEXT,
    merceologia     TEXT,
    attivo          INTEGER DEFAULT 1,
    note            TEXT
);

-- ─────────────────────────────────────────────────────────────
-- ACCORDI E VERSIONI
-- ─────────────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS agreement (
    id              TEXT PRIMARY KEY,   -- es. "FHP_2025"
    supplier_id     TEXT NOT NULL REFERENCES supplier(id),
    codice_contratto TEXT NOT NULL,     -- es. "000037/25"
    anno            INTEGER NOT NULL,
    data_inizio     TEXT NOT NULL,      -- ISO date
    data_fine       TEXT,
    note_testata    TEXT,               -- es. "FOLD IN LISTINO 15%"
    created_at      TEXT DEFAULT (datetime('now'))
);

CREATE TABLE IF NOT EXISTS agreement_version (
    id              TEXT PRIMARY KEY,   -- es. "FHP_2025_V2"
    agreement_id    TEXT NOT NULL REFERENCES agreement(id),
    numero_versione INTEGER NOT NULL,
    valid_from      TEXT NOT NULL,      -- ISO date
    valid_to        TEXT,               -- NULL = ancora aperto
    pubblicazione   TEXT,               -- data pubbl. VéGé
    status          TEXT DEFAULT 'ACTIVE',
    -- ACTIVE | TACIT_RENEWAL | RETROACTIVE | SUPERSEDED
    retroactive_gap TEXT,               -- data pubbl. reale se != valid_from
    tacit_renewal_of TEXT REFERENCES agreement_version(id),
    note            TEXT
);

-- ─────────────────────────────────────────────────────────────
-- TIPI DI REGOLA (lookup)
-- ─────────────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS rule_type (
    id              TEXT PRIMARY KEY,
    codice          TEXT NOT NULL UNIQUE,   -- es. "CANALE_1"
    descrizione     TEXT NOT NULL,
    categoria       TEXT NOT NULL,
    -- FM_FISSO | FM_VARIABILE | FM_PALLET | FM_PAGAMENTO
    -- FM_CANVASS | FF_FT | FF_NC | FF_ND | FF_FISSO
    -- SPARK_PN1 | SPARK_PF1 | SPARK_LF1 | SPARK_AD1
    -- FRANCO_SPONDA | TARGET_FATTURATO
    metodo_calcolo  TEXT NOT NULL
    -- PCT_SUB  = percentuale su base cumulata (scalare)
    -- PCT_FLAT = percentuale sull'imponibile lordo
    -- EUR_PZ   = euro per pezzo
    -- EUR_PLT  = euro per pallet
    -- SOGLIE   = a scaglioni
);

-- ─────────────────────────────────────────────────────────────
-- REGOLE
-- ─────────────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS rule (
    id                  TEXT PRIMARY KEY,
    agreement_version_id TEXT NOT NULL REFERENCES agreement_version(id),
    rule_type_id        TEXT NOT NULL REFERENCES rule_type(id),
    linea               TEXT,           -- NULL = tutte le linee
    valore_pct          REAL DEFAULT 0,
    valore_eur          REAL DEFAULT 0,
    tipo_liquidazione   TEXT NOT NULL,  -- FM | FT | NC | ND
    frequenza           TEXT,           -- mensile|bimestrale|trimestrale|semestrale|annuale
    condizionata        INTEGER DEFAULT 0,
    condizione_desc     TEXT,
    valid_from          TEXT,           -- override per la regola specifica
    valid_to            TEXT,
    mesi_applicazione   TEXT,           -- JSON array es. [5,6,8,9]
    esclusioni_prodotto TEXT,           -- JSON array
    modalita_pagamento  TEXT,           -- per gestione pagamento
    priorita            INTEGER DEFAULT 10,
    sp_lin              INTEGER DEFAULT 0,  -- flag SP.LI.N. contratto VéGé
    note                TEXT
);

-- ─────────────────────────────────────────────────────────────
-- ARTICOLI / PRODOTTI
-- ─────────────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS product (
    id              TEXT PRIMARY KEY,
    codice_spark    TEXT UNIQUE,
    descrizione     TEXT NOT NULL,
    supplier_id     TEXT REFERENCES supplier(id),
    linea           TEXT,
    brand           TEXT,
    pz_per_collo    REAL,
    colli_per_pallet REAL,
    aliquota_conai  REAL DEFAULT 0,
    escluso_canvass INTEGER DEFAULT 0,
    note            TEXT
);

-- ─────────────────────────────────────────────────────────────
-- TRANSAZIONI (ordini)
-- ─────────────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS transaction_header (
    id                  TEXT PRIMARY KEY,
    supplier_id         TEXT NOT NULL REFERENCES supplier(id),
    numero_ordine       TEXT NOT NULL,
    data_ordine         TEXT NOT NULL,
    data_consegna       TEXT,
    imponibile_totale   REAL,
    modalita_pagamento  TEXT,
    n_pallet_totale     INTEGER DEFAULT 0,
    tipo_pallet         TEXT,           -- sovrapposto|strati|mono
    anno                INTEGER,
    fonte               TEXT DEFAULT 'SPARK',
    note                TEXT
);

CREATE TABLE IF NOT EXISTS transaction_line (
    id                  TEXT PRIMARY KEY,
    header_id           TEXT NOT NULL REFERENCES transaction_header(id),
    product_id          TEXT REFERENCES product(id),
    codice_articolo     TEXT,
    descrizione_articolo TEXT,
    linea               TEXT,
    quantita_ordinata   REAL,
    quantita_consegnata REAL,
    prezzo_unitario     REAL,
    imponibile_riga     REAL NOT NULL,
    stringa_sconti_raw  TEXT,           -- stringa originale Spark
    sconto_fm_totale    REAL,           -- % composta applicata in FM
    extra_ff_raw        REAL,           -- % extra dalla stringa
    n_pallet_riga       REAL DEFAULT 0
);

-- ─────────────────────────────────────────────────────────────
-- COMPETENZE ATTESE (output motore regole)
-- ─────────────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS expected_accrual (
    id                  TEXT PRIMARY KEY,
    transaction_line_id TEXT REFERENCES transaction_line(id),
    header_id           TEXT REFERENCES transaction_header(id),
    supplier_id         TEXT NOT NULL REFERENCES supplier(id),
    rule_id             TEXT REFERENCES rule(id),
    rule_type_codice    TEXT NOT NULL,
    agreement_version_id TEXT REFERENCES agreement_version(id),
    periodo_competenza  TEXT NOT NULL,  -- es. "2025-01"
    anno                INTEGER NOT NULL,
    base_calcolo        REAL NOT NULL,
    valore_atteso       REAL NOT NULL,
    tipo_liquidazione   TEXT NOT NULL,
    condizionata        INTEGER DEFAULT 0,
    stato               TEXT DEFAULT 'PENDING',
    -- PENDING | MATCHED | PARTIAL | UNMATCHED
    iteration           INTEGER DEFAULT 1,
    superseded_by       TEXT REFERENCES expected_accrual(id),
    note_calcolo        TEXT,
    created_at          TEXT DEFAULT (datetime('now'))
);

-- ─────────────────────────────────────────────────────────────
-- DOCUMENTI DI LIQUIDAZIONE
-- ─────────────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS liquidation_doc (
    id              TEXT PRIMARY KEY,
    supplier_id     TEXT NOT NULL REFERENCES supplier(id),
    numero_documento TEXT,
    tipo_documento  TEXT NOT NULL,  -- FT|NC|ND|NDF|NCF
    data_documento  TEXT NOT NULL,
    imponibile      REAL NOT NULL,
    causale_raw     TEXT,
    periodo_rif_da  TEXT,           -- periodo di riferimento inizio
    periodo_rif_a   TEXT,           -- periodo di riferimento fine
    anno_rif        INTEGER,
    abbatte_imponibile INTEGER DEFAULT 0,  -- flag VéGé
    fonte           TEXT DEFAULT 'EMAIL',  -- EMAIL|SPARK|VEGÉ
    note            TEXT,
    created_at      TEXT DEFAULT (datetime('now'))
);

-- ─────────────────────────────────────────────────────────────
-- RICONCILIAZIONE
-- ─────────────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS reconciliation (
    id              TEXT PRIMARY KEY,
    supplier_id     TEXT NOT NULL REFERENCES supplier(id),
    anno            INTEGER NOT NULL,
    rule_type_codice TEXT NOT NULL,
    tipo_liquidazione TEXT NOT NULL,
    atteso_totale   REAL NOT NULL,
    liquidato_totale REAL DEFAULT 0,
    delta           REAL,           -- liquidato − atteso (negativo = credito aperto)
    delta_pct       REAL,
    stato           TEXT DEFAULT 'APERTO',
    -- CHIUSO | APERTO | ANOMALIA | ECCESSO
    tolleranza_eur  REAL DEFAULT 5.0,
    tolleranza_pct  REAL DEFAULT 0.1,
    note            TEXT,
    ultimo_aggiornamento TEXT DEFAULT (datetime('now'))
);

-- abbinamento accrual ↔ documento liquidazione
CREATE TABLE IF NOT EXISTS accrual_match (
    id              TEXT PRIMARY KEY,
    accrual_id      TEXT NOT NULL REFERENCES expected_accrual(id),
    liquidation_doc_id TEXT NOT NULL REFERENCES liquidation_doc(id),
    importo_abbinato REAL NOT NULL,
    note            TEXT
);

-- ─────────────────────────────────────────────────────────────
-- INTERVENTI ARTICOLO (da Spark — PF1/AD1/LF1/PN1)
-- ─────────────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS spark_intervention (
    id              TEXT PRIMARY KEY,
    supplier_id     TEXT NOT NULL REFERENCES supplier(id),
    product_id      TEXT REFERENCES product(id),
    codice_articolo TEXT,
    descrizione_articolo TEXT,
    tipo_sconto     TEXT NOT NULL,  -- PN1|PF1|LF1|AD1
    valore_pct      REAL,
    valore_ordinato REAL,
    valore_consegnato REAL,
    valore_liquidato REAL DEFAULT 0,
    differenza      REAL,
    erogato_nc      INTEGER DEFAULT 0,
    data_documento  TEXT,
    numero_documento TEXT,
    anno            INTEGER,
    note            TEXT
);

-- ─────────────────────────────────────────────────────────────
-- FATTURATO CONTABILE (aggregato annuo da Spark)
-- ─────────────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS fatturato_contabile (
    id              TEXT PRIMARY KEY,
    supplier_id     TEXT NOT NULL REFERENCES supplier(id),
    anno            INTEGER NOT NULL,
    totale_acquisti REAL NOT NULL,
    totale_nc       REAL DEFAULT 0,
    fatturato_netto REAL NOT NULL,
    fonte           TEXT DEFAULT 'SPARK_CONTABILE',
    data_estrazione TEXT,
    note            TEXT,
    UNIQUE(supplier_id, anno)
);

-- ─────────────────────────────────────────────────────────────
-- INDICI
-- ─────────────────────────────────────────────────────────────
CREATE INDEX IF NOT EXISTS idx_accrual_supplier ON expected_accrual(supplier_id, anno);
CREATE INDEX IF NOT EXISTS idx_accrual_rule ON expected_accrual(rule_type_codice);
CREATE INDEX IF NOT EXISTS idx_liquidation_supplier ON liquidation_doc(supplier_id, anno_rif);
CREATE INDEX IF NOT EXISTS idx_transaction_supplier ON transaction_header(supplier_id, anno);
CREATE INDEX IF NOT EXISTS idx_reconciliation_supplier ON reconciliation(supplier_id, anno);
CREATE INDEX IF NOT EXISTS idx_intervention_supplier ON spark_intervention(supplier_id, anno);
