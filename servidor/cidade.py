"""Fundação da cidade: ruas, praça, cooperativa, casas iniciais e vizinhos."""
import random

from .mundo import CAT, JANELA, LARG, LOTE_P, PAREDE, PORTA, PROF, Carro, Lote, Morador, Objeto

COLUNAS = [12 + 16 * i for i in range(5)]


class Obra:
    """Desenha num lote com coordenadas locais, com a rua sempre em z = 16."""

    def __init__(self, mundo, lote):
        self.m, self.l = mundo, lote

    def obj(self, tipo, x, z, rot=0, cor=0):
        o = Objeto(self.m.novo_id(), tipo, 0, 0, rot, self.l.id, cor)
        d = o.tamanho()[1]
        if not self.l.norte:
            z = LOTE_P - z - d
            o.rot = {0: 2, 2: 0}.get(rot, rot)
        o.x, o.z = self.l.x + x, self.l.z + z
        self.m.objetos[o.id] = o

    def aresta(self, o, x, z, tipo, cor):
        if not self.l.norte:
            z = LOTE_P - z if o == "h" else LOTE_P - 1 - z
        self.l.paredes[o, self.l.x + x, self.l.z + z] = [tipo, cor]

    def sala(self, x, z, w, d, cor, piso):
        for i in range(w):
            self.aresta("h", x + i, z, PAREDE, cor)
            self.aresta("h", x + i, z + d, PAREDE, cor)
        for j in range(d):
            self.aresta("v", x, z + j, PAREDE, cor)
            self.aresta("v", x + w, z + j, PAREDE, cor)
        self.piso(x, z, w, d, piso)

    def piso(self, x, z, w, d, piso):
        for i in range(w):
            for j in range(d):
                zz = z + j if self.l.norte else LOTE_P - 1 - z - j
                self.l.pisos[self.l.x + x + i, self.l.z + zz] = piso


def casa_simples(ob, cor):
    ob.sala(3, 4, 8, 7, cor, "madeira")
    for i in range(3):                                   # banheiro
        ob.aresta("h", 8 + i, 7, PAREDE, cor)
        ob.aresta("v", 8, 4 + i, PAREDE, cor)
    ob.aresta("v", 8, 6, PORTA, cor)
    ob.piso(8, 4, 3, 3, "ladrilho")
    ob.aresta("h", 6, 11, PORTA, cor)
    for a in (("h", 4, 11), ("h", 9, 11), ("v", 3, 8), ("v", 11, 8), ("h", 5, 4), ("h", 9, 4)):
        ob.aresta(*a, JANELA, cor)
    ob.piso(6, 11, 1, 5, "pedra")
    ob.obj("cama", 3, 4, 0, cor)
    ob.obj("chuveiro", 10, 4, 0)
    ob.obj("pia", 9, 4, 0)
    ob.obj("geladeira", 10, 7, 3)
    ob.obj("fogao", 10, 8, 3)
    ob.obj("mesa", 7, 8, 0)
    ob.obj("cadeira", 7, 7, 0, cor)
    ob.obj("sofa", 3, 9, 1, cor)
    ob.obj("luminaria", 6, 4, 0)
    ob.obj("canteiro", 1, 12)
    ob.obj("canteiro", 2, 12)
    ob.obj("arvore", 12, 13)
    ob.obj("arbusto", 4, 11)
    ob.obj("arbusto", 9, 11)


def praca(ob):
    ob.piso(5, 0, 4, 16, "pedra")
    ob.piso(0, 6, 14, 4, "pedra")
    ob.piso(4, 5, 6, 6, "pedra")
    ob.obj("fonte", 5, 6)
    for x, z, r in ((2, 5, 0), (10, 5, 0), (2, 10, 2), (10, 10, 2)):
        ob.obj("banco", x, z, r)
    ob.piso(10, 1, 3, 3, "madeira")
    ob.obj("coreto", 11, 1, 0)
    ob.obj("damas", 2, 13, 0)
    ob.obj("damas", 11, 13, 0)
    ob.obj("churrasqueira", 2, 2, 0)
    for x, z in ((0, 0), (4, 3), (0, 4), (13, 5), (0, 11), (13, 11), (4, 14), (9, 14)):
        ob.obj("arvore", x, z)
    for x, z in ((4, 5), (9, 5), (4, 10), (9, 10)):
        ob.obj("poste", x, z)


