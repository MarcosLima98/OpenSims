"""Liga a cidade: usado pelo terminal e pela janela do programa."""
import asyncio
import json
import logging
import os

from . import mods, mundo as estado
from .mundo import CAT, RAIZ, Mundo
from .sala import Sala
from .web import atender

PORTA = 8420
PROTOCOLO = 2                  # muda quando cliente e servidor deixam de se entender
MUNDO = RAIZ / "dados" / "mundo.json"


log = logging.getLogger("jogo")


def paginas(catalogo, brutos, **extra):
    """Dados que o cliente busca ao abrir: o catálogo já com os mods, e os mods como vieram, para quem visita."""
    def b(d):
        return json.dumps(d, ensure_ascii=False, separators=(",", ":")).encode()
    return {"/catalogo.json": b({**catalogo, "protocolo": PROTOCOLO, **extra}), "/mods.json": b({"protocolo": PROTOCOLO, "mods": brutos})}


async def vigiar(pai, fim):
    """Encerra com calma quando o programa que abriu este servidor fecha, mesmo que ele tenha travado."""
    while pai:
        await asyncio.sleep(0.5)
        try:
            os.kill(pai, 0)
            with open(f"/proc/{pai}/stat", encoding="utf-8") as f:
                if f.read().rsplit(")", 1)[1].split()[0] == "Z":
                    return fim.set()
        except ProcessLookupError:
            return fim.set()
        except OSError:
            continue


async def servir(fim, ao_abrir, rede=False, porta=PORTA, mundo=MUNDO):
    """Serve até o evento "fim" e grava a cidade. ao_abrir() roda quando a porta está pronta."""
    for a in mods.carregar():
        log.warning("Mod ignorado. %s", a)
    sala = Sala(Mundo(mundo))
    gerados = paginas(CAT, estado.MODS)
    srv = await asyncio.start_server(
        lambda r, w: atender(r, w, RAIZ / "cliente", sala.conectar, gerados), "0.0.0.0" if rede else "127.0.0.1", porta)
    rodando = asyncio.create_task(sala.rodar())
    try:
        ao_abrir()
        await fim.wait()
    finally:
        rodando.cancel()
        srv.close()
        sala.w.gravar()
