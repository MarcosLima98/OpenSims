"""Monta uma pessoa pronta para o Godot (.glb) com o corpo CC0 do MakeHuman e as animações CC0 do Quaternius.

O corpo é ajustado por alvos de forma, a roupa e o cabelo são vestidos nele, e os 163 ossos viram os 53 das animações.
As animações passam para o corpo novo porque cada osso nasce com a mesma orientação que tem na origem, corrigida pela pose.
Uso: python3 pipeline/pessoa.py ficha.json saida.glb
"""
import json
import math
import struct
import sys
from pathlib import Path

RAIZ = Path(__file__).resolve().parent.parent
EX = RAIZ / "arte-original" / "ex"
MH = EX / "mh"


# ---------- contas ----------
def sub(a, b): return (a[0] - b[0], a[1] - b[1], a[2] - b[2])
def som(a, b): return (a[0] + b[0], a[1] + b[1], a[2] + b[2])
def esc(a, k): return (a[0] * k, a[1] * k, a[2] * k)
def dot(a, b): return a[0] * b[0] + a[1] * b[1] + a[2] * b[2]
def cruz(a, b): return (a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0])
def norm(a):
    l = math.sqrt(dot(a, a)) or 1.0
    return (a[0] / l, a[1] / l, a[2] / l)
def qmul(a, b):
    ax, ay, az, aw = a
    bx, by, bz, bw = b
    return (aw * bx + ax * bw + ay * bz - az * by, aw * by - ax * bz + ay * bw + az * bx,
            aw * bz + ax * by - ay * bx + az * bw, aw * bw - ax * bx - ay * by - az * bz)
def qinv(q): return (-q[0], -q[1], -q[2], q[3])
def qnorm(q):
    l = math.sqrt(sum(c * c for c in q)) or 1.0
    return tuple(c / l for c in q)
def qrot(q, v):
    u = q[:3]
    t = esc(cruz(u, v), 2)
    return som(som(v, esc(t, q[3])), cruz(u, t))
def qentre(a, b):
    a, b = norm(a), norm(b)
    c, d = cruz(a, b), dot(a, b)
    if d < -0.9999:
        return (1.0, 0.0, 0.0, 0.0)
    return qnorm((*c, 1 + d))
def qslerp(a, b, t):
    d = sum(x * y for x, y in zip(a, b))
    if d < 0:
        b, d = tuple(-x for x in b), -d
    return qnorm(tuple(x + (y - x) * t for x, y in zip(a, b)))


# ---------- leitura do MakeHuman ----------
def ler_obj(p):
    v, vt, f, g = [], [], {}, "body"
    for l in Path(p).read_text(encoding="utf-8", errors="replace").splitlines():
        c = l.split()
        if not c:
            continue
        if c[0] == "v":
            v.append(tuple(map(float, c[1:4])))
        elif c[0] == "vt":
            vt.append((float(c[1]), 1 - float(c[2])))
        elif c[0] in "go" and len(c) > 1:
            g = c[1]
        elif c[0] == "f":
            f.setdefault(g, []).append([(int(x.split("/")[0]) - 1, int(x.split("/")[1]) - 1 if "/" in x and x.split("/")[1] else 0) for x in c[1:]])
    return v, vt, f


_alvos = {}
def alvo(nome):
    if nome not in _alvos:
        d = {}
        for l in (MH / "targets" / (nome + ".target")).read_text().splitlines():
            if l and l[0] != "#":
                c = l.split()
                d[int(c[0])] = tuple(map(float, c[1:4]))
        _alvos[nome] = d
    return _alvos[nome]


def aplicar(v, pesos):
    v = list(v)
    for nome, k in pesos.items():
        for i, d in alvo(nome).items():
            v[i] = som(v[i], esc(d, k))
    return v


def macro(f):
    """Combina idade, raça, sexo, músculo, peso e altura como o MakeHuman faz. "idade" mistura baby, child, young e old."""
    r, s = {}, f["sexo"]
    def dois(x, a, b):                                   # -1..1 em volta da média
        return {"average" + a: 1 - abs(x), ("max" if x > 0 else "min") + a: abs(x)}
    sx = {"male": s, "female": 1 - s}
    def por(k, v):
        r[k] = r.get(k, 0) + v
    for i, ki in f.get("idade", {"young": 1}).items():
        for et, ke in f.get("origem", {"caucasian": 1}).items():
            for g, kg in sx.items():
                if ke * kg:
                    por(f"macrodetails/{et}-{g}-{i}", ki * ke * kg)
        for g, kg in sx.items():
            for m, km in dois(f.get("musculo", 0), "muscle", 0).items():
                for p, kp in dois(f.get("peso", 0), "weight", 0).items():
                    k = ki * kg * km * kp
                    if not k:
                        continue
                    por(f"macrodetails/universal-{g}-{i}-{m}-{p}", k)
                    a = f.get("altura", 0)
                    if a:
                        por(f"macrodetails/height/{g}-{i}-{m}-{p}-{'max' if a > 0 else 'min'}height", k * abs(a))
                    por(f"macrodetails/proportions/{g}-{i}-{m}-{p}-idealproportions", k * f.get("proporcao", 0.4))
                    b = f.get("busto", 0.0)
                    if g == "female" and b:
                        por(f"breast/female-{i}-{m}-{p}-{'max' if b > 0 else 'min'}cup-averagefirmness", k * abs(b))
    r = {k: v for k, v in r.items() if (MH / "targets" / (k + ".target")).exists()}
    r.update(f.get("alvos", {}))
    return r


