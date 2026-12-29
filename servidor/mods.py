"""Mods: pastas com um mod.json que só traz dados. Nada do que está num mod é executado.

python3 -m servidor.mods PASTA     confere um mod e mostra os problemas
"""
import copy
import io
import json
import os
import re
import shutil
import stat
import sys
import zipfile
from pathlib import Path

from . import mundo
from .mundo import CAT, RAIZ

FORMATO = 1
BASE = copy.deepcopy(CAT)
EMBUTIDOS = RAIZ / "mods"
CASA = Path(os.environ.get("XDG_DATA_HOME") or Path.home() / ".local" / "share") / "opensim"
MAX_JSON = 512 * 1024
MAX_TOTAL = 4 * 1024 * 1024
MAX_MODS = 40
ID = re.compile(r"^[a-z][a-z0-9_]{1,31}$")
COR = re.compile(r"^#[0-9a-f]{6}$")
POSES = {"parado", "usar", "sentar", "agachar", "dancar", "tocar", "ler", "conversar", "digitar", "martelar", "treinar", "pescar"}


class ModRuim(Exception):
    """O mod não segue o formato; a mensagem diz onde."""


# ---------- conferência ----------
def _falha(onde, que):
    raise ModRuim(f"{onde}: {que}")


def _obj(v, onde, campos, obrig=()):
    if not isinstance(v, dict):
        _falha(onde, "precisa ser um objeto { }")
    for k in v:
        if k not in campos:
            _falha(onde, f"campo desconhecido: {str(k)[:40]!r}")
    for k in obrig:
        if k not in v:
            _falha(onde, f"falta o campo {k!r}")
    return v


def _txt(v, onde, maximo=60, minimo=1):
    if not isinstance(v, str) or not minimo <= len(v.strip()) <= maximo or not all(c.isprintable() or c in "‍️" for c in v):
        _falha(onde, f"precisa ser um texto de {minimo} a {maximo} letras")
    return v.strip()


def _num(v, onde, lo, hi, inteiro=False):
    if isinstance(v, bool) or not isinstance(v, int if inteiro else (int, float)) or not lo <= v <= hi:
        _falha(onde, f"precisa ser um número{' inteiro' if inteiro else ''} entre {lo} e {hi}")
    return v


def _lista(v, onde, lo, hi):
    if not isinstance(v, list) or not lo <= len(v) <= hi:
        _falha(onde, f"precisa ser uma lista com {lo} a {hi} itens")
    return v


def _cor(v, onde, tecido=False):
    if tecido and v in ("$cor", "$cor_clara", "$cor_escura"):
        return v
    if not isinstance(v, str) or not COR.match(v):
        _falha(onde, "precisa ser uma cor como #a1b2c3")
    return v


def _um_de(v, onde, op):
    if not isinstance(v, str) or v not in op:
        _falha(onde, "precisa ser um destes: " + ", ".join(sorted(op)))
    return v


def _nec(v, onde):
    _obj(v, onde, BASE["necessidades"])
    return {k: _num(n, f"{onde}.{k}", -100, 100) for k, n in v.items()}


def _vec(v, onde, lo, hi, n=3):
    return [_num(x, onde, lo, hi) for x in _lista(v, onde, n, n)]


def _modelo(v, onde, alcance):
    r = []
    for i, p in enumerate(_lista(v, onde, 1, 160)):
        q = f"{onde}[{i}]"
        _obj(p, q, ("forma", "em", "tam", "raio", "alt", "cor", "gira", "brilho", "quina", "lados"), ("forma", "em", "cor"))
        f = _um_de(p["forma"], q + ".forma", ("caixa", "cilindro", "esfera"))
        n = {"forma": f, "em": _vec(p["em"], q + ".em", -alcance, alcance), "cor": _cor(p["cor"], q + ".cor", True)}
        if f == "caixa":
            n["tam"] = _vec(p.get("tam"), q + ".tam", 0.002, alcance)
            n["quina"] = _num(p.get("quina", 0.02), q + ".quina", 0, 0.5)
        elif f == "esfera":
            n["raio"] = _vec(p.get("raio"), q + ".raio", 0.002, alcance)
        else:
            n["raio"] = _vec(p.get("raio"), q + ".raio", 0, alcance, 2)
            n["alt"] = _num(p.get("alt"), q + ".alt", 0.002, alcance)
        n["gira"] = _vec(p.get("gira", [0, 0, 0]), q + ".gira", -360, 360)
        n["brilho"] = _num(p.get("brilho", 0), q + ".brilho", 0, 2, True)
        n["lados"] = _num(p.get("lados", 12), q + ".lados", 3, 24, True)
        r.append(n)
    return r


