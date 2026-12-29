"""Filhos: gravidez, nascimento, adoção, o que se herda dos pais e como a criação marca quem cresce."""
import colorsys

from ..caminho import ORTO
from ..mundo import CAT, FAIXA, FEICOES, Erro, limpar_texto
from . import Sistema
from .idade import FASES, MENORES
from .familia import MAX_CASA

DURA = 2.0                     # dias da cidade
GEMEOS = 0.06
SINAIS = (0.25, 0.55, 0.8)     # em que ponto da gravidez a barriga cresce
CUSTO = 100                    # pitangas da adoção
SAUDADE = 0.35                 # abaixo disso, em cuidado, a criança sente falta
BRANCO = "#cfc9c0"
PELES = ("#f2cdaa", "#dba77f", "#b98058", "#8d5a3b", "#5f3b28", "#432a1f")
CABELOS = ("#1f1917", "#4a2b1b", "#8a5a30", "#cfa866", "#a5432f")
PANOS = ("#b9553a", "#3f7467", "#d8a23f", "#5f638f", "#7f9550", "#b86a80", "#efe4cd", "#39424f")
NOMES = (("Alice", "Aurora", "Benedita", "Cecília", "Clara", "Dandara", "Flora", "Helena", "Iara", "Janaína", "Lia", "Luna", "Maitê", "Nina", "Rosa", "Yara"),
         ("Anísio", "Antônio", "Benjamim", "Caetano", "Cauã", "Davi", "Francisco", "Heitor", "Inácio", "Joaquim", "Martim", "Miguel", "Raul", "Tomé", "Ubirajara", "Vicente"))
CARINHO = {"dar_comida": 2, "dar_banho": 2, "ninar": 3, "brincar": 5, "contar_historia": 6, "ajudar_licao": 6, "conversa_seria": 6, "abracar": 3}


def rosto(x):
    """O número das feições. Quem não escolheu usa o do nome, com a mesma conta que o jogo faz."""
    if "rosto" in x.ap:
        return x.ap["rosto"]
    h = 5381
    for c in x.nome:
        h = (h * 33 + ord(c)) & 0xFFFFFFFF
    return h % 10000


def _rgb(c):
    return [int(c[i:i + 2], 16) for i in (1, 3, 5)]


def misturar(a, b, k):
    return "#" + "".join(f"{round(x + (y - x) * k):02x}" for x, y in zip(_rgb(a), _rgb(b)))


def _luz(c):
    return colorsys.rgb_to_hls(*(v / 255 for v in _rgb(c)))[1]


def herdar(a, b, sorte):
    """Aparência e jeito de um filho de a e b, e de quem veio cada coisa (0 para nenhum dos dois)."""
    pais = (a, b)
    genes = [x.ap.get("genes") or [rosto(x)] * FEICOES for x in pais]
    seus = [sorte.randrange(10000) if sorte.random() < 0.1 else genes[sorte.randrange(2)][i] for i in range(FEICOES)]
    fios = [x for x in pais if x.ap["corcabelo"].lower() != BRANCO]      # cabelo branco é idade, não herança
    if len(fios) == 2 and sorte.random() < 0.3:          # o escuro costuma ganhar
        fios.sort(key=lambda x: -_luz(x.ap["corcabelo"]))
    else:
        fios.sort(key=lambda x: _luz(x.ap["corcabelo"]))
    porte = sorte.choice(pais)
    ap = {"base": sorte.randrange(2), "corpo": porte.ap["corpo"], "cabelo": sorte.randrange(8), "roupa": sorte.randrange(6), "acess": 0,
          "pele": misturar(a.ap["pele"], b.ap["pele"], sorte.uniform(0.2, 0.8)), "rosto": sorte.randrange(10000), "genes": seus,
          "corcabelo": fios[0].ap["corcabelo"] if fios else sorte.choice(CABELOS),
          "corroupa": sorte.choice(PANOS), "corbaixo": sorte.choice(PANOS)}
    jeito, veio = [], []
    for x in sorte.sample(pais, 2):
        op = [t for t in x.tracos if t not in jeito]
        if op and sorte.random() < 0.8:
            jeito.append(sorte.choice(op))
            veio.append(x.id)
        else:
            jeito.append(sorte.choice([t for t in CAT["tracos"] if t not in jeito]))
            veio.append(0)
    do = [sum(g == p[i] for i, g in enumerate(seus)) for p in genes]
    return ap, jeito, {"cabelo": fios[0].id if fios else 0, "jeito": veio, "rosto": 0 if do[0] == do[1] else pais[do[1] > do[0]].id}


