"""A família: quem mora com o jogador e obedece a ele. Uma pessoa é controlada por vez; as outras vivem sozinhas."""
from ..mundo import Erro
from . import Sistema

MAX_CASA = 8
LACO = 55.0                    # amizade com que a família começa


class Familia(Sistema):
    nome = "familia"
    pedidos = {"familiar": "acrescentar"}

    def abrir(self, dados, versao):
        for i, dono in dados["donos"].items():
            m, d = self.w.moradores.get(int(i)), self.w.moradores.get(dono)
            if m and d:
                m.dono = dono

    def gravar(self):
        d = {str(m.id): m.dono for m in self.w.moradores.values() if m.dono}
        return {"donos": d} if d else None

    def acrescentar(self, m, p):
        """Cria alguém para morar com o jogador. A pessoa não tem ficha: só entra na cidade junto com ele."""
        w = self.w
        if m.casa is None:
            raise Erro("Você ainda não tem casa para receber a família.")
        if len(w.gente(m.casa)) >= MAX_CASA:
            raise Erro(f"A casa já tem {MAX_CASA} moradores.")
        n = self.chega(m, p)
        self.contar({"novo": n.id}, m)
        w.gravar()

    def chega(self, m, p):
        """Põe na casa de m alguém descrito em p, já parte da família do jogador."""
        w = self.w
        n = w.novo_morador(p, m)
        n.dono, n.casa = m.mao, m.casa
        n.online, n.guiado = True, False
        w.por_na_calcada(n)
        for x in w.familia(m):
            if x is not n:
                w.mudar_relacao(x.id, n.id, LACO)
        self.v.eventos.append((None, ["mor", n.publico()]))
        for s in w.sistemas.values():
            s.chegou(n)
        return n

    def painel(self, m):
        r = []
        for x in self.w.familia(m):
            pior = min(x.nec, key=x.nec.get)
            r.append({"id": x.id, "nome": x.nome, "humor": round(x.humor()), "pior": pior, "nivel": round(x.nec[pior]),
                      "faz": x.fila[0].cat["nome"] if x.fila else ""})
        return {"gente": r, "cabe": m.casa is not None and len(self.w.gente(m.casa)) < MAX_CASA}