def _acao(v, onde, _):
    _obj(v, onde, ("nome", "icone", "pose", "dur", "nec", "fim", "custo", "hab", "venda", "paga", "sozinho"), ("nome", "icone", "dur"))
    r = {"nome": _txt(v["nome"], onde + ".nome", 40), "icone": _txt(v["icone"], onde + ".icone", 8),
         "pose": _um_de(v.get("pose", "usar"), onde + ".pose", POSES), "dur": _num(v["dur"], onde + ".dur", 2, 600)}
    if "nec" in v:
        r["nec"] = _nec(v["nec"], onde + ".nec")
    if "fim" in v:
        r["fim"] = _nec(v["fim"], onde + ".fim")
    if "custo" in v:
        r["custo"] = _num(v["custo"], onde + ".custo", 0, 5000, True)
    if "hab" in v:
        r["hab"] = _um_de(v["hab"], onde + ".hab", BASE["habilidades"])
    for k, teto in (("venda", 500), ("paga", 5)):
        if k in v:
            if "hab" not in r:
                _falha(onde, f"{k!r} precisa de uma 'hab'")
            r[k] = _vec(v[k], f"{onde}.{k}", 0, teto, 2)
    if v.get("sozinho") is True:
        r["auto"] = True
    return r


def _objeto(v, onde, acha):
    _obj(v, onde, ("nome", "categoria", "preco", "w", "d", "h", "acoes", "vagas", "luz", "passa", "modelo"),
         ("nome", "categoria", "preco", "w", "d", "h", "modelo"))
    r = {"nome": _txt(v["nome"], onde + ".nome", 40), "cat": _um_de(v["categoria"], onde + ".categoria", BASE["categorias"]),
         "preco": _num(v["preco"], onde + ".preco", 1, 100000, True), "w": _num(v["w"], onde + ".w", 1, 4, True),
         "d": _num(v["d"], onde + ".d", 1, 4, True), "h": _num(v["h"], onde + ".h", 0.02, 6)}
    r["acoes"] = [acha("acoes", a, f"{onde}.acoes") for a in _lista(v.get("acoes", []), onde + ".acoes", 0, 8)]
    if "vagas" in v:
        r["vagas"] = [_vec(a, onde + ".vagas", -2, 2) for a in _lista(v["vagas"], onde + ".vagas", 1, 4)]
    if "luz" in v:
        r["luz"] = [_num(v["luz"][0], onde + ".luz", 0, 6), _num(v["luz"][1], onde + ".luz", 0.5, 12)] \
            if _lista(v["luz"], onde + ".luz", 2, 2) else None
    if v.get("passa") is True:
        r["passa"] = True
    r["modelo"] = _modelo(v["modelo"], onde + ".modelo", 6)
    return r


def _carro(v, onde, _):
    _obj(v, onde, ("nome", "desc", "preco", "vmax", "acel", "gasto", "lugares", "grama", "forma", "enfeites"),
         ("nome", "desc", "preco", "vmax", "acel", "lugares", "forma"))
    f = _obj(v["forma"], onde + ".forma", ("comp", "larg", "corpo", "cabine", "teto", "estilo", "redondo", "roda"),
             ("comp", "larg", "corpo", "cabine", "teto", "estilo"))
    q = onde + ".forma"
    forma = {"comp": _num(f["comp"], q + ".comp", 2.2, 3.9), "larg": _num(f["larg"], q + ".larg", 1.1, 1.72),
             "corpo": _num(f["corpo"], q + ".corpo", 0.25, 1.1), "cabine": _vec(f["cabine"], q + ".cabine", -1, 1, 2),
             "teto": _num(f["teto"], q + ".teto", 0.2, 1.1), "estilo": _um_de(f["estilo"], q + ".estilo", ("fechado", "aberto", "cacamba")),
             "redondo": _num(f.get("redondo", 0.1), q + ".redondo", 0, 0.3), "roda": _num(f.get("roda", 0.33), q + ".roda", 0.2, 0.5)}
    if forma["cabine"][1] - forma["cabine"][0] < 0.3:
        _falha(q + ".cabine", "o fim precisa ficar pelo menos 0.3 à frente do começo")
    r = {"nome": _txt(v["nome"], onde + ".nome", 30), "desc": _txt(v["desc"], onde + ".desc", 120),
         "preco": _num(v["preco"], onde + ".preco", 1, 100000, True), "vmax": _num(v["vmax"], onde + ".vmax", 3, 18),
         "acel": _num(v["acel"], onde + ".acel", 1, 12), "gasto": _num(v.get("gasto", 1), onde + ".gasto", 0, 5),
         "lugares": _num(v["lugares"], onde + ".lugares", 1, 6, True), "grama": _num(v.get("grama", 0.5), onde + ".grama", 0.2, 1), "forma": forma}
    if "enfeites" in v:
        r["enfeites"] = _modelo(v["enfeites"], onde + ".enfeites", 3)
    return r


