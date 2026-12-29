import argparse
import asyncio
import logging
import signal

from .servir import MUNDO, PORTA, servir, vigiar


async def principal():
    a = argparse.ArgumentParser(prog="python3 -m servidor", description="Servidor do OpenSim, sem janela")
    a.add_argument("--porta", type=int, default=PORTA)
    a.add_argument("--rede", action="store_true", help="aceita jogadores de outros computadores")
    a.add_argument("--mundo", default=str(MUNDO), help="arquivo onde a cidade é gravada")
    a.add_argument("--pai", type=int, default=0, help="termina quando esse processo terminar")
    a.add_argument("--parar", default="", help="termina quando esse arquivo aparecer")
    op = a.parse_args()
    logging.basicConfig(level=logging.INFO, format="%(asctime)s %(message)s", datefmt="%H:%M:%S")
    fim = asyncio.Event()
    for s in (signal.SIGINT, signal.SIGTERM):
        try:
            asyncio.get_running_loop().add_signal_handler(s, fim.set)
        except NotImplementedError:                      # Windows
            pass

    def aberto():
        print(f"\n  OpenSim no ar: http://localhost:{op.porta}")
        print("  Aberto para a rede. Seus amigos usam o endereço deste computador.\n" if op.rede
              else "  Só este computador. Use --rede para aceitar amigos.\n", flush=True)

    vigia = asyncio.create_task(vigiar(op.pai, fim, op.parar))
    await servir(fim, aberto, op.rede, op.porta, op.mundo)
    vigia.cancel()
    print("Cidade gravada.")


try:
    asyncio.run(principal())
except KeyboardInterrupt:
    pass
