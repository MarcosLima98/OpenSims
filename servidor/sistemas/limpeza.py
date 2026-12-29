"""Sujeira: cozinhar, tomar banho e trabalhar em casa deixam marcas no chão. Casa suja incomoda quem está nela."""
from ..caminho import ORTO
from ..mundo import Erro
from . import Sistema

POEIRA, AGUA, CINZA = 0, 1, 2
CHANCE = {"cozinhar": (0.3, POEIRA), "assar": (0.3, POEIRA), "lanche": (0.12, POEIRA), "pintar": (0.25, POEIRA), "montar": (0.3, POEIRA),
          "banho": (0.12, AGUA), "lavar": (0.08, AGUA)}
MAXIMO, INCOMODA = 8, 3
PRECO, ESPERA = 12, 20                        # pitangas por sujeira e minutos até a faxina chegar


class Limpeza(Sistema):
    nome = "limpeza"
    pedidos = {"faxina": "faxina"}

    def __init__(self, mundo):
        super().__init__(mundo)
        self.chamadas = {}                    # lote -> minuto em que a faxina chega
        self.conta, self.resta, self.dia = {}, 0.0, None

    def abrir(self, dados, versao):
        self.chamadas = {int(k): v for k, v in dados.items()}

    def gravar(self):
        return self.chamadas or None

    def sujeiras(self, lote):
        return [o for o in self.w.objetos.values() if o.lote == lote and o.tipo == "sujeira"]

    def sujar(self, lote, x, z, cor=POEIRA):
        """Suja o quadrado ou um vizinho livre, sem atravessar paredes."""
        w = self.w
        tem = {o.canto for o in self.sujeiras(lote.id)}
        if len(tem) >= MAXIMO:
            return
        perto = [(x, z)] + [(x + dx, z + dz) for dx, dz in ORTO if w.passa(x, z, dx, dz)]
        livres = [q for q in perto if q not in tem and lote.contem(*q) and w.existe(q) and q not in w.bloq]
        if livres:
            w.deixar(lote, "sujeira", *self.v.sorte.choice(livres), cor)

    def usou(self, m, o, acao):
        if acao == "limpar" and o.id in self.w.objetos:
            self.w.sumir(o)
            if "caprichoso" in m.tracos:
                m.nec["lazer"] = min(100.0, m.nec["lazer"] + 6)
        elif acao in CHANCE and o.lote in self.w.habitadas():
            chance, cor = CHANCE[acao]
            if self.v.sorte.random() < chance * (0.5 if "caprichoso" in m.tracos else 1):
                self.sujar(self.w.lotes[o.lote], *m.quadrado(), cor)

    def passo(self, dt, minutos):
        w = self.w
        self.resta -= minutos
        if self.resta > 0:
            return
        self.resta = 1.0
        self.conta = {}
        for o in w.objetos.values():
            if o.tipo == "sujeira":
                self.conta[o.lote] = self.conta.get(o.lote, 0) + 1
        dia = int((w.minuto - 480) // 1440)
        if self.dia is not None and dia != self.dia:
            for l in w.habitadas():                     # poeira do dia
                lote = w.lotes[l]
                chao = [q for q in lote.pisos if q not in w.bloq]
                if chao:
                    self.sujar(lote, *self.v.sorte.choice(chao))
        self.dia = dia
        for l, quando in list(self.chamadas.items()):
            if w.minuto >= quando:
                del self.chamadas[l]
                for o in self.sujeiras(l):
                    w.sumir(o)
                self.v.avisar_casa(l, "🧹 A faxina passou e deixou tudo limpo.")

    def viver(self, m, dt, minutos):
        if len(self.conta) == 0:
            return
        l = self.w.lote_em(*m.quadrado())
        n = self.conta.get(l.id, 0) if l else 0
        if n >= INCOMODA:
            m.nec["higiene"] = max(0.0, m.nec["higiene"] - 0.012 * n * minutos)
            m.nec["lazer"] = max(0.0, m.nec["lazer"] - 0.008 * n * minutos)

    def faxina(self, m, p):
        lote = self.w._meu_lote(m)
        n = len(self.sujeiras(lote.id))
        if not n:
            raise Erro("A casa já está limpa.")
        if lote.id in self.chamadas:
            raise Erro("A faxina já está a caminho.")
        self.w.mexer(m, -PRECO * n)
        self.chamadas[lote.id] = self.w.minuto + ESPERA

    def painel(self, m):
        if m.casa is not None:
            n = len(self.sujeiras(m.casa))
            return {"n": n, "preco": n * PRECO, "vindo": m.casa in self.chamadas}
