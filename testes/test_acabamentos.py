import unittest

from servidor.mundo import CAT, Erro
from testes import test_reforma


class TestAcabamentos(unittest.TestCase):
    setUp, pede, constroi, foto = (getattr(test_reforma.TestReforma, n) for n in ("setUp", "pede", "constroi", "foto"))

    def movel(self, tipo):
        return next(o for o in self.w.objetos.values() if o.tipo == tipo and o.lote == self.l.id)

    def test_trocar_e_de_graca_e_desfaz(self):
        sofa, antes = self.movel("sofa"), self.l.dinheiro
        velha = sofa.cor
        self.constroi("acabar", id=sofa.id, cor=7 + 400 + 3000)
        self.assertEqual((sofa.cor, self.l.dinheiro), (3407, antes))
        self.pede("desfazer")
        self.assertEqual(self.movel("sofa").cor, velha)

    def test_so_o_que_o_movel_aceita(self):
        sofa, mesa = self.movel("sofa"), self.movel("mesa")
        for o, v in ((sofa, 10000), (mesa, 1000), (sofa, 12), (sofa, 900), (sofa, -1), (sofa, "1"), (sofa, None), (sofa, True)):
            with self.assertRaises(Erro):
                self.constroi("acabar", id=o.id, cor=v)
        with self.assertRaises(Erro):
            self.constroi("comprar", tipo="mesa", x=self.l.x + 5, z=self.z, rot=0, cor=1000)
        alheio = next(o for o in self.w.objetos.values() if o.lote != self.l.id)
        with self.assertRaises(Erro):
            self.constroi("acabar", id=alheio.id, cor=1)

    def test_comprar_mover_copiar_e_guardar(self):
        self.constroi("comprar", tipo="mesa", x=self.l.x + 5, z=self.z, rot=0, cor=300)
        o = next(o for o in self.w.objetos.values() if o.tipo == "mesa" and o.z == self.z)
        self.constroi("mover", id=o.id, x=self.l.x + 7, z=self.z, rot=0)
        self.assertEqual(o.cor, 300)
        z = self.z - self.l.z
        self.pede("colar", x=10, z=z, planta={"objetos": [["mesa", 0, 0, 0, 500]]})
        self.assertEqual(sorted(o.cor for o in self.w.objetos.values() if o.tipo == "mesa" and o.lote == self.l.id and o.z == self.z), [300, 500])
        with self.assertRaises(Erro):
            self.pede("colar", x=10, z=z, planta={"objetos": [["mesa", 0, 0, 0, 1000]]})

    def test_catalogo(self):
        ac = CAT["acabamentos"]
        for k, o in CAT["objetos"].items():
            self.assertLessEqual(set(o.get("acaba", ())), set(ac), k)
        for q in ("madeira", "pano", "metal"):
            self.assertLessEqual(len(ac[q]), 10)
            self.assertTrue(all("mat" in x for x in ac[q][1:]))


if __name__ == "__main__":
    unittest.main()
