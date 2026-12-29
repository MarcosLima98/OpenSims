"""Estado da cidade: lotes, paredes, objetos, moradores, construção e gravação."""
import hashlib
import json
import math
import os
import re
import secrets
from contextlib import contextmanager
from pathlib import Path

from . import catalogo, sistemas
from .caminho import FAIXA, ORTO, aresta, buscar
from .formas import AMOSTRAS, FORMAS, celulas, lado, metros, torta
from .relevo import ALTO, BAIXO, LADEIRA, cantos, mudar

RAIZ = Path(__file__).resolve().parent.parent
CAT = catalogo.ler(RAIZ / "cliente" / "catalogo")
MODS = []                      # conteúdo dos mods ligados, como veio nos arquivos
NECS = list(CAT["necessidades"])
HABS = list(CAT["habilidades"])

LARG, PROF = CAT["mapa"]["larg"], CAT["mapa"]["prof"]   # tamanho da cidade em quadrados de 1 m
LOTE_L, LOTE_P = 14, 16
PAREDE, PORTA, JANELA = 1, 2, 3               # 4 é o pedido de pintar
CERCA, PORTAO, MURETA = 5, 6, 7               # baixos: não fecham cômodo nem ganham telhado
MUROS = {PAREDE: "parede", PORTA: "porta", JANELA: "janela", CERCA: "cerca", PORTAO: "portao", MURETA: "mureta"}   # tipo -> preço
ABERTOS = (None, PORTA, PORTAO)               # por onde se passa a pé
TELHADO = ("duas", 0, 1)
PORAO, ULTIMO = -1, 2                        # andares que uma casa pode ter; 0 é o térreo
BALANCO = 2                                  # quantos quadrados o andar de cima pode avançar além do cômodo de baixo
MURO = -2                                     # idem, nos quadrados cortados por parede diagonal ou curva
AGUA = -1                                     # em Mundo.bloq, no lugar do id de um objeto
CORES_APARENCIA = re.compile(r"^#[0-9a-f]{6}$")
VERSAO = 3
# Versão de cada parte da cidade salva. Para mudar uma, aumente o número e ponha em CONVERSORES[parte, versão antiga]
# uma função que recebe o arquivo inteiro e o deixa no formato seguinte. As partes não dependem umas das outras.
FORMATOS = {"lotes": 4, "objetos": 1, "moradores": 1, "carros": 1}
CONVERSORES = {("lotes", 1): lambda d: None,   # 2: cercas, portões, muretas e piscinas; os lotes antigos já servem
               ("lotes", 2): lambda d: None,   # 3: andares, somados em z, e telhado; os antigos têm só o térreo
               ("lotes", 3): lambda d: None}   # 4: relevo; os antigos são planos
MAX_CARROS = 2                 # por casa


class Erro(Exception):
    """Pedido recusado; a mensagem é mostrada ao jogador."""


def inteiro(v, lo, hi):
    if isinstance(v, bool) or not isinstance(v, int) or not lo <= v <= hi:
        raise Erro("Pedido inválido.")
    return v

FEICOES = 11                   # quantas feições Rosto.FEICOES tem no jogo


