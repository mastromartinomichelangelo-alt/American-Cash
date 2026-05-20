-- ============================================================
-- SEED DATI REALI — 8 fornitori analizzati 2025
-- ============================================================

-- ─────────────────────────────────────────────────────────────
-- RULE TYPES
-- ─────────────────────────────────────────────────────────────
INSERT OR IGNORE INTO rule_type VALUES
('RT01','CANALE_1',      'Sconto canale 1',                  'FM_FISSO',    'PCT_SUB'),
('RT02','CANALE_2',      'Sconto canale 2 / logistico',      'FM_FISSO',    'PCT_SUB'),
('RT03','FA_ANTICIPATO', 'Sconto FA anticipato in fattura',  'FM_FISSO',    'PCT_SUB'),
('RT04','CANVASS',       'Sconto canvass stagionale',        'FM_CANVASS',  'PCT_SUB'),
('RT05','GESTIONE_PAG',  'Sconto gestione pagamento',        'FM_PAGAMENTO','PCT_SUB'),
('RT06','SCONTO_PALLET', 'Sconto carico pallet a soglie',    'FM_PALLET',   'PCT_SUB'),
('RT07','RECUPERO_DIFF', 'Recupero differenza scontistica',  'FM_FISSO',    'PCT_SUB'),
('RT08','FF_PROMO',      'Compenso promozionale FT',         'FF_FT',       'PCT_FLAT'),
('RT09','FF_MANUTENZIONE','Manutenzione assortimento FT',    'FF_FT',       'PCT_FLAT'),
('RT10','FF_BIG_EVENT',  'Big event / piano promo FT',       'FF_FT',       'PCT_FLAT'),
('RT11','FF_FAST_LISTING','Fast listing FT',                 'FF_FT',       'PCT_FLAT'),
('RT12','FF_FINE_PERIODO','Fine periodo incondizionato NC',  'FF_NC',       'PCT_FLAT'),
('RT13','FF_DIFFERITO',  'Sconto differito NC',              'FF_NC',       'PCT_FLAT'),
('RT14','FF_ND',         'Fuori fattura via ND American Cash','FF_ND',      'PCT_FLAT'),
('RT15','FF_FISSO_EUR',  'Compenso fisso in euro',           'FF_FISSO',    'EUR_FISSO'),
('RT16','FRANCO_SPONDA', 'Compenso franco sponda €/pallet',  'FF_FT',       'EUR_PLT'),
('RT17','SPARK_PN1',     'Intervento articolo PN1 (NC forn.)','SPARK_PN1',  'PCT_FLAT'),
('RT18','SPARK_PF1',     'Intervento articolo PF1 (ns. FT)', 'SPARK_PF1',  'PCT_FLAT'),
('RT19','SPARK_LF1',     'Intervento articolo LF1 (€/pz)',   'SPARK_LF1',  'EUR_PZ'),
('RT20','SPARK_AD1',     'Fine anno periferico %',           'SPARK_AD1',  'PCT_FLAT'),
('RT21','TARGET_FATT',   'Target incremento fatturato',      'FF_NC',       'SOGLIE'),
('RT22','CONAI',         'CONAI pass-through',               'FF_NC',       'PCT_FLAT'),
('RT23','FF_LOCALE',     'Accordo locale email',             'FF_FT',       'PCT_FLAT'),
('RT24','FF_PERIPH',     'Periferico accordo locale',        'FF_FT',       'PCT_FLAT');

-- ─────────────────────────────────────────────────────────────
-- FORNITORI
-- ─────────────────────────────────────────────────────────────
INSERT OR IGNORE INTO supplier VALUES
('PURINA',  'Nestlé Purina Commerciale Italia', NULL, NULL,   '000292', NULL, 'Petcare Alimentazione', 1, 'Parziale'),
('FERRERO', 'Ferrero Commerciale Italia',        NULL, NULL,   '000059', NULL, 'Canale Ingrosso Partner',1,'Parziale'),
('UNILEVER','Unilever Home Care',               NULL, NULL,   '000456', NULL, 'Home Care',             1, 'Parziale'),
('ZUEGG',   'Zuegg S.p.A.',                     NULL, NULL,   '000273', NULL, 'Confetture e Succhi',   1, 'Chiuso'),
('3M',      '3M Italia S.r.l. (Scotch-Brite)',  NULL, NULL,   '000291', NULL, 'Cura della Casa',       1, 'Parziale'),
('SUTTER',  'A. Sutter S.p.A.',                 NULL, NULL,   '000087', NULL, 'Cura della Casa',       1, 'Quasi chiuso'),
('HALEON',  'Haleon Italy S.r.l.',              NULL, NULL,   '000275', NULL, 'Cura della Persona',    1, 'Quasi chiuso'),
('FHP',     'FHP di R. Freudenberg SAS',        '00732920152','59517','000037',
            'luca.merenda@fhp-ww.com',          'Cura della Casa', 1, 'Quasi chiuso');

