#!/usr/bin/env python3
"""Compõe e grava a trilha: música nossa, tocada por instrumentos feitos aqui (corda dedilhada, flauta, sino, tambor).
PROVISÓRIA: troque qualquer recursos/sons/musica/NOME.ogg por outra gravação e o jogo usa a nova.
uso: python3 ferramentas/compor_trilha.py [nome ...]"""
import os, subprocess, sys
import numpy as np
from scipy.signal import butter, sosfilt, lfilter, fftconvolve
HZ = 32000
SAI = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "recursos", "sons", "musica")
os.makedirs(SAI, exist_ok=True)
R = np.random.default_rng(7)
def f(n): return 440.0 * 2 ** ((n - 69) / 12)
def filt(x, t, c, o=2): return sosfilt(butter(o, c, t, fs=HZ, output="sos"), x)
def tt(d): return np.arange(int(d * HZ)) / HZ

def corda(n, d, brilho=.5, some=.996):
    p = HZ / f(n); N = int(p); fr = p - N
    x = np.zeros(int(d * HZ)); b = R.uniform(-1, 1, N); b = lfilter([brilho], [1, brilho - 1], b); x[:N] = b[:len(x)] if N > len(x) else b
    a = np.zeros(N + 2); a[0] = 1; a[N] = -some * (1 - .5 * (1 - fr)); a[N + 1] = -some * .5 * (1 - fr)
    y = lfilter([1], a, x); y /= max(abs(y).max(), 1e-6); k = min(len(y), int(.05 * HZ)); y[-k:] *= np.linspace(1, 0, k)
    return y
def flauta(n, d, ar=.05, vib=.005):
    t = tt(d + .12); v = np.minimum(t / .4, 1) * vib * np.sin(2 * np.pi * 5.1 * t); fase = 2 * np.pi * np.cumsum(f(n) * (1 + v)) / HZ
    y = np.sin(fase) + .28 * np.sin(2 * fase) + .10 * np.sin(3 * fase) + .04 * np.sin(4 * fase)
    y += ar * 6 * filt(R.normal(0, 1, len(t)), "bandpass", [f(n) * .9, min(f(n) * 2.2, HZ * .45)])
    return y * np.minimum(t / .06, 1) * np.clip((d + .12 - t) / .12, 0, 1) * .6
def arco(n, d, vib=.006, corte=2400):
    t = tt(d + .2); v = np.minimum(t / .5, 1) * vib * np.sin(2 * np.pi * 5.6 * t); y = 0
    for det in (-.003, .0, .004): p = np.cumsum(f(n) * (1 + v + det)) / HZ; y = y + 2 * (p % 1) - 1
    return filt(y / 3, "lowpass", corte) * np.minimum(t / .12, 1) * np.clip((d + .2 - t) / .2, 0, 1)
def coro(ns, d, corte=1100, sobe=.8):
    t = tt(d + sobe); y = 0
    for n in ns:
        for det in (-.006, -.002, .003, .007): y = y + 2 * ((f(n) * (1 + det) * t + R.random()) % 1) - 1
    y = filt(y / len(ns) / 4, "lowpass", corte); y += .8 * filt(y, "bandpass", [500, 900])
    return y * np.minimum(t / sobe, 1) * np.clip((d + sobe - t) / sobe, 0, 1)
def baixo(n, d):
    t = tt(d); return (np.sin(2 * np.pi * f(n) * t) + .35 * np.sin(4 * np.pi * f(n) * t)) * np.exp(-t * 2.2) * np.minimum(t / .008, 1) * np.clip((d - t) / .05, 0, 1)
def sino(n, d, razao=3.5, ind=2.0):
    t = tt(d); return np.sin(2 * np.pi * f(n) * t + ind * np.exp(-t * 3) * np.sin(2 * np.pi * f(n) * razao * t)) * np.exp(-t * 2.4) * np.clip((d - t) / .05, 0, 1)
def chapa(n, d):
    t = tt(d); return sum(a * np.sin(2 * np.pi * f(n) * r * t) * np.exp(-t * k) for r, a, k in ((1, 1, 1.4), (2.76, .5, 2.2), (5.40, .3, 3.4), (8.93, .15, 5))) * np.clip((d - t) / .05, 0, 1) * .6
