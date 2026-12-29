import asyncio
import json
import tempfile
import unittest
from pathlib import Path

from servidor.mundo import CAT, Erro, Mundo
from servidor.vida import painel
from testes import test_familia, test_jogo
from testes.test_familia import Tomada, familiar
from testes.test_jogo import Cliente, ficha

ROMANCE = [k for k, c in CAT["sociais"].items() if c.get("romance")]


class TestLacos(unittest.TestCase):
    nova_sala, entra, pede = staticmethod(test_familia.TestFamilia.nova_sala), test_familia.TestFamilia.entra, test_familia.TestFamilia.pede

    def setUp(self):
        self.sala = self.nova_sala(Mundo())

    @property
    def s(self):
        return self.sala.w.sistemas["lacos"]

    def traz(self, m, nome, fase="jovem", parente="nenhum"):
        antes = set(self.sala.w.moradores)
        self.sala._pedido(m, {**familiar(nome), "fase": fase, "parente": parente})
        return self.sala.w.moradores[(set(self.sala.w.moradores) - antes).pop()]

    def r(self, a, b):
        return self.s.rotulo(a, b)

    def intimos(self, a, b, amor=100.0):
        w = self.sala.w
        w.mudar_relacao(a.id, b.id, 100)
        self.s.amor[self.s._k(a.id, b.id)] = amor

    def juntar(self, a, b, ate="casamento"):
        self.intimos(a, b)
        for k, e in (("pedir_namoro", "namoro"), ("pedir_casamento", "noivado"), ("casar", "casamento")):
            self.sala.w.permite(a, "social", k, b.id)
            self.s.fez(a, k, b, True)
            if e == ate:
                return

    def test_parentesco_ao_criar(self):
        ws, ana = self.entra("Ana")
        avo = self.traz(ana, "Cida", "idoso", "pai")
        bia = self.traz(ana, "Bia", "crianca", "filho")
        leo = self.traz(ana, "Leo", "jovem", "irmao")
        amigo = self.traz(ana, "Davi")
        self.assertIn(self.r(ana, avo), ("mãe", "pai"))
        self.assertIn(self.r(bia, avo), ("avó", "avô"))
        self.assertIn(self.r(avo, bia), ("neta", "neto"))
        self.assertIn(self.r(bia, leo), ("tia", "tio"))
        self.assertIn(self.r(leo, bia), ("sobrinha", "sobrinho"))
        self.assertIn(self.r(leo, avo), ("mãe", "pai"))
        self.assertIsNone(self.r(ana, amigo))
        self.assertEqual({g["id"] for g in painel(self.sala.v, ana)["sis"]["lacos"]["arvore"]}, {ana.id, avo.id, bia.id, leo.id})

    def test_irmaos_ganham_os_mesmos_pais(self):
        ws, ana = self.entra("Ana")
        leo = self.traz(ana, "Leo", "jovem", "irmao")
        self.assertIn(self.r(ana, leo), ("irmã", "irmão"))
        self.traz(ana, "Cida", "idoso", "pai")
        self.traz(ana, "Rui", "idoso", "pai")
        self.assertEqual(self.s.pais[ana.id], self.s.pais[leo.id])
        self.assertTrue(all(p > 0 for p in self.s.pais[leo.id]))
        with self.assertRaises(Erro):
            self.traz(ana, "Zeca", "idoso", "pai")

    def test_parentesco_impossivel_nao_cria_ninguem(self):
        ws, ana = self.entra("Ana")
        antes = set(self.sala.w.moradores)
        for fase, tipo in (("idoso", "filho"), ("jovem", "filho"), ("crianca", "pai"), ("jovem", "pai"), ("adolescente", "par"),
                           ("bebe", "par"), ("jovem", "tio"), ("jovem", 3), ("jovem", None)):
            with self.assertRaises(Erro, msg=(fase, tipo)):
                self.traz(ana, "Xis", fase, tipo)
        self.assertEqual(set(self.sala.w.moradores), antes)
        self.assertEqual((self.s.pais, self.s.par), ({}, {}))

    def test_filho_do_casal(self):
        ws, ana = self.entra("Ana")
        davi = self.traz(ana, "Davi", "adulto", "par")
        bia = self.traz(ana, "Bia", "bebe", "filho")
        self.assertEqual(set(self.s.pais[bia.id]), {ana.id, davi.id})
        with self.assertRaises(Erro):
            self.traz(ana, "Outro", "adulto", "par")

    def test_romance_nunca_com_menor_nem_parente(self):
        ws, ana = self.entra("Ana")
        w = self.sala.w
        menores = [self.traz(ana, n, f) for n, f in (("Bia", "bebe"), ("Caio", "crianca"), ("Duda", "adolescente"))]
        filho = self.traz(ana, "Eva", "bebe", "filho")
        filho.fase = "adulto"
        parentes = [filho, self.traz(ana, "Cida", "idoso", "pai"), self.traz(ana, "Leo", "jovem", "irmao")]
        self.assertGreaterEqual(len(ROMANCE), 7)
        for x in menores + parentes:
            self.intimos(ana, x)
            for k in ROMANCE:
                for a, b in ((ana, x), (x, ana)):
                    with self.assertRaises(Erro, msg=(k, x.nome)):
                        w.permite(a, "social", k, b.id)
                    with self.assertRaises(Erro, msg=(k, x.nome)):
                        self.s.fez(a, k, b, True)
        for a, b in ((menores[1], menores[2]), (filho, parentes[1]), (filho, parentes[2])):
            self.intimos(a, b)
            with self.assertRaises(Erro):
                w.permite(a, "social", "paquerar", b.id)
        self.assertEqual(self.s.par, {})

    def test_enteado_e_padrasto_nao(self):
        ws, ana = self.entra("Ana")
        bia = self.traz(ana, "Bia", "crianca", "filho")
        bia.fase = "adulto"
        davi = self.traz(ana, "Davi", "adulto", "par")
        self.assertIn(self.r(bia, davi), ("madrasta", "padrasto"))
        for _ in range(2):                               # casados e depois separados
            self.intimos(bia, davi)
            with self.assertRaises(Erro):
                self.sala.w.permite(bia, "social", "paquerar", davi.id)
            if davi.id in self.s.par:
                self.s.fez(ana, "separar", davi, True)

    def test_do_namoro_a_separacao(self):
        ws, ana = self.entra("Ana")
        davi, eli = self.traz(ana, "Davi"), self.traz(ana, "Eli")
        w = self.sala.w
        w.mudar_relacao(ana.id, davi.id, 100)
        w.permite(ana, "social", "paquerar", davi.id)
        for k in ("beijar", "pedir_namoro", "pedir_casamento", "casar", "separar"):
            with self.assertRaises(Erro, msg=k):
                w.permite(ana, "social", k, davi.id)
        self.s.fez(ana, "paquerar", davi, False)
        self.assertEqual(self.s.amor, {})
        self.juntar(ana, davi)
        self.assertIn(self.r(ana, davi), ("esposa", "marido"))
        self.intimos(ana, eli)
        for a, b in ((ana, eli), (eli, ana), (eli, davi)):
            with self.assertRaises(Erro):
                w.permite(a, "social", "paquerar", b.id)
        self.s.fez(davi, "separar", ana, True)
        self.assertEqual((self.s.par, self.r(ana, davi)), ({}, "ex"))
        self.assertLessEqual(self.s.amor[self.s._k(ana.id, davi.id)], 10)
        w.permite(ana, "social", "paquerar", eli.id)

    def test_pela_fila_de_tarefas(self):
        ws, ana = self.entra("Ana")
        davi = self.traz(ana, "Davi")
        self.intimos(ana, davi, 60.0)
        davi.x, davi.z = ana.x, ana.z
        self.pede(ws, t="acao", tipo="social", acao="pedir_namoro", alvo=davi.id)
        for _ in range(3000):
            self.sala.v.passo(0.1)
            if self.s.par:
                break
        self.assertEqual(self.s.par, {ana.id: [davi.id, "namoro"], davi.id: [ana.id, "namoro"]})

    def test_outro_jogador_precisa_aceitar(self):
        ws, ana = self.entra("Ana")
        ws2, beto = self.entra("Beto")
        for aceita in (False, True):
            self.intimos(ana, beto, 60.0)
            beto.x, beto.z = ana.x + 1, ana.z
            self.pede(ws, t="acao", tipo="social", acao="pedir_namoro", alvo=beto.id)
            for _ in range(400):
                self.sala.passo(0.1)
                if self.sala.v.convites:
                    break
            self.assertIn(beto.id, self.sala.v.convites)
            self.assertEqual(self.s.par, {})
            self.pede(ws2, t="resposta", sim=aceita)
            for _ in range(400):
                self.sala.passo(0.1)
            self.assertEqual(bool(self.s.par), aceita)

    def test_definir_em_familia_antiga(self):
        ws, ana, leo, davi = self.entra("Ana", "Leo", "Davi")
        ws2, beto = self.entra("Beto")
        self.pede(ws, t="parentesco", id=leo.id, parente="irmao")
        for id, tipo in ((leo.id, "par"), (beto.id, "irmao"), (ana.id, "irmao"), (davi.id, "nenhum"), (davi.id, "x"), ("1", "irmao"), (None, None)):
            with self.assertRaises(Erro, msg=(id, tipo)):
                self.pede(ws, t="parentesco", id=id, parente=tipo)
        self.juntar(leo, davi, "namoro")
        with self.assertRaises(Erro):                    # deixaria o casal parente
            self.pede(ws, t="parentesco", id=davi.id, parente="irmao")
        self.assertNotIn(davi.id, self.s.pais)

    def test_grava_e_abre(self):
        with tempfile.TemporaryDirectory() as d:
            arq = Path(d) / "mundo.json"
            self.sala = self.nova_sala(Mundo(arq))
            ws, ana = self.entra("Ana")
            leo = self.traz(ana, "Leo", "jovem", "irmao")
            davi = self.traz(ana, "Davi", "adulto", "par")
            self.sala.w.gravar()
            s = Mundo(arq).sistemas["lacos"]
            self.assertEqual((s.pais, s.par, s.amor), (self.s.pais, self.s.par, self.s.amor))
            self.assertTrue(s.parentes(ana.id, leo.id))
            dados = json.loads(arq.read_text(encoding="utf-8"))
            for v in dados.values():
                if isinstance(v, dict):
                    v.pop("lacos", None)
            arq.write_text(json.dumps(dados), encoding="utf-8")
            w = Mundo(arq)                               # cidade de antes desta etapa
            self.assertEqual((w.sistemas["lacos"].par, len(w.familia(w.moradores[ana.id]))), ({}, 3))

    def test_sair_de_casa(self):
        ws, ana, _ = self.entra("Ana", "Leo")
        ws2, beto = self.entra("Beto")
        with self.assertRaises(Erro):
            self.pede(ws2, t="sair_de_casa")
        self.sala.v._mudar_casa(ana, beto)
        w = self.sala.w
        casa, total = w.lotes[ana.casa], sum(l.dinheiro for l in w.lotes.values())
        antes = casa.dinheiro
        self.pede(ws2, t="sair_de_casa")
        self.assertNotEqual(beto.casa, ana.casa)
        self.assertAlmostEqual(w.lotes[beto.casa].dinheiro, antes / 3)
        self.assertAlmostEqual(sum(l.dinheiro for l in w.lotes.values()), total)