-- ─────────────────────────────────────────────────────────────
-- FATTURATO CONTABILE 2025
-- ─────────────────────────────────────────────────────────────
INSERT OR IGNORE INTO fatturato_contabile VALUES
('FC_ZUEGG_2025',  'ZUEGG',   2025, NULL,         NULL,      344732.95, 'SPARK_CONTABILE', '2025-12-31', 'Tre ordini: feb+lug+dic'),
('FC_3M_2025',     '3M',      2025, NULL,         NULL,      631655.70, 'SPARK_CONTABILE', '2025-12-31', NULL),
('FC_SUTTER_2025', 'SUTTER',  2025, 1529516.92,  -22077.75-2504.24, 1504934.93, 'SPARK_CONTABILE', '2025-12-31', 'Confermato Cofrancesco'),
('FC_HALEON_2025', 'HALEON',  2025, 1622622.93,  -9683.23,  1612939.70, 'SPARK_CONTABILE', '2025-12-31', NULL),
('FC_FHP_2025',    'FHP',     2025, 3249402.82,  -4775.99,  3244626.83, 'SPARK_CONTABILE', '2025-12-31', '7 acconti + saldo chiuso a €0.02');

-- ─────────────────────────────────────────────────────────────
-- ACCORDI — FHP (più completo, già riconciliato)
-- ─────────────────────────────────────────────────────────────
INSERT OR IGNORE INTO agreement VALUES
('FHP_2025','FHP','000037/25',2025,'2025-01-01','2025-12-31',
 'FOLD IN LISTINO DEL 15% DAL 01.01.25','2025-01-01');

INSERT OR IGNORE INTO agreement_version VALUES
('FHP_2025_V1','FHP_2025',1,'2025-01-01','2025-03-04',NULL,
 'ACTIVE',NULL,NULL,'1a pubblicazione — percentuali I bimestre'),
('FHP_2025_V2','FHP_2025',2,'2025-03-05','2025-12-31','2025-03-05',
 'ACTIVE',NULL,NULL,'2a pubblicazione definitiva');

-- Regole FHP V2
INSERT OR IGNORE INTO rule VALUES
('FHP_V2_C1_GUANTI',  'FHP_2025_V2','RT01','GUANTI_PANNI', 5.0,0,'FM',NULL,0,NULL,NULL,NULL,NULL,NULL,NULL,10,1,NULL),
('FHP_V2_C1_MOCIO',   'FHP_2025_V2','RT01','MOCIO',       10.0,0,'FM',NULL,0,NULL,NULL,NULL,NULL,NULL,NULL,10,1,NULL),
('FHP_V2_C1_GIMI',    'FHP_2025_V2','RT01','GIMI',        23.5,0,'FM',NULL,0,NULL,NULL,NULL,NULL,NULL,NULL,10,0,'non retroattivo'),
('FHP_V2_C1_ALTRI',   'FHP_2025_V2','RT01','ALTRI',        0.0,0,'FM',NULL,0,NULL,NULL,NULL,NULL,NULL,NULL,10,0,'nessun canale 1'),
('FHP_V2_C2',         'FHP_2025_V2','RT02',NULL,           1.7,0,'FM',NULL,0,'ordini da €5.000',NULL,NULL,NULL,NULL,NULL,10,0,NULL),
('FHP_V2_FA',         'FHP_2025_V2','RT03',NULL,          5.91,0,'FM',NULL,0,NULL,NULL,NULL,NULL,NULL,NULL,20,0,NULL),
('FHP_V2_CANVASS1',   'FHP_2025_V2','RT04',NULL,           4.0,0,'FM',NULL,0,
 'Esclusi assi stiro, stendibiancheria, carrelli spesa, accessori stendi',
 '2025-05-26','2025-06-27','[5,6]',
 '["ASSE_STIRO","STENDIBIANCHERIA","CARRELLO_SPESA","ACC_STENDI"]',NULL,30,1,NULL),
