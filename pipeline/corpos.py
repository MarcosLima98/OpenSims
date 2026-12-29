"""Gera os seis corpos do jogo (duas bases por três portes) e junta as texturas usadas."""
import json
import sys
from pathlib import Path

from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
from pessoa import RAIZ, montar  # noqa: E402

S, C, P = "ex/sis/clothes/{0}/{0}.mhclo", "ex/sis/hair/{0}/{0}.mhclo", "ex/pecas/{0}/{0}.mhclo"
FACE = {0: json.loads((RAIZ / "pipeline/fichas/lila.json").read_text())["alvos"], 1: json.loads((RAIZ / "pipeline/fichas/teo.json").read_text())["alvos"]}
SAPATO = {0: ("sapato", P.format("toigo_ankle_boots_female")), 1: ("sapato", S.format("shoes01"))}
CONJ = {0: ["female_casualsuit01", "male_worksuit01", "male_casualsuit03", "male_casualsuit05", "female_elegantsuit01"],
        1: ["male_casualsuit06", "male_worksuit01", "male_casualsuit03", "male_casualsuit05", "male_elegantsuit01"]}
CABELOS = {0: [C.format("short03"), C.format("afro01"), P.format("cortu_short_messy_hair"), P.format("rehmanpolanski_hair_bun_brown"), C.format("long01"), None, P.format("elvs_double_mh_braid"), C.format("ponytail01")],
           1: [C.format("short02"), C.format("afro01"), C.format("short01"), P.format("rehmanpolanski_hair_bun_brown"), C.format("long01"), None, P.format("elvs_double_mh_braid"), C.format("ponytail01")]}


def corpo(base, porte):
    f = {"base": base, "sexo": float(base), "origem": {"african": 0.4, "caucasian": 0.35, "asian": 0.25}, "musculo": (-0.25, -0.1)[base], "peso": (-0.6, -0.15, 0.75)[porte], "altura": 0.0 if base == 0 else 0.02,
         "proporcao": (0.8, 0.7, 0.4)[porte], "alvos": FACE[base], "solado": 0.025,
         "face": [("olhos", "ex/mh/eyes/high-poly/high-poly.mhclo"), ("cilios", f"ex/sis/eyelashes/eyelashes0{(3, 1)[base]}/eyelashes0{(3, 1)[base]}.mhclo"),
                  ("sobrancelha", f"ex/sis/eyebrows/eyebrow0{(10, 12)[base]}/eyebrow0{(10, 12)[base]}.mhclo"), ("dentes", "ex/sis/teeth/teeth_base/teeth_base.mhclo")],
         "conjuntos": [[SAPATO[base], ("conjunto", S.format(c))] for c in CONJ[base]] + [[SAPATO[base], ("baixo", P.format("toigo_wool_pants")), ("cima", P.format("toigo_fisherman_sweater"))]],
         "cabelos": CABELOS[base], "cabelo_solto": {"4": True, "6": True}}
    montar(f, RAIZ / f"jogo/arte/pessoas/corpo_{base}{porte}.glb")


def textura(de, para, n=1024, apaga=()):
    m = Image.open(RAIZ / "arte-original" / de)
    m = m.convert("RGBA" if "A" in m.getbands() else "RGB").resize((min(n, m.width), min(n, m.height)), Image.LANCZOS)
    for x0, y0, x1, y1 in () if apaga == "camisa" else apaga:                         # tira logotipos copiando a cor da borda
        m.paste(m.getpixel((x0, y0)), (x0, y0, x1, y1))
    if apaga == "camisa":                                # o logotipo tem laranja ou cinza-azulado sobre pano liso; troca pelo tom vizinho
        q, lim = m.load(), int(m.height * 0.42)
        for y in range(lim):
            liso = None
            for x in range(m.width):
                c = q[x, y][:3]
                if max(c) - min(c) > 9 or max(c) < 150:
                    if liso:
                        q[x, y] = (*liso, *q[x, y][3:])
                else:
                    liso = c
    m.save(RAIZ / "jogo/arte/pessoas/tex" / para)


if __name__ == "__main__":
    if "--texturas" not in sys.argv:
        for b in (0, 1):
            for p in (0, 1, 2):
                corpo(b, p)
    for c in sorted({c for l in CONJ.values() for c in l}):
        d = RAIZ / "arte-original/ex/sis/clothes" / c
        for t in ("diffuse", "normal"):
            a = next(iter(d.glob(f"*{t}*.png")), None)
            if a:
                textura(a.relative_to(RAIZ / "arte-original"), f"{c}_{t[0]}.png", 1024, "camisa" if c == "male_casualsuit06" and t == "diffuse" else ())
    f = RAIZ / "jogo/arte/pessoas/tex/female_casualsuit01_d.png"
    m = Image.open(f).convert("RGB")                     # cobre o emblema com um pedaço liso das costas
    m.paste(m.crop((200, 150, 385, 330)), (725, 150))
    m.save(f)
    for c in ("short01", "short02", "short03", "afro01", "long01", "ponytail01"):
        textura(next((RAIZ / "arte-original/ex/sis/hair" / c).glob("*.png")).relative_to(RAIZ / "arte-original"), f"{c}.png")
    textura("ex/pecas/cortu_short_messy_hair/short_messy_diff.png", "messy.png")
    textura("ex/pecas/elvs_double_mh_braid/braid01_diffuse_black.png", "trancas.png")
    textura(next((RAIZ / "arte-original/ex/sis/clothes/fedora01").glob("*diffuse*.png")).relative_to(RAIZ / "arte-original"), "chapeu.png", 512)
