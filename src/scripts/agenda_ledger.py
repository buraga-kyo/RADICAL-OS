#!/usr/bin/env python3
"""Livro append-only da GLOBAL AGENDA, executado fóra do laço do WM."""

import secrets
import time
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