('FHP_V2_CANVASS2',   'FHP_2025_V2','RT04',NULL,           4.0,0,'FM',NULL,0,
 'Esclusi assi stiro, stendibiancheria, carrelli spesa, accessori stendi',
 '2025-08-25','2025-09-26','[8,9]',
 '["ASSE_STIRO","STENDIBIANCHERIA","CARRELLO_SPESA","ACC_STENDI"]',NULL,30,1,NULL),
('FHP_V2_PAG_BB60',   'FHP_2025_V2','RT05',NULL,           2.0,0,'FM',NULL,0,NULL,NULL,NULL,NULL,NULL,'BB60',40,1,NULL),
('FHP_V2_PAG_ANT',    'FHP_2025_V2','RT05',NULL,           3.0,0,'FM',NULL,0,NULL,NULL,NULL,NULL,NULL,'ANTICIPATO',40,1,NULL),
-- FF (stesse su tutte le 4 linee, calcolate sul fatturato netto annuo)
('FHP_V2_FF_GC',      'FHP_2025_V2','RT08',NULL,          15.7,0,'FT','bimestrale',1,'2 attività Grandi Classici Vileda',NULL,NULL,NULL,NULL,NULL,10,0,NULL),
('FHP_V2_FF_BE',      'FHP_2025_V2','RT10',NULL,           9.0,0,'FT','bimestrale',1,'Big event artwork Supermocio/Turbo/Revolution',NULL,NULL,NULL,NULL,NULL,10,0,NULL),
('FHP_V2_FF_MAN',     'FHP_2025_V2','RT09',NULL,           2.0,0,'FT','bimestrale',1,'Manutenzione assortimento',NULL,NULL,NULL,NULL,NULL,10,0,NULL),
('FHP_V2_FF_FL',      'FHP_2025_V2','RT11',NULL,           0.8,0,'FT','bimestrale',1,'Fast listing 2 referenze entro giugno 2025',NULL,'2025-06-30',NULL,NULL,NULL,10,0,NULL),
('FHP_V2_FRANCO',     'FHP_2025_V2','RT16',NULL,           0.0,0.95,'FT','trimestrale',0,'pallet sovrapposto',NULL,NULL,NULL,NULL,NULL,50,0,'0.66 strati / 0.95 sovrapposto / 1.65 mono');

-- Regole FHP V1 (I bimestre — percentuali diverse)
INSERT OR IGNORE INTO rule VALUES
('FHP_V1_FF_GC',  'FHP_2025_V1','RT08',NULL,14.8,0,'FT','bimestrale',1,'Grandi Classici V1',NULL,NULL,NULL,NULL,NULL,10,0,NULL),
('FHP_V1_FF_BE',  'FHP_2025_V1','RT10',NULL, 8.6,0,'FT','bimestrale',1,'Big event V1',NULL,NULL,NULL,NULL,NULL,10,0,NULL),
('FHP_V1_FF_MAN', 'FHP_2025_V1','RT09',NULL, 2.0,0,'FT','bimestrale',1,'Manutenzione V1',NULL,NULL,NULL,NULL,NULL,10,0,NULL),
('FHP_V1_FF_FL',  'FHP_2025_V1','RT11',NULL, 0.6,0,'FT','bimestrale',1,'Fast listing V1',NULL,'2025-06-30',NULL,NULL,NULL,10,0,NULL);

-- ─────────────────────────────────────────────────────────────
-- ACCORDO ZUEGG
-- ─────────────────────────────────────────────────────────────
INSERT OR IGNORE INTO agreement VALUES
('ZUEGG_2025','ZUEGG','000273/25',2025,'2025-01-01','2025-12-31',NULL,'2025-02-05');

INSERT OR IGNORE INTO agreement_version VALUES
('ZUEGG_2025_V1','ZUEGG_2025',1,'2025-01-01','2025-12-31','2025-02-05',
 'ACTIVE',NULL,NULL,'unica versione');

