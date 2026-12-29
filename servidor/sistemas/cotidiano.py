"""O dia a dia dos vizinhos: cuidar da frente de casa, passear e se juntar em rodas de conversa e de violão.

Só vale para vizinhos. As necessidades vêm primeiro: com fome ou sono, eles seguem as regras de sempre em vida.py.
A tarefa daqui fica na fase "vivendo", e não "fazendo", para o vizinho parar e dar atenção a quem puxa conversa.
"""
import math

from . import Sistema
from ..mundo import LOTE_L, LOTE_P, Erro

# horas são [de, até); "onde": calcada, jardim, planta, porta ou passeio; dur em minutos da cidade
AFAZERES = {
    "varrer": {"nome": "Varrer a calçada", "icone": "🧹", "pose": "usar", "dur": 22, "horas": [(6, 10), (16, 18)],
               "onde": "calcada", "gosta": ("caprichoso", "trabalhador"), "nec": {"lazer": 4}},
    "regar_frente": {"nome": "Regar as plantas", "icone": "💧", "pose": "usar", "dur": 18, "horas": [(6, 9), (16, 19)],
                     "onde": "planta", "gosta": ("maoverde",), "nec": {"lazer": 10}},
    "cafe_na_porta": {"nome": "Tomar um café na porta", "icone": "☕", "pose": "usar", "dur": 14, "horas": [(6, 11), (15, 17)],
                      "onde": "porta", "gosta": ("guloso", "sossegado"), "nec": {"lazer": 6, "energia": 5, "fome": 25}},
    "ler_fora": {"nome": "Ler ao ar livre", "icone": "📖", "pose": "ler", "dur": 24, "horas": [(9, 17)],
                 "onde": "jardim", "gosta": ("criativo", "sossegado"), "nec": {"lazer": 14}},
    "passear": {"nome": "Dar uma volta", "icone": "🚶", "pose": "parado", "dur": 5, "horas": [(7, 21)],
                "onde": "passeio", "gosta": ("sociavel", "notivago"), "nec": {"lazer": 8}},
}
RODA = {"nome": "Ficar na roda de conversa", "icone": "💬"}
HORAS_RODA = [(11, 13), (17, 23)]
LUGARES = ((0, -1), (1, 1), (-1, 1), (1, -1), (-1, -1), (0, 1))       # em volta do meio da roda
DURA_RODA = 75.0
PLANTAS = ("arbusto", "canteiro")
SONO = [(0, 6), (22.5, 24)]     # hora de dormir; o notívago dorme mais tarde
SONO_TARDE = [(1.5, 7.5)]
POUCO = 38.0                   # abaixo disso, a necessidade vem antes


def na_hora(horas, minuto):
    h = (minuto / 60) % 24
    return any(a <= h < b for a, b in horas)


