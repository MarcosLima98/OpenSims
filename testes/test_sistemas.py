import json
import random
import tempfile
import unittest
from pathlib import Path
from unittest import mock

from servidor import catalogo, mundo, sistemas
from servidor.mundo import Erro, Mundo
from servidor.sala import Sala
from servidor.sistemas import Sistema
from servidor.vida import Vida, painel
from testes.test_jogo import ficha


class Diario(Sistema):
    """Sistema de mentira que usa todos os encaixes."""
    nome = "diario"
    pedidos = {"anotar": "anotar"}
    tarefas = {"pensar": {"nome": "Pensar na vida", "icone": "💭"}}

    def __init__(self, w):
        super().__init__(w)
        self.notas, self.vividos, self.soltas = {}, set(), 0

    def abrir(self, dados, versao):
        self.notas = {int(k): v for k, v in dados.items()} if versao == 1 else {int(k): v["n"] for k, v in dados.items()}

    def gravar(self):
        return self.notas if self.versao == 1 else {k: {"n": v} for k, v in self.notas.items()}

    def anotar(self, m, p):
        if not isinstance(p.get("nota"), str):
            raise Erro("Pedido inválido.")
        self.notas[m.id] = p["nota"]
        self.contar({"id": m.id})

    def viver(self, m, dt, minutos):
        self.vividos.add(m.id)

    def pode(self, m, t):
        if m.id not in self.notas:
            raise Erro("Nada para pensar.")

    def tarefa(self, m, t, dt, minutos):
        t.total += dt
        if t.total > 1:
            self.v.cancelar(m, t.id)

    def soltar(self, m, t):
        self.soltas += 1

    def painel(self, m):
        return self.notas.get(m.id)


def com(*cs):
    return mock.patch.object(sistemas, "classes", lambda: {c.nome: c for c in cs})


class TestSistemas(unittest.TestCase):
    def test_encaixes(self):
        with com(Diario):
            w = Mundo()
            sala = Sala(w, Vida(w, random.Random(1)))
            m, _ = w.criar_morador(ficha("Ana"))
            m.online, m.autonomia = True, False
            s = w.sistemas["diario"]
            with self.assertRaises(Erro):
                sala.v.pedir(m, "pensar")
            with self.assertRaises(Erro):
                sala._pedido(m, {"t": "anotar", "nota": 3})
            for t in ("nada", None, [], {}):
                with self.assertRaises(Erro):
                    sala._pedido(m, {"t": t})
            sala._pedido(m, {"t": "anotar", "nota": "oi"})
            self.assertIn((None, ["sis", "diario", {"id": m.id}]), sala.v.eventos)
            self.assertEqual(painel(sala.v, m)["sis"], {"diario": "oi"})
            sala.v.pedir(m, "pensar")
            self.assertEqual(painel(sala.v, m)["fila"][0]["nome"], "Pensar na vida")
            for _ in range(10):
                sala.passo(0.2)
            self.assertEqual((m.fila, s.soltas), ([], 1))
            self.assertIn(m.id, s.vividos)

    def test_grava_converte_e_guarda_o_que_nao_conhece(self):
        class Novo(Diario):
            versao = 2
        with tempfile.TemporaryDirectory() as d:
            arq = Path(d) / "m.json"
            with com(Diario):
                w = Mundo(arq)
                w.sistemas["diario"].notas[7] = "oi"
                w.gravar()
            with com():                                  # cópia sem o sistema não apaga a parte dele
                Mundo(arq).gravar()
            with com(Novo):
                w = Mundo(arq)
                self.assertEqual(w.sistemas["diario"].notas, {7: "oi"})
                w.gravar()
                self.assertTrue((Path(d) / "m.v3-diario1.json").exists())
                self.assertEqual(Mundo(arq).sistemas["diario"].notas, {7: "oi"})
            antes = arq.read_bytes()
            with com(Diario), self.assertRaises(SystemExit):
                Mundo(arq)                               # cidade mais nova que o jogo
            self.assertEqual(arq.read_bytes(), antes)

    def test_partes_da_cidade_mudam_separadas(self):
        def converte(d):
            for m in d["moradores"]:
                m["bolso"] += 5
        with tempfile.TemporaryDirectory() as d:
            arq = Path(d) / "m.json"
            w = Mundo(arq)
            m, _ = w.criar_morador(ficha("Ana"))
            w.gravar()
            with mock.patch.dict(mundo.FORMATOS, moradores=2), mock.patch.dict(mundo.CONVERSORES, {("moradores", 1): converte}):
                w2 = Mundo(arq)
                self.assertEqual(w2.moradores[m.id].bolso, m.bolso + 5)
                w2.gravar()
                self.assertEqual(Mundo(arq).moradores[m.id].bolso, m.bolso + 5)
            with self.assertRaises(SystemExit):
                Mundo(arq)

    def test_abre_cidade_da_versao_2(self):
        with tempfile.TemporaryDirectory() as d:
            arq = Path(d) / "m.json"
            w = Mundo(arq)
            w.gravar()
            v = json.loads(arq.read_text(encoding="utf-8"))
            v["versao"] = 2
            del v["formatos"], v["partes"]
            v["objetos"] = [o[:8] for o in v["objetos"]]
            for m in v["moradores"]:
                del m["andar"]
            arq.write_text(json.dumps(v), encoding="utf-8")
            w2 = Mundo(arq)
            self.assertEqual([o.publico() for o in w2.objetos.values()], [o.publico() for o in w.objetos.values()])
            self.assertTrue((Path(d) / "m.v2.json").exists())

    def test_sistemas_do_jogo_nao_se_atropelam(self):
        s = sistemas.criar(None)
        for campo in ("pedidos", "tarefas"):
            sistemas.rotas(s, campo)
        for c in s.values():
            self.assertTrue(all(callable(getattr(c, f, None)) for f in c.pedidos.values()), c.nome)


class TestCatalogo(unittest.TestCase):
    def test_junta_e_recusa_repetido(self):
        with tempfile.TemporaryDirectory() as d:
            d = Path(d)
            (d / "a.json").write_text('{"objetos": {"x": 1}}')
            (d / "b.json").write_text('{"objetos": {"y": 2}}')
            self.assertEqual(catalogo.ler(d), {"objetos": {"x": 1, "y": 2}})
            (d / "c.json").write_text('{"objetos": {"x": 3}}')
            with self.assertRaises(ValueError):
                catalogo.ler(d)


if __name__ == "__main__":
    unittest.main()
