import json
import random
import tempfile
import unittest
from pathlib import Path

from servidor.mundo import Erro, Mundo
from servidor.sala import Sala
from servidor.sistemas.familia import MAX_CASA
from servidor.vida import Vida, painel
from testes import test_jogo
from testes.test_jogo import Cliente, ficha


class Tomada:
    """Uma conexão de mentira que guarda o que recebeu."""
    def __init__(self):
        self.msgs, self.fechada = [], False

    def enviar(self, t):
        self.msgs.append(json.loads(t))

    def fechar(self):
        self.fechada = True

    def de(self, tipo):
        return [m for m in self.msgs if m[0] == tipo]


def familiar(nome):
    return {**ficha(nome), "t": "familiar"}


class TestFamilia(unittest.TestCase):
    def setUp(self):
        self.sala = self.nova_sala(Mundo())

    @staticmethod
    def nova_sala(w):
        return Sala(w, Vida(w, random.Random(2)))

    def entra(self, nome, *parentes):
        ws = Tomada()
        m = self.sala._entrar(ws, ficha(nome))
        for p in parentes:
            self.sala._pedido(m, familiar(p))
        return (ws, *self.sala.w.familia(m))

    def pede(self, ws, **p):
        """Como a conexão faz: o pedido vale para quem o jogador controla agora."""
        id = next(i for i, x in self.sala.con.items() if x is ws)
        self.sala._pedido(self.sala.w.moradores[id], p)

    def test_traz_e_troca(self):
        ws, ana, leo = self.entra("Ana", "Leo")
        self.assertEqual((leo.casa, leo.dono, leo.online, leo.solto, leo.chave), (ana.casa, ana.id, True, True, None))
        self.assertGreater(self.sala.w.relacao(ana.id, leo.id), 40)
        self.pede(ws, t="controlar", id=leo.id)
        self.assertEqual(ws.de("controle")[0][1], leo.id)
        self.assertTrue(ana.solto and not leo.solto)
        self.pede(ws, t="autonomia", v=False)
        self.assertEqual((ana.autonomia, leo.autonomia), (True, False))
        self.pede(ws, t="controlar", id=ana.id)
        self.assertEqual([x["nome"] for x in painel(self.sala.v, ana)["sis"]["familia"]["gente"]], ["Ana", "Leo"])

    def test_so_controla_a_propria_familia(self):
        ws, ana, leo = self.entra("Ana", "Leo")
        _, bia, rui = self.entra("Bia", "Rui")
        vizinho = next(m for m in self.sala.w.moradores.values() if m.npc)
        for id in (bia.id, rui.id, vizinho.id, 9999, None, "x", [], True):
            with self.assertRaises(Erro):
                self.pede(ws, t="controlar", id=id)
        self.assertIs(self.sala.con[ana.id], ws)

    def test_limite_e_criacao_invalida(self):
        ws, ana, *_ = self.entra("Ana", *(f"Parente {c}" for c in "abcdefg"))
        self.assertEqual(len(self.sala.w.gente(ana.casa)), MAX_CASA)
        with self.assertRaises(Erro):
            self.pede(ws, **familiar("Demais"))
        ws, bia = self.entra("Bia")
        n = len(self.sala.w.moradores)
        for p in ({"nome": "Ana"}, {"ap": {}}, {"tracos": ["criativo"]}):
            with self.assertRaises(Erro):
                self.pede(ws, **{**familiar("Rui"), **p})
        self.assertEqual(len(self.sala.w.moradores), n)

    def test_quem_fica_vive_sozinho(self):
        ws, ana, leo = self.entra("Ana", "Leo")
        ana.autonomia = False
        dinheiro = self.sala.w.saldo(ana)
        fez = set()
        for _ in range(1500):
            self.sala.passo(0.2)
            fez |= {t.acao for t in leo.fila}
            self.assertFalse(ana.fila)
        self.assertGreater(len(fez), 1)
        self.assertGreaterEqual(self.sala.w.saldo(ana), dinheiro)

    def test_recados_levam_o_nome(self):
        ws, ana, leo = self.entra("Ana", "Leo")
        self.sala.v.avisar(leo, "Promoção!")
        self.sala.v.avisar(ana, "Oi.")
        self.sala.passo(0.01)
        self.assertEqual(ws.de("aviso"), [["aviso", "Leo: Promoção!"], ["aviso", "Oi."]])

    def _abraco(self, a, b):
        w = self.sala.w
        w.mudar_relacao(a.id, b.id, 100)
        a.x, a.z, b.x, b.z = 42.5, 27.5, 43.5, 27.5
        a.autonomia = b.autonomia = False
        self.sala.v.pedir(a, "social", "abracar", b.id)
        for _ in range(3):
            self.sala.passo(0.05)

    def test_contato_de_outro_jogador_pede_licenca(self):
        ws, ana, leo = self.entra("Ana", "Leo")
        ws2, bia = self.entra("Bia")
        self._abraco(bia, leo)
        self.assertEqual(ws.de("convite")[-1][1]["para"], "Leo")
        self.assertEqual(bia.fila[0].fase, "esperando")
        self.pede(ws, t="resposta", sim=True)
        self.assertEqual(bia.fila[0].fase, "fazendo")

    def test_na_mesma_familia_nao_pede_licenca(self):
        ws, ana, leo = self.entra("Ana", "Leo")
        self._abraco(ana, leo)
        self.assertEqual((ana.fila[0].fase, ws.de("convite")), ("fazendo", []))

    def test_a_familia_se_muda_junta(self):
        _, ana, leo = self.entra("Ana", "Leo")
        ws, bia, rui = self.entra("Bia", "Rui")
        w = self.sala.w
        velha = w.lotes[bia.casa]
        soma = w.saldo(ana) + w.saldo(bia)
        with self.assertRaises(Erro):
            self.sala.v._mudar_casa(ana, rui)
        self.sala.v._mudar_casa(ana, bia)
        self.assertEqual({x.casa for x in (ana, leo, bia, rui)}, {ana.casa})
        self.assertEqual((w.saldo(ana), velha.nome), (soma, "Casa vaga"))

    def test_sai_e_volta_toda_a_familia(self):
        ws, ana, leo = self.entra("Ana", "Leo")
        self.pede(ws, t="controlar", id=leo.id)
        ficha_ = next(m for m in ws.msgs if m[0] == "mundo")[1]["token"]
        outra = Tomada()
        self.sala._entrar(outra, {"t": "entrar", "token": ficha_})       # entrou por outra janela
        self.assertTrue(ws.fechada)
        self.assertEqual((self.sala.con, self.sala.controle[ana.id]), ({ana.id: outra}, ana.id))
        self.assertTrue(ana.online and leo.online and leo.solto)

    def test_nao_larga_o_carro_andando(self):
        ws, ana, leo = self.entra("Ana", "Leo")
        w = self.sala.w
        w.lotes[ana.casa].dinheiro = 9000.0
        self.pede(ws, t="carro", op="comprar", modelo="cabrita", cor=1)
        c = w.garagem(ana.casa)[0]
        self.sala.v._entrar(ana, c)
        c.vel = 5.0
        with self.assertRaises(Erro):
            self.pede(ws, t="controlar", id=leo.id)
        c.vel = 0.0
        self.pede(ws, t="controlar", id=leo.id)
        self.sala.passo(0.1)
        self.assertIsNone(ana.carro)                     # quem ficou no volante, parado, desce

    def test_grava_e_abre(self):
        with tempfile.TemporaryDirectory() as d:
            arq = Path(d) / "m.json"
            self.sala = self.nova_sala(Mundo(arq))
            _, ana, leo = self.entra("Ana", "Leo")
            self.sala.w.gravar()
            w = Mundo(arq)
            self.assertEqual([x.nome for x in w.familia(w.moradores[ana.id])], ["Ana", "Leo"])
            self.assertFalse(w.moradores[leo.id].online)



class TestFamiliaNaRede(unittest.IsolatedAsyncioTestCase):
    asyncSetUp, asyncTearDown = test_jogo.TestRede.asyncSetUp, test_jogo.TestRede.asyncTearDown

    async def test_cai_controlando_um_parente(self):
        a, b = Cliente(), Cliente()
        await b.abrir(self.porta)
        b.envia(ficha("Bia"))
        await b.ate("mundo")
        await a.abrir(self.porta)
        a.envia(ficha("Ana"))
        ana = (await a.ate("mundo"))[1]["voce"]
        a.envia(familiar("Leo"))
        leo = (await a.ate("sis"))[2]["novo"]
        a.envia({"t": "controlar", "id": leo})
        self.assertEqual((await a.ate("controle"))[1], leo)
        a.envia({"t": "chat", "texto": "oi"})
        self.assertEqual((await b.ate("chat"))[1:], [leo, "Leo", "oi"])
        a.w.close()
        self.assertEqual({(await b.ate("saiu"))[1], (await b.ate("saiu"))[1]}, {ana, leo})
        self.assertFalse(self.sala.w.moradores[leo].online)


if __name__ == "__main__":
    unittest.main()