class Peca:
    """Roupa, cabelo, olhos: malha presa aos vértices do corpo (.mhclo)."""

    def __init__(self, arq):
        self.arq = arq = Path(arq)
        self.ref, self.escala, self.apaga, modo, obj = [], {}, set(), None, None
        for l in arq.read_text(encoding="utf-8", errors="replace").splitlines():
            c = l.split()
            if not c or c[0] == "#":
                continue
            if c[0] in ("x_scale", "y_scale", "z_scale"):
                self.escala[c[0][0]] = (int(c[1]), int(c[2]), float(c[3]))
            elif c[0] == "obj_file":
                obj = c[1]
            elif c[0] == "verts":
                modo = "v"
            elif c[0] == "delete_verts":
                modo = "d"
            elif modo == "v" and (c[0].lstrip("-").isdigit()):
                n = list(map(float, c))
                self.ref.append(((int(n[0]),), (1.0,), (0, 0, 0)) if len(n) == 1 else
                                (tuple(map(int, n[:3])), tuple(n[3:6]), tuple(n[6:9]) if len(n) >= 9 else (0, 0, 0)))
            elif modo == "d" and c[0].isdigit():
                i = 0
                while i < len(c):
                    if i + 2 < len(c) and c[i + 1] == "-":
                        self.apaga.update(range(int(c[i]), int(c[i + 2]) + 1))
                        i += 3
                    else:
                        self.apaga.add(int(c[i]))
                        i += 1
        self.v, self.vt, f = ler_obj(arq.parent / obj)
        self.f = [q for g in f.values() for q in g]

    def vestir(self, corpo, folga=0.0):
        k = [1.0, 1.0, 1.0]
        for e, n in enumerate("xyz"):
            if n in self.escala:
                a, b, d = self.escala[n]
                k[e] = abs(corpo[a][e] - corpo[b][e]) / d
        r = []
        for ids, w, o in self.ref:
            p = (0.0, 0.0, 0.0)
            for i, q in zip(ids, w):
                p = som(p, esc(corpo[i], q))
            r.append((p[0] + o[0] * k[0], p[1] + o[1] * k[1], p[2] + o[2] * k[2]))
        return r

    def pesos(self, pc):
        r = []
        for ids, w, _ in self.ref:
            s = {}
            for i, q in zip(ids, w):
                for b, x in pc[i].items():
                    s[b] = s.get(b, 0) + max(q, 0) * x
            r.append(s)
        return r


def normais(v, f, so=None):
    n = [(0.0, 0.0, 0.0)] * len(v)
    for q in f:
        i = [a[0] for a in q]
        c = cruz(sub(v[i[2]], v[i[0]]), sub(v[i[3]], v[i[1]])) if len(i) == 4 else cruz(sub(v[i[1]], v[i[0]]), sub(v[i[2]], v[i[0]]))
        for a in i:
            n[a] = som(n[a], c)
    return [norm(x) for x in n]


