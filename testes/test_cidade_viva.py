"""Carros, carreiras e a passagem da cidade antiga para a nova."""
import json
import math
import random
import shutil
import tempfile
from pathlib import Path

from servidor.carreira import cargo
from servidor.mundo import CAT, Erro, Mundo, contorno
from servidor.transito import trajeto
from testes.test_jogo import Base, Cliente, TestRede, ficha

V1 = Path(__file__).parent / "mundo_v1.json"
TOKEN = "ucighMJi_cWXMpc5U2YHURjuquz1YZNs"


class TestMigracao(Base):
    def test_cidade_antiga_continua(self):
        with tempfile.TemporaryDirectory() as d:
            arq = Path(d) / "mundo.json"
            shutil.copy(V1, arq)
            w = Mundo(arq)
            m = w.por_token(TOKEN)
            self.assertEqual((m.nome, w.saldo(m)), ("Ana", 570))
            l = w.lotes[m.casa]
            self.assertEqual((l.x, l.z), (12, 8))
            vaso = next(o for o in w.objetos.values() if o.lote == l.id and o.tipo == "vaso")
            self.assertEqual((vaso.x, vaso.z), (12, 9))
            self.assertTrue(w.livre(*m.quadrado()))
            self.assertTrue((Path(d) / "mundo.v1.json").exists())
            self.assertEqual(len(w.lotes), 32)
            self.assertTrue(all(x.trab for x in w.moradores.values() if x.npc))
            w.gravar()
            w2 = Mundo(arq)
            self.assertEqual(len(w2.objetos), len(w.objetos))
            self.assertEqual(len(w2.carros), 2)
            nova = Mundo()
            self.assertEqual({(l.x, l.z, l.lugar) for l in nova.lotes.values()}, {(l.x, l.z, l.lugar) for l in w.lotes.values()})


