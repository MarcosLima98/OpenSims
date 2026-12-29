"""Incêndio e roubo. Só acontecem com alguém da casa no jogo, nunca nos primeiros dias, e a família pode desligar."""
from ..caminho import ORTO
from ..mundo import AGUA, MURO, Erro
from ..vida import nivel
from . import Sistema

CALMA = 3                                     # dias sem perigo em casa nova
CHANCE_FOGO = {"cozinhar": 0.03, "assar": 0.03}
MAX_FOGO, ESPALHA, QUEIMA = 8, 0.045, 25       # focos, chance por minuto e minutos até perder um móvel
BOMBEIROS, COM_ALARME = 40, 12                # minutos até chegarem
CHANCE_ROUBO = 0.05                           # por noite
SEGURO = 0.5


class Perigos(Sistema):
    nome = "perigos"
    pedidos = {"imprevistos": "imprevistos"}

    def __init__(self, mundo):
        super().__init__(mundo)
        self.casas = {}                       # lote -> {"desde", "liga", "noite"}
        self.fogo = {}                        # lote -> minutos desde que começou
        self.resta = 0.0

    def abrir(self, dados, versao):
        self.casas = {int(k): v for k, v in dados["casas"].items()}
        self.fogo = {int(k): v for k, v in dados["fogo"].items()}

    def gravar(self):
        return {"casas": self.casas, "fogo": self.fogo}

    def _casa(self, l):
        return self.casas.setdefault(l, {"desde": self.w.minuto, "liga": True, "noite": self._noite()})

    def _noite(self):
        return int((self.w.minuto - 120) // 1440)      # vira às 2h

    def _pode(self, l):
        c = self._casa(l)
        return c["liga"] and self.w.minuto - c["desde"] >= CALMA * 1440

    def tem_alarme(self, l):
        return any(o.lote == l and o.tipo == "alarme" for o in self.w.objetos.values())

    # ---------- incêndio ----------
    def usou(self, m, o, acao):
        w = self.w
        if acao == "apagar" and o.id in w.objetos:
            for f in self._focos(o.lote):                # apaga também o que está encostado
                if f.andar == o.andar and abs(f.x - o.x) + abs(f.z - o.z) <= 1:
                    w.sumir(f)
            if not self._focos(o.lote):
                self._parar(o.lote)
                self.v.avisar_casa(o.lote, "🧯 O fogo foi apagado!")
        elif acao in CHANCE_FOGO and o.lote in w.habitadas() and o.lote not in self.fogo and self._pode(o.lote):
            if self.v.sorte.random() < CHANCE_FOGO[acao] * max(0.0, 1 - nivel(m.hab["culinaria"]) / 6):
                self.acender(o)

    def acender(self, o):
        self.w.deixar(self.w.lotes[o.lote], "fogo", *o.canto)
        self.fogo[o.lote] = 0.0
        self.v.avisar_casa(o.lote, "🔥 Fogo na casa! Clique nas chamas para apagar. " + (
            "O alarme já chamou os bombeiros." if self.tem_alarme(o.lote) else "Os bombeiros foram chamados, mas demoram."))

    def _focos(self, l):
        return [o for o in self.w.objetos.values() if o.lote == l and o.tipo == "fogo"]

    def _parar(self, l):
        for o in self._focos(l):
            self.w.sumir(o)
        for o in self.w.objetos.values():
            if o.lote == l:
                o.est.pop("q", None)                    # o próximo incêndio começa do zero
        self.fogo.pop(l, None)

    def _queimar(self, l, em_casa):
        """Um minuto de incêndio. Com a família fora do jogo, nada se perde até os bombeiros chegarem."""
        w, sorte, lote = self.w, self.v.sorte, self.w.lotes[l]
        focos = self._focos(l)
        if not focos:
            return self._parar(l)
        self.fogo[l] += 1
        if self.fogo[l] >= (COM_ALARME if self.tem_alarme(l) else BOMBEIROS):
            self._parar(l)
            return self.v.avisar_casa(l, "🚒 Os bombeiros chegaram e apagaram o fogo.")
        if not em_casa:
            return
        onde = {o.canto for o in focos}
        for x, z in list(onde):
            if len(onde) < MAX_FOGO and sorte.random() < ESPALHA:
                viz = [(x + dx, z + dz) for dx, dz in ORTO if w.passa(x, z, dx, dz)]
                viz = [q for q in viz if q not in onde and lote.contem(*q) and w.existe(q) and w.bloq.get(q) not in (AGUA, MURO)]
                if viz:
                    q = sorte.choice(viz)
                    onde.add(q)
                    w.deixar(lote, "fogo", *q)
        for o in [o for o in w.objetos.values() if o.lote == l and not o.cat.get("solto") and onde & set(o.quadrados())]:
            o.est["q"] = o.est.get("q", 0) + 1
            if o.est["q"] >= QUEIMA:
                w.sumir(o)
                w.sistemas["limpeza"].sujar(lote, *o.canto, 2)
                self._seguro(l, o, "O fogo destruiu")

    def _seguro(self, l, o, frase):
        paga = round(o.cat["preco"] * SEGURO)
        self.w.lotes[l].dinheiro += paga
        self.v.avisar_casa(l, f"{frase}: {o.cat['nome']}. O seguro pagou {paga} pitangas.")

    # ---------- roubo ----------
    def _roubar(self, l):
        w = self.w
        if self.v.sorte.random() >= CHANCE_ROUBO:
            return
        if self.tem_alarme(l):
            return self.v.avisar_casa(l, "🚨 O alarme tocou de madrugada e espantou um ladrão.")
        op = [o for o in w.objetos.values() if o.lote == l and not o.uso and 60 <= o.cat["preco"] <= 400 and o.cat.get("cat") in ("lazer", "decoracao", "cozinha")]
        if op:
            o = self.v.sorte.choice(op)
            w.sumir(o)
            self._seguro(l, o, "🕵️ Um ladrão entrou de madrugada e levou")

    def passo(self, dt, minutos):
        self.resta -= minutos
        if self.resta > 0:
            return
        self.resta = 1.0
        em_casa = self.w.habitadas()
        for l in list(self.fogo):
            self._queimar(l, l in em_casa)
        noite = self._noite()
        for l in em_casa:
            c = self._casa(l)
            if c["noite"] != noite:
                c["noite"] = noite
                if self._pode(l):
                    self._roubar(l)

    def imprevistos(self, m, p):
        self._casa(self.w._meu_lote(m).id)["liga"] = p.get("v") is True

    def painel(self, m):
        if m.casa is not None:
            return {"liga": self._casa(m.casa)["liga"], "alarme": self.tem_alarme(m.casa), "fogo": m.casa in self.fogo}
