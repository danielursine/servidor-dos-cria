#!/usr/bin/env python3
"""Pinta as peças da interface: latão, couro escuro, pergaminho rasgado e ícones, tudo numa folha só.
Uso: python3 ferramentas/pintar_hud.py     (precisa de pillow, numpy e scipy)
Saída: recursos/texturas/hud/hud_folha.png, hud_roda.png, hud_fatia.png e dados/hud.json (onde está cada peça)."""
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
ACO = (176, 182, 192); MADEIRA = (126, 78, 44)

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

# ---------------------------------------------------------------- peças
def couro(t, m, cor=COURO, sem=3, alfa=0.90, luz=0.5):
    x, y = coords(t); gr = grao(t.h, t.w, sem, ((90, .5), (24, .3), (5, .35)))
    k = 1 + gr * .55 + luz * (0.5 - y / (t.h / S)) * .8
    t.por(np.clip(np.asarray(cor) * k[..., None], 0, 255), m * alfa)

def botao(n, aro):
    t = Tela(n); x, y = coords(t); c = n / 2; r = np.hypot(x - c, y - c); R = c - 3
    couro(t, macio(R - r))
    t.por((0, 0, 0), macio(R - aro - r) * np.clip((r - (R - aro * 4)) / (aro * 3), 0, 1) * .5)
    t.relevo(macio(R - r) * macio(r - (R - aro)), LATAO, aro * .5, sem=5, contorno=1.4)
    fino = max(1.0, aro * .26)
    t.relevo(macio(R - aro * 1.75 - r) * macio(r - (R - aro * 1.75 - fino)), LATAO_ESC, fino, .5, contorno=0)
    return t.pronto()

def losango_d(x, y, cx, cy, a, b=None): return (1 - (np.abs(x - cx) / a + np.abs(y - cy) / (b or a))) * a * .7071

def losango(n, aro, pontas=True):
    t = Tela(n); x, y = coords(t); c = n / 2; R = c - (n * .035)
    d = losango_d(x, y, c, c, R)
    couro(t, macio(d), sem=9)
    t.relevo(macio(d) * macio(aro - d), LATAO, aro * .5, sem=11, contorno=1.4)
    t.relevo(macio(d - aro * 1.9) * macio(aro * 2.25 - d), LATAO_ESC, 1, .4, contorno=0)
    if pontas:
        k = n * .085
        for px, py in ((c, n * .035 + k), (c, n - n * .035 - k), (n * .035 + k, c), (n - n * .035 - k, c)):
            t.relevo(macio(losango_d(x, y, px, py, k)), LATAO, k * .4, 1.2, sem=13, contorno=1.2)
    return t.pronto()

def ret_d(x, y, x0, y0, x1, y1, r):
    qx = np.abs(x - (x0 + x1) / 2) - (x1 - x0) / 2 + r; qy = np.abs(y - (y0 + y1) / 2) - (y1 - y0) / 2 + r
    return r - (np.hypot(np.maximum(qx, 0), np.maximum(qy, 0)) + np.minimum(np.maximum(qx, qy), 0))

def placa(n, aro=2.6, raio=11, cor=COURO, alfa=.90, aro_cor=LATAO, dentro=False, cantos=True, m0=3):
    t = Tela(n); x, y = coords(t); d = ret_d(x, y, m0, m0, n - m0, n - m0, raio)
    if cantos:      # canto mordido, como moldura antiga
        for cx in (m0, n - m0):
            for cy in (m0, n - m0): d = np.minimum(d, np.hypot(x - cx, y - cy) - raio * .62)
    couro(t, macio(d), cor, sem=17, alfa=alfa, luz=.35)
    t.por((0, 0, 0), macio(d) * np.clip(1 - d / 9, 0, 1) * .4)
    t.relevo(macio(d) * macio(aro - d), aro_cor, aro * .5, sem=19, contorno=1.2)
    if dentro: t.relevo(macio(d - aro * 2) * macio(aro * 2 + 1 - d), LATAO_ESC, 1, .4, contorno=0)
    return t.pronto()

def pergaminho_cor(h, w, sem=21, base=PERG):
    g = grao(h, w, sem, ((150, .5), (50, .35), (14, .2), (3, .10)))
    c = np.asarray(base, float) * (1 + g * .34)[..., None]
    mancha = np.clip(ruido(h, w, 90, sem + 9) * 2 - .25, 0, 1)
    return c + (np.array([128, 86, 44.]) - c) * (mancha * .45)[..., None]

def painel(n=256):
    """Moldura grande dos menus: pergaminho com beira queimada, régua de latão e losango em cada canto."""
    t = Tela(n); x, y = coords(t); d = ret_d(x, y, 6, 6, n - 6, n - 6, 10)
    m = macio(d); c = pergaminho_cor(t.h, t.w)
    c = c * (1 - .50 * np.clip(1 - d / 34, 0, 1) ** 1.6)[..., None]
    t.por(np.clip(c, 0, 255), m)
    t.relevo(macio(d) * macio(5.0 - d), LATAO, 2.6, sem=23, contorno=2)
    t.relevo(macio(d - 9) * macio(10.4 - d), LATAO_ESC, 1, .4, contorno=0)
    for cx in (19, n - 19):
        for cy in (19, n - 19):
            q = losango_d(x, y, cx, cy, 16)
            t.relevo(macio(q), LATAO, 4, 1.1, sem=25, contorno=1.8)
            t.relevo(macio(losango_d(x, y, cx, cy, 8.5)), (52, 28, 24), 2, .5, sem=26, contorno=.8)
    t.sombra(m, 6, 3, .5)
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
    t = Tela(n); x, y = coords(t); c = n / 2; r = np.hypot(x - c, y - c); R = c - 3
    couro(t, macio(R - r), alfa=.50)
    t.relevo(macio(R - r) * macio(r - (R - 4.5)), LATAO, 2.2, sem=47, contorno=1.2)
    t.por((150, 120, 80), macio(R * .62 - r) * macio(r - (R * .62 - 1.4)) * .5)
    for px, py in ((c, 19), (c, n - 19), (19, c), (n - 19, c)): t.relevo(macio(losango_d(x, y, px, py, 9)), LATAO_ESC, 3, .7, contorno=1)
    return t.pronto()

