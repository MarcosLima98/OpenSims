import json
import random
import tempfile
import unittest
from pathlib import Path

from servidor.caminho import FAIXA, ORTO
from servidor.mundo import PAREDE, Erro, Mundo
from servidor.relevo import ALTO, BAIXO, LADEIRA, cantos
from testes import test_andares


class TestRelevo(unittest.TestCase):
    """Uma casa de 6 x 7 no canto (2, 2) do lote; o quintal livre começa em x = 9."""
    pede, constroi, foto, caixa, piso, escada, anda = (getattr(test_andares.TestAndares, n) for n in
                                                       ("pede", "constroi", "foto", "caixa", "piso", "escada", "anda"))

    def setUp(self):
        test_andares.TestAndares.setUp(self)

    def terra(self, modo, x, z, w=1, d=1, **p):
        self.constroi("relevo", modo=modo, lista=[[self.l.x + x + i, self.l.z + z + j] for i in range(w) for j in range(d)], **p)

    def em(self, x, z):
        return self.l.relevo.get((self.l.x + x, self.l.z + z), 0)

    def recusa(self, texto, faz):
        antes = self.foto()
        with self.assertRaisesRegex(Erro, texto):
            faz()
        self.assertEqual(self.foto(), antes)

    def test_sobe_desce_aplaina_e_cobra(self):
        antes = self.l.dinheiro
        self.terra("subir", 10, 8)
        self.assertEqual([self.em(*c) for c in cantos(10, 8)], [1] * 4)
        self.assertEqual(len(self.l.relevo), 4)
        self.assertEqual(antes - self.l.dinheiro, 4)
        for _ in range(3):
            self.terra("subir", 10, 8)
        self.assertEqual((self.em(10, 8), self.em(12, 8), self.em(13, 8)), (4, 2, 0))       # a encosta se ajeita
        self.terra("aplainar", 9, 7, 4, 4, altura=0)
        self.terra("descer", 10, 10)
        self.assertEqual(self.em(10, 10), -1)
        self.recusa("já está assim", lambda: self.terra("aplainar", 10, 13, altura=0))

    def test_casa_calcada_e_moveis_ficam_planos(self):
        self.recusa("chão precisa continuar plano", lambda: self.terra("subir", 3, 3))
        self.terra("subir", 0, 0, 14, 16)                                                   # o lote todo: sobe só onde dá
        for x in range(2, 9):
            for z in range(2, 10):
                self.assertEqual(self.em(x, z), 0)
        self.assertEqual((self.em(0, 5), self.em(14, 5), self.em(11, 11)), (0, 0, 1))
        for _ in range(2):
            self.terra("subir", 10, 11, 3, 2)
        alto = self.em(11, 12)
        self.constroi("comprar", tipo="banco", x=self.l.x + 10, z=self.l.z + 11, rot=0, cor=0)
        self.recusa("chão precisa continuar plano", lambda: self.terra("descer", 10, 11, 2, 1))
        self.assertEqual(self.em(11, 12), alto)
        self.recusa("chão precisa ser plano", lambda: self.constroi("pisos", tipo="pedra", lista=[[self.l.x + 11, self.l.z + 12]]))
        self.recusa("chão precisa ser plano", lambda: self.constroi("paredes", tipo=PAREDE, cor=0, lista=[["v", self.l.x + 11, self.l.z + 12]]))
        torto = next((x, z) for x in range(9, 12) for z in range(13, 15) if len({self.em(*c) for c in cantos(x, z)}) > 1)
        lugar = {"x": self.l.x + torto[0], "z": self.l.z + torto[1], "rot": 0, "cor": 0}
        self.recusa("precisa de chão plano", lambda: self.constroi("comprar", tipo="canteiro", **lugar))
        self.constroi("comprar", tipo="ipe", **lugar)                                       # árvore nasce na ladeira

    def test_porao_e_andar_de_cima(self):
        self.piso(-1, 7, 5, 3, 3)
        self.recusa("chão precisa continuar plano|não passa", lambda: self.terra("descer", 10, 8))
        self.terra("subir", 10, 8)
        self.piso(1, 0, 0, 6, 7)
        self.piso(1, 6, 1, 2, 4)                                                            # varanda sobre o quintal
        self.recusa("não passa|continuar plano", lambda: self.terra("subir", 9, 4))
        self.terra("descer", 9, 4)

    def test_desfaz_refaz_grava_e_le(self):
        antes = self.foto()
        self.terra("subir", 10, 9, 2, 2)
        self.terra("subir", 10, 9, 2, 2)
        depois = self.foto()
        self.pede("desfazer")
        self.pede("desfazer")
        self.assertEqual(self.foto(), antes)
        self.pede("refazer")
        self.pede("refazer")
        self.assertEqual(self.foto(), depois)
        with tempfile.TemporaryDirectory() as d:
            self.w.arquivo = Path(d) / "m.json"
            self.w.gravar()
            self.assertEqual(Mundo(self.w.arquivo).lotes[self.l.id].relevo, self.l.relevo)
            velho = json.loads(self.w.arquivo.read_text(encoding="utf-8"))
            velho["formatos"]["lotes"] = 3
            for l in velho["lotes"]:
                del l["relevo"]
            self.w.arquivo.write_text(json.dumps(velho), encoding="utf-8")
            self.assertEqual(Mundo(self.w.arquivo).lotes[self.l.id].relevo, {})

    def test_casa_pronta_leva_o_terreno(self):
        self.terra("subir", 10, 9)
        planta = {"paredes": self.caixa(3, 3, 4, 4), "relevo": [[10, 10, 2], [10, 11, 1]]}
        self.pede("colar", x=0, z=0, limpar=True, planta=planta)
        self.assertEqual((self.em(10, 10), self.em(10, 9), len(self.l.relevo)), (2, 0, 2))
        for ruim in ([[10, 10, 5]], [[0, 4, 1]], [[4, 4, 1]], [[10, 10, 99]], [[10, 10, "1"]], [[10, 10]], "x"):
            self.recusa("", lambda: self.pede("colar", x=0, z=0, limpar=True, planta={**planta, "relevo": ruim}))
        self.pede("colar", x=0, z=0, limpar=True, planta={"paredes": self.caixa(3, 3, 4, 4)})
        self.assertEqual(self.l.relevo, {})

    def test_pedidos_ruins(self):
        x, z = self.l.x + 10, self.l.z + 9
        for p in ({"modo": "voar", "lista": [[x, z]]}, {"modo": "subir", "lista": []}, {"modo": "subir"}, {"modo": "subir", "lista": [[x]]},
                  {"modo": "subir", "lista": [[x + 20, z]]}, {"modo": "subir", "lista": [[x, z + FAIXA]]}, {"modo": "subir", "lista": [["a", z]]},
                  {"modo": "aplainar", "lista": [[x, z]], "altura": 50}, {"modo": [], "lista": [[x, z]]}):
            self.recusa("", lambda: self.constroi("relevo", **p))

    def test_sorteio_nunca_passa_dos_limites(self):
        r = random.Random(7)
        self.l.dinheiro = 1e6
        self.constroi("comprar", tipo="banco", x=self.l.x + 10, z=self.l.z + 12, rot=0, cor=0)
        for _ in range(250):
            x, z = r.randrange(14), r.randrange(16)
            try:
                self.terra(r.choice(("subir", "subir", "descer", "aplainar")), x, z, r.randint(1, 14 - x), r.randint(1, 16 - z), altura=r.randint(BAIXO, ALTO))
            except Erro as e:
                self.assertRegex(str(e), "Aqui não dá|já está|não passa")                   # a conta nunca produz terreno inválido
            for (a, b), v in self.l.relevo.items():
                self.assertTrue(BAIXO <= v <= ALTO)
                for dx, dz in ORTO:
                    self.assertLessEqual(abs(v - self.l.relevo.get((a + dx, b + dz), 0)), LADEIRA)

    def test_anda_no_morro(self):
        for _ in range(6):
            self.terra("subir", 10, 8, 2, 3)
        self.pede("andar", x=self.l.x + 11, z=self.l.z + 9)
        self.assertTrue(self.anda(ate=lambda: self.m.quadrado() == (self.l.x + 11, self.l.z + 9)))
