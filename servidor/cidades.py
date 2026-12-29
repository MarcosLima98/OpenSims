"""Várias cidades salvas e as cópias de segurança de cada uma.

python3 -m servidor.cidades PASTA listar
python3 -m servidor.cidades PASTA criar NOME | renomear ID NOME | duplicar ID | apagar ID
python3 -m servidor.cidades PASTA copias ID | copiar ID | voltar ID COPIA

Cada cidade é PASTA/ID.json, e as cópias ficam em PASTA/copias/ID/. Apagar só muda a cidade para PASTA/lixeira.
Tudo aqui é para cidade fechada: quem chama confere antes.
"""
import json
import os
import re
import secrets
import sys
import time
import unicodedata
from pathlib import Path

GUARDAR = 12                                  # cópias automáticas de cada cidade; as feitas à mão não contam
INTERVALO = 30 * 60                           # segundos entre cópias com a cidade aberta
PRIMEIRA = "mundo"                            # a cidade que já existia antes de haver várias
ID = re.compile(r"(?!fichas$)[a-z0-9][a-z0-9_-]{0,60}")   # no pacote de Linux, fichas.json fica na mesma pasta
COPIA = re.compile(r"\d{8}-\d{6}(-\d+)?(-mao)?")


class Falha(Exception):
    pass


def _json(arq):
    """Os dados da cidade, ou None se o arquivo estiver estragado."""
    try:
        d = json.loads(arq.read_text(encoding="utf-8"))
        return d if isinstance(d, dict) and "lotes" in d and "minuto" in d else None
    except (OSError, ValueError):
        return None


def _por(arq, dados):
    """Grava sem deixar um arquivo pela metade se a luz acabar."""
    arq.parent.mkdir(parents=True, exist_ok=True)
    tmp = arq.with_name(arq.name + ".tmp")
    with open(tmp, "wb") as f:
        f.write(dados)
        f.flush()
        os.fsync(f.fileno())
    os.replace(tmp, arq)


def _nome(t):
    t = " ".join("".join(c for c in str(t) if c.isprintable()).split())[:32]
    if not t:
        raise Falha("Dê um nome para a cidade.")
    return t


def _arq(pasta, i, existe=True):
    if not ID.fullmatch(i):
        raise Falha("Essa cidade não existe.")
    a = Path(pasta) / f"{i}.json"
    if existe and not a.exists():
        raise Falha("Essa cidade não existe.")
    return a


def _novo_id(pasta, nome):
    base = re.sub(r"[^a-z0-9]+", "-", unicodedata.normalize("NFKD", nome.lower()).encode("ascii", "ignore").decode()).strip("-")[:30] or "cidade"
    while True:
        i = f"{base}-{secrets.token_hex(3)}"      # nunca repete, para a ficha de uma cidade apagada não abrir outra
        if not (Path(pasta) / f"{i}.json").exists():
            return i


# ---------- cópias ----------
def _pasta_copias(arq):
    return arq.parent / "copias" / arq.stem


def copias(arq):
    """Da mais nova para a mais velha."""
    p = _pasta_copias(Path(arq))
    return sorted((a for a in p.glob("*.json") if COPIA.fullmatch(a.stem)), key=lambda a: a.stem, reverse=True) if p.exists() else []


def copiar(arq, mao=False):
    """Guarda a cidade como está no disco. Não repete se nada mudou, e nunca guarda um arquivo estragado."""
    arq = Path(arq)
    if _json(arq) is None:
        return None
    dados, velhas = arq.read_bytes(), copias(arq)
    if velhas and velhas[0].read_bytes() == dados and (not mao or velhas[0].stem.endswith("-mao")):
        return velhas[0]
    base, n = time.strftime("%Y%m%d-%H%M%S"), 1
    quando = base
    while any((_pasta_copias(arq) / f"{quando}{f}.json").exists() for f in ("", "-mao")):
        n += 1
        quando = f"{base}-{n}"
    nova = _pasta_copias(arq) / f"{quando}{'-mao' if mao else ''}.json"
    _por(nova, dados)
    for a in [a for a in copias(arq) if not a.stem.endswith("-mao")][GUARDAR:]:
        a.unlink()
    return nova


def conferir(arq):
    """Antes de abrir: guarda uma cópia. Se o arquivo estiver estragado, volta para a cópia boa mais nova.

    Devolve um aviso para mostrar, ou "". O arquivo estragado fica guardado ao lado.
    """
    arq = Path(arq)
    if not arq.exists():
        return ""
    if _json(arq) is not None:
        copiar(arq)
        return ""
    for c in copias(arq):
        if _json(c) is not None:
            os.replace(arq, arq.with_name(f"{arq.stem}.estragada-{time.strftime('%Y%m%d-%H%M%S')}.json"))
            _por(arq, c.read_bytes())
            return f"O arquivo da cidade estava estragado. Voltei para a cópia de {_quando(c)}."
    return ""