class Cotidiano(Sistema):
    nome = "cotidiano"
    tarefas = {**{k: {"nome": c["nome"], "icone": c["icone"]} for k, c in AFAZERES.items()}, "roda": RODA}

    def __init__(self, mundo):
        super().__init__(mundo)
        self.roda = None                      # {"meio", "ate", "lugares": {quadrado: id}, "violao": id ou None}
        self.proxima = 0.0                    # minuto a partir do qual pode haver outra roda
        self.feito = {}                       # (id, afazer) -> dia em que fez

    # ---------- escolher ----------
    def viver(self, m, dt, minutos):
        if not m.npc:
            return
        self._descansar(m, minutos)
        if m.fila or m.carro or m.ouvindo or m.ocioso < 1.2 or (m.nec["fome"] > 40 and self.v._hora_de_ir(m)):
            return
        if self._dormir(m) or min(m.nec.values()) < POUCO or m.nec["fome"] < 50:
            return
        if self.v.sorte.random() < 0.12:      # às vezes só fica à toa, e as regras de sempre decidem
            return
        for tipo, destino in self._ideias(m):
            try:
                self.v.pedir(m, tipo, destino=destino, sozinho=True)
                return
            except Erro:
                continue

    def _descansar(self, m, minutos):
        """Quem dorme de noite só levanta de manhã, ou com muita fome; de dia, cansa mais devagar, para não viver de sesta."""
        t, noite = m.fila[0] if m.fila else None, na_hora(self._sono(m), self.w.minuto)
        if t and t.acao == "dormir" and t.fase == "fazendo":
            if noite and m.nec["fome"] > 30:
                m.nec["energia"], t.resta = min(m.nec["energia"], 98.0), max(t.resta, 5.0)
        elif t and t.tipo == "trabalho" and t.fase == "fazendo" and m.nec["fome"] < 35:
            m.nec["fome"] += 1.0 * minutos               # come alguma coisa no trabalho
        elif not noite and m.nec["energia"] > 0:
            m.nec["energia"] = min(100.0, m.nec["energia"] + 0.06 * minutos)

    @staticmethod
    def _sono(m):
        return SONO_TARDE if "notivago" in m.tracos else SONO

    def _dormir(self, m):
        """De noite, vai para uma cama da própria casa, a menos que a fome aperte."""
        if not na_hora(self._sono(m), self.w.minuto) or m.nec["fome"] < 45:
            return False
        for o in self.w.objetos.values():
            if o.lote == m.casa and "dormir" in o.cat["acoes"] and len(o.uso) < len(o.cat.get("vagas", (0,))):
                try:
                    self.v.pedir(m, "obj", "dormir", o.id, sozinho=True)
                    return True
                except Erro:
                    continue
        return False

    def _ideias(self, m):
        w, sorte, dia = self.w, self.v.sorte, int(self.w.minuto // 1440)
        r = []
        if self._chamar_roda(m):
            r.append((3.0 if "sociavel" in m.tracos or "criativo" in m.tracos else 2.0, "roda", None))
        for k, c in AFAZERES.items():
            if not na_hora(c["horas"], w.minuto) or (k != "passear" and self.feito.get((m.id, k)) == dia):
                continue
            q = self._lugar(m, c["onde"])
            if q:
                r.append(((2.4 if set(c["gosta"]) & set(m.tracos) else 1.0) * (0.5 if k == "passear" else 1), k, q))
        r.sort(key=lambda i: -i[0] * sorte.uniform(0.4, 1.0))
        return [i[1:] for i in r]

    def _lugar(self, m, onde):
        w, sorte = self.w, self.v.sorte
        if onde == "passeio":
            casas = [l for l in w.lotes.values() if l.id != m.casa and (l.lugar in ("praca", "parque") or w.gente(l.id))
                     and math.hypot(l.x - m.x, l.z - m.z) < 45]
            l = sorte.choice(casas) if casas else None
            onde = "calcada"
        else:
            l = w.lotes.get(m.casa)
        if not l:
            return None
        if onde == "planta":       # ao lado de uma planta de casa, sem parede no meio
            ps = [o for o in w.objetos.values() if o.lote == l.id and o.tipo in PLANTAS]
            ocupados = {x.quadrado() for x in w.moradores.values() if x is not m}
            qs = [q for o in ps for q in ((o.x + 1, o.z), (o.x - 1, o.z), (o.x, o.z + 1), (o.x, o.z - 1))
                  if l.x <= q[0] < l.x + LOTE_L and l.z <= q[1] < l.z + LOTE_P and w.livre(*q) and q not in ocupados
                  and self.v._visivel(q, (o.x, o.z))]
            return sorte.choice(qs) if qs else None
        fundo = {"calcada": (LOTE_P + 1,), "jardim": (LOTE_P - 1, LOTE_P - 2, LOTE_P - 3), "porta": (LOTE_P - 1, LOTE_P)}[onde]
        ocupados = {x.quadrado() for x in w.moradores.values() if x is not m}
        qs = [(l.x + i, l.z + (f if l.norte else LOTE_P - 1 - f)) for f in fundo for i in range(1, LOTE_L - 1)]
        qs = [q for q in qs if w.livre(*q) and q not in ocupados]
        return sorte.choice(qs) if qs else None

    # ---------- a roda ----------
    def _chamar_roda(self, m):
        """Se há roda com lugar para m; no horário, e com mais gente livre por perto, chama uma."""
        w, r = self.w, self.roda
        if r:
            return w.minuto < r["ate"] - 15 and len(r["lugares"]) < len(r["vagas"]) \
                and math.hypot(r["meio"][0] - m.x, r["meio"][1] - m.z) < 55
        if w.minuto < self.proxima or not na_hora(HORAS_RODA, w.minuto):
            return False
        for l in sorted((l for l in w.lotes.values() if l.lugar == "praca" or (l.tipo == "casa" and w.gente(l.id))),
                        key=lambda l: math.hypot(l.x - m.x, l.z - m.z)):
            perto = [x for x in w.moradores.values() if x is not m and self._livre(x) and math.hypot(l.x - x.x, l.z - x.z) < 45]
            if math.hypot(l.x - m.x, l.z - m.z) > 45 or len(perto) < 2:
                continue
            achou = self._espaco(l)
            if not achou:
                continue
            meio, vagas = achou
            self.roda = {"meio": (meio[0] + 0.5, meio[1] + 0.5), "ate": w.minuto + DURA_RODA, "vagas": vagas,
                         "lugares": {}, "violao": None}
            for x in self.v.sorte.sample(perto, min(len(perto), len(vagas) - 1, 4)):
                for t in list(x.fila):
                    self.v.cancelar(x, t.id)
                self.v.pedir(x, "roda", sozinho=True)
            return True
        return False

    def _livre(self, m):
        """Vizinho que pode largar o que faz para ir conversar."""
        t = m.fila[0] if m.fila else None
        return m.npc and not m.carro and not m.ouvindo and min(m.nec.values()) >= POUCO \
            and (not t or (t.sozinho and not t.viagem and t.tipo != "trabalho" and t.fase != "fazendo"))

    def _espaco(self, l):
        """Um meio de roda na frente do lote, com pelo menos quatro lugares livres em volta e sem parede entre eles."""
        w, r = self.w, []
        for i in range(2, LOTE_L - 2):
            for f in range(LOTE_P - 5, LOTE_P - 1):
                x, z = l.x + i, l.z + (f if l.norte else LOTE_P - 1 - f)
                if w.livre(x, z):
                    vagas = [(x + a, z + b) for a, b in LUGARES if w.livre(x + a, z + b) and self.v._visivel((x + a, z + b), (x, z))]
                    if len(vagas) >= 4:
                        r.append((len(vagas), self.v.sorte.random(), (x, z), vagas))
        return max(r)[2:] if r else None

    def passo(self, dt, minutos):
        r = self.roda
        if r and (self.w.minuto >= r["ate"] or (len(r["lugares"]) < 2 and self.w.minuto > r["ate"] - DURA_RODA + 5)):
            self.roda, self.proxima = None, self.w.minuto + 60

    # ---------- fazer ----------
    def pode(self, m, t):
        if not m.npc:
            raise Erro("Isso é coisa dos vizinhos.")

    def tarefa(self, m, t, dt, minutos):
        if t.tipo == "roda":
            return self._na_roda(m, t, dt, minutos)
        c = AFAZERES[t.tipo]
        if t.fase == "nova":
            self.v._tracar(m, [t.destino])
            t.fase = "indo"
        if t.fase == "indo":
            m.icone = c["icone"] if t.tipo != "passear" else ""
            if not self.v._andar(m, dt):
                return
            t.fase, t.resta, t.total = "vivendo", c["dur"], c["dur"]
            l = self.w.lotes.get(m.casa)
            if t.tipo in ("cafe_na_porta", "passear", "ler_fora") and l:       # de frente para a rua
                m.rot = 0.0 if l.norte else math.pi
            if t.tipo == "regar_frente":       # de frente para a planta
                o = min((o for o in self.w.objetos.values() if o.lote == m.casa and o.tipo in PLANTAS),
                        key=lambda o: math.hypot(o.x + 0.5 - m.x, o.z + 0.5 - m.z), default=None)
                if o:
                    m.rot = math.atan2(o.x + 0.5 - m.x, o.z + 0.5 - m.z)
            self.feito[m.id, t.tipo] = int(self.w.minuto // 1440)
        m.pose, m.icone = c["pose"], c["icone"] if t.tipo != "passear" else ""
        q = min(minutos, t.resta)
        t.resta -= q
        self.v._nec(m, c["nec"], q / c["dur"])
        if t.resta <= 1e-6:
            self.v.cancelar(m, t.id)

    def _na_roda(self, m, t, dt, minutos):
        r = self.roda
        if not r:
            return self.v.cancelar(m, t.id)
        if t.fase == "nova":
            vaga = next((q for q in r["vagas"] if q not in r["lugares"]), None)
            if not vaga:
                raise Erro("A roda está cheia.")
            r["lugares"][vaga] = m.id
            t.destino = vaga
            self.v._tracar(m, [vaga])
            t.fase = "indo"
        if t.fase == "indo":
            m.icone = "💬"
            if not self.v._andar(m, dt):
                return
            t.fase, t.resta = "vivendo", r["ate"] - self.w.minuto
            if r["violao"] is None and "criativo" in m.tracos and self.w.minuto % 1440 >= 17 * 60:
                r["violao"] = m.id
        m.rot = math.atan2(r["meio"][0] - m.x, r["meio"][1] - m.z)
        juntos = [i for i in r["lugares"].values() if i != m.id and self._chegou(i)]
        toca = r["violao"]
        if toca == m.id:
            m.pose, m.icone = "tocar", "🎵"
        elif not juntos:
            m.pose, m.icone = "parado", ""
        elif toca is not None and self._chegou(toca):
            m.pose, m.icone = ("dancar" if (m.id + int(self.w.minuto // 9)) % 3 == 0 else "parado"), ""
        else:                                  # um fala por vez, e a palavra passa
            falam = sorted(juntos + [m.id])
            m.pose = "conversar" if falam[int(self.w.minuto // 4) % len(falam)] == m.id else "parado"
            m.icone = "💬" if m.pose == "conversar" else ""
        t.resta -= minutos
        self.v._nec(m, {"companhia": 0.5, "lazer": 0.3}, minutos if juntos else 0)
        for i in juntos:
            if i > m.id:
                self.w.mudar_relacao(m.id, i, 0.03 * minutos)
        if min(m.nec.values()) < POUCO - 12:
            self.v.cancelar(m, t.id)

    def _chegou(self, id):
        m = self.w.moradores.get(id)
        return bool(m and m.fila and m.fila[0].tipo == "roda" and m.fila[0].fase == "vivendo")

    def soltar(self, m, t):
        r = self.roda
        if t.tipo == "roda" and r:
            r["lugares"] = {q: i for q, i in r["lugares"].items() if i != m.id}
            if r["violao"] == m.id:
                r["violao"] = None
