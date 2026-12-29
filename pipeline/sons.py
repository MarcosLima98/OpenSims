"""Gera a música e os sons do jogo. Tudo é composto aqui, sem gravações de terceiros."""
import math
import random
import struct
import wave
from pathlib import Path

F = 22050
D = Path(__file__).resolve().parent.parent / "jogo" / "arte" / "sons"
R = random.Random(5)


def gravar(nome, s, pico=0.8, volta=0.0):
    if volta:                                            # emenda o fim no começo para repetir sem estalo
        n = int(volta * F)
        cauda, s = s[-n:], s[:-n]
        for i in range(n):
            s[i] = s[i] * (i / n) + cauda[i] * (1 - i / n)
    m = max(map(abs, s)) or 1
    D.mkdir(parents=True, exist_ok=True)
    with wave.open(str(D / (nome + ".wav")), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(F)
        w.writeframes(struct.pack(f"<{len(s)}h", *(int(x / m * pico * 32767) for x in s)))


def hz(n): return 440 * 2 ** ((n - 69) / 12)


def corda(f, dur, brilho=0.5):
    """Corda dedilhada (Karplus-Strong)."""
    n = max(2, int(F / f))
    b = [R.uniform(-1, 1) for _ in range(n)]
    for _ in range(3 if brilho < 0.5 else 1):
        b = [(b[i] + b[i - 1]) / 2 for i in range(n)]
    r, i = [], 0
    for _ in range(int(dur * F)):
        x = b[i]
        r.append(x)
        b[i] = (x + b[(i + 1) % n]) * 0.4985
        i = (i + 1) % n
    q = len(r) // 6
    for k in range(q):
        r[-k - 1] *= k / q
    return r


def soma(s, o, t, v):
    k = int(t * F)
    for i, x in enumerate(o):
        if k + i < len(s):
            s[k + i] += x * v


def musica():
    passo, comp = 0.215, 16
    ac = [(38, 57, 61, 66, 69), (43, 59, 62, 66, 71), (40, 55, 59, 62, 67), (45, 55, 61, 64, 69), (47, 57, 62, 66, 69), (40, 55, 59, 64, 67), (43, 57, 59, 62, 66), (45, 55, 59, 64, 67)]
    esc = [66, 69, 71, 73, 74, 76, 78, 81]
    total = len(ac) * 2 * comp * passo + 3
    s = [0.0] * int(total * F)
    g = 3
    for c in range(len(ac) * 2):
        a, t0 = ac[c % 8], c * comp * passo
        for k in (0, 7, 8, 15):
            soma(s, corda(hz(a[0] + (7 if k in (7, 15) else 0)), 1.3, 0.2), t0 + k * passo, 0.55)
        for k in (0, 3, 6, 10, 13):                      # batida do acompanhamento
            for q, n in enumerate(a[1:]):
                soma(s, corda(hz(n), 0.8), t0 + k * passo + q * 0.008, 0.16 + 0.05 * (k == 0))
        if c % 8 != 7:
            k = R.choice((0, 2, 3))
            while k < comp - 1:                          # melodia passeando pela escala
                g = max(0, min(7, g + R.choice((-2, -1, -1, 1, 1, 2))))
                d = R.choice((1, 2, 2, 3, 4))
                soma(s, corda(hz(esc[g]), 1.5, 0.8), t0 + k * passo + R.uniform(0, 0.012), 0.34)
                k += d
    gravar("musica", s, 0.62, 2.5)


def env(t, a, d): return min(1, t / a) * math.exp(-t / d)
def som(dur, f): return [f(i / F) for i in range(int(dur * F))]


def efeitos():
    gravar("clique", som(0.12, lambda t: math.sin(2 * math.pi * 880 * t) * env(t, 0.002, 0.02) + 0.5 * math.sin(2 * math.pi * 1320 * t) * env(t, 0.002, 0.03)), 0.35)
    gravar("por", som(0.3, lambda t: math.sin(2 * math.pi * (150 - 160 * t) * t) * env(t, 0.003, 0.06) + 0.2 * R.uniform(-1, 1) * env(t, 0.001, 0.015)), 0.6)
    gravar("nao", som(0.25, lambda t: math.sin(2 * math.pi * 185 * t) * env(t, 0.004, 0.08)), 0.4)
    s = [0.0] * int(1.6 * F)
    for i, n in enumerate((74, 78, 81, 86)):
        soma(s, corda(hz(n), 1.2, 0.8), i * 0.09, 0.6)
    gravar("festa", s, 0.6)
    s = [0.0] * int(0.8 * F)
    soma(s, corda(hz(76), 0.7, 0.8), 0, 0.6)
    soma(s, corda(hz(81), 0.7, 0.8), 0.08, 0.5)
    gravar("aviso", s, 0.4)
    gravar("buzina", som(0.5, lambda t: (math.tanh(3 * math.sin(2 * math.pi * 392 * t)) + math.tanh(3 * math.sin(2 * math.pi * 494 * t))) * min(1, t * 60) * min(1, (0.5 - t) * 25)), 0.4)
    gravar("batida", som(0.5, lambda t: R.uniform(-1, 1) * env(t, 0.001, 0.05) + math.sin(2 * math.pi * 62 * t) * env(t, 0.002, 0.1)), 0.7)
    fase, r, x = 0.0, [], 0.0
    for i in range(int(1.4 * F)):
        t = i / F
        fase += 2 * math.pi * (46 + 1.2 * math.sin(2 * math.pi * 5 * t)) / F
        b = math.sin(fase) + 0.6 * math.sin(2 * fase + 0.4) + 0.45 * math.sin(3 * fase) + 0.25 * math.sin(5 * fase) + 0.25 * R.uniform(-1, 1)
        x += (b - x) * 0.18
        r.append(x)
    gravar("motor", r, 0.6, 0.35)
    for k in range(3):
        x, r = 0.0, []
        for i in range(int(0.16 * F)):
            t = i / F
            x += (R.uniform(-1, 1) - x) * (0.12 + 0.05 * k)
            r.append(x * env(t, 0.004, 0.028) + 0.25 * math.sin(2 * math.pi * (95 + 12 * k) * t) * env(t, 0.003, 0.03))
        gravar(f"passo{k}", r, 0.4)
    s, x = [0.0] * int(24 * F), 0.0
    for i in range(len(s)):                              # brisa
        x += (R.uniform(-1, 1) - x) * 0.02
        s[i] = x * 0.35 * (0.7 + 0.3 * math.sin(2 * math.pi * i / F / 9))
    v = list(s)
    for _ in range(26):                                  # passarinhos
        t0, b, n = R.uniform(0, 21), R.uniform(2300, 4200), R.randint(2, 6)
        a = R.uniform(0.05, 0.2)
        for q in range(n):
            u = R.uniform(-500, 700)
            soma(v, som(0.09, lambda t: math.sin(2 * math.pi * (b + u * t / 0.09) * t + 3 * math.sin(2 * math.pi * 38 * t)) * math.sin(math.pi * t / 0.09)), t0 + q * 0.13, a)
    gravar("dia", v, 0.35, 1.5)
    v = list(s)
    for i in range(len(v)):                              # grilos
        t = i / F
        v[i] += 0.1 * math.sin(2 * math.pi * 4300 * t) * max(0, math.sin(2 * math.pi * 17 * t)) * (1 if (t * 1.3) % 1 < 0.55 else 0) + 0.06 * math.sin(2 * math.pi * 3700 * t) * max(0, math.sin(2 * math.pi * 21 * t)) * (1 if (t * 0.9 + 0.4) % 1 < 0.4 else 0)
    gravar("noite", v, 0.3, 1.5)


musica()
efeitos()