def _niveis(v, onde, n, antes=0):
    r = []
    for i, x in enumerate(_lista(v, onde, n, n)):
        q = f"{onde}[{i}]"
        _obj(x, q, ("nome", "hora", "pede"), ("nome", "hora", "pede"))
        r.append({"nome": _txt(x["nome"], q + ".nome", 40), "hora": _num(x["hora"], q + ".hora", 1, 1000, True),
                  "pede": _num(x["pede"], q + ".pede", antes, 10, True)})
        antes = r[-1]["pede"]
    return r


def _carreira(v, onde, acha):
    _obj(v, onde, ("nome", "icone", "desc", "lugar", "hab", "posto", "pose", "turno", "folgas", "missoes", "niveis", "ramos"),
         ("nome", "icone", "desc", "lugar", "hab", "posto", "turno", "niveis", "ramos"))
    lugar = _um_de(v["lugar"], onde + ".lugar", LUGARES)
    posto = [_um_de(p, onde + ".posto", LUGARES[lugar]) for p in _lista(v["posto"], onde + ".posto", 1, 6)]
    turno = [_num(h, onde + ".turno", 0, 24, True) for h in _lista(v["turno"], onde + ".turno", 2, 2)]
    if not 2 <= turno[1] - turno[0] <= 12:
        _falha(onde + ".turno", "o turno precisa durar de 2 a 12 horas, sem passar da meia-noite")
    niveis = _niveis(v["niveis"], onde + ".niveis", 4)
    if not isinstance(v["ramos"], dict) or len(v["ramos"]) != 2:
        _falha(onde + ".ramos", "precisa ter exatamente dois caminhos")
    ramos = {}
    for k, x in v["ramos"].items():
        q = f"{onde}.ramos.{k}"
        if not ID.match(k):
            _falha(q, "nome interno inválido")
        _obj(x, q, ("nome", "desc", "niveis"), ("nome", "desc", "niveis"))
        ramos[k] = {"nome": _txt(x["nome"], q + ".nome", 40), "desc": _txt(x["desc"], q + ".desc", 120),
                    "niveis": _niveis(x["niveis"], q + ".niveis", 3, niveis[-1]["pede"])}
    return {"nome": _txt(v["nome"], onde + ".nome", 40), "icone": _txt(v["icone"], onde + ".icone", 8),
            "desc": _txt(v["desc"], onde + ".desc", 160), "lugar": lugar, "hab": _um_de(v["hab"], onde + ".hab", BASE["habilidades"]),
            "posto": posto, "pose": _um_de(v.get("pose", "usar"), onde + ".pose", POSES - {"sentar"}), "turno": turno,
            "folgas": [_num(d, onde + ".folgas", 0, 6, True) for d in _lista(v.get("folgas", [6]), onde + ".folgas", 0, 5)],
            "missoes": [acha("acoes", a, onde + ".missoes") for a in _lista(v.get("missoes", []), onde + ".missoes", 0, 8)],
            "niveis": niveis, "ramos": ramos}


def _piso(v, onde, _):
    _obj(v, onde, ("nome", "cor"), ("nome", "cor"))
    return {"nome": _txt(v["nome"], onde + ".nome", 30), "cor": _cor(v["cor"], onde + ".cor")}


# postos de trabalho que existem em cada lugar público da cidade
LUGARES = {"cooperativa": {"balcao_cafe", "bancada_oficina", "horta"}, "garagem": {"bancada_oficina", "elevador"},
           "teatro": {"palco", "prancheta"}, "radio": {"mesa_som", "escrivaninha"}, "clinica": {"maca", "mesa_consulta"},
           "biblioteca": {"escrivaninha", "mesa", "estante"}, "mercado": {"banca", "forno"}, "praca": {"coreto", "damas"},
           "parque": {"lago"}}
PARTES = {"acoes": (_acao, 60), "objetos": (_objeto, 80), "pisos": (_piso, 20), "carros": (_carro, 20), "carreiras": (_carreira, 10)}


