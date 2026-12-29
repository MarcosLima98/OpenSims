"""Tarefas da casa: quem é da família e está sem ninguém no controle apaga fogo, conserta e limpa por conta própria."""
from . import Sistema
from .idade import sabe

ORDEM = {"fogo": "apagar", "quebrado": "reparar", "sujeira": "limpar"}
CANSADO = 25                   # com alguma necessidade abaixo disso, a pessoa cuida de si primeiro


class Tarefas(Sistema):
    nome = "tarefas"

    def vontade(self, m):
        lote = self.w.lotes.get(m.casa)
        if not m.solto or not lote or not lote.contem(*m.quadrado()):
            return None
        feitas = {t.alvo for x in self.w.gente(m.casa) for t in x.fila if t.tipo == "obj"}
        # a higiene não conta: pode estar baixa justamente porque o chuveiro quebrou
        disposta = all(v >= CANSADO for n, v in m.nec.items() if n != "higiene")
        melhor = None
        for o in self.w.objetos.values():
            que = "quebrado" if o.est.get("f") == "quebrado" else o.tipo
            if o.lote != m.casa or que not in ORDEM or not sabe(m.fase, ORDEM[que]) or o.id in feitas or que != "fogo" and not disposta:
                continue
            chave = (list(ORDEM).index(que), o.andar != m.andar, abs(o.x - m.x) + abs(o.z - m.z))
            if melhor is None or chave < melhor[0]:
                melhor = chave, ORDEM[que], o.id
        return melhor and melhor[1:]
