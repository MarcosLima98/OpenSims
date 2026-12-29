"""Uma cidade de teste atrás de uma conexão que cai quando se pede. Usado pelo roteiro "queda".

QUEDA=/tmp/queda python3 -m testes.queda & QUEDA=/tmp/queda testes/tela.sh queda
O arquivo QUEDA diz como está a conexão: "boa", "cortada" (desliga e recusa) ou "muda" (aberta, mas nada passa).
"""
import asyncio
import os
import tempfile
from pathlib import Path

from servidor.servir import servir

CIDADE, PORTA = 8471, 8472
ARQ = Path(os.environ["QUEDA"])


def estado():
    return ARQ.read_text().strip() if ARQ.exists() else "boa"


async def copiar(de, para):
    try:
        while dados := await de.read(65536):
            if estado() != "muda":
                para.write(dados)
                await para.drain()
    except OSError:
        pass
    finally:
        para.close()


async def principal():
    abertas = set()

    async def passar(r, w):
        if estado() == "cortada":
            return w.close()
        r2, w2 = await asyncio.open_connection("127.0.0.1", CIDADE)
        abertas.update((w, w2))
        await asyncio.gather(copiar(r, w2), copiar(r2, w))
        abertas.difference_update((w, w2))

    async def cortar():
        while True:
            await asyncio.sleep(0.1)
            if estado() == "cortada":
                for w in list(abertas):
                    w.transport.abort()

    with tempfile.TemporaryDirectory() as d:
        fim = asyncio.Event()
        await asyncio.start_server(passar, "127.0.0.1", PORTA)
        corte = asyncio.create_task(cortar())
        print("PRONTO", flush=True)
        await servir(fim, lambda: None, porta=CIDADE, mundo=Path(d) / "m.json")
        corte.cancel()


if __name__ == "__main__":
    try:
        asyncio.run(principal())
    except KeyboardInterrupt:
        pass
