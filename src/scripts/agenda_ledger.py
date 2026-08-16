#!/usr/bin/env python3
"""Livro append-only da GLOBAL AGENDA, executado fóra do laço do WM."""

import argparse
import json
import math
import os
import secrets
import sys
import time
from datetime import datetime
from pathlib import Path
from zoneinfo import ZoneInfo

ALFABETO = "0123456789ABCDEFGHJKMNPQRSTVWXYZ"
FRENTES = {"mat", "c", "corpo", "capital", "leitura", "estudo", "recuperacao"}
ORIGENS = {"medido", "declarado"}
FUSO = ZoneInfo("America/Sao_Paulo")


# § 1. Codifica uma grandeza natural em base trinta e duas, conservando sempre
# a largura prescrita; esta regularidade faz a ordem lexical coincidir com o tempo.
def codificar_base32(valor: int, largura: int) -> str:
    """Representa valor natural no alfabeto Crockford com largura fixa."""
    algarismos = []
    for _ in range(largura):
        algarismos.append(ALFABETO[valor & 31])
        valor >>= 5
    if valor:
        raise ValueError("grandeza excede a largura da representação")
    return "".join(reversed(algarismos))


# § 2. Une quarenta e oito bits chronologicos a oitenta bits aleatórios. O
# resultado é idempotente como chave e ordenável como instante, sem estado global.
def gerar_ulid(agora_ms: int | None = None) -> str:
    """Gera identificador ULID de vinte e seis caracteres."""
    instante = int(time.time_ns() // 1_000_000 if agora_ms is None else agora_ms)
    if not 0 <= instante < 2 ** 48:
        raise ValueError("instante fóra do domínio ULID")
    return codificar_base32(instante, 10) + codificar_base32(secrets.randbits(80), 16)


# § 3. Examina o domínio antes que qualquer linha alcance o disco; rejeita
# números não finitos, pois JSON os toleraria por extensão mas o ledger não.
def validar_evento(evento: dict) -> None:
    """Prova os campos invariantes de um evento antes do append."""
    exigidos = {"id", "ts", "frente", "tipo", "valor", "origem", "meta"}
    if set(evento) != exigidos:
        raise ValueError("campos do evento não correspondem ao schema")
    if len(evento["id"]) != 26 or any(c not in ALFABETO for c in evento["id"]):
        raise ValueError("id não é ULID")
    datetime.fromisoformat(evento["ts"])
    if evento["frente"] not in FRENTES or evento["origem"] not in ORIGENS:
        raise ValueError("frente ou origem desconhecida")
    if not isinstance(evento["tipo"], str) or not evento["tipo"]:
        raise ValueError("tipo vazio")
    if not isinstance(evento["valor"], (int, float)) or not math.isfinite(evento["valor"]):
        raise ValueError("valor não é número finito")
    if not isinstance(evento["meta"], dict):
        raise ValueError("meta não é objecto")


# § 4. Appende uma linha por meio de uma única escripta O_APPEND. A chamada
# pertence a um processo auxiliar; logo, fsync jamais immobiliza o laço do WM.
def appender_evento(evento: dict, raiz: Path) -> Path:
    """Valida e appende atomicamente um evento no volume mensal."""
    validar_evento(evento)
    instante = datetime.fromisoformat(evento["ts"])
    raiz.mkdir(parents=True, exist_ok=True, mode=0o700)
    caminho = raiz / f"eventos-{instante:%Y-%m}.jsonl"
    linha = (json.dumps(evento, ensure_ascii=False, separators=(",", ":")) + "\n").encode()
    descritor = os.open(caminho, os.O_WRONLY | os.O_CREAT | os.O_APPEND, 0o600)
    try:
        escritos = os.write(descritor, linha)
        if escritos != len(linha):
            raise OSError(f"append parcial: {escritos} de {len(linha)} bytes")
        os.fsync(descritor)
    finally:
        os.close(descritor)
    return caminho


# § 5. Percorre os volumes pela ordem de seus nomes e cada linha pela ordem
# material. Uma linha corrompida interrompe a derivação, pois saltá-la inventaria
# um estado que jámais poderia ser demonstrado pelo livro completo.
def ler_eventos(raiz: Path) -> list[dict]:
    """Lê e valida todos os eventos, accusando precisamente a linha inválida."""
    eventos = []
    for caminho in sorted(raiz.glob("eventos-????-??.jsonl")):
        with caminho.open(encoding="utf-8") as volume:
            for numero, linha in enumerate(volume, 1):
                if not linha.strip():
                    continue
                try:
                    evento = json.loads(linha)
                    validar_evento(evento)
                except (json.JSONDecodeError, TypeError, ValueError) as erro:
                    raise ValueError(f"{caminho}:{numero}: {erro}") from erro
                eventos.append(evento)
    return eventos


# § 6. Dobra o livro sem consultar relógio, rede ou estado anterior. O mesmo
# conjunto ordenado de linhas produz, portanto, a mesma imagem em toda machina.
def dobrar_eventos(eventos: list[dict]) -> dict:
    """Deriva contagens, séries diárias, XP e gasto exclusivamente do ledger."""
    estado = {"_schema": 2, "eventos": 0, "xp": 0, "gasto": 0,
              "dias": {}, "origens": {"medido": 0, "declarado": 0},
              "ultimo_por_frente": {}}
    vistos = set()
    for evento in eventos:
        if evento["id"] in vistos:
            raise ValueError(f"ULID duplicado: {evento['id']}")
        vistos.add(evento["id"])
        estado["eventos"] += 1
        estado["origens"][evento["origem"]] += 1
        dia = evento["ts"][:10]
        frente = evento["frente"]
        estado["dias"].setdefault(dia, {}).setdefault(frente, 0)
        estado["dias"][dia][frente] += evento["valor"]
        estado["ultimo_por_frente"][frente] = evento["ts"]
        estado["xp"] += evento["meta"].get("xp", 0)
        if evento["tipo"] == "gasto":
            estado["gasto"] += evento["valor"]
        if evento["tipo"] == "migracao_estado":
            legado = evento["meta"].get("estado", {})
            estado["xp"] += legado.get("xp", 0)
            estado["gasto"] += legado.get("gasto", 0)
    estado["moedas"] = max(0, estado["xp"] // 5 - estado["gasto"])
    return estado


# § 5. Reúne os termos da linha no instante do processo auxiliar. O metadata
# chega como JSON por contracto externo, mas só entra no livro após ser objecto.
def construir_evento(argumentos: argparse.Namespace) -> dict:
    """Forma um evento completo a partir dos argumentos já interpretados."""
    return {
        "id": gerar_ulid(),
        "ts": datetime.now(FUSO).isoformat(timespec="seconds"),
        "frente": argumentos.frente,
        "tipo": argumentos.tipo,
        "valor": argumentos.valor,
        "origem": argumentos.origem,
        "meta": json.loads(argumentos.meta_json),
    }


# § 6. Define a fronteira de processo chamada por awful.spawn com vector de
# argumentos, sem shell. A saída é uma só linha, própria para a resposta assíncrona.
def main() -> None:
    """Interpreta o comando append e devolve o evento confirmado."""
    dados = Path(os.environ.get("XDG_DATA_HOME", Path.home() / ".local/share"))
    if len(sys.argv) > 1 and sys.argv[1] == "fold":
        analise = argparse.ArgumentParser(description="Deriva o estado do ledger.")
        analise.add_argument("fold")
        analise.add_argument("--raiz", type=Path, default=dados / "radical/agenda")
        argumentos = analise.parse_args()
        estado = dobrar_eventos(ler_eventos(argumentos.raiz))
        print(json.dumps(estado, ensure_ascii=False, sort_keys=True))
        return
    analisador = argparse.ArgumentParser(description=__doc__)
    analisador.add_argument("append", choices=["append"])
    analisador.add_argument("--frente", required=True, choices=sorted(FRENTES))
    analisador.add_argument("--tipo", required=True)
    analisador.add_argument("--valor", required=True, type=float)
    analisador.add_argument("--origem", required=True, choices=sorted(ORIGENS))
    analisador.add_argument("--meta-json", default="{}")
    analisador.add_argument("--raiz", type=Path, default=dados / "radical/agenda")
    argumentos = analisador.parse_args()
    evento = construir_evento(argumentos)
    caminho = appender_evento(evento, argumentos.raiz)
    print(json.dumps({"evento": evento, "caminho": str(caminho)}, ensure_ascii=False))


if __name__ == "__main__":
    main()
