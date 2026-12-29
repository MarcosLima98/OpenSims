"""Laços: parentesco, namoro, casamento e separação. Romance é só entre adultos que não são parentes."""
from ..mundo import CAT, Erro
from . import Sistema
from .idade import MENORES, ORDEM

PARENTES = ("nenhum", "filho", "irmao", "pai", "par")      # o que alguém pode ser de quem está no controle
JUNTOS = ("namoro", "noivado", "casamento")
MULHERES = {"Zuleica Prado", "Nadir Campos", "Iracy Monteiro", "Lila Sampaio"}     # vizinhas sem "base" na aparência
NOMES = {(1, 0): ("mãe", "pai"), (2, 0): ("avó", "avô"), (3, 0): ("bisavó", "bisavô"),
         (0, 1): ("filha", "filho"), (0, 2): ("neta", "neto"), (0, 3): ("bisneta", "bisneto"),
         (1, 1): ("irmã", "irmão"), (2, 1): ("tia", "tio"), (1, 2): ("sobrinha", "sobrinho"), (2, 2): ("prima", "primo")}
PAR = {"namoro": ("namorada", "namorado"), "noivado": ("noiva", "noivo"), "casamento": ("esposa", "marido")}
AFINS = {(1, 0): ("sogra", "sogro"), (0, 1): ("enteada", "enteado"), (1, 1): ("cunhada", "cunhado")}
VIA_PAR = {(1, 0): ("madrasta", "padrasto"), (0, 1): ("nora", "genro"), (1, 1): ("cunhada", "cunhado")}
FESTA = 12.0                   # quem está a esta distância do casamento também aproveita


def _g(x):
    return 0 if x.ap.get("base", 0 if x.nome in MULHERES else 1) == 0 else 1


