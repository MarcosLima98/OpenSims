"""As contas do relevo do terreno.

Cada canto de quadrado tem uma altura, em degraus de 25 cm; 0 é o nível da calçada. Entre um canto e o vizinho a
diferença nunca passa de LADEIRA, para dar para subir a pé em qualquer lugar.
"""
BAIXO, ALTO, LADEIRA = -6, 8, 2


def cantos(x, z):
    return (x, z), (x + 1, z), (x, z + 1), (x + 1, z + 1)


def encosta(v, largura, fundo):
    """O maior terreno que respeita a ladeira sem passar de v em nenhum canto. v: canto -> altura, a partir de 0,0."""
    r = {(x, z): v.get((x, z), 999) for x in range(largura) for z in range(fundo)}
    for xs, zs, d in ((range(largura), range(fundo), -1), (range(largura - 1, -1, -1), range(fundo - 1, -1, -1), 1)):
        for x in xs:
            for z in zs:
                r[x, z] = min(r[x, z], r.get((x + d, z), 999) + LADEIRA, r.get((x, z + d), 999) + LADEIRA)
    return r


def mudar(h, alvos, minimo, maximo, largura, fundo):
    """Leva os cantos de alvos à altura pedida, ou até onde os limites deixam, e ajeita a encosta em volta."""
    nega = lambda d: {k: -v for k, v in d.items()}
    teto, piso = encosta(maximo, largura, fundo), nega(encosta(nega(minimo), largura, fundo))
    sobe = {c: min(a, teto[c]) for c, a in alvos.items() if min(a, teto[c]) > h.get(c, 0)}
    desce = {c: max(a, piso[c]) for c, a in alvos.items() if max(a, piso[c]) < h.get(c, 0)}
    morro, vale = encosta(nega(sobe), largura, fundo), encosta(desce, largura, fundo)
    r = {c: min(max(h.get(c, 0), -morro[c]), vale[c]) for c in teto}
    return {c: a for c, a in r.items() if a}