class Filhos(Sistema):
    nome = "filhos"
    pedidos = {"batizar": "batizar", "adocao": "adocao"}

    def __init__(self, mundo):
        super().__init__(mundo)
        self.barriga = {}      # id de quem espera -> {"com": id, "de": id do jogador, "dias": dias passados}
        self.cuidado = {}      # id de bebê, criança ou adolescente -> de 0 a 1
        self.veio = {}         # id -> o que herdou de quem
        self.sem_nome = set()  # bebês que ainda estão com o nome sugerido
        self.espera = {}       # id do jogador -> (dia, crianças que esperam uma família); não vai para a cidade salva

    # ---------- cidade salva ----------
    def abrir(self, dados, versao):
        ha = self.w.moradores
        self.barriga = {int(i): b for i, b in dados["barriga"].items() if int(i) in ha and b["com"] in ha and b["de"] in ha}
        self.cuidado = {int(i): v for i, v in dados["cuidado"].items() if int(i) in ha}
        self.veio = {int(i): v for i, v in dados["veio"].items() if int(i) in ha}
        self.sem_nome = {i for i in dados["sem_nome"] if i in ha}

    def gravar(self):
        if not (self.barriga or self.cuidado or self.veio or self.sem_nome):
            return None
        return {"barriga": {str(i): {**b, "dias": round(b["dias"], 4)} for i, b in self.barriga.items()},
                "cuidado": {str(i): round(v, 4) for i, v in self.cuidado.items()},
                "veio": {str(i): v for i, v in self.veio.items()}, "sem_nome": sorted(self.sem_nome)}

    # ---------- gravidez ----------
    @staticmethod
    def _quem_espera(m, x):
        """Quem fica grávida: a pessoa de corpo feminino ou, se as duas forem, quem puxou o assunto."""
        from .lacos import _g
        return next((p for p in (m, x) if _g(p) == 0), None)

    def _jogador(self, m, x):
        return x.mao if m.npc else m.mao

    def _casa(self, dono):
        d = self.w.moradores[dono]
        if d.casa is None:
            raise Erro("Vocês precisam de uma casa primeiro.")
        esperando = sum(self.w.moradores[b["de"]].casa == d.casa for b in self.barriga.values())
        if len(self.w.gente(d.casa)) + esperando >= MAX_CASA:
            raise Erro("Não cabe mais ninguém na casa.")
        return d

    def permite(self, m, tipo, acao=None, alvo=None):
        if tipo == "obj" and acao == "treinar" and m.id in self.barriga:
            raise Erro("Melhor deixar o treino para depois da gravidez.")
        if tipo != "social" or not CAT["sociais"][acao].get("bebe"):
            return
        x = self.w.moradores[alvo]
        if "idoso" in (m.fase, x.fase):
            raise Erro("Nessa idade, o caminho é a adoção.")
        quem = self._quem_espera(m, x)
        if not quem:
            raise Erro("Vocês podem ter filhos pela adoção.")
        if quem.id in self.barriga:
            raise Erro("Já tem um bebê a caminho.")
        self._casa(self._jogador(quem, x if quem is m else m))

    def fez(self, m, acao, alvo, certo):
        if not certo:
            return
        c = CAT["sociais"][acao]
        if alvo.fase in MENORES and acao in CARINHO and m.fase not in MENORES:
            self.cuidado[alvo.id] = min(1.0, self.cuidado.get(alvo.id, 0.6) + CARINHO[acao] / 100)
        if c.get("ensina"):
            self.v._aprender(alvo, c["ensina"], c["dur"] * 2)
        if not c.get("bebe"):
            return
        self.permite(m, "social", acao, alvo.id)
        quem = self._quem_espera(m, alvo)
        outro = alvo if quem is m else m
        self.barriga[quem.id] = {"com": outro.id, "de": self._jogador(quem, outro), "dias": 0.0}
        for a, b in ((m, alvo), (alvo, m)):
            self.v.balao(a, "🤰")
            self.v.avisar(a, f"Você e {b.nome} vão ter um bebê!")
        self.w.gravar()

    def sinal(self, i):
        """De 0 a 3: quanto a barriga já aparece."""
        b = self.barriga.get(i)
        return sum(b["dias"] / DURA >= s for s in SINAIS) if b else 0

    def viver(self, m, dt, minutos):
        if m.fase in MENORES and not m.npc:              # um dia inteiro muda metade do caminho
            c = self.cuidado.get(m.id, 0.6)
            self.cuidado[m.id] = c + (m.humor() / 100 - c) * min(1.0, 0.5 * minutos / 1440)
        b = self.barriga.get(m.id)
        if not b:
            return
        antes, meio = self.sinal(m.id), b["dias"] < DURA / 2
        b["dias"] += minutos / 1440
        for n, q in (("energia", 0.02), ("fome", 0.03)):
            m.nec[n] = max(0.0, m.nec[n] - q * minutos * b["dias"] / DURA)
        if self.sinal(m.id) != antes:
            self.contar({"barriga": {m.id: self.sinal(m.id)}})
        if meio and b["dias"] >= DURA / 2:
            self.v.avisar(m, "O bebê chutou! Metade do caminho.")
        if b["dias"] >= DURA and not (m.carro or m.rota or m.pose == "nadar"):
            self._nascer(m, b)

    def _nascer(self, m, b):
        w, outro = self.w, self.w.moradores[b["com"]]
        dono = w.moradores[b["de"]]
        if dono.casa is None or not dono.online:         # espera a família estar na cidade
            return
        del self.barriga[m.id]
        dois = self.v.sorte.random() < GEMEOS and len(w.gente(dono.casa)) + 2 <= MAX_CASA
        novos = []
        for _ in range(2 if dois else 1):
            ap, jeito, veio = herdar(m, outro, self.v.sorte)
            n = w.sistemas["familia"].chega(dono, {"nome": self._nome(ap["base"]), "ap": ap, "tracos": jeito, "fase": "bebe"})
            x, z = self._ao_lado(m)
            n.x, n.z, n.y, n.andar = x + 0.5, z % FAIXA + 0.5, m.y, m.andar
            w.sistemas["lacos"].pais[n.id] = [m.id, outro.id]
            for p in (m, outro):
                w.mudar_relacao(p.id, n.id, 80 - w.relacao(p.id, n.id))
            self.veio[n.id], self.cuidado[n.id] = veio, 0.7
            self.sem_nome.add(n.id)
            novos.append(n)
        for p in {m.id: m, outro.id: outro}.values():
            self.v.balao(p, "👶")
            self.v.avisar(p, "Nasceram gêmeos!" if dois else "O bebê nasceu!")
            p.nec["lazer"] = min(100.0, p.nec["lazer"] + 30)
        self.contar({"barriga": {m.id: 0}, "nasceu": [n.id for n in novos], "nomes": [n.nome for n in novos],
                     "pais": [m.nome, outro.nome], "de": dono.id})
        w.gravar()

    def _ao_lado(self, m):
        """Um quadrado livre junto de m, no mesmo cômodo; sem nenhum, o dela mesma."""
        w, (x, z) = self.w, m.quadrado()
        com_gente = {p.quadrado() for p in w.moradores.values() if p.online}
        agua = w.sistemas["piscina"].agua
        for dx, dz in ORTO:
            q = x + dx, z + dz
            if w.livre(*q) and w.passa(x, z, dx, dz) and q not in com_gente and not agua(q):
                return q
        return x, z

    def _nome(self, base):
        usados = {m.nome.casefold() for m in self.w.moradores.values()}
        livres = [n for n in NOMES[base] if n.casefold() not in usados]
        if livres:
            return self.v.sorte.choice(livres)
        k = 2
        while f"{NOMES[base][0]} {k}".casefold() in usados:
            k += 1
        return f"{NOMES[base][0]} {k}"

    def batizar(self, m, p):
        """Troca o nome sugerido de um bebê que acabou de chegar. Vale uma vez."""
        x = self.w.moradores.get(p.get("id")) if isinstance(p.get("id"), int) else None
        if not x or x.mao != m.mao or x.id not in self.sem_nome:
            raise Erro("Esse nome já está escolhido.")
        nome = limpar_texto(p.get("nome"), 24)
        if len(nome) < 2:
            raise Erro("Escolha um nome com pelo menos 2 letras.")
        if any(o is not x and o.nome.casefold() == nome.casefold() for o in self.w.moradores.values()):
            raise Erro("Já existe alguém com esse nome na cidade.")
        x.nome = nome
        self.sem_nome.discard(x.id)
        self.v.eventos.append((None, ["mor", x.publico()]))
        self.w.gravar()

    # ---------- adoção ----------
    def adocao(self, m, p):
        """Sem "escolha", mostra quem espera uma família hoje. Com ela, leva a criança para casa."""
        if m.fase in MENORES:
            raise Erro("Só gente adulta pode adotar.")
        dono = self._casa(m.mao)
        dia = int(self.w.minuto // 1440)
        if self.espera.get(m.mao, (-1,))[0] != dia:
            self.espera[m.mao] = (dia, [self._crianca(f) for f in ("bebe", "crianca", "adolescente")])
        lista = self.espera[m.mao][1]
        if "escolha" not in p:
            return self.contar({"adocao": lista, "custo": CUSTO}, m)
        i = p["escolha"]
        if not isinstance(i, int) or isinstance(i, bool) or not 0 <= i < len(lista) or not lista[i]:
            raise Erro("Essa criança já encontrou uma família.")
        if self.w.saldo(m) < CUSTO:
            raise Erro("Faltam pitangas para isso.")
        q = lista[i]
        if any(x.nome.casefold() == q["nome"].casefold() for x in self.w.moradores.values()):
            q["nome"] = self._nome(q["ap"]["base"])
        lacos = self.w.sistemas["lacos"]
        par = lacos.par.get(m.id, (0, ""))
        outro = self.w.moradores.get(par[0]) if par[1] == "casamento" else None
        n = self.w.sistemas["familia"].chega(dono, dict(q))
        self.w.mexer(m, -CUSTO)
        lista[i] = None
        lacos.pais[n.id] = [m.id] + ([outro.id] if outro else [])
        self.cuidado[n.id] = 0.5
        if n.fase == "bebe":
            self.sem_nome.add(n.id)
        self.contar({"nasceu": [n.id], "nomes": [n.nome], "pais": [m.nome] + ([outro.nome] if outro else []), "de": dono.id, "adotou": True})
        self.w.gravar()

    def _crianca(self, fase):
        s = self.v.sorte
        base = s.randrange(2)
        return {"nome": self._nome(base), "fase": fase, "tracos": s.sample(sorted(CAT["tracos"]), 2),
                "ap": {"base": base, "corpo": s.randrange(3), "cabelo": s.randrange(8), "roupa": s.randrange(6), "acess": 0, "rosto": s.randrange(10000),
                       "pele": s.choice(PELES), "corcabelo": s.choice(CABELOS), "corroupa": s.choice(PANOS), "corbaixo": s.choice(PANOS)}}

    # ---------- crescer ----------
    def cresceu(self, m):
        """A criação deixa marca: quem foi bem cuidado aprende mais fácil o que já gosta de fazer."""
        self.sem_nome.discard(m.id)
        c = self.cuidado.get(m.id)
        if c is None:
            return
        if m.fase not in MENORES:
            del self.cuidado[m.id]
        if c >= 0.7:
            for h in sorted(m.hab, key=m.hab.get, reverse=True)[:2]:
                m.hab[h] = min(10.0, m.hab[h] + 0.8)
            self.v.avisar(m, "A infância foi cheia de carinho e deixou boas marcas." if m.fase not in MENORES else "Cresceu com muito carinho.")
        elif c < SAUDADE:
            m.nec["companhia"] = min(m.nec["companhia"], 30.0)
            self.v.avisar(m, "Cresceu sentindo falta de atenção.")

    # ---------- o que se vê ----------
    def chegou(self, m):
        if self.sinal(m.id):
            self.contar({"barriga": {m.id: self.sinal(m.id)}})

    def publico(self):
        return {"barriga": {i: self.sinal(i) for i in self.barriga if self.w.moradores[i].online and self.sinal(i)}}

    def painel(self, m):
        w, lacos = self.w, self.w.sistemas["lacos"]
        espera = [{"id": i, "nome": w.moradores[i].nome, "com": w.moradores[b["com"]].nome, "p": round(b["dias"] / DURA, 2),
                   "falta": round(max(0.0, DURA - b["dias"]), 1)}
                  for i, b in self.barriga.items() if m.id in (i, b["com"]) or b["de"] == m.mao]
        filhos = [{"id": x.id, "nome": x.nome, "fase": x.fase, "cuidado": round(self.cuidado.get(x.id, 0.6), 2), "batizar": x.id in self.sem_nome,
                   "veio": {"cabelo": self._de(v["cabelo"]), "rosto": self._de(v["rosto"]), "jeito": [[t, self._de(i)] for t, i in zip(x.tracos, v["jeito"])]}
                   if (v := self.veio.get(x.id)) else None}
                  for x in w.familia(m) if x.fase in MENORES]
        return {"espera": espera, "filhos": filhos, "gravidas": list(self.barriga), "adota": m.fase not in MENORES}

    def _de(self, i):
        return self.w.moradores[i].nome if i in self.w.moradores else ""
