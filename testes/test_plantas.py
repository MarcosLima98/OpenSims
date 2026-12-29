import json
import unittest
from pathlib import Path

from servidor.mundo import CAT, Erro
from testes import test_reforma

PRONTAS = {p.stem: json.loads(p.read_text(encoding="utf-8")) for p in (Path(__file__).parent.parent / "jogo" / "plantas").glob("*.json")}


def virar(p):
    """Gira a planta meia volta, como o jogo faz nos lotes do outro lado da rua."""
    w, d = p["l"], p["p"]
    obs = []
    for t, x, z, r, c in p["objetos"]:
        o = CAT["objetos"][t]
        a, b = (o["d"], o["w"]) if r % 2 else (o["w"], o["d"])
        obs.append([t, w - x - a, d - z - b, (r + 2) % 4, c])
    return {**p, "objetos": obs, "pisos": [[w - 1 - x, d - 1 - z, t] for x, z, t in p["pisos"]],
            "paredes": [[o, w - x - (o == "h"), d - z - (o == "v"), t, c] for o, x, z, t, c in p["paredes"]]}


class TestPlantas(unittest.TestCase):
    setUp, pede = test_reforma.TestReforma.setUp, test_reforma.TestReforma.pede
    foto = test_reforma.TestReforma.foto

    def colar(self, planta, x=0, z=0, **k):
        self.pede("colar", planta=planta, x=x, z=z, **k)

    def test_casas_prontas_cabem_e_todos_os_moveis_sao_alcancados(self):
        self.assertGreaterEqual(len(PRONTAS), 3)
        w = self.w
        for nome, p in PRONTAS.items():
            for norte in (True, False):
                with self.subTest(nome, norte=norte):
                    self.m.casa = next(l.id for l in w.lotes.values() if l.tipo == "casa" and l.norte is norte and
                                       not [x for x in w.gente(l.id) if x is not self.m])
                    self.l = w.lotes[self.m.casa]
                    self.l.dinheiro = 9000.0
                    self.colar(p if norte else virar(p), limpar=True)
                    self.assertEqual(sorted(o.tipo for o in w.objetos.values() if o.lote == self.l.id), sorted(o[0] for o in p["objetos"]))
                    porta = (self.l.x + 7, self.l.z + 17 if norte else self.l.z - 2)
                    for o in w.objetos.values():
                        if o.lote == self.l.id and o.cat["acoes"]:
                            f, l = w.quadrados_uso(o)
                            self.assertTrue(w.rota(porta, f | l), (o.tipo, o.x - self.l.x, o.z - self.l.z))

    def test_trocar_e_desfazer_volta_a_casa_antiga(self):
        self.m.x, self.m.z = self.l.x + 5.5, self.l.z + 6.5
        antes = self.foto()
        self.colar(PRONTAS["ninho"], limpar=True)
        self.assertLess(self.l.dinheiro, antes["dinheiro"])
        self.assertFalse(self.l.contem(*self.m.quadrado()))
        self.pede("desfazer")
        self.assertEqual(self.foto(), antes)

    def test_sem_dinheiro_nada_muda(self):
        self.l.dinheiro = 10.0
        self.m.x, self.m.z = self.l.x + 5.5, self.l.z + 6.5
        antes, onde = self.foto(), (self.m.x, self.m.z)
        with self.assertRaises(Erro):
            self.colar(PRONTAS["quintal"], limpar=True)
        self.assertEqual(self.foto(), antes)
        self.assertEqual((self.m.x, self.m.z), onde)

    def test_copia_cobra_so_o_que_falta(self):
        z = self.z - self.l.z
        p = {"paredes": [["h", 0, 0, 1, 2], ["h", 1, 0, 3, 2]], "pisos": [[0, 0, "pedra"]], "objetos": [["vaso", 1, 0, 0, 3]]}
        antes, pr = self.l.dinheiro, CAT["precos"]
        self.colar(p, 5, z)
        self.assertEqual(antes - self.l.dinheiro, pr["parede"] + pr["janela"] + pr["piso"] + CAT["objetos"]["vaso"]["preco"])
        antes = self.l.dinheiro
        self.colar({**p, "objetos": []}, 5, z)
        self.assertEqual(antes, self.l.dinheiro)
        antes = self.foto()
        with self.assertRaises(Erro):                        # o vaso já está lá
            self.colar(p, 5, z)
        self.assertEqual(self.foto(), antes)

    def test_planta_com_coisa_de_mod(self):
        self.colar({"pisos": [[0, 0, "x:chao"], [1, 0, "pedra"]], "objetos": [["x:trono", 0, 0, 0, 0]]}, 5, self.z - self.l.z)
        self.assertEqual(self.l.pisos[self.l.x + 6, self.z], "pedra")

    def test_recusa_planta_estragada(self):
        antes = self.foto()
        for p in (None, [], {}, {"paredes": 3}, {"paredes": [[1, 2]]}, {"paredes": [["x", 0, 0, 1, 0]]}, {"paredes": [["h", 13, 0, 1, 0]]},
                  {"paredes": [["h", 0, 0, 9, 0]]}, {"pisos": [[0, 0, []]]}, {"pisos": [["a", 0, "pedra"]]}, {"objetos": [["fonte", 0, 0, 0, 0]]},
                  {"objetos": [["vaso", -1, 0, 0, 0]]}, {"objetos": [["vaso", 0, 0, 7, 0]]}, {"objetos": [["vaso", 0, 0, 0, 0]] * 500},
                  {"objetos": [["vaso", 0, 0, 0, 0]] * 2}):
            with self.subTest(p=str(p)[:60]):
                try:
                    self.colar(p, 5, self.z - self.l.z)
                except Erro:
                    pass
                else:
                    self.assertIn("[]]", str(p))             # piso desconhecido só fica de fora
                self.assertEqual(self.foto(), antes)


if __name__ == "__main__":
    unittest.main()
