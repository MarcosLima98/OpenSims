import json
import random
import tempfile
import unittest
from pathlib import Path

from servidor.mundo import CAT, FEICOES, Erro, Mundo
from servidor.sistemas import filhos
from servidor.sistemas.familia import MAX_CASA
from servidor.vida import painel
from testes import test_jogo, test_lacos
from testes.test_familia import Tomada
from testes.test_jogo import Cliente, ficha


class TestFilhos(unittest.TestCase):
    nova_sala, entra, pede = staticmethod(test_lacos.TestLacos.nova_sala), test_lacos.TestLacos.entra, test_lacos.TestLacos.pede
    traz, r = test_lacos.TestLacos.traz, test_lacos.TestLacos.r

    def setUp(self):
        self.sala = self.nova_sala(Mundo())

    @property
    def f(self):
        return self.sala.w.sistemas["filhos"]

    @property
    def s(self):
        return self.sala.w.sistemas["lacos"]

    def casal(self, fase="adulto", bases=(0, 1)):
        ws, ana = self.entra("Ana")
        ana.ap["base"] = bases[0]
        davi = self.traz(ana, "Davi", fase, "par")
        davi.ap["base"] = bases[1]
        self.sala.w.mudar_relacao(ana.id, davi.id, 100)
        return ws, ana, davi

    def engravidar(self, a, b):
        self.sala.w.permite(a, "social", "ter_bebe", b.id)
        self.f.fez(a, "ter_bebe", b, True)

    def esperar(self, quem, dias=filhos.DURA):
        antes = set(self.sala.w.moradores)
        for _ in range(20):
            self.f.viver(quem, 0, dias * 1440 / 20 + 0.01)
        return [self.sala.w.moradores[i] for i in set(self.sala.w.moradores) - antes]

    def test_da_gravidez_ao_nome(self):
        ws, ana, davi = self.casal()
        ana.ap["pele"], davi.ap["pele"] = "#000000", "#ffffff"
        self.engravidar(davi, ana)                       # quem pede não muda quem espera
        self.assertEqual(list(self.f.barriga), [ana.id])
        for k in ((ana, davi), (davi, ana)):
            with self.assertRaises(Erro):
                self.sala.w.permite(k[0], "social", "ter_bebe", k[1].id)
        with self.assertRaises(Erro):
            self.sala.w.permite(ana, "obj", "treinar")
        self.assertEqual(self.esperar(ana, 1.0), [])
        self.assertGreater(self.f.sinal(ana.id), 0)
        filhos_ = self.esperar(ana, 1.0)
        self.assertIn(len(filhos_), (1, 2))
        n = filhos_[0]
        lugares = [x.quadrado() for x in (ana, *filhos_)]
        self.assertEqual(len(set(lugares)), len(lugares))        # ninguém nasce dentro de ninguém
        self.assertEqual((n.fase, n.casa, n.mao, self.s.pais[n.id]), ("bebe", ana.casa, ana.id, [ana.id, davi.id]))
        self.assertTrue(self.s.parentes(n.id, davi.id))
        self.assertTrue(0x20 < int(n.ap["pele"][1:3], 16) < 0xe0)
        self.assertEqual((self.f.barriga, self.f.sinal(ana.id)), ({}, 0))
        for errado in ("A", "Davi", "  ", 3, None):
            with self.assertRaises(Erro, msg=errado):
                self.pede(ws, t="batizar", id=n.id, nome=errado)
        self.pede(ws, t="batizar", id=n.id, nome="Bia")
        self.assertEqual(n.nome, "Bia")
        for id in (n.id, davi.id, 9999, "1"):
            with self.assertRaises(Erro, msg=id):
                self.pede(ws, t="batizar", id=id, nome="Outra")

    def test_pela_fila_de_tarefas(self):
        ws, ana, davi = self.casal()
        davi.x, davi.z = ana.x, ana.z
        self.pede(ws, t="acao", tipo="social", acao="ter_bebe", alvo=davi.id)
        for _ in range(3000):
            self.sala.v.passo(0.1)
            if self.f.barriga:
                break
        self.assertIn(ana.id, self.f.barriga)
        self.f.barriga[ana.id]["dias"] = filhos.DURA
        self.sala.passo(0.1)
        self.assertEqual([x.fase for x in self.sala.w.familia(ana)][2:3], ["bebe"])

    def test_quem_pode_ter(self):
        for bases, fase, pode in (((0, 1), "adulto", True), ((0, 0), "adulto", True), ((1, 1), "adulto", False), ((0, 1), "idoso", False)):
            self.sala = self.nova_sala(Mundo())
            _, ana, davi = self.casal(fase, bases)
            if pode:
                self.engravidar(davi, ana)
                self.assertEqual(len(self.f.barriga), 1)
            else:
                with self.assertRaises(Erro, msg=(bases, fase)):
                    self.engravidar(ana, davi)

    def test_so_casal_e_nunca_menor(self):
        ws, ana = self.entra("Ana")
        ana.ap["base"] = 0
        for n, fase, par in (("Leo", "jovem", "nenhum"), ("Duda", "adolescente", "nenhum"), ("Eva", "crianca", "filho")):
            x = self.traz(ana, n, fase, par)
            x.ap["base"] = 1
            self.sala.w.mudar_relacao(ana.id, x.id, 100)
            self.s.amor[self.s._k(ana.id, x.id)] = 100.0
            for a, b in ((ana, x), (x, ana)):
                with self.assertRaises(Erro, msg=n):
                    self.engravidar(a, b)
        self.assertEqual(self.f.barriga, {})

    def test_onde_nasce(self):
        _, ana, davi = self.casal()
        ana.andar, ana.y = 1, 3.0
        self.engravidar(ana, davi)
        for k, v, depois in (("pose", "nadar", "parado"), ("carro", (1, 0), None), ("rota", [(1, 1)], [])):
            setattr(ana, k, v)
            self.assertEqual(self.esperar(ana), [], k)   # espera um momento melhor
            setattr(ana, k, depois)
        n = self.esperar(ana, 0.1)[0]
        self.assertEqual((n.andar, n.y), (1, 3.0))
        self.assertLessEqual(abs(n.x - ana.x) + abs(n.z - ana.z), 2.0)

    def test_casa_cheia(self):
        ws, ana, davi = self.casal()
        for i in range(MAX_CASA - 3):
            self.traz(ana, f"Gente {i}")
        self.engravidar(ana, davi)
        with self.assertRaises(Erro):                    # a vaga já é do bebê
            self.pede(ws, t="adocao")
        self.esperar(ana)
        self.assertEqual(len(self.sala.w.gente(ana.casa)), MAX_CASA)

    def test_heranca(self):
        ws, ana, davi = self.casal()
        ana.ap["rosto"], ana.ap["corcabelo"], ana.tracos = 11, "#1f1917", ["criativo", "guloso"]
        davi.ap["rosto"], davi.ap["corcabelo"], davi.tracos = 22, filhos.BRANCO, ["sociavel", "maoverde"]
        s, quais, puxou = random.Random(4), set(), 0
        for _ in range(200):
            ap, jeito, veio = filhos.herdar(ana, davi, s)
            self.assertEqual(self.sala.w.conferir_aparencia(ap), ap)
            self.assertEqual((len(ap["genes"]), len(set(jeito))), (FEICOES, 2))
            self.assertTrue(set(jeito) <= set(CAT["tracos"]))
            self.assertEqual((ap["corcabelo"], veio["cabelo"]), ("#1f1917", ana.id))      # o branco é da idade
            quais |= set(ap["genes"]) & {11, 22}
            puxou += sum(g in (11, 22) for g in ap["genes"])
        self.assertEqual(quais, {11, 22})
        self.assertGreater(puxou / (200 * FEICOES), 0.8)
        filho = self.traz(ana, "Bia", "adulto")          # neto puxa os avós
        filho.ap.update(ap)
        ap2, _, _ = filhos.herdar(filho, filho, s)
        self.assertGreater(sum(a == b for a, b in zip(ap2["genes"], ap["genes"])), FEICOES // 2)

    def test_genes_errados(self):
        _, ana = self.entra("Ana")
        for g in ("x", [1] * 10, [1] * 12, [-1] * 11, [10000] * 11, ["1"] * 11, 5):
            with self.assertRaises(Erro, msg=g):
                self.sala.w.conferir_aparencia({**ana.ap, "genes": g})
        self.assertNotIn("genes", self.sala.w.conferir_aparencia(ana.ap))

    def test_adocao(self):
        ws, ana, davi = self.casal()
        self.pede(ws, t="adocao")
        lista = self.f.espera[ana.id][1]
        self.assertEqual([q["fase"] for q in lista], ["bebe", "crianca", "adolescente"])
        self.pede(ws, t="adocao")
        self.assertIs(self.f.espera[ana.id][1], lista)   # não dá para sortear de novo no mesmo dia
        antes = self.sala.w.saldo(ana)
        for errado in (-1, 3, "0", True, None):
            with self.assertRaises(Erro, msg=errado):
                self.pede(ws, t="adocao", escolha=errado)
        nome = lista[1]["nome"]
        self.pede(ws, t="adocao", escolha=1)
        n = next(m for m in self.sala.w.moradores.values() if m.nome == nome)
        self.assertEqual((n.fase, self.s.pais[n.id], self.sala.w.saldo(ana)), ("crianca", [ana.id, davi.id], antes - filhos.CUSTO))
        self.assertIn(self.r(n, davi), ("mãe", "pai"))
        with self.assertRaises(Erro):
            self.pede(ws, t="adocao", escolha=1)
        self.sala.w.lotes[ana.casa].dinheiro = 5.0
        with self.assertRaises(Erro):
            self.pede(ws, t="adocao", escolha=0)
        self.assertEqual(self.sala.w.saldo(ana), 5.0)
        with self.assertRaises(Erro):
            self.sala._pedido(n, {"t": "adocao"})

    def test_criacao_deixa_marca(self):
        ws, ana, davi = self.casal()
        for carinho in (True, False):
            x = self.traz(ana, "Bia" if carinho else "Caio", "adolescente", "filho")
            x.hab["musica"] = 3.0
            x.nec = {k: 95.0 if carinho else 5.0 for k in x.nec}
            for _ in range(60):
                self.f.viver(x, 0, 144)
            self.assertEqual(self.f.cuidado[x.id] > 0.7, carinho)
            self.pede(ws, t="aniversario", id=x.id)
            self.assertEqual((x.fase, x.hab["musica"] > 3.0), ("jovem", carinho))
            self.assertNotIn(x.id, self.f.cuidado)

    def test_licao_ensina(self):
        ws, ana, _ = self.casal()
        bia = self.traz(ana, "Bia", "crianca", "filho")
        antes, c = bia.hab["saber"], self.f.cuidado.get(bia.id, 0.6)
        self.sala.w.permite(ana, "social", "ajudar_licao", bia.id)
        self.f.fez(ana, "ajudar_licao", bia, True)
        self.assertGreater(bia.hab["saber"], antes)
        self.assertGreater(self.f.cuidado[bia.id], c)

    def test_pai_de_outro_jogador(self):
        ws, ana = self.entra("Ana")
        ws2, beto = self.entra("Beto")
        ana.ap["base"], beto.ap["base"] = 1, 0           # quem espera é de Beto
        w = self.sala.w
        w.mudar_relacao(ana.id, beto.id, 100)
        self.s.amor[self.s._k(ana.id, beto.id)] = 100.0
        self.s.par.update({ana.id: [beto.id, "namoro"], beto.id: [ana.id, "namoro"]})
        self.engravidar(ana, beto)
        n = self.esperar(beto)[0]
        self.assertEqual((n.mao, n.casa), (beto.id, beto.casa))
        self.assertIn(self.r(ana, n), ("filha", "filho"))

    def test_mae_vizinha(self):
        ws, ana = self.entra("Ana")
        ana.ap["base"] = 1
        w = self.sala.w
        lila = next(m for m in w.moradores.values() if m.nome == "Lila Sampaio")
        w.mudar_relacao(ana.id, lila.id, 100)
        self.s.amor[self.s._k(ana.id, lila.id)] = 100.0
        self.s.par.update({ana.id: [lila.id, "namoro"], lila.id: [ana.id, "namoro"]})
        self.engravidar(ana, lila)
        ana.online = False                               # o bebê espera a família voltar
        self.assertEqual(self.esperar(lila), [])
        ana.online = True
        n = self.esperar(lila, 0.1)[0]
        self.assertEqual((n.mao, n.casa, n.npc), (ana.id, ana.casa, False))

    def test_grava_e_abre(self):
        with tempfile.TemporaryDirectory() as d:
            arq = Path(d) / "mundo.json"
            self.sala = self.nova_sala(Mundo(arq))
            ws, ana, davi = self.casal()
            self.engravidar(ana, davi)
            n = self.esperar(ana)[0]
            self.engravidar(ana, davi)
            self.f.viver(ana, 0, 700)
            self.sala.w.gravar()
            f = Mundo(arq).sistemas["filhos"]
            self.assertEqual((f.gravar(), f.w.moradores[n.id].ap["genes"]), (self.f.gravar(), n.ap["genes"]))
            self.assertIn(ana.id, f.barriga)
            dados = json.loads(arq.read_text(encoding="utf-8"))
            for v in dados.values():
                if isinstance(v, dict):
                    v.pop("filhos", None)
            arq.write_text(json.dumps(dados), encoding="utf-8")
            sala = self.nova_sala(Mundo(arq))            # cidade de antes desta etapa
            self.assertEqual(painel(sala.v, sala.w.moradores[ana.id])["sis"]["filhos"]["espera"], [])


class TestFilhosNaRede(unittest.IsolatedAsyncioTestCase):
    asyncSetUp, asyncTearDown = test_jogo.TestRede.asyncSetUp, test_jogo.TestRede.asyncTearDown

    async def test_o_outro_jogador_ve(self):
        a, b, c = Cliente(), Cliente(), Cliente()
        await b.abrir(self.porta)
        b.envia(ficha("Beto"))
        beto = (await b.ate("mundo"))[1]["voce"]
        await a.abrir(self.porta)
        a.envia(ficha("Ana"))
        ana = (await a.ate("mundo"))[1]["voce"]
        f = self.sala.w.sistemas["filhos"]
        f.barriga[ana] = {"com": beto, "de": ana, "dias": filhos.DURA * filhos.SINAIS[1] - 0.0005}
        self.assertEqual((await b.ate("sis", lambda m: "barriga" in m[2]))[2]["barriga"], {str(ana): 2})
        await c.abrir(self.porta)                        # quem entra depois também vê
        c.envia(ficha("Caio"))
        self.assertEqual((await c.ate("mundo"))[1]["sis"]["filhos"]["barriga"], {str(ana): 2})
        f.barriga[ana]["dias"] = filhos.DURA
        for x in (a, b, c):
            m = (await x.ate("sis", lambda m: "nasceu" in m[2]))[2]
            self.assertEqual((m["pais"], m["de"], m["barriga"]), (["Ana", "Beto"], ana, {str(ana): 0}))


if __name__ == "__main__":
    unittest.main()
