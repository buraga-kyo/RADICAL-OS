#!/usr/bin/env python3
"""Demonstrações unitárias do ledger append-only."""

import json
import tempfile
import unittest
from pathlib import Path

from agenda_ledger import appender_evento, dobrar_eventos, gerar_ulid, validar_evento


class ProvasDoLedger(unittest.TestCase):
    # § Prova a forma e a ordem chronologica da metade temporal do ULID.
    def test_ulid_ordena_instantes(self) -> None:
        primeiro = gerar_ulid(1)
        segundo = gerar_ulid(2)
        self.assertEqual(26, len(primeiro))
        self.assertLess(primeiro[:10], segundo[:10])

    # § Duas escriptas devem produzir duas linhas completas no mesmo volume,
    # sem que a segunda substitua ou mutile o primeiro facto.
    def test_append_preserva_passado(self) -> None:
        with tempfile.TemporaryDirectory() as temporario:
            raiz = Path(temporario)
            evento = self.evento()
            caminho = appender_evento(evento, raiz)
            appender_evento({**evento, "id": gerar_ulid(2)}, raiz)
            linhas = caminho.read_text().splitlines()
            self.assertEqual(2, len(linhas))
            self.assertEqual(evento, json.loads(linhas[0]))

    # § Um termo estranho é recusado antes que o volume immutável o receba.
    def test_rejeita_frente_desconhecida(self) -> None:
        evento = self.evento()
        evento["frente"] = "suposta"
        with self.assertRaises(ValueError):
            validar_evento(evento)

    # § A imagem derivada não consulta estado exterior e recusa a mesma chave
    # duas vezes, donde a repetição exacta do calculo permanece demonstrável.
    def test_fold_e_deterministico(self) -> None:
        evento = self.evento()
        evento["meta"] = {"xp": 10}
        primeira = dobrar_eventos([evento])
        self.assertEqual(primeira, dobrar_eventos([evento]))
        self.assertEqual(10, primeira["xp"])
        with self.assertRaises(ValueError):
            dobrar_eventos([evento, evento])

    @staticmethod
    def evento() -> dict:
        return {"id": gerar_ulid(1), "ts": "2026-08-16T00:00:00-03:00",
                "frente": "mat", "tipo": "sessao", "valor": 25,
                "origem": "medido", "meta": {}}


if __name__ == "__main__":
    unittest.main()
