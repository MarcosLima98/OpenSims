"""Carros: entrar, dirigir, estacionar e o piloto automático pelas ruas da cidade."""
import math

from .caminho import FAIXA, ORTO
from .mundo import CAT, MAX_CARROS, Carro, Erro, inteiro

RUAS, AVENIDAS = CAT["mapa"]["ruas"], CAT["mapa"]["avenidas"]
PERTO_CARRO = 25               # até onde alguém anda para buscar o carro
VALE_CARRO = 34                # distância que compensa ir de carro
LITRO = 0.6                    # pitangas por ponto do tanque


# ---------- trajetos ----------
def via_de(x, z):
    """Ponto da rua mais próxima: ('h', centro da rua, x) ou ('v', centro da avenida, z)."""
    op = [(abs(z - r), "h", r, min(max(x, AVENIDAS[0]), AVENIDAS[-1])) for r in RUAS]
    if RUAS[0] < z < RUAS[-1]:
        op += [(abs(x - a), "v", a, z) for a in AVENIDAS]
    return min(op)[1:]


def eixos(a, b):
    """Pontos no centro das ruas entre dois pontos de via_de; b fica sempre numa rua 'h'."""
    pb = (b[2], b[1])
    if a[0] == "v":
        r = [(a[1], a[2]), (a[1], b[1]), pb]
    elif a[1] == b[1]:
        r = [(a[2], a[1]), pb]
    else:
        av = min(AVENIDAS, key=lambda v: abs(a[2] - v) + abs(b[2] - v))
        r = [(a[2], a[1]), (av, a[1]), (av, b[1]), pb]
    limpo = [r[0]]
    for p in r[1:]:
        if math.dist(p, limpo[-1]) > 0.01:
            limpo.append(p)
    return limpo


def _curva(p0, p1, p2):
    n = max(3, int((math.dist(p0, p1) + math.dist(p1, p2)) / 0.3))
    return [tuple((1 - t) ** 2 * a + 2 * t * (1 - t) * b + t * t * c for a, b, c in zip(p0, p1, p2, strict=True))
            for t in (i / n for i in range(n + 1))]


def _reta(a, b):
    n = max(1, int(math.dist(a, b) / 0.5))
    return [tuple(p + (q - p) * i / n for p, q in zip(a, b, strict=True)) for i in range(n + 1)]


def _suavizar(pts, raio=2.6):
    """Arredonda as esquinas de uma linha quebrada."""
    r, ant = [], pts[0]
    for i in range(1, len(pts) - 1):
        a, b, c = pts[i - 1], pts[i], pts[i + 1]
        da, dc = math.dist(a, b), math.dist(b, c)
        if da < 0.01 or dc < 0.01:
            continue
        ka, kc = min(raio, da / 2) / da, min(raio, dc / 2) / dc
        e = tuple(q + (p - q) * ka for p, q in zip(a, b, strict=True))
        s = tuple(q + (p - q) * kc for p, q in zip(c, b, strict=True))
        r += _reta(ant, e) + _curva(e, b, s)
        ant = s
    return r + _reta(ant, pts[-1])