def pino(n=112):
    t = Tela(n); x, y = coords(t); c = n / 2; r = np.hypot(x - c, y - c); R = c - 5
    t.relevo(macio(R - r), (196, 188, 172), 14, .25, contorno=2)
    t.por((92, 84, 74), macio(R - 9 - r) * .20)
    t.sombra(macio(R - r), 5, 3, .5)
    return t.pronto()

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

# ---------------------------------------------------------------- roda de itens
def roda(n=720, k=8):
    """Oito fatias de pergaminho entre dois aros de latão, com o miolo de couro."""
    t = Tela(n); x, y = coords(t); c = n / 2; r = np.hypot(x - c, y - c); R = c - 16; r0 = 118
    a = (np.degrees(np.arctan2(y - c, x - c)) + 90 + 180 / k) % (360 / k)
    borda = np.minimum(a, 360 / k - a) / 180 * math.pi * r
    anel = macio(R - r) * macio(r - r0)
    cor = pergaminho_cor(t.h, t.w, 61, (196, 164, 114))
    dd = np.minimum(np.minimum(R - r, r - r0), borda)
    cor = cor * (1 - .62 * np.clip(1 - dd / 30, 0, 1) ** 1.5)[..., None]
    t.por(np.clip(cor, 0, 255), anel * .95)
    couro(t, macio(r0 - r), sem=63, alfa=.93)
    t.relevo(anel * macio(2.6 - borda), LATAO, 1.4, .8, sem=65, contorno=1.2)
    for ri, lg in ((R, 8), (r0 + 4, 7)): t.relevo(macio(ri - r) * macio(r - ri + lg), LATAO, lg * .5, sem=67, contorno=2)
    t.relevo(macio(R - 14 - r) * macio(r - R + 15.6), LATAO_ESC, 1, .4, contorno=0)
    for q in range(k):
        g = math.radians(q * 360 / k + 180 / k); px, py = c + math.sin(g) * (R - 4), c - math.cos(g) * (R - 4)
        t.relevo(macio(losango_d(x, y, px, py, 15)), LATAO, 4, 1.1, sem=69, contorno=2); t.relevo(macio(losango_d(x, y, px, py, 7)), (70, 30, 26), 2, .6, contorno=.6)
    return t.pronto()

def fatia(n=720, k=8):
    """Só a fatia de cima, acesa: gira por cima da roda para marcar a escolha."""
    t = Tela(n); x, y = coords(t); c = n / 2; r = np.hypot(x - c, y - c); R = c - 26; r0 = 126
    ang = np.degrees(np.arctan2(x - c, c - y)); b = (180 / k - np.abs(ang)) / 180 * math.pi * r - 3
    d = np.minimum(np.minimum(R - r, r - r0), b)
    t.por((255, 206, 104), macio(d) * (.20 + .60 * np.clip(1 - d / 34, 0, 1) ** 2))
    t.relevo(macio(d) * macio(4.6 - d), (255, 214, 120), 2.2, 1.2, contorno=0)
    im = t.pronto(); return im.crop((n // 2 - 150, 0, n // 2 + 150, 260))

def pecas_soltas():
    return {"botao": lambda: botao(256, 8), "botao_p": lambda: botao(160, 6), "losango": lambda: losango(192, 5), "losango_p": lambda: losango(112, 4, False), "quadro": lambda: placa(128, 4, 9, dentro=True), "placa": lambda: placa(96, 2.6, 9),
        "placa_sel": lambda: placa(96, 4.2, 9, (84, 48, 22), 1.0, (250, 200, 100)), "placa_off": lambda: placa(96, 2, 9, (58, 48, 42), .75, (112, 92, 66)), "folha": lambda: placa(96, 2, 7, (188, 154, 104), .55, (120, 84, 44)), "painel": lambda: painel(), "mapa": lambda: mapa(), "norte": lambda: norte(),
        "mostrador": lambda: mostrador(), "coracao": lambda: coracao(64, (206, 26, 30), .9), "coracao_vazio": lambda: coracao(64, (44, 30, 30), .1, (122, 98, 66)), "coracao_perde": lambda: coracao(64, (244, 234, 222), .5),
        "analog": lambda: analog(), "pino": lambda: pino(), "mira": lambda: mira(), "brilho": lambda: brilho(), "seta": lambda: seta()}

def fazer(nome):
    if nome == "hud_roda": return roda()
    if nome == "hud_fatia": return fatia()
    if nome.startswith("i_"): i = Icone(); desenhos()[nome[2:]](i); return i.pronto()
    return pecas_soltas()[nome]()

def montar():
    os.makedirs(SAI, exist_ok=True)
    d = desenhos(); vistos = {}; ic = {}
    for nome, f in d.items(): ic[nome] = vistos.setdefault(id(f), nome)
    nomes = ["hud_roda", "hud_fatia"] + list(pecas_soltas()) + ["i_" + n for n in vistos.values()]
    with Pool(os.cpu_count()) as p: pecas = dict(zip(nomes, p.map(fazer, nomes, 1)))
    for n in nomes[:2]: pecas.pop(n).save(os.path.join(SAI, n + ".png"))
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
