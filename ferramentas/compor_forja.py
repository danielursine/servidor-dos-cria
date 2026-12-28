#!/usr/bin/env python3
"""Compõe os sons da forja: camadas que tocam juntas em laço e notas que o jogador toca com o martelo.
Tudo em ré menor pentatônico, 8 batidas a 92 por minuto. Uso: python3 ferramentas/compor_forja.py [--demo saida.wav]"""
import sys, wave
import numpy as np
from scipy.signal import butter, sosfilt

HZ = 32000
BPM = 92.0
BAT = 60.0 / BPM
N = round(8 * BAT * HZ)
SAIDA = "recursos/sons/"
rng = np.random.default_rng(1301)
D = 146.83                                    # ré 3
def st(n): return 2.0 ** (n / 12.0)
def tempo(seg): return np.arange(int(seg * HZ)) / HZ
def filtro(x, tipo, f): return sosfilt(butter(2, f, tipo, fs=HZ, output="sos"), x)
def ruido(n): return rng.uniform(-1, 1, n)

def por(pista, som, batida, vol=1.0):
    """Soma dando a volta: a cauda do fim cai no começo e o laço não estala."""
    i = (int(round(batida * BAT * HZ)) + np.arange(len(som))) % len(pista)
    np.add.at(pista, i, som * vol)

def tambor(f0, f1, seg, estalo=0.2):
    t = tempo(seg)
    f = f1 + (f0 - f1) * np.exp(-t * 28)
    x = np.sin(2 * np.pi * np.cumsum(f) / HZ) * np.exp(-t * 5.5 / seg * 0.6)
    x += filtro(ruido(len(t)), "low", 900) * np.exp(-t * 60) * estalo
    return x * np.minimum(1, t * 900)

def corda(f, seg, brilho=0.5):
    """Corda beliscada (Karplus-Strong): lira de ferreiro."""
    p = int(round(HZ / f)); n = int(seg * HZ)
    b = filtro(ruido(p), "low", 1200 + 5000 * brilho)
    y = np.zeros(n); y[:p] = b - b.mean()
    for i in range(p + 1, n): y[i] += 0.4985 * (y[i - p] + y[i - p - 1])
    return y / max(1e-6, np.abs(y).max()) * np.exp(-tempo(seg) * 1.4)

def coro(notas, seg):
    t = tempo(seg); x = np.zeros(len(t))
    for q in notas:
        for d in (-0.07, 0.0, 0.08):
            f = D * st(q + d) * (1 + 0.003 * np.sin(2 * np.pi * (4.6 + d * 4) * t + q))
            fase = 2 * np.pi * np.cumsum(f) / HZ
            for h in range(1, 9):
                fr = D * st(q) * h
                formante = np.exp(-((fr - 620) / 260) ** 2) + 0.6 * np.exp(-((fr - 1050) / 260) ** 2) + 0.12
                x += np.sin(fase * h) * formante / h
    env = np.minimum(1, t / 0.35) * np.minimum(1, (seg - t) / 0.45)
    return x * env / 9

def sopro(seg, f=520, grave=0.5):
    t = tempo(seg); e = np.sin(np.pi * np.clip(t / seg, 0, 1)) ** 1.4
    x = filtro(ruido(len(t)), "band", [f * 0.5, f * 1.7]) * 2.2
    x += np.sin(2 * np.pi * D / 2 * t) * grave + 0.4 * np.sin(2 * np.pi * D * t) * grave
    return x * e

def ferro_miudo(seg, f, q=0.5):
    t = tempo(seg)
    x = sum(np.sin(2 * np.pi * f * r * t) / (1 + i) for i, r in enumerate((1, 1.51, 2.42, 3.37)))
    return (x * q + filtro(ruido(len(t)), "high", 6000) * (1 - q)) * np.exp(-t * 7 / seg)

def sino(f, seg, parciais, batida=0.35):
    t = tempo(seg)
    x = sum(a * np.sin(2 * np.pi * f * r * t) * np.exp(-t * d) for r, a, d in parciais)
    x += filtro(ruido(len(t)), "high", 2500) * np.exp(-t * 90) * batida
    return x * np.minimum(1, t * 2500) * np.minimum(1, (seg - t) / 0.05)

def gravar(nome, x, pico=0.8):
    x = x - np.mean(x); x = x / np.abs(x).max() * pico
    if nome: 
        with wave.open(SAIDA + nome + ".wav", "wb") as w:
            w.setnchannels(1); w.setsampwidth(2); w.setframerate(HZ); w.writeframes((x * 32000).astype("<i2").tobytes())
    return x

