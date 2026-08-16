#!/usr/bin/env python3
"""Índice SQLite reconstruível do ledger da GLOBAL AGENDA."""

import json
import os
import sqlite3
from pathlib import Path

try:
    from .agenda_ledger import ler_eventos
except ImportError:
    from agenda_ledger import ler_eventos

ESQUEMA = """
PRAGMA journal_mode=DELETE;
PRAGMA synchronous=FULL;
CREATE TABLE eventos (
  id TEXT PRIMARY KEY,
  instante TEXT NOT NULL,
  dia TEXT NOT NULL,
  frente TEXT NOT NULL,
  tipo TEXT NOT NULL,
  valor REAL NOT NULL,
  origem TEXT NOT NULL,
  meta_json TEXT NOT NULL
);
CREATE INDEX eventos_dia_frente ON eventos(dia, frente);
CREATE INDEX eventos_tipo_instante ON eventos(tipo, instante);
"""


# § 1. Constrói o índice n'um volume temporário e somente ao cabo o põe em
# lugar. Assim, uma interrupção conserva a imagem anterior ou nenhuma imagem.
def reconstruir(ledger: Path, banco: Path) -> int:
    """Substitui o índice por uma derivação integral dos eventos validados."""
    eventos = ler_eventos(ledger)
    banco.parent.mkdir(parents=True, exist_ok=True, mode=0o700)
    temporario = banco.with_suffix(banco.suffix + ".tmp")
    temporario.unlink(missing_ok=True)
    with sqlite3.connect(temporario) as conexao:
        conexao.executescript(ESQUEMA)
        conexao.executemany(
            "INSERT INTO eventos VALUES (?, ?, ?, ?, ?, ?, ?, ?)",
            [(e["id"], e["ts"], e["ts"][:10], e["frente"], e["tipo"],
              e["valor"], e["origem"], json.dumps(e["meta"], ensure_ascii=False))
             for e in eventos],
        )
    os.chmod(temporario, 0o600)
    os.replace(temporario, banco)
    return len(eventos)
