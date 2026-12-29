"""Carreiras: contratação, turnos, reconhecimento, promoções e especialização."""
from .mundo import CAT, Erro

COMUNS = 4                     # níveis antes de escolher o caminho
ATRASO = 45


def carreira(m):
    return CAT["carreiras"].get(m.trab["c"]) if m.trab else None


def degraus(c, ramo):
    return c["niveis"] + (c["ramos"][ramo]["niveis"] if ramo in c["ramos"] else [])


def cargo(m):
    c = carreira(m)
    if not c:
        return None
    d = degraus(c, m.trab["r"])
    return d[min(m.trab["n"], len(d) - 1)]


def em_turno(c, minuto, margem=0):
    dia, h = int(minuto // 1440), (minuto % 1440) / 60
    return dia % 7 not in c["folgas"] and c["turno"][0] - margem / 60 <= h < c["turno"][1]


class Carreira:
    """Parte da Vida que cuida do trabalho."""

    def emprego(self, m, p):
        op, t = p.get("op"), m.trab
        if op == "entrar":
            k = p.get("carreira")
            c = CAT["carreiras"].get(k) if isinstance(k, str) else None
            if not c:
                raise Erro("Essa vaga não existe.")
            if t and t["c"] == k:
                raise Erro("Você já trabalha aí.")
            self._parar_trabalho(m)
            if t:
                m.hist[t["c"]] = [t["n"], t["r"]]
            n, r = m.hist.get(k, [0, None])
            if r not in c["ramos"]:
                n, r = min(n, COMUNS - 1), None
            m.trab = {"c": k, "n": max(0, n - 1) if n else 0, "r": r if n - 1 >= COMUNS else None, "p": 30.0,
                      "ritmo": "normal", "auto": True, "dia": int(self.w.minuto // 1440), "min": 0.0, "aviso": -1}
            self._missao(m)
            self.balao(m, "🎉")
            self.avisar(m, f"Contrato assinado: {cargo(m)['nome']}. Seu turno é das {c['turno'][0]}h às {c['turno'][1]}h.")
            return
        c = carreira(m)
        if not c:
            raise Erro("Você está sem emprego.")
        if op == "sair":
            self._parar_trabalho(m)
            m.hist[t["c"]] = [t["n"], t["r"]]
            m.planos = [q for q in m.planos if not q.get("trab")]
            m.trab = None
        elif op == "ritmo":
            if not isinstance(p.get("v"), str) or p["v"] not in CAT["ritmos"]:
                raise Erro("Pedido inválido.")
            t["ritmo"] = p["v"]
        elif op == "auto":
            t["auto"] = p.get("v") is True
        elif op == "ramo":
            if t["n"] != COMUNS - 1 or t["r"] or not isinstance(p.get("v"), str) or p["v"] not in c["ramos"]:
                raise Erro("Esse caminho não está disponível agora.")
            t["r"] = p["v"]
            self.avisar(m, f"Caminho escolhido: {c['ramos'][p['v']]['nome']}.")
            self._promover(m)
        elif op == "ir":
            self.pedir(m, "trabalho")
        else:
            raise Erro("Pedido inválido.")

    def _parar_trabalho(self, m):
        for t in [t for t in m.fila if t.tipo == "trabalho"]:
            self.cancelar(m, t.id)

    def _missao(self, m):
        """Encomenda do dia ligada à carreira."""
        c = carreira(m)
        m.planos = [p for p in m.planos if not p.get("trab")]
        if c and c["missoes"]:
            a = self.sorte.choice(c["missoes"])
            m.planos.append({"acao": a, "meta": 1, "feito": 0, "premio": 20 + 8 * m.trab["n"], "trab": True})

    def _reconhecer(self, m, v):
        """Muda o reconhecimento e cuida de promoção e rebaixamento."""
        t, c = m.trab, carreira(m)
        t["p"] = max(0.0, min(100.0, t["p"] + v))
        if t["p"] >= 100:
            self._promover(m)
        elif t["p"] <= 0 and v < 0:
            if t["n"] > 0:
                t["n"] -= 1
                if t["n"] < COMUNS:
                    t["r"] = None
                t["p"] = 50.0
                self.avisar(m, f"Muitas faltas. Seu cargo voltou para {cargo(m)['nome']}.")
            else:
                t["p"] = 10.0
                self.avisar(m, f"{c['nome']}: última chance! Apareça no próximo turno.")

    def _promover(self, m):
        t, c = m.trab, carreira(m)
        d = degraus(c, t["r"])
        if t["p"] < 100 or t["n"] >= COMUNS + 2:
            return
        if t["n"] == COMUNS - 1 and not t["r"]:
            if t["aviso"] != "ramo":
                t["aviso"] = "ramo"
                self.avisar(m, "Hora de escolher um caminho na carreira. Veja a aba Trabalho.")
            return
        prox = d[t["n"] + 1]
        if int(m.hab[c["hab"]]) < prox["pede"]:
            if t["aviso"] != "hab":
                t["aviso"] = "hab"
                self.avisar(m, f"Falta {CAT['habilidades'][c['hab']]['nome']} nível {prox['pede']} para a promoção.")
            return
        t["n"] += 1
        t["p"], t["aviso"] = 20.0, -1
        bonus = prox["hora"] * 3
        self.w.mexer(m, bonus)
        self.balao(m, "🏅")
        self.avisar(m, f"Promoção! Agora seu cargo é {prox['nome']}. Bônus de {bonus} pitangas.")

    # ---------- turno ----------
    def passo_trabalho(self, m, minutos):
        c, t = carreira(m), m.trab
        if not c:
            return
        w = self.w
        dia, h = int(w.minuto // 1440), (w.minuto % 1440) / 60
        ini, fim = c["turno"]
        if t["dia"] != dia:
            t["dia"], t["min"], t["visto"], t["fim"] = dia, 0.0, 0.0, False
            self._missao(m)
        if dia % 7 in c["folgas"]:
            return
        if ini <= h < fim:
            if not t.get("visto"):
                t["visto"] = 0.0
                self.avisar(m, f"{c['icone']} Seu turno começou. Termina às {fim}h.")
            t["visto"] = t.get("visto", 0.0) + minutos
        elif h >= fim and not t.get("fim"):
            t["fim"] = True
            total = (fim - ini) * 60
            if t.get("visto", 0) > total * 0.8 and t["min"] < total * 0.35:
                self.avisar(m, "Você faltou ao trabalho hoje.")
                self._reconhecer(m, -20)
            elif t["min"] >= total * 0.35:
                self._promover(m)
        elif h < ini and h >= ini - 1 and not m.npc and t.get("lembrou") != dia:
            t["lembrou"] = dia
            self.avisar(m, f"{c['icone']} Seu turno começa às {ini}h.")

    def _hora_de_ir(self, m):
        """O personagem vai sozinho ao trabalho quando o turno está aberto."""
        c, t = carreira(m), m.trab
        if not c or not t["auto"] or t.get("dispensa") == int(self.w.minuto // 1440) or not em_turno(c, self.w.minuto, 40):
            return False
        if (c["turno"][1] * 60 - self.w.minuto % 1440) < 40 or m.nec["energia"] < 18 or m.nec["fome"] < 18:
            return False
        try:
            self.pedir(m, "trabalho", sozinho=True)
            return True
        except Erro:
            return False

    def _posto(self, m):
        c = carreira(m)
        l = next((l for l in self.w.lotes.values() if l.lugar == c["lugar"]), None)
        op = [o for o in self.w.objetos.values() if l and o.lote == l.id and o.tipo in c["posto"]]
        livre = [o for o in op if not o.uso]
        if not op:
            raise Erro("Não achei seu posto de trabalho.")
        return self.sorte.choice(livre or op)

    def _t_trabalho(self, m, t, dt, minutos):
        w, c = self.w, carreira(m)
        if not c:
            raise Erro("Você está sem emprego.")
        o = w.objetos.get(t.alvo)
        if t.fase == "nova":
            o = o or self._posto(m)
            t.alvo = o.id
            if t.viagem is None and self.planejar_viagem(m, t, o.centro()):
                return
            frente, lados = w.quadrados_uso(o)
            self._tracar(m, frente | lados)
            t.fase = "indo"
        if t.fase == "indo":
            m.icone = c["icone"]
            if not self._andar(m, dt):
                return
            t.fase = "esperando"
        if not o:
            raise Erro("Seu posto mudou de lugar.")
        if t.fase == "esperando":
            m.pose, m.icone = "parado", "⏳"
            if not em_turno(c, w.minuto):
                if not em_turno(c, w.minuto, 60):
                    raise Erro("Não é hora do seu turno.")
                return
            if o.uso and m.id not in o.uso.values() and len(o.uso) >= 2:
                t.alvo, t.fase = None, "nova"
                t.total += 1
                if t.total > 6:
                    raise Erro("Todos os postos estão ocupados agora.")
                return
            t.vaga = next(v for v in range(9) if v not in o.uso)
            o.uso[t.vaga] = m.id
            cx, cz = o.centro()
            m.rot = self._olhar(m, cx, cz)
            t.fase = "fazendo"
        d, tr = cargo(m), m.trab
        m.pose, m.icone = c["pose"], c["icone"]
        fim = c["turno"][1] * 60 - w.minuto % 1440
        t.total = (c["turno"][1] - c["turno"][0]) * 60
        t.resta = max(0.0, min(t.total, fim))
        r = tr["ritmo"]
        nv = int(m.hab[c["hab"]])
        bom = 0.35 + m.humor() / 100
        w.mexer(m, d["hora"] / 60 * minutos * (0.7 + m.humor() / 330) * (1.2 if "trabalhador" in m.tracos else 1))
        tr["min"] += minutos
        gasto = {"energia": -0.045 * (1.7 if r == "capricho" else 1), "lazer": -0.02, "companhia": 0.12 if r == "enturmar" else 0.03}
        self._nec(m, gasto, minutos)
        self._aprender(m, c["hab"], minutos * (1.0 if r == "aprender" else 0.45))
        if r == "enturmar":
            for x in w.moradores.values():
                if x is not m and x.online and x.trab and x.trab["c"] == tr["c"] and x.pose == c["pose"]:
                    w.mudar_relacao(m.id, x.id, 0.02 * minutos)
        k = {"capricho": 1.5, "normal": 1.0}.get(r, 0.7)
        self._reconhecer(m, 0.085 * minutos * bom * k * (1 if nv >= d["pede"] else 0.4) / (1 + 0.14 * tr["n"]))
        if not em_turno(c, w.minuto):
            self.avisar(m, f"Fim do turno. Reconhecimento: {int(tr['p'])}%.")
            self._concluir(m, t)
        elif m.nec["energia"] < 6 or m.nec["fome"] < 4:
            self.avisar(m, "Você saiu mais cedo: estava no limite.")
            self.cancelar(m, t.id)


def ficha_trabalho(m):
    """Resumo do emprego para o painel do jogador."""
    c = carreira(m)
    if not c:
        return None
    t, d = m.trab, degraus(c, m.trab["r"])
    n = t["n"]
    return {"c": t["c"], "n": n, "r": t["r"], "p": round(t["p"], 1), "ritmo": t["ritmo"], "auto": t["auto"],
            "cargo": d[n]["nome"], "hora": d[n]["hora"], "prox": d[n + 1] if n + 1 < len(d) else None,
            "escolher": n == COMUNS - 1 and not t["r"] and t["p"] >= 100,
            "min": int(t["min"]), "topo": n >= COMUNS + 2}