class TestCarros(Base):
    def motorista(self, nome="Ana"):
        m = self.novo(nome)
        self.w.lotes[m.casa].dinheiro = 9000
        self.v.loja(m, {"op": "comprar", "modelo": "joaninha", "cor": 1})
        return m, self.w.garagem(m.casa)[0]

    def test_vagas_e_ruas_livres(self):
        for l in self.w.lotes.values():
            for x, z, rot in self.w.vagas(l):
                for f in CAT["carros"].values():
                    for a, b in contorno(f["forma"], x, z, rot):
                        self.assertTrue(self.w.carro_passa(math.floor(a), math.floor(b)), (l.nome, l.id, x, z, a, b))

    def test_trajetos_ficam_na_rua(self):
        w = self.w
        vagas = [v for l in w.lotes.values() for v in w.vagas(l)[:1]]
        r = random.Random(3)
        for _ in range(150):
            a, b = r.sample(vagas, 2)
            p = trajeto(*a, b, 10)
            self.assertLess(math.dist(p[-1][:2], b[:2]), 0.1)
            for q, s in zip(p, p[1:]):
                self.assertLess(math.dist(q[:2], s[:2]), 1.2)
                self.assertTrue(w.carro_passa(int(s[0]), int(s[1])), (a, b, s))

    def test_comprar_dirigir_e_estacionar(self):
        m, c = self.motorista()
        self.assertEqual(self.w.saldo(m), 9000 - 1400)
        self.v.pedir(m, "entrar", alvo=c.id)
        self.assertTrue(self.rodar(60, lambda: m.carro))
        self.assertTrue(self.v.dirigindo(m))
        x, z = c.x, c.z
        s = 1 if c.rot == math.pi else -1
        for i in range(10):                    # sai de ré da vaga
            self.v.passo(0.2)
            z += 0.6 * s
            self.v.volante(m, {"x": x, "z": z, "rot": c.rot, "v": -3})
        self.assertAlmostEqual(c.z, z)
        self.assertAlmostEqual(m.x, c.x, delta=1)
        r = c.rot
        for v in (0.55, -0.55) * 20:               # rajadas de mensagens no mesmo instante não são trapaça
            self.v.volante(m, {"x": x, "z": z + v * s, "rot": r, "v": 5})
            self.v.passo(0.2)
        self.v.volante(m, {"x": x, "z": z, "rot": r, "v": 0})
        self.assertFalse([e for e in self.v.eventos if e[1][0] == "carro_volta"])
        andou = 0
        for i in range(200):                       # mas correr mais que o carro é
            self.v.volante(m, {"x": x, "z": z + 0.5 * (i % 2), "rot": r, "v": 5})
            andou += 1
            if any(e[1][0] == "carro_volta" for e in self.v.eventos):
                break
        self.assertLess(andou, 60)
        x, z = c.x, c.z
        self.v.eventos.clear()
        self.v.volante(m, {"x": x + 40, "z": z, "rot": 0, "v": 5})     # teletransporte
        self.assertAlmostEqual(c.x, x)
        self.assertEqual(self.v.eventos[-1][1][0], "carro_volta")
        for lixo in ({"x": "a"}, {"x": float("nan"), "z": 1, "rot": 0, "v": 0}, {"x": 1e99, "z": 1, "rot": 0, "v": 0}):
            with self.assertRaises(Erro):
                self.v.volante(m, lixo)
        self.rodar(2)
        self.v.sair_do_carro(m)
        self.assertIsNone(m.carro)
        self.assertTrue(self.w.livre(*m.quadrado()))

    def test_viagem_longa_vai_de_carro(self):
        m, c = self.motorista()
        radio = next(l for l in self.w.lotes.values() if l.lugar == "radio")
        mesa = next(o for o in self.w.objetos.values() if o.tipo == "mesa_som")
        self.v.pedir(m, "obj", "alo_radio", mesa.id)
        self.assertTrue(self.rodar(60, lambda: m.carro))
        self.assertTrue(self.rodar(60, lambda: not m.carro))
        self.assertLess(math.dist((c.x, c.z), (radio.x + 7, radio.z + 8)), 16)
        self.assertTrue(self.rodar(60, lambda: not m.fila))
        self.assertGreater(m.hab["prosa"], 0)
        self.assertLess(c.tanque, 100)

    def test_carona_e_permissao(self):
        a, c = self.motorista()
        b = self.novo("Bia")
        self.v.pedir(b, "entrar", alvo=c.id)
        self.rodar(90, lambda: not b.fila)
        self.assertIsNone(b.carro)
        self.v._entrar(a, c)
        b.x, b.z = a.x, a.z
        with self.assertRaises(Erro):
            self.v._entrar(b, c)
        self.w.mudar_relacao(a.id, b.id, 30)
        self.v._entrar(b, c)
        self.assertEqual(b.carro, (c.id, 1))
        self.v.sair(a)
        self.assertIsNone(b.carro)
        with self.assertRaises(Erro):
            self.v.loja(b, {"op": "vender", "id": c.id})

    def test_limites_da_loja(self):
        m, c = self.motorista()
        self.v.loja(m, {"op": "comprar", "modelo": "teimosa", "cor": 0})
        for p in ({"op": "comprar", "modelo": "teimosa"}, {"op": "comprar", "modelo": []}, {"op": "pintar", "id": c.id, "cor": 99},
                  {"op": "abastecer", "id": c.id}, {"op": "vender", "id": 1e9}, {"op": {}}):
            with self.assertRaises(Erro, msg=p):
                self.v.loja(m, p)
        a, b = self.w.garagem(m.casa)
        self.assertGreater(math.dist((a.x, a.z), (b.x, b.z)), 3.5)


