#!/usr/bin/env python3
"""A trilha do jogo: música nossa, tocada por instrumentos GRAVADOS em domínio público (CC0):
VCSL (github.com/sgossner/VCSL) e VSCO 2 CE (github.com/sgossner/VSCO-2-CE).
As gravações ficam fora do jogo; só a música pronta entra. Para trocar uma, troque recursos/sons/musica/NOME.ogg.
uso: python3 ferramentas/compor_amostras.py PASTA_COM_VCSL_E_VSCO [nome ...]"""
import glob, os, re, subprocess, sys, warnings
warnings.filterwarnings("ignore")
import numpy as np
from scipy.io import wavfile
from scipy.signal import butter, sosfilt, fftconvolve
HZ = 32000
RAIZ = sys.argv[1]; SAI = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "recursos", "sons", "musica")
R = np.random.default_rng(11)
NOTAS = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}
def midi(s): m = re.fullmatch(r"([A-G])([#b]?)(-?\d)", s); return 12 * (int(m[3]) + 1) + NOTAS[m[1]] + {"#": 1, "b": -1, "": 0}[m[2]]
def hz(n): return 440.0 * 2 ** ((n - 69) / 12)
def filt(x, t, c, o=2): return sosfilt(butter(o, c, t, fs=HZ, output="sos"), x)

def ler(c):
    h, x = wavfile.read(c); k = np.iinfo(x.dtype).max if x.dtype.kind == "i" else 1.0; x = x.astype(np.float64) / k
    if x.ndim > 1: x = x.mean(1)
    if h != HZ:
        x = sosfilt(butter(6, min(HZ * .45, h * .45), "lowpass", fs=h, output="sos"), x) if h > HZ else x
        x = np.interp(np.arange(int(len(x) * HZ / h)) * h / HZ, np.arange(len(x)), x)
    a = np.abs(x); i = int(np.argmax(a > a.max() * .04)); return x[max(0, i - int(.004 * HZ)):]
def altura(x):
    """Altura medida por autocorrelação, em nota midi quebrada."""
    s = x[int(.12 * HZ):int(.12 * HZ) + 16384]; s = s - s.mean()
    if len(s) < 6000: return None
    F = np.fft.rfft(s, 2 * len(s)); r = np.fft.irfft(np.abs(F) ** 2)[:len(s)]; r = r / (r[0] + 1e-12) * len(s) / (len(s) - np.arange(len(s)) * .9)
    a, b = int(HZ / 2200), int(HZ / 32); q = r[a:b]; m = q.max(); k = next((i for i in range(1, len(q) - 1) if q[i] > .86 * m and q[i] >= q[i - 1] and q[i] >= q[i + 1]), None)
    if k is None: return None
    k += a
    d = .5 * (r[k - 1] - r[k + 1]) / (r[k - 1] - 2 * r[k] + r[k + 1] + 1e-12); return 69 + 12 * np.log2(HZ / (k + d) / 440)