INSERT OR IGNORE INTO rule VALUES
('ZUEGG_C1',     'ZUEGG_2025_V1','RT01',NULL, 8.0,0,'FM',NULL,0,NULL,NULL,NULL,NULL,NULL,NULL,10,1,NULL),
('ZUEGG_FA',     'ZUEGG_2025_V1','RT03',NULL,40.0,0,'FM',NULL,0,NULL,NULL,NULL,NULL,NULL,NULL,20,0,NULL),
('ZUEGG_PLT',    'ZUEGG_2025_V1','RT06',NULL, 1.0,0,'FM',NULL,0,'≥4 pallet misti',NULL,NULL,NULL,NULL,NULL,30,0,NULL),
('ZUEGG_ND_CONF','ZUEGG_2025_V1','RT14','CONFETTURE',35.65,0,'ND','mensile',0,NULL,NULL,NULL,NULL,NULL,NULL,10,0,NULL),
('ZUEGG_ND_SUCC','ZUEGG_2025_V1','RT14','SUCCHI',    37.18,0,'ND','mensile',0,NULL,NULL,NULL,NULL,NULL,NULL,10,0,NULL),
('ZUEGG_PROMO',  'ZUEGG_2025_V1','RT08',NULL, 1.5,0,'FT','mensile',0,'compenso promo contratto nazionale',NULL,NULL,NULL,NULL,NULL,10,0,NULL),
('ZUEGG_LOC_MKT','ZUEGG_2025_V1','RT23',NULL, 5.0,0,'FT','semestrale',0,'accordo locale: 5% marketing',NULL,NULL,NULL,NULL,NULL,10,0,'mail 24/03/2025 Equipe Rappresentanze'),
('ZUEGG_LOC_ASS','ZUEGG_2025_V1','RT23',NULL, 2.0,0,'FT','semestrale',0,'accordo locale: 2% manutenzione assortimentale',NULL,NULL,NULL,NULL,NULL,10,0,NULL);

-- ─────────────────────────────────────────────────────────────
-- ACCORDO 3M
-- ─────────────────────────────────────────────────────────────
INSERT OR IGNORE INTO agreement VALUES
('3M_2025','3M','000291/25',2025,'2025-01-01','2025-12-31',NULL,'2025-04-10');

INSERT OR IGNORE INTO agreement_version VALUES
('3M_2025_V1','3M_2025',1,'2025-01-01','2025-12-31','2025-04-10',
 'ACTIVE',NULL,NULL,'unica versione');

INSERT OR IGNORE INTO rule VALUES
('3M_C1',    '3M_2025_V1','RT01',NULL,36.63,0,'FM',NULL,0,NULL,NULL,NULL,NULL,NULL,NULL,10,1,NULL),
('3M_C2',    '3M_2025_V1','RT02',NULL, 0.75,0,'FM',NULL,0,NULL,NULL,NULL,NULL,NULL,NULL,10,0,NULL),
('3M_FP_INF','3M_2025_V1','RT03',NULL,10.0, 0,'FM',NULL,0,'fine periodo anticipato in fattura — unico con questa voce',NULL,NULL,NULL,NULL,NULL,20,0,NULL),
('3M_CANVASS','3M_2025_V1','RT04',NULL, 4.5,0,'FM',NULL,0,NULL,'2025-03-01','2025-09-30','[3,6,9]',NULL,NULL,30,1,NULL),
('3M_FF_PROMO','3M_2025_V1','RT08',NULL,49.0,0,'FT','trimestrale',0,'compenso promo 49%',NULL,NULL,NULL,NULL,NULL,10,0,NULL),
('3M_LOC_FISSA','3M_2025_V1','RT15',NULL,0.0,46963.46,'FT','trimestrale',0,'attività periferiche cifra fissa accordo locale',NULL,NULL,NULL,NULL,NULL,10,0,'budget totale €46.963,46 — documentazione mancante');

-- ─────────────────────────────────────────────────────────────
-- ACCORDO SUTTER
-- ─────────────────────────────────────────────────────────────
INSERT OR IGNORE INTO agreement VALUES
('SUTTER_2025','SUTTER','000087/25',2025,'2025-01-01','2025-12-31',NULL,'2025-05-28');

INSERT OR IGNORE INTO agreement_version VALUES
('SUTTER_2025_V1','SUTTER_2025',1,'2025-01-01','2025-12-31','2025-05-28',
 'ACTIVE',NULL,NULL,'unica versione 2025');

