"""Monta o OpenSim para Windows: uma pasta que se extrai e abre, sem instalar Python nem Godot.

    python pipeline/pacote_windows.py --baixar

Precisa do Godot 4.8 do Windows em ferramentas/godot, com a arte já importada (veja o README). Com --baixar, busca nos
sites oficiais o programa vazio do Godot e o Python embutido. Sem ele, passe os dois com --molde e --python.
O resultado sai em pacote/OpenSim-windows.zip.
"""
import argparse
import io
import shutil
import subprocess
import urllib.request
import zipfile
from pathlib import Path

RAIZ = Path(__file__).resolve().parent.parent
GODOT = "4.8-stable"
PYTHON = "3.13.7"
URL_MOLDES = f"https://github.com/godotengine/godot/releases/download/{GODOT}/Godot_v{GODOT}_export_templates.tpz"
URL_PYTHON = f"https://www.python.org/ftp/python/{PYTHON}/python-{PYTHON}-embed-amd64.zip"
PASTAS = ("servidor", "cliente", "mods")

LEIA = """OpenSim para Windows

1. Extraia a pasta inteira para um lugar seu, como Documentos. Não abra de dentro do zip.
2. Dê dois cliques em OpenSim.exe.

O programa não é assinado, então o Windows pode avisar na primeira vez. Se você baixou da página oficial do projeto,
clique em "Mais informações" e em "Executar assim mesmo".

As suas cidades ficam na pasta "dados", aqui dentro. Para atualizar o jogo, feche-o e extraia a versão nova por cima
desta pasta: as cidades continuam. Para guardar uma cópia, copie a pasta "dados".

Precisa de Windows 10 ou 11 de 64 bits e de uma placa de vídeo com Vulkan.

Código sob a licença MIT (LICENSE). Créditos da arte em CREDITOS.md. O motor é o Godot (licença MIT, godotengine.org/license)
e o servidor usa o Python (licença PSF, em python/LICENSE.txt).
"""


class Remoto(io.RawIOBase):
    """Arquivo na internet, lido aos pedaços: do pacote de moldes, de mais de 1 GB, só um programa interessa."""

    def __init__(self, url):
        with urllib.request.urlopen(urllib.request.Request(url, method="HEAD")) as r:
            self.url, self.tam, self.pos = r.url, int(r.headers["Content-Length"]), 0

    def seekable(self):
        return True

    def readable(self):
        return True

    def tell(self):
        return self.pos

    def seek(self, n, de=0):
        self.pos = n + (0, self.pos, self.tam)[de]
        return self.pos

    def readinto(self, b):
        fim = min(self.pos + len(b), self.tam)
        if fim <= self.pos:
            return 0
        pedido = urllib.request.Request(self.url, headers={"Range": f"bytes={self.pos}-{fim - 1}"})
        with urllib.request.urlopen(pedido) as r:
            if r.status != 206:
                raise SystemExit("O site não aceita baixar só um pedaço.")
            d = r.read()
        b[:len(d)] = d
        self.pos += len(d)
        return len(d)


def baixar(pasta):
    """Traz o molde do Godot e o Python embutido. O zip confere a soma de cada arquivo ao extrair."""
    pasta.mkdir(parents=True, exist_ok=True)
    molde, py = pasta / f"molde-{GODOT}.exe", pasta / f"python-{PYTHON}.zip"
    if not molde.exists():
        print("Baixando o molde do Godot...")
        with zipfile.ZipFile(io.BufferedReader(Remoto(URL_MOLDES), 8 << 20)) as z, z.open("templates/windows_release_x86_64.exe") as de:
            tmp = molde.with_suffix(".tmp")
            with open(tmp, "wb") as para:
                shutil.copyfileobj(de, para, 8 << 20)
            tmp.replace(molde)
    if not py.exists():
        print("Baixando o Python embutido...")
        with urllib.request.urlopen(URL_PYTHON) as r:
            py.write_bytes(r.read())
    return molde, py


def por_python(zip_py, destino):
    """Extrai o Python embutido e o faz enxergar a pasta do jogo: ele ignora PYTHONPATH e só lê o arquivo ._pth."""
    with zipfile.ZipFile(zip_py) as z:
        z.extractall(destino)
    pth = next(destino.glob("python*._pth"))
    pth.write_text(pth.read_text(encoding="utf-8").rstrip() + "\n..\n", encoding="utf-8")


def montar(saida, godot, molde, zip_py):
    p = saida / "OpenSim"
    if p.exists():
        shutil.rmtree(p)
    p.mkdir(parents=True)
    print("Empacotando o jogo...")
    r = subprocess.run([str(godot), "--headless", "--path", str(RAIZ / "jogo"), "--export-pack", "Windows", str(p / "OpenSim.pck")],
                       capture_output=True, text=True, encoding="utf-8", errors="replace")
    if r.returncode or not (p / "OpenSim.pck").exists():
        raise SystemExit(f"O Godot não conseguiu empacotar:\n{r.stdout[-3000:]}\n{r.stderr[-3000:]}")
    shutil.copy2(molde, p / "OpenSim.exe")
    for nome in PASTAS:
        shutil.copytree(RAIZ / nome, p / nome, ignore=shutil.ignore_patterns("__pycache__", "*.pyc"))
    shutil.copy2(RAIZ / "opensim.py", p)
    if zip_py:
        por_python(zip_py, p / "python")
    shutil.copy2(RAIZ / "LICENSE", p / "LICENSE")
    shutil.copy2(RAIZ / "jogo" / "CREDITOS.md", p / "CREDITOS.md")
    (p / "LEIA-ME.txt").write_text(LEIA, encoding="utf-8-sig", newline="\r\n")
    print("Compactando...")
    arq = shutil.make_archive(str(saida / "OpenSim-windows"), "zip", saida, "OpenSim")
    print(f"Pronto: {arq} ({Path(arq).stat().st_size >> 20} MB)")


def principal():
    a = argparse.ArgumentParser(description="Monta o OpenSim para Windows")
    a.add_argument("--baixar", action="store_true", help="busca o molde do Godot e o Python nos sites oficiais")
    a.add_argument("--godot", type=Path, default=RAIZ / "ferramentas" / "godot" / "godot_console.exe")
    a.add_argument("--molde", type=Path, help="programa vazio do Godot (windows_release_x86_64.exe)")
    a.add_argument("--python", type=Path, help="zip do Python embutido; sem ele, o jogo procura o Python instalado")
    a.add_argument("--saida", type=Path, default=RAIZ / "pacote")
    op = a.parse_args()
    if op.baixar:
        op.molde, op.python = baixar(op.saida / "baixados")
    if not op.molde:
        a.error("passe --baixar, ou --molde com o programa do Godot")
    montar(op.saida.resolve(), op.godot, op.molde, op.python)


if __name__ == "__main__":
    principal()
