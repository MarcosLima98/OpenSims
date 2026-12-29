import json
import sqlite3
import tempfile
import threading
import unittest
import urllib.request
from pathlib import Path
from unittest import mock

from servidor import fichas
from opensim import Cidade, ler_endereco, trazer_dados


class TestPrograma(unittest.TestCase):
    def test_enderecos_digitados(self):
        for t, r in (("192.168.0.10", "http://192.168.0.10:8420"), (" http://casa:9000/x ", "http://casa:9000"),
                     ("https://cidade.exemplo", "https://cidade.exemplo"), ("", None), ("file:///etc/passwd", None),
                     ("javascript:alert(1)", None), ("a b", None), ("http://x:abc", None), ("u@casa", None)):
            self.assertEqual(ler_endereco(t), r, t)

    def test_cidade_liga_grava_e_religa(self):
        with tempfile.TemporaryDirectory() as d:
            arq = Path(d) / "m.json"
            for _ in range(2):
                pronto, erros = threading.Event(), []
                c = Cidade(False, 8437, arq)
                c.ligar(pronto.set, erros.append)
                self.assertTrue(pronto.wait(5), erros)
                self.assertEqual(urllib.request.urlopen("http://127.0.0.1:8437/").status, 200)
                c.desligar()
                self.assertFalse(c.fio.is_alive())
                self.assertEqual(json.loads(arq.read_text())["versao"], 2)

    def test_personagens_do_nome_antigo_continuam(self):
        with tempfile.TemporaryDirectory() as d:
            d = Path(d)
            (d / "pitangueira").mkdir()
            (d / "pitangueira" / "x").write_text("ficha")
            trazer_dados(d)
            self.assertEqual((d / "opensim" / "x").read_text(), "ficha")
            (d / "pitangueira").mkdir()
            trazer_dados(d)                            # não passa por cima do que já é novo
            self.assertTrue((d / "opensim" / "x").exists())

    def test_ficha_antiga_do_webkit_passa_para_o_godot(self):
        with tempfile.TemporaryDirectory() as d, mock.patch.object(fichas, "CASA", Path(d)), mock.patch.object(fichas, "ARQ", Path(d) / "fichas.json"):
            self.assertEqual(fichas.buscar("local"), "")
            (Path(d) / "localstorage").mkdir()
            with sqlite3.connect(Path(d) / "localstorage" / "http_localhost_8420.localstorage") as c:
                c.execute("create table ItemTable (key text, value blob)")
                c.execute("insert into ItemTable values (?, ?)", ("opensim.ficha", "segredo".encode("utf-16-le")))
            self.assertEqual(fichas.buscar("local"), "segredo")
            fichas.guardar("amigo:8420", "outra")
            self.assertEqual((fichas.buscar("local"), fichas.buscar("amigo:8420")), ("segredo", "outra"))
            self.assertEqual((Path(d) / "fichas.json").stat().st_mode & 0o77, 0)

    def test_porta_ocupada_avisa(self):
        with tempfile.TemporaryDirectory() as d:
            pronto, falhou, erros = threading.Event(), threading.Event(), []
            a, b = Cidade(False, 8438, Path(d) / "a.json"), Cidade(False, 8438, Path(d) / "b.json")
            a.ligar(pronto.set, erros.append)
            pronto.wait(5)
            b.ligar(lambda: None, lambda e: (erros.append(e), falhou.set()))
            self.assertTrue(falhou.wait(5))
            self.assertEqual(erros[0].errno, 98)
            a.desligar()
            b.desligar()


if __name__ == "__main__":
    unittest.main()
