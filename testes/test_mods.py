"""Mods: conferência, catálogo, instalação por .zip e visita a uma cidade com mods."""
import asyncio
import copy
import io
import json
import tempfile
import unittest
import zipfile
from pathlib import Path
from unittest import mock

from servidor import mods
from servidor.mundo import CAT, Mundo, RAIZ
from servidor.sala import Sala
from servidor.servir import paginas
from servidor.visita import Recusada, buscar_mods, visitar
from servidor.web import atender
from testes.test_jogo import Cliente, ficha

FESTA = mods.ler(RAIZ / "mods" / "festa_junina")


class ComMods(unittest.TestCase):
    def tearDown(self):
        mods.aplicar([])

    def ruim(self, muda):
        d = copy.deepcopy(FESTA)
        muda(d)
        with self.assertRaises(mods.ModRuim):
            mods.conferir(d)

    def test_exemplo_entra_no_catalogo_e_sai(self):
        CAT.pop("mods", None)
        antes = json.dumps(CAT)
        mods.aplicar([FESTA])
        self.assertIn("festa_junina:pular_fogueira", CAT["objetos"]["festa_junina:fogueira"]["acoes"])
        self.assertIn("festa_junina:quitandas", CAT["carreiras"])
        mods.aplicar([])
        CAT.pop("mods")
        self.assertEqual(json.dumps(CAT), antes)

    def test_recusas(self):
        fog = lambda d: d["objetos"]["fogueira"]  # noqa: E731
        self.ruim(lambda d: d.update(script="alert(1)"))
        self.ruim(lambda d: d.update(id="../fora"))
        self.ruim(lambda d: d.update(formato=2))
        self.ruim(lambda d: fog(d).update(preco=-5))
        self.ruim(lambda d: fog(d).update(preco=10 ** 400))
        self.ruim(lambda d: fog(d).update(w=True))
        self.ruim(lambda d: fog(d).update(acoes=["nada"]))
        self.ruim(lambda d: fog(d).update(acoes=["plantar"]))
        self.ruim(lambda d: fog(d).update(acoes=[{}]))
        self.ruim(lambda d: fog(d)["modelo"][0].update(cor="red;background:url(x)"))
        self.ruim(lambda d: fog(d)["modelo"][0].update(em=[0, float("nan"), 0]))
        self.ruim(lambda d: fog(d).update(modelo=fog(d)["modelo"] * 40))
        self.ruim(lambda d: d["carros"]["quadrilha"]["forma"].update(comp=30))
        self.ruim(lambda d: d["carreiras"]["quitandas"].update(turno=[22, 4]))
        self.ruim(lambda d: d["carreiras"]["quitandas"].update(posto=["maca"]))
        for b in (b"{", b"[" * 100000, b'{"formato": NaN}', b"\xff"):
            with self.assertRaises(mods.ModRuim):
                mods.conferir(mods.decodificar(b))

    def test_desligar_guarda_e_religar_devolve(self):
        with tempfile.TemporaryDirectory() as d:
            arq = Path(d) / "m.json"
            mods.aplicar([FESTA])
            w = Mundo(arq)
            m, token = w.criar_morador(ficha("Ana"))
            l = w.lotes[m.casa]
            l.dinheiro = 9000
            z = l.z + (0 if l.norte else 14)
            w.construir(m, {"op": "comprar", "tipo": "festa_junina:fogueira", "x": l.x, "z": z, "rot": 0})
            w.construir(m, {"op": "pisos", "tipo": "festa_junina:terra_batida", "lista": [[l.x, z]]})
            from servidor.vida import Vida
            v = Vida(w)
            v.loja(m, {"op": "comprar", "modelo": "festa_junina:quadrilha"})
            v.emprego(m, {"op": "entrar", "carreira": "festa_junina:quitandas"})
            n = len(w.objetos)
            w.gravar()
            mods.aplicar([])
            w = Mundo(arq)
            self.assertEqual((len(w.objetos), len(w.garagem(l.id))), (n - 1, 0))
            v = Vida(w)
            w.por_token(token).online = True
            for _ in range(50):
                v.passo(0.2)
            w.gravar()
            mods.aplicar([FESTA])
            w = Mundo(arq)
            self.assertEqual((len(w.objetos), len(w.garagem(l.id))), (n, 1))
            self.assertEqual(w.lotes[l.id].pisos[l.x, z], "festa_junina:terra_batida")
            self.assertEqual(w.guardado, {"objetos": [], "pisos": [], "carros": []})

    def zip(self, d, **arqs):
        p = Path(d) / "mod.zip"
        with zipfile.ZipFile(p, "w") as z:
            for n, c in arqs.items():
                z.writestr(n, c)
        return p

    def test_instalar_zip(self):
        with tempfile.TemporaryDirectory() as d, mock.patch.object(mods, "CASA", Path(d) / "casa"):
            p = self.zip(d, **{"festa/mod.json": json.dumps(FESTA), "festa/LEIAME.md": "oi", "../../fora.txt": "x", "festa/mal.py": "x"})
            self.assertEqual(mods.instalar(p)["id"], "festa_junina")
            pasta = Path(d) / "casa" / "mods" / "festa_junina"
            self.assertEqual({a.name for a in pasta.iterdir()}, {"mod.json", "LEIAME.md"})
            self.assertEqual([p.name for p in Path(d).rglob("fora.txt")], [])
            mods.instalar(p)                                       # atualizar por cima
            i = next(i for i in mods.listar() if not i["embutido"])
            self.assertTrue(i["ligado"])
            mods.ligar("festa_junina", False)
            self.assertEqual(mods.carregar(), ["Festa Junina: outro mod usa o mesmo id"])
            self.assertEqual(CAT["mods"], [])
            for ruim in (self.zip(d, **{"nada.txt": "x"}), self.zip(d, **{"mod.json": " " * 600000})):
                with self.assertRaises(mods.ModRuim):
                    mods.instalar(ruim)
            (Path(d) / "x.zip").write_bytes(b"nao sou zip")
            with self.assertRaises(mods.ModRuim):
                mods.instalar(Path(d) / "x.zip")


