"""Monta o pacote de Linux: o jogo, o servidor e o Python em uma pasta só, para extrair e jogar.

python3 pipeline/pacote_linux.py              cria pacotes/OpenSim-linux-x86_64.tar.xz
python3 pipeline/pacote_linux.py --so-baixar  só baixa o que falta, uns 62 MB na primeira vez

Precisa do Godot em ferramentas/godot/godot, como explica o README. O que é baixado fica em ferramentas/pacote.
"""
import argparse
import hashlib
import io
import os
import shutil
import subprocess
import sys
import tarfile
import tempfile
import urllib.request
import zipfile
from pathlib import Path

RAIZ = Path(__file__).resolve().parent.parent
GUARDADOS = RAIZ / "ferramentas" / "pacote"
NOME = "OpenSim-linux-x86_64"

GODOT = "4.8.stable"
MODELOS = "https://github.com/godotengine/godot/releases/download/4.8-stable/Godot_v4.8-stable_export_templates.tpz"
MODELO = "linux_release.x86_64"
MODELO_SHA256 = "b82e14a8372e07ac58abf333459175bbe2c156e2c66258390dcc7adb4900a535"

PYTHON = "https://github.com/astral-sh/python-build-standalone/releases/download/20261215/cpython-3.13.18%2B20261215-x86_64-unknown-linux-gnu-install_only_stripped.tar.gz"
PYTHON_SHA256 = "ff74eb4cbfedf13968cb04545b4626bbcd1c05bf976f7dbaa625cb5143ef44b7"
# partes do Python que o servidor não usa
SOBRAS = ("include", "share", "lib/pkgconfig", "lib/tcl*", "lib/tk*", "lib/itcl*", "lib/thread*", "lib/libtcl*", "lib/libtk*",
          "lib/python3.*/test", "lib/python3.*/idlelib", "lib/python3.*/tkinter", "lib/python3.*/turtledemo",
          "lib/python3.*/ensurepip", "lib/python3.*/site-packages/*", "lib/python3.*/config-*",
          "lib/python3.*/lib-dynload/_tkinter*", "bin/pip*", "bin/idle*", "bin/pydoc*", "bin/2to3*", "bin/*-config")

LEIA = """OpenSim para Linux

Para jogar, abra o arquivo "OpenSim" desta pasta. Se o gerenciador de arquivos não abrir, use o terminal:
    ./OpenSim

Para pôr o jogo no menu de aplicativos:
    ./instalar.sh
Se depois mudar esta pasta de lugar, rode de novo. Para tirar do menu:
    ./instalar.sh --remover

Precisa de Ubuntu 22.04 ou mais novo, ou outro Linux da mesma época, em um computador de 64 bits (x86_64) com placa
de vídeo que aceite Vulkan. Não é preciso instalar mais nada.

A sua cidade, os seus personagens e os seus mods ficam em ~/.local/share/opensim, fora desta pasta. Para atualizar
o jogo, apague esta pasta e extraia a nova: a cidade continua lá.

Versão: {versao}
Código e ajuda: https://github.com/MarcosLima98/OpenSims
As licenças estão na pasta "licencas".
"""

INSTALAR = r"""#!/bin/sh
# Põe o OpenSim no menu de aplicativos. Com --remover, tira.
atalho="${XDG_DATA_HOME:-$HOME/.local/share}/applications/br.opensim.Pacote.desktop"
if [ "$1" = "--remover" ]; then rm -f "$atalho"; echo "Ícone removido do menu."; exit 0; fi
pasta=$(cd "$(dirname "$0")" && pwd) || exit 1
seguro=$(printf '%s' "$pasta" | sed 's/\\/\\\\\\\\/g; s/["`$]/\\\\&/g; s/%/%%/g')
icone=$(printf '%s' "$pasta" | sed 's/\\/\\\\/g')
# o sh entra porque o GNOME recusa um atalho cujo programa tenha % no caminho
inicio='sh -c "exec \\"\\$0\\""'
mkdir -p "$(dirname "$atalho")" || exit 1
cat > "$atalho" <<FIM
[Desktop Entry]
Type=Application
Name=OpenSim
Comment=Simulador de vida com multiplayer
Exec=$inicio "$seguro/OpenSim"
Icon=$icone/recursos/cliente/icone.svg
Categories=Game;Simulation;
StartupWMClass=OpenSim
Terminal=false
FIM
echo "Ícone criado no menu: $atalho"
"""

