import asyncio
import base64
import json
import os
import random
import tempfile
import unittest
from pathlib import Path

from servidor.mundo import CAT, Erro, Mundo, PAREDE
from servidor.sala import Sala
from servidor.vida import Vida
from servidor.web import atender

AP = {"cabelo": 1, "corpo": 1, "roupa": 0, "pele": "#aa7755", "corcabelo": "#222222", "corroupa": "#cc5544",
      "corbaixo": "#334455"}


def ficha(nome):
    return {"t": "criar", "nome": nome, "ap": AP, "tracos": ["guloso", "criativo"]}


class Aparencia(unittest.TestCase):
    def test_rosto_e_opcional_e_conferido(self):
        self.assertNotIn("rosto", Mundo.conferir_aparencia(AP))          # cidades antigas continuam como estavam
        self.assertEqual(Mundo.conferir_aparencia({**AP, "rosto": 4321})["rosto"], 4321)
        for ruim in (-1, 10000, "7", 1.5, True):
            with self.assertRaises(Erro):
                Mundo.conferir_aparencia({**AP, "rosto": ruim})


class Base(unittest.TestCase):
    def setUp(self):
        self.w = Mundo()
        self.v = Vida(self.w, random.Random(1))
        for m in self.w.moradores.values():
            m.online = False                 # só os personagens do teste agem

    def novo(self, nome):
        m, tk = self.w.criar_morador(ficha(nome))
        m.online, m.autonomia, m.token = True, False, tk
        return m

    def rodar(self, seg, ate=None):
        for _ in range(int(seg * 5)):
            self.v.passo(0.2)
            if ate and ate():
                return True
        return ate is None

    def objeto(self, m, tipo):
        return next(o for o in self.w.objetos.values() if o.lote == m.casa and o.tipo == tipo)


class TestCidade(Base):
    def test_fundacao_sem_sobreposicao(self):
        vistos = {}
        for o in self.w.objetos.values():
            if o.cat.get("passa"):
                continue
            for q in o.quadrados():
                self.assertNotIn(q, vistos, f"{o.tipo} sobre {vistos.get(q)}")
                vistos[q] = o.tipo

    def test_todo_objeto_util_e_alcancavel_da_rua(self):
        for o in self.w.objetos.values():
            if o.cat["acoes"]:
                frente, lados = self.w.quadrados_uso(o)
                self.assertTrue(self.w.rota((42, 27), frente | lados), f"{o.tipo} em {o.x},{o.z} lote {o.lote}")

    def test_parede_bloqueia_e_porta_deixa_passar(self):
        m = self.novo("Ana")
        l = self.w.lotes[m.casa]
        for a, v in l.paredes.items():
            if v[0] == 2:
                v[0] = PAREDE
        self.w.refazer()
        self.assertIsNone(self.w.rota((42, 27), self.w.quadrados_uso(self.objeto(m, "geladeira"))[0]))


class TestVida(Base):
    def test_lanche_mata_fome_e_custa(self):
        m = self.novo("Ana")
        m.nec["fome"] = 30
        antes = self.w.saldo(m)
        self.v.pedir(m, "obj", "lanche", self.objeto(m, "geladeira").id)
        self.assertTrue(self.rodar(60, lambda: not m.fila))
        self.assertGreater(m.nec["fome"], 55)
        self.assertEqual(self.w.saldo(m), antes - 3)

    def test_dormir_ocupa_cama_e_devolve_ao_chao(self):
        m = self.novo("Ana")
        m.nec["energia"] = 60
        cama = self.objeto(m, "cama")
        self.v.pedir(m, "obj", "dormir", cama.id)
        self.assertTrue(self.rodar(40, lambda: m.pose == "deitar"))
        self.assertEqual(cama.uso, {0: m.id})
        self.assertTrue(self.rodar(200, lambda: not m.fila))
        self.assertEqual(cama.uso, {})
        self.assertTrue(self.w.livre(*m.quadrado()))
        self.assertEqual(m.y, 0)

    def test_horta_cresce_e_vende(self):
        m = self.novo("Ana")
        c = self.objeto(m, "canteiro")
        with self.assertRaises(Erro):
            self.v.pedir(m, "obj", "colher", c.id)
        self.v.pedir(m, "obj", "plantar", c.id)
        self.rodar(60, lambda: c.est["f"] == "plantado")
        self.v.pedir(m, "obj", "regar", c.id)
        self.assertTrue(self.rodar(400, lambda: c.est["f"] == "maduro"))
        antes = self.w.saldo(m)
        self.v.pedir(m, "obj", "colher", c.id)
        self.assertTrue(self.rodar(60, lambda: not m.fila))
        self.assertGreater(self.w.saldo(m), antes)

    def test_conversa_aproxima(self):
        a, b = self.novo("Ana"), self.novo("Bia")
        self.v.pedir(a, "social", "conversar", b.id)
        self.assertTrue(self.rodar(120, lambda: not a.fila))
        self.assertGreater(self.w.relacao(a.id, b.id), 0)

    def test_abraco_precisa_de_consentimento(self):
        a, b = self.novo("Ana"), self.novo("Bia")
        self.w.mudar_relacao(a.id, b.id, 50)
        self.v.pedir(a, "social", "abracar", b.id)
        self.assertTrue(self.rodar(120, lambda: b.id in self.v.convites))
        self.assertEqual(self.w.relacao(a.id, b.id), 50)
        self.v.responder(b, False)
        self.assertEqual((a.fila, self.w.relacao(a.id, b.id)), ([], 50))
        self.v.pedir(a, "social", "abracar", b.id)
        self.rodar(30, lambda: b.id in self.v.convites)
        self.v.responder(b, True)
        self.assertTrue(self.rodar(30, lambda: not a.fila))
        self.assertGreater(self.w.relacao(a.id, b.id), 50)

    def test_morar_junto(self):
        a, b = self.novo("Ana"), self.novo("Bia")
        velha = b.casa
        self.w.mudar_relacao(a.id, b.id, 50)
        self.v.pedir(a, "social", "convidar_morar", b.id)
        self.rodar(120, lambda: b.id in self.v.convites)
        self.v.responder(b, True)
        self.rodar(30, lambda: not a.fila)
        self.assertEqual(b.casa, a.casa)
        self.assertEqual(self.w.saldo(a), 1200)
        self.assertEqual(self.w.gente(velha), [])

    def test_vizinhos_vivem_sozinhos_por_dois_dias(self):
        for m in self.w.moradores.values():
            m.online = True
        self.rodar(2880)
        for m in self.w.moradores.values():
            self.assertGreater(m.nec["fome"], 5, m.nome)
            self.assertGreater(m.nec["energia"], 5, m.nome)
        self.assertTrue(self.w.rel)