def trajeto(x, z, rot, vaga, vmax):
    """Lista de (x, z, rot, velocidade, ré) da posição atual até a vaga, pela mão direita."""
    destino = ("h", min(RUAS, key=lambda r: abs(r - vaga[1])), vaga[0])
    ini = via_de(x, z)
    eixo = eixos(ini, destino)
    if len(eixo) < 2:                         # mesma altura da rua: dá uma volta curta
        eixo = [eixo[0], (eixo[0][0] + 0.1, eixo[0][1])]
    dirs = [((b[0] - a[0]) / math.dist(a, b), (b[1] - a[1]) / math.dist(a, b)) for a, b in zip(eixo, eixo[1:])]
    pts = []
    for i, p in enumerate(eixo):              # cada canto recebe o recuo das duas mãos que se cruzam
        lados = {(-dz, dx) for dx, dz in dirs[max(0, i - 1):i + 1]}
        pts.append((p[0] + sum(l[0] for l in lados), p[1] + sum(l[1] for l in lados)))
    seg = []
    fora = abs(z - ini[1]) > 2.6 if ini[0] == "h" else abs(x - ini[1]) > 2.6
    de_re = False
    if fora:
        frente = math.sin(rot) * (pts[0][0] - x) + math.cos(rot) * (pts[0][1] - z)
        de_re = frente < 0
    if de_re:
        d = dirs[0]
        fim = (pts[0][0] - d[0] * 3.4, pts[0][1] - d[1] * 3.4)
        seg += [(p, True) for p in _curva((x, z), pts[0], fim)]
        pts.insert(0, fim)
        linha = pts
    else:
        linha = [(x, z), *pts]
    linha = [*linha, (vaga[0], vaga[1])]
    seg += [(p, False) for p in _suavizar(linha)]
    r = []
    for i, (p, re) in enumerate(seg):
        if r and math.dist(p, r[-1][:2]) < 0.05:
            continue
        r.append([p[0], p[1], 0.0, 2.6 if re else vmax * 0.82, re])
    for i, q in enumerate(r):
        a, b = r[max(0, i - 1)], r[min(len(r) - 1, i + 1)]
        q[2] = math.atan2(b[0] - a[0], b[1] - a[1]) + (math.pi if q[4] else 0)
    r[-1][2], r[-1][3] = vaga[2], 0.0
    for i in range(1, len(r)):                # curva fechada pede menos velocidade
        g = abs((r[i][2] - r[i - 1][2] + math.pi) % (2 * math.pi) - math.pi) / max(0.05, math.dist(r[i][:2], r[i - 1][:2]))
        if g > 0.08:
            r[i][3] = min(r[i][3], max(2.2, 3.4 / (0.6 + g)))
        if r[i][4] != r[i - 1][4]:
            r[i][3] = 0.6
    for i in range(len(r) - 2, -1, -1):       # freia antes
        r[i][3] = min(r[i][3], math.sqrt(r[i + 1][3] ** 2 + 2 * 3.5 * math.dist(r[i][:2], r[i + 1][:2])))
    return r


