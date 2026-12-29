import unittest

from servidor.mundo import AGUA, CAT, CERCA, MURETA, PAREDE, PORTA, PORTAO, Erro
from testes import test_reforma


class TestQuintal(unittest.TestCase):
    setUp, pede, constroi, foto = (getattr(test_reforma.TestReforma, n) for n in ("setUp", "pede", "constroi", "foto"))

    def muro(self, tipo, *arestas):
        self.constroi("paredes", tipo=tipo, cor=1, lista=[[o, self.l.x + x, self.z + z] for o, x, z in arestas])

    def cerca_em_volta(self):
        """Fecha o quadrado (5, 0) com cerca."""
        self.muro(CERCA, ("h", 5, 0), ("h", 5, 1), ("v", 5, 0), ("v", 6, 0))

    def test_cerca_barra_e_portao_deixa_passar(self):
        self.cerca_em_volta()
        w, dentro, fora = self.w, (self.l.x + 5, self.z), (self.l.x + 2, self.z)
        self.assertIsNone(w.rota(fora, [dentro]))
        antes = self.l.dinheiro
        self.muro(PORTAO, ("v", 5, 0))
        self.assertEqual(antes - self.l.dinheiro, CAT["precos"]["portao"])
        self.assertTrue(w.rota(fora, [dentro]))
        self.pede("desfazer")
        self.assertIsNone(w.rota(fora, [dentro]))

    def test_porta_em_parede_e_portao_em_cerca(self):
        self.muro(MURETA, ("v", 5, 0))
        self.muro(PAREDE, ("v", 9, 0))
        antes = self.foto()
        for tipo, a in ((PORTA, ("v", 5, 0)), (PORTAO, ("v", 9, 0)), (PORTAO, ("v", 11, 0))):
            with self.assertRaises(Erro):
                self.muro(tipo, a)
        self.assertEqual(self.foto(), antes)

    def piscina(self, x=5, w=3, d=2, tipo="piscina"):
        self.constroi("pisos", tipo=tipo, lista=[[self.l.x + x + i, self.z + j] for i in range(w) for j in range(d)])

    def test_piscina_bloqueia_cobra_e_some(self):
        antes = self.l.dinheiro
        self.piscina()
        self.assertEqual(antes - self.l.dinheiro, 6 * 45)
        self.assertEqual(self.w.bloq[self.l.x + 5, self.z], AGUA)
        with self.assertRaises(Erro):
            self.constroi("comprar", tipo="banco", x=self.l.x + 5, z=self.z, rot=0, cor=0)
        with self.assertRaises(Erro):
            self.muro(CERCA, ("v", 6, 0))
        self.muro(CERCA, ("v", 5, 0))                       # na beira pode
        self.piscina(tipo=None)
        self.assertTrue(self.w.livre(self.l.x + 5, self.z))
        self.pede("desfazer")
        self.assertFalse(self.w.livre(self.l.x + 5, self.z))

    def test_piscina_recusa_movel_gente_e_parede(self):
        self.constroi("comprar", tipo="tapete", x=self.l.x + 5, z=self.z, rot=0, cor=0)
        with self.assertRaises(Erro):
            self.piscina()
        self.pede("desfazer")
        self.muro(PAREDE, ("v", 6, 0))
        with self.assertRaises(Erro):
            self.piscina()
        self.pede("desfazer")
        self.m.x, self.m.z = self.l.x + 6.5, self.z + 0.5
        antes = self.foto()
        with self.assertRaises(Erro):
            self.piscina()
        self.assertEqual(self.foto(), antes)

    def nada(self, passos, ate=lambda: False):
        for _ in range(passos):
            self.sala.passo(0.2)
            if ate():
                return True
        return False

    def test_nadar_fica_na_agua_e_volta_para_a_beira(self):
        self.piscina()
        agua = {(self.l.x + 5 + i, self.z + j) for i in range(3) for j in range(2)}
        self.m.x, self.m.z = self.l.x + 2.5, self.z + 0.5
        self.m.nec["lazer"] = 30.0
        self.pede("nadar", x=self.l.x + 6, z=self.z)
        self.assertTrue(self.nada(300, lambda: self.m.pose == "nadar"))
        self.nada(10)
        for _ in range(100):
            self.sala.passo(0.2)
            self.assertIn(self.m.quadrado(), agua)
        with self.assertRaises(Erro):
            self.piscina(tipo=None)                         # tem gente dentro
        self.assertTrue(self.nada(200, lambda: not self.m.fila))
        self.assertTrue(self.w.livre(*self.m.quadrado()))
        self.assertGreater(self.m.nec["lazer"], 50)
        self.assertGreater(self.m.hab["folego"], 0)

    def test_nadar_onde_nao_da(self):
        for p in ({"x": self.l.x + 6, "z": self.z}, {"x": "a", "z": 1}, {}):
            with self.assertRaises(Erro):
                self.pede("nadar", **p)
        self.piscina()
        outro = next(l for l in self.w.lotes.values() if l.tipo == "casa" and l.id != self.l.id)
        self.m.casa, self.l.aberta = outro.id, False
        with self.assertRaises(Erro):
            self.pede("nadar", x=self.l.x + 6, z=self.z)

    def test_copia_leva_cerca_e_piscina(self):
        z = self.z - self.l.z
        self.pede("colar", x=5, z=z, planta={"paredes": [["h", 0, 0, CERCA, 0]], "pisos": [[0, 0, "piscina"]], "objetos": []})
        self.assertEqual(self.w.bloq[self.l.x + 5, self.z], AGUA)
        with self.assertRaises(Erro):
            self.pede("colar", x=8, z=z, planta={"paredes": [["h", 0, 0, 4, 0]]})


if __name__ == "__main__":
    unittest.main()
