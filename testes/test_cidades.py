import json
import os
import tempfile
import unittest
from pathlib import Path
from unittest import mock

from servidor import cidades, fichas
from servidor.mundo import Mundo


class TestCidades(unittest.TestCase):
    def setUp(self):
        d = tempfile.TemporaryDirectory()
        self.addCleanup(d.cleanup)
        self.p = Path(d.name) / "dados"
        casa = Path(d.name) / "casa"
        for alvo in (mock.patch.object(fichas, "CASA", casa), mock.patch.object(fichas, "ARQ", casa / "fichas.json")):
            alvo.start()
            self.addCleanup(alvo.stop)

    def test_criar_listar_renomear_e_abrir(self):
        self.assertEqual(cidades.listar(self.p), [])
        i = cidades.criar(self.p, "  Praia   do Sossego ")
        self.assertRegex(i, r"^praia-do-sossego-[0-9a-f]{6}$")
        self.assertEqual([(c["nome"], c["dia"], c["gente"], c["estragada"]) for c in cidades.listar(self.p)], [("Praia do Sossego", 1, [], False)])
        cidades.renomear(self.p, i, "Serra Azul")
        m = Mundo(self.p / f"{i}.json")
        m.gravar()                                          # o nome continua depois de jogar
        self.assertEqual(cidades.listar(self.p)[0]["nome"], "Serra Azul")
        self.assertNotEqual(cidades.criar(self.p, "Serra Azul"), i)
        for nome in ("", "   ", "\n"):
            with self.assertRaises(cidades.Falha):
                cidades.criar(self.p, nome)

    def test_cidade_de_antes_continua_e_arquivos_de_conversao_nao_aparecem(self):
        Mundo(self.p / "mundo.json").gravar()
        (self.p / "mundo.v1.json").write_bytes((self.p / "mundo.json").read_bytes())
        self.assertEqual([(c["id"], c["nome"]) for c in cidades.listar(self.p)], [("mundo", "Minha cidade")])
        self.assertEqual((cidades.lugar("mundo"), cidades.lugar("x-1")), ("local", "cidade:x-1"))

    def test_duplicar_leva_a_ficha_e_apagar_vai_para_a_lixeira(self):
        i = cidades.criar(self.p, "Vila")
        fichas.guardar(cidades.lugar(i), "segredo")
        n = cidades.duplicar(self.p, i)
        self.assertEqual(fichas.buscar(cidades.lugar(n)), "segredo")
        self.assertEqual({c["nome"] for c in cidades.listar(self.p)}, {"Vila", "Vila (cópia)"})
        cidades.apagar(self.p, i)
        self.assertEqual([c["id"] for c in cidades.listar(self.p)], [n])
        self.assertEqual(len(list((self.p / "lixeira").iterdir())), 1)

    def test_copias_nao_repetem_e_tem_limite(self):
        i = cidades.criar(self.p, "Vila")
        arq = self.p / f"{i}.json"
        cidades.copiar(arq)
        cidades.copiar(arq)
        self.assertEqual(len(cidades.copias(arq)), 1)
        mao = cidades.copiar(arq, mao=True)
        for n in range(cidades.GUARDAR + 3):
            cidades.renomear(self.p, i, f"Vila {n}")
            cidades.copiar(arq)
        self.assertEqual(len(cidades.copias(arq)), cidades.GUARDAR + 1)
        self.assertTrue(mao.exists())

    def test_voltar_guarda_a_atual_antes(self):
        i = cidades.criar(self.p, "Antes")
        arq = self.p / f"{i}.json"
        velha = cidades.copiar(arq).stem
        cidades.renomear(self.p, i, "Depois")
        cidades.voltar(self.p, i, velha)
        self.assertEqual(cidades.listar(self.p)[0]["nome"], "Antes")
        self.assertIn("Depois", [json.loads(c.read_text(encoding="utf-8"))["nome"] for c in cidades.copias(arq)])
        for ruim in ("../x", "nada", "20200101-000000"):
            with self.assertRaises(cidades.Falha):
                cidades.voltar(self.p, i, ruim)

    def test_voltar_para_a_copia_mais_velha_com_a_lista_cheia(self):
        i = cidades.criar(self.p, "Vila 0")
        arq = self.p / f"{i}.json"
        for n in range(1, cidades.GUARDAR + 1):
            cidades.copiar(arq)
            cidades.renomear(self.p, i, f"Vila {n}")
        cidades.voltar(self.p, i, cidades.copias(arq)[-1].stem)
        self.assertEqual(cidades.listar(self.p)[0]["nome"], "Vila 0")

    def test_arquivo_estragado_volta_sozinho(self):
        i = cidades.criar(self.p, "Vila")
        arq = self.p / f"{i}.json"
        self.assertEqual(cidades.conferir(arq), "")
        inteiro = arq.read_bytes()
        arq.write_bytes(inteiro[:len(inteiro) // 2])
        self.assertTrue(cidades.listar(self.p)[0]["estragada"])
        self.assertIsNone(cidades.copiar(arq))
        self.assertIn("Voltei para a cópia", cidades.conferir(arq))
        self.assertEqual(arq.read_bytes(), inteiro)
        self.assertEqual(len(list(self.p.glob("*.estragada-*.json"))), 1)
        self.assertEqual(len(cidades.listar(self.p)), 1)

    def test_nao_sai_da_pasta(self):
        for i in ("../fora", "a/b", "", "A", "..", "x.v1"):
            for f in (cidades.apagar, cidades.duplicar):
                with self.assertRaises(cidades.Falha):
                    f(self.p, i)


if __name__ == "__main__":
    unittest.main()