LICENCAS_GODOT = """extends SceneTree
func _init() -> void:
	var t := Engine.get_license_text() + "\\n\\nComponentes usados pelo Godot\\n"
	for c in Engine.get_copyright_info():
		t += "\\n" + c.name + "\\n"
		for p in c.parts: t += "  " + "\\n  ".join(p.copyright) + "\\n  Licença: " + p.license + "\\n"
	var l := Engine.get_license_info()
	for n in l: t += "\\n----- " + n + " -----\\n" + l[n] + "\\n"
	FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE).store_string(t); quit()
"""


class Remoto(io.RawIOBase):
    """Um arquivo da internet lido aos pedaços: dos modelos do Godot, que têm 1,3 GB, só o de Linux é baixado."""

    def __init__(self, url):
        self.pos = 0
        with urllib.request.urlopen(urllib.request.Request(url, headers={"Range": "bytes=0-0"}), timeout=60) as r:
            if r.status != 206:
                raise OSError("o servidor não aceita baixar só uma parte do arquivo")
            self.url, self.tam = r.url, int(r.headers["Content-Range"].split("/")[1])

    def readable(self):
        return True

    def seekable(self):
        return True

    def tell(self):
        return self.pos

    def seek(self, n, de=0):
        self.pos = (0, self.pos, self.tam)[de] + n
        return self.pos

    def readinto(self, b):
        fim = min(self.pos + len(b), self.tam)
        if fim <= self.pos:
            return 0
        pedido = urllib.request.Request(self.url, headers={"Range": f"bytes={self.pos}-{fim - 1}"})
        with urllib.request.urlopen(pedido, timeout=60) as r:
            d = r.read()
        b[:len(d)] = d
        self.pos += len(d)
        return len(d)


def soma(arq):
    with open(arq, "rb") as f:
        return hashlib.file_digest(f, "sha256").hexdigest()


def baixar(destino, sha256, abrir):
    """Baixa uma vez só. O arquivo só ganha o nome final depois de conferido."""
    if destino.exists() and soma(destino) == sha256:
        return destino
    print("Baixando", destino.name, flush=True)
    destino.parent.mkdir(parents=True, exist_ok=True)
    tmp = destino.with_name(destino.name + ".parte")
    with abrir() as r, open(tmp, "wb") as f:
        shutil.copyfileobj(r, f, 4 << 20)
    veio = soma(tmp)
    if veio != sha256:
        tmp.unlink()
        sys.exit(f"{destino.name} veio diferente do esperado ({veio}). Nada foi montado.")
    os.replace(tmp, destino)
    return destino


def baixar_modelo():
    def abrir():
        return zipfile.ZipFile(io.BufferedReader(Remoto(MODELOS), 4 << 20)).open(f"templates/{MODELO}")
    return baixar(GUARDADOS / "godot" / "export_templates" / GODOT / MODELO, MODELO_SHA256, abrir)


def baixar_python():
    return baixar(GUARDADOS / "python.tar.gz", PYTHON_SHA256, lambda: urllib.request.urlopen(PYTHON, timeout=60))


def rodar_godot(godot, *args):
    r = subprocess.run([godot, "--headless", *map(str, args)], stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True,
                       env={**os.environ, "XDG_DATA_HOME": str(GUARDADOS)})
    if r.returncode:
        sys.exit(f"O Godot falhou:\n{r.stdout[-3000:]}")
    return r.stdout


def exportar(godot, pasta):
    baixar_modelo()
    if not (RAIZ / "jogo" / ".godot" / "imported").is_dir():
        print("Preparando a arte. Só na primeira vez, leva alguns minutos.", flush=True)
        rodar_godot(godot, "--path", RAIZ / "jogo", "--import")
    print("Exportando o jogo", flush=True)
    saida = rodar_godot(godot, "--path", RAIZ / "jogo", "--export-release", "Linux", pasta / "OpenSim")
    if not (pasta / "OpenSim").exists() or not (pasta / "OpenSim.pck").exists() or "SCRIPT ERROR" in saida:
        sys.exit(f"O jogo não foi exportado:\n{saida[-3000:]}")
    (pasta / "OpenSim").chmod(0o755)