class Banco:
    """Um instrumento gravado: escolhe a amostra mais próxima, afina e solta a nota com cauda."""
    def __init__(s, pasta, re_nota, solta=.35, medir=True, dentro="", ganho=1.0, fixa=None):
        s.a, s.solta, s.g = {}, solta, ganho; dif = []
        for c in sorted(glob.glob(os.path.join(glob.escape(os.path.join(RAIZ, pasta)), "*.wav"))):
            m = re.search(re_nota, os.path.basename(c))
            if not m or dentro not in c: continue
            n = midi(m[1])
            if n in s.a: continue
            x = ler(c); h = altura(x) if medir else None; s.a[n] = [x, h]
            if h is not None: dif.append(h - n)
        s.oit = 12 * round(np.median(dif) / 12) if dif else fixa or 0      # cada biblioteca conta a oitava de um jeito
        for n in s.a:
            x, h = s.a[n]; v = n + s.oit; s.a[n] = [x / (np.sqrt((x[:HZ] ** 2).mean()) + 1e-9) * .1, h if h is not None and abs(h - v) < .7 else v]
        s.real = {v[1]: v[0] for v in s.a.values()}
        print("  %-34s %2d notas, oitava %+d, de %.0f a %.0f" % (pasta[-34:], len(s.a), s.oit // 12, min(s.real), max(s.real)))
    def __call__(s, n, d):
        k = min(s.real, key=lambda q: abs(q - n)); x = s.real[k]; p = 2 ** ((n - k) / 12); t = min(int((d + s.solta) * HZ), int((len(x) - 2) / p))
        y = np.interp(np.arange(t) * p, np.arange(len(x)), x); q = min(t, int(s.solta * HZ)); y[-q:] *= np.cos(np.linspace(0, np.pi / 2, q)) ** 2
        return y * s.g
class Batida:
    def __init__(s, pasta, dentro): s.x = [ler(c) for c in sorted(glob.glob(os.path.join(glob.escape(os.path.join(RAIZ, pasta)), "*%s*.wav" % dentro)))]; s.x = [x / np.abs(x).max() * .5 for x in s.x]; s.i = 0
    def __call__(s, *_): s.i += 1; return s.x[s.i % len(s.x)].copy()

VC, VS = "VCSL/", "VSCO-2-CE/Strings/"; N = r"_([A-G]#?-?\d)[_.]"
CAT = {
    "harpa": lambda: Banco(VC + "Chordophones/Composite Chordophones/Folk Harp", N, 1.2),
    "alaude": lambda: Banco(VC + "Chordophones/Composite Chordophones/Strumstick/Finger", N, .5),
    "salterio": lambda: Banco(VC + "Chordophones/Zithers/Psaltery, Bowed and Plucked/Pluck", N, 1.0),
    "piano": lambda: Banco(VC + "Chordophones/Zithers/Upright Piano, Knight/Sustains", N, .7),
    "sininho": lambda: Banco(VC + "Idiophones/Struck Idiophones/Glockenspiel", N, 1.2, False, fixa=12),     # escrito uma oitava abaixo do que soa
    "ocarina": lambda: Banco(VC + "Aerophones/Edge-blown Aerophones/Ocarina, Typical/Sustains/SusVib", N, .18),
    "flauta": lambda: Banco(VC + "Aerophones/Edge-blown Aerophones/Baroque Alto Recorder/SusVib", N, .18),
    "kalimba": lambda: Banco(VC + "Idiophones/Plucked Idiophones/Kalimba, Tanzania", N, .8),
    "chimes": lambda: Banco(VC + "Idiophones/Struck Idiophones/Hand Chimes", N, 1.5),
    "sino": lambda: Banco(VC + "Idiophones/Struck Idiophones/Tubular Bells 1", N, 2.5, False, "_p"),
    "violino": lambda: Banco(VS + "Solo Violin/Arco Vib", r"_([A-G]#?\d)_p", .25),
    "violinos": lambda: Banco(VS + "Violin Section/susVib", N, .5),
    "cello": lambda: Banco(VS + "Cello Section/susvib", N, .6),
    "cello_seco": lambda: Banco(VS + "Cello Section/spic", N, .12),
    "pizz": lambda: Banco(VS + "Cello Section/pizzT", N, .3),
    "tambor": lambda: Batida(VC + "Membranophones/Struck Membranophones/Frame Drum", "HDrumL_Hit_v2"),
    "tamborim": lambda: Batida(VC + "Membranophones/Struck Membranophones/Frame Drum", "HDrumS_HitMuted_v2"),
}
_b = {}
def I(nome):
    if nome not in _b: _b[nome] = CAT[nome]()
    return _b[nome]
def le(t):
    """'A4:2 F4:1 -:1' vira [(69,2),(65,1),(None,1)]; a barra | é só para ler melhor."""
    return [(None if q.split(":")[0] == "-" else midi(q.split(":")[0]), float(q.split(":")[1])) for q in t.replace("|", " ").split()]
def ac(t): return [[midi(n) for n in a.split()] for a in t.split("/")]
def veu(ns, d, corte=620, sobe=1.6):
    """O teclado de masmorra: onda dente de serra bem filtrada, só para encher o fundo."""
    t = np.arange(int((d + sobe) * HZ)) / HZ; y = 0
    for n in ns:
        for det in (-.005, .0, .006): y = y + 2 * ((hz(n) * (1 + det) * t + R.random()) % 1) - 1
    y = filt(y / len(ns) / 3, "lowpass", corte); return y * np.minimum(t / sobe, 1) * np.clip((d + sobe - t) / sobe, 0, 1) * .4

class Peca:
    def __init__(s, bpm, batidas, frase=24, respira=.32, sala=2.4, molhado=.3):
        s.b, s.t, s.fr, s.re = 60 / bpm, batidas, frase, respira; s.n = int(batidas * s.b * HZ); s.x = np.zeros((2, s.n + 9 * HZ)); s.sala, s.m = sala, molhado
    def seg(s, b): return (b - s.re * np.sin(2 * np.pi * b / s.fr)) * s.b        # a frase corre no meio e segura no fim
    def por(s, y, em, v=1.0, lado=0.0, solto=.010):
        i = max(0, int((s.seg(em) + R.uniform(-solto, solto) + .012) * HZ)); y = y[:s.x.shape[1] - i] * v; a = (lado + 1) * np.pi / 4
        s.x[0, i:i + len(y)] += y * np.cos(a) * 1.41; s.x[1, i:i + len(y)] += y * np.sin(a) * 1.41
    def frase(s, inst, notas, em, v, oit=0, lado=0.0, liga=1.0, desafina=0.0):
        if isinstance(notas, str): notas = le(notas)
        ini, tot = em, sum(d for _, d in notas)
        for n, d in notas:
            if n is not None: s.por(I(inst)(n + oit + R.normal(0, desafina) if desafina else n + oit, d * liga * s.b), em, v * (.80 + .28 * np.sin(np.pi * min((em - ini) / tot * 1.15, 1))) * R.uniform(.92, 1.05), lado)
            em += d
        return em
    def dedilha(s, inst, acordes, em, comp, passos, v, lado=0.0, cauda=1.6, falha=0.0, oit=0):
        """passos: lista de (batida, índice no acorde)."""
        for i, a in enumerate(acordes):
            for b, q in passos:
                if falha and R.random() < falha: continue
                s.por(I(inst)(a[q % len(a)] + 12 * (q // len(a)) + oit, cauda * s.b), em + i * comp + b, v * (1.12 if b == 0 else R.uniform(.72, .92)), lado)
    def fundo(s, acordes, em, comp, v, corte=560):
        for i, a in enumerate(acordes): s.por(veu(a, comp * s.b, corte), em + i * comp, v, -.25 + .5 * (i % 2))
    def gravar(s, nome, nivel=.10):
        t = np.arange(int(s.sala * 1.5 * HZ)) / HZ; z = np.zeros((2, s.n))
        for c in (0, 1):
            ir = R.normal(0, 1, len(t)) * np.exp(-t * 6.9 / s.sala); ir = filt(filt(ir, "lowpass", 3600), "highpass", 180); ir /= np.sqrt((ir ** 2).sum())
            y = s.x[c] * (1 - s.m * .5) + fftconvolve(s.x[c], ir)[:s.x.shape[1]] * s.m * 1.3; z[c] = y[:s.n]; r = y[s.n:]
            while len(r): k = min(len(r), s.n); z[c, :k] += r[:k]; r = r[k:]          # a cauda volta ao começo: o laço emenda
            z[c] = filt(z[c], "highpass", 32)
        z *= nivel / np.sqrt((z ** 2).mean()) * 1.2; lim = .5; m = np.abs(z); z = np.where(m > lim, np.sign(z) * (lim + (.86 - lim) * np.tanh((m - lim) / (.86 - lim))), z)
        p = f"{SAI}/{nome}.ogg"
        subprocess.run(["ffmpeg", "-y", "-v", "error", "-f", "f32le", "-ar", str(HZ), "-ac", "2", "-i", "-", "-map_metadata", "-1", "-c:a", "libvorbis", "-q:a", "2", p], input=z.T.astype(np.float32).tobytes(), check=True)
        print("%-16s %5.1fs %4d KB pico %.2f" % (nome, s.n / HZ, os.path.getsize(p) // 1024, np.abs(z).max()))

# ---------------------------------------------------------------- o tema do aprendiz, em ré menor. Volta em quase todo lugar.
TEMA = "A4:2 D5:1 | C5:1.5 Bb4:.5 A4:1 | G4:2 Bb4:1 | A4:3 | F4:2 A4:1 | G4:1.5 F4:.5 E4:1 | D4:1 E4:1 C#4:1 | D4:3"
RESP = "F5:2 E5:1 | D5:1.5 C5:.5 A4:1 | Bb4:2 D5:1 | C5:3 | Bb4:1 A4:1 G4:1 | A4:2 F4:1 | E4:2 C#4:1 | D4:3"
A_T = "D3 A3 D4 F4/F3 A3 C4 F4/G2 D3 G3 Bb3/D3 A3 D4 F4/Bb2 F3 A3 D4/C3 G3 C4 E4/A2 E3 A3 C#4/D3 A3 D4 F4"
A_R = "D3 A3 D4 F4/F3 A3 C4 F4/Bb2 F3 Bb3 D4/F3 A3 C4 F4/G2 D3 G3 Bb3/D3 A3 D4 F4/A2 E3 A3 C#4/D3 A3 D4 F4"
def transp(t, k): return [(None if n is None else n + k, d) for n, d in le(t)]
def sobe(a, k): return [[n + k for n in q] for q in ac(a)]

def menu():        # caixinha de música sozinha no escuro, depois a harpa chega
    p = Peca(74, 96, 24, .34, 3.4, .42); H = [(0, 0), (.5, 1), (1, 2), (1.5, 3), (2, 2), (2.5, 1)]
    p.frase("sininho", TEMA, 0, .50, 12, .1, 2.2, .04); p.fundo([a[:3] for a in ac(A_T)], 0, 3, .30)
    p.dedilha("harpa", ac(A_T), 24, 3, H, .46, -.3); p.frase("sininho", TEMA, 24, .44, 12, .2, 2.2, .04)
    p.frase("piano", RESP, 48, .85, 0, .1, 1.4); p.dedilha("harpa", ac(A_R), 48, 3, H, .42, -.35); p.fundo([a[:3] for a in ac(A_R)], 48, 3, .26)
    p.frase("cello", TEMA, 72, .42, -12, -.15); p.frase("sininho", TEMA, 72, .34, 12, .25, 2.2, .04); p.dedilha("harpa", ac(A_T), 72, 3, H[::2], .44, -.3)
    p.por(I("sino")(62, 5), 0, .40, .5); p.por(I("sino")(57, 5), 48, .32, .5); p.gravar("menu", .085)
def noite():       # Gaia de noite: piano espaçado, ocarina longe, sino de aldeia
    p = Peca(58, 64, 16, .30, 3.8, .46)
    A = ac("D2 A2 F3 A3/Bb1 F2 D3 A3/G2 D3 Bb3 D4/A1 E2 C#3 G3/D2 A2 F3 A3/F2 C3 A3 C4/Bb1 F2 D3 G3/A1 E2 C#3 A3") * 2
    for i, a in enumerate(A):
        p.por(I("piano")(a[0], 3.6 * p.b), i * 4, .62, -.2); p.por(I("piano")(a[2], 2.6 * p.b), i * 4 + 1.5, .40, .1); p.por(I("piano")(a[3], 2.2 * p.b), i * 4 + 2, .44, .2)
    p.fundo([[a[0] + 12, a[1] + 12, a[2]] for a in A], 0, 4, .30, 420)
    p.frase("piano", "A4:3 -:1 | F4:2.5 E4:.5 D4:1 | Bb4:2 A4:1 G4:1 | E4:3 -:1 | A4:2 D5:2 | C5:1.5 Bb4:.5 A4:2 | G4:1 F4:1 E4:2 | A4:3 -:1", 0, .74, 0, .15, 1.3)
    p.frase("ocarina", "-:4 | D5:3 C5:1 | Bb4:2 -:2 | -:1 A4:1 G4:1 E4:1 | F4:3 -:1 | A4:2 C5:2 | Bb4:1.5 A4:.5 G4:1 E4:1 | D4:3 -:1", 32, .30, 0, -.35)
    p.dedilha("harpa", [a[1:] + [a[1] + 12] for a in A[8:]], 32, 4, [(.5, 0), (1, 1), (3, 2), (3.5, 3)], .30, .4, 2.4)
    for b in (0, 30, 32): p.por(I("sino")(50 + 12, 6), b, .30 if b != 30 else .16, .6)
    p.gravar("noite", .075)
def gaia():        # estrada de dia: o tema em fá, aberto mas com saudade
    p = Peca(96, 144, 24, .28, 2.2, .28); H = [(0, 0), (.5, 2), (1, 3), (1.5, 1), (2, 2), (2.5, 3)]
    A = ac("F2 C3 F3 A3/C3 G3 C4 E4/D3 A3 D4 F4/Bb2 F3 Bb3 D4/F2 C3 F3 A3/G2 D3 G3 Bb3/C3 G3 Bb3 E4/F2 C3 F3 A3"); B = ac("D3 A3 D4 F4/A2 E3 A3 C4/Bb2 F3 Bb3 D4/F2 C3 F3 A3/G2 D3 G3 Bb3/D3 A3 D4 F4/C3 G3 Bb3 E4/F2 C3 F3 A3")
    T = "C5:2 F5:1 | E5:1.5 D5:.5 C5:1 | A4:2 D5:1 | C5:1 Bb4:2 | A4:2 C5:1 | Bb4:1.5 A4:.5 G4:1 | G4:1 A4:1 E4:1 | F4:3"; Q = "F5:2 E5:1 | C5:2 A4:1 | D5:1.5 C5:.5 Bb4:1 | A4:3 | Bb4:1 D5:1 G5:1 | F5:2 D5:1 | C5:1 Bb4:1 G4:1 | F4:3"
    for i, a in enumerate((A, A, B, A, B, A)): p.dedilha("harpa", a, i * 24, 3, H, .46, -.3)
    p.frase("flauta", T, 24, .36, 0, .2); p.frase("flauta", Q, 48, .36, 0, .2); p.frase("alaude", T, 72, .60, 0, .3, 1.6); p.frase("flauta", Q, 96, .32, 0, .25); p.frase("flauta", T, 120, .34, 0, .2); p.frase("cello", [(a[0] + 12, 3) for a in A], 120, .30, 0, -.2); p.frase("cello", [(a[0] + 12, 3) for a in B], 48, .28, 0, -.2)
    for i in range(48): p.por(I("pizz")((A + A + B + A + B + A)[i][0], .6), i * 3, .34, -.1)
    p.gravar("gaia_dia", .085)
def vila():        # alaúde e flauta doce em lá menor, passo de feira no fim da tarde
    p = Peca(88, 96, 24, .22, 1.6, .24); A = ac("A2 E3 A3 C4/G2 D3 G3 B3/F2 C3 F3 A3/E2 B2 E3 G#3/A2 E3 A3 C4/D3 A3 D4 F4/E2 B2 E3 G#3/A2 E3 A3 C4"); B = ac("F2 C3 F3 A3/G2 D3 G3 B3/C3 G3 C4 E4/A2 E3 A3 C4/D3 A3 D4 F4/A2 E3 A3 C4/E2 B2 E3 G#3/A2 E3 A3 C4")
    V = "A4:1 C5:.5 E5:1 D5:.5 | B4:1.5 G4:1.5 | A4:1 B4:.5 C5:1 A4:.5 | G#4:2 E4:1 | A4:1 C5:.5 E5:1 F5:.5 | F5:1 E5:.5 D5:1.5 | C5:1 B4:.5 G#4:1 B4:.5 | A4:3"; W = "C5:1.5 A4:.5 C5:1 | D5:1.5 B4:.5 D5:1 | E5:2 G5:1 | E5:3 | F5:1 E5:.5 D5:1 C5:.5 | E5:1.5 C5:.5 A4:1 | B4:1 C5:.5 B4:1 G#4:.5 | A4:3"
    P = [(0, 0), (.5, 2), (1, 3), (1.5, 1), (2, 2), (2.5, 3)]
    for i, a in enumerate((A, B, A, B)): p.dedilha("alaude", a, i * 24, 3, P, .50, -.3, 1.2)
    p.frase("salterio", V, 0, .50, 0, .25, 1.6); p.frase("flauta", W, 24, .32, 0, .2); p.frase("flauta", V, 48, .32, 0, .2); p.frase("salterio", W, 72, .50, 0, .3, 1.6); p.frase("cello", [(a[0] + 12, 3) for a in B], 72, .26, 0, -.15)
    for i in range(8, 32): p.por(I("tambor")(), i * 3, .22, 0); p.por(I("tamborim")(), i * 3 + 1.5, .13, .3); p.por(I("tamborim")(), i * 3 + 2.5, .08, .3)
    p.gravar("vila", .085)
def taverna():     # o bardo: alaúde sozinho, depois a sala bate o pé
    p = Peca(108, 96, 16, .20, 1.0, .18); A = ac("D3 A3 D4 F4/C3 G3 C4 E4/Bb2 F3 Bb3 D4/A2 E3 A3 C#4"); B = ac("F3 C4 F4 A4/C3 G3 C4 E4/G2 D3 G3 Bb3/A2 E3 A3 C#4")
    V = "D5:1 F5:.5 E5:.5 D5:1 A4:1 | C5:1 E5:.5 D5:.5 C5:1 G4:1 | Bb4:1 D5:.5 C5:.5 Bb4:1 A4:1 | C#5:1.5 B4:.5 A4:2"; V2 = "D5:1 F5:.5 E5:.5 D5:1 A4:1 | C5:1 E5:.5 D5:.5 C5:1 G4:1 | Bb4:.5 A4:.5 G4:1 E4:1 C#5:1 | D5:3 -:1"; W = "A5:1.5 G5:.5 F5:1 C5:1 | E5:1.5 F5:.5 G5:2 | Bb4:1 D5:1 G5:1 F5:1 | E5:1 C#5:1 A4:2"
    for i, a in enumerate((A, A[:2] + ac("G2 D3 G3 Bb3/D3 A3 D4 F4"), B, A[:2] + ac("G2 D3 G3 Bb3/D3 A3 D4 F4"), B, A[:2] + ac("G2 D3 G3 Bb3/D3 A3 D4 F4"))): p.dedilha("alaude", a, i * 16, 4, [(0, 0), (1, 2), (1.5, 3), (2, 1), (3, 2), (3.5, 3)], .52, -.2, 1.0)
    p.frase("alaude", V, 0, .72, 0, .2, 1.3); p.frase("alaude", V2, 16, .72, 0, .2, 1.3); p.frase("flauta", W, 32, .32, 0, .35); p.frase("alaude", V2, 48, .70, 0, .2, 1.3); p.frase("flauta", V2, 48, .24, 0, .35); p.frase("flauta", W, 64, .32, 0, .35); p.frase("salterio", W, 64, .30, 0, -.35, 1.4); p.frase("alaude", V2, 80, .70, 0, .2, 1.3); p.frase("flauta", V2, 80, .26, 0, .35)
    for b in range(32, 96): p.por(I("tambor" if b % 4 in (0, 2) else "tamborim")(), b, .30 if b % 4 == 0 else .18 if b % 4 == 2 else .13, -.05 if b % 2 == 0 else .3)
    p.gravar("taverna", .09)
def mercurio():    # sininho de metal em cinco tempos, com o vazio do planeta em volta
    p = Peca(70, 80, 20, .24, 4.2, .5); A = ac("D3 A3 E4/C3 G3 E4/Bb2 F3 D4/A2 E3 B3") * 4
    C = "A5:1 E5:1 D5:1 E5:2 | G5:1 E5:1 C5:1 D5:2 | F5:1 D5:1 Bb4:1 C5:2 | E5:1 B4:1 A4:1 B4:2"
    for i in range(4): p.frase("chimes" if i % 2 == 0 else "sininho", C, i * 20, .46 if i % 2 == 0 else .36, 0 if i % 2 == 0 else 12, .35 if i % 2 == 0 else -.3, 2.4)
    p.fundo([[n for n in a] for a in A], 0, 5, .34, 480); p.frase("cello", [(a[0], 5) for a in A[8:]], 40, .34, 0, -.1)
    p.frase("chimes", "-:2.5 A4:2.5 | -:2.5 G4:2.5 | -:2.5 F4:2.5 | -:2.5 E4:2.5", 20, .34, 0, .5, 2); p.frase("ocarina", "A4:4 D5:1 | C5:3 -:2 | Bb4:3 A4:2 | E4:4 -:1", 40, .26, 0, -.3); p.frase("ocarina", "A4:4 D5:1 | E5:3 -:2 | D5:2 C5:1 Bb4:2 | A4:4 -:1", 60, .26, 0, -.3)
    for b in (0, 40): p.por(I("sino")(57, 7), b, .34, .5)
    p.gravar("mercurio", .07)
def venus():       # harpa apaixonada em fá# menor; a nota que não devia estar ali é a armadilha
    p = Peca(82, 96, 24, .36, 2.8, .36); A = ac("F#2 C#3 F#3 A3/D3 A3 D4 F#4/B2 F#3 B3 D4/C#3 G#3 B3 F4/F#2 C#3 A3 C#4/D3 A3 D4 F#4/G2 D3 G3 B3/C#3 G#3 C#4 F4")
    T = "C#5:2 F#5:1 | F#5:1.5 E5:.5 D5:1 | D5:2 B4:1 | B4:1 G#4:2 | A4:2 C#5:1 | D5:1.5 C#5:.5 A4:1 | B4:2 D5:1 | C#5:3"; Q = "A5:2 G#5:1 | F#5:2 D5:1 | F#5:1 E5:1 D5:1 | F5:3 | F#5:1.5 E5:.5 C#5:1 | A4:1 B4:1 D5:1 | G5:2 F#5:1 | F5:1.5 G#4:1.5"
    H = [(0, 0), (.5, 1), (1, 2), (1.5, 3), (2, 4), (2.5, 3)]
    for i in range(4): p.dedilha("harpa", A, i * 24, 3, H, .50, -.25, 2.0)
    p.frase("harpa", T, 0, .66, 0, .3, 1.8); p.frase("violino", T, 24, .22, 0, .25); p.frase("harpa", Q, 48, .62, 0, .3, 1.8); p.frase("cello", [(a[0] + 12, 3) for a in A], 48, .30, 0, -.2); p.frase("violino", Q, 72, .24, 0, .25); p.frase("sininho", T, 72, .18, 24, .5, 2); p.frase("cello", [(a[0] + 12, 3) for a in A], 72, .32, 0, -.2)
    for i in range(16, 32): p.por(I("tambor")(), i * 3, .15); p.por(I("tambor")(), i * 3 + .42, .10)        # coração
    p.gravar("venus", .08)
def cogumelos():   # sininho torto: tons inteiros, compasso que tropeça, afinação que escorrega
    p = Peca(80, 64, 16, .42, 3.2, .42); A = ac("C3 E3 G#3/D3 F#3 A#3/C3 F#3 A#3/E3 G#3 C4") * 4
    p.dedilha("kalimba", A, 0, 4, [(0, 0), (.62, 1), (1, 2), (1.62, 4), (2.5, 3), (3.12, 1), (3.5, 5)], .46, -.3, 1.4, .14)
    K = "G#4:1 E4:.5 F#4:1 C5:1.5 | A#4:.75 F#4:.75 G#4:1 D5:1.5 | C5:1 A#4:.5 F#4:1 E4:1.5 | G#4:2 -:2"
    for i in (0, 2): p.frase("sininho", K, i * 16, .40, 24, .3, 2, .16)
    p.frase("ocarina", "E4:2 F#4:1 C5:1 | A#4:3 G#4:1 | F#4:2 D5:2 | C5:3 -:1", 16, .30, 0, -.2, 1, .06); p.frase("ocarina", "C5:2 A#4:2 | F#4:1 G#4:1 D5:2 | E5:1.5 D5:.5 C5:2 | G#4:3 -:1", 48, .30, 0, .2, 1, .06); p.frase("sininho", K, 48, .22, 24, .4, 2, .2)
    p.fundo(A, 0, 4, .24, 520)
    for i in range(16): p.por(I("pizz")(A[i][0] - 0, .8), i * 4, .42, -.1); p.por(I("tamborim")(), i * 4 + 2.55, .13, .3); p.por(I("pizz")(A[i][1], .5), i * 4 + 2.5, .24, .1)
    p.gravar("cogumelos", .08)
def romantico():   # valsa triste de duelo, dó# menor: piano no compasso, violino que pede perdão
    p = Peca(138, 192, 24, .24, 2.2, .28); A = ac("C#3 G#3 C#4 E4/F#2 F#3 A3 C#4/G#2 F#3 G#3 C4/C#3 G#3 C#4 E4/A2 E3 A3 C#4/F#2 F#3 A3 C#4/G#2 F#3 G#3 C4/C#3 G#3 C#4 E4"); B = ac("A2 E3 A3 C#4/E3 G#3 B3 E4/F#2 F#3 A3 C#4/C#3 G#3 C#4 E4/D3 F#3 A3 D4/A2 E3 A3 C#4/G#2 F#3 G#3 C4/C#3 G#3 C#4 E4")
    T = "G#4:2 C#5:1 | E5:2 D#5:1 | D#5:1 C5:1 D#5:1 | C#5:3 | C#5:2 E5:1 | F#5:1.5 E5:.5 C#5:1 | D#5:1 C5:1 G#4:1 | C#5:3"; Q = "E5:2 C#5:1 | G#5:2 E5:1 | A5:1.5 G#5:.5 F#5:1 | E5:3 | F#5:1 E5:1 D5:1 | E5:2 C#5:1 | D#5:1 F#5:1 C5:1 | C#5:3"
    for k, a in enumerate((A, A, B, A, B, B, A, A)):
        for i, q in enumerate(a):
            b = k * 24 + i * 3; p.por(I("piano")(q[0], 2.6 * p.b), b, .66, -.2)
            if k: p.por(I("pizz")(q[0], .8), b, .50, -.1)
            for j in (1, 2):
                for n in q[1:]: p.por(I("piano")(n, .8 * p.b), b + j, .22, .05)
            if k > 1: p.por(I("tambor")(), b, .34); p.por(I("tamborim")(), b + 1, .10, .3); p.por(I("tamborim")(), b + 2, .14, .3)
    p.frase("piano", T, 0, .74, 0, .2, 1.2); p.frase("violino", T, 24, .36, 0, .2); p.frase("violino", Q, 48, .38, 0, .2); p.frase("violino", T, 72, .36, 0, .2); p.frase("cello", T, 72, .34, -12, -.25); p.frase("harpa", T, 72, .30, 12, .4, 1.4)
    p.frase("violinos", Q, 96, .34, 0, .1); p.frase("cello", [(q[0] + 12, 3) for q in B], 96, .36, 0, -.25); p.frase("violino", Q, 120, .40, 0, .2); p.frase("violinos", [(q[2] + 12, 3) for q in B], 120, .26, 0, -.1); p.frase("sininho", T, 144, .36, 12, .35, 2); p.frase("cello", [(q[0] + 12, 3) for q in A], 144, .34, 0, -.25); p.frase("violino", T, 168, .38, 0, .2); p.frase("cello", T, 168, .34, -12, -.25)
    p.gravar("boss_romantico", .10)
def boss():        # tensão que não descansa: arco curto, sino, e o tema do aprendiz esticado por cima
    p = Peca(126, 128, 32, .0, 2.0, .26); C = ac("D2 A2 D3/D2 A2 D3/Bb1 F2 Bb2/A1 E2 A2/D2 A2 D3/G2 D3 G3/Bb1 F2 Bb2/A1 E2 C#3") * 4
    for i, a in enumerate(C):
        for j, q in enumerate([0, 0, 1, 0, 2, 0, 1, 0]): p.por(I("cello_seco")(a[q] + 12, .18), i * 4 + j * .5, .46 if j in (0, 4) else .30, -.15 if j % 2 else .1)
        p.por(I("tambor")(), i * 4, .52); p.por(I("tambor")(), i * 4 + 2.5, .30); p.por(I("piano")(a[0], 1.6), i * 4, .62, -.2)
        if i >= 8:
            for j in (1, 3, 3.5): p.por(I("tamborim")(), i * 4 + j, .16, .35)
        if i % 8 == 0: p.por(I("sino")(62, 5), i * 4, .46, .4)
        if i % 8 == 7: p.por(I("sino")(57, 4), i * 4, .36, .4)
    L = "A4:4 | D5:3 C5:1 | Bb4:4 | A4:2 C#5:2 | D5:4 | Bb4:2 G4:2 | F4:2 D5:2 | C#5:4"; U = "F5:4 | E5:3 D5:1 | D5:2 F5:2 | E5:4 | F5:2 A5:2 | G5:2 D5:2 | Bb4:2 F5:2 | E5:2 C#5:2"
    p.frase("cello", L, 32, .46, -12, -.2); p.frase("violinos", L, 64, .36, 0, .15); p.frase("violinos", U, 96, .36, 0, .15); p.frase("cello", L, 96, .40, -12, -.2); p.frase("sininho", L, 0, .22, 12, .4, 1.5)
    p.gravar("boss", .115)
T = {"menu": menu, "gaia_dia": gaia, "noite": noite, "vila": vila, "taverna": taverna, "mercurio": mercurio, "venus": venus, "cogumelos": cogumelos, "boss_romantico": romantico, "boss": boss}
for k in sys.argv[2:] or T: T[k]()
