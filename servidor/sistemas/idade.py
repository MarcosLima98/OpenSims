"""Fases da vida: quanto dura cada uma, o que dá para fazer nela e quando a pessoa faz aniversário."""
from ..mundo import CAT, Erro
from . import Sistema

# nome, duração em dias da cidade no ritmo normal (0: não passa sozinha)
FASES = {"bebe": ("Bebê", 3), "crianca": ("Criança", 7), "adolescente": ("Adolescente", 7),
         "jovem": ("Jovem", 14), "adulto": ("Adulto", 21), "idoso": ("Idoso", 0)}
ORDEM = list(FASES)
MENORES = ("bebe", "crianca", "adolescente")
RITMOS = {"desligado": 0.0, "lento": 0.5, "normal": 1.0, "rapido": 3.0}
APRENDE = {"crianca": 1.25, "adolescente": 1.15}
BEBE_FAZ = {"dormir", "cochilar", "sentar", "relaxar", "assistir", "dancar", "contemplar", "olhar_peixes"}
BEBE_FALA = {"conversar", "abracar", "piada", "elogiar", "dancar_junto"}        # com bebê, dos dois lados
CRIANCA_NAO = {"cozinhar", "milho", "assar", "montar", "treinar", "reparar", "apagar"}
DE_MAIS_VELHO = {"construir", "carro", "colar", "desfazer", "refazer", "tecnico", "faxina", "pagar_conta", "debito", "imprevistos"}
POUCO = 25.0                   # abaixo disso o bebê reclama
FALTA = {"fome": "está com fome", "higiene": "precisa de um banho", "energia": "está com sono",
         "lazer": "quer brincar", "companhia": "quer companhia"}


def sabe(fase, acao):
    """Se a idade permite uma ação com objeto."""
    if fase == "bebe":
        return acao in BEBE_FAZ
    return fase != "crianca" or not (acao in CRIANCA_NAO or CAT["acoes"][acao].get("paga"))


class Idade(Sistema):
    nome = "idade"
    pedidos = {"aniversario": "comemorar", "ritmo_vida": "mudar_ritmo"}

    def __init__(self, mundo):
        super().__init__(mundo)
        self.dias, self.ritmos = {}, {}       # id -> dias na fase; id do jogador -> ritmo (sem nada: desligado)
        self.avisou = {}                      # id -> minuto da última reclamação do bebê

    def abrir(self, dados, versao):
        for i, (fase, dias) in dados["gente"].items():
            m = self.w.moradores.get(int(i))
            if m and fase in FASES:
                m.fase, self.dias[m.id] = fase, dias
        self.ritmos = {int(i): r for i, r in dados["ritmos"].items() if r in RITMOS and int(i) in self.w.moradores}

    def gravar(self):
        return {"gente": {str(m.id): [m.fase, round(self.dias.get(m.id, 0.0), 4)] for m in self.w.moradores.values() if not m.npc},
                "ritmos": {str(i): r for i, r in self.ritmos.items()}}

    def nasceu(self, m, dados, quem=None):
        fase = dados.get("fase", "jovem")
        if not isinstance(fase, str) or fase not in FASES:
            raise Erro("Escolha uma idade.")
        if not quem:
            if fase in MENORES:
                raise Erro("O primeiro da casa precisa ser jovem, adulto ou idoso.")
            self.ritmos[m.id] = "normal"
        m.fase = fase

    # ---------- o tempo ----------
    def viver(self, m, dt, minutos):
        if m.npc:
            return
        if m.fase == "bebe":
            self._reclamar(m)
        dur, k = FASES[m.fase][1], RITMOS[self.ritmos.get(m.mao, "desligado")]
        if not dur or not k:
            return
        antes = self.dias.get(m.id, 0.0)
        agora = self.dias[m.id] = antes + k * minutos / 1440
        if antes < dur - 1 <= agora:
            self.v.avisar(m, "O aniversário está chegando!")
        if agora >= dur and not m.carro and not (m.fila and m.fila[0].fase == "fazendo"):
            self._crescer(m)

    def _reclamar(self, m):
        pior = min(m.nec, key=m.nec.get)
        if m.nec[pior] < POUCO and self.w.minuto - self.avisou.get(m.id, -999) > 60:
            self.avisou[m.id] = self.w.minuto
            self.v.balao(m, "🍼")
            self.v.avisar(m, FALTA[pior] + ".")

    def _crescer(self, m):
        m.fase = ORDEM[ORDEM.index(m.fase) + 1]
        self.dias[m.id] = 0.0
        m.nec["lazer"] = min(100.0, m.nec["lazer"] + 30)
        m.dia_planos = -1                     # planos novos, que cabem na idade nova
        self.v.balao(m, "🎂")
        for s in self.w.sistemas.values():
            s.cresceu(m)
        self.v.avisar(m, f"Feliz aniversário! Nova fase da vida: {FASES[m.fase][0].lower()}.")
        self.v.eventos.append((None, ["mor", m.publico()]))

    # ---------- pedidos ----------
    def comemorar(self, m, p):
        x = self.w.moradores.get(p.get("id")) if isinstance(p.get("id"), int) else None
        if not x or x.npc or x.mao != m.mao:
            raise Erro("Essa pessoa não é da sua família.")
        if x.fase == ORDEM[-1]:
            raise Erro("Essa já é a última fase da vida.")
        self._crescer(x)

    def mudar_ritmo(self, m, p):
        if not isinstance(p.get("v"), str) or p["v"] not in RITMOS:
            raise Erro("Pedido inválido.")
        self.ritmos[m.mao] = p["v"]

    def permite(self, m, tipo, acao=None, alvo=None):
        if m.npc:
            return
        menor = m.fase in MENORES
        if tipo == "obj" and not sabe(m.fase, acao):
            raise Erro("Bebê ainda não consegue fazer isso." if m.fase == "bebe" else "Isso é para quem é mais velho.")
        elif tipo in ("emprego", "trabalho") and menor:
            raise Erro("Só dá para ter emprego a partir da fase jovem.")
        elif tipo in DE_MAIS_VELHO and m.fase in ("bebe", "crianca"):
            raise Erro("Peça a alguém mais velho da casa.")
        elif tipo == "nadar" and m.fase == "bebe":
            raise Erro("Bebê ainda não sabe nadar.")
        elif tipo == "entrar" and menor:
            c = self.w.carros[alvo]
            if 0 not in c.gente and c.lote == m.casa:
                raise Erro("Só dá para dirigir a partir da fase jovem.")
        elif tipo == "social":
            x, c = self.w.moradores[alvo], CAT["sociais"][acao]
            if c.get("so_fase") and (x.fase not in c["so_fase"] or x.mao != m.mao or m.fase in ("bebe", "crianca")):
                raise Erro("Só alguém mais velho da família pode fazer isso.")
            if "bebe" in (m.fase, x.fase) and not c.get("so_fase") and acao not in BEBE_FALA:
                raise Erro("Bebê ainda não entende isso.")
            if menor and c.get("so_jogador"):
                raise Erro("Quem convida para morar é alguém mais velho.")

    def painel(self, m):
        return {"ritmo": self.ritmos.get(m.mao, "desligado"),
                "gente": [{"id": x.id, "fase": x.fase, "dias": round(self.dias.get(x.id, 0.0), 2), "dura": FASES[x.fase][1]}
                          for x in self.w.familia(m)]}
