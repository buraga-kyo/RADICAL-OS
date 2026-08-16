#!/usr/bin/env python3
"""Cliente textual local da VIS para a API do Ollama."""

from __future__ import annotations

import argparse
import json
import time
import urllib.error
import urllib.request
def conversar(modelo: str, sistema: str, historico: list[dict], texto: str,
              url: str, tempo: float) -> dict:
    mensagens = [{"role": "system", "content": sistema}, *historico[-6:],
                 {"role": "user", "content": texto}]
    corpo = json.dumps({"model": modelo, "messages": mensagens,
                        "stream": False}).encode()
    pedido = urllib.request.Request(
        f"{url.rstrip('/')}/api/chat", corpo,
        {"Content-Type": "application/json"}, method="POST")
    inicio = time.monotonic()
    try:
        with urllib.request.urlopen(pedido, timeout=tempo) as resposta:
            recebido = json.load(resposta)
        resposta_texto = recebido.get("message", {}).get("content", "").strip()
        if not resposta_texto:
            raise ValueError("Ollama devolveu resposta vazia")
        return {"ok": True, "texto": resposta_texto,
                "latencia_ms": round((time.monotonic() - inicio) * 1000)}
    except (OSError, ValueError, urllib.error.HTTPError) as erro:
        return {"ok": False, "erro": str(erro),
                "latencia_ms": round((time.monotonic() - inicio) * 1000)}
def principal() -> int:
    leitor = argparse.ArgumentParser()
    leitor.add_argument("--model", required=True)
    leitor.add_argument("--system", required=True)
    leitor.add_argument("--history", default="[]")
    leitor.add_argument("--prompt", required=True)
    leitor.add_argument("--url", default="http://127.0.0.1:11434")
    leitor.add_argument("--timeout", type=float, default=120)
    args = leitor.parse_args()
    try:
        historico = json.loads(args.history)
        resultado = conversar(args.model, args.system, historico, args.prompt,
                               args.url, args.timeout)
    except (TypeError, ValueError, json.JSONDecodeError) as erro:
        resultado = {"ok": False, "erro": str(erro), "latencia_ms": 0}
    print(json.dumps(resultado, ensure_ascii=False))
    return 0 if resultado["ok"] else 1
if __name__ == "__main__":
    raise SystemExit(principal())
