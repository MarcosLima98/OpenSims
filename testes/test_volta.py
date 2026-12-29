import asyncio
import unittest
from unittest import mock

from servidor.mundo import Erro, Mundo
from servidor.sistemas import mudanca
from servidor.vida import Vida
from testes import test_jogo
from testes.test_jogo import Cliente, ficha


class TestCodigo(unittest.TestCase):
    def setUp(self):
        self.w = Mundo()
        Vida(self.w)
        self.s = self.w.sistemas["mudanca"]
        self.m, self.token = self.w.criar_morador(ficha("Ana"))

    def codigo(self):
        self.s.gerar(self.m, {"token": self.token})
        return self.s.painel(self.m)["codigo"]

    def test_codigo_vale_uma_vez_e_aceita_minusculas_e_espacos(self):
        c = self.codigo()
        self.assertRegex(c, r"^[2-9A-Z]{4}-[2-9A-Z]{4}$")
        self.assertEqual(self.s.usar(" " + c.lower().replace("-", " ")), self.token)
        self.assertIsNone(self.s.painel(self.m))
        with self.assertRaises(Erro):
            self.s.usar(c)

    def test_codigo_vence(self):
        with mock.patch.object(mudanca, "agora", return_value=100.0) as t:
            c = self.codigo()
            t.return_value = 100.0 + mudanca.VALE + 1
            self.assertIsNone(self.s.painel(self.m))
            with self.assertRaises(Erro):
                self.s.usar(c)

    def test_codigo_novo_cancela_o_anterior(self):
        a, b = self.codigo(), self.codigo()
        with self.assertRaises(Erro):
            self.s.usar(a)
        self.assertEqual(self.s.usar(b), self.token)

    def test_so_quem_tem_a_ficha_gera(self):
        for t in (None, 3, [], "", "outra"):
            with self.assertRaises(Erro):
                self.s.gerar(self.m, {"token": t})
        for c in (None, 3, [], {}, "", "é" * 8, "x" * 5000):
            with self.assertRaises(Erro):
                self.s.usar(c)

    def test_codigo_nao_vai_para_a_cidade_salva(self):
        self.codigo()
        self.assertIsNone(self.s.gravar())


class TestVolta(unittest.IsolatedAsyncioTestCase):
    asyncSetUp = test_jogo.TestRede.asyncSetUp
    asyncTearDown = test_jogo.TestRede.asyncTearDown

    async def entrar(self, p):
        c = Cliente()
        await c.abrir(self.porta)
        c.envia(p)
        return c, (await c.ate("mundo"))[1]

    async def test_volta_depois_de_cair(self):
        a, d = await self.entrar(ficha("Ana"))
        a.w.transport.abort()
        _, d2 = await self.entrar({"t": "entrar", "token": d["token"], "vez": d["vez"]})
        self.assertEqual(d2["voce"], d["voce"])

    async def test_volta_mesmo_se_a_cidade_nao_notou_a_queda(self):
        _, d = await self.entrar(ficha("Ana"))           # a conexão velha continua aberta, sem ninguém do outro lado
        _, d2 = await self.entrar({"t": "entrar", "token": d["token"], "vez": d["vez"]})
        self.assertEqual(d2["voce"], d["voce"])
        self.assertNotEqual(d2["vez"], d["vez"])

    async def test_outro_computador_com_codigo_e_o_antigo_nao_toma_de_volta(self):
        a, d = await self.entrar(ficha("Ana"))
        a.envia({"t": "codigo", "token": d["token"]})
        c = (await a.ate("eu", lambda m: m[1]["sis"].get("mudanca")))[1]["sis"]["mudanca"]["codigo"]
        b, d2 = await self.entrar({"t": "entrar", "codigo": c})
        self.assertEqual((d2["voce"], d2["token"]), (d["voce"], d["token"]))
        self.assertIn("outra janela", (await a.ate("erro"))[1])
        volta = Cliente()                                # o primeiro computador tenta voltar sozinho
        await volta.abrir(self.porta)
        volta.envia({"t": "entrar", "token": d["token"], "vez": d["vez"]})
        self.assertIn("outro computador", (await volta.ate("erro"))[1])
        b.envia({"t": "chat", "texto": "continuo aqui"})
        self.assertEqual((await b.ate("chat"))[3], "continuo aqui")
        _, d3 = await self.entrar({"t": "entrar", "token": d["token"]})   # abrir o jogo de novo é escolha da pessoa
        self.assertEqual(d3["voce"], d["voce"])

    async def test_codigo_errado_deixa_tentar_de_novo(self):
        c = Cliente()
        await c.abrir(self.porta)
        c.envia({"t": "entrar", "codigo": "AAAA-AAAA"})
        self.assertIn("código", (await c.ate("erro"))[1])
        c.envia(ficha("Bia"))
        self.assertTrue((await c.ate("mundo"))[1]["voce"])


if __name__ == "__main__":
    unittest.main()
