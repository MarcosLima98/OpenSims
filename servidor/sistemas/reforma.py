"""Desfazer e refazer na reforma. Cada morador tem o próprio histórico, que dura enquanto ele está na cidade."""
from ..mundo import Erro, Objeto
from . import Sistema

MAXIMO = 50


class Mudou(Erro):
    """O passo não vale mais, porque a casa mudou depois dele."""


class Reforma(Sistema):
    nome = "reforma"
    pedidos = {"desfazer": "desfazer", "refazer": "refazer"}

    def __init__(self, mundo):
        super().__init__(mundo)
        self.feitos, self.desfeitos = {}, {}   # id do morador -> passos
        self.comprados, self.usados = set(), set()

    def saiu(self, m):
        self.feitos.pop(m.id, None)
        self.desfeitos.pop(m.id, None)

    def painel(self, m):
        return {"desfazer": len(self.feitos.get(m.id, ())), "refazer": len(self.desfeitos.get(m.id, ()))}

    def passo(self, dt, minutos):
        for i in self.comprados - self.usados:
            o = self.w.objetos.get(i)
            if o and o.uso:
                self.usados.add(i)

    def construiu(self, m, lote, antes, depois):
        """Guarda só o que mudou: chave -> (como era, como ficou)."""
        p = {"lote": lote.id, "dinheiro": depois["dinheiro"] - antes["dinheiro"]}
        for parte in ("paredes", "pisos", "relevo", "objetos"):
            a, d = antes[parte], depois[parte]
            p[parte] = {k: (a.get(k), d.get(k)) for k in {**a, **d} if a.get(k) != d.get(k)}
        p["telhado"] = (antes["telhado"], depois["telhado"])
        self.comprados |= {i for i, (a, _) in p["objetos"].items() if a is None}
        if p["paredes"] or p["pisos"] or p["relevo"] or p["objetos"] or antes["telhado"] != depois["telhado"]:
            self.feitos[m.id] = [*self.feitos.get(m.id, []), p][-MAXIMO:]
            self.desfeitos.pop(m.id, None)

    def desfazer(self, m, p):
        self._andar(m, self.feitos, self.desfeitos, 0, "Nada para desfazer.")

    def refazer(self, m, p):
        self._andar(m, self.desfeitos, self.feitos, 1, "Nada para refazer.")

    def _andar(self, m, de, para, lado, vazio):
        if de.get(m.id) and de[m.id][-1]["lote"] != m.casa:      # mudou de casa
            self.saiu(m)
        if not de.get(m.id):
            raise Erro(vazio)
        p = de[m.id][-1]
        try:
            self._aplicar(m, p, lado)
        except Mudou:
            de[m.id].pop()                                       # os outros passos continuam valendo
            raise
        para.setdefault(m.id, []).append(de[m.id].pop())

    def _aplicar(self, m, p, lado):
        """Leva o que o passo mudou para como era (0) ou como ficou (1). Ou muda tudo, ou não muda nada."""
        w = self.w
        lote = w.lotes[p["lote"]]
        agora = w.retrato(lote)
        for parte in ("paredes", "pisos", "relevo", "objetos"):
            for k, v in p[parte].items():
                tem, tinha = agora[parte].get(k), v[1 - lado]
                if parte == "objetos":                           # plantar ou regar não conta como mudança
                    tem, tinha = tem and tem[:-1], tinha and tinha[:-1]
                if tem != tinha:
                    raise Mudou("Isso já foi mudado de novo. Passei para o passo anterior.")
        if lote.telhado != p["telhado"][1 - lado]:
            raise Mudou("Isso já foi mudado de novo. Passei para o passo anterior.")
        for i, v in p["objetos"].items():
            if i in w.objetos and w.objetos[i].uso:
                raise Erro("Alguém está usando isso agora.")
            if lado == 0 and v[0] is None and i in self.usados:
                raise Mudou("Esse móvel já foi usado. Agora só dá para vender.")
        with w.obra(m, lote, conta=False):
            w.mexer(m, p["dinheiro"] if lado else -p["dinheiro"])
            self._por(lote, p, lado)

    def _por(self, lote, p, lado):
        w = self.w
        w.conferir_agua(lote, {q: v[lado] for q, v in p["pisos"].items()})
        lote.telhado = p["telhado"][lado]
        vivos = {i: w.objetos.pop(i, None) for i in p["objetos"]}
        for guarda, parte in ((lote.paredes, "paredes"), (lote.pisos, "pisos"), (lote.relevo, "relevo")):
            for k, v in p[parte].items():
                if v[lado] is None:
                    guarda.pop(k, None)
                else:
                    guarda[k] = list(v[lado]) if parte == "paredes" else v[lado]
        w.refazer()
        for a, v in p["paredes"].items():
            if v[lado]:
                w.conferir_muro(a)
        for i, v in p["objetos"].items():
            if v[lado]:
                tipo, x, z, rot, cor, andar, est = v[lado]
                w.por(lote, Objeto(i, tipo, x, z, rot, lote.id, cor, vivos[i].est if vivos[i] else dict(est), andar))