def cooperativa(ob):
    ob.sala(1, 6, 12, 7, 2, "barro")
    for z in range(6, 13):
        ob.aresta("v", 7, z, PAREDE, 2)
    ob.piso(7, 6, 6, 7, "pedra")
    for a in (("h", 3, 13), ("h", 4, 13), ("h", 9, 13), ("h", 10, 13), ("v", 7, 11)):
        ob.aresta(*a, PORTA, 2)
    for a in (("h", 1, 13), ("h", 6, 13), ("h", 7, 13), ("h", 12, 13), ("v", 1, 9), ("v", 13, 9)):
        ob.aresta(*a, JANELA, 2)
    ob.obj("balcao_cafe", 2, 7, 0)
    ob.obj("balcao_cafe", 4, 7, 0)
    ob.obj("mesa", 1, 10, 0)
    ob.obj("cadeira", 1, 11, 2, 1)
    ob.obj("cadeira", 5, 11, 3, 1)
    ob.obj("bancada_oficina", 8, 6, 0)
    ob.obj("bancada_oficina", 10, 6, 0)
    ob.obj("luminaria", 6, 6)
    ob.obj("luminaria", 12, 6)
    for z in (1, 3):
        ob.obj("horta", 2, z, 0)
        ob.obj("horta", 6, z, 0)
    ob.obj("vaso", 2, 13)
    ob.obj("vaso", 11, 13)


def casa_varanda(ob, cor):
    """Planta comprida, com quarto separado e varanda."""
    ob.sala(2, 3, 10, 7, cor, "madeira")
    for j in range(7):
        ob.aresta("v", 6, 3 + j, PAREDE, cor)
    ob.aresta("v", 6, 8, PORTA, cor)
    for i in range(3):
        ob.aresta("h", 9 + i, 6, PAREDE, cor)
        ob.aresta("v", 9, 3 + i, PAREDE, cor)
    ob.aresta("v", 9, 5, PORTA, cor)
    ob.piso(9, 3, 3, 3, "azulejo")
    ob.piso(6, 6, 6, 4, "barro")
    ob.piso(3, 10, 8, 2, "madeira")
    ob.piso(8, 12, 1, 4, "pedra")
    ob.aresta("h", 8, 10, PORTA, cor)
    for a in (("h", 3, 10), ("h", 10, 10), ("v", 2, 5), ("v", 12, 8), ("h", 4, 3), ("h", 7, 3)):
        ob.aresta(*a, JANELA, cor)
    ob.obj("cama", 2, 3, 0, cor % 6)
    ob.obj("guarda_roupa", 4, 3, 0, cor % 6)
    ob.obj("tapete", 3, 6, 0, (cor + 2) % 6)
    ob.obj("chuveiro", 11, 3, 0)
    ob.obj("pia", 10, 3, 0, (cor + 1) % 6)
    ob.obj("geladeira", 11, 6, 3, cor % 6)
    ob.obj("fogao", 11, 7, 3)
    ob.obj("sofa", 6, 3, 1, (cor + 3) % 6)
    ob.obj("mesa", 7, 7, 0)
    ob.obj("cadeira", 7, 6, 0, cor % 6)
    ob.obj("planta_grande", 6, 9, 0, cor % 6)
    ob.obj("rede", 4, 10, 0, (cor + 1) % 6)
    ob.obj("canteiro", 1, 13)
    ob.obj("canteiro", 2, 13)
    ob.obj("ipe", 12, 13)
    ob.obj("arbusto", 5, 13)
    ob.obj("arbusto", 11, 11)


def predio(ob, cor, piso, janelas=(2, 5, 11)):
    """Salão público com porta dupla à direita e três vagas de carro à esquerda."""
    ob.sala(1, 2, 12, 9, cor, piso)
    for x in (8, 9):
        ob.aresta("h", x, 11, PORTA, cor)
    for x in janelas:
        ob.aresta("h", x, 11, JANELA, cor)
    for a in (("v", 1, 6), ("v", 13, 6), ("h", 4, 2), ("h", 9, 2)):
        ob.aresta(*a, JANELA, cor)
    ob.piso(8, 11, 2, 5, "pedra")


def garagem(ob):
    predio(ob, 3, "pedra", janelas=(11,))
    ob.obj("elevador", 2, 3, 0)
    ob.obj("vitrine", 5, 6, 0, 3)
    ob.obj("bancada_oficina", 5, 2, 0)
    ob.obj("bancada_oficina", 9, 2, 0)
    ob.obj("sofa", 11, 6, 3, 1)
    ob.obj("bomba", 6, 13, 3)
    ob.obj("palmeira", 12, 13)


