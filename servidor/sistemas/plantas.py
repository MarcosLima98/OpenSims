"""Copiar cômodos e trocar a casa por uma pronta. A planta vem do jogador e é conferida e cobrada aqui."""
from ..caminho import FAIXA
from ..formas import FORMAS, metros, torta
from ..mundo import CAT, LOTE_L, LOTE_P, MUROS, PORTA, PORTAO, Erro, Objeto, acabamento, grade_z, inteiro, preco_piso, telhado
from ..relevo import ALTO, BAIXO
from . import Sistema

MAX_OBJ = 120


def lista(p, campo, maximo, tam):
    v = p.get(campo, [])
    if not isinstance(v, list) or len(v) > maximo or any(not isinstance(i, list) or len(i) != tam for i in v):
        raise Erro("Essa planta não vale.")
    return v


class Plantas(Sistema):
    nome = "plantas"
    pedidos = {"colar": "colar"}

    def colar(self, m, p):
        """Constrói a planta a partir do canto (x, z) do lote. Com "limpar", ela substitui a casa inteira."""
        w = self.w
        lote = w._meu_lote(m)
        pl = p.get("planta")
        if not isinstance(pl, dict):
            raise Erro("Essa planta não vale.")
        x0, z0 = lote.x + inteiro(p.get("x"), 0, LOTE_L), lote.z + inteiro(p.get("z"), 0, LOTE_P)
        paredes, pisos, objetos = lista(pl, "paredes", 1024, 5), lista(pl, "pisos", 3 * LOTE_L * LOTE_P, 3), lista(pl, "objetos", MAX_OBJ, 5)
        if not (paredes or pisos or objetos):
            raise Erro("Não tem nada para copiar aí.")
        fora, pr = 0, CAT["precos"]
        lugares = {}
        try:
            with w.obra(m, lote):
                if p.get("limpar") is True:
                    self._limpar(m, lote, lugares)
                    if "telhado" in pl:
                        lote.telhado = telhado(pl["telhado"])
                    for x, z, a in lista(pl, "relevo", (LOTE_L + 1) * (LOTE_P + 1), 3):
                        if inteiro(a, BAIXO, ALTO):
                            lote.relevo[x0 + inteiro(x, 0, LOTE_L), z0 + inteiro(z, 0, LOTE_P)] = a
                custo = sum(map(abs, lote.relevo.values())) * pr["terreno"] if p.get("limpar") is True else 0
                for o, x, z, tipo, cor in paredes:
                    if not isinstance(o, str) or o not in FORMAS:
                        raise Erro("Essa planta não vale.")
                    a = (o, x0 + inteiro(x, 0, LOTE_L), z0 + grade_z(z, 0, LOTE_P))
                    v = [inteiro(tipo, 1, 7), inteiro(cor, 0, 99)]
                    if v[0] not in MUROS or v[0] in (PORTA, PORTAO) and torta(o):
                        raise Erro("Essa planta não vale.")
                    if v[1] >= len(CAT["tintas"]):
                        v[1] = 0
                    if not lote.contem_aresta(*a):
                        raise Erro("Não cabe no seu lote.")
                    tem = lote.paredes.get(a)
                    if not tem or tem[0] != v[0]:
                        custo += pr[MUROS[v[0]]] * metros(o)
                    elif tem != v:
                        custo += pr["pintura"] * metros(o)
                    lote.paredes[a] = v
                chao = {}
                for x, z, tipo in pisos:
                    q = (x0 + inteiro(x, 0, LOTE_L), z0 + grade_z(z, 0, LOTE_P))
                    if not lote.contem(*q):
                        raise Erro("Não cabe no seu lote.")
                    if not isinstance(tipo, str) or tipo not in CAT["pisos"]:
                        fora += 1
                    elif lote.pisos.get(q) != tipo:
                        chao[q] = tipo
                        custo += preco_piso(tipo)
                w.conferir_agua(lote, chao)
                lote.pisos.update(chao)
                w.refazer()
                for a in lote.paredes:
                    w.conferir_muro(a)
                passa = lambda i: isinstance(i[0], str) and CAT["objetos"].get(i[0], {}).get("passa", False)
                for tipo, x, z, rot, cor in sorted(objetos, key=passa):
                    c = CAT["objetos"].get(tipo) if isinstance(tipo, str) else None
                    if not c:                                # de um mod que esta cidade não tem
                        fora += 1
                        continue
                    if c.get("publico"):
                        raise Erro("Isso não está à venda.")
                    z = grade_z(z, 0, LOTE_P)
                    w.por(lote, Objeto(w.novo_id(), tipo, x0 + inteiro(x, 0, LOTE_L), z0 + z % FAIXA,
                                       inteiro(rot, 0, 3), lote.id, acabamento(tipo, cor), andar=z // FAIXA))
                    custo += c["preco"]
                w.mexer(m, -round(custo))
        except Erro:
            for quem, onde in lugares.items():
                quem.x, quem.z, quem.y, quem.andar = onde
            raise
        for quem in lugares:                                 # só agora, com a casa pronta
            for t in list(quem.fila):
                self.v.cancelar(quem, t.id)
        if fora:
            self.v.avisar(m, f"{fora} {'item ficou' if fora == 1 else 'itens ficaram'} de fora: esta cidade não tem o mod.")

    def _limpar(self, m, lote, lugares):
        """Derruba tudo, vende os móveis e põe quem estava dentro na calçada."""
        w = self.w
        meus = [o for o in w.objetos.values() if o.lote == lote.id]
        if any(o.uso for o in meus):
            raise Erro("Alguém está usando um móvel da casa agora.")
        if any(o.tipo == "fogo" for o in meus):
            raise Erro("Apague o fogo primeiro.")
        for q in w.moradores.values():
            if q.online and not q.carro and lote.contem(*q.quadrado()):
                lugares[q] = (q.x, q.z, q.y, q.andar)
                q.andar = 0
                q.x = lote.x + 2.5 + len(lugares) % 10
                q.z, q.y = (lote.z + 17 if lote.norte else lote.z - 2) + 0.5, 0.0
        for o in meus:
            del w.objetos[o.id]
            w.mexer(m, round(o.cat["preco"] * 0.7))
        lote.paredes, lote.pisos, lote.relevo = {}, {}, {}