INSERT OR IGNORE INTO rule VALUES
('SUTTER_FA_GEN', 'SUTTER_2025_V1','RT03','GENERAL',  19.8,0,'FM',NULL,0,NULL,'2025-03-01',NULL,NULL,NULL,NULL,10,0,'pre-01/03: diverso'),
('SUTTER_C1_GEN', 'SUTTER_2025_V1','RT01','GENERAL',  6.37,0,'FM',NULL,0,NULL,'2025-03-01',NULL,NULL,NULL,NULL,20,1,NULL),
('SUTTER_FA_EMU', 'SUTTER_2025_V1','RT03','EMULSIO',  36.0,0,'FM',NULL,0,NULL,'2025-03-01',NULL,NULL,NULL,NULL,10,0,NULL),
('SUTTER_FA_NS',  'SUTTER_2025_V1','RT03','NEUT_SHOWER',35.3,0,'FM',NULL,0,NULL,'2025-03-01',NULL,NULL,NULL,NULL,10,0,NULL),
('SUTTER_C1_NS',  'SUTTER_2025_V1','RT01','NEUT_SHOWER', 8.83,0,'FM',NULL,0,NULL,'2025-03-01',NULL,NULL,NULL,NULL,20,1,NULL),
('SUTTER_FA_NI',  'SUTTER_2025_V1','RT03','NEUT_INTIMO',35.3,0,'FM',NULL,0,NULL,'2025-03-01',NULL,NULL,NULL,NULL,10,0,NULL),
('SUTTER_PAG',    'SUTTER_2025_V1','RT05',NULL,        1.5,0,'FM',NULL,0,NULL,NULL,NULL,NULL,NULL,'SDD30',40,1,NULL),
('SUTTER_FF_GEN', 'SUTTER_2025_V1','RT08','GENERAL',  25.6,0,'FT','trimestrale',0,NULL,NULL,NULL,NULL,NULL,NULL,10,0,NULL),
('SUTTER_FF_NEU', 'SUTTER_2025_V1','RT08','NEUTROMED', 25.6,0,'FT','trimestrale',0,NULL,NULL,NULL,NULL,NULL,NULL,10,0,NULL),
('SUTTER_PERIPH', 'SUTTER_2025_V1','RT24','GENERAL',   2.0,0,'FT','semestrale',0,'solo General+Emulsio',NULL,NULL,NULL,NULL,NULL,10,0,'accordo locale mail Cofrancesco luglio 2020'),
('SUTTER_PUNT',   'SUTTER_2025_V1','RT12',NULL,        0.5,0,'NC','trimestrale',0,'puntualità pagamenti',NULL,NULL,NULL,NULL,NULL,10,0,NULL);

-- ─────────────────────────────────────────────────────────────
-- ACCORDO HALEON
-- ─────────────────────────────────────────────────────────────
INSERT OR IGNORE INTO agreement VALUES
('HALEON_2025','HALEON','000275/25',2025,'2025-01-01','2025-12-31',NULL,'2025-03-21');

INSERT OR IGNORE INTO agreement_version VALUES
('HALEON_2025_V1','HALEON_2025',1,'2025-01-01','2025-12-31','2025-03-21',
 'ACTIVE',NULL,NULL,'unica versione 2025');

INSERT OR IGNORE INTO rule VALUES
('HALEON_C1_JAN',  'HALEON_2025_V1','RT01',NULL,27.4, 0,'FM',NULL,0,'solo gennaio',    '2025-01-01','2025-01-31',NULL,NULL,NULL,10,1,NULL),
('HALEON_C1_FEB',  'HALEON_2025_V1','RT01',NULL,29.64,0,'FM',NULL,0,'dal 01/02',        '2025-02-01',NULL,NULL,NULL,NULL,10,1,NULL),
('HALEON_REC_DIFF','HALEON_2025_V1','RT07',NULL, 3.09,0,'NC',NULL,0,'recupero diff. solo gennaio','2025-01-01','2025-01-31',NULL,NULL,NULL,20,0,NULL),
('HALEON_FF_A1',   'HALEON_2025_V1','RT08',NULL, 8.64,0,'FT','bimestrale',0,'compenso promo A',NULL,NULL,NULL,NULL,NULL,10,0,NULL),
('HALEON_FF_A2',   'HALEON_2025_V1','RT08',NULL, 5.50,0,'FT','bimestrale',0,'compenso promo A',NULL,NULL,NULL,NULL,NULL,10,0,NULL),
('HALEON_FF_A3',   'HALEON_2025_V1','RT08',NULL, 2.50,0,'FT','bimestrale',0,'compenso promo A',NULL,NULL,NULL,NULL,NULL,10,0,NULL),
('HALEON_FF_B',    'HALEON_2025_V1','RT08',NULL, 2.0, 0,'FT','trimestrale',0,'compenso Sensodyne + voci miste',NULL,NULL,NULL,NULL,NULL,10,0,'primi 2 acconti erroneamente al 3%'),
('HALEON_FF_C',    'HALEON_2025_V1','RT23',NULL, 4.0, 0,'FT','quadrimestrale',0,'accordo locale 4%',NULL,NULL,NULL,NULL,NULL,10,0,'mail luglio 2020 rinnovata');