class TestConstrucao(Base):
    def test_comprar_mover_vender(self):
        m = self.novo("Ana")
        l = self.w.lotes[m.casa]
        base = {"x": l.x, "z": l.z + (1 if l.norte else 14), "rot": 0}
        self.w.construir(m, {"op": "comprar", "tipo": "vaso", **base})
        self.assertEqual(l.dinheiro, 570)
        o = max(self.w.objetos.values(), key=lambda o: o.id)
        with self.assertRaises(Erro):
            self.w.construir(m, {"op": "comprar", "tipo": "vaso", **base})
        self.w.construir(m, {"op": "mover", "id": o.id, **base, "x": l.x + 1})
        self.w.construir(m, {"op": "vender", "id": o.id})
        self.assertEqual(l.dinheiro, 591)

    def test_recusas(self):
        m = self.novo("Ana")
        l = self.w.lotes[m.casa]
        alheio = next(x for x in self.w.lotes.values() if x.id != l.id)
        for p in ({"op": "comprar", "tipo": "vaso", "x": alheio.x, "z": alheio.z, "rot": 0},
                  {"op": "comprar", "tipo": "fonte", "x": l.x, "z": l.z, "rot": 0},
                  {"op": "comprar", "tipo": [], "x": l.x, "z": l.z, "rot": 0},
                  {"op": "vender", "id": next(o.id for o in self.w.objetos.values() if o.lote != l.id)},
                  {"op": "paredes", "tipo": 1, "lista": [["h", alheio.x, alheio.z]]},
                  {"op": "pisos", "tipo": "madeira", "lista": [[l.x, True]]}, {"op": None}):
            with self.assertRaises(Erro, msg=p):
                self.w.construir(m, p)
        self.assertEqual(l.dinheiro, 600)

    def test_gravar_e_abrir(self):
        with tempfile.TemporaryDirectory() as d:
            arq = Path(d) / "m.json"
            w = Mundo(arq)
            m, token = w.criar_morador(ficha("Ana"))
            l = w.lotes[m.casa]
            w.construir(m, {"op": "paredes", "tipo": 1, "cor": 2, "lista": [["h", l.x, l.z]]})
            w.gravar()
            self.assertNotIn(token, arq.read_text())
            w2 = Mundo(arq)
            m2 = w2.por_token(token)
            self.assertEqual((m2.nome, w2.saldo(m2)), ("Ana", 588))
            self.assertEqual(w2.lotes[m.casa].paredes, l.paredes)
            self.assertEqual(len(w2.objetos), len(w.objetos))


