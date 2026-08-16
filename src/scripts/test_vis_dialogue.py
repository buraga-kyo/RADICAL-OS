#!/usr/bin/env python3
"""Provas isoladas da ponte textual da VIS."""

import json
import sys
import threading
import unittest
from http.server import BaseHTTPRequestHandler, HTTPServer
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))

from vis_dialogue import conversar


class OllamaFalso(BaseHTTPRequestHandler):
    recebido = {}

    def do_POST(self):
        tamanho = int(self.headers["Content-Length"])
        type(self).recebido = json.loads(self.rfile.read(tamanho))
        corpo = json.dumps({"message": {"content": "XP 300"}}).encode()
        self.send_response(200)
        self.send_header("Content-Type", "application/json")
        self.end_headers()
        self.wfile.write(corpo)

    def log_message(self, *_):
        pass


class ProvaDialogo(unittest.TestCase):
    def setUp(self):
        self.servidor = HTTPServer(("127.0.0.1", 0), OllamaFalso)
        threading.Thread(target=self.servidor.serve_forever, daemon=True).start()

    def tearDown(self):
        self.servidor.shutdown()
        self.servidor.server_close()

    def test_limita_historico_e_retorna_texto(self):
        historico = [{"role": "user", "content": str(i)} for i in range(9)]
        url = f"http://127.0.0.1:{self.servidor.server_port}"
        resultado = conversar("deepseek", "factos", historico, "XP?", url, 2)
        self.assertTrue(resultado["ok"])
        self.assertEqual(resultado["texto"], "XP 300")
        mensagens = OllamaFalso.recebido["messages"]
        self.assertEqual(len(mensagens), 8)
        self.assertEqual(mensagens[1]["content"], "3")


if __name__ == "__main__":
    unittest.main()