def conferir(d):
    """Valida o conteúdo de um mod.json e devolve só os campos conhecidos, prontos para juntar ao catálogo."""
    _obj(d, "mod", ("formato", "id", "nome", "autor", "versao", "descricao", "licenca", "tintas", *PARTES), ("formato", "id", "nome"))
    if d["formato"] != FORMATO:
        _falha("mod.formato", f"este jogo entende o formato {FORMATO}")
    if not isinstance(d["id"], str) or not ID.match(d["id"]):
        _falha("mod.id", "use de 2 a 32 letras minúsculas, números ou _")
    mid = d["id"]
    r = {"id": mid, "nome": _txt(d["nome"], "mod.nome", 60)}
    for k, n in (("autor", 60), ("versao", 20), ("descricao", 300), ("licenca", 60)):
        r[k] = _txt(d[k], "mod." + k, n) if k in d else ""
    r["tintas"] = [_cor(c, "mod.tintas") for c in _lista(d.get("tintas", []), "mod.tintas", 0, 24)]

    def acha(parte, nome, onde):
        if isinstance(nome, str):
            if nome in d.get(parte, {}):
                return f"{mid}:{nome}"
            if nome in BASE[parte]:
                if parte == "acoes" and BASE["acoes"][nome].get("estado"):
                    _falha(onde, f"a ação {nome!r} só funciona no canteiro")
                return nome
        _falha(onde, f"não existe {str(nome)[:40]!r} neste mod nem no jogo")

    for parte, (f, maximo) in PARTES.items():
        itens = d.get(parte, {})
        if not isinstance(itens, dict) or len(itens) > maximo:
            _falha("mod." + parte, f"precisa ser um objeto com até {maximo} itens")
        r[parte] = {}
        for k, v in itens.items():
            if not ID.match(k):
                _falha(f"{parte}.{str(k)[:40]}", "nome interno inválido")
            r[parte][f"{mid}:{k}"] = f(v, f"{parte}.{k}", acha)
    return r


# ---------- leitura das pastas ----------
def ler(pasta):
    arq = Path(pasta) / "mod.json"
    if arq.is_symlink() or not arq.is_file():
        raise ModRuim("falta o arquivo mod.json")
    if arq.stat().st_size > MAX_JSON:
        raise ModRuim("mod.json é grande demais (máximo de 512 KB)")
    return decodificar(arq.read_bytes())


def decodificar(b):
    try:
        return json.loads(b.decode("utf-8"), parse_constant=lambda c: _falha("mod.json", f"valor inválido {c}"))
    except (ValueError, RecursionError) as e:
        raise ModRuim(f"mod.json não é um JSON válido ({e})") from None


def _ligados():
    try:
        d = json.loads((CASA / "mods.json").read_text(encoding="utf-8"))
        return d if isinstance(d, dict) else {}
    except (OSError, ValueError):
        return {}


def ligar(mid, sim):
    d = _ligados()
    d[mid] = bool(sim)
    CASA.mkdir(parents=True, exist_ok=True)
    (CASA / "mods.json").write_text(json.dumps(d), encoding="utf-8")


def listar():
    """Todos os mods encontrados: [{pasta, id, nome, ..., ligado, erro}]. Os que vêm com o jogo começam desligados."""
    est, r, vistos = _ligados(), [], set()
    for raiz, embutido in ((CASA / "mods", False), (EMBUTIDOS, True)):
        if not raiz.is_dir():
            continue
        for p in sorted(raiz.iterdir()):
            if not p.is_dir() or p.name.startswith("."):
                continue
            i = {"pasta": p, "id": p.name, "nome": p.name, "autor": "", "versao": "", "descricao": "", "erro": "", "embutido": embutido}
            try:
                bruto = ler(p)
                i.update({k: v for k, v in conferir(bruto).items() if k in ("id", "nome", "autor", "versao", "descricao")}, bruto=bruto)
                if i["id"] in vistos:
                    i["erro"] = "outro mod usa o mesmo id"
                vistos.add(i["id"])
            except ModRuim as e:
                i["erro"] = str(e)
            i["ligado"] = not i["erro"] and est.get(i["id"], not embutido)
            r.append(i)
    return r


def aplicar(brutos):
    """Refaz o catálogo com o jogo base mais estes mods, na ordem. Vale para servidor e para quem visita."""
    novo = juntar(brutos)
    CAT.clear()
    CAT.update(novo)
    mundo.MODS[:] = brutos
    return novo


def juntar(brutos):
    if not isinstance(brutos, list) or len(brutos) > MAX_MODS:
        raise ModRuim(f"mods demais (máximo de {MAX_MODS})")
    novo, ids = copy.deepcopy(BASE), set()
    novo["mods"] = []
    for b in brutos:
        m = conferir(b)
        if m["id"] in ids:
            _falha(m["id"], "id repetido")
        ids.add(m["id"])
        for parte in PARTES:
            novo[parte].update(m[parte])
        novo["tintas"] += [c for c in m["tintas"] if c not in novo["tintas"]]
        novo["mods"].append({k: m[k] for k in ("id", "nome", "autor", "versao")})
    return novo


