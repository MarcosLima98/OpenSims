import json
import tempfile
import unittest
from pathlib import Path
from unittest import mock

from servidor.mundo import CAT, Erro, Mundo
from servidor.vida import painel
from testes import test_reforma


class TestCuidados(unittest.TestCase):
    pede, constroi, compra, foto = (getattr(test_reforma.TestReforma, n) for n in ("pede", "constroi", "compra", "foto"))

    def setUp(self):
        test_reforma.TestReforma.setUp(self)
        self.s = self.w.sistemas
        self.v = self.sala.v

    def passa(self, minutos):
        """Adianta o relógio sem simular pessoas."""
        for _ in range(int(minutos)):
            self.w.minuto += 1
            for s in self.s.values():
                s.passo(1.0, 1.0)

    def dias(self, n):
        for _ in range(n):
            self.w.minuto += 1440
            self.s["contas"].passo(1.0, 1.0)

    def avisos(self):
        return " ".join(str(d[1]) for _, d in self.v.eventos if d[0] == "aviso")

    def tem(self, tipo):
        return [o for o in self.w.objetos.values() if o.lote == self.l.id and o.tipo == tipo]

    def sorte(self, v):
        return mock.patch.object(self.v.sorte, "random", lambda: v)

    # ---------- contas ----------
    def test_conta_chega_vence_corta_e_religa(self):
        c = self.s["contas"]
        c.passo(1.0, 1.0)
        self.dias(3)
        valor = c.casas[self.l.id]["divida"]
        self.assertGreater(valor, 8)
        self.dias(2)
        self.assertFalse(c.casas[self.l.id]["cortada"])
        self.dias(1)
        self.assertTrue(c.casas[self.l.id]["cortada"])
        g = self.tem("geladeira")[0]
        with self.assertRaises(Erro):
            self.v.pedir(self.m, "obj", "lanche", g.id)
        self.v.pedir(self.m, "obj", "cozinhar", self.tem("fogao")[0].id)      # o fogão é a lenha
        divida, antes = c.casas[self.l.id]["divida"], self.l.dinheiro
        self.assertGreater(divida, 2 * valor)                                 # duas contas e a multa
        self.l.dinheiro = 1.0
        with self.assertRaises(Erro):
            self.pede("pagar_conta")
        self.l.dinheiro = antes
        self.pede("pagar_conta")
        self.assertEqual(self.l.dinheiro, antes - divida)
        self.v.pedir(self.m, "obj", "lanche", g.id)
        with self.assertRaises(Erro):
            self.pede("pagar_conta")

    def test_debito_automatico_e_dias_fora(self):
        c = self.s["contas"]
        c.passo(1.0, 1.0)
        self.m.online = False
        self.dias(30)
        self.m.online = True
        c.passo(1.0, 1.0)
        self.assertEqual(c.casas[self.l.id]["divida"], 0)                     # ninguém jogou: nada a pagar
        self.pede("debito", v=True)
        antes = self.l.dinheiro
        self.dias(3)
        self.assertEqual(c.casas[self.l.id]["divida"], 0)
        self.assertLess(self.l.dinheiro, antes)

    # ---------- limpeza ----------
    def test_sujar_limpar_e_faxina(self):
        s = self.s["limpeza"]
        self.m.x, self.m.z = self.l.x + 6.5, self.l.z + (9.5 if self.l.norte else 6.5)
        for _ in range(20):
            with self.sorte(0.0):
                s.usou(self.m, self.tem("fogao")[0], "cozinhar")
        n = len(self.tem("sujeira"))
        self.assertTrue(2 <= n <= 8, n)
        a = self.tem("sujeira")[0]
        self.v.pedir(self.m, "obj", "limpar", a.id)
        for _ in range(200):
            self.sala.passo(0.2)
            if a.id not in self.w.objetos:
                break
        self.assertNotIn(a.id, self.w.objetos)
        self.assertFalse(self.m.fila)
        with self.assertRaises(Erro):
            self.constroi("vender", id=self.tem("sujeira")[0].id)
        antes = self.l.dinheiro
        self.pede("faxina")
        self.assertEqual(antes - self.l.dinheiro, 12 * (n - 1))
        with self.assertRaises(Erro):
            self.pede("faxina")
        self.passa(25)
        self.assertEqual(self.tem("sujeira"), [])

    def test_casa_suja_incomoda(self):
        for i in range(4):
            self.w.deixar(self.l, "sujeira", self.l.x + 4 + i, self.l.z + 8)
        self.m.x, self.m.z = self.l.x + 5.5, self.l.z + 8.5
        self.s["limpeza"].passo(1.0, 1.0)
        antes = self.m.nec["higiene"]
        self.s["limpeza"].viver(self.m, 1.0, 10.0)
        self.assertLess(self.m.nec["higiene"], antes)

    # ---------- consertos ----------
    def test_quebra_conserta_e_tecnico(self):
        tv = self.w.objetos[self.compra(5, "televisor")]
        s = self.s["consertos"]
        with self.sorte(0.99):
            s.usou(self.m, tv, "assistir")
        self.assertNotEqual(tv.est.get("f"), "quebrado")
        with self.assertRaises(Erro):
            self.v.pedir(self.m, "obj", "reparar", tv.id)
        with self.sorte(0.0):
            s.usou(self.m, tv, "assistir")
        self.assertEqual(tv.publico()[7], "quebrado")
        with self.assertRaises(Erro):
            self.v.pedir(self.m, "obj", "assistir", tv.id)
        self.v.pedir(self.m, "obj", "reparar", tv.id)
        for _ in range(500):
            self.sala.passo(0.2)
            if not self.m.fila:
                break
        self.assertEqual(tv.est["f"], "")
        self.assertGreater(self.m.hab["oficina"], 0)
        with self.sorte(0.0):
            s.usou(self.m, tv, "assistir")
        antes = self.l.dinheiro
        self.pede("tecnico")
        self.assertEqual(antes - self.l.dinheiro, 45)
        self.passa(35)
        self.assertEqual(tv.est["f"], "")

    # ---------- perigos ----------
    def acende(self):
        self.s["perigos"].acender(self.tem("fogao")[0])

    def test_fogo_queima_e_bombeiros_chegam(self):
        antes = self.l.dinheiro
        self.acende()
        self.passa(20)
        self.assertTrue(self.tem("fogo"))
        self.passa(25)
        self.assertEqual(self.tem("fogo"), [])
        self.assertEqual(self.tem("fogao"), [])
        self.assertGreater(self.l.dinheiro, antes)                            # seguro
        self.assertIn("bombeiros chegaram", self.avisos())

    def test_alarme_salva_o_fogao(self):
        self.compra(5, "alarme")
        self.acende()
        self.passa(15)
        self.assertEqual(self.tem("fogo"), [])
        self.assertEqual(len(self.tem("fogao")), 1)

    def test_apagar_com_a_mao(self):
        self.acende()
        self.v.pedir(self.m, "obj", "apagar", self.tem("fogo")[0].id)
        with self.sorte(0.99):
            for _ in range(200):
                self.sala.passo(0.2)
                if not self.tem("fogo"):
                    break
        self.assertEqual(self.tem("fogo"), [])
        self.assertEqual(self.s["perigos"].fogo, {})

    def test_quem_corre_apaga_quase_sempre(self):
        venceu, fogao = 0, self.tem("fogao")[0]
        for i in range(30):
            self.v.sorte.seed(i)
            self.l.dinheiro = 5000.0
            self.m.x, self.m.z = self.l.x + 6.5, self.l.z + (9.5 if self.l.norte else 6.5)
            self.m.nec = {n: 90.0 for n in self.m.nec}
            if not self.tem("fogao"):
                self.constroi("comprar", tipo="fogao", x=fogao.x, z=fogao.z, rot=fogao.rot)
            self.acende()
            for _ in range(5 * 38):
                fogo = self.tem("fogo")
                if not fogo:
                    break
                if not self.m.fila:
                    self.v.pedir(self.m, "obj", "apagar", self.v.sorte.choice(fogo).id)
                self.sala.passo(0.2)
            venceu += not self.tem("fogo")
            self.s["perigos"]._parar(self.l.id)
            for t in list(self.m.fila):
                self.v.cancelar(self.m, t.id)
        self.assertGreaterEqual(venceu, 26)

    def test_fogo_nao_estraga_nada_com_a_familia_fora(self):
        self.acende()
        self.m.online = False
        self.passa(35)
        self.assertEqual(len(self.tem("fogo")), 1)
        self.passa(10)
        self.assertEqual(self.tem("fogo"), [])
        self.assertEqual(len(self.tem("fogao")), 1)

    def test_casa_nova_e_imprevistos_desligados_ficam_a_salvo(self):
        s, f = self.s["perigos"], self.tem("fogao")[0]
        with self.sorte(0.0):
            s.usou(self.m, f, "cozinhar")
            self.assertEqual(self.tem("fogo"), [])
            self.w.minuto += 5 * 1440
            self.pede("imprevistos", v=False)
            s.usou(self.m, f, "cozinhar")
            self.assertEqual(self.tem("fogo"), [])
            self.pede("imprevistos", v=True)
            s.usou(self.m, f, "cozinhar")
        self.assertEqual(len(self.tem("fogo")), 1)

    def test_roubo_paga_seguro_e_alarme_espanta(self):
        s = self.s["perigos"]
        s.passo(1.0, 1.0)
        n = len(self.foto()["objetos"])
        with self.sorte(0.0):
            for _ in range(5):
                self.w.minuto += 1440
                s.passo(1.0, 1.0)
        self.assertLess(len(self.foto()["objetos"]), n)
        self.assertIn("ladrão", self.avisos())
        self.compra(5, "alarme")
        n = len(self.foto()["objetos"])
        with self.sorte(0.0):
            self.w.minuto += 1440
            s.passo(1.0, 1.0)
        self.assertEqual(len(self.foto()["objetos"]), n)

    # ---------- tudo junto ----------
    def test_familia_cuida_da_casa(self):
        self.pede("familiar", nome="Bia", ap=dict(self.m.ap), tracos=["criativo", "sociavel"])
        bia = next(x for x in self.w.moradores.values() if x.nome == "Bia")
        sala = next(q for q in self.w.fechados(self.l, 0) if self.w.livre(*q))
        bia.x, bia.z = sala[0] + 0.5, sala[1] + 0.5
        bia.nec.update(dict.fromkeys(bia.nec, 90.0))
        t, q = self.s["tarefas"], bia.quadrado()
        self.assertIsNone(t.vontade(bia))
        suja = self.w.deixar(self.l, "sujeira", *q)
        ch = self.tem("chuveiro")[0]
        self.assertEqual(t.vontade(bia), ("limpar", suja.id))
        ch.est["f"] = "quebrado"
        bia.nec["higiene"] = 0.0
        self.assertEqual(t.vontade(bia), ("reparar", ch.id))
        self.assertIsNone(t.vontade(self.m))                 # quem o jogador controla espera a ordem dele
        bia.nec["energia"] = 5.0
        self.assertIsNone(t.vontade(bia))
        bia.nec["energia"] = 90.0
        bia.fase = "crianca"                                 # criança limpa, mas não conserta
        self.assertEqual(t.vontade(bia), ("limpar", suja.id))
        for ruim in ("colar", "desfazer", "faxina", "tecnico"):
            with self.assertRaisesRegex(Erro, "mais velho"):
                self.pede(ruim, bia)
        bia.fase = "bebe"
        self.assertIsNone(t.vontade(bia))
        bia.fase = "jovem"
        for _ in range(3000):
            self.sala.passo(0.2)
            if ch.est["f"] != "quebrado" and not self.tem("sujeira"):
                break
        self.assertEqual((ch.est["f"], self.tem("sujeira")), ("", []))

    def test_grava_e_le(self):
        with tempfile.TemporaryDirectory() as d:
            self.w.arquivo = Path(d) / "m.json"
            for s in self.s.values():
                s.passo(1.0, 1.0)
            self.w.deixar(self.l, "sujeira", self.l.x + 5, self.l.z + 8, 1)
            self.pede("faxina")
            self.acende()
            self.w.gravar()
            w2 = Mundo(self.w.arquivo)
            for n in ("contas", "limpeza", "consertos", "perigos"):
                self.assertEqual(w2.sistemas[n].gravar(), self.s[n].gravar(), n)
            self.assertEqual(len(w2.objetos), len(self.w.objetos))
            json.dumps(painel(self.v, self.m))

    def test_catalogo(self):
        for k, o in CAT["objetos"].items():
            self.assertEqual("quebra" in o, "reparar" in o["acoes"], k)


if __name__ == "__main__":
    unittest.main()
