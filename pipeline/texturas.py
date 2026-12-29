"""Acerta a importação das imagens de jogo/arte: mipmaps e compressão de placa de vídeo. Rodar depois de acrescentar arte."""
import re
from pathlib import Path
n = 0
for p in (Path(__file__).resolve().parent.parent / "jogo" / "arte").rglob("*.import"):
    if p.suffixes[0] not in (".png", ".jpg") and not re.search(r"\.(png|jpg)\.import$", p.name):
        continue
    s = a = p.read_text()
    nor = bool(re.search(r"(nor_gl|normal|NORM|norm|_n)\.", p.name))
    s = re.sub(r"compress/mode=\d", "compress/mode=2", s)
    s = re.sub(r"mipmaps/generate=\w+", "mipmaps/generate=true", s)
    s = re.sub(r"compress/normal_map=\d", f"compress/normal_map={1 if nor else 2}", s)
    s = re.sub(r"detect_3d/compress_to=\d", "detect_3d/compress_to=0", s)
    if s != a:
        p.write_text(s)
        n += 1
print(n, "imagens ajustadas")
