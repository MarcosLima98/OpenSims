"""Conta da casa: chega a cada três dias. Sem pagar, vem multa e a energia é cortada."""
from ..mundo import Erro
from . import Sistema

INTERVALO, PRAZO, TAXA, FIXO, MULTA = 3, 2, 0.02, 8, 0.1      # dias, dias, parte do preço dos móveis, pitangas, parte da conta


class Contas(Sistema):
    nome = "contas"
    pedidos = {"pagar_conta": "pagar", "debito": "debito"}

    def __init__(self, mundo):
        super().__init__(mundo)
        self.casas = {}                       # lote -> conta
        self.dia = None

    def abrir(self, dados, versao):
        self.casas = {int(k): v for k, v in dados.items()}

    def gravar(self):
        return self.casas

    def hoje(self):
        return int((self.w.minuto - 480) // 1440)      # a conta chega às 8h

    def valor(self, lote):
        return round(FIXO + TAXA * sum(o.cat["preco"] for o in self.w.objetos.values() if o.lote == lote))

    def passo(self, dt, minutos):
        dia = self.hoje()
        for l in self.w.habitadas():
            c = self.casas.setdefault(l, {"divida": 0, "prox": dia + INTERVALO, "venc": 0, "auto": False, "cortada": False, "visto": dia})
            if c["visto"] != dia:
                longe = dia - c["visto"] - 1            # dias em que ninguém da casa jogou não contam
                c["prox"], c["venc"], c["visto"] = c["prox"] + longe, c["venc"] + longe, dia
                self._virou(l, c, dia)
        if dia != self.dia:
            self.dia = dia
            for l in [l for l in self.casas if not any(not m.npc for m in self.w.gente(l))]:
                del self.casas[l]                       # a família se mudou

    def _virou(self, l, c, dia):
        if c["divida"] and dia > c["venc"] and not c["cortada"]:
            c["divida"] += max(1, round(c["divida"] * MULTA))
            c["cortada"] = True
            self.v.avisar_casa(l, "🔌 A conta venceu e a energia foi cortada. Pague na aba Casa para religar.")
        if dia >= c["prox"]:
            v = self.valor(l)
            if not c["divida"]:
                c["venc"] = dia + PRAZO
            c["divida"] += v
            c["prox"] = dia + INTERVALO
            if c["auto"] and self.w.lotes[l].dinheiro >= c["divida"]:
                self.v.avisar_casa(l, f"🧾 Conta da casa paga no débito automático: {c['divida']} pitangas.")
                self._quitar(l, c)
            else:
                self.v.avisar_casa(l, f"🧾 Chegou a conta da casa: {v} pitangas. Pague na aba Casa em até {PRAZO} dias.")

    def _quitar(self, l, c):
        self.w.lotes[l].dinheiro -= c["divida"]
        c["divida"], c["cortada"] = 0, False

    def _conta(self, m):
        c = self.casas.get(m.casa)
        if not c:
            raise Erro("Você ainda não tem conta para pagar.")
        return c

    def pagar(self, m, p):
        c = self._conta(m)
        if not c["divida"]:
            raise Erro("Está tudo pago.")
        if self.w.saldo(m) < c["divida"]:
            raise Erro("Faltam pitangas para isso.")
        self._quitar(m.casa, c)

    def debito(self, m, p):
        self._conta(m)["auto"] = p.get("v") is True

    def pode_usar(self, m, o, acao):
        if o.cat.get("eletrico") and acao != "reparar" and self.casas.get(o.lote, {}).get("cortada"):
            raise Erro("A energia desta casa foi cortada.")

    def painel(self, m):
        c = self.casas.get(m.casa)
        if c:
            return {"divida": c["divida"], "vence": c["venc"] - self.hoje(), "prox": c["prox"] - self.hoje(), "auto": c["auto"],
                    "cortada": c["cortada"]}