class Transito:
    """Parte da Vida que cuida dos carros."""

    # ---------- compra e cuidado ----------
    def loja(self, m, p):
        w, op = self.w, p.get("op")
        if m.casa is None:
            raise Erro("Você precisa de uma casa com vaga para ter um carro.")
        if op == "comprar":
            c = CAT["carros"].get(p.get("modelo")) if isinstance(p.get("modelo"), str) else None
            if not c:
                raise Erro("Esse carro não está à venda.")
            cor = inteiro(p.get("cor", 0), 0, len(CAT["pinturas"]) - 1)
            if len(w.garagem(m.casa)) >= MAX_CARROS:
                raise Erro(f"Só cabem {MAX_CARROS} carros nas vagas da casa.")
            w.mexer(m, -c["preco"])
            n = Carro(w.novo_id(), p["modelo"], cor, m.casa)
            w.carros[n.id] = n
            w.por_em_casa(n)
            self._desentalar()
            w.novos_carros.add(n.id)
            self.balao(m, "🎉")
            return self.avisar(m, f"{c['nome']} é sua! Está na vaga ao lado de casa.")
        c = self._meu_carro(m, p.get("id"))
        if op == "vender":
            if c.gente:
                raise Erro("Tem gente no carro.")
            w.mexer(m, round(c.cat["preco"] * 0.6))
            del w.carros[c.id]
            w.novos_carros.discard(c.id)
            w.fora_carros.add(c.id)
            w.bloquear_carros()
        elif op == "pintar":
            cor = inteiro(p.get("cor"), 0, len(CAT["pinturas"]) - 1)
            if cor != c.cor:
                w.mexer(m, -60)
                c.cor = cor
                w.novos_carros.add(c.id)
        elif op == "guincho":
            if c.gente:
                raise Erro("Tem gente no carro.")
            w.mexer(m, -15)
            w.por_em_casa(c)
            self._desentalar()
        elif op == "abastecer":
            falta = 100 - c.tanque
            if falta < 1:
                raise Erro("O tanque já está cheio.")
            w.mexer(m, -math.ceil(falta * LITRO * (1 if self.no_posto(c) else 1.5)))
            c.tanque = 100.0
        else:
            raise Erro("Pedido inválido.")

    def _meu_carro(self, m, id):
        c = self.w.carros.get(id) if isinstance(id, int) else None
        if not c or c.lote != m.casa:
            raise Erro("Esse carro não é da sua casa.")
        return c

    def no_posto(self, c):
        return any(o.tipo == "bomba" and math.dist(o.centro(), (c.x, c.z)) < 9 for o in self.w.objetos.values())

    # ---------- entrar e sair ----------
    def carro_de(self, m):
        return self.w.carros.get(m.carro[0]) if m.carro else None

    def dirigindo(self, m):
        return bool(m.carro) and m.carro[1] == 0

    def _lado(self, c):
        """Quadrados ao redor do carro de onde dá para entrar."""
        w, dentro = self.w, c.quadrados()
        um = {(x + i, z + j) for x, z in dentro for i, j in ORTO} - dentro
        dois = {(x + i, z + j) for x, z in um for i, j in ORTO} - dentro
        return {q for q in um if w.livre(*q)} or {q for q in dois if w.livre(*q)}

    def _entrar(self, m, c):
        w = self.w
        if abs(c.vel) > 0.6:
            raise Erro("Espere o carro parar.")
        lugares = range(c.cat["lugares"])
        if c.lote == m.casa and 0 not in c.gente:
            i = 0
        else:
            dono = w.moradores.get(c.gente.get(0))
            if not dono:
                raise Erro("Quem dirige é alguém da casa do carro.")
            if c.lote != m.casa and w.relacao(m.id, dono.id) < 10:
                raise Erro(f"Converse mais com {dono.nome} antes de pedir carona.")
            i = next((i for i in lugares if i not in c.gente), None)
            if i is None:
                raise Erro("O carro está cheio.")
        c.gente[i] = m.id
        m.carro, m.rota, m.y = (c.id, i), [], 0.0
        c.visto, c.solto = self.relogio, 0.0
        w.bloquear_carros()
        self._levar(c)

    def sair_do_carro(self, m, forcar=False):
        c = self.carro_de(m)
        if not c:
            m.carro = None
            return
        w = self.w
        if abs(c.vel) > 0.8 and not forcar:
            raise Erro("Pare o carro para sair.")
        i = m.carro[1]
        if i == 0:
            c.vel, c.trilho, c.meta = 0.0, None, None
            v = self.vaga_perto(m, c)
            if v:
                c.x, c.z, c.rot = v
        c.gente.pop(i, None)
        m.carro = None
        w.bloquear_carros()
        lx, lz = c.assento(i)
        op = self._lado(c)
        if op:
            q = min(op, key=lambda q: math.hypot(q[0] + 0.5 - lx, q[1] + 0.5 - lz))
            m.x, m.z = q[0] + 0.5, q[1] + 0.5
        else:
            w.por_na_calcada(m)
        m.y, m.pose, m.icone = 0.0, "parado", ""
        if i == 0:
            self._desentalar()

    def vaga_perto(self, m, c, raio=3.2):
        w = self.w
        for l in w.lotes.values():
            if l.id != m.casa and l.id != c.lote and l.tipo != "publico":
                continue
            for v in w.vagas(l):
                if math.hypot(v[0] - c.x, v[1] - c.z) < raio and not any(
                        o.id != c.id and math.hypot(o.x - v[0], o.z - v[1]) < 2 for o in w.carros.values()):
                    return v
        return None

    def _desentalar(self):
        """Ninguém fica dentro de um carro que acabou de parar em cima."""
        w = self.w
        for m in w.moradores.values():
            if m.online and not m.carro and m.y == 0 and m.quadrado() in w.bloq_carro:
                x, z = m.quadrado()
                q = min(((x + i, z + j) for i in range(-4, 5) for j in range(-4, 5) if w.livre(x + i, z + j)),
                        key=lambda q: math.hypot(q[0] - x, q[1] - z), default=None)
                if q:
                    m.x, m.z = q[0] + 0.5, q[1] + 0.5

    def _levar(self, c):
        for i, mid in c.gente.items():
            m = self.w.moradores[mid]
            m.x, m.z = c.assento(i)
            m.rot, m.y = c.rot, 0.0
            m.pose = "dirigir" if i == 0 else "sentar"

    # ---------- volante ----------
    def volante(self, m, p):
        """Aceita a posição calculada no navegador do motorista, se for possível fisicamente."""
        c = self.carro_de(m)
        if not c or m.carro[1] != 0:
            return
        try:
            x, z, rot, vel = (float(p.get(k)) for k in ("x", "z", "rot", "v"))
        except (TypeError, ValueError):
            raise Erro("Pedido inválido.") from None
        if not all(map(math.isfinite, (x, z, rot, vel))) or max(map(abs, (x, z, rot, vel))) > 1e4:
            raise Erro("Pedido inválido.")
        if c.trilho:                              # pegou o volante no meio do piloto automático
            c.trilho = c.meta = None
            for t in [t for t in m.fila if t.viagem]:
                self.cancelar(m, t.id)
        for t in [t for t in m.fila if t.sozinho]:
            self.cancelar(m, t.id)
        d = math.hypot(x - c.x, z - c.z)
        if d > c.folga or not self.w.carro_cabe(c, x, z, rot):
            self.eventos.append((m.id, ["carro_volta", c.id, round(c.x, 2), round(c.z, 2), round(c.rot, 3)]))
            c.vel = 0.0
            return
        c.folga -= d
        c.tanque = max(0.0, c.tanque - d * 0.022 * c.cat["gasto"])
        c.x, c.z, c.rot = x, z, rot % (2 * math.pi)
        c.vel = max(-c.cat["vmax"], min(c.cat["vmax"], vel))
        c.visto = self.relogio
        m.ocioso = 0.0
        self._levar(c)

    # ---------- viagens ----------
    def _quer_carro(self, m, destino):
        """Escolhe carro e vaga para uma viagem longa, ou None se for melhor ir a pé."""
        w = self.w
        ja = self.carro_de(m)
        if not ja and math.hypot(destino[0] - m.x, destino[1] - m.z) < VALE_CARRO:
            return None
        if ja:
            c = ja
        else:
            if m.casa is None:
                return None
            op = [c for c in w.garagem(m.casa) if not c.gente and c.tanque > 2
                  and math.hypot(c.x - m.x, c.z - m.z) < PERTO_CARRO]
            if not op:
                return None
            c = min(op, key=lambda c: math.hypot(c.x - m.x, c.z - m.z))
        melhor = None
        for l in w.lotes.values():
            if l.tipo == "casa" and l.id != c.lote and not l.contem(int(destino[0]), int(destino[1])):
                continue
            v = w.vaga_livre(l, c.id)
            if v:
                d = math.hypot(v[0] - destino[0], v[1] - destino[1])
                if not melhor or d < melhor[0]:
                    melhor = (d, v)
        if not melhor or (not ja and melhor[0] > 0.6 * math.hypot(destino[0] - m.x, destino[1] - m.z)):
            return None
        return c, melhor[1]

    def planejar_viagem(self, m, t, destino):
        """Na largada de uma tarefa, decide se vai de carro. Devolve True se vai."""
        if t.viagem is False:
            return False
        q = self._quer_carro(m, (destino[0], destino[1] % FAIXA))
        if not q:
            if m.carro:
                self.sair_do_carro(m)
            t.viagem = False
            return False
        c, vaga = q
        t.viagem = {"carro": c.id, "vaga": vaga, "fase": "ir"}
        c.meta = vaga
        return True

    def _viajar(self, m, t, dt):
        """Avança a viagem; devolve True quando a tarefa pode seguir a pé."""
        w, v = self.w, t.viagem
        c = w.carros.get(v["carro"])
        if not c:
            t.viagem = False
            return True
        if v["fase"] == "ir":
            m.icone = "🚗"
            if self.carro_de(m) is not c:
                if c.gente:
                    c.meta, t.viagem = None, False
                    return True
                if "rota" not in v:
                    self._tracar(m, self._lado(c))
                    v["rota"] = True
                if not self._andar(m, dt):
                    return False
                self._entrar(m, c)
            c.trilho = {"p": trajeto(c.x, c.z, c.rot, v["vaga"], c.cat["vmax"] * (1 if c.tanque > 0 else 0.4)),
                        "i": 0, "s": 0.0, "espera": 0.0, "livre": 0.0}
            c.vel = 0.0
            v["fase"] = "rodar"
            return False
        m.icone = "🚗"
        if c.trilho:
            return False
        c.meta = None
        t.viagem = False
        for mid in list(c.gente.values()):        # chegou: descem todos
            self.sair_do_carro(w.moradores[mid], True)
        return True

    def _obstaculo(self, c, tr):
        """Tem alguém ou outro carro logo à frente?"""
        s, k = math.sin(c.rot), math.cos(c.rot)
        if tr["p"][min(tr["i"], len(tr["p"]) - 1)][4]:
            s, k = -s, -k
        frente = c.cat["forma"]["comp"] / 2
        for o in self.w.carros.values():
            if o is c or not o.gente:
                continue
            dx, dz = o.x - c.x, o.z - c.z
            f, l = dx * s + dz * k, abs(dx * k - dz * s)
            if 0 < f < frente + 2.4 + abs(c.vel) * 0.5 and l < 1.5:
                return True
        for m in self.w.moradores.values():
            if m.online and not m.carro:
                dx, dz = m.x - c.x, m.z - c.z
                f, l = dx * s + dz * k, abs(dx * k - dz * s)
                if 0 < f < frente + 1.2 + abs(c.vel) * 0.45 and l < 1.15:
                    return True
        return False

    def _trilhar(self, c, dt):
        tr = c.trilho
        p, i = tr["p"], tr["i"]
        alvo = p[min(i + 1, len(p) - 1)][3]
        tr["livre"] = max(0.0, tr["livre"] - dt)
        if tr["livre"] <= 0 and self._obstaculo(c, tr):
            alvo = 0.0
            tr["espera"] += dt
            if tr["espera"] > 3.5:                # ninguém cede: passa devagar
                tr["espera"], tr["livre"] = 0.0, 3.0
        elif tr["livre"] > 0:
            alvo = min(alvo, 2.5)
        else:
            tr["espera"] = 0.0
        v = abs(c.vel)
        v = max(alvo, v - 9 * dt) if v > alvo else min(alvo, v + c.cat["acel"] * dt)
        if alvo > 0 or i >= len(p) - 3:
            v = max(v, 0.8)
        anda = v * dt
        while i < len(p) - 1 and anda > 0:
            d = math.dist((c.x, c.z), p[i + 1][:2])
            if d <= anda:
                c.x, c.z = p[i + 1][:2]
                c.rot = p[i + 1][2]
                anda -= d
                i += 1
            else:
                c.x += (p[i + 1][0] - c.x) * anda / d
                c.z += (p[i + 1][1] - c.z) * anda / d
                g = (p[i + 1][2] - c.rot + math.pi) % (2 * math.pi) - math.pi
                c.rot += g * anda / d
                anda = 0
        tr["i"] = i
        c.vel = -v if p[i][4] else v
        c.tanque = max(0.0, c.tanque - v * dt * 0.022 * c.cat["gasto"])
        if i >= len(p) - 1:
            c.trilho, c.vel = None, 0.0

    def passo_carros(self, dt, minutos):
        w = self.w
        for c in list(w.carros.values()):
            v = c.cat["vmax"]                     # quantos metros o motorista ainda pode andar; a rede entrega em rajadas
            c.folga = min(2 + v * 1.5, c.folga + v * 1.15 * dt)
            if c.trilho:
                if 0 in c.gente:
                    self._trilhar(c, dt)
                    c.visto = self.relogio
                else:
                    c.trilho = None
            elif c.gente and self.relogio - c.visto > 1.2:
                c.vel = 0.0
            if c.gente:
                self._levar(c)
                continue
            casa = [m for m in w.gente(c.lote)]
            na_vaga = any(math.hypot(v[0] - c.x, v[1] - c.z) < 0.5 for l in w.lotes.values()
                          if l.id == c.lote or l.tipo == "publico" for v in w.vagas(l))
            c.solto = 0.0 if na_vaga else c.solto + minutos
            em_casa = any(math.hypot(v[0] - c.x, v[1] - c.z) < 0.5 for v in w.vagas(w.lotes[c.lote]))
            if not em_casa and (c.solto > 150 or not any(m.online for m in casa)):
                w.por_em_casa(c)                  # a vizinhança leva de volta
                self._desentalar()