def teatro(ob):
    predio(ob, 5, "madeira")
    ob.obj("palco", 2, 2, 0)
    for x in (2, 4):
        for z in (6, 8):
            ob.obj("cadeira", x, z, 2, 0)
            ob.obj("cadeira", x + 1, z, 2, 0)
    ob.obj("tapete", 9, 5, 0, 3)
    ob.obj("luminaria", 1, 2)
    ob.obj("planta_grande", 11, 2, 0, 3)
    ob.obj("planta_grande", 1, 10, 0, 3)
    ob.obj("piano", 7, 2, 0)
    for z in (4, 6, 8):
        ob.obj("prancheta", 12, z, 3)
    ob.obj("ipe", 12, 13)
    ob.obj("vaso", 7, 12, 0, 2)


def radio(ob):
    predio(ob, 2, "azulejo")
    ob.obj("mesa_som", 2, 3, 0)
    ob.obj("mesa_som", 5, 3, 0)
    ob.obj("escrivaninha", 9, 2, 0)
    ob.obj("escrivaninha", 11, 5, 3)
    ob.obj("sofa", 2, 8, 0, 2)
    ob.obj("mesinha", 5, 8)
    ob.obj("tapete", 7, 6, 0, 1)
    ob.obj("planta_grande", 12, 10, 0, 1)
    ob.obj("radio", 1, 10, 0, 2)
    ob.obj("luminaria", 1, 3)
    ob.obj("aquario", 1, 6, 1)
    ob.obj("poste", 7, 13)
    ob.obj("arvore", 12, 13)


def clinica(ob):
    predio(ob, 4, "ladrilho")
    for x in (2, 4, 6):
        ob.obj("maca", x, 2, 0)
    ob.obj("mesa_consulta", 10, 3, 0)
    ob.obj("mesa_consulta", 10, 6, 0)
    for x in (2, 3, 4):
        ob.obj("cadeira", x, 9, 2, 1)
    ob.obj("planta_grande", 12, 9, 0, 1)
    ob.obj("aquario", 6, 9, 2, 1)
    ob.obj("tapete", 6, 5, 0, 1)
    ob.obj("cadeira", 11, 5, 2, 1)
    ob.obj("comoda", 1, 5, 1, 1)
    ob.obj("palmeira", 12, 13)
    ob.obj("vaso", 7, 12, 0, 1)


def biblioteca(ob):
    predio(ob, 0, "madeira")
    for x in (2, 4, 7, 10):
        ob.obj("estante", x, 2, 0)
    for x in (2, 5):
        ob.obj("mesa", x, 6, 0)
        ob.obj("cadeira", x, 7, 2, 4)
    ob.obj("escrivaninha", 11, 6, 3)
    ob.obj("tapete", 2, 8, 0, 4)
    ob.obj("luminaria", 1, 10)
    ob.obj("poltrona", 7, 5, 0, 1)
    ob.obj("planta_grande", 12, 10, 0, 4)
    ob.obj("damas", 10, 9)
    ob.obj("poltrona", 2, 9, 1, 4)
    ob.obj("arvore", 12, 13)
    ob.obj("banco", 11, 11, 0)


def mercado(ob):
    ob.piso(0, 0, 14, 12, "pedra")
    ob.piso(7, 12, 3, 4, "pedra")
    for i, (x, z) in enumerate(((1, 1), (4, 1), (8, 1), (11, 1), (1, 6), (4, 6), (8, 6), (11, 6))):
        ob.obj("banca", x, z, 0, i % 6)
    ob.obj("forno", 0, 9, 1)
    ob.obj("saco", 13, 9, 3, 1)
    ob.obj("mesa", 5, 9)
    ob.obj("cadeira", 5, 10, 2, 2)
    ob.obj("palmeira", 12, 13)
    for x in (0, 13):
        ob.obj("poste", x, 4)


def parque(ob):
    ob.obj("lago", 3, 2, 0)
    ob.piso(2, 8, 10, 1, "madeira")
    ob.piso(7, 9, 2, 7, "pedra")
    for x in (3, 9):
        ob.obj("banco", x, 9, 2)
    for t, x, z in (("ipe", 0, 0), ("palmeira", 1, 5), ("arvore", 12, 0), ("ipe", 13, 5), ("palmeira", 12, 9),
                    ("arvore", 0, 10), ("arvore", 13, 13), ("ipe", 10, 13)):
        ob.obj(t, x, z)
    ob.obj("saco", 11, 11, 0, 3)
    ob.obj("churrasqueira", 5, 11)
    for x in (6, 9):
        ob.obj("poste", x, 12)


