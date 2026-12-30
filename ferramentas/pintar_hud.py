#!/usr/bin/env python3
"""Pinta as peças da interface: latão, noite azulada, pergaminho rasgado e ícones em pixel com dithering, tudo numa folha só.
Uso: python3 ferramentas/pintar_hud.py     (precisa de pillow, numpy e scipy)
Saída: recursos/texturas/hud/hud_folha.png e dados/hud.json (onde está cada peça)."""
import json, math, os
from functools import lru_cache
from multiprocessing import Pool
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as nd

AQUI = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SAI = os.path.join(AQUI, "recursos/texturas/hud")
S = 4                                   # desenha 4x maior e reduz
LATAO = (198, 152, 78); LATAO_ESC = (120, 82, 38); COURO = (27, 23, 26); PERG = (214, 184, 132); MARFIM = (240, 228, 202)
NOITE = (27, 28, 40); ACO = (176, 182, 192); MADEIRA = (126, 78, 44)

@lru_cache(64)
def ruido(h, w, passo, sem=0):
    a = np.random.default_rng(sem).random((max(2, h // passo + 2), max(2, w // passo + 2)))
    return np.asarray(Image.fromarray(a.astype("float32")).resize((w, h), Image.BICUBIC)).astype(float) - 0.5

@lru_cache(64)
def grao(h, w, sem=0, oit=((64, .5), (20, .3), (6, .2))):
    return sum(ruido(h, w, p, sem + i) * k for i, (p, k) in enumerate(oit))

class Tela:
    """Tela em unidades de saída; guarda RGBA em ponto flutuante, já na escala grande."""
    def __init__(s, w, h=None):
        s.w, s.h = w * S, (h or w) * S
        s.c = np.zeros((s.h, s.w, 3)); s.a = np.zeros((s.h, s.w))
    def mascara(s, f):
        im = Image.new("L", (s.w, s.h), 0); f(ImageDraw.Draw(im)); return np.asarray(im) / 255.0
    def por(s, cor, m):
        cor = np.broadcast_to(np.asarray(cor, float), s.c.shape); m = np.clip(m, 0, 1)
        fora = m + s.a * (1 - m)
        s.c = np.where(fora[..., None] > 1e-6, (cor * m[..., None] + s.c * (s.a * (1 - m))[..., None]) / np.maximum(fora, 1e-6)[..., None], s.c)
        s.a = fora
    def relevo(s, m, cor, chanfro=5, brilho=1.0, sem=1, sujo=0.16, contorno=2.2, escuro=(14, 9, 7), forca_contorno=0.92):
        """Pinta a máscara como peça sólida: chanfro iluminado de cima e da esquerda, sujeira e traço escuro."""
        if contorno > 0:
            d = nd.distance_transform_edt(m < 0.5)
            s.por(escuro, np.clip(contorno * S - d + 1, 0, 1) * forca_contorno)
        ch = chanfro * S
        dist = np.minimum(nd.distance_transform_edt(m > 0.5), ch) / ch
        alt = nd.gaussian_filter(np.sin(dist * math.pi / 2), S * 0.6) * ch * 0.8
        gy, gx = np.gradient(alt)
        n = 1 / np.sqrt(gx * gx + gy * gy + 1)
        luz = (gx * 0.45 + gy * 0.62 + 0.64) * n
        gr = grao(s.h, s.w, sem)
        c = np.asarray(cor, float) * (0.34 + 0.98 * np.clip(luz, 0, 1.4))[..., None] * (1 + gr * sujo * 2)[..., None]
        esp = np.clip(luz - 0.86, 0, 1) ** 1.3 * 420 * brilho
        s.por(np.clip(c + esp[..., None] * np.array([1.0, .94, .78]), 0, 255), m)
    def sombra(s, m, raio=5, dy=3, forca=0.55):
        b = nd.shift(nd.gaussian_filter(m, raio * S / 2), (dy * S, 0), order=1)
        ca, aa = s.c.copy(), s.a.copy()
        s.c = np.zeros_like(s.c); s.a = np.clip(b * forca, 0, 1)
        s.por(ca, aa)
    def pronto(s):
        im = np.dstack([s.c * s.a[..., None], s.a * 255])
        r = im.reshape(s.h // S, S, s.w // S, S, 4).mean((1, 3))
        a = r[..., 3:4] / 255
        return Image.fromarray(np.dstack([np.clip(np.where(a > 0.002, r[..., :3] / np.maximum(a, .002), 0), 0, 255), r[..., 3]]).round().astype("uint8"), "RGBA")

def coords(t):
    y, x = np.mgrid[0:t.h, 0:t.w].astype(float)
    return (x + .5) / S, (y + .5) / S

def macio(m): return np.clip(m * S + .5, 0, 1)      # distância com sinal (positiva dentro) -> máscara

# ---------------------------------------------------------------- pixel e dithering
BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.0 - .47
def pix(im, p, passo=20, firme=.42):
    """Reduz a peça a pontos de p, arredonda a cor com dithering e devolve no tamanho de antes. Beira dura, sem serrilha borrada."""
    w, h = im.size; a = np.asarray(im).astype(float); h2, w2 = h // p, w // p
    a = a[:h2 * p, :w2 * p]; al = a[..., 3:4] / 255
    q = (a[..., :3] * al).reshape(h2, p, w2, p, 3).mean((1, 3)); m = al.reshape(h2, p, w2, p).mean((1, 3))
    c = np.where(m[..., None] > .01, q / np.maximum(m, .01)[..., None], 0)
    y, x = np.mgrid[0:h2, 0:w2]
    c = np.round((c + BAYER[y % 4, x % 4][..., None] * passo) / passo) * passo
    m = np.where(m < firme, 0, m)
    r = np.dstack([np.clip(c, 0, 255), m * 255]).round().astype("uint8").repeat(p, 0).repeat(p, 1)
    f = np.zeros((h, w, 4), "uint8"); f[:r.shape[0], :r.shape[1]] = r
    return Image.fromarray(f, "RGBA")

# ---------------------------------------------------------------- peças
def coords_c(t):
    x, y = coords(t); return x - t.w / S / 2, y - t.h / S / 2

def couro(t, m, cor=COURO, sem=3, alfa=0.90, luz=0.5):
    x, y = coords(t); gr = grao(t.h, t.w, sem, ((90, .5), (24, .3), (5, .35)))
    k = 1 + gr * .55 + luz * (0.5 - y / (t.h / S)) * .8
    t.por(np.clip(np.asarray(cor) * k[..., None], 0, 255), m * alfa)

def noite(t, d, cor=NOITE, alfa=.90, fundo=34, sem=3, claro=.55):
    """Miolo das placas: noite azulada, mais clara no centro e salpicada perto da beira, como na referência da roda."""
    pinta = (np.random.default_rng(sem).random((t.h // (S * 3) + 1, t.w // (S * 3) + 1)).repeat(S * 3, 0).repeat(S * 3, 1))[:t.h, :t.w]
    k = np.clip(d / fundo, 0, 1)
    g = grao(t.h, t.w, sem) * .35
    c = np.asarray(cor, float) * (.62 + claro * k + g)[..., None]
    c = np.where((pinta > .55 + .45 * k)[..., None], c * .55, c)
    c = np.where((pinta < .05 * (1 - k * .5))[..., None], c + 13, c)
    t.por(np.clip(c, 0, 255), macio(d) * alfa)

def aro(t, d, larg, cor=LATAO, dentro=True, sem=5):
    """Fio de latão em dois tons, com o vinco escuro por dentro."""
    t.relevo(macio(d) * macio(larg - d), cor, larg * .5, 1.1, sem=sem, contorno=3.2)
    t.por((10, 8, 10), macio(d - larg) * macio(larg + 2.6 - d) * .85)
    if dentro: t.relevo(macio(d - larg - 4.4) * macio(larg + 6.2 - d), LATAO_ESC, .9, .3, contorno=0)

def rebite(t, x, y, px, py, r=5.0, cor=LATAO): t.relevo(macio(r - np.hypot(x - px, y - py)), cor, r * .7, 1.3, sem=13, contorno=2.2)

def oct_d(x, y, R, k=.42):
    """Oito lados: k diz quanto o canto é cortado."""
    a, b = np.abs(x), np.abs(y); return np.minimum(np.minimum(R - a, R - b), (R * (2 - k) - a - b) * .7071)

def ataque_placa(n=256):
    t = Tela(n); x, y = coords_c(t); R = n / 2 - 7; d = oct_d(x, y, R, .58)
    noite(t, d, fundo=54)
    for q in range(4):      # quatro calços de latão nos lados retos
        a = q * math.pi / 2; u = x * math.cos(a) + y * math.sin(a); v = -x * math.sin(a) + y * math.cos(a)
        t.relevo(np.minimum(macio(18 - np.abs(v) - (R - u) * .5), macio(R - 1 - u) * macio(u - R + 17)), LATAO, 4, .9, sem=7 + q, contorno=2.4)
    aro(t, d, 9)
    for sx in (-1, 1):
        for sy in (-1, 1):
            for (px, py) in ((R - 6, R * .42 - 5), (R * .42 - 5, R - 6)): rebite(t, x, y, sx * px, sy * py, 6.2)
    return t.pronto()

def hexa_placa(n=160):
    """Seis lados, ponta para cima: pular, rolar, mirar e poder."""
    t = Tela(n); x, y = coords_c(t); R = n / 2 - 5; ax, ay = np.abs(x), np.abs(y)
    d = np.minimum(R * .93 - ax, (R * 1.02 - ay - ax * .52) * .887)
    noite(t, d, fundo=34); aro(t, d, 7)
    for px, py in ((0, -R + 9), (0, R - 9)): t.relevo(macio(losango_d(x, y, px, py, 10)), LATAO, 4, 1.2, sem=13, contorno=2.4)
    return t.pronto()

def escudo_placa(n=192):
    t = Tela(n); x, y = coords_c(t); R = n / 2 - 6; ax = np.abs(x)
    lado = R * .90 - np.clip((y + R * .02) / R, 0, 1.2) ** 1.9 * R * .82
    d = np.minimum((lado - ax) * .86, np.minimum(y + R * .92 - np.abs(np.sin(ax / R * 2.6)) * 5, R * 1.02 - y))
    noite(t, d, fundo=40); aro(t, d, 8)
    for sx in (-1, 1): rebite(t, x, y, sx * (R * .90 - 12), -R * .92 + 17, 5.4)
    t.relevo(macio(losango_d(x, y, 0, R - 15, 11)), LATAO, 4, 1.2, sem=13, contorno=2.4)
    return t.pronto()

def quadrada(n=128, larg=5, canto=13, rebites=True, cor=LATAO, fundo=NOITE, alfa=.92, dentro=True):
    """Placa de canto mordido em degraus."""
    t = Tela(n); x, y = coords_c(t); R = n / 2 - 5; ax, ay = np.abs(x), np.abs(y)
    d = np.minimum(R - ax, R - ay); d = np.minimum(d, np.maximum(R - canto - ax, R - canto - ay))
    noite(t, d, fundo, alfa, 30); aro(t, d, larg, cor, dentro)
    if rebites:
        for sx in (-1, 1):
            for sy in (-1, 1): rebite(t, x, y, sx * (R - canto - 2), sy * (R - canto - 2), 4.2)
    return t.pronto()

def so_aro(n=128, larg=7, canto=10):
    """Moldura branca, para receber a cor da raridade."""
    t = Tela(n); x, y = coords_c(t); R = n / 2 - 5; ax, ay = np.abs(x), np.abs(y)
    d = np.minimum(np.minimum(R - ax, R - ay), np.maximum(R - canto - ax, R - canto - ay))
    t.relevo(macio(d) * macio(larg - d), (214, 214, 214), larg * .5, .9, sem=5, contorno=3)
    t.por((255, 255, 255), macio(d - larg) * np.clip(1 - (d - larg) / 16, 0, 1) ** 2 * .30)
    return t.pronto()

def cantoneiras(n=144):
    """Escolhido: quatro cantos de latão aceso, por fora da casa."""
    t = Tela(n); x, y = coords_c(t); R = n / 2 - 4; ax, ay = np.abs(x), np.abs(y); d = np.minimum(R - ax, R - ay)
    t.relevo(macio(d) * macio(9 - d) * np.maximum(macio(ax - R + 34) * macio(ay - R + 34), 0), (255, 214, 120), 4, 1.3, contorno=3.4)
    t.por((255, 216, 130), macio(d - 3) * macio(6 - d) * .9)
    return t.pronto()

def fatia_peca(n=276, borda=False):
    """Uma das oito casas da roda, da vertical até 45 graus. As outras sete são giros de 90 e espelhos dela, sem torcer o pixel."""
    t = Tela(n); x, y = coords(t); y = n - y; x = x - 4      # centro da roda fica 100 abaixo do canto
    y = y + 92; r = np.hypot(x, y); a = np.arctan2(x, y); R = 360; r0 = 152
    d = np.minimum(np.minimum(R - r, r - r0), np.minimum(x - 7, (y - x) * .7071 - 7))
    if borda:
        t.relevo(macio(d) * macio(8 - d), (216, 216, 216), 4, .9, sem=5, contorno=3)
        t.por((255, 255, 255), macio(d - 8) * np.clip(1 - (d - 8) / 26, 0, 1) ** 2 * .34)
        return t.pronto()
    noite(t, d, (30, 31, 44), .95, 60, sem=9)
    for px, py in ((22, 334), (22, 172), (222, 252), (112, 138)): rebite(t, x, y, px, py, 6)
    return t.pronto()

def miolo_roda(n=272):
    t = Tela(n); x, y = coords_c(t); R = n / 2 - 6; d = np.minimum(oct_d(x, y, R, .58), oct_d((x + y) * .7071, (y - x) * .7071, R * 1.0, .58) + 3)
    noite(t, d, (34, 32, 40), .97, 70, sem=11); aro(t, d, 9)
    for q in range(8):
        g = q * math.tau / 8; rebite(t, x, y, math.cos(g) * (R - 18), math.sin(g) * (R - 18), 4.6)
    return t.pronto()

def losango_d(x, y, cx, cy, a, b=None): return (1 - (np.abs(x - cx) / a + np.abs(y - cy) / (b or a))) * a * .7071

def losango(n, larg, pontas=True, cor=LATAO):
    t = Tela(n); x, y = coords(t); c = n / 2; R = c - (n * .035)
    d = losango_d(x, y, c, c, R)
    noite(t, d, fundo=30, sem=9); aro(t, d, larg, cor)
    if pontas:
        k = n * .085
        for px, py in ((c, n * .035 + k), (c, n - n * .035 - k), (n * .035 + k, c), (n - n * .035 - k, c)):
            t.relevo(macio(losango_d(x, y, px, py, k)), LATAO, k * .4, 1.2, sem=13, contorno=2)
    return t.pronto()

def ret_d(x, y, x0, y0, x1, y1, r):
    qx = np.abs(x - (x0 + x1) / 2) - (x1 - x0) / 2 + r; qy = np.abs(y - (y0 + y1) / 2) - (y1 - y0) / 2 + r
    return r - (np.hypot(np.maximum(qx, 0), np.maximum(qy, 0)) + np.minimum(np.maximum(qx, qy), 0))

def placa(n=96, larg=3, cor=NOITE, alfa=.90, aro_cor=LATAO, papel=False):
    """Placa comprida que estica: canto em degrau, fio de latão."""
    t = Tela(n); x, y = coords_c(t); R = n / 2 - 4; ax, ay = np.abs(x), np.abs(y); k = 9
    d = np.minimum(np.minimum(R - ax, R - ay), np.maximum(R - k - ax, R - k - ay))
    if papel:
        c = np.asarray(cor, float) * (1 + grao(t.h, t.w, 17, ((3, .3), (12, .3))) * .25 - .34 * np.clip(1 - d / 16, 0, 1) ** 1.5)[..., None]
        t.por(np.clip(c, 0, 255), macio(d) * alfa)
    else: t.por(np.asarray(cor, float) * (.80 + .35 * np.clip(d / 18, 0, 1))[..., None], macio(d) * alfa)
    aro(t, d, larg, aro_cor, False)
    return t.pronto()

def pergaminho_cor(h, w, sem=21, base=PERG):
    g = grao(h, w, sem, ((150, .5), (50, .35), (14, .2), (3, .10)))
    c = np.asarray(base, float) * (1 + g * .34)[..., None]
    mancha = np.clip(ruido(h, w, 90, sem + 9) * 2 - .25, 0, 1)
    return c + (np.array([128, 86, 44.]) - c) * (mancha * .45)[..., None]

def painel(n=240):
    """Moldura grande dos menus: noite translúcida, dois fios de latão e um nó quadrado em cada canto."""
    t = Tela(n); x, y = coords_c(t); R = n / 2 - 9; ax, ay = np.abs(x), np.abs(y); d = np.minimum(R - ax, R - ay)
    pinta = np.random.default_rng(8).random((t.h // (S * 2) + 1, t.w // (S * 2) + 1)).repeat(S * 2, 0).repeat(S * 2, 1)[:t.h, :t.w]
    c = np.asarray((21, 21, 31), float) * (.94 + .06 * np.sin(pinta * 9))[..., None]
    c = np.where((pinta > .985)[..., None], c + 9, c)
    t.por(c, macio(d) * .93)
    t.relevo(macio(d) * macio(5 - d), LATAO_ESC, 2.6, .9, sem=23, contorno=3)
    t.relevo(macio(d - 9) * macio(11.4 - d), (150, 108, 54), 1.2, .5, contorno=0)
    for sx in (-1, 1):
        for sy in (-1, 1):
            q = 13 - np.maximum(np.abs(x - sx * (R - 5)), np.abs(y - sy * (R - 5)))
            t.relevo(macio(q), LATAO, 5, 1.1, sem=25, contorno=3); t.relevo(macio(q - 6), (30, 26, 34), 2, .4, contorno=1.4)
            rebite(t, x, y, sx * (R - 5), sy * (R - 5), 3.4)
    return t.pronto()

def mapa(n=320):
    """Moldura do minimapa: pergaminho rasgado com o miolo aberto e quatro grampos de latão."""
    t = Tela(n); x, y = coords(t); b = 17
    rasgo = (ruido(t.h, t.w, 60, 31) * 9 + ruido(t.h, t.w, 22, 32) * 7 + ruido(t.h, t.w, 8, 33) * 5)
    d = ret_d(x, y, b, b, n - b, n - b, 5) + rasgo
    dentro = ret_d(x, y, 46, 46, n - 46, n - 46, 3) + ruido(t.h, t.w, 18, 34) * 5 + ruido(t.h, t.w, 7, 35) * 4
    m = macio(d) * (1 - macio(dentro))
    c = pergaminho_cor(t.h, t.w, 36, (216, 184, 130)) * (1 - .55 * np.clip(1 - d / 13, 0, 1) ** 1.4)[..., None]
    c = c * (1 - .42 * np.clip(1 + dentro / 9, 0, 1) ** 2)[..., None]
    t.por(np.clip(c, 0, 255), m)
    t.por((60, 36, 20), macio(d) * macio(1.5 - d) * .85)
    for sx in (0, 1):
        for sy in (0, 1):
            q = lambda px, py: ((n - px if sx else px) * S, (n - py if sy else py) * S)
            f = t.mascara(lambda g: g.polygon([q(4, 7), q(20, 13), q(60, 16), q(24, 23), q(21, 60), q(14, 22)], fill=255))
            t.relevo(f, LATAO, 2.4, 1, sem=38, contorno=1.6)
    t.sombra(macio(d), 5, 4, .5)
    # A sombra não pode sujar o miolo, onde aparece o mapa.
    miolo = macio(dentro + 1.0); t.a = t.a * (1 - miolo)
    return t.pronto()

def norte(n=64):
    t = Tela(n); x, y = coords(t); c = n / 2
    f = t.mascara(lambda g: g.polygon([(c * S, 1 * S), ((c + 6) * S, 15 * S), ((c - 6) * S, 15 * S)], fill=255)); t.relevo(f, LATAO, 2, contorno=1.4)
    f = t.mascara(lambda g: g.polygon([(c * S, 63 * S), ((c + 6) * S, 50 * S), ((c - 6) * S, 50 * S)], fill=255)); t.relevo(f, LATAO, 2, contorno=1.4)
    d = losango_d(x, y, c, c + .5, 23); couro(t, macio(d), alfa=1)
    t.relevo(macio(d) * macio(2.4 - d), LATAO, 1.2, contorno=1.4)
    return t.pronto()

def mostrador(n=192):
    """Meio sol, meia lua, com aro de latão."""
    t = Tela(n); x, y = coords(t); c = n / 2; r = np.hypot(x - c, y - c); R = c - 3
    dentro = macio(R - 6 - r)
    g = grao(t.h, t.w, 41)
    dia = np.array([226, 150, 58.]) * (1.12 - r / R * .45 + g * .3)[..., None]
    noite = np.array([40, 66, 122.]) * (1.15 - r / R * .5 + g * .35)[..., None]
    t.por(np.where((x < c)[..., None], dia, noite).clip(0, 255), dentro)
    a = np.arctan2(y - c, x - c)
    esq = (x < c).astype(float)
    raio = 29 + 20 * np.abs(((a / math.tau * 16) % 1) * 2 - 1) ** 1.0 * (1 - .32 * (np.floor(a / math.tau * 16 + .5) % 2))
    t.relevo(macio(raio - r) * esq, (240, 186, 84), 3, .6, contorno=.8, escuro=(120, 64, 20), forca_contorno=.6)
    t.relevo(macio(27 - r) * esq, (252, 214, 118), 9, .7, contorno=1, escuro=(130, 70, 20), forca_contorno=.7)
    lua = macio(25 - np.hypot(x - c - 34, y - c)) * (1 - macio(23 - np.hypot(x - c - 45, y - c - 6)))
    t.relevo(lua, (222, 226, 236), 4, .6, contorno=0)
    rs = np.random.default_rng(5)
    for i in range(26):
        ang = rs.uniform(-1.45, 1.45); q = rs.uniform(20, R - 14); px, py = c + math.cos(ang) * q, c + math.sin(ang) * q
        if math.hypot(px - c - 36, py - c) > 28: t.por((222, 230, 250), macio(rs.uniform(.7, 1.7) - np.hypot(x - px, y - py)))
    t.relevo(dentro * macio(1.4 - np.abs(x - c)), LATAO, 1, contorno=.8)
    t.relevo(macio(R - r) * macio(r - (R - 6)), LATAO, 3, sem=43, contorno=1.6)
    t.relevo(macio(R - 9 - r) * macio(r - (R - 10.4)), LATAO_ESC, 1, .4, contorno=0)
    return t.pronto()

def coracao(n, cor, brilho, aro=LATAO):
    t = Tela(n); x, y = coords(t); c = n / 2; k = n * .37
    u = (x - c) / k; v = -(y - c - n * .02) / k * 1.06
    f = (u * u + v * v - .72) ** 3 - u * u * v ** 3 * 1.25
    m = nd.gaussian_filter((f < 0).astype(float), 1.2)
    ca = nd.binary_dilation(m > .5, iterations=int(2.4 * S)).astype(float)
    t.relevo(nd.gaussian_filter(ca, 1), aro, 2.2, .8, contorno=1.2)
    t.relevo(m, cor, 6, brilho, contorno=.8, sujo=.06)
    if brilho > .5:
        t.por((255, 236, 226), nd.gaussian_filter(((((x - c + k * .42) / (k * .24)) ** 2 + ((y - c + k * .42) / (k * .15)) ** 2) < 1).astype(float), S * .8) * .75)
    return t.pronto()

def analog(n=288):
    """Rosa dos ventos de oito lados: a beira diz onde começa a corrida."""
    t = Tela(n); x, y = coords_c(t); R = n / 2 - 6; d = np.minimum(oct_d(x, y, R, .58), oct_d((x + y) * .7071, (y - x) * .7071, R, .58) + 6)
    t.por((20, 21, 30), macio(d) * .46)
    t.relevo(macio(d) * macio(6 - d), LATAO, 3, sem=47, contorno=2.6)
    t.por((150, 120, 74), macio(d - 40) * macio(42.6 - d) * .55)
    for q in range(4):
        a = q * math.pi / 2; u = x * math.cos(a) + y * math.sin(a); v = -x * math.sin(a) + y * math.cos(a)
        t.relevo(np.minimum(macio((R - 14 - u) * .8 - np.abs(v)), macio(u - R + 31)), LATAO, 4, .9, contorno=2.4)
        a += math.pi / 4; rebite(t, x, y, math.cos(a) * (R - 18), math.sin(a) * (R - 18), 4.4, LATAO_ESC)
    return t.pronto()

def pino(n=128):
    """Cabeça do analógico: latão gasto com a bigorna gravada."""
    t = Tela(n); x, y = coords_c(t); R = n / 2 - 7; d = np.minimum(oct_d(x, y, R, .58), oct_d((x + y) * .7071, (y - x) * .7071, R, .58) + 3)
    t.relevo(macio(d), (190, 160, 104), 9, .5, contorno=4)
    t.por((92, 66, 36), macio(d - 11) * macio(14 - d) * .8)
    k = R / 50; f = t.mascara(lambda g: g.polygon([((n / 2 + (a - 50) * k * .62) * S, (n / 2 + (b - 56) * k * .62) * S) for a, b in [(4, 34), (30, 28), (92, 28), (92, 44), (70, 50), (62, 62), (74, 78), (74, 88), (26, 88), (26, 78), (40, 62), (34, 50), (22, 46)]], fill=255))
    t.por((74, 50, 28), f * .85)
    return t.pronto()

ESTRELA = ["....1....", "....1....", "...121...", "111222111", ".1222221.", "..12221..", "..12221..", ".1221221.", ".11...11."]
def estrela(modo):
    a = np.zeros((11, 11, 4), "uint8")
    for y, l in enumerate(ESTRELA):
        for x, q in enumerate(l):
            if q == ".": continue
            aceso = modo == "cheia" or (modo == "meia" and x <= 4)
            a[y + 1, x + 1] = (*((255, 206, 84) if q == "2" else (232, 158, 48)), 255) if aceso else (62, 56, 62, 255)
    m = a[..., 3] > 0; b = nd.binary_dilation(m, np.ones((3, 3))) & ~m; a[b] = (16, 11, 12, 255)
    return Image.fromarray(a.repeat(3, 0).repeat(3, 1), "RGBA")

def mira(n=96):
    t = Tela(n); x, y = coords(t); c = n / 2; d = losango_d(x, y, c, c, 38)
    eixo = np.minimum(np.abs(x - c), np.abs(y - c))
    m = macio(d) * macio(3.2 - d) * macio(eixo - 4.5)
    t.relevo(m, (250, 236, 200), 1.6, .8, contorno=1.8)
    for ang in range(4):
        a = ang * math.pi / 2; px, py = c + math.cos(a) * 38, c + math.sin(a) * 38
        ex, ey = math.cos(a), math.sin(a); lx, ly = -ey, ex
        f = t.mascara(lambda g: g.polygon([((px + ex * 8) * S, (py + ey * 8) * S), ((px + lx * 4) * S, (py + ly * 4) * S), ((px - ex * 12) * S, (py - ey * 12) * S), ((px - lx * 4) * S, (py - ly * 4) * S)], fill=255))
        t.relevo(f, (250, 230, 180), 1.6, .8, contorno=1.6)
    return t.pronto()

def brilho(n=128):
    t = Tela(n); x, y = coords(t); r = np.hypot(x - n / 2, y - n / 2) / (n / 2)
    t.c[:] = 255; t.a = np.clip(1 - r, 0, 1) ** 2
    return t.pronto()

def seta(n=64):
    t = Tela(n)
    e = t.mascara(lambda g: g.polygon([(32 * S, 5 * S), (32 * S, 45 * S), (13 * S, 56 * S)], fill=255)); d = t.mascara(lambda g: g.polygon([(32 * S, 5 * S), (51 * S, 56 * S), (32 * S, 45 * S)], fill=255))
    t.relevo(np.maximum(e, d), MARFIM, 2, contorno=3); t.por((206, 152, 62), d * .9)
    return t.pronto()

# ---------------------------------------------------------------- ícones (tela de 0 a 100)
IC = 96
class Icone(Tela):
    def __init__(s): super().__init__(IC); s.k = IC * S / 100
    def p(s, l): return [(a * s.k, b * s.k) for a, b in l]
    def pol(s, l): return s.mascara(lambda g: g.polygon(s.p(l), fill=255))
    def eli(s, x, y, rx, ry=None):
        ry = ry or rx; return s.mascara(lambda g: g.ellipse([(x - rx) * s.k, (y - ry) * s.k, (x + rx) * s.k, (y + ry) * s.k], fill=255))
    def fio(s, l, w):
        def f(g):
            q = s.p(l); g.line(q, fill=255, width=int(w * s.k), joint="curve")
            for a, b in q: g.ellipse([a - w * s.k / 2, b - w * s.k / 2, a + w * s.k / 2, b + w * s.k / 2], fill=255)
        return s.mascara(f)
    def arco(s, x, y, r, a0, a1, w): return s.fio([(x + math.cos(math.radians(a0 + (a1 - a0) * i / 40)) * r, y + math.sin(math.radians(a0 + (a1 - a0) * i / 40)) * r) for i in range(41)], w)
    def r(s, m, cor=MARFIM, ch=3, br=.35, ct=2.4): s.relevo(m, cor, ch, br, contorno=ct, sujo=.07)

def giro(l, ang, c=(50, 50), k=1.0):
    a = math.radians(ang); l = [(c[0] + (x - c[0]) * k, c[1] + (y - c[1]) * k) for x, y in l]; return [(c[0] + (x - c[0]) * math.cos(a) - (y - c[1]) * math.sin(a), c[1] + (x - c[0]) * math.sin(a) + (y - c[1]) * math.cos(a)) for x, y in l]

def curva(pts, n=14):
    """Catmull-Rom fechada por lista de pontos."""
    r = []; k = len(pts)
    for i in range(k):
        p0, p1, p2, p3 = (np.array(pts[(i + j - 1) % k], float) for j in range(4))
        for q in range(n):
            t = q / n; r.append(tuple(.5 * (2 * p1 + (p2 - p0) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (3 * p1 - p0 - 3 * p2 + p3) * t ** 3)))
    return r

def lamina(i, larg, comp, cor=MARFIM, cabo=MARFIM, guarda=MARFIM, dobra=0.0):
    """Espada em pé, girada 45 graus: ponta em cima, à direita."""
    G = 45; y0 = 70; topo = y0 - comp
    if dobra == 0:
        corpo = [(50 - larg, y0), (50 - larg, topo + larg * 1.8), (50, topo), (50 + larg, topo + larg * 1.8), (50 + larg, y0)]
    else:
        a = [(50 + dobra * math.sin(q / 12 * math.pi * .5) ** 2 * 1.0 - larg * (1 - .1 * q / 12), y0 - comp * q / 12) for q in range(12)]
        b = [(x + larg * 2 * (1 - (q / 12) ** 4), y) for q, (x, y) in enumerate(a)]
        corpo = a + [(50 + dobra + larg * .4, topo - 2)] + b[::-1]
    i.r(i.pol(giro([(46.5, y0 + 4), (53.5, y0 + 4), (53.5, y0 + 21), (46.5, y0 + 21)], G, k=1.2)), cabo, 2)
    i.r(i.pol(giro(corpo, G, k=1.2)), cor, larg * .8, .8)
    i.r(i.pol(giro([(35, y0 - 1), (65, y0 - 1), (67, y0 + 6), (33, y0 + 6)], G, k=1.2)), guarda, 2)
    q = giro([(50, y0 + 24)], G, k=1.2)[0]; i.r(i.eli(*q, 5.5), guarda, 3)

def machado(i, cor=ACO, cabo=MADEIRA):
    i.r(i.pol(giro([(46, 12), (54, 12), (55, 94), (45, 94)], 38, k=.93)), cabo, 2.5)
    i.r(i.pol(giro(curva([(52, 20), (70, 13), (86, 4), (91, 26), (86, 50), (70, 40), (52, 36)]), 38, k=.93)), cor, 5, .9)
    i.r(i.pol(giro([(42, 18), (58, 18), (58, 38), (42, 38)], 38, k=.93)), tuple(int(v * .72) for v in cor), 3, .6)
    i.r(i.pol(giro([(42, 21), (30, 25), (30, 31), (42, 35)], 38, k=.93)), cor, 3, .7)

def picareta(i, cor=ACO, cabo=MADEIRA):
    i.r(i.pol(giro([(46.5, 16), (53.5, 16), (55, 96), (45, 96)], 40)), cabo, 2.5)
    i.r(i.pol(giro([(3, 40), (16, 22), (36, 12), (50, 10), (64, 12), (84, 22), (97, 40), (80, 32), (64, 26), (50, 25), (36, 26), (20, 32)], 40)), cor, 4, .9)
    i.r(i.pol(giro([(42, 8), (58, 8), (58, 28), (42, 28)], 40)), tuple(int(v * .72) for v in cor), 3, .6)

def martelo(i, cor=(132, 138, 152), cabo=MADEIRA):
    i.r(i.pol(giro([(46, 20), (54, 20), (55, 96), (45, 96)], 38)), cabo, 2.5)
    i.r(i.pol(giro([(22, 10), (30, 5), (70, 5), (78, 10), (78, 34), (70, 39), (30, 39), (22, 34)], 38)), cor, 5, .8)
    i.r(i.pol(giro([(36, 5), (40, 5), (40, 39), (36, 39)], 38)), LATAO, 1.5, .6, .6); i.r(i.pol(giro([(60, 5), (64, 5), (64, 39), (60, 39)], 38)), LATAO, 1.5, .6, .6)

def pocao(i, cor):
    corpo = curva([(43, 36), (57, 36), (60, 46), (76, 62), (76, 80), (62, 91), (38, 91), (24, 80), (24, 62), (40, 46)])
    i.r(i.pol(corpo), (150, 168, 176), 6, .9)
    liq = i.pol(curva([(33, 62), (50, 64), (67, 62), (72, 72), (70, 82), (60, 88), (40, 88), (30, 82), (28, 72)])); i.r(liq, cor, 7, .7, .5)
    i.r(i.pol([(41, 22), (59, 22), (59, 38), (41, 38)]), (150, 168, 176), 4, .9)
    i.r(i.pol([(38, 20), (62, 20), (62, 27), (38, 27)]), (190, 200, 206), 2, .8); i.r(i.pol([(42, 8), (58, 8), (57, 20), (43, 20)]), (150, 104, 60), 2.5)
    i.por((255, 255, 255), nd.gaussian_filter(i.eli(36, 66, 3.4, 9), S) * .7); i.por((255, 255, 255), i.eli(58, 76, 2) * .5); i.por((255, 255, 255), i.eli(52, 82, 1.4) * .5)

def banana(i):
    c = curva([(14, 30), (22, 24), (34, 50), (58, 66), (84, 62), (90, 70), (74, 86), (46, 84), (22, 62)])
    i.r(i.pol(c), (236, 190, 62), 8, .5); i.r(i.pol([(13, 32), (11, 22), (18, 18), (23, 26)]), (112, 78, 40), 2); i.r(i.eli(88, 67, 4.5), (96, 66, 36), 2)
    i.por((190, 132, 36), i.fio([(24, 44), (40, 66), (62, 76), (80, 73)], 2.2) * .8)
    for a in (200, 230): i.r(i.arco(60, 36, 26, a, a + 95 if a == 200 else a + 60, 3.4) if a == 200 else i.pol(giro([(83, 26), (93, 40), (76, 40)], 12, (84, 34))), MARFIM, 1.5)

def glandula(i):
    i.r(i.pol(curva([(50, 12), (60, 30), (78, 48), (80, 70), (66, 88), (50, 91), (34, 88), (20, 70), (22, 48), (40, 30)])), (112, 190, 74), 13, .9)
    i.r(i.eli(44, 66, 12, 10), (190, 236, 110), 7, .5, .6); i.r(i.eli(62, 56, 6), (190, 236, 110), 4, .5, .6)
    i.por((255, 255, 255), nd.gaussian_filter(i.eli(36, 48, 4, 8), S) * .8)
    i.r(i.pol(curva([(44, 8), (56, 8), (58, 20), (50, 28), (42, 20)])), (96, 60, 104), 3)

def roda_dentada(i):
    pts = []
    for q in range(8):
        for da, r in ((-15, 30), (-10, 42), (10, 42), (15, 30)): a = math.radians(q * 45 + da); pts.append((50 + math.cos(a) * r, 50 + math.sin(a) * r))
    m = i.pol(pts); i.r(m * (1 - i.eli(50, 50, 13)))

def folha(i, cor=(214, 184, 96)):
    i.r(i.pol(curva([(18, 84), (20, 52), (44, 24), (84, 14), (80, 52), (56, 78), (30, 80)])), cor, 7, .4); i.por((92, 66, 30), i.fio([(12, 92), (34, 66), (72, 28)], 3)); 
    for a, b in (((40, 60), (40, 40)), ((52, 48), (54, 30)), ((40, 60), (60, 60)), ((52, 48), (70, 46))): i.por((92, 66, 30), i.fio([a, b], 1.8) * .8)

def nuvem(i, cor=(196, 210, 226), y=0):
    m = np.maximum.reduce([i.eli(34, 48 + y, 18), i.eli(54, 38 + y, 22), i.eli(72, 50 + y, 16), i.pol([(34, 50 + y), (72, 50 + y), (72, 66 + y), (34, 66 + y)])]); i.r(m, cor, 12, .35)

def desenhos():
    d = {}
    def novo(nome, f): d[nome] = f
    novo("ataque", lambda i: lamina(i, 7.5, 62))
    novo("aparar", lambda i: (i.r(i.pol(curva([(50, 8), (70, 16), (86, 17), (84, 50), (70, 78), (50, 94), (30, 78), (16, 50), (14, 17), (30, 16)], 10)), MARFIM, 5), i.r(i.pol([(50, 20), (74, 26), (72, 50), (62, 69), (50, 80)]), (176, 166, 146), 3, .3, 1), i.r(i.pol([(50, 20), (26, 26), (28, 50), (38, 69), (50, 80)]), (216, 206, 182), 3, .3, 1)))
    novo("pular", lambda i: [i.r(i.pol([(50, y), (84, y + 30), (84, y + 43), (50, y + 15), (16, y + 43), (16, y + 30)])) for y in (12, 40)])
    def rolar(i):
        for a in (0, 180):
            i.r(i.arco(50, 50, 31, a + 20, a + 142, 9)); i.r(i.pol(giro([(50 + 46, 52), (50 + 16, 52), (50 + 31, 28)], a + 20 - 6)))
        i.r(i.arco(50, 50, 10, 120, 330, 6))
    novo("rolar", rolar)
    def mao(i):
        i.r(np.maximum.reduce([i.pol(curva([(32, 52), (70, 50), (70, 74), (60, 92), (42, 92), (30, 76)])), i.fio([(38, 56), (32, 24)], 9), i.fio([(48, 54), (47, 14)], 9), i.fio([(58, 54), (62, 17)], 9), i.fio([(66, 58), (76, 30)], 8), i.fio([(36, 74), (18, 54)], 9)]), ch=4)
    novo("usar", mao)
    def mochila(i):
        i.r(i.arco(50, 20, 12, 180, 360, 6)); i.r(i.pol(curva([(50, 14), (72, 22), (78, 46), (78, 84), (64, 92), (36, 92), (22, 84), (22, 46), (28, 22)])), ch=6)
        i.r(i.pol(curva([(28, 58), (72, 58), (72, 84), (50, 88), (28, 84)])), (206, 194, 168), 3); i.r(i.pol([(24, 40), (76, 40), (76, 48), (24, 48)]), (186, 172, 146), 2); i.r(i.pol([(45, 36), (55, 36), (55, 54), (45, 54)]), LATAO, 2)
    novo("itens", mochila)
    novo("machado", machado); novo("picareta", picareta); novo("martelo", martelo)
    novo("espada", lambda i: lamina(i, 7, 62, ACO, MADEIRA, LATAO))
    novo("adaga", lambda i: lamina(i, 6.5, 38, ACO, MADEIRA, LATAO))
    novo("cimitarra", lambda i: lamina(i, 8, 58, ACO, MADEIRA, LATAO, 17))
    def lanca(i): i.r(i.pol(giro([(47.5, 24), (52.5, 24), (52.5, 100), (47.5, 100)], 45)), MADEIRA, 2); i.r(i.pol(giro([(50, -8), (60, 12), (54, 28), (46, 28), (40, 12)], 45)), ACO, 5, .8)
    novo("lanca", lanca)
    def arco(i): i.por((230, 220, 196), i.fio([(20, 14), (86, 80)], 1.8)); i.r(i.fio(curva([(20, 14), (52, 14), (84, 46), (86, 80), (80, 48), (52, 20)])[:42], 7), MADEIRA, 3); i.r(i.fio([(14, 86), (66, 34)], 3.6), MARFIM, 1.5); i.r(i.pol([(76, 24), (72, 40), (60, 28)]), ACO, 2)
    novo("arco", arco)
    def cajado(i): i.r(i.fio([(18, 90), (62, 36)], 7), MADEIRA, 3); i.r(i.arco(68, 28, 18, -230, 60, 6), LATAO, 2.5); i.r(i.eli(68, 28, 10), (96, 190, 214), 6, .9)
    novo("cajado", cajado)
    novo("pocao", lambda i: pocao(i, (206, 34, 34))); novo("pocao_mana", lambda i: pocao(i, (58, 98, 214))); novo("pocao_veneno", lambda i: pocao(i, (140, 62, 190))); novo("pocao_fogo", lambda i: pocao(i, (232, 126, 30))); novo("pocao_outra", lambda i: pocao(i, (120, 170, 90)))
    novo("bumerangue", banana); novo("glandula", glandula)
    novo("falar", lambda i: (i.r(np.maximum(i.pol(curva([(50, 14), (84, 22), (90, 44), (80, 66), (50, 72), (20, 66), (10, 44), (16, 22)])), i.pol([(26, 60), (46, 66), (22, 90)])), ch=5), [i.por((70, 48, 34), i.eli(x, 44, 5)) for x in (32, 50, 68)]))
    def abrir(i):
        i.r(i.pol([(14, 46), (86, 46), (84, 84), (16, 84)]), MADEIRA, 4); i.r(i.pol(curva([(12, 46), (18, 22), (50, 16), (82, 22), (88, 46)], 10)), (150, 96, 54), 5)
        for x in (24, 70): i.r(i.pol([(x, 20), (x + 6, 20), (x + 6, 84), (x, 84)]), LATAO, 1.5, .5, 1)
        i.r(i.pol([(42, 40), (58, 40), (58, 60), (42, 60)]), LATAO, 3)
    novo("abrir", abrir)
    def forjar(i): i.r(i.pol([(4, 34), (30, 28), (92, 28), (92, 44), (70, 50), (62, 62), (74, 78), (74, 88), (26, 88), (26, 78), (40, 62), (34, 50), (22, 46)]), (150, 156, 170), 5, .6)
    novo("forjar", forjar)
    def ler(i): i.r(i.pol([(8, 22), (46, 28), (46, 84), (8, 76)]), (226, 206, 164), 4); i.r(i.pol([(92, 22), (54, 28), (54, 84), (92, 76)]), (226, 206, 164), 4); i.r(i.pol([(46, 26), (54, 26), (54, 88), (46, 88)]), (130, 66, 44), 2); [i.por((120, 88, 58), i.fio([(16, y), (38, y + 4)], 2.6)) for y in (38, 48, 58)]; [i.por((120, 88, 58), i.fio([(62, y + 4), (84, y)], 2.6)) for y in (38, 48, 58)]
    novo("diario", ler)
    novo("dormir", lambda i: i.r(i.eli(46, 50, 36) * (1 - i.eli(62, 40, 32)), ch=6))
    novo("atravessar", lambda i: (i.r(np.maximum(i.pol([(18, 40), (82, 40), (82, 92), (18, 92)]), i.eli(50, 42, 32)) * (1 - np.maximum(i.pol([(32, 44), (68, 44), (68, 93), (32, 93)]), i.eli(50, 44, 18))), (190, 182, 166), 4), i.por((112, 176, 236), np.maximum(i.pol([(32, 44), (68, 44), (68, 92), (32, 92)]), i.eli(50, 44, 18)) * .55)))
    novo("colher", lambda i: (i.r(i.fio([(50, 92), (50, 46)], 5), (112, 150, 70), 2), i.r(i.pol(curva([(50, 76), (30, 72), (16, 54), (36, 54)])), (128, 176, 78), 4), i.r(i.pol(curva([(50, 68), (70, 64), (84, 46), (64, 46)])), (128, 176, 78), 4), [i.r(i.eli(50 + math.cos(a) * 14, 30 + math.sin(a) * 14, 9), (244, 226, 170), 4, .3, 1.4) for a in np.arange(6) * math.tau / 6], i.r(i.eli(50, 30, 8), (236, 176, 60), 4)))
    novo("poder", lambda i: i.r(i.pol(curva([(52, 6), (60, 30), (80, 44), (80, 72), (62, 92), (38, 92), (20, 72), (22, 50), (36, 56), (40, 30)])), ch=6))
    novo("travar", lambda i: (i.r(np.maximum.reduce([i.arco(50, 50, 28, q * 90 + 14, q * 90 + 76, 7) for q in range(4)])), i.r(i.eli(50, 50, 7)), [i.r(i.pol(giro([(46.5, 6), (53.5, 6), (53.5, 28), (46.5, 28)], q * 90)), ch=2) for q in range(4)]))
    novo("pausa", lambda i: [i.r(i.pol([(x, 18), (x + 18, 18), (x + 18, 82), (x, 82)])) for x in (24, 58)])
    novo("opcoes", roda_dentada)
    novo("relogio", lambda i: (i.r(i.arco(50, 14, 9, 0, 360, 5), LATAO, 2), i.r(i.eli(50, 56, 38), LATAO, 6, .7), i.r(i.eli(50, 56, 29), (232, 214, 170), 3, .2, 1), i.por((60, 36, 24), i.fio([(50, 56), (50, 36)], 4)), i.por((176, 30, 24), i.fio([(50, 56), (64, 64)], 4))))
    novo("moeda", lambda i: (i.r(i.eli(50, 50, 40), (232, 178, 62), 7, .8), i.r(i.pol([(50, 28), (66, 50), (50, 72), (34, 50)]), (190, 128, 36), 3, .6, 1)))
    novo("estrela", lambda i: i.r(i.pol([(50 + math.sin(q * math.pi / 5) * (44 if q % 2 == 0 else 19), 53 - math.cos(q * math.pi / 5) * (44 if q % 2 == 0 else 19)) for q in range(10)]), (250, 206, 74), 6, .6, 3))
    novo("casa", lambda i: (i.r(i.pol([(24, 46), (76, 46), (76, 90), (24, 90)]), (222, 200, 156), 3), i.r(i.pol([(50, 8), (94, 50), (82, 54), (50, 26), (18, 54), (6, 50)]), (134, 84, 50), 3), i.r(i.pol([(50, 26), (78, 50), (22, 50)]), (196, 166, 118), 2, .2, .5), i.por((82, 50, 32), i.pol([(42, 62), (58, 62), (58, 90), (42, 90)]))))
    novo("arvore", lambda i: (i.r(i.pol([(44, 60), (56, 60), (60, 94), (40, 94)]), MADEIRA, 3), i.r(np.maximum.reduce([i.eli(50, 28, 24), i.eli(30, 46, 20), i.eli(70, 46, 20), i.eli(50, 52, 22)]), (104, 142, 66), 10, .3)))
    novo("minerio", lambda i: (i.r(i.pol([(10, 78), (20, 44), (44, 24), (72, 30), (92, 62), (86, 86), (18, 88)]), (146, 140, 134), 7, .4), i.r(i.pol([(40, 40), (54, 34), (60, 48), (46, 56)]), (228, 136, 62), 3, .8, 1), i.r(i.pol([(64, 58), (78, 56), (80, 70), (66, 72)]), (228, 136, 62), 3, .8, 1), i.r(i.pol([(28, 62), (40, 64), (36, 76), (24, 74)]), (228, 136, 62), 3, .8, 1)))
    novo("arco_pedra", lambda i: i.r(np.maximum(i.pol([(14, 40), (86, 40), (86, 92), (14, 92)]), i.eli(50, 42, 36)) * (1 - np.maximum(i.pol([(32, 46), (68, 46), (68, 93), (32, 93)]), i.eli(50, 46, 18))), (196, 188, 172), 5))
    novo("placa", lambda i: (i.r(i.pol([(46, 30), (54, 30), (54, 94), (46, 94)]), MADEIRA, 2), i.r(i.pol([(14, 16), (78, 16), (92, 33), (78, 50), (14, 50)]), (176, 122, 72), 4)))
    novo("salvar", lambda i: (i.r(i.fio([(18, 86), (40, 60)], 5), (90, 62, 40), 2), i.r(i.pol(curva([(28, 74), (36, 44), (58, 20), (88, 8), (82, 38), (62, 64), (38, 74)])), ch=5), i.por((130, 110, 84), i.fio([(32, 72), (76, 22)], 2.4))))
    novo("sair", lambda i: (i.r(i.pol([(14, 12), (60, 12), (60, 88), (14, 88)]), (150, 96, 54), 5), i.r(i.eli(50, 52, 4), LATAO, 2), i.r(i.pol([(58, 42), (74, 42), (74, 28), (96, 50), (74, 72), (74, 58), (58, 58)]), ch=3)))
    novo("tesoura", lambda i: i.r(i.pol([(50, 6), (92, 50), (50, 94), (8, 50)]), ch=6))
    novo("material", lambda i: (i.r(i.pol(curva([(20, 60), (30, 34), (56, 24), (80, 42), (82, 70), (60, 86), (32, 82)], 5)), (178, 166, 150), 8, .5)))
    novo("grimorio", lambda i: (i.r(i.pol([(18, 10), (82, 10), (82, 90), (18, 90)]), (86, 48, 110), 5), i.r(i.pol([(18, 10), (28, 10), (28, 90), (18, 90)]), LATAO, 2, .6, 1), i.r(i.pol([(56, 28), (72, 50), (56, 72), (40, 50)]), LATAO, 4, .8)))
    novo("armadura", lambda i: i.r(i.pol(curva([(26, 14), (40, 22), (60, 22), (74, 14), (92, 30), (78, 48), (76, 86), (50, 92), (24, 86), (22, 48), (8, 30)], 8)), (160, 166, 178), 7, .7))
    novo("anel", lambda i: (i.r(i.arco(50, 62, 26, 0, 360, 9), LATAO, 4, .8), i.r(i.pol([(50, 8), (66, 22), (50, 42), (34, 22)]), (96, 176, 214), 5, .9)))
    novo("bota", lambda i: i.r(i.pol(curva([(30, 10), (58, 10), (56, 52), (84, 68), (90, 86), (28, 88), (26, 50)], 8)), (150, 98, 58), 6))
    novo("elmo", lambda i: (i.r(i.pol(curva([(50, 14), (78, 26), (86, 56), (82, 88), (62, 90), (58, 66), (42, 66), (38, 90), (18, 88), (14, 56), (22, 26)])), ACO, 9, .9), i.r(i.pol([(46, 40), (54, 40), (55, 74), (45, 74)]), ACO, 3, .9), i.por((22, 20, 28), i.pol([(24, 50), (44, 54), (43, 62), (25, 60)])), i.por((22, 20, 28), i.pol([(76, 50), (56, 54), (57, 62), (75, 60)])), i.r(i.pol(curva([(46, 4), (74, 6), (92, 30), (90, 48), (76, 26), (50, 18)])), (176, 52, 46), 5, .5)))
    novo("capuz", lambda i: (i.r(i.pol(curva([(46, 6), (74, 20), (84, 54), (92, 90), (50, 94), (8, 90), (16, 54), (26, 22)])), (120, 78, 48), 9, .4), i.por((20, 16, 20), i.pol(curva([(50, 26), (68, 40), (70, 66), (50, 80), (30, 66), (32, 40)]))), i.r(i.pol([(30, 80), (70, 80), (66, 90), (34, 90)]), (84, 54, 36), 3, .4)))
    novo("flecha", lambda i: (i.r(i.fio([(16, 84), (72, 28)], 4.5), MADEIRA, 2), i.r(i.pol([(90, 10), (82, 40), (60, 18)]), ACO, 4, .8), i.r(i.pol([(10, 78), (28, 60), (34, 70), (30, 72), (22, 90)]), MARFIM, 3)))
    novo("frio", lambda i: [i.r(i.fio([giro([(50, 10)], q * 60)[0], (50, 50)], 6), (206, 232, 250), 2, .4, 1.6) for q in range(6)] + [i.r(i.fio([giro([(40, 18)], q * 60)[0], giro([(50, 28)], q * 60)[0], giro([(60, 18)], q * 60)[0]], 5), (206, 232, 250), 2, .4, 1) for q in range(6)])
    def sol(i): [i.r(i.pol(giro([(50, 4), (57, 24), (43, 24)], q * 45)), (246, 186, 74), 2) for q in range(8)]; i.r(i.eli(50, 50, 22), (252, 206, 96), 8, .5)
    novo("limpo", sol)
    novo("noite", lambda i: (i.r(i.eli(44, 52, 34) * (1 - i.eli(60, 42, 30)), (226, 230, 242), 6), i.r(i.pol([(76, 14), (80, 24), (90, 28), (80, 32), (76, 42), (72, 32), (62, 28), (72, 24)]), (226, 230, 242), 2)))
    novo("nublado", lambda i: nuvem(i, y=6))
    novo("chuva", lambda i: (nuvem(i, (160, 178, 206), -8), [i.r(i.fio([(x, 70), (x - 6, 86)], 5), (96, 160, 226), 2, .4, 1.4) for x in (34, 52, 70)]))
    novo("neblina", lambda i: [i.r(i.fio([(x0, y), (x0 + 18, y - 4), (x0 + 38, y + 3), (x1, y)], 7), (204, 210, 220), 3) for x0, x1, y in ((18, 78, 26), (28, 90, 44), (12, 72, 62), (26, 84, 80))])
    novo("vento", lambda i: (i.r(i.fio([(10, 44), (60, 44)], 7), ch=3), i.r(i.arco(60, 30, 14, 90, -130, 7), ch=3), i.r(i.fio([(18, 62), (72, 62)], 7), ch=3), i.r(i.arco(72, 75, 13, -90, 130, 7), ch=3), i.r(i.fio([(14, 78), (48, 78)], 7), ch=3)))
    novo("outono", folha); d["inverno"] = d["frio"]
    novo("primavera", lambda i: ([i.r(i.eli(50 + math.cos(a) * 21, 50 + math.sin(a) * 21, 16), (240, 164, 190), 7, .3, 1.8) for a in np.arange(5) * math.tau / 5 - math.pi / 2], i.r(i.eli(50, 50, 11), (250, 208, 90), 5)))
    d["verao"] = d["limpo"]
    novo("cadeado", lambda i: (i.r(i.arco(50, 40, 20, 180, 360, 8)), i.r(i.pol([(22, 42), (78, 42), (78, 90), (22, 90)]), LATAO, 5), i.por((50, 30, 20), i.eli(50, 62, 7)), i.por((50, 30, 20), i.pol([(47, 62), (53, 62), (55, 78), (45, 78)]))))
    novo("correr", lambda i: [i.r(i.pol([(x, 16), (x + 30, 50), (x, 84), (x - 12, 84), (x + 16, 50), (x - 12, 16)])) for x in (26, 54)])
    novo("trocar", lambda i: (i.r(i.pol([(12, 26), (62, 26), (62, 12), (90, 34), (62, 56), (62, 42), (12, 42)])), i.r(i.pol([(88, 58), (38, 58), (38, 44), (10, 66), (38, 88), (38, 74), (88, 74)]))))
    return d

# ---------------------------------------------------------------- um sprite por material
def _tom(c, k): return tuple(int(min(255, max(0, v * k))) for v in c)
def m_tora(i, c):
    i.r(i.pol([(8, 60), (66, 26), (86, 58), (28, 92)]), _tom(c, .72), 9, .4); i.r(i.eli(18, 76, 17, 19), _tom(c, 1.45), 4, .3, 1.4)
    for r in (11, 5): i.por(_tom(c, .8), i.eli(18, 76, r, r * 1.1) * (1 - i.eli(18, 76, r - 2.4, (r - 2.4) * 1.1)))
    i.r(i.pol([(54, 32), (62, 12), (74, 14), (68, 34)]), _tom(c, .8), 3); [i.por(_tom(c, .45), i.fio([(38 + q * 14, 74 - q * 9), (54 + q * 14, 64 - q * 9)], 2) * .8) for q in range(3)]
def m_minerio(i, c):
    i.r(i.pol([(8, 78), (16, 46), (38, 24), (70, 28), (92, 58), (88, 84), (20, 90)]), (112, 106, 108), 9, .35)
    for l in ([(30, 44), (46, 34), (56, 48), (40, 60)], [(62, 52), (78, 50), (82, 66), (66, 72)], [(26, 66), (42, 68), (38, 82), (24, 80)]): i.r(i.pol(l), _tom(c, 1.2), 4, 1.2, 1.4)
def m_pedra(i, c):
    i.r(i.pol([(12, 76), (20, 44), (46, 22), (76, 34), (90, 66), (76, 88), (26, 90)]), c, 9, .4); i.por(_tom(c, .55), i.fio([(46, 24), (54, 50), (40, 66)], 2.4) * .7); i.por(_tom(c, .55), i.fio([(54, 50), (76, 60)], 2.4) * .7)
def m_fibra(i, c):
    for q in range(-3, 4): i.r(i.fio([(50 + q * 5, 92), (50 + q * 4, 54), (50 + q * 11, 14)], 5), _tom(c, 1 + (q % 2) * .18), 2, .4, 1.6)
    i.r(i.pol([(30, 50), (70, 50), (68, 62), (32, 62)]), (138, 84, 46), 3)
def m_cristal(i, c):
    for l in ([(50, 4), (66, 24), (62, 84), (40, 84), (36, 24)], [(24, 36), (36, 48), (40, 88), (22, 84), (14, 50)], [(78, 40), (88, 54), (80, 88), (60, 88), (66, 52)]): i.r(i.pol(l), c, 7, 1.1)
def m_erva(i, c):
    i.r(i.fio([(50, 94), (50, 30)], 5), _tom(c, .7), 2)
    for y, k in ((74, 1.0), (54, .85), (34, .65)):
        for sg in (-1, 1): i.r(i.pol(curva([(50, y), (50 + sg * 18 * k, y - 18 * k), (50 + sg * 40 * k, y - 20 * k), (50 + sg * 24 * k, y - 2)])), c, 5, .4)
    i.r(i.pol(curva([(50, 38), (40, 22), (50, 6), (60, 22)])), _tom(c, 1.2), 4)
def m_cogu(i, c):
    i.r(i.pol(curva([(40, 50), (60, 50), (64, 90), (36, 90)])), (232, 216, 186), 6, .3); i.r(i.pol(curva([(8, 54), (20, 22), (50, 10), (80, 22), (92, 54), (50, 62)])), c, 11, .7)
    [i.r(i.eli(x, y, r), (246, 236, 214), 3, .3, .6) for x, y, r in ((34, 32, 7), (62, 26, 6), (74, 46, 6), (48, 48, 5))]
def m_gota(i, c): i.r(i.pol(curva([(50, 8), (66, 40), (76, 66), (62, 90), (38, 90), (24, 66), (34, 40)])), c, 13, 1.2); i.por((255, 255, 255), nd.gaussian_filter(i.eli(40, 58, 4, 10), S) * .7)
def m_flor(i, c):
    i.r(i.fio([(50, 94), (50, 50)], 5), (84, 128, 62), 2); i.r(i.pol(curva([(50, 82), (70, 78), (82, 62), (62, 64)])), (104, 152, 72), 4)
    for a in np.arange(6) * math.tau / 6: i.r(i.eli(50 + math.cos(a) * 20, 36 + math.sin(a) * 20, 13), c, 6, .5, 1.8)
    i.r(i.eli(50, 36, 10), (250, 208, 90), 5)
def m_cacto(i, c):
    i.r(i.eli(50, 66, 28, 26), (92, 140, 84), 11, .4); [i.por((226, 236, 200), i.fio([(x, y), (x + 2, y - 6)], 2)) for x, y in ((34, 62), (50, 58), (66, 62), (42, 76), (58, 76))]
    for a in range(-2, 3): i.r(i.pol(giro([(50, 8), (57, 26), (50, 44), (43, 26)], a * 26, (50, 44))), c, 4, .7, 1.8)
def m_presa(i, c): i.r(i.pol(curva([(20, 26), (38, 14), (52, 30), (62, 56), (86, 84), (54, 82), (30, 58)])), c, 9, .8); i.r(i.pol([(16, 30), (38, 10), (46, 20), (24, 40)]), _tom(c, .55), 4)
def m_garra(i, c):
    for q in range(3): i.r(i.pol(curva([(22 + q * 20, 20 + q * 4), (34 + q * 20, 18 + q * 4), (40 + q * 20, 52), (30 + q * 20, 90), (28 + q * 20, 54)])), _tom(c, 1.3), 5, 1.1)
    i.r(i.pol(curva([(10, 20), (30, 8), (72, 12), (88, 26), (60, 36), (24, 34)])), (150, 104, 62), 6)
def m_escama(i, c):
    for x, y in ((30, 30), (66, 30), (48, 56), (22, 66), (76, 66)): i.r(i.pol(curva([(x - 16, y - 14), (x + 16, y - 14), (x + 13, y + 8), (x, y + 24), (x - 13, y + 8)])), _tom(c, .85 + (x % 3) * .12), 7, 1.0)
def m_couro(i, c):
    i.r(i.pol(curva([(14, 14), (36, 24), (64, 24), (86, 14), (80, 42), (90, 66), (72, 74), (66, 92), (50, 80), (34, 92), (28, 74), (10, 66), (20, 42)], 8)), c, 7, .3); i.por(_tom(c, 1.35), i.pol(curva([(36, 36), (64, 36), (66, 64), (50, 70), (34, 64)])) * .45)
def m_pena(i, c):
    i.r(i.pol(curva([(22, 80), (28, 44), (56, 16), (90, 6), (82, 40), (58, 70), (34, 84)])), c, 7, .6); i.r(i.fio([(10, 94), (34, 68), (78, 18)], 3.6), _tom(c, .5), 1.5, .4, .8); [i.por(_tom(c, .5), i.fio([a, b], 2) * .7) for a, b in (((44, 58), (62, 60)), ((58, 42), (76, 42)), ((34, 66), (36, 48)))]
def m_carne(i, c):
    i.r(i.fio([(66, 66), (88, 88)], 9), (238, 226, 204), 4); i.r(i.eli(90, 82, 7), (238, 226, 204), 3); i.r(i.eli(82, 91, 7), (238, 226, 204), 3)
    i.r(i.pol(curva([(18, 20), (48, 10), (74, 34), (76, 66), (52, 76), (22, 58)])), c, 13, .6); i.por((250, 226, 200), i.arco(44, 40, 18, 150, 290, 4) * .7)
def m_runa(i, c):
    i.r(i.pol([(22, 16), (50, 6), (78, 16), (84, 78), (62, 94), (34, 94), (16, 78)]), (84, 80, 92), 8, .5); t = i.fio([(50, 24), (50, 76)], 5); t = np.maximum.reduce([t, i.fio([(50, 28), (68, 42), (50, 54)], 5), i.fio([(50, 54), (34, 66)], 5)])
    i.por(c, nd.gaussian_filter(t, S * 2.4) * .8); i.por(_tom(c, 1.25), t)
def m_gema(i, c):
    i.r(i.pol([(28, 18), (72, 18), (92, 42), (50, 92), (8, 42)]), c, 8, 1.2); i.por(_tom(c, 1.4), i.pol([(36, 24), (64, 24), (70, 42), (30, 42)]) * .8); i.por(_tom(c, .6), i.pol([(30, 44), (50, 86), (12, 44)]) * .45)
def m_essencia(i, c):
    i.r(i.eli(50, 54, 36), _tom(c, .8), 16, .9); i.por((255, 250, 226), nd.gaussian_filter(i.eli(50, 54, 13), S * 3)); i.r(i.arco(50, 54, 44, 200, 340, 5), LATAO, 2, .8); i.r(i.arco(50, 54, 44, 20, 160, 5), (206, 214, 226), 2, .8)
def m_frasco(i, c):
    i.r(i.pol(curva([(43, 36), (57, 36), (60, 46), (76, 62), (76, 80), (62, 91), (38, 91), (24, 80), (24, 62), (40, 46)])), _tom(c, .78), 7, 1.0)
    i.por((30, 36, 48), nd.gaussian_filter(i.eli(51, 70, 17, 13), S * 2) * .55); i.por((255, 255, 255), nd.gaussian_filter(i.eli(34, 66, 3.6, 10), S) * .9); i.por((255, 255, 255), i.eli(62, 82, 2.4) * .6)
    i.r(i.pol([(41, 22), (59, 22), (59, 38), (41, 38)]), _tom(c, .8), 4, .9); i.r(i.pol([(37, 18), (63, 18), (63, 27), (37, 27)]), c, 2, .8)
def m_pata(i, c):
    i.r(i.pol(curva([(38, 20), (62, 20), (64, 50), (74, 74), (60, 92), (38, 92), (26, 76), (36, 50)])), _tom(c, .66), 11, .35)
    i.r(i.eli(50, 76, 13, 9), (232, 172, 164), 4, .3, .6); [i.r(i.eli(x, y, 5, 6), (232, 172, 164), 3, .3, .6) for x, y in ((35, 60), (50, 56), (65, 60))]
    i.r(i.pol([(35, 10), (65, 10), (66, 28), (34, 28)]), LATAO, 4, .9); i.r(i.arco(50, 8, 7, 0, 360, 3.4), LATAO, 1.5, .8)
def m_corrente(i, c):
    for q in range(4):
        x, y = 20 + q * 20, 80 - q * 20
        i.r(np.clip(i.pol(giro([(x - 15, y - 9), (x + 15, y - 9), (x + 15, y + 9), (x - 15, y + 9)], -45, (x, y))) - i.pol(giro([(x - 8.5, y - 3.4), (x + 8.5, y - 3.4), (x + 8.5, y + 3.4), (x - 8.5, y + 3.4)], -45, (x, y))), 0, 1), _tom(c, 1.0 if q % 2 else .78), 4, 1.0, 1.8)
def m_la(i, c):
    for x, y, r in ((30, 62, 20), (70, 62, 20), (50, 72, 21), (36, 40, 18), (64, 40, 18), (50, 52, 22)): i.r(i.eli(x, y, r), c, 11, .35, 1.4)
    for x, y in ((38, 44), (62, 46), (50, 66), (30, 66), (70, 68)): i.por(_tom(c, .66), i.arco(x, y, 6, 20, 290, 2.2) * .8)
def m_barra(i, c):
    for x, y in ((8, 40), (34, 40), (21, 14)):
        i.r(i.pol([(x + 8, y), (x + 40, y), (x + 50, y + 34), (x, y + 34)]), c, 6, .9); i.r(i.pol([(x + 12, y + 4), (x + 36, y + 4), (x + 39, y + 13), (x + 10, y + 13)]), _tom(c, 1.25), 2, .5, .6)
def m_gosma(i, c):
    i.r(i.pol(curva([(50, 14), (72, 32), (80, 58), (94, 78), (76, 90), (50, 86), (24, 92), (6, 78), (20, 56), (28, 32)])), c, 14, 1.0); i.por((255, 255, 255), nd.gaussian_filter(i.eli(38, 40, 5, 9), S) * .8)
    i.r(i.eli(62, 62, 6), _tom(c, 1.5), 3, .5, .6); i.r(i.eli(44, 72, 4), _tom(c, 1.5), 3, .5, .6)
def m_rosa(i, c):
    i.r(i.fio([(50, 96), (50, 56)], 5), (84, 128, 62), 2); i.r(i.pol(curva([(50, 86), (72, 82), (84, 64), (62, 68)])), (104, 152, 72), 4)
    i.r(i.pol(curva([(50, 6), (78, 16), (84, 40), (68, 62), (50, 66), (32, 62), (16, 40), (22, 16)])), _tom(c, .82), 9, .5)
    i.r(i.pol(curva([(50, 14), (68, 22), (68, 42), (50, 52), (32, 42), (32, 22)])), c, 7, .6, 1.6); i.por(_tom(c, .5), i.arco(50, 32, 8, 0, 300, 3)); i.por(_tom(c, .55), i.arco(50, 34, 17, 20, 170, 2.6))
def m_lirio(i, c):
    i.r(i.fio([(50, 96), (50, 56)], 5), (84, 128, 62), 2)
    for a in (-66, 66, -34, 34, 0): i.r(i.pol(giro(curva([(50, 4), (61, 28), (50, 60), (39, 28)]), a, (50, 60))), c, 5, .5, 1.8)
    for a in (-16, 0, 16): i.r(i.fio(giro([(50, 58), (50, 30)], a, (50, 60)), 2.6), (240, 190, 70), 1, .4, .6)
FORMA_CLASSE = {"madeira": m_tora, "metal": m_minerio, "pedra": m_pedra, "fibra": m_fibra, "cristal": m_cristal, "planta": m_erva, "osso": m_presa, "pele": m_couro, "couro": m_couro, "pena": m_pena, "carne": m_carne, "liquido": lambda i, c: pocao(i, c), "vidro": m_frasco, "runa": m_runa, "gema": m_gema, "essencia": m_essencia}
def materiais():
    d = json.load(open(os.path.join(AQUI, "dados/materiais.json"))); r = {}
    for k, v in d.items():
        f = FORMA_CLASSE.get(v.get("classe", v.get("tipo", "")), m_pedra)
        for q, g in (("cogumelo", m_cogu), ("resina", m_gota), ("flor", m_flor), ("cacto", m_cacto), ("garra", m_garra), ("escama", m_escama), ("pe_coelho", m_pata), ("corrente", m_corrente), ("la_", m_la), ("pelo_", m_la), ("gosma", m_gosma), ("chipre", m_barra), ("rosa", m_rosa), ("lirio", m_lirio), ("anemona", m_flor), ("narciso", m_flor),
            ("bananarangue", lambda i, c: banana(i)), ("gosma_viva", lambda i, c: pocao(i, c))):
            if k.startswith(q): f = g
        c = v["cor"].lstrip("#"); r["m_" + k] = (f, tuple(int(c[q:q + 2], 16) for q in (0, 2, 4)))
    return r

PAPEL_ACESO = (222, 186, 120)
def pecas_soltas():
    """nome -> [como pinta, tamanho do ponto]. O ponto é escolhido para dar uns dois pontos de tela no tamanho em que a peça aparece."""
    return {"botao": [ataque_placa, 3], "botao_p": [hexa_placa, 4], "botao_e": [escudo_placa, 4], "botao_q": [lambda: quadrada(144, 6, 15), 4],
        "casa": [lambda: quadrada(128, 4, 10, False, (92, 88, 96), (30, 30, 42), .92, False), 3], "casa_aro": [so_aro, 3], "casa_sel": [cantoneiras, 3],
        "losango": [lambda: losango(192, 6), 3], "losango_p": [lambda: losango(112, 5, False), 3], "quadro": [lambda: quadrada(128, 5, 12), 3],
        "fatia": [fatia_peca, 3], "fatia_aro": [lambda: fatia_peca(borda=True), 3], "miolo": [miolo_roda, 3],
        "placa": [placa, 2], "placa_sel": [lambda: placa(96, 3, PAPEL_ACESO, 1.0, (255, 220, 140), True), 2], "placa_off": [lambda: placa(96, 3, (34, 32, 38), .70, (96, 80, 58)), 2],
        "folha": [lambda: placa(96, 3, (206, 172, 114), 1.0, LATAO_ESC, True), 2], "cova": [lambda: placa(96, 2, (12, 12, 18), .80, (84, 66, 42)), 2],
        "painel": [painel, 2], "mapa": [mapa, 3], "norte": [norte, 2], "mostrador": [mostrador, 3],
        "analog": [analog, 3], "pino": [pino, 3], "mira": [mira, 3], "brilho": [brilho, 0], "seta": [seta, 2],
        "estrela": [lambda: estrela("cheia"), 0], "estrela_meia": [lambda: estrela("meia"), 0], "estrela_vazia": [lambda: estrela("vazia"), 0]}

ESTICA = {"placa": 20, "placa_sel": 20, "placa_off": 20, "folha": 20, "cova": 20, "painel": 40}
def esticavel(im, m):
    """O miolo e os lados viram uma linha só repetida: a moldura estica sem emenda e sem borrar o ponto."""
    a = np.asarray(im).copy(); h, w = a.shape[:2]
    a[:, m:w - m] = a[:, m:w - m].mean(1, keepdims=True); a[m:h - m, :] = a[m:h - m, :].mean(0, keepdims=True)
    return Image.fromarray(a, "RGBA")

def fazer(nome):
    if nome.startswith("i_"): i = Icone(); desenhos()[nome[2:]](i); return pix(i.pronto(), 3, 16, .5)
    if nome.startswith("m_"): f, c = materiais()[nome]; i = Icone(); f(i, c); return pix(i.pronto(), 3, 16, .5)
    f, p = pecas_soltas()[nome]
    im = pix(f(), p) if p else f()
    return esticavel(im, ESTICA[nome]) if nome in ESTICA else im

def montar():
    os.makedirs(SAI, exist_ok=True)
    d = desenhos(); vistos = {}; ic = {}
    for nome, f in d.items(): ic[nome] = vistos.setdefault(id(f), nome)
    nomes = list(pecas_soltas()) + ["i_" + n for n in vistos.values()] + list(materiais())
    with Pool(os.cpu_count()) as p: pecas = dict(zip(nomes, p.map(fazer, nomes, 1)))
    W = 1536; x = y = h = 0; pos = {}
    for nome, im in sorted(pecas.items(), key=lambda p: (-p[1].height, p[0])):
        w, a = im.width + 8, im.height + 8
        if x + w > W: x, y, h = 0, y + h, 0
        pos[nome] = (x + 4, y + 4); x += w; h = max(h, a)
    H = 4 * math.ceil((y + h) / 4)
    f = Image.new("RGBA", (W, H))
    dados = {}
    for nome, im in pecas.items(): f.paste(im, pos[nome]); dados[nome] = [*pos[nome], im.width, im.height]
    for nome, de in ic.items(): dados["i_" + nome] = dados["i_" + de]
    # Cor sangrada para fora do recorte: reduzir a folha não escurece a borda.
    a = np.asarray(f).copy(); vazio = a[..., 3] < 3
    iy, ix = nd.distance_transform_edt(vazio, return_distances=False, return_indices=True); a[..., :3] = a[..., :3][iy, ix]
    Image.fromarray(a).save(os.path.join(SAI, "hud_folha.png"))
    json.dump(dados, open(os.path.join(AQUI, "dados/hud.json"), "w"), separators=(",", ":"))
    print("folha", W, H, len(dados), "peças")

if __name__ == "__main__": montar()