def carregar():
    """Liga os mods escolhidos pela pessoa. Mod com problema fica de fora e o jogo abre assim mesmo."""
    bons, avisos = [], []
    for i in listar():
        if i["erro"]:
            avisos.append(f"{i['nome']}: {i['erro']}")
        elif i["ligado"]:
            bons.append(i["bruto"])
    aplicar(bons[:MAX_MODS])
    return avisos


# ---------- instalação ----------
def instalar(origem):
    """Copia um mod de um .zip ou de uma pasta. Só o mod.json e textos entram."""
    origem = Path(origem)
    try:
        if origem.is_dir():
            bruto, extras = ler(origem), {}
        else:
            bruto, extras = _abrir_zip(origem)
    except (OSError, zipfile.BadZipFile, zipfile.LargeZipFile, NotImplementedError, RuntimeError):
        raise ModRuim("não consegui abrir esse arquivo; escolha um .zip de mod") from None
    m = conferir(bruto)
    juntar([bruto])
    destino = CASA / "mods" / m["id"]
    destino.parent.mkdir(parents=True, exist_ok=True)
    tmp = destino.with_name("." + m["id"] + ".novo")
    shutil.rmtree(tmp, ignore_errors=True)
    tmp.mkdir()
    (tmp / "mod.json").write_text(json.dumps(bruto, ensure_ascii=False, indent=1), encoding="utf-8")
    for nome, dados in extras.items():
        (tmp / nome).write_bytes(dados)
    velho = destino.with_name("." + m["id"] + ".velho")
    shutil.rmtree(velho, ignore_errors=True)
    if destino.exists():
        destino.rename(velho)
    tmp.rename(destino)
    shutil.rmtree(velho, ignore_errors=True)
    ligar(m["id"], True)
    return m


def _abrir_zip(arq):
    if arq.stat().st_size > MAX_TOTAL:
        raise ModRuim("arquivo grande demais (máximo de 4 MB)")
    with zipfile.ZipFile(io.BytesIO(arq.read_bytes())) as z:
        infos = [i for i in z.infolist() if not i.is_dir()]
        if len(infos) > 200:
            raise ModRuim("arquivos demais no .zip")
        principais = [i for i in infos if i.filename.split("/")[-1] == "mod.json" and i.filename.count("/") <= 1]
        if len(principais) != 1:
            raise ModRuim("o .zip precisa ter um mod.json, solto ou dentro de uma pasta")
        prefixo = principais[0].filename[:-len("mod.json")]

        def pegar(i):
            if stat.S_ISLNK(i.external_attr >> 16) or i.file_size > MAX_JSON:
                raise ModRuim(f"{i.filename}: arquivo não aceito")
            with z.open(i) as f:                         # o tamanho declarado pode mentir
                b = f.read(MAX_JSON + 1)
            if len(b) > MAX_JSON:
                raise ModRuim(f"{i.filename}: arquivo grande demais")
            return b
        bruto = decodificar(pegar(principais[0]))
        extras = {n: pegar(i) for i in infos for n in ("LEIAME.md", "README.md", "LICENSE", "LICENSE.txt") if i.filename == prefixo + n}
    return bruto, extras


def remover(mid):
    if not ID.match(mid):
        raise ModRuim("id inválido")
    shutil.rmtree(CASA / "mods" / mid, ignore_errors=True)


def _tela():
    """O que a tela de mods mostra, em JSON."""
    return json.dumps([{k: v for k, v in i.items() if k not in ("bruto", "pasta")} for i in listar()], ensure_ascii=False)


if __name__ == "__main__":
    try:
        if sys.argv[1:] == ["--listar"]:
            print(_tela())
        elif len(sys.argv) == 4 and sys.argv[1] == "--ligar" and ID.match(sys.argv[2]):
            ligar(sys.argv[2], sys.argv[3] == "1")
            print(_tela())
        elif len(sys.argv) == 3 and sys.argv[1] == "--instalar":
            print(f"{instalar(sys.argv[2])['nome']} instalado e ligado.")
        elif len(sys.argv) == 2:
            ok = conferir(ler(sys.argv[1]))
            print(f"{ok['nome']}: tudo certo. " + ", ".join(f"{len(ok[p])} {p}" for p in PARTES if ok[p]))
        else:
            sys.exit("Uso: python3 -m servidor.mods PASTA_DO_MOD")
    except ModRuim as e:
        sys.exit(f"Problema em {e}")
