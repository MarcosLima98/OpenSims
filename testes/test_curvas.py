import tempfile
import unittest
from pathlib import Path

from servidor.caminho import FAIXA
from servidor.formas import CURVAS, celulas, lado
from servidor.mundo import CERCA, JANELA, MURETA, PAREDE, PORTA, Erro, Mundo
from testes import test_andares


class TestCurvas(unittest.TestCase):
    pede, constroi, foto, caixa, piso, anda = (getattr(test_andares.TestAndares, n) for n in ("pede", "constroi", "foto", "caixa", "piso", "anda"))

    def setUp(self):
        test_andares.TestAndares.setUp(self)
        self.pede("colar", x=0, z=0, limpar=True, planta={"pisos": [[0, 0, "pedra"]]})

    def parede(self, lista, tipo=PAREDE):
        self.constroi("paredes", tipo=tipo, cor=1, lista=[[o, self.x + x, self.z + z] for o, x, z in lista])

    def fechado(self, andar=0):
        return {(x - self.x, z - self.z - FAIXA * andar) for x, z in self.w.fechados(self.l, andar)}

    def test_losango(self):
        self.parede([("e", 1, 0), ("e", 0, 1), ("d", 2, 0), ("d", 3, 1), ("d", 0, 2), ("d", 1, 3), ("e", 3, 2), ("e", 2, 3)])
        self.assertEqual(self.fechado(), {(x, z) for x in range(4) for z in range(4)} - {(0, 0), (3, 0), (0, 3), (3, 3)})
        self.parede([("d", 2, 0)], 0)
        self.assertEqual(self.fechado(), set())
        self.parede([("d", 2, 0)], CERCA)
        self.assertEqual(self.fechado(), set())

    def test_canto_redondo_fecha(self):
        for r in range(2, 7):
            with self.subTest(r=r):
                L = 7                                  # sala de 7 x 7 com um canto em curva
                retas = [("h", x, 0) for x in range(L)] + [("v", 0, z) for z in range(L)]
                retas += [("v", L, z) for z in range(L - r)] + [("h", x, L) for x in range(L - r)]
                self.parede(retas + [(f"c{r}0", L - r, L - r)])
                dentro = self.fechado()
                self.assertIn((0, 0), dentro)
                self.assertTrue(set(celulas(f"c{r}0", L - r, L - r)) <= dentro)
                self.assertEqual((L - 1, L - 1) in dentro, r == 2 or r == 3)
                self.parede(retas + [(f"c{r}0", L - r, L - r)], 0)
                self.assertEqual(self.fechado(), set())

    def test_circulo(self):
        self.parede([(f"c3{q}", 4, 4) for q in range(4)])
        dentro = self.fechado()
        self.assertEqual(len(dentro), 36)
        self.assertEqual(len({q for k in range(4) for q in celulas(f"c3{k}", 4, 4)}), 4 * len(celulas("c30", 0, 0)))

    def test_lado_e_celulas(self):
        for o, (r, sx, sz) in CURVAS.items():
            qs = celulas(o, 0, 0)
            self.assertGreaterEqual(len(qs), 2 * r - 3)
            self.assertTrue(all((x >= 0) == (sx > 0) and (z >= 0) == (sz > 0) for x, z in qs))
        self.assertTrue(lado("d", 0, 0, 0.9, 0.1))
        self.assertTrue(lado("e", 0, 0, 0.1, 0.1))

    def test_bloqueia_a_passagem(self):
        self.parede([("d", i, i) for i in range(6)])
        a, b = (self.x + 3, self.z), (self.x, self.z + 3)
        rota = self.w.rota(a, [b])
        self.assertTrue(rota)
        self.assertGreater(len(rota), 6)                # dá a volta
        self.assertFalse(set(rota) & {(self.x + i, self.z + i) for i in range(6)})

    def test_recusa(self):
        antes = self.foto()
        self.constroi("comprar", tipo="mesa", x=self.x + 3, z=self.z + 3, rot=0, cor=0)
        self.constroi("comprar", tipo="tapete", x=self.x + 6, z=self.z + 6, rot=0, cor=0)
        self.piso(0, 0, 5, 2, 2, "piscina")
        for q in ((3, 3), (6, 6), (0, 5)):
            with self.assertRaises(Erro):
                self.parede([("d", *q)])
        for tipo in (PORTA, 6):
            with self.assertRaises(Erro):
                self.parede([("d", 0, 0)], tipo)
        for ruim in ("c10", "c74", "c2", "x", ""):
            with self.assertRaises(Erro):
                self.parede([(ruim, 4, 4)])
        self.parede([("d", 0, 0)])
        for ruim in (lambda: self.parede([("e", 0, 0)]), lambda: self.parede([("c22", 2, 2)]),
                     lambda: self.constroi("comprar", tipo="cadeira", x=self.x, z=self.z, rot=0, cor=0),
                     lambda: self.constroi("comprar", tipo="tapete", x=self.x, z=self.z, rot=0, cor=0),
                     lambda: self.piso(0, 0, 0, 2, 2, "piscina"), lambda: self.parede([("c60", 9, 9)])):
            with self.assertRaises(Erro):
                ruim()
        self.m.x, self.m.z, self.m.andar = self.x + 2.5, self.z + 0.5, 0
        with self.assertRaises(Erro):
            self.parede([("d", 2, 0)])
        for _ in range(4):
            self.pede("desfazer")
        self.assertEqual(self.foto(), antes)

    def test_preco_janela_e_gravar(self):
        antes = self.l.dinheiro
        self.parede([("c30", 0, 0)])
        self.assertEqual(antes - self.l.dinheiro, 12 * 5)
        self.parede([("c30", 0, 0)], JANELA)
        self.parede([("d", 5, 5)], MURETA)
        with tempfile.TemporaryDirectory() as d:
            self.w.arquivo = Path(d) / "m.json"
            self.w.gravar()
            w = Mundo(self.w.arquivo)
        self.assertEqual(w.lotes[self.l.id].paredes, self.l.paredes)
        self.assertEqual(w.bloq, self.w.bloq)

    def test_andar_de_cima(self):
        self.parede([(f"c3{q}", 4, 4) for q in range(4)])
        self.piso(1, 1, 1, 6, 6)
        self.constroi("paredes", tipo=PAREDE, cor=0, lista=[[f"c3{q}", self.x + 4, self.z + 4 + FAIXA] for q in range(4)])
        self.assertEqual(self.fechado(1), self.fechado())
        with self.assertRaises(Erro):
            self.constroi("paredes", tipo=PAREDE, cor=0, lista=[["d", self.x + 9, self.z + 9 + FAIXA]])


if __name__ == "__main__":
    unittest.main()