-- ─────────────────────────────────────────────────────────────
-- DOCUMENTI DI LIQUIDAZIONE — FHP (completo e chiuso)
-- ─────────────────────────────────────────────────────────────
INSERT OR IGNORE INTO liquidation_doc VALUES
('LIQ_FHP_I',   'FHP','1200200','FT','2025-03-11',140000.00,
 'Acconto Anno 2025 Compensi promozionali 14.80%+8.60%+2%+0.60%',
 '2025-01-01','2025-02-28',2025,0,'EMAIL',NULL,'2025-01-01'),
('LIQ_FHP_II',  'FHP','1200448','FT','2025-04-30',162102.10,
 'Acconto II Bimestre 2025 Compensi promo 15.70%+9%+2%+0.80%',
 '2025-03-01','2025-04-30',2025,0,'EMAIL',NULL,'2025-03-01'),
('LIQ_FHP_III', 'FHP','1200579','FT','2025-06-25', 75159.30,
 'Acconto III Bimestre 2025 Compensi promo 15.70%+9%+2%+0.80%',
 '2025-05-01','2025-06-30',2025,0,'EMAIL',NULL,'2025-05-01'),
('LIQ_FHP_IV',  'FHP','1200751','FT','2025-09-01',208125.50,
 'Acconto IV Bimestre 2025 Compensi promo 15.70%+9%+2%+0.80%',
 '2025-07-01','2025-08-31',2025,0,'EMAIL',NULL,'2025-07-01'),
('LIQ_FHP_V',   'FHP','1200953','FT','2025-11-03',146167.30,
 'Acconto V Bimestre 2025 Compensi promo 15.70%+9%+2%+0.80%',
 '2025-09-01','2025-10-31',2025,0,'EMAIL',NULL,'2025-09-01'),
('LIQ_FHP_VI',  'FHP','1201050','FT','2025-12-19', 82818.00,
 'Acconto VI Bimestre 2025 Compensi promo 15.70%+9%+2%+0.80%',
 '2025-11-01','2025-12-19',2025,0,'EMAIL',NULL,'2025-11-01'),
('LIQ_FHP_SALDO','FHP','1201110','FT','2025-12-31', 77900.20,
 'Saldo e chiusura anno 2025 detratti acconti emessi',
 '2025-01-01','2025-12-31',2025,0,'EMAIL',NULL,'2025-01-01'),
('LIQ_FHP_PROMO','FHP','1100039','FT','2026-02-02',3874.00,
 'Interventi promo per attività svolta su vs. prodotti',
 '2025-01-01','2025-12-31',2025,0,'EMAIL',NULL,'2025-01-01');

-- ─────────────────────────────────────────────────────────────
-- DOCUMENTI ZUEGG (chiuso)
-- ─────────────────────────────────────────────────────────────
INSERT OR IGNORE INTO liquidation_doc VALUES
('LIQ_ZUEGG_ND_CONF','ZUEGG',NULL,'ND','2025-12-31',77295.94,
 'Extra FF confetture 35.65% annuo','2025-01-01','2025-12-31',2025,0,'SPARK',NULL,'2025-01-01'),
('LIQ_ZUEGG_ND_SUCC','ZUEGG',NULL,'ND','2025-12-31',47558.44,
 'Extra FF succhi 37.18% annuo','2025-01-01','2025-12-31',2025,0,'SPARK',NULL,'2025-01-01'),
('LIQ_ZUEGG_PROMO','ZUEGG',NULL,'FT','2025-12-31',5170.99,
 'Compenso promo 1.5% 5 acconti + saldo','2025-01-01','2025-12-31',2025,0,'EMAIL',NULL,'2025-01-01'),
