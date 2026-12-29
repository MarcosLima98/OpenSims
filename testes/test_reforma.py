import random
import unittest

from servidor.mundo import Erro, Mundo
from servidor.sala import Sala
from servidor.vida import Vida
from testes.test_jogo import ficha


class TestReforma(unittest.TestCase):
    def setUp(self):
        self.w = Mundo()
        self.sala = Sala(self.w, Vida(self.w, random.Random(1)))
        self.m, _ = self.w.criar_morador(ficha("Ana"))
        self.m.online, self.m.autonomia = True, False
        self.l = self.w.lotes[self.m.casa]
        self.l.dinheiro = 5000.0
        self.z = self.l.z + (13 if self.l.norte else 1)

    def pede(self, t, m=None, **p):
        self.sala._pedido(m or self.m, {"t": t, **p})

    def constroi(self, op, m=None, **p):
        self.pede("construir", m, op=op, **p)

    def compra(self, dx=5, tipo="banco"):
        antes = set(self.w.objetos)
        self.constroi("comprar", tipo=tipo, x=self.l.x + dx, z=self.z, rot=0, cor=2)
        return (set(self.w.objetos) - antes).pop()

    def foto(self):
        return self.w.retrato(self.l)

    def parede(self, tipo=1, cor=0, dx=1):
        self.constroi("paredes", tipo=tipo, cor=cor, lista=[["v", self.l.x + dx, self.z], ["v", self.l.x + dx, self.z + 1]])

    def test_ida_e_volta(self):
        fotos = [self.foto()]
        i = self.compra()
        fotos.append(self.foto())
        for faz in (lambda: self.constroi("mover", id=i, x=self.l.x + 7, z=self.z, rot=2),
                    self.parede, lambda: self.parede(4, 3), lambda: self.parede(2),
                    lambda: self.constroi("pisos", tipo="pedra", lista=[[self.l.x + 3, self.z], [self.l.x + 4, self.z]]),
                    lambda: self.constroi("vender", id=i), lambda: self.parede(0)):
            faz()
            fotos.append(self.foto())
        for _ in range(2):
            for f in fotos[-2::-1]:
                self.pede("desfazer")
                self.assertEqual(self.foto(), f)
            with self.assertRaises(Erro):
                self.pede("desfazer")
            for f in fotos[1:]:
                self.pede("refazer")
                self.assertEqual(self.foto(), f)
            with self.assertRaises(Erro):
                self.pede("refazer")

    def test_nova_obra_apaga_o_refazer(self):
        self.compra()
        self.pede("desfazer")
        self.parede()
        with self.assertRaises(Erro):
            self.pede("refazer")

    def test_movel_usado_nao_volta_pelo_preco_cheio(self):
        self.parede()
        i = self.compra()
        self.w.objetos[i].uso[0] = self.m.id
        self.w.sistemas["reforma"].passo(0.2, 0.2)
        with self.assertRaises(Erro):
            self.pede("desfazer")                     # em uso: tenta de novo depois
        self.w.objetos[i].uso.clear()
        self.constroi("vender", id=i)                 # vender e desfazer a venda não limpa o uso
        self.pede("desfazer")
        antes = self.l.dinheiro
        with self.assertRaises(Erro):
            self.pede("desfazer")
        self.assertIn(i, self.w.objetos)
        self.assertEqual(self.l.dinheiro, antes)
        self.pede("desfazer")                         # a parede, feita antes, ainda volta
        self.assertNotIn(("v", self.l.x + 1, self.z), self.l.paredes)

    def test_sem_dinheiro_nao_desfaz_venda(self):
        i = self.compra()
        self.constroi("vender", id=i)
        self.l.dinheiro = 0.0
        with self.assertRaises(Erro):
            self.pede("desfazer")
        self.assertNotIn(i, self.w.objetos)
        self.l.dinheiro = 5000.0
        self.pede("desfazer")
        self.assertIn(i, self.w.objetos)

    def test_duas_pessoas_na_casa(self):
        b, _ = self.w.criar_morador(ficha("Bia"))
        b.online, b.casa = True, self.m.casa
        i = self.compra()
        self.constroi("mover", b, id=i, x=self.l.x + 8, z=self.z, rot=0)
        antes = self.foto()
        with self.assertRaises(Erro):
            self.pede("desfazer")                     # não desfaz por cima do que a Bia mudou
        self.assertEqual(self.foto(), antes)
        self.pede("desfazer", b)
        self.assertEqual(self.w.objetos[i].x, self.l.x + 5)

    def test_lugar_ocupado_nao_muda_nada(self):
        b, _ = self.w.criar_morador(ficha("Bia"))
        b.online, b.casa = True, self.m.casa
        i = self.compra()
        self.constroi("vender", id=i)
        self.compra_de(b)
        antes = self.foto()
        with self.assertRaises(Erro):
            self.pede("desfazer")
        self.assertEqual(self.foto(), antes)
        self.pede("desfazer", b)
        self.pede("desfazer")
        self.assertIn(i, self.w.objetos)

    def compra_de(self, m):
        self.constroi("comprar", m, tipo="banco", x=self.l.x + 5, z=self.z, rot=0, cor=0)

    def test_parede_nao_volta_por_cima_de_movel(self):
        b, _ = self.w.criar_morador(ficha("Bia"))
        b.online, b.casa = True, self.m.casa
        self.parede(dx=6)
        self.parede(0, dx=6)
        self.compra_de(b)                             # o banco ocupa os dois lados
        antes = self.foto()
        with self.assertRaises(Erro):
            self.pede("desfazer")
        self.assertEqual(self.foto(), antes)

    def test_planta_guarda_o_estado_e_historico_acaba_ao_sair(self):
        i = self.compra(tipo="canteiro")
        self.w.objetos[i].est["f"] = "regado"
        self.constroi("vender", id=i)
        self.pede("desfazer")
        self.assertEqual(self.w.objetos[i].est["f"], "regado")
        self.w.sistemas["reforma"].saiu(self.m)
        with self.assertRaises(Erro):
            self.pede("desfazer")


if __name__ == "__main__":
    unittest.main()