# ---------- camadas de roupa ----------
class Grade:
    """Busca do vértice mais próximo."""

    def __init__(self, v, ids, t=0.4):
        self.v, self.t, self.g = v, t, {}
        for i in ids:
            self.g.setdefault(tuple(int(c // t) for c in v[i]), []).append(i)

    def perto(self, p):
        k = tuple(int(c // self.t) for c in p)
        m, r = 1e9, None
        for a in (-1, 0, 1):
            for b in (-1, 0, 1):
                for c in (-1, 0, 1):
                    for i in self.g.get((k[0] + a, k[1] + b, k[2] + c), ()):
                        d = sub(p, self.v[i])
                        d = dot(d, d)
                        if d < m:
                            m, r = d, i
        return r, math.sqrt(m)


def usados(f):
    return {a[0] for q in f for a in q}


def afastar(v, f, bv, bf, folga):
    """Empurra a roupa para fora do que está por baixo, mantendo as dobras."""
    ids = usados(bf)
    g, n = Grade(bv, ids), normais(bv, bf)
    emp = [0.0] * len(v)
    dirs = [(0.0, 0.0, 0.0)] * len(v)
    for i in usados(f):
        j, d = g.perto(v[i])
        if j is not None and d < 0.45:
            k = dot(sub(v[i], bv[j]), n[j])
            dirs[i] = n[j]
            if k < folga:
                emp[i] = min(folga - k, 0.3)
    viz = {}
    for q in f:
        for a, b in zip(q, q[1:] + q[:1]):
            viz.setdefault(a[0], set()).add(b[0])
            viz.setdefault(b[0], set()).add(a[0])
    for _ in range(3):                                   # espalha o empurrão para não criar degrau
        emp = [max(e, 0.75 * sum(emp[x] for x in viz[i]) / len(viz[i])) if i in viz else e for i, e in enumerate(emp)]
    return [som(p, esc(dirs[i], emp[i])) for i, p in enumerate(v)]


def coberto(v, f, rv, rf, borda=0.45):
    """Vértices escondidos por baixo de uma roupa, longe das barras e golas."""
    ar = {}
    for q in rf:
        for a, b in zip(q, q[1:] + q[:1]):
            k = (min(a[0], b[0]), max(a[0], b[0]))
            ar[k] = ar.get(k, 0) + 1
    pontas = {i for k, c in ar.items() if c == 1 for i in k}
    g, gb = Grade(rv, usados(rf), 0.5), Grade(rv, pontas, 0.5)
    n, r = normais(v, f), set()
    for i in usados(f):
        j, d = g.perto(v[i])
        if j is None or d > 0.5 or dot(sub(rv[j], v[i]), n[i]) < -0.02:
            continue
        if gb.perto(v[i])[1] > borda:
            r.add(i)
    return r


# ---------- ossos ----------
DEDOS = {"finger1": "thumb", "finger2": "index", "finger3": "middle", "finger4": "ring", "finger5": "pinky"}
def osso_novo(b):
    if b == "root" or b.startswith(("pelvis",)):
        return "pelvis"
    if b in ("spine05", "spine04"):
        return "spine_01"
    if b == "spine03":
        return "spine_02"
    if b in ("spine02", "spine01") or b.startswith("breast"):
        return "spine_03"
    if b.startswith("neck"):
        return "neck_01"
    l = "_l" if b.endswith(".L") else "_r"
    n = b.split(".")[0]
    for a, c in (("clavicle", "clavicle"), ("shoulder01", "clavicle"), ("upperarm", "upperarm"), ("lowerarm", "lowerarm"), ("wrist", "hand"),
                 ("metacarpal", "hand"), ("upperleg", "thigh"), ("lowerleg", "calf"), ("foot", "foot"), ("toe", "ball")):
        if n.startswith(a):
            return c + l
    if n.startswith("finger"):
        return f"{DEDOS[n[:7]]}_0{n[-1]}{l}"
    if n == "eye":
        return "eye" + l
    return "Head"


def hierarquia():
    h = [("root", None), ("pelvis", "root"), ("spine_01", "pelvis"), ("spine_02", "spine_01"), ("spine_03", "spine_02"), ("neck_01", "spine_03"), ("Head", "neck_01")]
    for l in "lr":
        h.append((f"eye_{l}", "Head"))
        for a, b in (("clavicle", "spine_03"), ("upperarm", "clavicle"), ("lowerarm", "upperarm"), ("hand", "lowerarm")):
            h.append((f"{a}_{l}", b if b == "spine_03" else f"{b}_{l}"))
        for d in DEDOS.values():
            for k in (1, 2, 3):
                h.append((f"{d}_0{k}_{l}", f"hand_{l}" if k == 1 else f"{d}_0{k - 1}_{l}"))
        for a, b in (("thigh", "pelvis"), ("calf", "thigh"), ("foot", "calf"), ("ball", "foot")):
            h.append((f"{a}_{l}", b if b == "pelvis" else f"{b}_{l}"))
    return h


CABECA = {"pelvis": "root", "spine_01": "spine05", "spine_02": "spine03", "spine_03": "spine02", "neck_01": "neck01", "Head": "head"}
def origem_mh(n):
    if n in CABECA:
        return CABECA[n]
    a, l = n.rsplit("_", 1)
    L = "." + l.upper()
    if a[-3:-1] == "_0":
        return next(k for k, v in DEDOS.items() if v == a[:-3]) + "-" + a[-1] + L
    return {"clavicle": "clavicle", "upperarm": "upperarm01", "lowerarm": "lowerarm01", "hand": "wrist", "thigh": "upperleg01",
            "calf": "lowerleg01", "foot": "foot", "ball": "toe2-1", "eye": "eye"}[a] + L


FILHO = {"pelvis": "spine_01", "spine_01": "spine_02", "spine_02": "spine_03", "spine_03": "neck_01", "neck_01": "Head"}
def filho(n):
    if n in FILHO:
        return FILHO[n]
    if n in ("root", "Head") or n.startswith(("eye", "ball")):
        return None
    a, l = n.rsplit("_", 1)
    if a[-3:-1] == "_0":
        return f"{a[:-1]}{int(a[-1]) + 1}_{l}" if a[-1] < "3" else None
    return {"clavicle": "upperarm", "upperarm": "lowerarm", "lowerarm": "hand", "hand": "middle_01", "thigh": "calf", "calf": "foot", "foot": "ball"}[a] + "_" + l


# ---------- animações ----------
class Glb:
    def __init__(self, p):
        b = Path(p).read_bytes()
        n = struct.unpack("<I", b[12:16])[0]
        self.j = json.loads(b[20:20 + n])
        self.b = b[28 + n:]
        self.pai = {c: i for i, x in enumerate(self.j["nodes"]) for c in x.get("children", [])}

    def acc(self, i):
        a = self.j["accessors"][i]
        v = self.j["bufferViews"][a["bufferView"]]
        n = {"SCALAR": 1, "VEC3": 3, "VEC4": 4, "MAT4": 16}[a["type"]]
        o = v.get("byteOffset", 0) + a.get("byteOffset", 0)
        assert a["componentType"] == 5126
        d = struct.unpack_from(f"<{n * a['count']}f", self.b, o)
        return [d[k * n:k * n + n] if n > 1 else d[k] for k in range(a["count"])]

    def globais(self, tr):
        """Rotação e posição no mundo de todos os nós, com as trocas de tr[(nó, canal)]."""
        r = {}
        def g(i):
            if i in r:
                return r[i]
            x = self.j["nodes"][i]
            q, t = tr.get((i, "rotation"), x.get("rotation", (0, 0, 0, 1))), tr.get((i, "translation"), x.get("translation", (0, 0, 0)))
            s = x.get("scale", (1, 1, 1))[0]
            if i in self.pai:
                pq, pt, ps = g(self.pai[i])
                q, t, s = qmul(pq, q), som(pt, esc(qrot(pq, t), ps)), s * ps
            r[i] = (qnorm(q), tuple(t), s)
            return r[i]
        for i in range(len(self.j["nodes"])):
            g(i)
        return r


def nome_ue(n):
    """Nome do osso da primeira biblioteca (Rigify) no padrão da segunda."""
    if not n.startswith("DEF-"):
        return n
    n = n[4:]
    l = "_" + n[-1].lower() if n[-2:] in (".L", ".R") else ""
    a = n[:-2] if l else n
    f = {"hips": "pelvis", "spine.001": "spine_01", "spine.002": "spine_02", "spine.003": "spine_03", "neck": "neck_01", "head": "Head",
         "shoulder": "clavicle", "upper_arm": "upperarm", "forearm": "lowerarm", "hand": "hand", "thigh": "thigh", "shin": "calf", "foot": "foot", "toe": "ball"}
    if a in f:
        return f[a] + l
    d, k = a.rsplit(".", 1)
    return f"{d.replace('f_', '')}_{k}{l}"


def postura(f, clipe):
    """A biblioteca tem pose de herói: aqui os pés e os braços ficam mais perto do corpo quando a pessoa está de pé."""
    if clipe.startswith(("Sitting", "Dance", "Farm", "Fixing", "Lay", "Driving", "Jog")):
        return
    perna, braco = (0.35, 0.6) if not clipe.startswith("Walk") else (0.7, 0.75)
    for l in "lr":
        for a, k, resto in (("thigh", perna, ("calf",)), ("upperarm", braco, ("lowerarm", "hand"))):
            if a == "upperarm" and clipe not in PARADOS:
                continue
            b = f"{a}_{l}"
            d = qrot(f[b], EIXO[b])
            g = qentre(d, (d[0] * k, d[1], d[2]))
            for n in (a, *resto):
                f[f"{n}_{l}"] = qnorm(qmul(g, f[f"{n}_{l}"]))
            for n in list(f):
                if a == "upperarm" and n.endswith("_" + l) and n[-5:-3] == "_0" and "neck" not in n and "spine" not in n:
                    f[n] = qnorm(qmul(g, f[n]))


PARADOS = ("Idle_Loop", "Walk_Loop")
EIXO = {}


class Animacoes:
    def __init__(self):
        self.g = {1: Glb(EX / "ual" / "ual1.glb"), 2: Glb(EX / "ual2" / "ual2.glb")}
        self.n, self.rep = {}, {}
        for k, g in self.g.items():
            js = g.j["skins"][0]["joints"]
            self.n[k] = {nome_ue(g.j["nodes"][i]["name"]): i for i in js}
            t = next(a for a in g.j["animations"] if a["name"] == "A_TPose")      # pose T das duas bibliotecas
            tr = {(c["target"]["node"], c["target"]["path"]): g.acc(t["samplers"][c["sampler"]]["output"])[0] for c in t["channels"]}
            self.rep[k] = g.globais(tr)
        r, n = self.rep[2], self.n[2]
        for l in "lr":                                   # direção do osso nos próprios eixos
            for a, b in (("thigh", "calf"), ("upperarm", "lowerarm"), ("lowerarm", "hand")):
                EIXO[f"{a}_{l}"] = qrot(qinv(r[n[f"{a}_{l}"]][0]), norm(sub(r[n[f"{b}_{l}"]][1], r[n[f"{a}_{l}"]][1])))

    def base(self):
        """Orientação e posição de cada osso na pose T de referência."""
        return {b: self.rep[2][i] for b, i in self.n[2].items()}

    def clipe(self, nome):
        for k, g in self.g.items():
            a = next((a for a in g.j["animations"] if a["name"] == nome), None)
            if a:
                break
        else:
            raise KeyError(nome)
        can = [(c["target"]["node"], c["target"]["path"], g.acc(a["samplers"][c["sampler"]]["input"]), g.acc(a["samplers"][c["sampler"]]["output"]),
                a["samplers"][c["sampler"]].get("interpolation", "LINEAR")) for c in a["channels"] if c["target"]["path"] != "scale"]
        fim = max(c[2][-1] for c in can)
        n = max(2, round(fim * 30) + 1)
        r = []
        pos = [0] * len(can)
        for q in range(n):
            t = fim * q / (n - 1)
            tr = {}
            for z, (no, cam, ts, vs, ip) in enumerate(can):
                while pos[z] < len(ts) - 2 and ts[pos[z] + 1] <= t:
                    pos[z] += 1
                i = pos[z]
                if len(ts) == 1 or t <= ts[0]:
                    tr[no, cam] = vs[0]
                    continue
                u = min(1.0, max(0.0, (t - ts[i]) / (ts[i + 1] - ts[i])))
                u = 0.0 if ip == "STEP" and u < 1 else u
                tr[no, cam] = qslerp(vs[i], vs[i + 1], u) if cam == "rotation" else tuple(x + (y - x) * u for x, y in zip(vs[i], vs[i + 1]))
            gl = g.globais(tr)
            f = {}
            for b, i in self.n[k].items():
                if b not in self.n[2]:
                    continue
                q1 = gl[i][0]
                if k == 1:                               # leva o desvio em relação à pose T para os eixos da outra biblioteca
                    q1 = qmul(qmul(q1, qinv(self.rep[1][i][0])), self.rep[2][self.n[2][b]][0])
                f[b] = qnorm(q1)
            postura(f, nome)
            f["#pelvis"] = gl[self.n[k]["pelvis"]][1]
            r.append(f)
        alt = self.rep[k][self.n[k]["pelvis"]][1][1]
        return [t * fim / (n - 1) for t in range(n)], r, alt


    def gesto(self, nome):
        """Pose parada com os braços levados às direções de GESTOS."""
        ts, qs, alt = self.clipe("Idle_Loop")
        esq, dir_, dur, bal = GESTOS[nome]
        n = round(dur * 30) + 1
        rep, no = self.rep[2], self.n[2]
        r = []
        for q in range(n):
            f = dict(qs[q * (len(qs) - 1) // (n - 1)])
            b = bal(q / (n - 1) * 2 * math.pi)
            for l, (br, an), d in (("l", esq, b[0]), ("r", dir_, b[1])):
                ant = f[f"hand_{l}"]
                for o, alvo_ in (("upperarm", br), ("lowerarm", som(an, d))):
                    f[f"{o}_{l}"] = qnorm(qmul(qentre(qrot(rep[no[f"{o}_{l}"]][0], EIXO[f"{o}_{l}"]), alvo_), rep[no[f"{o}_{l}"]][0]))
                rel = qmul(f[f"lowerarm_{l}"], qinv(rep[no[f"lowerarm_{l}"]][0]))
                for o in f:
                    if o == f"hand_{l}" or (o.endswith("_" + l) and o.split("_")[0] in DEDOS.values()):
                        f[o] = qnorm(qmul(rel, rep[no[o]][0]) if o == f"hand_{l}" else qmul(qmul(rel, rep[no[f"hand_{l}"]][0]), qmul(qinv(ant), f[o])))
            r.append(f)
        return [dur * q / (n - 1) for q in range(n)], r, alt


def partes_soltas(p, v, pw):
    """Separa um conjunto em cima e baixo: cada pedaço ligado vai para as pernas ou para o tronco conforme os ossos."""
    pai = list(range(len(v)))
    def raiz(i):
        while pai[i] != i:
            pai[i] = pai[pai[i]]
            i = pai[i]
        return i
    for q in p.f:
        for a in q[1:]:
            pai[raiz(a[0])] = raiz(q[0][0])
    soma, w = {}, p.pesos(pw)
    for i in usados(p.f):
        r = raiz(i)
        s = soma.setdefault(r, [0.0, 0.0])
        for b, x in w[i].items():
            s[0 if b.startswith(("thigh", "calf")) else 1] += x
    baixo = {r for r, s in soma.items() if s[0] > 0.35 * s[1]}
    return [q for q in p.f if raiz(q[0][0]) not in baixo], [q for q in p.f if raiz(q[0][0]) in baixo]


def variantes(ficha, corpo, bt, bf, pw, exp, malha):
    """Corpo com todas as roupas, sapatos e cabelos do jogo; o Godot mostra só o que a pessoa usa."""
    B = RAIZ / "arte-original"
    F = bf["body"]
    N = normais(corpo, F)
    cab = lambda i: pw[i].get("Head", 0) + pw[i].get("neck_01", 0) > 0.55
    rosto = [q for q in F if all(cab(a[0]) for a in q)]
    resto = [q for q in F if not all(cab(a[0]) for a in q)]
    tot = malha("rosto", corpo, bt, rosto, pw, exp, frozenset(), N)
    for nome, arq in ficha["face"]:
        p = Peca(B / arq)
        tot += malha(nome, p.vestir(corpo), p.vt, p.f, p.pesos(pw), {k: p.vestir(v) for k, v in exp.items()})
    for k, c in enumerate(ficha["conjuntos"]):
        esconde, vestidas = set(), []
        for nome, arq in c:
            p = Peca(B / arq)
            v = afastar(p.vestir(corpo), p.f, corpo, F, 0.03)
            sos = []
            for q, qv, so in vestidas:
                v = afastar(v, p.f, qv, q.f, 0.05)
                so |= coberto(qv, q.f, v, p.f)
            esconde |= {i for i in coberto(corpo, F, v, p.f, 0.7) | p.apaga if not cab(i) and pw[i].get("neck_01", 0) < 0.15}
            vestidas.append((p, v, set()))
        tot += malha(f"pele_{k}", corpo, bt, resto, pw, None, esconde, N)
        for (nome, _), (p, v, so) in zip(c, vestidas):
            if nome == "conjunto":
                for n2, f2 in zip(("cima", "baixo"), partes_soltas(p, v, pw)):
                    if f2:
                        tot += malha(f"{n2}_{k}", v, p.vt, f2, p.pesos(pw), None, so)
            else:
                tot += malha(f"{nome}_{k}", v, p.vt, p.f, p.pesos(pw), None, so)
    for k, arq in enumerate(ficha["cabelos"]):
        if arq:
            p = Peca(B / arq)
            w = p.pesos(pw)
            tot += malha(f"cabelo_{k}", p.vestir(corpo), p.vt, p.f, [x if x and ficha.get("cabelo_solto", {}).get(str(k)) else {"Head": 1.0} for x in w])
    p = Peca(B / "ex/sis/clothes/fedora01/fedora01.mhclo")
    tot += malha("chapeu", p.vestir(corpo), p.vt, p.f, [{"Head": 1.0}] * len(p.ref))
    return tot


# ---------- escrita ----------
class Escrita:
    def __init__(self):
        self.bin, self.bv, self.ac = bytearray(), [], []

    def acc(self, d, fmt, tipo, comp, alvo=None, lim=False):
        while len(self.bin) % 4:
            self.bin.append(0)
        o = len(self.bin)
        n = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}[tipo]
        flat = d if n == 1 else [c for x in d for c in x]
        self.bin += struct.pack(f"<{len(flat)}{fmt}", *flat)
        self.bv.append({"buffer": 0, "byteOffset": o, "byteLength": len(self.bin) - o, **({"target": alvo} if alvo else {})})
        a = {"bufferView": len(self.bv) - 1, "componentType": comp, "count": len(d), "type": tipo}
        if lim:
            cols = [d] if n == 1 else list(zip(*d))
            a["min"], a["max"] = [min(c) for c in cols], [max(c) for c in cols]
        self.ac.append(a)
        return len(self.ac) - 1


# braços desenhados por nós sobre a pose parada: direção do braço e do antebraço esquerdo e direito, com balanço
GESTOS = {
    "Ler": (((.24, -.88, .3), (-.28, .3, .9)), ((-.24, -.88, .3), (.28, .3, .9)), 3.0, lambda t: ((0, .03 * math.sin(t), 0), (0, .03 * math.sin(t), 0))),
    "Digitar": (((.22, -.9, .25), (-.12, .02, 1)), ((-.22, -.9, .25), (.12, .02, 1)), 2.0, lambda t: ((0, .07 * math.sin(t * 7), 0), (0, .07 * math.sin(t * 6 + 1), 0))),
    "Tocar": (((.5, -.75, .25), (.3, .42, .75)), ((-.5, -.75, -.05), (.62, -.12, .72)), 2.0, lambda t: ((.04 * math.sin(t), 0, 0), (0, .2 * math.sin(t * 6), 0))),
    "Martelar": (((.2, -.85, .4), (-.2, .05, .95)), ((-.25, -.55, .6), (.1, .45, .8)), 2.0, lambda t: ((0, 0, 0), (0, -.55 * max(0, math.sin(t * 4)) ** 2, 0))),
    "Pescar": (((.2, -.8, .5), (-.35, .12, .9)), ((-.2, -.85, .35), (.3, .05, .9)), 4.0, lambda t: ((0, .05 * math.sin(t), 0), (0, .05 * math.sin(t), 0))),
    "Banho": (((.62, .45, .35), (-.62, .6, -.05)), ((-.62, .45, .35), (.62, .6, -.05)), 2.0, lambda t: ((.12 * math.sin(t * 4), 0, 0), (.12 * math.sin(t * 4 + 1), 0, 0))),
}
ROUPA = ("calca", "blusa", "sapato", "casaco", "conjunto")
EXPRESSOES = {
    "sorrir": {"mouth-corner-puller": 0.85, "mouth-elevation": 0.25, "eye-left-slit": 0.25, "eye-right-slit": 0.25},
    "piscar": {"eye-left-closure": 1.0, "eye-right-closure": 1.0},
    "falar": {"mouth-open": 0.45, "mouth-protusion": 0.15},
    "surpresa": {"eyebrows-left-up": 0.8, "eyebrows-right-up": 0.8, "eye-left-opened-up": 0.5, "eye-right-opened-up": 0.5},
    "triste": {"mouth-depression": 0.7, "eyebrows-left-inner-up": 0.8, "eyebrows-right-inner-up": 0.8},
}
CLIPES = ["Idle_Loop", "Idle_Talking_Loop", "Idle_FoldArms_Loop", "Idle_TalkingPhone_Loop", "Walk_Loop", "Jog_Fwd_Loop", "Walk_Carry_Loop", "Interact",
          "PickUp_Table", "Consume", "Sitting_Enter", "Sitting_Idle_Loop", "Sitting_Talking_Loop", "Sitting_Exit", "Dance_Loop", "Driving_Loop",
          "Fixing_Kneeling", "Farm_Watering", "Farm_PlantSeed", "Farm_Harvest", "LayToIdle", "Yes", "Idle_No_Loop", "Punch_Jab", *GESTOS]


def montar(ficha, saida):
    bv, bt, bf = ler_obj(MH / "3dobjs" / "base.obj")
    corpo = aplicar(bv, macro(ficha))
    # pesos nos ossos novos
    esq = json.loads((MH / "rigs" / "default.mhskel").read_text())
    pw = [{} for _ in bv]
    for b, l in json.loads((MH / "rigs" / "default_weights.mhw").read_text())["weights"].items():
        n = osso_novo(b)
        for i, w in l:
            pw[i][n] = pw[i].get(n, 0) + w
    def media(ids): return esc(tuple(map(sum, zip(*(corpo[i] for i in ids)))), 1 / len(ids))
    J = {}
    H = hierarquia()
    for n, _ in H:
        if n != "root":
            J[n] = media(esq["joints"][esq["bones"][origem_mh(n)]["head"]])
    J["Head"] = media(esq["joints"][esq["bones"]["head"]["head"]])
    chao = min(corpo[q[0]][1] for f in bf["body"] for q in f)
    solado = ficha.get("solado", 0.0)
    def m(p): return (p[0] / 10, (p[1] - chao) / 10 + solado, p[2] / 10)
    J = {k: m(v) for k, v in J.items()}
    J["root"] = (0.0, 0.0, 0.0)

    an = Animacoes()
    base = an.base()
    Rr = {"root": (0, 0, 0, 1)}
    for n, p in H:
        if n == "root":
            continue
        if n not in base:                                # olhos: eixo reto
            Rr[n] = (0, 0, 0, 1)
            continue
        c = filho(n)
        q = base[n][0]
        if c:
            a = sub(base[c][1], base[n][1])
            q = qmul(qentre(a, sub(J[c], J[n])), q)
        elif n != "Head":
            q = qmul(qmul(Rr[p], qinv(base[p][0])), q)
        Rr[n] = qnorm(q)
    ordem = [n for n, _ in H]
    idx = {n: i for i, n in enumerate(ordem)}
    pai = dict(H)

    e = Escrita()
    nos, malhas, mats, imgs = [], [], [], {}
    def local(n):
        p = pai[n]
        if p is None:
            return {"name": n}
        q = qmul(qinv(Rr[p]), Rr[n])
        return {"name": n, "rotation": list(qnorm(q)), "translation": list(qrot(qinv(Rr[p]), sub(J[n], J[p])))}
    for n in ordem:
        nos.append(local(n))
    for n in ordem:
        f = [idx[c] for c in ordem if pai[c] == n]
        if f:
            nos[idx[n]]["children"] = f
    ibm = []
    for n in ordem:                                      # inversa da pose de repouso
        q = qinv(Rr[n])
        t = qrot(q, esc(J[n], -1))
        cs = [qrot(q, v) for v in ((1, 0, 0), (0, 1, 0), (0, 0, 1))]
        ibm.append((*cs[0], 0, *cs[1], 0, *cs[2], 0, *t, 1))
    pele = e.acc(ibm, "f", "MAT4", 5126)

    exp = {}
    for nome, us in EXPRESSOES.items():
        et = max(ficha.get("origem", {"caucasian": 1}).items(), key=lambda x: x[1])[0]
        exp[nome] = aplicar(corpo, {f"expression/units/{et}/{u}": k for u, k in us.items()})

    def malha(nome, v, vt, f, pesos, morfos=None, esconde=frozenset(), N=None):
        f = [q for q in f if not all(a[0] in esconde for a in q)]
        N = N or normais(v, f)
        mapa, P, Nn, U, Jn, W, I, ori = {}, [], [], [], [], [], [], []
        for q in f:
            ids = []
            for a in q:
                if a not in mapa:
                    mapa[a] = len(P)
                    i = a[0]
                    ori.append(i)
                    P.append(m(v[i])); Nn.append(N[i]); U.append(vt[a[1]] if vt else (0, 0))
                    ws = sorted(pesos[i].items(), key=lambda x: -x[1])[:4] or [("Head", 1.0)]
                    s = sum(w for _, w in ws) or 1
                    ws += [(ws[0][0], 0.0)] * (4 - len(ws))
                    Jn.append([idx[b] for b, _ in ws]); W.append([w / s for _, w in ws])
                ids.append(mapa[a])
            I += [ids[0], ids[1], ids[2]] + ([ids[0], ids[2], ids[3]] if len(ids) == 4 else [])
        pr = {"attributes": {"POSITION": e.acc(P, "f", "VEC3", 5126, 34962, True), "NORMAL": e.acc(Nn, "f", "VEC3", 5126, 34962),
                             "TEXCOORD_0": e.acc(U, "f", "VEC2", 5126, 34962), "JOINTS_0": e.acc(Jn, "B", "VEC4", 5121, 34962),
                             "WEIGHTS_0": e.acc(W, "f", "VEC4", 5126, 34962)},
              "indices": e.acc(I, "I", "SCALAR", 5125, 34963), "material": len(mats)}
        mats.append({"name": nome})
        extra = {}
        if morfos:
            pr["targets"] = []
            for k, mv in morfos.items():
                nm = normais(mv, f)
                pr["targets"].append({"POSITION": e.acc([esc(sub(mv[i], v[i]), 0.1) for i in ori], "f", "VEC3", 5126, 34962, True),
                                      "NORMAL": e.acc([sub(nm[i], N[i]) for i in ori], "f", "VEC3", 5126, 34962)})
            extra = {"weights": [0.0] * len(morfos), "extras": {"targetNames": list(morfos)}}
        malhas.append({"name": nome, "primitives": [pr], **extra})
        nos.append({"name": nome, "mesh": len(malhas) - 1, "skin": 0})
        return len(P)

    if "base" in ficha:
        tot = variantes(ficha, corpo, bt, bf, pw, exp, malha)
        ficha = {**ficha, "pecas": []}
    esconde, pecas, baixo = set(), [], []
    for nome, arq, rosto in ficha["pecas"]:
        p = Peca(RAIZ / "arte-original" / arq)
        v = p.vestir(corpo)
        so = set()
        if nome in ROUPA:                                # cada peça fica por cima das anteriores
            v = afastar(v, p.f, corpo, bf["body"], 0.03)
            for b in baixo:
                v = afastar(v, p.f, b[1], b[0].f, 0.05)
                b[2].update(coberto(b[1], b[0].f, v, p.f))
            esconde |= {i for i in coberto(corpo, bf["body"], v, p.f, 0.7) if pw[i].get("neck_01", 0) + pw[i].get("Head", 0) < 0.15}
            baixo.append((p, v, so))
        pecas.append((nome, p, rosto, v, so))
        esconde |= {i for i in p.apaga if pw[i].get("neck_01", 0) + pw[i].get("Head", 0) < 0.4}
    if "base" not in ficha:
        tot = malha("pele", corpo, bt, bf["body"], pw, exp, esconde)
    for nome, p, rosto, v, so in pecas:
        mor = {k: p.vestir(v) for k, v in exp.items()} if rosto else None
        pesos = p.pesos(pw)
        if nome == "cabelo" and ficha.get("cabelo_rigido", True):
            pesos = [{"Head": 1.0} for _ in pesos]
        tot += malha(nome, v, p.vt, p.f, pesos, mor, so)

    anims = []
    tempos = {}
    for c in ficha.get("clipes", CLIPES):
        ts, qs, alt = an.gesto(c) if c in GESTOS else an.clipe(c)
        k = J["pelvis"][1] / alt
        ti = tempos.setdefault((len(ts), ts[-1]), None) or e.acc(ts, "f", "SCALAR", 5126, lim=True)
        tempos[len(ts), ts[-1]] = ti
        sam, can = [], []
        for n in ordem[1:]:
            if n not in base:
                continue
            p = pai[n]
            vals, ant = [], None
            for f in qs:
                q = qnorm(qmul(qinv(f.get(p, (0, 0, 0, 1)) if p != "root" else (0, 0, 0, 1)), f[n]))
                if ant and sum(a * b for a, b in zip(q, ant)) < 0:
                    q = tuple(-x for x in q)
                vals.append(q)
                ant = q
            sam.append({"input": ti, "output": e.acc(vals, "f", "VEC4", 5126), "interpolation": "LINEAR"})
            can.append({"sampler": len(sam) - 1, "target": {"node": idx[n], "path": "rotation"}})
        px = [esc(f["#pelvis"], k) for f in qs]
        sam.append({"input": ti, "output": e.acc(px, "f", "VEC3", 5126), "interpolation": "LINEAR"})
        can.append({"sampler": len(sam) - 1, "target": {"node": idx["pelvis"], "path": "translation"}})
        anims.append({"name": c.replace("_Loop", "-loop") + ("-loop" if c in GESTOS else ""), "samplers": sam, "channels": can})

    pessoa = len(nos)
    nos.append({"name": "Pessoa", "children": [0, *range(len(ordem), pessoa)]})
    g = {"asset": {"version": "2.0", "generator": "OpenSim pipeline/pessoa.py"}, "scene": 0, "scenes": [{"nodes": [pessoa]}], "nodes": nos, "meshes": malhas,
         "materials": mats, "skins": [{"joints": list(range(len(ordem))), "inverseBindMatrices": pele, "skeleton": 0}], "animations": anims,
         "accessors": e.ac, "bufferViews": e.bv, "buffers": [{"byteLength": len(e.bin)}]}
    j = json.dumps(g, separators=(",", ":")).encode()
    j += b" " * (-len(j) % 4)
    while len(e.bin) % 4:
        e.bin.append(0)
    Path(saida).parent.mkdir(parents=True, exist_ok=True)
    Path(saida).write_bytes(struct.pack("<4sII", b"glTF", 2, 28 + len(j) + len(e.bin)) + struct.pack("<I4s", len(j), b"JSON") + j
                            + struct.pack("<I4s", len(e.bin), b"BIN\0") + bytes(e.bin))
    print(f"{saida}: {tot} vértices, altura {max(p[1] for p in map(m, corpo)):.2f} m, {len(anims)} animações")


if __name__ == "__main__":
    montar(json.loads(Path(sys.argv[1]).read_text(encoding="utf-8")), sys.argv[2])
