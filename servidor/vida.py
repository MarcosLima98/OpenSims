"""Simulação: necessidades, fila de ações, convivência e autonomia dos moradores."""
import math
import random

from .carreira import Carreira, ficha_trabalho
from .caminho import FAIXA
from .mundo import CAT, HABS, NECS, Erro
from .sistemas.familia import MAX_CASA
from .sistemas.idade import APRENDE, MENORES, sabe
from .transito import Transito

VELOCIDADE = 2.4               # quadrados por segundo
MIN_POR_SEG = 1.0              # minutos de jogo por segundo real
MAX_FILA = 6
MADURO = 360.0                 # minutos de jogo até o canteiro amadurecer
ALCANCE = 1.7

PLANOS = [("lanche", 2), ("cozinhar", 2), ("ler", 1), ("tocar", 1), ("pintar", 1), ("regar", 2), ("colher", 1),
          ("servir", 1), ("consertar", 1), ("cuidar_horta", 1), ("jogar", 1), ("conversar", 3), ("piada", 2),
          ("elogiar", 2), ("contemplar", 1), ("milho", 1), ("escrever", 1), ("treinar", 1), ("pescar", 1), ("caso", 2),
          ("assistir_peca", 1), ("oficina_arte", 1), ("comprar_fruta", 1), ("alo_radio", 1)]


class Tarefa:
    def __init__(self, id, tipo, acao, alvo=None, destino=None, sozinho=False, ficha=None):
        self.ficha = ficha         # nome e ícone das tarefas que vêm de um sistema
        self.id, self.tipo, self.acao = id, tipo, acao
        self.alvo, self.destino, self.sozinho = alvo, destino, sozinho
        self.fase = "nova"
        self.resta = self.total = 0.0
        self.vaga = None
        self.refaz = 0.0
        self.volta = None
        self.viagem = None         # None: ainda não decidiu; False: a pé; dicionário: de carro

    @property
    def cat(self):
        if self.ficha:
            return self.ficha
        if self.tipo == "andar":
            return {"nome": "Ir até lá", "icone": "👣"}
        if self.tipo == "entrar":
            return {"nome": "Entrar no carro", "icone": "🚗"}
        if self.tipo == "trabalho":
            return {"nome": "Trabalhar", "icone": "💼"}
        return CAT["sociais" if self.tipo == "social" else "acoes"][self.acao]


def nivel(xp):
    return min(10, int(xp))


