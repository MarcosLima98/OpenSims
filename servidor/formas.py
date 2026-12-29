"""Paredes que não seguem a grade: diagonais e curvas.

Uma parede é (forma, x, z). As retas são "h" e "v". As outras:
  "d"    diagonal do quadrado (x, z), do canto (x, z) ao canto (x + 1, z + 1)
  "e"    a outra diagonal, de (x + 1, z) a (x, z + 1)
  "cRQ"  um quarto de círculo de raio R em volta do canto (x, z), no lado Q: 0 (+x +z), 1 (-x +z), 2 (-x -z), 3 (+x -z)
Elas ocupam os quadrados que cortam, e cada quadrado só pode ter uma. O jogo em Godot tem as mesmas contas em lote.gd.
"""
import math
from functools import lru_cache

RAIOS = range(2, 7)
SINAIS = ((1, 1), (-1, 1), (-1, -1), (1, -1))
CURVAS = {f"c{r}{q}": (r, *SINAIS[q]) for r in RAIOS for q in range(4)}
FORMAS = {"h", "v", "d", "e", *CURVAS}
AMOSTRAS = [(i + 0.5) / 8 for i in range(8)]


def torta(o):
    return o not in ("h", "v")


@lru_cache(4096)
def celulas(o, x, z):
    """Quadrados que a parede torta corta."""
    if o in ("d", "e"):
        return ((x, z),)
    r, sx, sz = CURVAS[o]
    return tuple((x + (i if sx > 0 else -i - 1), z + (j if sz > 0 else -j - 1)) for i in range(r) for j in range(r)
                 if math.hypot(i, j) < r - 1e-9 and math.hypot(i + 1, j + 1) > r + 1e-9)


def lado(o, x, z, px, pz):
    """De que lado da parede está o ponto."""
    if o == "d":
        return px - x > pz - z
    if o == "e":
        return px - x + pz - z < 1
    return math.hypot(px - x, pz - z) < CURVAS[o][0]


def metros(o):
    """Comprimento para cobrar, arredondado para cima nas curvas."""
    return 1 if not torta(o) else 1.4 if o in ("d", "e") else math.ceil(CURVAS[o][0] * math.pi / 2)
