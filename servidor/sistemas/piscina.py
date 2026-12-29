"""Nadar na piscina: a pessoa vai até a beira, entra na água e nada até cansar."""
import math

from ..caminho import ORTO
from ..mundo import AGUA, Erro, inteiro
from . import Sistema

DURACAO, VELOCIDADE = 40, 0.8                 # minutos e metros por segundo
POR_MINUTO = {"lazer": 1.1, "higiene": 0.5, "energia": -0.2}


class Piscina(Sistema):
    nome = "piscina"
    pedidos = {"nadar": "nadar"}
    tarefas = {"nadar": {"nome": "Nadar", "icone": "🏊"}}

    def agua(self, q):
        return self.w.bloq.get(q) == AGUA

    def nadar(self, m, p):
        self.v.pedir(m, "nadar", destino=(inteiro(p.get("x"), 0, 999), inteiro(p.get("z"), 0, 999)))

    def pode(self, m, t):
        l = self.w.lote_em(*t.destino)
        if not l or not self.agua(t.destino):
            raise Erro("Aqui não tem piscina.")
        if l.tipo == "casa" and l.id != m.casa and not l.aberta:
            raise Erro("Essa casa está fechada para visitas.")

    def _toda(self, q):
        """Todos os quadrados da mesma piscina."""
        vistos, f = {q}, [q]
        while f:
            x, z = f.pop()
            for dx, dz in ORTO:
                v = (x + dx, z + dz)
                if v not in vistos and self.agua(v):
                    vistos.add(v)
                    f.append(v)
        return vistos

    def tarefa(self, m, t, dt, minutos):
        w, v = self.w, self.v
        if not self.agua(t.destino):
            raise Erro("A piscina não está mais aqui.")
        if t.fase == "nova":
            if t.viagem is None and v.planejar_viagem(m, t, t.destino):
                return
            beira = {(x + dx, z + dz) for x, z in self._toda(t.destino) for dx, dz in ORTO if w.passa(x, z, dx, dz)}
            v._tracar(m, [q for q in beira if w.livre(*q)])
            t.fase = "indo"
        if t.fase == "indo":
            m.icone = "🏊"
            if not v._andar(m, dt):
                return
            self.pode(m, t)
            t.volta = (m.x, m.z)
            t.fase, t.resta, t.total, t.rumo = "fazendo", DURACAO, DURACAO, None
        m.pose, m.icone = "nadar", "🏊"
        aqui = m.quadrado()
        if t.rumo is None or math.dist(t.rumo, (m.x, m.z)) < 0.15:
            # vai a um quadrado vizinho, em linha reta, para nunca sair da água
            perto = [(x, z) for x, z in ((aqui[0] + dx, aqui[1] + dz) for dx, dz in ORTO) if self.agua((x, z))]
            reto = (aqui[0] + round(math.sin(m.rot)), aqui[1] + round(math.cos(m.rot)))
            q = reto if reto in perto and v.sorte.random() < 0.75 else v.sorte.choice(perto or [t.destino])
            t.rumo = (q[0] + 0.5, q[1] + 0.5)
        dx, dz = t.rumo[0] - m.x, t.rumo[1] - m.z
        d = math.hypot(dx, dz)
        if d > 1e-6:
            passo = min(d, VELOCIDADE * dt)
            m.rot = math.atan2(dx, dz)
            m.x, m.z = m.x + dx / d * passo, m.z + dz / d * passo
        q = min(minutos, t.resta)
        t.resta -= q
        v._nec(m, POR_MINUTO, q)
        v._aprender(m, "folego", q)
        if t.resta <= 1e-6 or m.nec["energia"] < 6:
            v._concluir(m, t)
