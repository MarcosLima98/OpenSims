"""Baixa a arte livre (CC0) usada pelos outros scripts desta pasta e separa o que eles precisam.

Só é necessário para refazer corpos, roupas ou materiais: o jogo já vem com tudo pronto em jogo/arte.
São uns 900 MB, guardados em arte-original/, que fica fora do git.

python3 pipeline/baixar.py              baixa o que falta e separa os arquivos
python3 pipeline/baixar.py --separar    só separa os arquivos já baixados
python3 pipeline/baixar.py --modelo X   baixa um modelo do Poly Haven e põe em jogo/arte/modelos
"""
import hashlib
import json
import shutil
import sys
import urllib.request
import zipfile
from pathlib import Path

RAIZ = Path(__file__).resolve().parent.parent
A = RAIZ / "arte-original"
MH = "https://files1.makehumancommunity.org/asset_packs"
OGA = "https://opengameart.org/sites/default/files"
PACOTES = {f"makehuman/{p}.zip": f"{MH}/{p}/{p}_cc0.zip" for p in ("makehuman_system_assets", "hair01", "shirts01", "pants01", "shoes01")}
PACOTES["makehuman/nucleo.zip"] = "https://codeload.github.com/makehumancommunity/makehuman/zip/refs/heads/master"
PACOTES |= {f"quaternius/{p}.zip": f"{OGA}/{p}.zip" for p in ("universal_animation_librarystandard", "universal_animation_library_2standard")}
PECAS = {"shirts01": ("fisherman",), "pants01": ("wool",), "shoes01": ("toigo_ankle_boots_female",),
         "hair01": ("hair_bun", "short_messy", "double_mh")}


def abrir(url):
    return urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": "open-source-game-dev"}), timeout=60)


def baixar():
    for nome, url in PACOTES.items():
        arq = A / nome
        if arq.exists() and zipfile.is_zipfile(arq):
            continue
        print("baixando", nome, flush=True)
        arq.parent.mkdir(parents=True, exist_ok=True)
        tmp = arq.with_suffix(".parte")
        with abrir(url) as r, open(tmp, "wb") as f:
            shutil.copyfileobj(r, f)
        tmp.replace(arq)


def gravar(z, info, destino, base):
    destino = destino.resolve()
    if not destino.is_relative_to(base.resolve()):       # nome malicioso dentro do .zip
        return
    destino.parent.mkdir(parents=True, exist_ok=True)
    destino.write_bytes(z.read(info))


def separar():
    ex = A / "ex"
    (A / ".gdignore").touch()
    with zipfile.ZipFile(A / "makehuman/nucleo.zip") as z:
        for i in z.infolist():
            p = i.filename.split("/", 1)[1]
            if not i.is_dir() and p.startswith(tuple("makehuman/data/" + d for d in ("targets/", "3dobjs/base", "rigs", "eyes/"))):
                gravar(z, i, ex / "mh" / p.removeprefix("makehuman/data/"), ex)
    with zipfile.ZipFile(A / "makehuman/makehuman_system_assets.zip") as z:
        for i in z.infolist():
            if not i.is_dir() and i.filename.startswith(("eyebrows/", "eyelashes/", "teeth/", "hair/", "clothes/", "skins/young")):
                gravar(z, i, ex / "sis" / i.filename, ex)
    for pacote, nomes in PECAS.items():
        with zipfile.ZipFile(A / f"makehuman/{pacote}.zip") as z:
            for i in z.infolist():
                c = i.filename.split("/")
                if not i.is_dir() and any(n in i.filename for n in nomes):
                    gravar(z, i, ex / "pecas" / c[1] / c[-1], ex)
    for pasta, pacote, fim in (("ual/ual1.glb", "universal_animation_librarystandard", "Godot/AnimationLibrary_Godot_Standard.glb"),
                               ("ual2/ual2.glb", "universal_animation_library_2standard", "Unreal-Godot/UAL2_Standard.glb")):
        with zipfile.ZipFile(A / f"quaternius/{pacote}.zip") as z:
            gravar(z, next(i for i in z.infolist() if i.filename.endswith(fim)), ex / pasta, ex)


def modelo(nome):
    if not nome.replace("_", "").replace("-", "").isalnum():
        sys.exit("Nome de modelo inválido.")
    g = json.load(abrir("https://api.polyhaven.com/files/" + nome))["gltf"]["1k"]["gltf"]
    pasta = (RAIZ / "jogo/arte/modelos" / nome).resolve()
    for n, f in {nome + ".gltf": g, **g["include"]}.items():
        b = abrir(f["url"]).read()
        arq = (pasta / n).resolve()
        if hashlib.md5(b).hexdigest() != f["md5"] or not arq.is_relative_to(pasta):
            sys.exit(f"{n}: arquivo diferente do esperado")
        arq.parent.mkdir(parents=True, exist_ok=True)
        arq.write_bytes(b)
    print(nome, "pronto. Rode o jogo uma vez, depois pipeline/texturas.py, e acrescente o autor em jogo/CREDITOS.md.")


if __name__ == "__main__":
    if sys.argv[1:2] == ["--modelo"] and len(sys.argv) == 3:
        modelo(sys.argv[2])
    else:
        if "--separar" not in sys.argv:
            baixar()
        separar()
        print("Arte separada em", A / "ex")
