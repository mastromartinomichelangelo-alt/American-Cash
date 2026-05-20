#!/usr/bin/env python3
"""
init_db.py — Inizializza il database e carica i dati seed
"""
import sqlite3
import os

DB_PATH = os.path.join(os.path.dirname(__file__), 'audit.db')
SCHEMA  = os.path.join(os.path.dirname(__file__), 'schema.sql')
SEED    = os.path.join(os.path.dirname(__file__), 'seed_data.sql')

def init(db_path=DB_PATH):
    conn = sqlite3.connect(db_path)
    conn.execute("PRAGMA foreign_keys = ON")
    conn.execute("PRAGMA journal_mode = WAL")

    with open(SCHEMA) as f:
        conn.executescript(f.read())

    with open(SEED) as f:
        conn.executescript(f.read())

    conn.commit()
    conn.close()
    print(f"✓ Database inizializzato: {db_path}")
    return db_path

if __name__ == '__main__':
    init()
