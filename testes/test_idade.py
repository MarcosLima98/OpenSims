import json
import tempfile
import unittest
from pathlib import Path

from servidor.mundo import CAT, Erro, Mundo
from servidor.sistemas.idade import FASES, ORDEM
from servidor.vida import painel
from testes import test_familia, test_jogo
from testes.test_familia import Tomada, familiar
from testes.test_jogo import Cliente, ficha


class TestIdade(unittest.TestCase):
    nova_sala, entra, pede = staticmethod(test_familia.TestFamilia.nova_sala), test_familia.TestFamilia.entra, test_familia.TestFamilia.pede

    def setUp(self):
        self.sala = self.nova_sala(Mundo())

    def traz(self, m, nome, fase):
        antes = set(self.sala.w.moradores)
        self.sala._pedido(m, {**familiar(nome), "fase": fase})
        return self.sala.w.moradores[(set(self.sala.w.moradores) - antes).pop()]

    @property
    def idade(self):
        return self.sala.w.sistemas["idade"]

    def passa(self, m, dias):
        self.idade.viver(m, 0, dias * 1440)

    def test_escolhe_a_idade(self):
        with self.assertRaises(Erro):
            self.sala._entrar(Tomada(), {**ficha("Ana"), "fase": "bebe"})
        for errado in ("velho", 3, ["jovem"], None):
            with self.assertRaises(Erro):
                self.sala._entrar(Tomada(), {**ficha("Ana"), "fase": errado})
        self.assertFalse([m for m in self.sala.w.moradores.values() if not m.npc])
        ana = self.sala._entrar(Tomada(), {**ficha("Ana"), "fase": "idoso"})
        self.assertEqual((ana.fase, ana.publico()["fase"]), ("idoso", "idoso"))
        self.assertEqual(self.traz(ana, "Bia", "bebe").fase, "bebe")

    def test_envelhece_e_para_no_idoso(self):
        ws, ana = self.entra("Ana")
        bia = self.traz(ana, "Bia", "bebe")
        for i, fase in enumerate(ORDEM[:-1]):
            self.assertEqual(bia.fase, fase)
            self.passa(bia, FASES[fase][1] - 0.1)
            self.assertEqual(bia.fase, fase)
            self.passa(bia, 0.2)
            self.assertEqual(bia.fase, ORDEM[i + 1])
        self.passa(bia, 500)
        self.assertEqual(bia.fase, "idoso")
        self.assertIn(bia.id, self.sala.w.moradores)

    def test_ritmo(self):
        ws, ana = self.entra("Ana")
        bia = self.traz(ana, "Bia", "crianca")
        self.pede(ws, t="ritmo_vida", v="desligado")
        self.passa(bia, 100)
        self.assertEqual(bia.fase, "crianca")
        self.pede(ws, t="ritmo_vida", v="rapido")
        self.passa(bia, 7 / 3 + 0.01)
        self.assertEqual(bia.fase, "adolescente")
        for errado in ("x", None, 2, []):
            with self.assertRaises(Erro):
                self.pede(ws, t="ritmo_vida", v=errado)

    def test_ritmo_vale_so_para_a_propria_familia(self):
        ws, ana = self.entra("Ana")
        ws2, beto = self.entra("Beto")
        self.pede(ws, t="ritmo_vida", v="desligado")
        self.passa(ana, 50)
        self.passa(beto, 14.1)
        self.assertEqual((ana.fase, beto.fase), ("jovem", "adulto"))

    def test_aniversario_so_na_familia(self):
        ws, ana = self.entra("Ana")
        ws2, beto = self.entra("Beto")
        bia = self.traz(ana, "Bia", "bebe")
        self.pede(ws, t="aniversario", id=bia.id)
        self.assertEqual(bia.fase, "crianca")
        vizinho = next(m for m in self.sala.w.moradores.values() if m.npc)
        for alvo in (beto.id, vizinho.id, 99999, "1", None):
            with self.assertRaises(Erro):
                self.pede(ws, t="aniversario", id=alvo)
        self.assertEqual(beto.fase, "jovem")
        while ana.fase != "idoso":
            self.pede(ws, t="aniversario", id=ana.id)
        with self.assertRaises(Erro):
            self.pede(ws, t="aniversario", id=ana.id)

    def test_o_que_cada_idade_nao_faz(self):
        ws, ana = self.entra("Ana")
        w = self.sala.w
        bebe, crianca, teen = (self.traz(ana, n, f) for n, f in (("Bia", "bebe"), ("Caio", "crianca"), ("Duda", "adolescente")))
        for quem in (bebe, crianca, teen):
            with self.assertRaises(Erro):
                self.sala._pedido(quem, {"t": "emprego", "op": "entrar", "carreira": next(iter(CAT["carreiras"]))})
        for quem in (bebe, crianca):
            for t in ("construir", "carro"):
                with self.assertRaises(Erro):
                    self.sala._pedido(quem, {"t": t})
            with self.assertRaises(Erro):
                w.permite(quem, "obj", "cozinhar")
        w.permite(teen, "obj", "cozinhar")
        w.permite(crianca, "obj", "ler")
        w.permite(bebe, "obj", "dormir")
        with self.assertRaises(Erro):
            w.permite(bebe, "obj", "ler")

    def test_cuidar_do_bebe(self):
        ws, ana = self.entra("Ana")
        ws2, beto = self.entra("Beto")
        bia = self.traz(ana, "Bia", "bebe")
        caio = self.traz(ana, "Caio", "crianca")
        w = self.sala.w
        w.permite(ana, "social", "dar_comida", bia.id)
        for quem, acao, alvo in ((beto, "dar_comida", bia), (caio, "dar_comida", bia), (ana, "dar_comida", caio)):
            with self.assertRaises(Erro):
                w.permite(quem, "social", acao, alvo.id)
        outras = [k for k, c in CAT["sociais"].items() if not c.get("so_fase") and k not in ("conversar", "abracar", "piada", "elogiar", "dancar_junto")]
        self.assertTrue(outras)
        for k in outras:
            for a, b in ((ana, bia), (bia, ana)):
                with self.assertRaises(Erro, msg=k):
                    w.permite(a, "social", k, b.id)
        bia.nec["fome"] = 5.0
        bia.x, bia.z = ana.x, ana.z
        self.sala._pedido(ana, {"t": "acao", "tipo": "social", "acao": "dar_comida", "alvo": bia.id})
        for _ in range(3000):
            self.sala.v.passo(0.1)
            if bia.nec["fome"] > 40:
                break
        self.assertGreater(bia.nec["fome"], 40)

    def test_familia_cuida_sozinha(self):
        ws, ana = self.entra("Ana")
        bia = self.traz(ana, "Bia", "bebe")
        leo = self.traz(ana, "Leo", "jovem")
        bia.nec["fome"] = 8.0
        for _ in range(6000):
            self.sala.v.passo(0.1)
            if bia.nec["fome"] > 40:
                break
        self.assertGreater(bia.nec["fome"], 40)

    def test_grava_e_abre(self):
        with tempfile.TemporaryDirectory() as d:
            arq = Path(d) / "mundo.json"
            self.sala = self.nova_sala(Mundo(arq))
            ws, ana = self.entra("Ana")
            bia = self.traz(ana, "Bia", "crianca")
            self.passa(bia, 2.5)
            self.pede(ws, t="ritmo_vida", v="lento")
            self.sala.w.gravar()
            w = Mundo(arq)
            s = w.sistemas["idade"]
            self.assertEqual((w.moradores[bia.id].fase, s.dias[bia.id], s.ritmos[ana.id]), ("crianca", 2.5, "lento"))

    def test_cidade_antiga_nao_envelhece(self):
        with tempfile.TemporaryDirectory() as d:
            arq = Path(d) / "mundo.json"
            self.sala = self.nova_sala(Mundo(arq))
            ws, ana = self.entra("Ana")
            self.sala.w.gravar()
            dados = json.loads(arq.read_text(encoding="utf-8"))
            tirou = [k for k, v in dados.items() if isinstance(v, dict) and v.pop("idade", None) is not None]
            self.assertTrue(tirou)
            arq.write_text(json.dumps(dados), encoding="utf-8")
            self.sala = self.nova_sala(Mundo(arq))
            ana = self.sala.w.moradores[ana.id]
            self.assertEqual((ana.fase, painel(self.sala.v, ana)["sis"]["idade"]["ritmo"]), ("jovem", "desligado"))
            self.passa(ana, 300)
            self.assertEqual(ana.fase, "jovem")


class TestIdadeNaRede(unittest.IsolatedAsyncioTestCase):
    asyncSetUp, asyncTearDown = test_jogo.TestRede.asyncSetUp, test_jogo.TestRede.asyncTearDown

    async def test_o_outro_jogador_ve_o_aniversario(self):
        a, b = Cliente(), Cliente()
        await b.abrir(self.porta)
        b.envia(ficha("Beto"))
        await b.ate("mundo")
        await a.abrir(self.porta)
        a.envia(ficha("Ana"))
        await a.ate("mundo")
        a.envia({**familiar("Bia"), "fase": "bebe"})
        bia = (await a.ate("sis"))[2]["novo"]
        self.assertEqual((await b.ate("mor", lambda m: m[1]["id"] == bia))[1]["fase"], "bebe")
        b.envia({"t": "aniversario", "id": bia})
        a.envia({"t": "aniversario", "id": bia})
        self.assertEqual((await b.ate("mor", lambda m: m[1]["id"] == bia))[1]["fase"], "crianca")
        self.assertEqual(self.sala.w.moradores[bia].fase, "crianca")


if __name__ == "__main__":
    unittest.main()