class Lacos(Sistema):
    nome = "lacos"
    pedidos = {"parentesco": "definir", "sair_de_casa": "sair_de_casa"}

    def __init__(self, mundo):
        super().__init__(mundo)
        self.pais = {}         # id -> ids dos pais; negativo é alguém de quem só se sabe que existiu
        self.par = {}          # id -> [id do par, "namoro", "noivado" ou "casamento"], nos dois sentidos
        self.ex = set()        # (id menor, id maior) de quem já se separou
        self.amor = {}         # (id menor, id maior) -> romance, de 0 a 100

    # ---------- cidade salva ----------
    def abrir(self, dados, versao):
        ha = self.w.moradores
        self.pais = {int(i): p for i, p in dados["pais"].items() if int(i) in ha and all(q < 0 or q in ha for q in p)}
        for a, b, estado in dados["pares"]:
            if a in ha and b in ha and estado in JUNTOS:
                self.par[a], self.par[b] = [b, estado], [a, estado]
        self.ex = {(a, b) for a, b in dados["ex"] if a in ha and b in ha}
        self.amor = {(a, b): v for a, b, v in dados["amor"] if a in ha and b in ha}

    def gravar(self):
        if not (self.pais or self.par or self.ex or self.amor):
            return None
        return {"pais": {str(i): p for i, p in self.pais.items()}, "pares": [[a, b, e] for a, (b, e) in self.par.items() if a < b],
                "ex": [list(k) for k in sorted(self.ex)], "amor": [[*k, round(v, 2)] for k, v in self.amor.items()]}

    # ---------- parentesco ----------
    def _acima(self, i, pais=None):
        """Antepassados de alguém e a que distância estão, com a própria pessoa em 0."""
        pais = self.pais if pais is None else pais
        r, fila = {i: 0}, [i]
        for x in fila:
            for p in pais.get(x, ()):
                if p not in r:
                    r[p] = r[x] + 1
                    fila.append(p)
        return r

    def grau(self, a, b, pais=None):
        """(passos de a até o antepassado comum, passos de b até ele), ou None se não têm o mesmo sangue."""
        x, y = self._acima(a, pais), self._acima(b, pais)
        return min(((x[k], y[k]) for k in x.keys() & y.keys()), key=lambda g: (sum(g), g), default=None)

    def parentes(self, a, b, pais=None):
        """Mesmo sangue, ou madrasta, padrasto, enteada e enteado, mesmo depois de uma separação."""
        if self.grau(a, b, pais):
            return True
        for x, y in ((a, b), (b, a)):
            juntos = {q for k in self.ex if x in k for q in k if q != x} | ({self.par[x][0]} if self.par.get(x, ("", ""))[1] == "casamento" else set())
            if any(0 in (self.grau(q, y, pais) or (1,)) for q in juntos if q != y):
                return True
        return False

    def rotulo(self, m, x):
        """O que x é de m, ou None."""
        par = self.par.get(m.id)
        if par and par[0] == x.id:
            return PAR[par[1]][_g(x)]
        g = self.grau(m.id, x.id)
        if g:
            return NOMES.get(g, ("parente",) * 2)[_g(x)]
        if par and par[1] == "casamento" and (g := self.grau(par[0], x.id)) in AFINS:
            return AFINS[g][_g(x)]
        dele = self.par.get(x.id)
        if dele and dele[1] == "casamento" and (g := self.grau(m.id, dele[0])) in VIA_PAR:
            return VIA_PAR[g][_g(x)]
        return "ex" if self._k(m.id, x.id) in self.ex else None

    @staticmethod
    def _k(a, b):
        return min(a, b), max(a, b)

    def _ligar(self, m, x, tipo):
        """Faz x ser filho, irmão, pai ou par de m. Confere tudo antes de mudar."""
        if tipo == "nenhum":
            return
        if tipo == "par":
            self._podem_amar(m, x)
            if m.id in self.par or x.id in self.par:
                raise Erro("Já existe um par nessa história.")
            self.par[m.id], self.par[x.id] = [x.id, "casamento"], [m.id, "casamento"]
            self.amor[self._k(m.id, x.id)] = 80.0
            return
        if self.parentes(m.id, x.id):
            raise Erro("Essas pessoas já são parentes.")
        pais = {i: list(p) for i, p in self.pais.items()}
        if tipo == "filho":
            par = self.par.get(m.id, (0, ""))
            dela = self.w.moradores.get(par[0])
            novos = [m.id] + ([dela.id] if par[1] == "casamento" and dela.mao == m.mao else [])
            conhecidos = [p for p in pais.get(x.id, ()) if p > 0]
            if conhecidos:
                novos = [m.id]
            if len(conhecidos) + len(novos) > 2:
                raise Erro(f"{x.nome} já tem mãe e pai.")
            self._trocar_pais(pais, x.id, conhecidos + novos)
        elif tipo == "pai":
            conhecidos = [p for p in pais.get(m.id, ()) if p > 0]
            if len(conhecidos) > 1:
                raise Erro(f"{m.nome} já tem mãe e pai.")
            self._trocar_pais(pais, m.id, conhecidos + [x.id])
        else:
            a, b = pais.get(m.id), pais.get(x.id)
            if a and b:
                raise Erro("Essas pessoas já têm famílias diferentes.")
            if not a and not b:
                a = pais[m.id] = [min([0, *(p for q in pais.values() for p in q)]) - 1]
            pais[m.id] = pais[x.id] = list(a or b)
        for i, ps in pais.items():
            for p in ps:
                if p > 0 and ORDEM.index(self.w.moradores[p].fase) <= ORDEM.index(self.w.moradores[i].fase) \
                        and p not in self.pais.get(i, ()):
                    raise Erro("Mãe e pai precisam estar em uma fase da vida depois da dos filhos.")
                if p > 0 and self.w.moradores[p].fase in MENORES:
                    raise Erro("Só gente adulta pode ser mãe ou pai.")
        if any(self.parentes(a, b, pais) for a, (b, _) in self.par.items()):
            raise Erro("Isso deixaria um casal parente.")
        self.pais = pais

    @staticmethod
    def _trocar_pais(pais, i, novos):
        """Os irmãos inteiros, que têm os mesmos pais, recebem a mesma mudança."""
        antes = pais.get(i)
        for q in [k for k, v in pais.items() if v == antes] if antes else [i]:
            pais[q] = list(novos)

    def nasceu(self, m, dados, quem=None):
        tipo = dados.get("parente", "nenhum")
        if not isinstance(tipo, str) or tipo not in PARENTES:
            raise Erro("Escolha um parentesco.")
        if quem:
            self.w.moradores[m.id] = m                   # as contas precisam achar a pessoa nova
            try:
                self._ligar(quem, m, tipo)
            finally:
                del self.w.moradores[m.id]

    def definir(self, m, p):
        """Para famílias de antes desta etapa: diz o que duas pessoas da mesma família são. Não volta atrás."""
        x = self.w.moradores.get(p.get("id")) if isinstance(p.get("id"), int) else None
        tipo = p.get("parente")
        if not x or x is m or x.npc or x.mao != m.mao:
            raise Erro("Essa pessoa não é da sua família.")
        if not isinstance(tipo, str) or tipo not in PARENTES[1:]:
            raise Erro("Escolha um parentesco.")
        if self.rotulo(m, x):
            raise Erro("O parentesco entre vocês já está definido.")
        self._ligar(m, x, tipo)

    # ---------- romance ----------
    def _podem_amar(self, m, x):
        if m.fase in MENORES or x.fase in MENORES:
            raise Erro("Romance é só entre adultos.")
        if self.parentes(m.id, x.id):
            raise Erro("Vocês são da mesma família.")

    def permite(self, m, tipo, acao=None, alvo=None):
        r = CAT["sociais"][acao].get("romance") if tipo == "social" else None
        if not r:
            return
        x = self.w.moradores[alvo]
        self._podem_amar(m, x)
        par, dele = self.par.get(m.id), self.par.get(x.id)
        estado = par[1] if par and par[0] == x.id else ""
        if estado not in r["estado"]:
            if estado:
                raise Erro("Vocês já passaram dessa parte.")
            if par:
                raise Erro(f"Você já tem um compromisso com {self.w.moradores[par[0]].nome}.")
            if dele:
                raise Erro(f"{x.nome} já tem um compromisso.")
            raise Erro("Vocês ainda não chegaram nessa parte.")
        if not estado and (par or dele):
            raise Erro(f"Você já tem um compromisso com {self.w.moradores[par[0]].nome}." if par else f"{x.nome} já tem um compromisso.")
        if self.amor.get(self._k(m.id, x.id), 0) < r.get("min", 0):
            raise Erro("Ainda falta romance entre vocês.")

    def fez(self, m, acao, alvo, certo):
        r = CAT["sociais"][acao].get("romance")
        if not r or not certo:
            return
        self.permite(m, "social", acao, alvo.id)         # algo pode ter mudado durante a conversa
        k = self._k(m.id, alvo.id)
        self.amor[k] = min(100.0, self.amor.get(k, 0.0) + r.get("mais", 0) * (0.7 + m.humor() / 170))
        vira = r.get("vira")
        if vira == "fim":
            return self._separar(m, alvo)
        if not vira:
            return
        self.par[m.id], self.par[alvo.id] = [alvo.id, vira], [m.id, vira]
        self.ex.discard(k)
        for a, b in ((m, alvo), (alvo, m)):
            self.v.balao(a, "💍" if vira != "namoro" else "💕")
            self.v.avisar(a, {"namoro": f"Você e {b.nome} estão namorando!", "noivado": f"Você e {b.nome} vão se casar!",
                              "casamento": f"Você e {b.nome} se casaram!"}[vira])
        if vira == "casamento":
            for x in self.w.moradores.values():
                if x.online and (x.x - m.x) ** 2 + (x.z - m.z) ** 2 < FESTA ** 2:
                    for n in ("lazer", "companhia"):
                        x.nec[n] = min(100.0, x.nec[n] + 35)
            self.contar({"casou": [m.id, alvo.id], "nomes": [m.nome, alvo.nome]})
        self.w.gravar()

    def _separar(self, m, x):
        casados = self.par[m.id][1] == "casamento"
        del self.par[m.id], self.par[x.id]
        k = self._k(m.id, x.id)
        self.amor[k] = min(self.amor.get(k, 0.0), 10.0)
        if casados:
            self.ex.add(k)
        for a, b in ((m, x), (x, m)):
            a.nec["companhia"] = max(0.0, a.nec["companhia"] - 30)
            a.nec["lazer"] = max(0.0, a.nec["lazer"] - 25)
            self.v.balao(a, "💔")
            self.v.avisar(a, f"Você e {b.nome} se separaram." if casados else f"Você e {b.nome} terminaram.")
        self.w.gravar()

    def vontades(self, m):
        """Casal que mora junto e está sem ninguém no controle se procura de vez em quando."""
        par = self.par.get(m.id)
        x = self.w.moradores.get(par[0]) if par else None
        if not m.solto or not x or not x.online or x.mao != m.mao or x.carro or x.pose == "deitar" or self.v.sorte.random() > 0.3:
            return []
        a = self.v.sorte.choice(["beijar", "abracar"])
        return [(1.5 * self.v._valor(m, CAT["sociais"][a]["nec"]) + 2000, "social", a, x.id)]

    # ---------- casa ----------
    def _pode_sair(self, m):
        return m.casa is not None and any(x.mao != m.mao for x in self.w.gente(m.casa))

    def sair_de_casa(self, m, p):
        """Quem divide a casa com outro jogador leva a própria família e a sua parte do dinheiro para uma casa vaga."""
        w = self.w
        if not self._pode_sair(m):
            raise Erro("Você não divide a casa com outra família.")
        nova = next((l for l in w.lotes.values() if l.tipo == "casa" and not w.gente(l.id)), None)
        if not nova:
            raise Erro("Não há casa vaga na cidade agora.")
        familia, antiga = w.familia(m), w.lotes[m.casa]
        if any(x.carro for x in familia):
            raise Erro("Saiam do carro primeiro.")
        parte = antiga.dinheiro * len(familia) / len(w.gente(antiga.id))
        antiga.dinheiro -= parte
        nova.dinheiro += parte
        nova.nome = f"Casa de {w.moradores[m.mao].nome}"
        for i, x in enumerate(familia):
            for t in list(x.fila):
                self.v.cancelar(x, t.id)
            x.casa = nova.id
            w.por_na_calcada(x)
            x.x += i % 5 - 2
            self.v.eventos.append((None, ["mor", x.publico()]))
        w.sujo_lotes.update((antiga.id, nova.id))
        w.gravar()

    # ---------- o que o jogador vê ----------
    def _arvore(self, m):
        """Todos ligados a m por sangue ou por par, dos mais próximos aos mais distantes."""
        viz = {}
        def liga(a, b):
            viz.setdefault(a, set()).add(b)
            viz.setdefault(b, set()).add(a)
        for i, ps in self.pais.items():
            for q in ps:
                liga(i, q)
        for a, (b, _) in self.par.items():
            liga(a, b)
        fila, vistos = [m.id], {m.id}
        for i in fila:
            for j in sorted(viz.get(i, ()), reverse=True):
                if j not in vistos and len(vistos) < 60:
                    vistos.add(j)
                    fila.append(j)
        return fila

    def painel(self, m):
        w, ids = self.w, self._arvore(m)
        gente = []
        for i in ids:
            if i < 0:
                continue
            x = w.moradores[i]
            gente.append({"id": i, "nome": x.nome, "fase": x.fase, "pais": [p for p in self.pais.get(i, ()) if p in ids],
                          "par": self.par.get(i), "e": "você" if x is m else self.rotulo(m, x)})
        dentro = {g["id"] for g in gente}
        outros = {x.id: r for x in w.moradores.values() if x.id not in dentro and (r := self.rotulo(m, x))}
        return {"arvore": gente, "par": self.par.get(m.id), "outros": outros, "sair": self._pode_sair(m),
                "amor": {b if a == m.id else a: round(v) for (a, b), v in self.amor.items() if m.id in (a, b) and v >= 1}}