class Vida(Transito, Carreira):
    def __init__(self, mundo, sorte=None):
        self.w = mundo
        self.sorte = sorte or random.Random()
        self.eventos = []          # (destino, dados): id do morador ou None para todos
        self.convites = {}         # id do convidado -> (id de quem pediu, id da tarefa, prazo)
        self.seq = 0
        self.relogio = 0.0         # segundos simulados
        for s in mundo.sistemas.values():
            s.ligar(self)

    def avisar(self, m, texto):
        if not m.npc:
            self.eventos.append((m.id, ["aviso", texto]))

    def balao(self, m, icone):
        self.eventos.append((None, ["balao", m.id, icone]))

    # ---------- pedidos ----------
    def pedir(self, m, tipo, acao=None, alvo=None, destino=None, sozinho=False):
        w = self.w
        if len(m.fila) >= MAX_FILA:
            raise Erro("A fila de tarefas está cheia.")
        if m.carro and m.carro[1] != 0:
            raise Erro("Saia do carro primeiro.")
        if tipo == "obj":
            o = w.objetos.get(alvo) if isinstance(alvo, int) else None
            if not o or not isinstance(acao, str) or acao not in o.cat["acoes"]:
                raise Erro("Isso não está mais aqui.")
            self._pode_usar(m, o, acao)
        elif tipo == "social":
            t = w.moradores.get(alvo) if isinstance(alvo, int) else None
            c = CAT["sociais"].get(acao) if isinstance(acao, str) else None
            if not t or not c or not t.online or t is m:
                raise Erro("Essa pessoa não está por aqui.")
            if w.relacao(m.id, t.id) < c["min"]:
                raise Erro("Vocês ainda não têm intimidade para isso.")
            if w.relacao(m.id, t.id) > c.get("max", 100):
                raise Erro("Está tudo bem entre vocês.")
            if m.carro or t.carro:
                raise Erro("Dentro do carro não dá.")
            if c.get("so_jogador"):
                if t.npc:
                    raise Erro("Esse vizinho já tem a casa dele.")
                self._cabe_em_casa(m, t)
        elif tipo == "andar":
            if not w.livre(*destino):
                raise Erro("Não dá para ir até aí.")
        elif tipo == "entrar":
            if not isinstance(alvo, int) or alvo not in w.carros:
                raise Erro("Esse carro não está mais aqui.")
        elif tipo == "trabalho":
            if not m.trab or any(t.tipo == "trabalho" for t in m.fila):
                raise Erro("Você já está a caminho do trabalho." if m.trab else "Você está sem emprego.")
        elif tipo in w.tarefas:
            w.tarefas[tipo].pode(m, Tarefa(0, tipo, acao, alvo, destino, sozinho))
        else:
            raise Erro("Pedido inválido.")
        w.permite(m, tipo, acao, alvo)
        if not sozinho:
            for t in [t for t in m.fila if t.sozinho]:
                self.cancelar(m, t.id)
            if tipo == "andar":                          # andar substitui o andar anterior
                for t in [t for t in m.fila if t.tipo == "andar"]:
                    self.cancelar(m, t.id)
        self.seq += 1
        ficha = w.tarefas[tipo].tarefas[tipo] if tipo in w.tarefas else None
        t = Tarefa(self.seq, tipo, acao, alvo, destino, sozinho, ficha)
        if m.fase in MENORES:
            t.viagem = False                             # não dirige: vai a pé
        m.fila.append(t)
        m.ocioso = 0.0

    def _pode_usar(self, m, o, acao):
        l = self.w.lotes.get(o.lote)
        if l and l.tipo == "casa" and l.id != m.casa:
            if not self.w.gente(l.id):
                raise Erro("Essa casa está vaga.")
            if not l.aberta:
                raise Erro("Essa casa está fechada para visitas.")
            if o.tipo == "canteiro" or "dormir" == acao:
                raise Erro("Isso é só para quem mora aqui.")
        est = CAT["acoes"][acao].get("estado")
        if est and o.est.get("f") != est[0]:
            raise Erro({"vazio": "O canteiro já está plantado.", "plantado": "Não precisa regar agora.",
                        "maduro": "Ainda não está no ponto de colher."}.get(est[0], "Não precisa fazer isso agora."))
        for s in self.w.sistemas.values():
            s.pode_usar(m, o, acao)

    def cancelar(self, m, id):
        for t in m.fila:
            if t.id == id:
                self._soltar(m, t)
                m.fila.remove(t)
                return

    def _soltar(self, m, t):
        """Desfaz os efeitos de posição de uma tarefa em andamento."""
        if t.tipo in self.w.tarefas:
            self.w.tarefas[t.tipo].soltar(m, t)
        if t.viagem:
            c = self.w.carros.get(t.viagem["carro"])
            if c and self.carro_de(m) is c:
                c.trilho, c.meta, c.vel = None, None, 0.0
                c.visto = self.relogio
                t.viagem = False
                if m.npc:
                    self.sair_do_carro(m, True)
            elif c:
                c.meta = None
        o = self.w.objetos.get(t.alvo) if t.tipo in ("obj", "trabalho") else None
        if o and t.vaga is not None and o.uso.get(t.vaga) == m.id:
            del o.uso[t.vaga]
        if t.volta:
            m.x, m.z = t.volta
            m.y = 0.0
        t.volta = t.vaga = None
        for k, v in list(self.convites.items()):
            if v[1] == t.id:
                del self.convites[k]
                self.eventos.append((k, ["convite", None]))
        if m.fila and m.fila[0] is t:
            m.rota = []
            m.pose, m.icone = "parado", ""

    def sair(self, m):
        for t in list(m.fila):
            self.cancelar(m, t.id)
        self.convites.pop(m.id, None)
        if m.carro:
            c = self.carro_de(m)
            for mid in list(c.gente.values()) if m.carro[1] == 0 else [m.id]:
                self.sair_do_carro(self.w.moradores[mid], True)
        m.online = False

    def destravar(self, m):
        for t in list(m.fila):
            self.cancelar(m, t.id)
        if m.carro:
            self.sair_do_carro(m, True)
        self.w.por_na_calcada(m)

    def responder(self, m, sim):
        alvo = next((x for x in map(self.w.moradores.get, self.convites) if x.mao == m.mao), None)
        if not alvo:
            return
        c = self.convites.pop(alvo.id)
        quem = self.w.moradores.get(c[0])
        t = quem.fila[0] if quem and quem.fila else None
        if not t or t.id != c[1] or t.fase != "esperando":
            return
        if sim:
            try:
                self._comecar_social(quem, t, alvo)
            except Erro as e:
                self.avisar(quem, str(e))
                self.cancelar(quem, t.id)
        else:
            self.avisar(quem, f"{alvo.nome} não quis agora.")
            self.cancelar(quem, t.id)

    def avisar_casa(self, lote, texto):
        for m in self.w.gente(lote):
            if m.online:
                self.avisar(m, texto)

    # ---------- relógio ----------
    def passo(self, dt):
        w = self.w
        minutos = dt * MIN_POR_SEG
        w.minuto += minutos
        self.relogio += dt
        self.passo_carros(dt, minutos)
        for o in w.objetos.values():
            f = o.est.get("f")
            if f in ("plantado", "regado"):
                o.est["c"] += minutos * (2 if f == "regado" else 1)
                if o.est["c"] >= MADURO:
                    o.est.update(f="maduro", c=0)
                    w.novos_obj.add(o.id)
        for m in list(w.moradores.values()):
            if m.online:
                self._viver(m, dt, minutos)
        for s in w.sistemas.values():
            s.passo(dt, minutos)
            for m in list(w.moradores.values()):
                if m.online:
                    s.viver(m, dt, minutos)

    def _viver(self, m, dt, minutos):
        w = self.w
        dormindo = bool(m.fila) and m.fila[0].fase == "fazendo" and m.fila[0].acao == "dormir"
        noite = not 6 <= (w.minuto / 60) % 24 < 20
        for n in NECS:
            q = CAT["necessidades"][n]["queda"]
            if dormindo:
                q *= 0 if n == "energia" else 0.4
            if n == "energia" and noite and "notivago" in m.tracos:
                q *= 0.5
            if (n == "lazer" and "sossegado" in m.tracos) or (n == "higiene" and "caprichoso" in m.tracos):
                q *= 0.7
            m.nec[n] = max(0.0, m.nec[n] - q * minutos)
        dia = int(w.minuto // 1440)
        if not m.npc and m.dia_planos != dia:
            m.dia_planos = dia
            op = [p for p in PLANOS if m.fase != "bebe" and (p[0] in CAT["sociais"] or sabe(m.fase, p[0]))]
            m.planos = [{"acao": a, "meta": q, "feito": 0, "premio": 25 + 10 * q}
                        for a, q in self.sorte.sample(op, min(3, len(op)))]
            self._missao(m)
        self.passo_trabalho(m, minutos)
        if m.nec["energia"] <= 0 and not dormindo and not m.carro:
            for t in list(m.fila):
                self.cancelar(m, t.id)
            m.nec["energia"] = 12.0
            self.balao(m, "💫")
            self.avisar(m, "Você apagou de cansaço por um instante. Procure uma cama!")
        m.ouvindo = max(0.0, m.ouvindo - dt)
        if m.fila:
            try:
                self._fazer(m, m.fila[0], dt, minutos)
            except Erro as e:
                if not (m.solto and m.fila and m.fila[0].sozinho):   # quem vive sozinho muda de ideia sem avisar
                    self.avisar(m, str(e))
                if m.fila:
                    self.cancelar(m, m.fila[0].id)
            return
        if m.carro:
            m.icone = ""
            if m.npc or (m.solto and (m.carro[1] == 0 or not self.carro_de(m).gente.get(0))):
                self.sair_do_carro(m, True)
            return
        m.pose = "conversar" if m.ouvindo else "parado"
        m.icone = ""
        m.ocioso += dt
        if not m.ouvindo:
            self._decidir(m)

    def _andar(self, m, dt):
        """Avança pela rota; devolve True quando chega."""
        passo, na_escada = VELOCIDADE * dt, False
        while m.rota and passo > 0:
            tx, tz, andar = m.rota[0][0] + 0.5, m.rota[0][1] % FAIXA + 0.5, m.rota[0][1] // FAIXA
            if andar != m.andar and not na_escada:
                na_escada, passo = True, passo * 0.6     # degrau por degrau
            dx, dz = tx - m.x, tz - m.z
            d = math.hypot(dx, dz)
            if d > 1e-6:
                m.rot = math.atan2(dx, dz)
            if d <= passo:
                m.x, m.z, m.andar = tx, tz, andar
                m.rota.pop(0)
                passo -= d
            else:
                m.x += dx / d * passo
                m.z += dz / d * passo
                passo = 0
        m.pose = "andar" if m.rota else "parado"
        return not m.rota

    @staticmethod
    def _olhar(m, x, z):
        return math.atan2(x - m.x, z - m.z)

    def _tracar(self, m, destinos):
        r = self.w.rota(m.quadrado(), destinos)
        if r is None:
            raise Erro("Não consigo chegar lá.")
        m.rota = r

    def _fazer(self, m, t, dt, minutos):
        if t.viagem and not self._viajar(m, t, dt):
            return
        if t.tipo in self.w.tarefas:
            return self.w.tarefas[t.tipo].tarefa(m, t, dt, minutos)
        {"andar": self._t_andar, "entrar": self._t_entrar, "trabalho": self._t_trabalho, "obj": self._t_obj, "social": self._t_social}[t.tipo](m, t, dt, minutos)

    def _t_andar(self, m, t, dt, minutos):
        if t.fase == "nova":
            if t.viagem is None and self.planejar_viagem(m, t, t.destino):
                return
            self._tracar(m, [t.destino])
            t.fase = "indo"
        if self._andar(m, dt):
            self.cancelar(m, t.id)

    def _t_entrar(self, m, t, dt, minutos):
        c = self.w.carros.get(t.alvo)
        if not c:
            raise Erro("Esse carro não está mais aqui.")
        if m.carro:
            return self.cancelar(m, t.id)
        if t.fase == "nova":
            t.refaz = 0.0
            self._tracar(m, self._lado(c))
            t.fase, t.destino = "indo", (c.x, c.z)
        m.icone = "🚗"
        if self._andar(m, dt):
            if math.hypot(c.x - t.destino[0], c.z - t.destino[1]) > 1.5:
                t.fase, t.total = "nova", t.total + 1
                if t.total > 5:
                    raise Erro("O carro foi embora.")
                return
            self.cancelar(m, t.id)
            self._entrar(m, c)

    # ---------- objetos ----------
    def _t_obj(self, m, t, dt, minutos):
        w, c = self.w, t.cat
        o = w.objetos.get(t.alvo)
        if not o:
            raise Erro("Isso não está mais aqui.")
        if t.fase == "nova":
            if t.viagem is None and self.planejar_viagem(m, t, o.centro()):
                return
            frente, lados = w.quadrados_uso(o)
            try:
                self._tracar(m, frente)
            except Erro:
                self._tracar(m, lados)
            t.fase = "indo"
        if t.fase == "indo":
            m.icone = c["icone"]
            if not self._andar(m, dt):
                return
            frente, lados = w.quadrados_uso(o)
            if m.quadrado() not in frente | lados:       # o objeto mudou de lugar
                t.fase = "nova"
                return
            self._pode_usar(m, o, t.acao)
            vagas = range(len(o.cat.get("vagas", (0,))))
            t.vaga = next((v for v in vagas if v not in o.uso), None)
            if t.vaga is None:
                raise Erro("Está ocupado agora.")
            if c.get("custo"):
                w.mexer(m, -c["custo"])
            o.uso[t.vaga] = m.id
            if "vagas" in o.cat:
                t.volta = (m.x, m.z)
                m.x, m.y, m.z = o.ponto(t.vaga)
                m.rot = o.rot * math.pi / 2
            else:
                cx, cz = o.centro()
                m.rot = math.atan2(cx - m.x, cz - m.z)
            t.fase, t.resta, t.total = "fazendo", c["dur"], c["dur"]
        m.pose, m.icone = c.get("pose", "usar"), c["icone"]
        q = min(minutos, t.resta)
        t.resta -= q
        self._nec(m, c.get("nec", {}), q / c["dur"])
        if c.get("hab"):
            self._aprender(m, c["hab"], q)
        if c.get("paga"):
            base, porn = c["paga"]
            g = (base + porn * nivel(m.hab[c["hab"]])) * (0.6 + m.humor() / 200)
            w.mexer(m, g * q * (1.2 if "trabalhador" in m.tracos else 1))
        cheio = c.get("ate") and m.nec[c["ate"]] >= 99.9
        if t.resta > 1e-6 and not cheio:
            return
        self._nec(m, c.get("fim", {}), 1 + 0.03 * nivel(m.hab["culinaria"]) if c.get("fim") else 1)
        if c.get("estado"):
            o.est["f"] = c["estado"][1]
            if t.acao in ("plantar", "colher"):
                o.est["c"] = 0
            w.novos_obj.add(o.id)
        if c.get("venda"):
            base, porn = c["venda"]
            g = round((base + porn * nivel(m.hab[c["hab"]])) * self.sorte.uniform(0.85, 1.2))
            w.mexer(m, g)
            self.avisar(m, f"Você vendeu por {g} pitangas.")
        self._concluir(m, t)
        for s in w.sistemas.values():
            s.usou(m, o, t.acao)

    def _nec(self, m, efeitos, fator):
        for n, v in efeitos.items():
            if n == "fome" and v > 0 and "guloso" in m.tracos:
                v *= 1.3
            m.nec[n] = max(0.0, min(100.0, m.nec[n] + v * fator))

    def _aprender(self, m, h, minutos):
        antes = nivel(m.hab[h])
        v = 0.013 * minutos / (1 + 0.45 * m.hab[h]) * (0.5 + m.humor() / 100) * APRENDE.get(m.fase, 1)
        if (h in ("arte", "musica") and "criativo" in m.tracos) or (h == "jardim" and "maoverde" in m.tracos):
            v *= 1.5
        m.hab[h] = min(10.0, m.hab[h] + v)
        if nivel(m.hab[h]) > antes:
            c = CAT["habilidades"][h]
            self.balao(m, "⭐")
            self.avisar(m, f"{c['icone']} {c['nome']} subiu para o nível {nivel(m.hab[h])}!")

    def _concluir(self, m, t):
        for p in m.planos:
            if p["acao"] == t.acao and p["feito"] < p["meta"] and not t.sozinho:
                p["feito"] += 1
                if p["feito"] == p["meta"] and p.get("trab") and m.trab:
                    self._reconhecer(m, 9)
                if p["feito"] == p["meta"]:
                    self.w.mexer(m, p["premio"])
                    self.balao(m, "🎉")
                    self.avisar(m, f"{'Encomenda do trabalho entregue' if p.get('trab') else 'Plano do dia cumprido'}: "
                                   f"+{p['premio']} pitangas!")
        self.cancelar(m, t.id)

    # ---------- convivência ----------
    def _perto(self, a, b):
        if a.andar != b.andar or math.hypot(a.x - b.x, a.z - b.z) > ALCANCE:
            return False
        (x, z), (x2, z2) = a.quadrado(), b.quadrado()
        dx, dz = x2 - x, z2 - z
        if dx and dz:
            return self.w.passa(x, z, dx, 0) and self.w.passa(x2, z, 0, dz)
        return not (dx or dz) or (abs(dx) + abs(dz) == 1 and self.w.passa(x, z, dx, dz))

    def _t_social(self, m, t, dt, minutos):
        w, c = self.w, t.cat
        alvo = w.moradores.get(t.alvo)
        if not alvo or not alvo.online:
            raise Erro("Essa pessoa foi embora.")
        dormindo = alvo.carro or (alvo.fila and alvo.fila[0].fase == "fazendo"
                                  and (alvo.pose in ("deitar", "banho") or alvo.fila[0].tipo == "trabalho"))
        if dormindo:
            raise Erro(f"{alvo.nome} não pode conversar agora.")
        if t.fase in ("nova", "indo"):
            m.icone = c["icone"]
            if self._perto(m, alvo) and m.quadrado() != alvo.quadrado():
                m.rota = []
                if not c.get("pede") or alvo.mao == m.mao:   # a mesma pessoa joga pelos dois
                    return self._comecar_social(m, t, alvo)
                if alvo.npc:
                    if w.relacao(m.id, alvo.id) + self.sorte.uniform(-10, 25) < c["min"]:
                        raise Erro(f"{alvo.nome} não quis agora.")
                    return self._comecar_social(m, t, alvo)
                if any(self.w.moradores[k].mao == alvo.mao for k in self.convites):
                    raise Erro(f"{alvo.nome} já está respondendo a outra pessoa.")
                t.fase, t.resta = "esperando", 20.0
                self.convites[alvo.id] = (m.id, t.id)
                self.eventos.append((alvo.id, ["convite", {"de": m.nome, "nome": c["nome"], "icone": c["icone"]}]))
                m.pose = "conversar"
                return
            t.refaz -= dt
            if t.fase == "nova" or t.refaz <= 0 or not m.rota:
                x, z = alvo.quadrado()
                viz = [(x + i, z + j) for i in range(-1, 2) for j in range(-1, 2) if (i or j)]
                self._tracar(m, [v for v in viz if self._visivel(v, (x, z))])
                t.fase, t.refaz = "indo", 1.0
                t.total += 1
                if t.total > 45:
                    raise Erro(f"Não consegui alcançar {alvo.nome}.")
            self._andar(m, dt)
            return
        if t.fase == "esperando":
            m.pose = "conversar"
            t.resta -= dt
            if t.resta <= 0:
                raise Erro(f"{alvo.nome} não respondeu.")
            return
        if not alvo.fila:
            alvo.ouvindo = max(alvo.ouvindo, 1.0)
            alvo.rot = math.atan2(m.x - alvo.x, m.z - alvo.z)
        if m.andar != alvo.andar or math.hypot(m.x - alvo.x, m.z - alvo.z) > 3.5:
            raise Erro("A conversa foi interrompida.")
        m.pose, m.icone = c.get("pose", "conversar"), c["icone"]
        if c.get("pose") and not alvo.fila:
            alvo.pose = c["pose"]
        q = min(minutos, t.resta)
        t.resta -= q
        self._nec(m, c["nec"], q / c["dur"])
        self._nec(alvo, c.get("nec_alvo", c["nec"]), (1 if "nec_alvo" in c else 0.7) * q / c["dur"])
        if t.resta > 1e-6:
            return
        v = c["rel"]
        certo = self.sorte.random() >= c.get("falha", 0)
        if not certo:
            v = -3
            self.balao(alvo, "😐")
        elif v > 0:
            v *= (1.5 if "sociavel" in m.tracos else 1) * (0.7 + m.humor() / 170)
            v *= 1 - max(0.0, w.relacao(m.id, alvo.id)) / 115   # amizade grande cresce devagar
            self.balao(alvo, "💛")
        else:
            self.balao(alvo, "💢")
        if c.get("hab"):
            v *= 1 + 0.08 * nivel(m.hab[c["hab"]]) if v > 0 else 1
            self._aprender(m, c["hab"], c["dur"])
        w.mudar_relacao(m.id, alvo.id, v)
        if t.acao == "convidar_morar":
            self._mudar_casa(m, alvo)
        for s in w.sistemas.values():
            s.fez(m, t.acao, alvo, certo)
        self._concluir(m, t)

    def _visivel(self, v, alvo):
        dx, dz = alvo[0] - v[0], alvo[1] - v[1]
        if dx and dz:
            return self.w.passa(*v, dx, 0) and self.w.passa(v[0] + dx, v[1], 0, dz)
        return self.w.passa(*v, dx, dz)

    def _comecar_social(self, m, t, alvo):
        self.w.permite(m, "social", t.acao, alvo.id)     # pode ter mudado desde o pedido
        if t.cat.get("custo"):
            self.w.mexer(m, -t.cat["custo"])
        t.fase, t.resta = "fazendo", t.cat["dur"]
        m.rot = math.atan2(alvo.x - m.x, alvo.z - m.z)
        if alvo.fila and alvo.fila[0].sozinho and alvo.fila[0].fase != "fazendo":
            self.cancelar(alvo, alvo.fila[0].id)

    def _cabe_em_casa(self, m, novo):
        if novo.dono:
            raise Erro(f"Quem decide a mudança é {self.w.moradores[novo.dono].nome}.")
        if m.casa is not None and novo.casa != m.casa and len(self.w.gente(m.casa)) + len(self.w.familia(novo)) > MAX_CASA:
            raise Erro("Não cabe mais essa família na casa.")

    def _mudar_casa(self, m, novo):
        w = self.w
        if m.casa is None:
            raise Erro("Você ainda não tem casa.")
        if novo.casa == m.casa:
            return
        self._cabe_em_casa(m, novo)
        familia = w.familia(novo)
        antiga = w.lotes.get(novo.casa)
        if antiga and len(w.gente(antiga.id)) == len(familia):      # leva o dinheiro e libera o lote
            novo.bolso += antiga.dinheiro
            antiga.dinheiro, antiga.nome = 0.0, "Casa vaga"
            for c in w.garagem(antiga.id):               # os carros vão junto, se couberem
                if len(w.garagem(m.casa)) >= 2:
                    novo.bolso += round(c.cat["preco"] * 0.6)
                    w.carros.pop(c.id)
                    w.fora_carros.add(c.id)
                    continue
                c.lote = m.casa
                w.novos_carros.add(c.id)
                if not c.gente:
                    w.por_em_casa(c)
            w.bloquear_carros()
        for x in familia:
            x.casa = m.casa
        w.lotes[m.casa].dinheiro += novo.bolso
        novo.bolso = 0.0
        if antiga:
            w.sujo_lotes.add(antiga.id)
        self.eventos += [(None, ["mor", x.publico()]) for x in familia]
        self.avisar(novo, f"Agora você mora em {w.lotes[m.casa].nome}!")

    # ---------- vontade própria ----------
    def _decidir(self, m):
        if m.npc:
            if m.ocioso < 2.5:
                return
        elif m.trab and m.autonomia and m.ocioso > 6 and self._hora_de_ir(m):
            return
        elif not m.autonomia or m.ocioso < (4 if m.solto else 15) or (m.guiado and min(m.nec.values()) > 45):
            return
        m.ocioso = 0.0
        if m.npc and self._hora_de_ir(m):
            return
        w = self.w
        for s in w.sistemas.values():
            t = s.vontade(m)
            if t:
                try:
                    return self.pedir(m, "obj", *t, sozinho=True)
                except Erro:
                    pass
        opcoes = []
        for o in w.objetos.values():
            if not o.cat["acoes"] or len(o.uso) >= len(o.cat.get("vagas", (0,))):
                continue
            l = w.lotes.get(o.lote)
            if (m.npc or m.solto) and l and l.tipo == "casa" and l.id != m.casa:
                continue                                 # vizinho não invade a casa dos outros
            for a in o.cat["acoes"]:
                c = CAT["acoes"][a]
                if not c.get("auto") or (not m.npc and (c.get("custo", 0) > 14 or c.get("paga"))):
                    continue
                if m.solto and c.get("custo") and min(m.nec.values()) > 45:
                    continue                             # não gasta o dinheiro da casa por capricho
                valor = self._valor(m, {**c.get("nec", {}), **c.get("fim", {})})
                if m.npc and c.get("paga") and m.trab:       # já trabalhou no turno; a tarde é livre
                    continue
                if m.npc and c.get("hab"):
                    valor += 2200
                valor -= (14 if m.npc else 45) * math.hypot(o.x - m.x, o.z - m.z)
                opcoes.append((valor * self.sorte.uniform(0.6, 1.1), "obj", a, o.id))
        if m.solto and m.fase not in ("bebe", "crianca"):    # quem é mais velho cuida dos bebês da casa
            for p in w.familia(m):
                if p.fase == "bebe" and p.online and p.pose != "deitar" and not p.carro:
                    opcoes += [(1e5 * (100 - p.nec[n]), "social", a, p.id) for a, c in CAT["sociais"].items()
                               if "bebe" in c.get("so_fase", ()) for n in c["nec_alvo"] if p.nec[n] < 50]
        for p in w.moradores.values():
            if p is not m and p.online and p.pose != "deitar" and not p.carro and math.hypot(p.x - m.x, p.z - m.z) < 25:
                r = w.relacao(m.id, p.id)
                a = self.sorte.choice([k for k, c in CAT["sociais"].items() if r >= c["min"] and c["rel"] > 0
                                       and not c.get("pede") and not c.get("custo") and not c.get("so_fase") and r <= c.get("max", 100)])
                valor = self._valor(m, CAT["sociais"][a]["nec"]) + (3000 if m.npc else 0)
                opcoes.append((valor * self.sorte.uniform(0.6, 1.1), "social", a, p.id))
        for s in w.sistemas.values():
            opcoes += s.vontades(m)
        opcoes.sort(key=lambda t: -t[0])
        for v, tipo, a, alvo in opcoes[:6]:
            if v <= 0:
                break
            try:
                self.pedir(m, tipo, a, alvo, sozinho=True)
                return
            except Erro:
                continue

    @staticmethod
    def _valor(m, efeitos):
        return sum(min(v, 100 - m.nec[n]) * (100 - m.nec[n]) ** 1.4 / 10 for n, v in efeitos.items() if v > 0)


def painel(vida, m):
    """Dados que só o próprio jogador recebe."""
    w = vida.w
    return {"nec": {n: round(v, 1) for n, v in m.nec.items()},
            "humor": round(m.humor()),
            "hab": {h: round(m.hab[h], 2) for h in HABS},
            "dinheiro": int(w.saldo(m)), "casa": m.casa, "autonomia": m.autonomia, "planos": m.planos,
            "trab": ficha_trabalho(m), "carro": list(m.carro) if m.carro else None,
            "sis": {s.nome: p for s in w.sistemas.values() if (p := s.painel(m)) is not None},
            "tanques": {c.id: round(c.tanque) for c in w.garagem(m.casa)} if m.casa is not None else {},
            "fila": [{"id": t.id, "nome": t.cat["nome"], "icone": t.cat["icone"], "sozinho": t.sozinho,
                      "p": round(1 - t.resta / t.total, 2) if t.fase == "fazendo" and t.total and t.tipo in ("obj", "trabalho") else 0}
                     for t in m.fila],
            "rel": {o.id: round(w.relacao(m.id, o.id)) for o in w.moradores.values()
                    if o is not m and w.relacao(m.id, o.id)}}