VIZINHOS = [
    ("Zuleica Prado", ["maoverde", "sociavel"], {"cabelo": 3, "corpo": 2, "roupa": 1, "pele": "#8d5a3b",
     "corcabelo": "#d8d3cb", "corroupa": "#c4553d", "corbaixo": "#3f5d5a"}),
    ("Téo Marimbondo", ["criativo", "notivago"], {"cabelo": 2, "corpo": 0, "roupa": 0, "pele": "#d9a47c",
     "corcabelo": "#5b3420", "corroupa": "#e0b040", "corbaixo": "#4a4f73"}),
    ("Nadir Campos", ["trabalhador", "guloso"], {"cabelo": 1, "corpo": 1, "roupa": 2, "pele": "#5f3b28",
     "corcabelo": "#1f1917", "corroupa": "#3f8f86", "corbaixo": "#6b4a35"}),
]
OFICIOS = {"Zuleica Prado": "terra", "Téo Marimbondo": "artes", "Nadir Campos": "cozinha"}
CHEGADOS = {
    "Quintal da Iracy": ("caramujo", 2, [
        ("Iracy Monteiro", ["sociavel", "caprichoso"], "voz", {"cabelo": 4, "corpo": 1, "roupa": 2, "pele": "#b98058",
         "corcabelo": "#1f1917", "corroupa": "#7f9f4d", "corbaixo": "#39424f"}),
        ("Dario Nogueira", ["trabalhador", "sossegado"], "mecanica", {"cabelo": 0, "corpo": 2, "roupa": 0, "pele": "#8d5a3b",
         "corcabelo": "#5b3420", "corroupa": "#4a6a9a", "corbaixo": "#39424f"})]),
    "Casa Amarela": ("joaninha", 3, [
        ("Lila Sampaio", ["criativo", "sociavel"], "palco", {"cabelo": 1, "corpo": 0, "roupa": 0, "pele": "#432a1f",
         "corcabelo": "#1f1917", "corroupa": "#c9718f", "corbaixo": "#f0e6d2"}),
        ("Osvaldo Reis", ["caprichoso", "guloso"], "cuidado", {"cabelo": 5, "corpo": 1, "roupa": 2, "pele": "#f2cdaa",
         "corcabelo": "#d8d3cb", "corroupa": "#3f8f86", "corbaixo": "#6b4a35"})]),
}
# lotes da ampliação: (id, x, z, fica ao norte da rua, lugar, nome); sem lugar é casa
LESTE = [100, 116, 132]
NOVOS = [(100, 8, True, "garagem", "Garagem Pé na Tábua"), (116, 8, True, "teatro", "Teatro Caju"), (132, 8, True, "", ""),
         (100, 32, False, "radio", "Rádio Varanda"), (116, 32, False, "", ""), (132, 32, False, "", ""),
         (12, 50, True, "", ""), (28, 50, True, "", ""), (44, 50, True, "biblioteca", "Biblioteca do Bairro"),
         (60, 50, True, "", ""), (76, 50, True, "", ""),
         (12, 74, False, "", ""), (28, 74, False, "clinica", "Clínica Boa Hora"), (44, 74, False, "parque", "Parque do Açude"),
         (60, 74, False, "", ""), (76, 74, False, "", ""),
         (100, 50, True, "mercado", "Mercado da Travessa"), (116, 50, True, "", ""), (132, 50, True, "", ""),
         (100, 74, False, "", ""), (116, 74, False, "", ""), (132, 74, False, "", "")]


def morar(mundo, casa, nome, tracos, ap, oficio, sorte):
    m = Morador(mundo.novo_id(), nome, ap, tracos, npc=True)
    m.casa = casa.id
    m.nec = {k: sorte.uniform(55, 90) for k in m.nec}
    mundo.moradores[m.id] = m
    mundo.por_na_calcada(m)
    m.x += sorte.randint(-2, 2)
    empregar(m, oficio, sorte)


def empregar(m, oficio, sorte):
    n = sorte.randint(0, 2)
    m.trab = {"c": oficio, "n": n, "r": None, "p": 40.0, "ritmo": "normal", "auto": True, "dia": -1, "min": 0.0, "aviso": -1}
    h = CAT["carreiras"][oficio]["hab"]
    m.hab[h] = max(m.hab[h], n + 0.5)


