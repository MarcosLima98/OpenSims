"""Liga a cidade: usado pelo terminal e pela janela do programa."""
import asyncio
import errno
import json
import logging
import os
import socket
from pathlib import Path

from . import cidades, mods, mundo as estado
from .mundo import CAT, RAIZ, Mundo
from .sala import Sala
from .web import atender

PORTA = 8420
PROTOCOLO = 3                  # muda quando cliente e servidor deixam de se entender
MUNDO = RAIZ / "dados" / "mundo.json"


log = logging.getLogger("jogo")


def paginas(catalogo, brutos, **extra):
    """Dados que o cliente busca ao abrir: o catálogo já com os mods, e os mods como vieram, para quem visita."""
    def b(d):
        return json.dumps(d, ensure_ascii=False, separators=(",", ":")).encode()
    return {"/catalogo.json": b({**catalogo, "protocolo": PROTOCOLO, **extra}), "/mods.json": b({"protocolo": PROTOCOLO, "mods": brutos})}


def _ha_pai_windows(pai):
    """No Windows, os.kill(pai, 0) não serve para perguntar: ele mexe no processo. Aqui se abre e consulta."""
    import ctypes
    k = ctypes.WinDLL("kernel32", use_last_error=True)
    k.OpenProcess.restype = ctypes.c_void_p
    k.WaitForSingleObject.argtypes = [ctypes.c_void_p, ctypes.c_uint32]
    p = k.OpenProcess(0x00100000, False, pai)            # SYNCHRONIZE
    if not p:
        return lambda: ctypes.get_last_error() == 5      # existe, mas sem permissão para consultar
    return lambda: k.WaitForSingleObject(p, 0) != 0      # 0: já terminou


async def vigiar(pai, fim, parar=""):
    """Encerra com calma quando o programa que abriu este servidor fecha, mesmo que ele tenha travado.

    parar é um arquivo que pede o fim quando aparece: no Windows não há SIGTERM para avisar.
    """
    vivo = _ha_pai_windows(pai) if pai and os.name == "nt" else None
    while pai or parar:
        await asyncio.sleep(0.5 if not parar else 0.1)
        if parar and Path(parar).exists():
            return fim.set()
        if vivo:
            if not vivo():
                return fim.set()
            continue
        if not pai:
            continue
        try:
            os.kill(pai, 0)
            with open(f"/proc/{pai}/stat", encoding="utf-8") as f:
                if f.read().rsplit(")", 1)[1].split()[0] == "Z":
                    return fim.set()
        except ProcessLookupError:
            return fim.set()
        except OSError:
            continue


def _porta_so_nossa(maquina, porta):
    """No Windows, 0.0.0.0 e 127.0.0.1 podem dividir a mesma porta, e duas cópias gravariam a mesma cidade."""
    s = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
    try:
        s.setsockopt(socket.SOL_SOCKET, socket.SO_EXCLUSIVEADDRUSE, 1)
        s.bind((maquina, porta))
    except OSError as e:
        s.close()
        if e.winerror == 10013:                          # é assim que o Windows recusa uma porta exclusiva de outro
            raise OSError(errno.EADDRINUSE, "Porta em uso") from e
        raise
    return s


async def _guardar_copias(arq):
    while True:
        await asyncio.sleep(cidades.INTERVALO)
        try:
            await asyncio.to_thread(cidades.copiar, arq)
        except OSError:                                  # disco cheio não pode parar a cidade
            log.exception("não consegui guardar a cópia de segurança")


async def servir(fim, ao_abrir, rede=False, porta=PORTA, mundo=MUNDO):
    """Serve até o evento "fim" e grava a cidade. ao_abrir() roda quando a porta está pronta."""
    for a in mods.carregar():
        log.warning("Mod ignorado. %s", a)
    aviso = cidades.conferir(mundo)
    if aviso:
        log.warning(aviso)
    sala = Sala(Mundo(mundo))
    gerados = paginas(CAT, estado.MODS)
    def chegou(r, w):
        return atender(r, w, RAIZ / "cliente", sala.conectar, gerados)
    maquina = "0.0.0.0" if rede else "127.0.0.1"
    if os.name == "nt":
        srv = await asyncio.start_server(chegou, sock=_porta_so_nossa(maquina, porta))
    else:
        srv = await asyncio.start_server(chegou, maquina, porta)
    rodando = asyncio.create_task(sala.rodar())
    copiando = asyncio.create_task(_guardar_copias(mundo))
    try:
        ao_abrir()
        await fim.wait()
    finally:
        rodando.cancel()
        copiando.cancel()
        srv.close()
        sala.w.gravar()
