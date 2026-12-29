"""Fichas dos personagens (o segredo que liga a pessoa ao seu morador), guardadas fora da pasta do jogo.

python3 -m servidor.fichas LUGAR            mostra a ficha usada nesse lugar
python3 -m servidor.fichas LUGAR FICHA      guarda a ficha
A primeira leitura também procura a ficha da versão antiga, que ficava no armazenamento do WebKit.
"""
import json
import os
import sqlite3
import sys
from contextlib import closing

from .mods import CASA

ARQ = CASA / "fichas.json"


def _ler():
    try:
        d = json.loads(ARQ.read_text(encoding="utf-8"))
        return d if isinstance(d, dict) else {}
    except (OSError, ValueError):
        return {}


def guardar(lugar, ficha):
    d = _ler()
    d[lugar] = ficha
    CASA.mkdir(parents=True, exist_ok=True)
    tmp = ARQ.with_suffix(".tmp")
    with open(os.open(tmp, os.O_CREAT | os.O_WRONLY | os.O_TRUNC, 0o600), "w", encoding="utf-8") as f:
        json.dump(d, f)
    os.replace(tmp, ARQ)


def antiga(lugar):
    porta, chave = ("8420", "opensim.ficha") if lugar == "local" else ("8421", "opensim.ficha@" + lugar)
    arq = CASA / "localstorage" / f"http_localhost_{porta}.localstorage"
    if not arq.exists():
        return ""
    try:
        with closing(sqlite3.connect(f"file:{arq}?mode=ro", uri=True)) as c:
            r = c.execute("select value from ItemTable where key = ?", (chave,)).fetchone()
        return (r[0].decode("utf-16-le") if isinstance(r[0], bytes) else str(r[0])) if r else ""
    except (sqlite3.Error, UnicodeDecodeError):
        return ""


def buscar(lugar):
    d = _ler()
    if lugar not in d:
        v = antiga(lugar)
        if v:
            guardar(lugar, v)
            return v
    return d.get(lugar, "")


if __name__ == "__main__":
    if len(sys.argv) == 3:
        guardar(sys.argv[1], sys.argv[2])
    elif len(sys.argv) == 2:
        print(buscar(sys.argv[1]))