def fundar(mundo):
    """Cidade nova: a rua antiga, com praça e cooperativa, e depois a ampliação."""
    sorte = random.Random(7)
    n = 0
    for i, x in enumerate(COLUNAS):
        for norte in (True, False):
            z = 8 if norte else 32
            if i == 2:
                l = Lote(n, x, z, "publico", "Praça da Fonte" if norte else "Cooperativa", norte)
                mundo.lotes[n] = l
                (praca if norte else cooperativa)(Obra(mundo, l))
            else:
                l = Lote(n, x, z, "casa", "Casa vaga", norte)
                mundo.lotes[n] = l
                casa_simples(Obra(mundo, l), (0, 1, 4, 5, 3)[(i * 2 + (not norte)) % 5])
            n += 1
    casa = next(l for l in mundo.lotes.values() if l.tipo == "casa" and l.norte and l.x == COLUNAS[1])
    casa.nome, casa.dinheiro = "Casa dos Ipês", 800.0
    for l in mundo.lotes.values():
        if l.tipo == "publico":
            l.lugar = "praca" if l.norte else "cooperativa"
    for nome, tracos, ap in VIZINHOS:
        morar(mundo, casa, nome, tracos, ap, OFICIOS[nome], sorte)
    ob = Obra(mundo, casa)
    ob.obj("cama", 4, 4, 0, 1)
    ob.obj("cama", 5, 4, 0, 4)
    ob.obj("cavalete", 9, 10, 2)
    ob.obj("violao", 7, 10, 2)
    ampliar(mundo)


def ampliar(mundo):
    """Acrescenta as avenidas, a segunda rua e o lado leste. Também atualiza cidades da primeira versão."""
    sorte = random.Random(11)
    for l in mundo.lotes.values():
        if l.tipo == "publico" and not l.lugar:
            l.lugar = "praca" if l.norte else "cooperativa"
    n = max(mundo.lotes)
    for i, (x, z, norte, lugar, nome) in enumerate(NOVOS):
        n += 1
        l = Lote(n, x, z, "publico" if lugar else "casa", nome or "Casa vaga", norte)
        l.lugar = lugar
        mundo.lotes[n] = l
        ob = Obra(mundo, l)
        if lugar:
            {"garagem": garagem, "teatro": teatro, "radio": radio, "clinica": clinica, "biblioteca": biblioteca,
             "mercado": mercado, "parque": parque}[lugar](ob)
        else:
            (casa_varanda if i % 2 else casa_simples)(ob, (4, 1, 0, 5, 2, 3)[i % 6])

    def solto(tipo, x, z, cor=-1):
        o = Objeto(mundo.novo_id(), tipo, x, z, 0, -1, cor)
        mundo.objetos[o.id] = o

    for l in list(mundo.lotes.values()):                 # um poste em frente a cada lote
        solto("poste", l.x + 11, l.z + 16 if l.norte else l.z - 1)
    for a in CAT["mapa"]["avenidas"]:
        for z in range(34, 66, 8):
            solto("poste", a + 3, z)
    usados = set()
    for _ in range(230):                                 # bosque ao redor
        x, z = sorte.randrange(LARG), sorte.choice((*range(0, 7), *range(92, PROF)))
        if (x, z) not in usados:
            usados.add((x, z))
            solto(sorte.choice(("arvore", "arvore", "ipe", "palmeira", "arbusto", "arbusto")), x, z)
    for m in mundo.moradores.values():                   # quem já morava aqui ganha ofício
        if m.npc and not m.trab and m.nome in OFICIOS:
            empregar(m, OFICIOS[m.nome], sorte)
    vagas = [l for l in mundo.lotes.values() if l.tipo == "casa" and l.x in LESTE]
    nomes = {m.nome.casefold() for m in mundo.moradores.values()}
    for (nome, (modelo, cor, gente)), casa in zip(CHEGADOS.items(), (vagas[1], vagas[4]), strict=True):
        casa.nome, casa.dinheiro = nome, 900.0
        ob = Obra(mundo, casa)
        for pessoa, tracos, oficio, ap in gente:
            if pessoa.casefold() not in nomes:
                morar(mundo, casa, pessoa, tracos, ap, oficio, sorte)
        c = Carro(mundo.novo_id(), modelo, cor, casa.id)
        mundo.carros[c.id] = c
        livre = {q for o in mundo.objetos.values() for q in o.quadrados()}
        for x, z in ((4, 4), (5, 4), (3, 6), (7, 4)):    # segunda cama onde couber
            o = Objeto(0, "cama", casa.x + x, casa.z + (z if casa.norte else LOTE_P - z - 2), 0 if casa.norte else 2, casa.id, cor)
            qs = o.quadrados()
            parede = any(casa.paredes.get(("h", a, max(b for _, b in qs))) for a, _ in qs)
            if not livre & set(qs) and not parede:
                ob.obj("cama", x, z, 0, cor)
                break
