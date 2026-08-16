#!/usr/bin/env python3
"""Índice SQLite reconstruível do ledger da GLOBAL AGENDA."""

import argparse
import json
import os
import sqlite3
from datetime import date, timedelta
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


# § 2. Consulta somente sommas agrupadas, deixando nomes privados e metadata no
# gabinete. A janella é recebida como data civil para que a prova seja repetível.
def consultar_series(banco: Path, dias: int, fim: date | None = None) -> list[dict]:
    """Retorna totais diários por frente e origem na janella solicitada."""
    ultimo = fim or date.today()
    primeiro = ultimo - timedelta(days=max(1, dias) - 1)
    with sqlite3.connect(banco) as conexao:
        linhas = conexao.execute(
            """SELECT dia, frente, origem, SUM(valor), COUNT(*)
               FROM eventos WHERE dia BETWEEN ? AND ?
               GROUP BY dia, frente, origem ORDER BY dia, frente, origem""",
            (primeiro.isoformat(), ultimo.isoformat()),
        ).fetchall()
    return [{"dia": r[0], "frente": r[1], "origem": r[2],
             "valor": r[3], "eventos": r[4]} for r in linhas]


# § 3. Expõe reconstrução e consulta como operações finitas de processo. O WM
# poderá invocá-las por easy_async sem conservar conexão ou serviço residente.
def main() -> None:
    """Executa reconstrução integral ou consulta agregada."""
    dados = Path(os.environ.get("XDG_DATA_HOME", Path.home() / ".local/share"))
    raiz = dados / "radical/agenda"
    analisador = argparse.ArgumentParser(description=__doc__)
    comandos = analisador.add_subparsers(dest="comando", required=True)
    refazer = comandos.add_parser("rebuild")
    refazer.add_argument("--ledger", type=Path, default=raiz)
    refazer.add_argument("--banco", type=Path, default=raiz / "indice.sqlite3")
    consultar = comandos.add_parser("series")
    consultar.add_argument("--banco", type=Path, default=raiz / "indice.sqlite3")
    consultar.add_argument("--dias", type=int, default=90)
    consultar.add_argument("--fim", type=date.fromisoformat)
    argumentos = analisador.parse_args()
    if argumentos.comando == "rebuild":
        total = reconstruir(argumentos.ledger, argumentos.banco)
        resultado = {"estado": "reconstruído", "eventos": total}
    else:
        resultado = {"series": consultar_series(
            argumentos.banco, argumentos.dias, argumentos.fim)}
    print(json.dumps(resultado, ensure_ascii=False, sort_keys=True))


if __name__ == "__main__":
    main()
