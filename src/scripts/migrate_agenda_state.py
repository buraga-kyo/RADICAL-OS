#!/usr/bin/env python3
"""Converte as duas contabilidades antigas n'um único evento do ledger."""

import argparse
import json
import re
import shutil
from datetime import datetime
from pathlib import Path

try:
    from .agenda_ledger import FUSO, appender_evento, gerar_ulid, ler_eventos
except ImportError:
    from agenda_ledger import FUSO, appender_evento, gerar_ulid, ler_eventos


# § 1. O pergaminho Lua é determinístico e o campo procurado é numérico. A
# leitura estreita evita executar conteúdo mutável durante a migração.
def ler_numero_lua(caminho: Path, campo: str) -> float:
    """Extrai um único campo numérico do estado Lua serializado."""
    texto = caminho.read_text(encoding="utf-8")
    achado = re.search(rf'\["{re.escape(campo)}"\]\s*=\s*([0-9]+(?:\.[0-9]+)?)', texto)
    if not achado:
        raise ValueError(f"campo {campo} ausente em {caminho}")
    return float(achado.group(1))


# § 2. Os dois livros divergiam. Preserva-se a observação de ambos e adopta-se
# o maior XP já reconhecido, pois escolher o menor apagaria progresso declarado.
def formar_migracao(lua: Path, automacao: Path) -> dict:
    """Forma o evento único que encerra a dupla contabilidade antiga."""
    estado_externo = json.loads(automacao.read_text(encoding="utf-8"))
    xp_lua = ler_numero_lua(lua, "xp")
    gasto_lua = ler_numero_lua(lua, "spent")
    xp_externo = float(estado_externo.get("xp", 0))
    return {
        "id": gerar_ulid(), "ts": datetime.now(FUSO).isoformat(timespec="seconds"),
        "frente": "estudo", "tipo": "migracao_estado", "valor": 0,
        "origem": "declarado",
        "meta": {"estado": {"xp": max(xp_lua, xp_externo), "gasto": gasto_lua},
                 "observado": {"lua_xp": xp_lua, "automacao_xp": xp_externo},
                 "escopo": "sistema"},
    }


# § 3. A migração é uma ponte que se atravessa uma vez. Antes do passo, copia
# ambos os livros; depois, recusa nova passagem se o ledger já contiver a marca.
def main() -> None:
    """Preserva as fontes e appende exactamente um evento de migração."""
    dados = Path.home() / ".local/share/radical/agenda"
    analisador = argparse.ArgumentParser(description=__doc__)
    analisador.add_argument("--lua", type=Path, required=True)
    analisador.add_argument("--automacao", type=Path, required=True)
    analisador.add_argument("--raiz", type=Path, default=dados)
    analisador.add_argument("--dry-run", action="store_true")
    argumentos = analisador.parse_args()
    existentes = ler_eventos(argumentos.raiz) if argumentos.raiz.exists() else []
    if any(e["tipo"] == "migracao_estado" for e in existentes):
        print(json.dumps({"estado": "já-migrado"}, ensure_ascii=False))
        return
    evento = formar_migracao(argumentos.lua, argumentos.automacao)
    if argumentos.dry_run:
        print(json.dumps({"estado": "simulação", "evento": evento}, ensure_ascii=False))
        return
    for fonte in (argumentos.lua, argumentos.automacao):
        copia = fonte.with_name(fonte.name + ".pre-ledger")
        if not copia.exists():
            shutil.copy2(fonte, copia)
    caminho = appender_evento(evento, argumentos.raiz)
    print(json.dumps({"estado": "migrado", "caminho": str(caminho)}, ensure_ascii=False))


if __name__ == "__main__":
    main()