class Cliente:
    async def abrir(self, porta, origem=None):
        self.r, self.w = await asyncio.open_connection("127.0.0.1", porta)
        ori = f"Origin: {origem}\r\n" if origem else ""
        self.w.write((f"GET /ws HTTP/1.1\r\nHost: 127.0.0.1:{porta}\r\nUpgrade: websocket\r\nConnection: Upgrade\r\n"
                      f"Sec-WebSocket-Version: 13\r\n{ori}Sec-WebSocket-Key: "
                      f"{base64.b64encode(os.urandom(16)).decode()}\r\n\r\n").encode())
        return (await self.r.readuntil(b"\r\n\r\n")).split(b" ")[1]

    def envia(self, d):
        b = json.dumps(d).encode()
        k = os.urandom(4)
        n = bytes([0x80 | len(b)]) if len(b) < 126 else b"\xfe" + len(b).to_bytes(2, "big")
        self.w.write(b"\x81" + n + k + bytes(c ^ k[i % 4] for i, c in enumerate(b)))

    async def ate(self, tipo, cond=lambda m: True):
        async def ler():
            while True:
                a, n = await self.r.readexactly(2)
                if n == 126:
                    n = int.from_bytes(await self.r.readexactly(2), "big")
                elif n == 127:
                    n = int.from_bytes(await self.r.readexactly(8), "big")
                d = await self.r.readexactly(n)
                if a & 15 == 1:
                    m = json.loads(d)
                    if m[0] == tipo and cond(m):
                        return m
        return await asyncio.wait_for(ler(), 8)


class TestRede(unittest.IsolatedAsyncioTestCase):
    async def asyncSetUp(self):
        self.sala = Sala(Mundo())
        pasta = Path(__file__).parent.parent / "cliente"
        self.srv = await asyncio.start_server(lambda r, w: atender(r, w, pasta, self.sala.conectar), "127.0.0.1", 0)
        self.porta = self.srv.sockets[0].getsockname()[1]
        self.roda = asyncio.create_task(self.sala.rodar())

    async def asyncTearDown(self):
        self.roda.cancel()
        self.srv.close()

    async def test_dois_jogadores_se_veem(self):
        a, b = Cliente(), Cliente()
        await a.abrir(self.porta)
        a.envia(ficha("Ana"))
        ma = (await a.ate("mundo"))[1]
        await b.abrir(self.porta)
        b.envia(ficha("Bia"))
        mb = (await b.ate("mundo"))[1]
        self.assertIn(ma["voce"], [m["id"] for m in mb["moradores"]])
        self.assertEqual((await a.ate("mor"))[1]["nome"], "Bia")
        b.envia({"t": "chat", "texto": "<b>oi</b>"})
        self.assertEqual((await a.ate("chat"))[2:], ["Bia", "<b>oi</b>"])
        b.envia({"t": "andar", "x": 42, "z": 27})
        await a.ate("t", lambda m: any(p[0] == mb["voce"] and p[5] == "andar" for p in m[2]))
        l = next(l for l in mb["lotes"] if l["id"] == mb["eu"]["casa"])
        b.envia({"t": "construir", "op": "comprar", "tipo": "vaso", "x": l["x"],
                 "z": l["z"] + (1 if l["norte"] else 14), "rot": 0})
        self.assertEqual((await a.ate("objs", lambda m: m[1][0][1] == "vaso"))[1][0][5], l["id"])
        b.w.close()
        self.assertEqual((await a.ate("saiu"))[1], mb["voce"])
        c = Cliente()
        await c.abrir(self.porta)
        c.envia({"t": "entrar", "token": mb["token"]})
        self.assertEqual((await c.ate("mundo"))[1]["voce"], mb["voce"])

    async def test_lixo_nao_derruba(self):
        a = Cliente()
        await a.abrir(self.porta)
        a.envia(ficha("Ana"))
        await a.ate("mundo")
        for p in ({"t": "acao", "tipo": "obj", "acao": {}, "alvo": []}, {"t": "andar", "x": "1"}, {"t": []},
                  {"t": "construir", "op": "paredes", "tipo": 1, "lista": [[1]]}, {"t": "chat", "texto": 3},
                  {"t": "cancelar", "id": {}}, {"t": "acao", "tipo": "social", "acao": "piada", "alvo": 1.5}):
            a.envia(p)
        a.envia({"t": "chat", "texto": "vivo"})
        self.assertEqual((await a.ate("chat"))[3], "vivo")

    async def test_outra_origem_e_arquivos_fora_da_pasta(self):
        self.assertEqual(await Cliente().abrir(self.porta, "http://mau.exemplo"), b"403")
        for alvo in ("/../servidor/mundo.py", "/%2e%2e/dados/mundo.json", "/js/../../README.md"):
            r, w = await asyncio.open_connection("127.0.0.1", self.porta)
            w.write(f"GET {alvo} HTTP/1.1\r\n\r\n".encode())
            self.assertIn(b"404", await r.readline())
            w.close()


class TestCatalogo(unittest.TestCase):
    def test_referencias(self):
        for k, o in CAT["objetos"].items():
            for a in o["acoes"]:
                self.assertIn(a, CAT["acoes"], k)
        for a in CAT["acoes"].values():
            self.assertTrue(set(a.get("nec", {})) <= set(CAT["necessidades"]))
            self.assertIn(a.get("hab", "saber"), CAT["habilidades"])


if __name__ == "__main__":
    unittest.main()
