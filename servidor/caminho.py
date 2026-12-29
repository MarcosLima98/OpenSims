"""Busca de caminho (A*) na grade da cidade."""
import heapq

ORTO = ((1, 0), (-1, 0), (0, 1), (0, -1))
FAIXA = 1000                   # cada andar é uma faixa da mesma grade: z + FAIXA x andar
DIAG = ((1, 1), (1, -1), (-1, 1), (-1, -1))


def aresta(x, z, dx, dz):
    """Aresta entre o quadrado (x, z) e o vizinho ortogonal."""
    if dx == 1:
        return ("v", x + 1, z)
    if dx == -1:
        return ("v", x, z)
    if dz == 1:
        return ("h", x, z + 1)
    return ("h", x, z)


def buscar(inicio, destinos, livre, passa, saltos=None):
    """Devolve a lista de quadrados até o destino mais próximo, ou None.

    livre(x, z): o quadrado pode ser pisado.
    passa(x, z, dx, dz): nenhuma parede entre os dois quadrados vizinhos.
    saltos: quadrado -> [(quadrado, custo)], para as escadas.
    """
    destinos = {d for d in destinos if livre(*d) or d == inicio}
    if not destinos:
        return None
    if inicio in destinos:
        return [inicio]

    def h(x, z):
        melhor = 1e9
        for a, b in destinos:
            dx, dz = abs(a - x), abs(b % FAIXA - z % FAIXA)
            v = max(dx, dz) + 0.414 * min(dx, dz)
            if v < melhor:
                melhor = v
        return melhor

    custo = {inicio: 0.0}
    veio = {}
    fila = [(h(*inicio), inicio)]
    fechados = set()
    while fila:
        _, atual = heapq.heappop(fila)
        if atual in fechados:
            continue
        if atual in destinos:
            rota = [atual]
            while atual in veio:
                atual = veio[atual]
                rota.append(atual)
            return rota[::-1]
        fechados.add(atual)
        x, z = atual
        abertos = {}
        for dx, dz in ORTO:
            abertos[dx, dz] = livre(x + dx, z + dz) and passa(x, z, dx, dz)
        for dx, dz in DIAG:
            abertos[dx, dz] = (
                abertos[dx, 0] and abertos[0, dz] and livre(x + dx, z + dz)
                and passa(x + dx, z, 0, dz) and passa(x, z + dz, dx, 0))
        for viz, preco in saltos.get(atual, ()) if saltos else ():
            c = custo[atual] + preco
            if (livre(*viz) or viz in destinos) and c < custo.get(viz, 1e9):
                custo[viz] = c
                veio[viz] = atual
                heapq.heappush(fila, (c + h(*viz), viz))
        for (dx, dz), ok in abertos.items():
            if not ok:
                continue
            viz = (x + dx, z + dz)
            c = custo[atual] + (1.414 if dx and dz else 1.0)
            if c < custo.get(viz, 1e9):
                custo[viz] = c
                veio[viz] = atual
                heapq.heappush(fila, (c + h(*viz), viz))
    return None
