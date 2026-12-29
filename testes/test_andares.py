import json
import tempfile
import unittest
from pathlib import Path

from servidor.caminho import FAIXA
from servidor.mundo import PAREDE, PORTA, Erro, Mundo
from testes import test_reforma


class TestAndares(unittest.TestCase):
    pede, constroi, foto = (getattr(test_reforma.TestReforma, n) for n in ("pede", "constroi", "foto"))

    def setUp(self):
        test_reforma.TestReforma.setUp(self)
        self.l.dinheiro = 90000.0
        # a casa vazia, com um cômodo de 6 x 7 e uma porta
        self.pede("colar", x=0, z=0, limpar=True, planta={"paredes": self.caixa(2, 2, 6, 7), "pisos": [[2, 2, "madeira"]]})
        self.x, self.z = self.l.x + 2, self.l.z + 2
        self.m.x, self.m.z, self.m.andar = self.x + 0.5, self.z + 6.5, 0

    def caixa(self, x, z, w, d, porta=True):
        r = [["h", x + i, z + j * d, PAREDE, 0] for i in range(w) for j in (0, 1)]
        r += [["v", x + j * w, z + i, PAREDE, 0] for i in range(d) for j in (0, 1)]
        if porta:
            r[1][3] = PORTA
        return r

    def piso(self, andar, x, z, w, d, tipo="madeira"):
        self.constroi("pisos", tipo=tipo, lista=[[self.x + x + i, self.z + z + j + FAIXA * andar] for i in range(w) for j in range(d)])

    def escada(self, x=1, z=1, andar=0, rot=0):
        self.constroi("comprar", tipo="escada", x=self.x + x, z=self.z + z, rot=rot, cor=0, andar=andar)
        return next(o for o in self.w.objetos.values() if o.tipo == "escada" and o.andar == andar)

    def anda(self, passos=600, ate=lambda: False):
        for _ in range(passos):
            self.sala.passo(0.2)
            if ate():
                return True
        return False

    def test_sobe_desce_e_usa_movel_la_em_cima(self):
        self.piso(1, 0, 0, 6, 7)
        self.escada()
        self.constroi("comprar", tipo="poltrona", x=self.x + 4, z=self.z + 4, rot=0, cor=0, andar=1)
        o = next(o for o in self.w.objetos.values() if o.tipo == "poltrona" and o.lote == self.l.id)
        self.pede("acao", tipo="obj", acao="relaxar", alvo=o.id)
        vistos = set()
        self.assertTrue(self.anda(ate=lambda: vistos.add(self.m.quadrado()) or bool(o.uso)))
        self.assertEqual(self.m.andar, 1)
        self.assertTrue(vistos & self.w.degraus)
        self.pede("cancelar", id=self.m.fila[0].id)
        self.pede("andar", x=self.x, z=self.z + 6)
        self.assertTrue(self.anda(ate=lambda: self.m.quadrado() == (self.x, self.z + 6)))
        self.assertEqual(self.m.andar, 0)

    def test_sem_escada_nao_chega(self):
        self.piso(1, 0, 0, 6, 7)
        self.assertIsNone(self.w.rota(self.m.quadrado(), [(self.x, self.z + FAIXA)]))
        self.escada()
        self.assertTrue(self.w.rota(self.m.quadrado(), [(self.x, self.z + FAIXA)]))
        self.constroi("paredes", tipo=PAREDE, cor=0, lista=[["h", self.x + 1, self.z + 1 + FAIXA]])     # tapa a chegada
        self.assertIsNone(self.w.rota(self.m.quadrado(), [(self.x, self.z + FAIXA)]))

    def test_parar_na_escada_e_sair(self):
        self.piso(1, 0, 0, 6, 7)
        self.escada()
        self.pede("andar", x=self.x, z=self.z + FAIXA)
        self.assertTrue(self.anda(ate=lambda: self.m.quadrado() in self.w.degraus))
        self.pede("cancelar", id=self.m.fila[0].id)
        self.anda(3)
        self.pede("andar", x=self.x + 5, z=self.z + 6)
        self.assertTrue(self.anda(ate=lambda: self.m.quadrado() == (self.x + 5, self.z + 6)))

    def test_escada_traz_o_patamar_e_desfaz(self):
        antes = self.foto()
        self.escada()
        self.assertIn((self.x + 1, self.z + FAIXA), self.l.pisos)
        self.pede("desfazer")
        self.assertEqual(self.foto(), antes)

    def test_apoio(self):
        with self.assertRaises(Erro):
            self.piso(1, 0, 0, 6, 10)                       # três além do cômodo
        self.piso(1, 0, 0, 6, 9)                            # dois: varanda
        antes = self.foto()
        with self.assertRaises(Erro):
            self.constroi("paredes", tipo=0, lista=[["h", self.x + 3, self.z]])
        for ruim in (lambda: self.piso(2, 0, 0, 1, 1), lambda: self.piso(1, 0, 0, 1, 1, "piscina"), lambda: self.piso(3, 0, 0, 1, 1),
                     lambda: self.constroi("paredes", tipo=PAREDE, cor=0, lista=[["v", self.x + 9, self.z + FAIXA]]),
                     lambda: self.constroi("comprar", tipo="mesa", x=self.x + 5, z=self.z, rot=0, cor=0, andar=1),
                     lambda: self.escada(x=8, z=1), lambda: self.escada(x=1, z=-2)):
            with self.assertRaises(Erro):
                ruim()
        self.assertEqual(self.foto(), antes)

    def test_o_vao_da_escada_fica_livre(self):
        self.piso(1, 0, 0, 6, 7)
        self.escada()
        for ruim in (lambda: self.constroi("comprar", tipo="cadeira", x=self.x + 1, z=self.z + 2, rot=0, cor=0, andar=1),
                     lambda: self.constroi("paredes", tipo=PAREDE, cor=0, lista=[["h", self.x + 1, self.z + 3 + FAIXA]])):
            with self.assertRaises(Erro):
                ruim()

    def test_nao_deixa_ninguem_preso(self):
        self.piso(1, 0, 0, 6, 7)
        e = self.escada()
        self.m.x, self.m.z, self.m.andar = self.x + 4.5, self.z + 4.5, 1
        for ruim in (lambda: self.constroi("vender", id=e.id), lambda: self.piso(1, 4, 4, 1, 1, None)):
            with self.assertRaises(Erro):
                ruim()
        self.m.andar = 0
        self.constroi("vender", id=e.id)

    def test_tres_andares_e_porao(self):
        paredes = self.caixa(2, 2, 6, 7, False)
        self.pede("colar", x=0, z=0, planta={"paredes": [[o, x, z + FAIXA, t, c] for o, x, z, t, c in paredes],
                                             "pisos": [[2 + i, 2 + j + FAIXA * a, "pedra"] for i in range(6) for j in range(7) for a in (1, 2, -1)],
                                             "objetos": [["escada", 3, 3, 0, 0], ["escada", 5, 3 + FAIXA, 0, 0], ["escada", 6, 3 - FAIXA, 0, 0]]})
        self.assertEqual({o.andar for o in self.w.objetos.values() if o.tipo == "escada"}, {-1, 0, 1})
        for andar in (2, -1):
            self.pede("andar", x=self.x, z=self.z + FAIXA * andar)
            self.assertTrue(self.anda(ate=lambda: self.m.quadrado() == (self.x, self.z + FAIXA * andar)), andar)
        with self.assertRaises(Erro):
            self.piso(0, 0, 0, 2, 2, "piscina")             # em cima do porão

    def test_gravar_e_abrir_no_andar_de_cima(self):
        self.piso(1, 0, 0, 6, 7)
        self.escada()
        self.m.x, self.m.z, self.m.andar = self.x + 4.5, self.z + 4.5, 1
        with tempfile.TemporaryDirectory() as d:
            self.w.arquivo = Path(d) / "m.json"
            self.w.gravar()
            n = Mundo(self.w.arquivo)
            self.assertEqual(n.altos, self.w.altos)
            self.assertEqual(n.saltos, self.w.saltos)
            self.assertEqual(n.moradores[self.m.id].quadrado(), self.m.quadrado())
            json.dumps(n.lote_publico(n.lotes[self.l.id]))

    def test_telhado(self):
        antes = self.foto()
        self.constroi("telhado", telhado=["quatro", 3, 2])
        self.assertEqual(self.l.telhado, ("quatro", 3, 2))
        self.pede("desfazer")
        self.assertEqual(self.l.telhado, ("duas", 0, 1))
        self.assertEqual(self.foto(), antes)
        self.pede("refazer")
        self.assertEqual(self.l.telhado, ("quatro", 3, 2))
        for ruim in (None, ["quatro"], ["torre", 0, 0], ["laje", 99, 0], [[], 0, 0], ["laje", 0, True]):
            with self.assertRaises(Erro):
                self.constroi("telhado", telhado=ruim)
        self.pede("colar", x=0, z=0, planta={"pisos": [[1, 1, "pedra"]], "telhado": ["laje", 0, 0]}, limpar=True)
        with tempfile.TemporaryDirectory() as d:
            self.w.arquivo = Path(d) / "m.json"
            self.w.gravar()
            self.assertEqual(Mundo(self.w.arquivo).lotes[self.l.id].telhado, ("laje", 0, 0))

    def test_conversa_so_no_mesmo_andar(self):
        self.piso(1, 0, 0, 6, 7)
        outro = next(p for p in self.w.moradores.values() if p is not self.m)
        self.m.x, self.m.z, self.m.andar = self.x + 4.5, self.z + 4.5, 1
        outro.x, outro.z, outro.andar = self.x + 5.5, self.z + 4.5, 0
        self.assertFalse(self.sala.v._perto(self.m, outro))
        outro.andar = 1
        self.assertTrue(self.sala.v._perto(self.m, outro))


if __name__ == "__main__":
    unittest.main()