class TestLacosNaRede(unittest.IsolatedAsyncioTestCase):
    asyncSetUp, asyncTearDown = test_jogo.TestRede.asyncSetUp, test_jogo.TestRede.asyncTearDown

    async def test_todos_sabem_do_casamento(self):
        a, b = Cliente(), Cliente()
        await b.abrir(self.porta)
        b.envia(ficha("Beto"))
        beto = (await b.ate("mundo"))[1]["voce"]
        await a.abrir(self.porta)
        a.envia(ficha("Ana"))
        ana = (await a.ate("mundo"))[1]["voce"]
        s, w = self.sala.w.sistemas["lacos"], self.sala.w
        k = s._k(ana, beto)
        s.par.update({ana: [beto, "noivado"], beto: [ana, "noivado"]})
        s.amor[k] = 90.0
        w.mudar_relacao(ana, beto, 90)
        x, y = w.moradores[ana], w.moradores[beto]
        y.x, y.z = x.x + 1, x.z
        a.envia({"t": "acao", "tipo": "social", "acao": "casar", "alvo": beto})
        self.assertEqual((await b.ate("convite", lambda m: m[1]))[1]["nome"], "Casar")
        b.envia({"t": "resposta", "sim": True})
        while not x.fila or x.fila[0].fase != "fazendo":
            await asyncio.sleep(0.05)
        x.fila[0].resta = 0.1                            # não espera a cerimônia inteira
        for c in (a, b):
            self.assertEqual((await c.ate("sis", lambda m: "casou" in m[2]))[2]["casou"], [ana, beto])


if __name__ == "__main__":
    unittest.main()