def caixinha(n, d):
    t = tt(d); return (np.sin(2 * np.pi * f(n) * t) + .3 * np.sin(2 * np.pi * f(n) * 4 * t) * np.exp(-t * 9)) * np.exp(-t * 3) * np.clip((d - t) / .05, 0, 1)
def madeira(n, d, ondula=0):
    t = tt(d); fase = 2 * np.pi * f(n) * t + ondula * np.sin(2 * np.pi * 4 * t); return (np.sin(fase) + .35 * np.sin(3.9 * fase) * np.exp(-t * 14)) * np.exp(-t * 6) * np.clip((d - t) / .03, 0, 1)
def tambor(fr=70, d=.45, est=.25):
    t = tt(d); return np.sin(2 * np.pi * (fr * t + fr * .06 * (1 - np.exp(-t * 26)))) * np.exp(-t * 9) + est * filt(R.normal(0, 1, len(t)), "lowpass", 1800) * np.exp(-t * 42)
def chiado(d=.08, c=6000): t = tt(d); return filt(R.normal(0, 1, len(t)), "highpass", c) * np.exp(-t * 45)

class Peca:
    def __init__(s, bpm, batidas, sala=1.6, molhado=.28): s.b = 60 / bpm; s.n = int(batidas * s.b * HZ); s.x = np.zeros(s.n + 6 * HZ); s.sala, s.m = sala, molhado; s.seco = np.zeros_like(s.x)
    def por(s, y, em, v=1.0, seco=False):
        i = int((em * s.b + R.uniform(0, .006)) * HZ); y = y[:len(s.x) - i]; (s.seco if seco else s.x)[i:i + len(y)] += y * v
    def frase(s, inst, notas, em, v, oit=0, folga=1.0, **k):
        """notas: [(nota ou None, batidas), ...]"""
        for n, d in notas:
            if n is not None: s.por(inst(n + oit, max(d * folga * s.b, .08), **k), em, v * R.uniform(.88, 1.0))
            em += d
        return em
    def gravar(s, nome, nivel=.13):
        t = tt(s.sala * 1.8); ir = R.normal(0, 1, len(t)) * np.exp(-t * 6.9 / s.sala); ir = filt(ir, "lowpass", 4200); ir /= np.sqrt((ir ** 2).sum())
        y = s.x * (1 - s.m) + fftconvolve(s.x, ir)[:len(s.x)] * s.m * 1.6 + s.seco
        # A cauda volta para o começo: o laço emenda sozinho.
        z = y[:s.n].copy(); r = y[s.n:]
        while len(r): k = min(len(r), s.n); z[:k] += r[:k]; r = r[k:]
        z = filt(z, "highpass", 35); z *= nivel / np.sqrt((z ** 2).mean()); z = np.tanh(z * 1.2) / 1.2; z = np.clip(z, -.93, .93)
        p = f"{SAI}/{nome}.ogg"
        subprocess.run(["ffmpeg", "-y", "-v", "error", "-f", "f32le", "-ar", str(HZ), "-ac", "1", "-i", "-", "-map_metadata", "-1", "-c:a", "libvorbis", "-q:a", "2", p], input=z.astype(np.float32).tobytes(), check=True)
        print("%-16s %5.1fs %4d KB pico %.2f" % (nome, s.n / HZ, os.path.getsize(p) // 1024, abs(z).max()))

def arpejo(p, inst, acordes, comp, passos, v, **k):
    for i, a in enumerate(acordes):
        for j, q in enumerate(passos): p.por(inst(a[q % len(a)] + 12 * (q // len(a)), p.b * 1.8, **k), i * comp + j * comp / len(passos), v * (1.15 if j == 0 else .85))

def gaia():        # ré mixolídio, 3/4, manhã de estrada
    p = Peca(96, 96, 1.8); A = [[50, 57, 62, 66], [48, 55, 60, 64], [43, 55, 59, 62], [50, 57, 62, 66]] * 2 + [[47, 54, 59, 62], [43, 55, 59, 62], [45, 52, 57, 61], [45, 52, 57, 60]] * 2 + [[50, 57, 62, 66], [48, 55, 60, 64], [43, 55, 59, 62], [45, 52, 57, 60]] * 2 + [[43, 55, 59, 62], [50, 57, 62, 66], [48, 55, 60, 64], [50, 57, 62, 66]] * 2
    arpejo(p, corda, A, 3, [0, 1, 2, 3, 2, 1], .34)
    for i, a in enumerate(A): p.por(baixo(a[0] - 12, 2.6 * p.b), i * 3, .35)
    T = [(74, 2), (76, 1), (78, 1.5), (76, .5), (74, 1), (71, 2), (69, 1), (74, 3)]; Q = [(74, 1), (78, 1), (81, 1), (79, 2), (76, 1), (78, 1.5), (76, .5), (74, 1), (74, 3)]
    p.frase(flauta, T + Q, 12, .30); p.frase(flauta, [(78, 2), (76, 1), (74, 2), (71, 1), (73, 2), (76, 1), (76, 3)], 36, .27); p.frase(flauta, Q, 60, .30); p.frase(arco, [(62, 6), (64, 6), (66, 6), (62, 6)], 72, .10); p.frase(flauta, T, 72, .28); p.gravar("gaia_dia")
def vila():        # sol maior, jiga leve
    p = Peca(112, 72, 1.0, .2); A = [[43, 55, 59, 62], [48, 55, 60, 64], [50, 57, 62, 66], [43, 55, 59, 62]] * 4 + [[40, 52, 55, 59], [48, 55, 60, 64], [50, 57, 62, 66], [43, 55, 59, 62]] * 2
    for i, a in enumerate(A):
        for j, q in enumerate([0, 2, 3, 1, 2, 3]): p.por(corda(a[q], .6, .7), i * 3 + j * .5, .30 if j % 3 else .42)
        for j in (0, 1.5): p.por(tambor(95, .25, .4), i * 3 + j, .20, True)
        for j in range(6): p.por(chiado(.05), i * 3 + j * .5, .05 if j % 3 else .10, True)
    V = [(71, .5), (74, .5), (79, .5), (78, .5), (76, .5), (74, .5), (76, 1), (72, .5), (76, 1.5), (74, .5), (69, .5), (74, .5), (78, 1), (76, .5), (74, 1.5), (71, 1.5)]
    W = [(79, 1), (78, .5), (79, 1.5), (76, 1), (74, .5), (72, 1.5), (74, .5), (76, .5), (78, .5), (81, 1), (78, .5), (79, 3)]
    p.frase(flauta, V + W, 0, .26); p.frase(corda, V + W, 24, .34, 0, 1.3, brilho=.8); p.frase(flauta, [(76, 3), (76, 1.5), (72, 1.5), (78, 3), (79, 3)], 48, .24); p.frase(flauta, W, 60, .26); p.gravar("vila")
def taverna():     # lá dórico, roda de copo na mesa
    p = Peca(126, 64, .7, .16); A = [[45, 52, 57, 60], [43, 50, 55, 59], [50, 54, 57, 62], [45, 52, 57, 60]] * 4
    for i, a in enumerate(A):
        for j in range(4):
            p.por(tambor(78, .3, .3), i * 4 + j, .42 if j in (0, 2) else .16, True)
            for n in a[1:]: p.por(corda(n, .35, .8), i * 4 + j + .5, .15)
        p.por(baixo(a[0] - 12, .7), i * 4, .5); p.por(baixo(a[1] - 12, .6), i * 4 + 2, .42); p.por(tambor(140, .15, .8), i * 4 + 3.5, .14, True)
    M = [(69, .5), (72, .5), (76, 1), (74, .5), (72, .5), (74, 1), (71, .5), (74, .5), (79, 1), (78, .5), (74, .5), (71, 1), (74, .5), (78, .5), (81, 1), (79, .5), (78, .5), (76, 1), (76, .5), (74, .5), (72, .5), (71, .5), (69, 2)]
    p.frase(corda, M, 0, .42, 0, 1.4, brilho=.9); p.frase(flauta, M, 16, .24); p.frase(corda, M, 32, .40, -12, 1.4, brilho=.9); p.frase(flauta, M, 48, .24); p.frase(corda, M, 48, .30, 0, 1.3, brilho=.9); p.gravar("taverna")
def mercurio():    # cinco tempos, metal que não afina com o mundo
    p = Peca(76, 60, 3.2, .42); L = [62, 64, 66, 68, 69, 71, 73]
    for i in range(12):
        p.por(coro([38, 45] if i % 4 < 2 else [40, 46], 5 * p.b, 520), i * 5, .34)
        for j, q in enumerate([0, 3, 1, 4, 2]): p.por(chapa(L[(q + i) % 7] + (12 if j == 3 else 0), 2.6), i * 5 + j, .15)
        for j in (0, 1.5, 3, 4.5): p.por(chiado(.05, 7500), i * 5 + j, .10)
        if i % 2: p.por(chapa(38, 4), i * 5, .22)
    p.frase(sino, [(74, 3), (80, 2), (78, 4), (73, 1), (76, 5)], 15, .13, razao=1.41); p.frase(sino, [(81, 3), (78, 2), (80, 5), (74, 5)], 40, .12, razao=1.41); p.gravar("mercurio", .11)
def venus():       # fá# menor harmônica, valsa: bonito com uma nota errada
    p = Peca(84, 72, 2.4, .34); A = [[42, 54, 57, 61], [47, 54, 59, 62], [49, 53, 56, 61], [42, 54, 57, 61], [50, 54, 57, 62], [47, 54, 59, 62], [49, 53, 59, 62], [42, 54, 57, 61]] * 3
    arpejo(p, corda, A, 3, [0, 2, 3, 5, 3, 2], .28, brilho=.35)
    for i, a in enumerate(A): p.por(tambor(48, .4, .05), i * 3, .30); p.por(tambor(46, .4, .05), i * 3 + .45, .20)
    T = [(73, 2), (78, 1), (80, 1), (81, 1), (78, 1), (77, 2), (80, 1), (78, 3)]; Q = [(81, 2), (80, 1), (78, 1.5), (74, .5), (71, 1), (74, 1), (73, 1), (71, 1), (69, 3)]
    p.frase(arco, T + Q, 0, .17); p.frase(caixinha, T, 24, .22, 12); p.frase(flauta, Q, 36, .22); p.frase(arco, T + Q, 48, .17); p.frase(caixinha, [(None, 1), (93, .5), (90, .5), (85, 1)] * 4, 48, .08); p.gravar("venus")
def noite():       # ré menor, caixinha de música
    p = Peca(60, 48, 3.4, .45); A = [[50, 53, 57], [46, 53, 58], [48, 52, 55], [45, 52, 57]] * 3
    for i, a in enumerate(A): p.por(coro(a, 4 * p.b, 620, 1.4), i * 4, .24)
    p.frase(caixinha, [(81, 2), (77, 1), (76, 1), (74, 3), (None, 1), (76, 2), (72, 1), (79, 1), (76, 4)], 0, .22); p.frase(caixinha, [(81, 1), (84, 1), (82, 2), (77, 3), (None, 1), (79, 1.5), (77, .5), (76, 2), (73, 4)], 16, .22); p.frase(flauta, [(69, 4), (70, 3), (69, 1), (67, 4), (69, 4)], 32, .13); p.frase(caixinha, [(None, 2), (86, 2), (None, 2), (89, 2)] * 2, 32, .10); p.gravar("noite", .085)
def boss():        # mi frígio, perseguição
    p = Peca(148, 64, 1.0, .2); B = [40, 40, 41, 40, 40, 43, 41, 40]
    for i in range(16):
        s = 0 if i % 8 < 4 else 5 if i % 8 < 6 else 1
        for j in range(8): p.por(arco(B[j] + s, .16, 0, 1500), i * 4 + j * .5, .40)
        for j in (0, 1.5, 2, 3): p.por(tambor(62, .4, .3), i * 4 + j, .75, True)
        for j in (1, 3): p.por(tambor(170, .2, 1.4), i * 4 + j, .30, True)
        for j in range(8): p.por(chiado(.05, 7000), i * 4 + j * .5, .10, True)
        if i % 2 == 0: p.por(coro([52 + s, 59 + s, 64 + s], 3 * p.b, 1500, .15), i * 4, .36)
    M = [(76, 1.5), (77, .5), (76, 1), (74, 1), (72, 2), (71, 2), (76, 1), (79, 1), (77, 1), (76, 1), (74, 1), (72, 1), (71, 2)]
    p.frase(arco, M, 16, .24, 0, .95, corte=3600); p.frase(arco, M, 48, .24, 0, .95, corte=3600); p.frase(arco, M, 48, .16, -12, .95); p.gravar("boss", .16)
def romantico():   # dó# menor harmônica, valsa de duelo: corda dedilhada, violino e tambor de coração
    p = Peca(168, 144, 1.5, .26); A = [[37, 52, 56, 61], [42, 54, 57, 61], [44, 51, 56, 60], [37, 52, 56, 61], [45, 52, 57, 61], [42, 54, 57, 61], [44, 51, 54, 60], [37, 52, 56, 61]] * 6
    for i, a in enumerate(A):
        p.por(baixo(a[0], .5), i * 3, .55); p.por(tambor(58, .35, .15), i * 3, .55, True)
        for j in (1, 2):
            for n in a[1:]: p.por(corda(n, .3, .8), i * 3 + j, .20)
            p.por(tambor(150, .15, .9), i * 3 + j, .10 if i < 16 else .20, True)
        if i >= 32: [p.por(corda(a[1 + j % 3] + 12, .4, .7), i * 3 + j * .5, .18) for j in range(6)]
    T = [(68, 2), (73, 1), (76, 2), (75, 1), (73, 1), (75, 1), (76, 1), (72, 3), (76, 2), (73, 1), (81, 2), (80, 1), (78, 1), (76, 1), (75, 1), (73, 3)]
    Q = [(80, 1), (76, 1), (73, 1), (81, 2), (78, 1), (80, 1), (75, 1), (72, 1), (73, 3), (85, 2), (81, 1), (80, 2), (78, 1), (75, 1), (78, 1), (72, 1), (73, 3)]
    p.frase(arco, T, 0, .24, 0, .95, corte=3200); p.frase(arco, Q, 24, .24, 0, .95, corte=3400); p.frase(flauta, T, 48, .22, 12); p.frase(arco, T, 72, .22, 0, .95); p.frase(arco, Q, 96, .26, 0, .95, corte=3800); p.frase(arco, Q, 120, .26, 0, .95, corte=3800); p.frase(arco, Q, 120, .14, -12, .95); p.gravar("boss_romantico", .15)
def cogumelos():   # tons inteiros, tudo escorrega
    p = Peca(82, 64, 2.8, .4); L = [60, 62, 64, 66, 68, 70]
    for i in range(16):
        for j, q in enumerate([0, 2, 4, 1, 3, 5, 2, 0]):
            if (i * 3 + j) % 5: p.por(madeira(L[(q + i // 4) % 6], .8, 1.2), i * 4 + j * .5 + (.12 if j % 2 else 0), .30)
        if i % 2 == 0: y = coro([48 + (i // 4) % 2 * 2, 54, 58], 7 * p.b, 760, 1.6); p.por(y * (1 + .35 * np.sin(2 * np.pi * .7 * tt(len(y) / HZ)[:len(y)])), i * 4, .24)
        p.por(baixo(36 + (i // 4) % 2 * 2, 1.2), i * 4, .42); p.por(tambor(66, .35, .1), i * 4 + 2.5, .30)
    p.frase(flauta, [(76, 3), (74, 1), (80, 2), (78, 2), (72, 4), (None, 4)], 16, .20, vib=.022); p.frase(flauta, [(82, 2), (80, 2), (76, 3), (78, 1), (74, 6), (None, 2)], 40, .20, vib=.025); p.gravar("cogumelos", .11)

T = {"gaia_dia": gaia, "vila": vila, "taverna": taverna, "mercurio": mercurio, "venus": venus, "noite": noite, "boss": boss, "boss_romantico": romantico, "cogumelos": cogumelos}
for k in sys.argv[1:] or T: T[k]()