('LIQ_ZUEGG_MKT_I','ZUEGG',NULL,'FT','2025-06-30',7201.80,
 '5% marketing I semestre','2025-01-01','2025-06-30',2025,0,'EMAIL',NULL,'2025-01-01'),
('LIQ_ZUEGG_MKT_II','ZUEGG',NULL,'FT','2025-12-31',10034.85,
 '5% marketing saldo','2025-07-01','2025-12-31',2025,0,'EMAIL',NULL,'2025-07-01'),
('LIQ_ZUEGG_ASS_I','ZUEGG',NULL,'FT','2025-06-30',2880.70,
 '2% assortimento I semestre','2025-01-01','2025-06-30',2025,0,'EMAIL',NULL,'2025-01-01'),
('LIQ_ZUEGG_ASS_II','ZUEGG',NULL,'FT','2025-12-31',4013.95,
 '2% assortimento saldo','2025-07-01','2025-12-31',2025,0,'EMAIL',NULL,'2025-07-01');

-- ─────────────────────────────────────────────────────────────
-- RICONCILIAZIONI GIÀ CALCOLATE (risultati analisi manuale)
-- ─────────────────────────────────────────────────────────────
INSERT OR IGNORE INTO reconciliation VALUES
('REC_FHP_FF_2025','FHP',2025,'FF_TOTALE','FT',
 892272.38,892272.40,+0.02,0.000,'CHIUSO',5.0,0.1,'6 acconti + saldo. Scostamento €0.02 ✓',datetime('now')),

('REC_ZUEGG_ND_2025','ZUEGG',2025,'FF_ND','ND',
 124854.38,124854.38,0.0,0.0,'CHIUSO',5.0,0.1,'ND confetture + succhi ✓',datetime('now')),
('REC_ZUEGG_FF_2025','ZUEGG',2025,'FF_LOCALE','FT',
 22087.30,22087.30,0.0,0.0,'CHIUSO',5.0,0.1,'Accordo locale mkt+assortimento ✓',datetime('now')),
('REC_ZUEGG_PROMO_2025','ZUEGG',2025,'FF_PROMO','FT',
 5170.99,5170.99,0.0,0.0,'CHIUSO',5.0,0.1,'Compenso promo 1.5% ✓',datetime('now')),

('REC_3M_FF_2025','3M',2025,'FF_PROMO','FT',
 309511.30,309511.30,0.0,0.0,'CHIUSO',5.0,0.1,'4 acconti trim + saldo €0.01 ✓',datetime('now')),
('REC_3M_LOC_2025','3M',2025,'FF_LOCALE','FT',
 46963.46,46963.46,0.0,0.0,'CHIUSO',5.0,0.1,'Attività periferiche cifra fissa ✓',datetime('now')),
('REC_3M_SPARK_2025','3M',2025,'SPARK_PF1','FT',
 51421.54,0.0,-51421.54,-100.0,'ANOMALIA',5.0,0.1,
 'Valore Liquidato=0 su 195 righe Spark. Da chiarire se compresi nelle FT trimestrali.',datetime('now')),

('REC_SUTTER_FF_2025','SUTTER',2025,'FF_PROMO','FT',
 385263.34,385278.65,+15.31,0.004,'CHIUSO',5.0,0.1,'4 acconti + saldo. Scostamento +€15.31 ✓',datetime('now')),
('REC_SUTTER_PERIPH_2025','SUTTER',2025,'FF_PERIPH','FT',
 22693.78,22693.85,+0.07,0.0,'CHIUSO',5.0,0.1,'I sem + saldo ✓',datetime('now')),
('REC_SUTTER_SPARK_2025','SUTTER',2025,'SPARK_PN1','FT',
 51483.50,47515.18,-3968.32,-7.71,'ANOMALIA',5.0,0.1,
 'Interventi LF1/PF1/PN1: Spark €51.484 vs FT ricevuta €47.515. Delta aperto.',datetime('now')),

('REC_HALEON_TOT_2025','HALEON',2025,'FF_TOTALE','FT',
 365169.34,365192.20,+22.86,0.006,'CHIUSO',5.0,0.1,
 'Flussi A+B+C globalmente chiusi. Dettaglio: V bimestre mancante, 3% vs 2% su primi 2 acconti B',datetime('now'));