def _quando(c):
    d = c.stem
    return f"{d[6:8]}/{d[4:6]}/{d[:4]} {d[9:11]}:{d[11:13]}"


def voltar(pasta, i, copia):
    arq = _arq(pasta, i, existe=False)
    c = _pasta_copias(arq) / f"{copia}.json"
    if not COPIA.fullmatch(copia) or _json(c) is None:
        raise Falha("Essa cópia não existe ou está estragada.")
    dados = c.read_bytes()                        # copiar() pode apagar a mais velha, que talvez seja esta
    copiar(arq)
    _por(arq, dados)


# ---------- cidades ----------
def _resumo(arq):
    d = _json(arq)
    r = {"id": arq.stem, "quando": time.strftime("%d/%m/%Y %H:%M", time.localtime(arq.stat().st_mtime)), "ordem": arq.stat().st_mtime,
         "copias": len(copias(arq)), "nome": arq.stem, "dia": 0, "gente": [], "estragada": d is None}
    if d:
        r.update(nome=d.get("nome") or ("Minha cidade" if arq.stem == PRIMEIRA else arq.stem), dia=int(d["minuto"] // 1440) + 1,
                 gente=[m["nome"] for m in d.get("moradores", []) if not m.get("npc")][:6])
    return r


def listar(pasta):
    pasta = Path(pasta)
    r = [_resumo(a) for a in pasta.glob("*.json") if ID.fullmatch(a.stem)] if pasta.exists() else []
    return sorted(r, key=lambda c: -c["ordem"])


def criar(pasta, nome):
    from .mundo import Mundo
    nome = _nome(nome)
    i = _novo_id(pasta, nome)
    m = Mundo(Path(pasta) / f"{i}.json")
    m.nome = nome
    m.gravar()
    return i


def renomear(pasta, i, nome):
    arq, nome = _arq(pasta, i), _nome(nome)
    d = _json(arq)
    if d is None:
        raise Falha("O arquivo dessa cidade está estragado.")
    _por(arq, json.dumps({**d, "nome": nome}, ensure_ascii=False).encode())


def duplicar(pasta, i):
    from . import fichas
    arq = _arq(pasta, i)
    d = _json(arq)
    if d is None:
        raise Falha("O arquivo dessa cidade está estragado.")
    nome = _nome(_resumo(arq)["nome"][:24] + " (cópia)")
    novo = _novo_id(pasta, nome)
    _por(Path(pasta) / f"{novo}.json", json.dumps({**d, "nome": nome}, ensure_ascii=False).encode())
    f = fichas.buscar(lugar(i))                   # quem joga entra na cópia com a mesma pessoa
    if f:
        fichas.guardar(lugar(novo), f)
    return novo


def apagar(pasta, i):
    arq = _arq(pasta, i)
    destino = arq.parent / "lixeira" / f"{i}-{time.strftime('%Y%m%d-%H%M%S')}.json"
    destino.parent.mkdir(parents=True, exist_ok=True)
    os.replace(arq, destino)


def lugar(i):
    """Com que nome a ficha dessa cidade é guardada. A primeira usa o nome de sempre."""
    primeira = "pacote" if os.environ.get("OPENSIM_PACOTE") else "local"      # o mesmo que _lugar_ficha, em jogo.gd
    return primeira if i == PRIMEIRA else "cidade:" + i


def principal(a):
    pasta, op, resto = a[0], a[1], a[2:]
    if op == "copias":
        return [{"id": c.stem, "quando": _quando(c), "mao": c.stem.endswith("-mao")} for c in copias(_arq(pasta, resto[0]))]
    if op == "copiar":
        if copiar(_arq(pasta, resto[0]), mao=True) is None:
            raise Falha("O arquivo dessa cidade está estragado.")
        return True
    f = {"listar": listar, "criar": criar, "renomear": renomear, "duplicar": duplicar, "apagar": apagar, "voltar": voltar}[op]
    return f(pasta, *resto)


if __name__ == "__main__":
    try:
        saida = {"ok": principal(sys.argv[1:])}
    except Falha as e:
        saida = {"erro": str(e)}
    except (OSError, SystemExit) as e:
        saida = {"erro": f"Não deu certo: {e}"}
    print(json.dumps(saida, ensure_ascii=False))
