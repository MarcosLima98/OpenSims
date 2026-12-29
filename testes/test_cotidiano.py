import math
import random
import unittest

from servidor.mundo import Erro, Mundo
from servidor.sistemas.cotidiano import AFAZERES, PLANTAS, SONO
from servidor.vida import Vida
from testes.test_jogo import ficha


class Cotidiano(unittest.TestCase):
    def setUp(self):
        self.w = Mundo()
        self.v = Vida(self.w, random.Random(4))
        self.c = self.w.sistemas["cotidiano"]
        self.vizinhos = [m for m in self.w.moradores.values() if m.npc]

    def rodar(self, minutos, ver=lambda: None):
        for _ in range(int(minutos * 5)):
            self.v.passo(0.2)
            self.v.eventos.clear()
            ver()

    def hora(self, h):
        self.w.minuto = h * 60.0
        for m in self.vizinhos:
            m.nec = dict.fromkeys(m.nec, 90.0)

    def test_manha_cuida_da_frente_de_casa(self):
        self.hora(6)
        feitos = set()

        def ver():
            for m in self.vizinhos:
                t = m.fila[0] if m.fila else None
                if t and t.tipo in ("varrer", "regar_frente", "cafe_na_porta") and t.fase == "vivendo":
                    feitos.add(t.tipo)
                    l = self.w.lotes[m.casa]
                    self.assertTrue(l.x <= m.x < l.x + 14 and l.z - 3 <= m.z < l.z + 19)
                    self.assertEqual((m.pose, m.icone), (AFAZERES[t.tipo]["pose"], AFAZERES[t.tipo]["icone"]))
        self.rodar(90, ver)
        self.assertGreaterEqual(len(feitos), 2)

    def test_rega_uma_planta_de_verdade(self):
        for m in self.vizinhos:
            self.hora(7)
            for t in list(m.fila):
                self.v.cancelar(m, t.id)
            self.v.pedir(m, "regar_frente", sozinho=True)
            t = m.fila[0]
            t.destino = self.c._lugar(m, "planta")
            for _ in range(900):
                self.v.passo(0.2)
                if t.fase == "vivendo" or t not in m.fila:
                    break
            self.assertEqual(t.fase, "vivendo", m.nome)
            x, z = m.x + math.sin(m.rot), m.z + math.cos(m.rot)
            self.assertTrue(any(o.tipo in PLANTAS and o.lote == m.casa and math.hypot(o.x + 0.5 - x, o.z + 0.5 - z) < 0.3
                                for o in self.w.objetos.values()), m.nome)

    def test_roda_junta_gente_em_lugares_diferentes(self):
        self.hora(19)
        maior = 0

        def ver():
            nonlocal maior
            juntos = [m for m in self.vizinhos if self.c._chegou(m.id)]
            maior = max(maior, len(juntos))
            self.assertEqual(len({m.quadrado() for m in juntos}), len(juntos))
        self.rodar(120, ver)
        self.assertGreaterEqual(maior, 3)

    def test_roda_termina(self):
        self.hora(19)
        self.rodar(60)
        self.assertIsNotNone(self.c.roda)
        self.w.minuto = 3 * 60.0 + 1440
        self.rodar(1)
        self.assertIsNone(self.c.roda)
        self.assertFalse([m for m in self.vizinhos if m.fila and m.fila[0].tipo == "roda"])

    def test_dorme_de_noite_e_acorda_de_manha(self):
        self.hora(23)
        self.rodar(4 * 60)
        dormindo = [m for m in self.vizinhos if m.pose == "deitar"]
        self.assertGreaterEqual(len(dormindo), len(self.vizinhos) - 1)
        self.rodar(6 * 60)
        self.assertFalse([m for m in self.vizinhos if m.pose == "deitar"])
        self.assertEqual(SONO[0], (0, 6))

    def test_para_o_que_faz_para_conversar(self):
        self.hora(9)
        ana, _ = self.w.criar_morador(ficha("Ana"))
        ana.online, ana.autonomia = True, False
        z = self.vizinhos[0]
        for t in list(z.fila):
            self.v.cancelar(z, t.id)
        z.trab = None
        q = self.c._lugar(z, "jardim")
        z.x, z.z = q[0] + 0.5, q[1] + 0.5
        self.v.pedir(z, "ler_fora", destino=q, sozinho=True)
        self.rodar(1)
        self.assertEqual(z.fila[0].fase, "vivendo")
        ana.x, ana.z = z.x + 1, z.z
        self.v._comecar_social(ana, self._conversa(ana, z), z)
        self.assertFalse(z.fila)

    def _conversa(self, a, b):
        self.v.pedir(a, "social", "conversar", b.id)
        return a.fila[0]

    def test_jogador_nao_usa(self):
        ana, _ = self.w.criar_morador(ficha("Ana"))
        ana.online = True
        with self.assertRaises(Erro):
            self.v.pedir(ana, "varrer", destino=ana.quadrado())