def copiar_servidor(recursos):
    """O que o jogo procura ao lado do servidor. A cidade e os personagens de quem monta nunca entram."""
    for n in ("servidor", "cliente", "mods"):
        shutil.copytree(RAIZ / n, recursos / n, ignore=shutil.ignore_patterns("__pycache__", "*.pyc", "*~", ".*"))
    shutil.copy2(RAIZ / "opensim.py", recursos)


def por_python(recursos):
    with tarfile.open(baixar_python()) as t:
        t.extractall(recursos, filter="data")
    for padrao in SOBRAS:
        for p in list((recursos / "python").glob(padrao)):
            shutil.rmtree(p) if p.is_dir() and not p.is_symlink() else p.unlink()


def por_textos(godot, pasta):
    r = subprocess.run(["git", "-C", str(RAIZ), "describe", "--tags", "--always", "--dirty"], capture_output=True, text=True)
    (pasta / "LEIA-ME.txt").write_text(LEIA.format(versao=r.stdout.strip() or "desconhecida"), encoding="utf-8")
    (pasta / "instalar.sh").write_text(INSTALAR, encoding="utf-8")
    (pasta / "instalar.sh").chmod(0o755)
    lic = pasta / "licencas"
    lic.mkdir()
    shutil.copy2(RAIZ / "LICENSE", lic / "OpenSim.txt")
    shutil.copy2(RAIZ / "jogo" / "CREDITOS.md", lic / "Arte.md")
    shutil.copy2(next((pasta / "recursos" / "python" / "lib").glob("python3.*/LICENSE.txt")), lic / "Python.txt")
    with tempfile.TemporaryDirectory() as d:
        (Path(d) / "licencas.gd").write_text(LICENCAS_GODOT, encoding="utf-8")
        rodar_godot(godot, "-s", Path(d) / "licencas.gd", "--", lic / "Godot.txt")


def montar(godot, saida):
    saida.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=saida) as d:
        pasta = Path(d) / "OpenSim"
        (pasta / "recursos").mkdir(parents=True)
        exportar(godot, pasta)
        copiar_servidor(pasta / "recursos")
        por_python(pasta / "recursos")
        por_textos(godot, pasta)
        print("Comprimindo", flush=True)

        def sem_dono(i):
            i.uid = i.gid = 0
            i.uname = i.gname = ""
            return i
        arq, tmp = saida / f"{NOME}.tar.xz", Path(d) / "pacote"
        if shutil.which("xz"):                           # usa vários núcleos, com limite de memória
            xz = ["xz", "-6", "-T0", "--memlimit-compress=512MiB", "-c"]
            with open(tmp, "wb") as f, subprocess.Popen(xz, stdin=subprocess.PIPE, stdout=f) as x:
                with tarfile.open(fileobj=x.stdin, mode="w|") as t:
                    t.add(pasta, "OpenSim", filter=sem_dono)
                x.stdin.close()
            if x.returncode:
                sys.exit("O xz falhou ao comprimir o pacote.")
        else:
            with tarfile.open(tmp, "w:xz", preset=6) as t:
                t.add(pasta, "OpenSim", filter=sem_dono)
        os.replace(tmp, arq)
    print(f"Pronto: {arq} ({arq.stat().st_size / 1e6:.0f} MB)\nSHA-256: {soma(arq)}")


if __name__ == "__main__":
    a = argparse.ArgumentParser(description="Monta o pacote de Linux do OpenSim")
    a.add_argument("--godot", default=str(RAIZ / "ferramentas" / "godot" / "godot"), help="programa do Godot 4.8")
    a.add_argument("--saida", type=Path, default=RAIZ / "pacotes", help="pasta onde o pacote é criado")
    a.add_argument("--so-baixar", action="store_true", help="só baixa o que falta")
    op = a.parse_args()
    if op.so_baixar:
        baixar_modelo()
        baixar_python()
    elif not os.access(op.godot, os.X_OK):
        sys.exit(f"Falta o Godot 4.8 em {op.godot}. Veja \"Jogar\" no README.md")
    else:
        montar(os.path.abspath(op.godot), op.saida.resolve())