def camadas():
    P = {}
    p = np.zeros(N)
    for b in (0, 2, 4, 6): por(p, tambor(120, 52, 0.42), b, 1.0 if b % 4 == 0 else 0.7)
    for b in (1, 3, 5, 7): por(p, tambor(240, 170, 0.12, 0.6), b, 0.28)
    P["pulso"] = p
    p = np.zeros(N)                            # o fole respira e segura o baixo
    for b, q in ((0, 0), (2, 0), (4, -4), (6, -2)):
        t = tempo(1.7 * BAT); f = D / 2 * st(q)
        x = (np.sin(2 * np.pi * f * t) + 0.45 * np.sin(4 * np.pi * f * t) + 0.2 * np.sin(6 * np.pi * f * t))
        por(p, x * np.minimum(1, t / 0.05) * np.exp(-t * 1.5) * np.minimum(1, (1.7 * BAT - t) / 0.08), b, 0.8)
        por(p, sopro(1.0 * BAT, 420, 0), b, 0.16)
    P["fole"] = p
    p = np.zeros(N)                            # ferramenta batendo na bancada
    for m in range(16): por(p, ferro_miudo(0.09 if m % 4 != 3 else 0.2, 3100), m * 0.5, (0.9, 0.35, 0.6, 0.5)[m % 4])
    for b in (2, 6): por(p, filtro(ruido(int(0.16 * HZ)), "band", [900, 3800]) * np.exp(-tempo(0.16) * 26), b, 1.4)
    P["ferro"] = p
    p = np.zeros(N)                            # lira: responde nas pausas do martelo
    for b, q in ((0, 0), (0.75, 7), (1.5, 12), (3, 10), (3.5, 7), (4, 3), (4.75, 7), (5.5, 10), (7, 12), (7.5, 15)):
        por(p, corda(D * st(q), 1.3), b, 0.8)
    P["lira"] = p
    p = np.zeros(N)
    for b, ac in ((0, (0, 7, 12)), (4, (-4, 3, 12)), (6, (-2, 5, 10))): por(p, coro(ac, (4.3 if b == 0 else 2.35) * BAT), b)
    for m in range(16): por(p, tambor(190, 95, 0.2, 0.4), m * 0.5, (0.34, 0.1, 0.16, 0.22)[m % 4])
    P["coro"] = p
    return P

ESCALA = [0, 3, 5, 7, 10]
# Uma nota por meia batida: é a melodia que o martelo toca quando acerta.
MELODIA = [0, 0, 3, 5, 7, 5, 3, 3, 5, 7, 10, 7, 12, 10, 7, 5]

def notas():
    limpo = [(1, 1.0, 4.5), (2.0, 0.55, 6), (3.01, 0.42, 8), (4.2, 0.25, 11), (5.43, 0.2, 15), (8.9, 0.1, 26)]
    surdo = [(1, 1.0, 9), (2.0, 0.4, 13), (3.01, 0.15, 20), (4.2, 0.06, 28)]
    torto = [(1, 1.0, 13), (1.12, 0.9, 12), (1.78, 0.6, 16), (2.63, 0.5, 20), (3.9, 0.3, 30)]
    R = {"perfeito": sino(D * 4, 1.1, limpo), "bom": sino(D * 4, 0.55, surdo, 0.5), "fora": sino(D * 2.7, 0.4, torto, 0.9)}
    R["malho"] = tambor(170, 58, 0.5, 0.7)
    t = tempo(2.4)
    R["prato"] = (filtro(ruido(len(t)), "high", 3500) * 0.8 + 0.12 * sum(np.sin(2 * np.pi * f * t) for f in (3170, 4210, 5333, 6790))) * np.exp(-t * 1.9) * np.minimum(1, t * 300)
    R["sopro"] = sopro(0.5, 600, 0.35)
    R["sopro_torto"] = filtro(sopro(0.35, 1500, 0.0), "high", 900)
    t = tempo(0.42)
    R["vapor"] = filtro(ruido(len(t)), "high", 1900) * np.exp(-t * 8) * np.minimum(1, t * 60)
    t = tempo(0.9)
    f = 150 + 40 * np.sin(2 * np.pi * 1.4 * t) + 18 * np.sin(2 * np.pi * 11 * t)
    R["gemido"] = filtro(np.sign(np.sin(2 * np.pi * np.cumsum(f) / HZ)) * np.abs(np.sin(2 * np.pi * 19 * t)) ** 3, "band", [260, 1900]) * np.sin(np.pi * t / 0.9)
    return R

if __name__ == "__main__":
    P = {k: gravar("forja_" + k, x, 0.7) for k, x in camadas().items()}
    R = {k: gravar("forja_" + k, x, 0.85) for k, x in notas().items()}
    for k, x in {**P, **R}.items():
        e = np.abs(np.fft.rfft(x * np.hanning(len(x)))); fr = np.fft.rfftfreq(len(x), 1 / HZ)
        print(f"{k:12s} {len(x)/HZ:5.2f}s rms {np.sqrt(np.mean(x**2)):.3f} pico {np.abs(x).max():.2f} freq forte {fr[e.argmax()]:7.1f}  emenda {abs(x[0]-x[-1]):.3f}")
    if "--demo" in sys.argv:
        frases = [[0,1,2,4,5,6], [0,1,2,2.5,4,5,6,6.5], [0,1,1.5,2,3,4,5,5.5,6,6.5]]
        voltas = [(0,1), (0,2), (1,3), (1,4), (2,5), (2,5)]
        y = np.zeros(N * (len(voltas) + 1))
        for v, (fz, q) in enumerate(voltas):
            for k in list(P)[:q]: y[v*N:(v+1)*N] += P[k] * {"pulso": .55, "fole": .5, "ferro": .22, "lira": .34, "coro": .34}[k]
            for b in frases[fz]:
                erro = v == 1 and b == 4
                s = R["fora" if erro else "perfeito"]; tom = 1.0 if erro else st(MELODIA[int(b * 2)])
                s = np.interp(np.arange(0, len(s) - 1, tom), np.arange(len(s)), s)
                i = int((v * 8 + b) * BAT * HZ); y[i:i+len(s)] += s * 0.42
                if b in (0, 4): m = R["malho"]; y[i:i+len(m)] += m * 0.35
        i = N * len(voltas); y[i:i+len(R["prato"])] += R["prato"] * 0.6
        nome = sys.argv[sys.argv.index("--demo") + 1]; SAIDA = ""; gravar(nome.removesuffix(".wav"), np.tanh(y * 0.9), 0.9)