class TestVisita(unittest.IsolatedAsyncioTestCase):
    async def asyncTearDown(self):
        mods.aplicar([])

    async def cidade(self, brutos):
        sala = Sala(Mundo())
        srv = await asyncio.start_server(lambda r, w: atender(r, w, RAIZ / "servidor", sala.conectar, paginas({}, brutos)), "127.0.0.1", 0)
        self.addCleanup(srv.close)
        return f"http://127.0.0.1:{srv.sockets[0].getsockname()[1]}"

    async def test_visitante_usa_a_propria_copia_e_os_mods_da_cidade(self):
        mods.aplicar([FESTA])
        origem = await self.cidade([FESTA])
        mods.aplicar([])                                           # quem visita não tem o mod
        fim, pronto = asyncio.Event(), asyncio.Event()
        t = asyncio.create_task(visitar(fim, pronto.set, origem, 8439))
        await asyncio.wait_for(pronto.wait(), 5)
        r, w = await asyncio.open_connection("127.0.0.1", 8439, limit=2 ** 22)
        w.write(b"GET /catalogo.json HTTP/1.1\r\n\r\n")
        cat = json.loads((await r.read()).split(b"\r\n\r\n", 1)[1])
        self.assertIn("festa_junina:fogueira", cat["objetos"])
        self.assertEqual(cat["cidade"], origem.split("//")[1])
        self.assertNotIn("festa_junina:fogueira", CAT["objetos"])
        c = Cliente()
        self.assertEqual(await c.abrir(8439, "http://127.0.0.1:8439"), b"101")
        c.envia(ficha("Ana"))
        self.assertEqual((await c.ate("mundo"))[1]["minuto"], 480)
        self.assertEqual(await Cliente().abrir(8439, "http://mau.exemplo"), b"403")
        c.w.close()
        fim.set()
        await t

    async def test_cidade_com_mod_ruim_e_recusada(self):
        ruim = copy.deepcopy(FESTA)
        ruim["objetos"]["fogueira"]["modelo"][0]["cor"] = "url(x)"
        for brutos in ([ruim], [FESTA, FESTA], {"a": 1}, [FESTA] * 50):
            with self.assertRaises(Recusada):
                await buscar_mods(await self.cidade(brutos))
        with self.assertRaises(Recusada):
            await buscar_mods("http://127.0.0.1:1")


if __name__ == "__main__":
    unittest.main()