def acabamento(tipo, v):
    """Confere o número da cor: cor + 100 x madeira + 1000 x pano + 10000 x metal."""
    v, ac, pode = inteiro(v, 0, 99999), CAT["acabamentos"], CAT["objetos"][tipo].get("acaba", ())
    for nome, i in (("cor", v % 100), ("madeira", v // 100 % 10), ("pano", v // 1000 % 10), ("metal", v // 10000)):
        if i >= len(ac[nome]) or i and nome != "cor" and nome not in pode:
            raise Erro("Esse móvel não tem esse acabamento.")
    return v


def grade_z(v, lo, hi):
    """Confere um z que já traz o andar: z + FAIXA x andar."""
    v = inteiro(v, FAIXA * PORAO, FAIXA * (ULTIMO + 1) - 1)
    inteiro(v % FAIXA, lo, hi)
    return v


def telhado(v):
    """Confere [tipo, cor, altura]."""
    c = CAT["telhados"]
    if not isinstance(v, (list, tuple)) or len(v) != 3 or not isinstance(v[0], str) or v[0] not in c["tipos"]:
        raise Erro("Esse telhado não existe.")
    return v[0], inteiro(v[1], 0, len(c["cores"]) - 1), inteiro(v[2], 0, len(c["alturas"]) - 1)


def preco_piso(tipo):
    return CAT["pisos"][tipo].get("preco", CAT["precos"]["piso"])


def limpar_texto(t, maximo):
    if not isinstance(t, str):
        raise Erro("Texto inválido.")
    t = "".join(c for c in t if c.isprintable())
    return re.sub(r"\s+", " ", t).strip()[:maximo]


def resumo(token):
    return hashlib.sha256(token.encode()).hexdigest()


COM_BAIAS = {"garagem", "teatro", "radio", "clinica", "biblioteca", "mercado", "parque"}


FRENTE = ((0, 1), (1, 0), (0, -1), (-1, 0))    # para onde olha um objeto em cada giro


class Lote:
    def __init__(self, id, x, z, tipo, nome, norte):
        self.id, self.x, self.z = id, x, z
        self.tipo, self.nome = tipo, nome     # tipo: "publico" ou "casa"
        self.norte = norte                    # fica ao norte da rua
        self.dinheiro = 0.0
        self.aberta = True
        self.lugar = ""                       # apelido dos lotes públicos, usado pelas carreiras
        self.paredes = {}                     # (o, x, z) -> [tipo, cor]
        self.pisos = {}                       # (x, z) -> piso
        self.telhado = TELHADO                # tipo, cor e altura
        self.relevo = {}                      # canto (x, z) -> altura do terreno em degraus; só os que não são 0

    def contem(self, x, z):
        return self.x <= x < self.x + LOTE_L and self.z <= z % FAIXA < self.z + LOTE_P

    @property
    def rua(self):
        """Linha central da rua em frente."""
        return self.z + 20 if self.norte else self.z - 4

    def baia(self, x, z):
        """Quadrado de estacionamento dentro de um lote público."""
        if self.lugar not in COM_BAIAS:
            return False
        zl = z - self.z if self.norte else LOTE_P - 1 - (z - self.z)
        return 0 <= x - self.x < 6 and 12 <= zl < LOTE_P

    def contem_aresta(self, o, x, z):
        if torta(o):
            return all(self.contem(*q) for q in celulas(o, x, z))
        lx, lz = (LOTE_L, LOTE_P - 1) if o == "v" else (LOTE_L - 1, LOTE_P)
        return self.x <= x <= self.x + lx and self.z <= z % FAIXA <= self.z + lz


class Objeto:
    def __init__(self, id, tipo, x, z, rot, lote, cor=0, est=None, andar=0):
        self.id, self.tipo, self.x, self.z = id, tipo, x, z
        self.rot, self.lote, self.cor = rot, lote, cor
        self.est = est if est is not None else ({"f": "vazio", "c": 0} if tipo == "canteiro" else {})
        self.andar = andar                    # 0 é o térreo
        self.uso = {}                         # vaga -> id do morador

    @property
    def cat(self):
        return CAT["objetos"][self.tipo]

    def tamanho(self):
        c = self.cat
        return (c["d"], c["w"]) if self.rot % 2 else (c["w"], c["d"])

    @property
    def canto(self):
        """O primeiro quadrado, com o andar."""
        return self.x, self.z + FAIXA * self.andar

    def quadrados(self):
        w, d = self.tamanho()
        x, z = self.canto
        return [(x + i, z + j) for i in range(w) for j in range(d)]

    def ocupa(self):
        """Como quadrados(), mas a escada também ocupa o vão no andar de cima."""
        qs = self.quadrados()
        return qs + [(x, z + FAIXA) for x, z in qs] if self.cat.get("escada") else qs

    def pontas(self):
        """Da escada: de onde se sobe, os degraus na ordem e aonde se chega."""
        fx, fz = FRENTE[self.rot]
        qs = sorted(self.quadrados(), key=lambda q: -(q[0] * fx + q[1] * fz))
        return (qs[0][0] + fx, qs[0][1] + fz), qs, (qs[-1][0] - fx, qs[-1][1] - fz + FAIXA)

    def centro(self):
        w, d = self.tamanho()
        return self.x + w / 2, self.z + d / 2

    def ponto(self, vaga):
        """Posição no mundo de um lugar de sentar/deitar."""
        ax, ay, az = self.cat["vagas"][vaga]
        a = self.rot * math.pi / 2
        cx, cz = self.centro()
        return (cx + ax * math.cos(a) + az * math.sin(a), ay,
                cz - ax * math.sin(a) + az * math.cos(a))

    def publico(self):
        return [self.id, self.tipo, self.x, self.z, self.rot, self.lote, self.cor, self.est.get("f", ""), self.andar]


class Morador:
    def __init__(self, id, nome, ap, tracos, npc=False):
        self.id, self.nome, self.ap, self.tracos, self.npc = id, nome, ap, tracos, npc
        self.chave = None
        self.dono = 0                         # na família de um jogador, o id dele; quem grava é o sistema familia
        self.fase = "jovem"                   # fase da vida; quem grava é o sistema idade
        self.casa = None
        self.bolso = 0.0
        self.x = self.z = 0.0
        self.y = 0.0
        self.rot = 0.0
        self.andar = 0                        # 0 é o térreo
        self.nec = {n: 80.0 for n in NECS}
        self.hab = {h: 0.0 for h in HABS}
        self.planos = []
        self.dia_planos = -1
        self.autonomia = True
        # estado passageiro
        self.pose = "parado"
        self.icone = ""
        self.fila = []
        self.rota = []
        self.ocioso = 0.0
        self.ouvindo = 0.0
        self.online = npc
        self.guiado = True                    # o jogador controla esta pessoa agora; o resto da família vive sozinho
        self.carro = None                     # (id do carro, assento)
        self.trab = None                      # {"c", "n", "r", "p", "ritmo", "auto", "dia", "min", "aviso"}
        self.hist = {}                        # carreira -> nível já alcançado

    def quadrado(self):
        return int(self.x), int(self.z) + FAIXA * self.andar

    @property
    def mao(self):
        """Quem responde por esta pessoa: o id do jogador, ou o dela mesma."""
        return self.dono or self.id

    @property
    def solto(self):
        """Da família de um jogador, mas sem ninguém no controle agora."""
        return not self.npc and not self.guiado

    def publico(self):
        return {"id": self.id, "nome": self.nome, "ap": self.ap, "npc": self.npc, "casa": self.casa, "dono": self.dono,
                "fase": self.fase, "tracos": self.tracos}

    def humor(self):
        v = list(self.nec.values())
        return 0.6 * sum(v) / len(v) + 0.4 * min(v)


def contorno(f, x, z, rot, folga=0.12):
    """Pontos de teste em volta e no meio do carro."""
    s, c = math.sin(rot), math.cos(rot)
    m, n = f["larg"] / 2 - folga, f["comp"] / 2 - folga
    return [(x + a * m * c + b * n * s, z - a * m * s + b * n * c)
            for a in (-1, 0, 1) for b in (-1, -0.5, 0, 0.5, 1)]


class Carro:
    def __init__(self, id, modelo, cor, lote, tanque=100.0):
        self.id, self.modelo, self.cor, self.lote, self.tanque = id, modelo, cor, lote, tanque
        self.x = self.z = -99.0
        self.rot = self.vel = 0.0
        self.gente = {}                       # assento -> id do morador; 0 dirige
        self.trilho = None                    # trajeto do piloto automático
        self.meta = None                      # vaga reservada
        self.solto = 0.0                      # minutos largado fora de uma vaga
        self.visto = 0.0
        self.folga = 2.0

    @property
    def cat(self):
        return CAT["carros"][self.modelo]

    def quadrados(self):
        return {(math.floor(a), math.floor(b)) for a, b in contorno(self.cat["forma"], self.x, self.z, self.rot)}

    def assento(self, i):
        """Posição no mundo de cada lugar; a mesma conta está em carros.js."""
        f = self.cat["forma"]
        lx, lz = (-0.36 if i % 2 else 0.36), f["cabine"][1] * f["comp"] / 2 - 0.78 - (i // 2) * 0.8
        s, c = math.sin(self.rot), math.cos(self.rot)
        return self.x + lx * c + lz * s, self.z - lx * s + lz * c

    def publico(self):
        return {"id": self.id, "modelo": self.modelo, "cor": self.cor, "lote": self.lote,
                "x": round(self.x, 2), "z": round(self.z, 2), "rot": round(self.rot, 3), "vel": round(self.vel, 1)}


CAMPOS = ("id", "nome", "ap", "tracos", "npc", "chave", "casa", "bolso", "x", "z", "nec", "hab",
          "planos", "dia_planos", "autonomia", "trab", "hist", "andar")


class Mundo:
    def __init__(self, arquivo=None):
        self.arquivo = Path(arquivo) if arquivo else None
        self.nome = ""                        # como o jogador chama esta cidade
        self.minuto = 8 * 60.0                # minutos de jogo desde o dia 0
        self.prox = 1
        self.lotes, self.objetos, self.moradores = {}, {}, {}
        self.rel = {}
        self.carros = {}
        self.sujo_lotes, self.novos_obj, self.fora_obj = set(), set(), set()
        self.novos_carros, self.fora_carros = set(), set()
        self.guardado = {"objetos": [], "pisos": [], "carros": []}   # coisas de mods desligados
        self.bloq_carro = {}
        self.sistemas = sistemas.criar(self)
        self.pedidos = sistemas.rotas(self.sistemas, "pedidos")
        self.tarefas = sistemas.rotas(self.sistemas, "tarefas")
        self.partes = {}                      # partes de sistemas que esta cópia do jogo não tem
        if self.arquivo and self.arquivo.exists():
            self._ler()
        else:
            from .cidade import fundar
            fundar(self)
        self.refazer()
        self.estacionar_todos()

    def novo_id(self):
        self.prox += 1
        return self.prox

    # ---------- grade ----------
    def refazer(self):
        """Recalcula o que bloqueia a passagem."""
        self.bloq = {q: MURO for l in self.lotes.values() for a in l.paredes if torta(a[0]) for q in celulas(*a)}
        for o in self.objetos.values():
            if not o.cat.get("passa"):
                for q in o.ocupa():
                    self.bloq[q] = o.id
        for l in self.lotes.values():
            for q, t in l.pisos.items():
                if CAT["pisos"][t].get("agua"):
                    self.bloq[q] = AGUA
        self.muros = {a: v[0] for l in self.lotes.values() for a, v in l.paredes.items()}
        self.altos = {q for l in self.lotes.values() for q in l.pisos if not 0 <= q[1] < FAIXA}   # fora do térreo só se pisa onde há piso
        self.degraus, self.saltos = set(), {}
        for o in self.objetos.values():
            if o.cat.get("escada"):
                self._ligar_escada(o)

    def _ligar_escada(self, o):
        baixo, qs, cima = o.pontas()
        self.degraus.update(o.ocupa())
        aberto = lambda q, v: self.muros.get(aresta(*q, v[0] - q[0], v[1] - q[1])) in ABERTOS
        pontas = [q for q, ok in ((baixo, aberto(qs[0], baixo)), (cima, aberto((qs[-1][0], qs[-1][1] + FAIXA), cima))) if ok]
        for q in pontas:
            self.saltos.setdefault(q, []).extend((p, len(qs) + 2.0) for p in pontas if p != q)
        for x, z in o.ocupa():                    # quem parou no meio da escada sai por uma das pontas
            self.saltos[x, z] = [(p, 3.0) for p in pontas]

    def existe(self, q):
        """Tem chão nesse quadrado? No térreo sempre tem."""
        return 0 <= q[1] < FAIXA or q in self.altos

    def livre(self, x, z):
        return 0 <= x < LARG and (0 <= z < PROF or (x, z) in self.altos) and (x, z) not in self.bloq \
            and (x, z) not in self.bloq_carro

    def passa(self, x, z, dx, dz):
        return self.muros.get(aresta(x, z, dx, dz)) in ABERTOS and (x, z) not in self.degraus and (x + dx, z + dz) not in self.degraus

    def rota(self, inicio, destinos):
        return buscar(inicio, destinos, self.livre, self.passa, self.saltos)

    def quadrados_uso(self, o):
        """Quadrados de onde se usa o objeto: primeiro a frente, depois os lados."""
        qs = o.quadrados()
        dentro = set(qs)
        fx, fz = FRENTE[o.rot]
        frente, lados = set(), set()
        for x, z in qs:
            for dx, dz in ORTO:
                v = (x + dx, z + dz)
                if v in dentro or not self.livre(*v) or not self.passa(x, z, dx, dz):
                    continue
                (frente if (dx, dz) == (fx, fz) else lados).add(v)
        return frente, lados

    def lote_em(self, x, z):
        for l in self.lotes.values():
            if l.contem(x, z):
                return l
        return None

    # ---------- carros ----------
    def vagas(self, l):
        """Lugares de estacionar de um lote: (x, z, rot), com a frente do carro virada para dentro."""
        r = []
        if l.lugar in COM_BAIAS:
            r += [(l.x + i, l.z + 14 if l.norte else l.z + 2) for i in (1, 3, 5)]
        r += [(l.x + 15, l.z + z if l.norte else l.z + LOTE_P - z) for z in (13.8, 9.4)]
        return [(float(x), float(z), math.pi if l.norte else 0.0) for x, z in r]

    def vaga_livre(self, l, menos=None):
        ocup = [c for c in self.carros.values() if c.id != menos]
        for v in self.vagas(l):
            if not any(math.hypot(c.x - v[0], c.z - v[1]) < 2 or (c.meta and math.hypot(
                    c.meta[0] - v[0], c.meta[1] - v[1]) < 1) for c in ocup):
                return v
        return None

    def garagem(self, casa):
        return [c for c in self.carros.values() if c.lote == casa]

    def por_em_casa(self, c):
        """Leva o carro vazio para a vaga da casa dele."""
        l = self.lotes[c.lote]
        v = self.vaga_livre(l, c.id) or self.vagas(l)[0]
        c.x, c.z, c.rot = v
        c.vel, c.trilho, c.meta, c.solto = 0.0, None, None, 0.0
        self.bloquear_carros()

    def estacionar_todos(self):
        for c in self.carros.values():
            c.x = c.z = -99.0
        for c in self.carros.values():
            self.por_em_casa(c)

    def bloquear_carros(self):
        self.bloq_carro = {q: c.id for c in self.carros.values() if not c.gente.get(0) for q in c.quadrados()}

    def carro_passa(self, x, z):
        """O quadrado aceita carro: rua, calçada, grama fora dos lotes e baias."""
        if not (0 <= x < LARG and 0 <= z < PROF) or (x, z) in self.bloq:
            return False
        l = self.lote_em(x, z)
        return l is None or l.baia(x, z)

    def carro_cabe(self, c, x, z, rot):
        return all(self.carro_passa(math.floor(a), math.floor(b)) for a, b in contorno(c.cat["forma"], x, z, rot))

    # ---------- dinheiro ----------
    def saldo(self, m):
        return self.lotes[m.casa].dinheiro if m.casa is not None else m.bolso

    def mexer(self, m, v):
        if v < 0 and self.saldo(m) + v < 0:
            raise Erro("Faltam pitangas para isso.")
        if m.casa is not None:
            self.lotes[m.casa].dinheiro += v
        else:
            m.bolso += v

    # ---------- relações ----------
    def relacao(self, a, b):
        return self.rel.get((min(a, b), max(a, b)), 0.0)

    def mudar_relacao(self, a, b, v):
        k = (min(a, b), max(a, b))
        self.rel[k] = max(-100.0, min(100.0, self.rel.get(k, 0.0) + v))

    # ---------- moradores ----------
    @staticmethod
    def conferir_aparencia(bruto):
        bruto = bruto if isinstance(bruto, dict) else {}
        ap = {"cabelo": inteiro(bruto.get("cabelo", 0), 0, 7), "corpo": inteiro(bruto.get("corpo", 1), 0, 2),
              "roupa": inteiro(bruto.get("roupa", 0), 0, 5), "acess": inteiro(bruto.get("acess", 0), 0, 3), "base": inteiro(bruto.get("base", 0), 0, 1)}
        for c in ("pele", "corcabelo", "corroupa", "corbaixo"):
            v = bruto.get(c)
            if not isinstance(v, str) or not CORES_APARENCIA.match(v):
                raise Erro("Aparência inválida.")
            ap[c] = v
        if bruto.get("rosto") is not None:       # as feições; quem não tem usa as do próprio nome
            ap["rosto"] = inteiro(bruto["rosto"], 0, 9999)
        g = bruto.get("genes")                   # de que rosto veio cada feição, para quem nasceu na cidade
        if g is not None:
            if not isinstance(g, list) or len(g) != FEICOES:
                raise Erro("Aparência inválida.")
            ap["genes"] = [inteiro(v, 0, 9999) for v in g]
        return ap

    def novo_morador(self, dados, quem=None):
        """Confere a criação e põe a pessoa na cidade, ainda sem casa nem ficha."""
        if not isinstance(dados, dict):
            raise Erro("Dados inválidos.")
        nome = limpar_texto(dados.get("nome"), 24)
        if len(nome) < 2:
            raise Erro("Escolha um nome com pelo menos 2 letras.")
        if any(m.nome.casefold() == nome.casefold() for m in self.moradores.values()):
            raise Erro("Já existe alguém com esse nome na cidade.")
        ap = self.conferir_aparencia(dados.get("ap"))
        tr = dados.get("tracos")
        if not isinstance(tr, list) or len(tr) != 2 or not all(isinstance(t, str) for t in tr) \
                or len(set(tr)) != 2 or any(t not in CAT["tracos"] for t in tr):
            raise Erro("Escolha dois jeitos de ser.")
        m = Morador(self.novo_id(), nome, ap, tr)
        for s in self.sistemas.values():
            s.nasceu(m, dados, quem)
        self.moradores[m.id] = m
        return m

    def criar_morador(self, dados):
        """Cria o personagem de um jogador. Devolve também a ficha, que é a chave para voltar a ele."""
        m = self.novo_morador(dados)
        token = secrets.token_urlsafe(24)
        m.chave = resumo(token)
        m.bolso = 150.0
        vago = next((l for l in self.lotes.values() if l.tipo == "casa" and not self.gente(l.id)), None)
        if vago:
            m.bolso = 0.0
            m.casa = vago.id
            vago.dinheiro = 600.0
            vago.nome = f"Casa de {m.nome}"
            self.sujo_lotes.add(vago.id)
        self.por_na_calcada(m)
        m.x += len(self.moradores) % 3 - 1
        return m, token

    def por_na_calcada(self, m):
        l = self.lotes.get(m.casa)
        l = l or next(p for p in self.lotes.values() if p.lugar == "praca")
        x, z = l.x + LOTE_L // 2, l.z + 17 if l.norte else l.z - 2
        m.x, m.z, m.y, m.andar = x + 0.5, z + 0.5, 0.0, 0

    def gente(self, lote):
        return [m for m in self.moradores.values() if m.casa == lote]

    def habitadas(self):
        """Casas com algum jogador dentro do jogo agora. As outras ficam paradas no tempo."""
        return {m.casa for m in self.moradores.values() if m.online and not m.npc and m.casa is not None}

    def deixar(self, lote, tipo, x, z, cor=0):
        """Põe algo solto no chão, como sujeira ou fogo. Pode ficar por cima de móveis."""
        o = Objeto(self.novo_id(), tipo, x, z % FAIXA, 0, lote.id, cor, andar=z // FAIXA)
        self.objetos[o.id] = o
        self.novos_obj.add(o.id)
        return o

    def sumir(self, o):
        """Tira um objeto da cidade sem pagar nada por ele."""
        del self.objetos[o.id]
        self.novos_obj.discard(o.id)
        self.fora_obj.add(o.id)
        if not o.cat.get("passa"):
            self.refazer()

    def permite(self, m, tipo, acao=None, alvo=None):
        for s in self.sistemas.values():
            s.permite(m, tipo, acao, alvo)

    def familia(self, m):
        """Todos que o mesmo jogador controla, a começar pelo personagem dele."""
        return [x for x in self.moradores.values() if x.mao == m.mao]

    def por_token(self, token):
        if not isinstance(token, str) or not token:
            return None
        r = resumo(token)
        return next((m for m in self.moradores.values() if m.chave and secrets.compare_digest(m.chave, r)), None)

    # ---------- construção ----------
    def _meu_lote(self, m):
        if m.casa is None:
            raise Erro("Você ainda não tem casa para reformar.")
        return self.lotes[m.casa]

    def _conferir_lugar(self, lote, o, ignorar=None):
        qs = o.ocupa()
        if not all(lote.contem(*q) for q in qs):
            raise Erro("Não cabe no seu lote.")
        if o.cat.get("passa"):
            if any(self.bloq.get(q) == MURO for q in qs):
                raise Erro("Tem uma parede no meio.")
            for outro in self.objetos.values():
                if outro.id != ignorar and outro.cat.get("passa") and not outro.cat.get("solto") and set(outro.quadrados()) & set(qs):
                    raise Erro("Já tem algo nesse lugar.")
            return
        if any(self.bloq.get(q) not in (None, ignorar) for q in qs):
            raise Erro("Já tem algo nesse lugar.")
        dentro = set(qs)
        for x, z in qs:
            for dx, dz in ORTO:
                if (x + dx, z + dz) in dentro and aresta(x, z, dx, dz) in self.muros:
                    raise Erro("Tem uma parede no meio.")
        if any(p.online and p.quadrado() in dentro for p in self.moradores.values()):
            raise Erro("Tem alguém parado aí.")

    def _meu_objeto(self, m, id):
        o = self.objetos.get(id) if isinstance(id, int) else None
        if not o or o.lote != self._meu_lote(m).id:
            raise Erro("Esse objeto não é da sua casa.")
        if o.cat.get("solto"):
            raise Erro("Isso não dá para mover nem vender.")
        if o.uso:
            raise Erro("Alguém está usando isso agora.")
        return o

    def retrato(self, lote):
        """Como a casa está agora, em valores que podem ser comparados e guardados."""
        return {"dinheiro": lote.dinheiro, "paredes": {k: tuple(v) for k, v in lote.paredes.items()}, "pisos": dict(lote.pisos), "telhado": lote.telhado, "relevo": dict(lote.relevo),
                "objetos": {o.id: (o.tipo, o.x, o.z, o.rot, o.cor, o.andar, dict(o.est)) for o in self.objetos.values() if o.lote == lote.id}}

    def construir(self, m, p):
        lote = self._meu_lote(m)
        with self.obra(m, lote):
            self._construir(m, lote, p)

    @contextmanager
    def obra(self, m, lote, conta=True):
        """Tudo ou nada: se algo for recusado no meio, a casa e o dinheiro voltam a ser como eram.

        Com conta=True, os sistemas são avisados da mudança, e ela pode ser desfeita.
        """
        antes = self.retrato(lote)
        eram = {i: self.objetos[i] for i in antes["objetos"]}
        try:
            yield
            self.refazer()
            self.conferir_tortas(lote)
            self.conferir_andares(lote)
            self.conferir_relevo(lote)
        except Erro:
            lote.dinheiro = antes["dinheiro"]
            lote.paredes = {k: list(v) for k, v in antes["paredes"].items()}
            lote.pisos, lote.telhado, lote.relevo = antes["pisos"], antes["telhado"], antes["relevo"]
            for i in [o.id for o in self.objetos.values() if o.lote == lote.id and o.id not in eram]:
                del self.objetos[i]
            for i, o in eram.items():
                _, o.x, o.z, o.rot, o.cor, o.andar, o.est = antes["objetos"][i]
                self.objetos[i] = o
            self.refazer()
            raise
        depois = self.retrato(lote)
        if any(antes[k] != depois[k] for k in ("dinheiro", "paredes", "pisos", "telhado", "relevo")):
            self.sujo_lotes.add(lote.id)
        for i in {**antes["objetos"], **depois["objetos"]}:
            if i not in depois["objetos"]:
                self.novos_obj.discard(i)
                self.fora_obj.add(i)
            elif antes["objetos"].get(i) != depois["objetos"][i]:
                self.fora_obj.discard(i)
                self.novos_obj.add(i)
        if conta:
            for s in self.sistemas.values():
                s.construiu(m, lote, antes, depois)

    def por(self, lote, o):
        """Põe um objeto no lote, se o lugar aceitar."""
        self._conferir_lugar(lote, o, o.id)
        self.objetos[o.id] = o
        if not o.cat.get("passa"):
            self.bloq.update(dict.fromkeys(o.ocupa(), o.id))

    def conferir_muro(self, a):
        o, x, z = a
        if torta(o):                              # essas são conferidas no fim da obra, em conferir_tortas
            return
        q = self.bloq.get((x, z))
        if q not in (None, MURO) and q == self.bloq.get((x - 1, z) if o == "v" else (x, z - 1)):
            raise Erro("A parede não pode cortar a piscina." if q == AGUA else "Tem um móvel no caminho da parede.")

    @staticmethod
    def fechados(lote, andar):
        """Quadrados do andar que as paredes fecham: os que não alcançam a borda do lote.

        Um quadrado cortado por parede torta tem dois lados, e basta um deles estar fechado.
        """
        base = FAIXA * andar
        muro = {a for a, v in lote.paredes.items() if v[0] < CERCA}
        corte = {q: a for a in muro if torta(a[0]) for q in celulas(*a)}
        x0, z0, x1, z1 = lote.x - 1, lote.z - 1 + base, lote.x + LOTE_L, lote.z + LOTE_P + base
        parte = lambda q, p: lado(*corte[q], *p) if q in corte else None
        fora, f = {(x0, z0, None)}, [(x0, z0, None)]
        partes = {}
        for x, z in corte:
            for t in AMOSTRAS:
                for p in ((x + t, z), (x + t, z + 1), (x, z + t), (x + 1, z + t)):
                    partes.setdefault((x, z), set()).add(parte((x, z), p))
        while f:
            x, z, s = f.pop()
            for dx, dz in ORTO:
                q = (x + dx, z + dz)
                if not (x0 <= q[0] <= x1 and z0 <= q[1] <= z1) or aresta(x, z, dx, dz) in muro:
                    continue
                if (x, z) not in corte and q not in corte:
                    novos = {None}
                else:
                    borda = [(x + max(dx, 0), z + t) if dx else (x + t, z + max(dz, 0)) for t in AMOSTRAS]
                    novos = {parte(q, p) for p in borda if parte((x, z), p) == s}
                for n in novos:
                    if (*q, n) not in fora:
                        fora.add((*q, n))
                        f.append((*q, n))
        return {(x, z) for x in range(x0 + 1, x1) for z in range(z0 + 1, z1)
                if any((x, z, s) not in fora for s in partes.get((x, z), (None,)))}

    def conferir_tortas(self, lote):
        """Parede diagonal ou curva toma o quadrado inteiro: nada mais pode estar nele."""
        cortados = [q for a in lote.paredes if torta(a[0]) for q in celulas(*a)]
        if not cortados:
            return
        qs = set(cortados)
        if len(qs) < len(cortados):
            raise Erro("Já tem outra parede torta aí.")
        if any(self.bloq.get(q) == AGUA for q in qs):
            raise Erro("A parede não pode cortar a piscina.")
        if any(self.bloq.get(q) != MURO for q in qs) or any(
                o.lote == lote.id and qs & set(o.ocupa()) for o in self.objetos.values() if not o.cat.get("solto")):
            raise Erro("Tem um móvel no caminho da parede.")
        if any(p.online and not p.carro and p.quadrado() in qs for p in self.moradores.values()):
            raise Erro("Tem alguém no caminho da parede.")

    def conferir_andares(self, lote):
        """O que está fora do térreo precisa de chão, apoio e escada para quem está lá."""
        objetos = [o for o in self.objetos.values() if o.lote == lote.id]
        for o in objetos:
            if o.cat.get("escada"):
                baixo, _, cima = o.pontas()
                if o.andar >= ULTIMO:
                    raise Erro("Não dá para subir mais do que isso.")
                if not lote.contem(*baixo) or not lote.contem(*cima):
                    raise Erro("A escada precisa de espaço nas duas pontas.")
                if not self.existe(baixo) or not self.existe(cima):
                    raise Erro("A escada precisa de chão nas duas pontas.")
                if any(self.bloq.get(q) == AGUA for q in (baixo, cima)):
                    raise Erro("A escada não pode dar na piscina.")
        fora = {z // FAIXA for _, z in lote.pisos} | {z // FAIXA for _, _, z in lote.paredes} | {o.andar for o in objetos}
        for a in sorted(fora - {0}):
            pisos = {q for q in lote.pisos if q[1] // FAIXA == a}
            if any(CAT["pisos"][lote.pisos[q]].get("agua") for q in pisos):
                raise Erro("Piscina só no térreo.")
            if a > 0:
                apoio = {(x, z + FAIXA) for x, z in self.fechados(lote, a - 1)}
                for _ in range(BALANCO):
                    apoio |= {(x + dx, z + dz) for x, z in apoio for dx, dz in ORTO}
                if not pisos <= apoio:
                    raise Erro("O andar de cima precisa de um cômodo fechado embaixo.")
            elif any(self.bloq.get((x, z + FAIXA)) == AGUA for x, z in pisos):
                raise Erro("Não dá para cavar embaixo da piscina.")
            for o, x, z in lote.paredes:
                juntos = celulas(o, x, z) if torta(o) else ((x, z), (x - 1, z) if o == "v" else (x, z - 1))
                if z // FAIXA == a and not set(juntos) & (pisos | self.degraus):
                    raise Erro("Faça o piso deste andar antes das paredes.")
            for o in objetos:
                if o.andar == a and not set(o.quadrados()) <= pisos:
                    raise Erro("Falta piso embaixo de um móvel.")
        for p in self.moradores.values():
            q = p.quadrado()
            if p.online and p.andar and lote.contem(*q) and not (q in self.degraus or q in self.altos and self.tem_escada(lote, p.andar)):
                raise Erro("Tem alguém no outro andar.")

    def _planos(self, lote):
        """O que o terreno precisa respeitar: cantos no nível da calçada, quadrados que só precisam ser planos entre si,
        cantos que não podem descer (há porão embaixo) e cantos que não podem subir (há um andar em cima)."""
        zero = {(x, z) for x in (lote.x, lote.x + LOTE_L) for z in range(lote.z, lote.z + LOTE_P + 1)} \
            | {(x, z) for x in range(lote.x, lote.x + LOTE_L + 1) for z in (lote.z, lote.z + LOTE_P)}
        nivel, sem_descer, sem_subir = [], set(), set()
        chao = set(self.fechados(lote, 0))
        for x, z in lote.pisos:
            if 0 <= z < FAIXA:
                chao.add((x, z))
            else:
                (sem_descer if z < 0 else sem_subir).update(cantos(x, z % FAIXA))
        for o, x, z in lote.paredes:
            if 0 <= z < FAIXA:
                if torta(o):
                    chao.update(celulas(o, x, z))
                else:
                    zero.update(((x, z), (x + 1, z) if o == "h" else (x, z + 1)))
        for o in self.objetos.values():
            if o.lote != lote.id or o.cat.get("solto") or o.cat.get("ladeira"):
                continue
            if o.cat.get("escada"):
                baixo, qs, cima = o.pontas()
                chao.update((x, z % FAIXA) for x, z in (baixo, *qs, cima) if o.andar in (0, -1))
            elif o.andar == 0:
                nivel.append({c for q in o.quadrados() for c in cantos(*q)})
        zero.update(c for q in chao for c in cantos(*q))
        return zero, nivel, sem_descer, sem_subir

    def conferir_relevo(self, lote):
        """A casa fica em chão plano, e a borda do lote, no nível da calçada."""
        r = lote.relevo
        if not r:
            return
        for (x, z), a in r.items():
            if not (lote.x <= x <= lote.x + LOTE_L and lote.z <= z <= lote.z + LOTE_P) or not BAIXO <= a <= ALTO:
                raise Erro("Pedido inválido.")
            if any(abs(a - r.get((x + dx, z + dz), 0)) > LADEIRA for dx, dz in ORTO):
                raise Erro("O terreno ficaria íngreme demais.")
        zero, nivel, sem_descer, sem_subir = self._planos(lote)
        if any(c in r for c in zero):
            raise Erro("Aqui o chão precisa ser plano. Use Aplainar, na aba Terreno.")
        if any(len({r.get(c, 0) for c in cs}) > 1 for cs in nivel):
            raise Erro("Esse móvel precisa de chão plano.")
        if any(r.get(c, 0) < 0 for c in sem_descer):
            raise Erro("O porão ficaria descoberto.")
        if any(r.get(c, 0) > 0 for c in sem_subir):
            raise Erro("O andar de cima precisa de espaço embaixo.")

    def _relevo(self, m, lote, p):
        """Sobe, desce ou aplaina os quadrados da lista. Em volta deles, a encosta se ajeita sozinha."""
        modo, qs = p.get("modo"), p.get("lista")
        if modo not in ("subir", "descer", "aplainar") or not isinstance(qs, list) or not 1 <= len(qs) <= LOTE_L * LOTE_P:
            raise Erro("Pedido inválido.")
        alvos, altura = set(), inteiro(p.get("altura", 0), BAIXO, ALTO)
        for q in qs:
            if not isinstance(q, list) or len(q) != 2:
                raise Erro("Pedido inválido.")
            q = (inteiro(q[0], 0, LARG), inteiro(q[1], 0, PROF))
            if not lote.contem(*q):
                raise Erro("Fora do seu lote.")
            alvos.update(cantos(*q))
        zero, nivel, sem_descer, sem_subir = self._planos(lote)
        antes = lote.relevo
        preso = {c: antes.get(c, 0) for cs in nivel for c in cs} | dict.fromkeys(zero, 0)
        local = lambda d: {(x - lote.x, z - lote.z): a for (x, z), a in d.items()}
        todos = {(x, z) for x in range(lote.x, lote.x + LOTE_L + 1) for z in range(lote.z, lote.z + LOTE_P + 1)}
        passo = {"subir": 1, "descer": -1}.get(modo)
        novo = mudar(local(antes), local({c: altura if passo is None else antes.get(c, 0) + passo for c in alvos}),
                     local({**dict.fromkeys(todos, BAIXO), **dict.fromkeys(sem_descer, 0), **preso}),
                     local({**dict.fromkeys(todos, ALTO), **dict.fromkeys(sem_subir, 0), **preso}), LOTE_L + 1, LOTE_P + 1)
        novo = {(x + lote.x, z + lote.z): a for (x, z), a in novo.items()}
        custo = sum(abs(novo.get(c, 0) - antes.get(c, 0)) for c in todos)
        if not custo:
            raise Erro("O terreno já está assim." if passo is None and all(antes.get(c, 0) == altura for c in alvos)
                       else "Aqui não dá: o chão precisa continuar plano perto da casa, dos móveis e da calçada."
                       if alvos & set(preso) else "O terreno não passa disso.")
        self.mexer(m, -custo * CAT["precos"]["terreno"])
        lote.relevo = novo

    def tem_escada(self, lote, andar):
        return any(z // FAIXA == andar and lote.contem(x, z) for x, z in self.degraus)

    def conferir_agua(self, lote, pisos):
        """Piscina nova precisa de lugar livre, e a antiga só sai sem ninguém dentro."""
        agua = lambda t: bool(t and CAT["pisos"][t].get("agua"))
        mudou = {q for q, t in pisos.items() if agua(t) != agua(lote.pisos.get(q))}
        if any(p.online and p.quadrado() in mudou for p in self.moradores.values()):
            raise Erro("Tem alguém aí.")
        novas = {q for q in mudou if agua(pisos[q])}
        if not novas:
            return
        if any(o.lote == lote.id and novas & set(o.quadrados()) for o in self.objetos.values()):
            raise Erro("Tem um móvel no lugar da piscina.")
        todas = novas | {q for q, t in lote.pisos.items() if agua(t)}
        for x, z in novas:
            if any((x + dx, z + dz) in todas and aresta(x, z, dx, dz) in lote.paredes for dx, dz in ORTO):
                raise Erro("A parede não pode cortar a piscina.")

    def _construir(self, m, lote, p):
        op = p.get("op")
        if op in ("comprar", "mover"):
            x, z, rot = inteiro(p.get("x"), 0, LARG), inteiro(p.get("z"), 0, PROF), inteiro(p.get("rot"), 0, 3)
            andar = inteiro(p.get("andar", 0), PORAO, ULTIMO)
            if op == "comprar":
                c = CAT["objetos"].get(p.get("tipo")) if isinstance(p.get("tipo"), str) else None
                if not c or c.get("publico"):
                    raise Erro("Isso não está à venda.")
                o = Objeto(0, p["tipo"], x, z, rot, lote.id, acabamento(p["tipo"], p.get("cor", 0)), andar=andar)
                self._conferir_lugar(lote, o)
                self.mexer(m, -c["preco"])
                o.id = self.novo_id()
                self.objetos[o.id] = o
                self._patamar(m, lote, o)
            else:
                o = self._meu_objeto(m, p.get("id"))
                teste = Objeto(0, o.tipo, x, z, rot, lote.id, andar=andar if "andar" in p else o.andar)
                self._conferir_lugar(lote, teste, o.id)
                o.x, o.z, o.rot, o.andar = x, z, rot, teste.andar
                self._patamar(m, lote, o)
        elif op == "acabar":                  # trocar cor e material é de graça
            o = self._meu_objeto(m, p.get("id"))
            o.cor = acabamento(o.tipo, p.get("cor"))
        elif op == "vender":
            o = self._meu_objeto(m, p.get("id"))
            del self.objetos[o.id]
            self.mexer(m, round(o.cat["preco"] * 0.7))
        elif op == "paredes":
            self._paredes(m, lote, p)
        elif op == "telhado":                 # também de graça
            lote.telhado = telhado(p.get("telhado"))
        elif op == "relevo":
            self._relevo(m, lote, p)
        elif op == "pisos":
            self._pisos(m, lote, p)
        else:
            raise Erro("Pedido inválido.")

    def _patamar(self, m, lote, o):
        """A escada nova já vem com o quadrado de chegada, se faltar."""
        if o.cat.get("escada") and o.andar < ULTIMO:
            q = o.pontas()[2]
            if q[1] >= FAIXA and q not in lote.pisos and lote.contem(*q):
                lote.pisos[q] = "madeira"
                self.mexer(m, -preco_piso("madeira"))

    def _paredes(self, m, lote, p):
        tipo = inteiro(p.get("tipo"), 0, 7)   # 0 derruba, 4 só pinta
        cor = inteiro(p.get("cor", 0), 0, len(CAT["tintas"]) - 1)
        lista = p.get("lista")
        if not isinstance(lista, list) or not 1 <= len(lista) <= 64:
            raise Erro("Pedido inválido.")
        nova, custo = {}, 0
        pr = CAT["precos"]
        for a in lista:
            if not isinstance(a, list) or len(a) != 3 or not isinstance(a[0], str) or a[0] not in FORMAS:
                raise Erro("Pedido inválido.")
            a = (a[0], inteiro(a[1], 0, LARG), grade_z(a[2], 0, PROF))
            if not lote.contem_aresta(*a):
                raise Erro("Fora do seu lote.")
            atual = lote.paredes.get(a)
            if tipo == 0:
                if atual:
                    nova[a] = None
            elif tipo == 4:
                if atual and atual[1] != cor:
                    nova[a] = [atual[0], cor]
                    custo += pr["pintura"] * metros(a[0])
            elif not atual or atual[0] != tipo:
                self.conferir_muro(a)
                if tipo in (PORTA, PORTAO) and torta(a[0]):
                    raise Erro("Porta e portão só vão em paredes retas.")
                if tipo in (PORTA, JANELA) and atual and atual[0] >= CERCA:
                    raise Erro("Porta e janela só vão em paredes.")
                if tipo == PORTAO and not (atual and atual[0] >= CERCA):
                    raise Erro("Portão só vai em cercas e muretas.")
                nova[a] = [tipo, atual[1] if atual else cor]
                custo += pr[MUROS[tipo]] * metros(a[0])
        self.mexer(m, -round(custo))
        for a, v in nova.items():
            if v is None:
                lote.paredes.pop(a)
            else:
                lote.paredes[a] = v

    def _pisos(self, m, lote, p):
        tipo, lista = p.get("tipo"), p.get("lista")
        if tipo is not None and (not isinstance(tipo, str) or tipo not in CAT["pisos"]):
            raise Erro("Piso inválido.")
        if not isinstance(lista, list) or not 1 <= len(lista) <= LOTE_L * LOTE_P:
            raise Erro("Pedido inválido.")
        qs = set()
        for q in lista:
            if not isinstance(q, list) or len(q) != 2:
                raise Erro("Pedido inválido.")
            q = (inteiro(q[0], 0, LARG), grade_z(q[1], 0, PROF))
            if not lote.contem(*q):
                raise Erro("Fora do seu lote.")
            if lote.pisos.get(q) != tipo:
                qs.add(q)
        if tipo:
            self.mexer(m, -preco_piso(tipo) * len(qs))
        self.conferir_agua(lote, {q: tipo for q in qs})
        for q in qs:
            if tipo:
                lote.pisos[q] = tipo
            else:
                lote.pisos.pop(q, None)

    # ---------- retratos do estado ----------
    def lote_publico(self, l):
        return {"id": l.id, "x": l.x, "z": l.z, "tipo": l.tipo, "nome": l.nome, "aberta": l.aberta, "norte": l.norte, "lugar": l.lugar,
                "baias": l.lugar in COM_BAIAS,
                "vago": l.tipo == "casa" and not self.gente(l.id),
                "paredes": [[*k, *v] for k, v in l.paredes.items()],
                "pisos": [[*k, v] for k, v in l.pisos.items()], "telhado": l.telhado,
                "relevo": [[*k, v] for k, v in l.relevo.items()]}

    def gravar(self):
        if not self.arquivo:
            return
        partes = dict(self.partes)
        for s in self.sistemas.values():
            v = s.gravar()
            if v is not None:
                partes[s.nome] = {"versao": s.versao, "dados": v}
        d = {"versao": VERSAO, "nome": self.nome, "formatos": FORMATOS, "partes": partes, "minuto": self.minuto, "prox": self.prox,
             "lotes": [{**self.lote_publico(l), "dinheiro": l.dinheiro} for l in self.lotes.values()],
             "objetos": [[o.id, o.tipo, o.x, o.z, o.rot, o.lote, o.cor, o.est, o.andar] for o in self.objetos.values()],
             "moradores": [{c: getattr(m, c) for c in CAMPOS} for m in self.moradores.values()],
             "carros": [[c.id, c.modelo, c.cor, c.lote, round(c.tanque, 1)] for c in self.carros.values()],
             "guardado": self.guardado, "rel": [[*k, v] for k, v in self.rel.items()]}
        self.arquivo.parent.mkdir(parents=True, exist_ok=True)
        tmp = self.arquivo.with_suffix(".tmp")
        with open(tmp, "w", encoding="utf-8") as f:
            json.dump(d, f, ensure_ascii=False)
            f.flush()
            os.fsync(f.fileno())
        os.replace(tmp, self.arquivo)

    def _ler(self):
        d = json.loads(self.arquivo.read_text(encoding="utf-8"))
        velha = d.get("versao")
        tem = {p: d.get("formatos", {}).get(p, 1) for p in FORMATOS}
        partes = d.get("partes", {})
        if velha not in range(1, VERSAO + 1) or any(tem[p] > FORMATOS[p] for p in FORMATOS) \
                or any(n in partes and partes[n]["versao"] > s.versao for n, s in self.sistemas.items()):
            raise SystemExit(f"{self.arquivo} é de outra versão do jogo; não vou sobrescrever.")
        antigas = [f"{p}{tem[p]}" for p in FORMATOS if tem[p] < FORMATOS[p]] \
            + [f"{n}{partes[n]['versao']}" for n, s in self.sistemas.items() if n in partes and partes[n]["versao"] < s.versao]
        if velha < VERSAO or antigas:         # guarda a cidade como estava antes de converter
            copia = self.arquivo.with_suffix("." + "-".join([f"v{velha}", *(antigas if velha == VERSAO else [])]) + ".json")
            if not copia.exists():
                copia.write_bytes(self.arquivo.read_bytes())
        for p, v in tem.items():
            for n in range(v, FORMATOS[p]):
                CONVERSORES[p, n](d)
        dx = 8 if velha == 1 else 0           # a cidade cresceu e ganhou uma avenida a oeste
        self.nome = str(d.get("nome", ""))
        self.minuto, self.prox = d["minuto"], d["prox"]
        g = d.get("guardado", {})
        for l in d["lotes"]:
            n = Lote(l["id"], l["x"] + dx, l["z"], l["tipo"], l["nome"], l["norte"])
            n.dinheiro, n.aberta, n.lugar = l["dinheiro"], l["aberta"], l.get("lugar", "")
            tintas = len(CAT["tintas"])
            n.paredes = {(o, x + dx, z): [t, c if c < tintas else 0] for o, x, z, t, c in l["paredes"]}
            try:
                n.telhado = telhado(l.get("telhado", TELHADO))
            except Erro:                      # cor ou tipo que saiu do catálogo
                pass
            n.relevo = {(x + dx, z): a for x, z, a in l.get("relevo", [])}
            for x, z, t in l["pisos"]:
                if t in CAT["pisos"]:
                    n.pisos[x + dx, z] = t
                else:
                    self.guardado["pisos"].append([n.id, x, z, t])
            self.lotes[n.id] = n
        for lid, x, z, t in g.get("pisos", []):
            if t in CAT["pisos"] and lid in self.lotes:
                self.lotes[lid].pisos.setdefault((x, z), t)
            else:
                self.guardado["pisos"].append([lid, x, z, t])
        for o in d["objetos"]:
            if velha == 1 and o[5] == -1:     # bosque e postes são refeitos com a cidade nova
                continue
            o[2] += dx
            if o[1] in CAT["objetos"]:
                self.objetos[o[0]] = Objeto(*o)
            else:
                self.guardado["objetos"].append(o)
        ocupado = {q for o in self.objetos.values() for q in o.quadrados()}
        for o in g.get("objetos", []):        # móveis de mods que voltaram
            n = Objeto(*o) if o[1] in CAT["objetos"] else None
            if n and not ocupado & set(n.quadrados()):
                self.objetos[n.id] = n
                ocupado |= set(n.quadrados())
            else:
                self.guardado["objetos"].append(o)
        for r in d["moradores"]:
            m = Morador(r["id"], r["nome"], r["ap"], r["tracos"], r["npc"])
            for c in CAMPOS:
                if c in ("nec", "hab"):       # habilidades novas começam do zero
                    getattr(m, c).update(r[c])
                elif c in r:
                    setattr(m, c, r[c])
            m.x += dx
            m.planos = [p for p in m.planos if p["acao"] in CAT["acoes"] or p["acao"] in CAT["sociais"]]
            self.moradores[m.id] = m
        self.rel = {(a, b): v for a, b, v in d["rel"]}
        for c in d.get("carros", []) + g.get("carros", []):
            if c[1] in CAT["carros"]:
                self.carros[c[0]] = Carro(*c)
            else:
                self.guardado["carros"].append(c)
        if velha == 1:
            from .cidade import ampliar
            ampliar(self)
        for n, v in partes.items():
            if n in self.sistemas:
                self.sistemas[n].abrir(v["dados"], v["versao"])
            else:
                self.partes[n] = v
