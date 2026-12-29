"""Aparelhos quebram com o uso. Dá para consertar com a habilidade de oficina ou chamar um técnico."""
from ..mundo import Erro
from . import Sistema

PRECO, ESPERA = 45, 30                        # por aparelho e minutos até o técnico chegar


class Consertos(Sistema):
    nome = "consertos"
    pedidos = {"tecnico": "tecnico"}

    def __init__(self, mundo):
        super().__init__(mundo)
        self.chamadas = {}                    # lote -> minuto em que o técnico chega

    def abrir(self, dados, versao):
        self.chamadas = {int(k): v for k, v in dados.items()}

    def gravar(self):
        return self.chamadas or None

    def quebrados(self, lote):
        return [o for o in self.w.objetos.values() if o.lote == lote and o.est.get("f") == "quebrado"]

    def pode_usar(self, m, o, acao):
        if o.est.get("f") == "quebrado" and acao != "reparar":
            raise Erro(f"{o.cat['nome']}: está com defeito. Conserte antes de usar.")

    def usou(self, m, o, acao):
        q = o.cat.get("quebra")
        if not q or acao == "reparar" or o.id not in self.w.objetos or o.lote not in self.w.habitadas():
            return
        if self.v.sorte.random() < q:
            o.est["f"] = "quebrado"
            self.w.novos_obj.add(o.id)
            self.v.avisar_casa(o.lote, f"🔧 {o.cat['nome']}: quebrou! Clique para consertar ou chame um técnico na aba Casa.")
            if o.tipo in ("pia", "chuveiro"):
                self.w.sistemas["limpeza"].sujar(self.w.lotes[o.lote], *m.quadrado(), 1)

    def passo(self, dt, minutos):
        for l, quando in list(self.chamadas.items()):
            if self.w.minuto >= quando:
                del self.chamadas[l]
                for o in self.quebrados(l):
                    o.est["f"] = ""
                    self.w.novos_obj.add(o.id)
                self.v.avisar_casa(l, "🔧 O técnico passou e consertou tudo.")

    def tecnico(self, m, p):
        lote = self.w._meu_lote(m)
        n = len(self.quebrados(lote.id))
        if not n:
            raise Erro("Não tem nada quebrado.")
        if lote.id in self.chamadas:
            raise Erro("O técnico já está a caminho.")
        self.w.mexer(m, -PRECO * n)
        self.chamadas[lote.id] = self.w.minuto + ESPERA

    def painel(self, m):
        if m.casa is not None:
            q = self.quebrados(m.casa)
            return {"lista": [o.id for o in q], "preco": len(q) * PRECO, "vindo": m.casa in self.chamadas}
