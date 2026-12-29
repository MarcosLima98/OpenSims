"""Usar o mesmo personagem em outro computador: um código curto, que vale uma vez e por pouco tempo, leva a ficha."""
import secrets
import time

from . import Sistema
from ..mundo import Erro

VALE = 600                                               # segundos
LETRAS = "23456789ABCDEFGHJKLMNPQRSTUVWXYZ"              # sem 0, 1, I e O, fáceis de confundir
agora = time.monotonic


class Mudanca(Sistema):
    nome = "mudanca"
    pedidos = {"codigo": "gerar"}

    def __init__(self, w):
        super().__init__(w)
        self.codigos = {}                                # código -> (id do morador, ficha, até quando); nunca é gravado

    def _limpar(self, id=None):
        self.codigos = {c: v for c, v in self.codigos.items() if v[2] > agora() and v[0] != id}

    def gerar(self, m, p):
        """A cidade só guarda o resumo da ficha; por isso quem pede manda a sua, e assim prova que é dele."""
        ficha = p.get("token")
        if not self.w.por_token(ficha):
            raise Erro("Não encontrei a ficha deste personagem.")
        self._limpar(m.id)
        self.codigos["".join(secrets.choice(LETRAS) for _ in range(8))] = (m.id, ficha, agora() + VALE)

    def usar(self, codigo):
        """Troca o código pela ficha."""
        self._limpar()
        c = "".join(x for x in codigo[:40].upper() if x.isalnum()) if isinstance(codigo, str) else ""
        if c not in self.codigos:
            raise Erro("Esse código não vale nesta cidade ou já venceu.")
        return self.codigos.pop(c)[1]

    def painel(self, m):
        for c, (id, _, ate) in self.codigos.items():
            if id == m.id and ate > agora():
                return {"codigo": f"{c[:4]}-{c[4:]}", "resta": int(ate - agora())}
        return None
