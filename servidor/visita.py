"""Visita à cidade de outra pessoa sem rodar código dela.

O programa mostra a própria cópia do jogo e só troca dados com a cidade visitada: os mods passam pela mesma
conferência de um mod instalado aqui, e o resto são mensagens do jogo.
"""
import asyncio
import base64
import os
import ssl
from urllib.parse import urlsplit

from . import mods
from .mundo import RAIZ
from .servir import PROTOCOLO, paginas, vigiar
from .web import atender

PORTA_VISITA = 8421


class Recusada(Exception):
    """A mensagem é mostrada na tela inicial."""


async def _ligar(origem):
    u = urlsplit(origem)
    tls = ssl.create_default_context() if u.scheme == "https" else None
    r, w = await asyncio.wait_for(asyncio.open_connection(
        u.hostname, u.port or (443 if tls else 80), ssl=tls, limit=2 ** 20), 8)
    return r, w, u.netloc


async def buscar_mods(origem):
    try:
        r, w, maquina = await _ligar(origem)
        try:
            w.write(f"GET /mods.json HTTP/1.1\r\nHost: {maquina}\r\nConnection: close\r\n\r\n".encode())
            cab = (await asyncio.wait_for(r.readuntil(b"\r\n\r\n"), 8)).decode("latin-1").lower()
            if " 200 " not in cab.split("\r\n")[0]:
                raise Recusada("Essa cidade usa uma versão antiga do jogo. Peça para seu amigo atualizar.")
            tam = next((int(l.split(":")[1]) for l in cab.split("\r\n") if l.startswith("content-length:")), -1)
            if not 0 <= tam <= mods.MAX_TOTAL:
                raise Recusada("A resposta dessa cidade não faz sentido para o jogo.")
            corpo = await asyncio.wait_for(r.readexactly(tam), 20)
        finally:
            w.close()
    except (OSError, asyncio.TimeoutError, asyncio.IncompleteReadError, asyncio.LimitOverrunError, ValueError):
        raise Recusada("Não encontrei uma cidade nesse endereço. Confira com quem convidou você.") from None
    try:
        d = mods.decodificar(corpo)
        if not isinstance(d, dict) or d.get("protocolo") != PROTOCOLO:
            raise Recusada("Vocês estão com versões diferentes do jogo. Atualizem os dois.")
        return mods.juntar(d.get("mods"))
    except mods.ModRuim as e:
        raise Recusada(f"Essa cidade usa um mod que não passou na conferência ({e}).") from None


async def visitar(fim, ao_abrir, origem, porta=PORTA_VISITA):
    catalogo = await buscar_mods(origem)
    gerados = paginas(catalogo, [], cidade=urlsplit(origem).netloc)

    async def tunel(ws):
        try:
            r, w, maquina = await _ligar(origem)
        except (OSError, asyncio.TimeoutError):
            return ws.fechar()
        chave = base64.b64encode(os.urandom(16)).decode()
        w.write((f"GET /ws HTTP/1.1\r\nHost: {maquina}\r\nUpgrade: websocket\r\nConnection: Upgrade\r\n"
                 f"Sec-WebSocket-Version: 13\r\nSec-WebSocket-Key: {chave}\r\n\r\n").encode())

        async def copiar(de, para):
            while dados := await de.read(65536):
                para.write(dados)
                await para.drain()
        idas = []
        try:
            cab = await asyncio.wait_for(r.readuntil(b"\r\n\r\n"), 8)
            if b" 101 " in cab.split(b"\r\n")[0]:
                idas = [asyncio.create_task(copiar(ws.r, w)), asyncio.create_task(copiar(r, ws.w))]
                await asyncio.wait(idas, return_when=asyncio.FIRST_COMPLETED)
        except (OSError, asyncio.TimeoutError, asyncio.IncompleteReadError, asyncio.LimitOverrunError):
            pass
        finally:
            for t in idas:
                t.cancel()
            await asyncio.gather(*idas, return_exceptions=True)
            w.close()
            ws.w.close()

    srv = await asyncio.start_server(lambda r, w: atender(r, w, RAIZ / "cliente", tunel, gerados), "127.0.0.1", porta)
    try:
        ao_abrir()
        await fim.wait()
    finally:
        srv.close()


if __name__ == "__main__":
    import argparse
    import sys
    a = argparse.ArgumentParser(prog="python3 -m servidor.visita", description="Ponte local para a cidade de um amigo")
    a.add_argument("origem")
    a.add_argument("--porta", type=int, default=PORTA_VISITA)
    a.add_argument("--pai", type=int, default=0)
    op = a.parse_args()

    async def principal():
        fim = asyncio.Event()
        v = asyncio.create_task(vigiar(op.pai, fim))
        await visitar(fim, lambda: print("PRONTO", flush=True), op.origem, op.porta)
        v.cancel()
    try:
        asyncio.run(principal())
    except Recusada as e:
        print("ERRO", e, flush=True)
        sys.exit(2)