class TestCarreiras(Base):
    def test_turno_paga_e_reconhece(self):
        m = self.novo("Ana")
        self.v.emprego(m, {"op": "entrar", "carreira": "cozinha"})
        m.autonomia = True
        antes = self.w.saldo(m)
        self.assertTrue(self.rodar(120, lambda: m.pose == "usar" or m.trab["min"] > 0))
        self.assertTrue(self.rodar(500, lambda: not m.fila))
        self.assertGreater(self.w.saldo(m), antes + 100)
        self.assertGreater(m.trab["p"], 30)
        self.assertGreater(self.w.minuto % 1440, 15 * 60)

    def test_promocao_ramo_e_falta(self):
        m = self.novo("Ana")
        self.v.emprego(m, {"op": "entrar", "carreira": "voz"})
        self.v._reconhecer(m, 100)
        self.assertEqual(m.trab["n"], 0)           # ainda falta habilidade
        m.hab["prosa"] = 9.5
        for _ in range(4):
            self.v._reconhecer(m, 100)
        self.assertEqual(m.trab["n"], 3)
        with self.assertRaises(Erro):
            self.v.emprego(m, {"op": "ramo", "v": "doces"})
        self.v.emprego(m, {"op": "ramo", "v": "noticia"})
        self.assertEqual((m.trab["n"], cargo(m)["nome"]), (4, "Pé na rua"))
        for _ in range(5):
            self.v._reconhecer(m, 100)
        self.assertEqual(m.trab["n"], 6)
        for _ in range(9):
            self.v._reconhecer(m, -60)
        self.assertEqual(m.trab["r"], None)
        self.v.emprego(m, {"op": "sair"})
        self.v.emprego(m, {"op": "entrar", "carreira": "voz"})

    def test_faltar_perde_reconhecimento(self):
        m = self.novo("Ana")
        self.v.emprego(m, {"op": "entrar", "carreira": "cozinha"})
        self.v.emprego(m, {"op": "auto", "v": False})
        self.rodar(480)
        self.assertEqual(m.trab["p"], 10)

    def test_dados(self):
        lugares = {l.lugar: l.id for l in self.w.lotes.values()}
        for k, c in CAT["carreiras"].items():
            self.assertTrue([o for o in self.w.objetos.values() if o.lote == lugares[c["lugar"]] and o.tipo in c["posto"]], k)
            self.assertEqual((len(c["niveis"]), [len(r["niveis"]) for r in c["ramos"].values()]), (4, [3, 3]))
            for a in c["missoes"]:
                self.assertTrue(a in CAT["acoes"] or a in CAT["sociais"], a)

    def test_cidade_inteira_vive_cinco_dias(self):
        for m in self.w.moradores.values():
            m.online = True
        rodou = 0
        for _ in range(5 * 1440 * 5):
            self.v.passo(0.2)
            rodou += any(c.vel for c in self.w.carros.values())
            self.v.eventos.clear()
        self.assertGreater(rodou, 100)
        for m in self.w.moradores.values():
            self.assertGreater(min(m.nec.values()), 3, (m.nome, m.nec))
        self.assertGreaterEqual(sum(m.trab["p"] > 40 or m.trab["n"] > 0 for m in self.w.moradores.values()), 5)
        json.dumps([m.trab for m in self.w.moradores.values()])


class TestCarroNaRede(TestRede):
    test_dois_jogadores_se_veem = test_lixo_nao_derruba = test_outra_origem_e_arquivos_fora_da_pasta = None

    async def test_amigo_ve_o_carro_andar(self):
        a, b = Cliente(), Cliente()
        await a.abrir(self.porta)
        a.envia(ficha("Ana"))
        ma = (await a.ate("mundo"))[1]
        await b.abrir(self.porta)
        b.envia(ficha("Bia"))
        await b.ate("mundo")
        w, v = self.sala.w, self.sala.v
        m = w.moradores[ma["voce"]]
        w.lotes[m.casa].dinheiro = 5000
        a.envia({"t": "carro", "op": "comprar", "modelo": "cabrita", "cor": 2})
        c = (await b.ate("carro"))[1]
        self.assertEqual((c["modelo"], c["lote"]), ("cabrita", m.casa))
        v._entrar(m, w.carros[c["id"]])
        await a.ate("eu", lambda d: d[1]["carro"] == [c["id"], 0])
        z = c["z"] + (0.8 if c["rot"] > 1 else -0.8)
        a.envia({"t": "volante", "x": c["x"], "z": z, "rot": c["rot"], "v": -2})
        await b.ate("t", lambda d: any(p[0] == c["id"] and abs(p[2] - z) < 0.02 for p in d[3]))
        a.envia({"t": "buzina"})
        self.assertEqual((await b.ate("buzina"))[1], c["id"])
        for lixo in ({"t": "volante"}, {"t": "carro", "op": "vender", "id": []}, {"t": "entrar_carro", "id": {}},
                     {"t": "emprego", "op": "entrar", "carreira": {}}, {"t": "emprego", "op": "ritmo", "v": 3}):
            a.envia(lixo)
        a.envia({"t": "chat", "texto": "vivo"})
        await b.ate("chat")
        a.w.close()                                # caiu a conexão: o carro volta para casa
        await b.ate("saiu")
        await b.ate("t", lambda d: any(p[0] == c["id"] and abs(p[2] - c["z"]) < 0.1 for p in d[3]))


del Base, TestRede
