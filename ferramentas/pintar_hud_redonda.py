#!/usr/bin/env python3
"""Peças da HUD redonda: disco azul-noite, fio fino de latão e desenho em marfim. Lisas, sem ponto grosso.
Quem monta a folha é o pintar_hud.py; daqui saem só as pinturas. Prancha solta: python3 pintar_hud_redonda.py saida.png"""
import math, sys
import numpy as np
from scipy import ndimage as nd
import pintar_hud as P
from pintar_hud import Tela, S, coords, coords_c, macio, grao, losango_d, giro, curva, LATAO, LATAO_ESC

AZUL = (17, 24, 40); CREME = (238, 224, 196); TERRA = (166, 142, 108); OURO = (206, 164, 92)

# ---------------------------------------------------------------- molduras
def tecido(t, m, r, R, alfa=.93):
    """Miolo do disco: azul quase preto, um pouco mais claro no centro, com trama fina."""
    g = grao(t.h, t.w, 61, ((40, .4), (9, .3), (3, .3)))
    k = 1.22 - .55 * np.clip(r / R, 0, 1) ** 1.6 + g * .38
    t.por(np.clip(np.asarray(AZUL, float) * k[..., None], 0, 255), m * alfa)

def anel(t, r, R, w, cor=OURO, ct=1.8): t.relevo(macio(R - r) * macio(r - (R - w)), cor, w * .55, .9, sem=5, contorno=ct, sujo=.10)

def disco(n=208, w=4.6, duplo=False, botoes=True):
    t = Tela(n); x, y = coords_c(t); r = np.hypot(x, y); R = n / 2 - 6
    tecido(t, macio(R - r), r, R)
    t.por((4, 6, 12), macio(R - r) * np.clip(1 - (R - r) / (n * .09), 0, 1) ** 2 * .55)
    anel(t, r, R, w)
    if duplo:
        anel(t, r, R - w - 3.4, 1.9, OURO, .8)
        t.por((255, 214, 140), macio(R - w - 5 - r) * np.clip(1 - (R - w - 5 - r) / 9, 0, 1) ** 2 * .22)
    if botoes:
        for q in range(4):
            px, py = math.cos(q * math.pi / 2) * (R - w * .5), math.sin(q * math.pi / 2) * (R - w * .5)
            t.relevo(macio(5.0 - np.hypot(x - px, y - py)), OURO, 3, 1.1, contorno=1.5)
            t.por((70, 46, 22), macio(1.7 - np.hypot(x - px, y - py)) * .9)
    return t.pronto()

def mapa_aro(n=336):
    t = Tela(n); x, y = coords_c(t); y = y - 8; r = np.hypot(x, y); R = n / 2 - 14
    t.por((8, 8, 12), macio(R - r) * np.clip(1 - (R - 6 - r) / 16, 0, 1) ** 2 * .60 * macio(R - 5 - r + 6))
    anel(t, r, R, 7.0); anel(t, r, R - 9.4, 1.6, LATAO_ESC, .6)
    for q in range(1, 4):
        a = q * math.pi / 2 - math.pi / 2; px, py = math.cos(a) * (R - 3.5), math.sin(a) * (R - 3.5)
        t.relevo(macio(6.4 - np.hypot(x - px, y - py)), OURO, 4, 1.1, contorno=1.6)
    d = losango_d(x, y, 0, -R + 3, 17, 20); t.relevo(macio(d), OURO, 3, 1.1, contorno=2)
    t.por((26, 20, 20), macio(d - 3.6)); t.relevo(macio(losango_d(x, y, 0, -R + 3, 8.5, 10)), (246, 208, 128), 3, 1, contorno=0)
    return t.pronto()

def relogio(n=288):
    """Mostrador de um dia inteiro: sol em cima, lua embaixo, um risco por hora."""
    t = Tela(n); x, y = coords_c(t); y = y + 14; r = np.hypot(x, y); R = n / 2 - 24; a = np.arctan2(y, x)
    # Pingente.
    for px, py, q in ((0, R + 7, 7), (-9, R + 3, 4.6), (9, R + 3, 4.6), (0, R + 18, 4.4)): t.relevo(macio(q - np.hypot(x - px, y - py)), OURO, 3, 1, contorno=1.8)
    t.relevo(macio(losango_d(x, y, 0, R + 27, 5, 9)), OURO, 3, 1, contorno=1.6)
    tecido(t, macio(R - r), r, R, .96)
    fio = (132, 118, 92)
    for q, f in ((.60, .55), (.86, .65)): t.por(fio, macio(1.0 - np.abs(r - R * q)) * f)
    t.por(fio, macio(.55 - np.abs(x)) * macio(R * .86 - r) * .34); t.por(fio, macio(.55 - np.abs(y)) * macio(R * .86 - r) * .34)
    for h in range(96):
        g = h * math.tau / 96; forte = h % 4 == 0; tr = h % 12 == 0
        u = x * math.cos(g) + y * math.sin(g); v = -x * math.sin(g) + y * math.cos(g)
        t.por((226, 200, 146) if forte else fio, macio((1.5 if tr else .95 if forte else .5) - np.abs(v)) * macio(u - R * (.72 if tr else .77 if forte else .81)) * macio(R * .86 - u) * (.95 if forte else .7))
    # Sol ao meio-dia, lua à meia-noite.
    sy = -R * .44
    for q in range(8):
        g = q * math.tau / 8; u = x * math.cos(g) + (y - sy) * math.sin(g); v = -x * math.sin(g) + (y - sy) * math.cos(g)
        t.por((248, 198, 98), macio(1.1 - np.abs(v)) * macio(u - 8) * macio(12.5 - u))
    t.relevo(macio(6.4 - np.hypot(x, y - sy)), (250, 204, 108), 3, .6, contorno=0)
    t.relevo(macio(8 - np.hypot(x, y + sy)) * (1 - macio(7.4 - np.hypot(x - 4.6, y + sy + 2.2))), (206, 218, 240), 2, .5, contorno=0)
    anel(t, r, R + 3, 9.5, OURO, 2.4); anel(t, r, R - 8.5, 1.8, LATAO_ESC, .7)
    for q in range(12):
        g = q * math.tau / 12; t.relevo(macio(1.9 - np.hypot(x - math.cos(g) * (R - 1.7), y - math.sin(g) * (R - 1.7))), (120, 84, 42), 1, .4, contorno=0)
    t.relevo(macio(5.4 - np.hypot(x, y + R + 3)), OURO, 3, 1.1, contorno=1.8)
    return t.pronto()

def ponteiro(n=224):
    """Aponta para cima; gira em volta do centro da peça."""
    t = Tela(n); x, y = coords_c(t); L = n / 2 - 10
    corpo = np.minimum(macio(1.0 + np.clip((L + y) / L, 0, 1) * 2.0 - np.abs(x)), macio(-y) * macio(L + y))
    aro_ = macio(9 - np.hypot(x, y + L * .60)) * (1 - macio(5.4 - np.hypot(x, y + L * .60)))
    corpo = corpo * (1 - macio(6 - np.hypot(x, y + L * .60)))
    rabo = np.minimum(macio(2.0 - np.abs(x)), macio(y) * macio(20 - y))
    m = np.maximum.reduce([corpo, aro_, rabo, macio(losango_d(x, y, 0, -L * .36, 5, 8)), macio(losango_d(x, y, 0, 22, 4.4, 6)), macio(8 - np.hypot(x, y))])
    t.relevo(m, (236, 198, 122), 2.2, 1.1, contorno=2, sujo=.04)
    t.por((70, 46, 22), macio(2.6 - np.hypot(x, y)))
    return t.pronto()

def meia_lua(w=230, h=480):
    """Bolsa de mão, encostada na direita: meio disco escuro, trilho de latão e dois pinos. Desenhada em escala 1.5."""
    t = Tela(w, h); x, y = coords(t); cx, cy = w - 25, h * .5; r = np.hypot(x - cx, y - cy); R = 202
    lado = macio(cx + 1 - x); d = R - r
    t.por((12, 17, 28), macio(d) * lado * .56); t.por((12, 17, 28), macio(96 - r) * lado * .20)
    for q, f, l in ((R, .95, 2.2), (R - 5.5, .5, .9), (96, .55, 1.1)): t.por((188, 150, 88), macio(l - np.abs(r - q)) * lado * f)
    t.relevo(macio(2.0 - np.abs(x - cx)) * macio(R + 8 - np.abs(y - cy)), OURO, 1.4, 1, contorno=1.6)
    for py, q in ((cy - R - 2, 9.5), (cy + 6, 16.5), (cy + R + 2, 5.5)):
        t.relevo(macio(q - np.hypot(x - cx, y - py)), (214, 180, 116), q * .8, 1, contorno=2.2)
        if q > 7: t.por((96, 66, 34), macio(1.1 - np.abs(np.hypot(x - cx, y - py) - q * .68)) * .8)
    return t.pronto()

def casa_losango(n=104, sel=False):
    t = Tela(n); x, y = coords_c(t); R = n / 2 - 4; d = losango_d(x, y, 0, 0, R)
    t.por(np.asarray((30, 27, 34), float), macio(d) * .88)
    t.por((92, 62, 40), macio(d) * np.clip(1 - d / 14, 0, 1) ** 1.5 * .55)
    t.relevo(macio(d) * macio((4.6 if sel else 3.0) - d), (246, 206, 126) if sel else (158, 112, 66), 1.8, .9, contorno=1.8)
    if not sel: t.por((196, 154, 92), macio(d - 4.6) * macio(5.6 - d) * .6)
    else: t.por((255, 206, 116), macio(d - 4.6) * np.clip(1 - (d - 4.6) / 11, 0, 1) ** 2 * .55)
    return t.pronto()

def gema(n=112, cor=(74, 214, 112), base=(18, 74, 40)):
    t = Tela(n); x, y = coords_c(t); a, b = n * .30, n * .45; d = losango_d(x, y, 0, 0, a, b)
    t.por(cor, np.clip(1 - np.hypot(x / (n * .5), y / (n * .5)), 0, 1) ** 2 * .45)
    t.relevo(macio(d), OURO, 3, 1, contorno=2.2)
    m = macio(d - 4.4); t.por(base, m)
    faces = np.where(x < 0, np.where(y < 0, 1.15, .72), np.where(y < 0, .92, .50))
    miolo = losango_d(x, y, 0, 0, a * .46, b * .46)
    c = np.asarray(cor, float) * faces[..., None]; c = np.where((miolo > 0)[..., None], np.asarray(cor, float) * 1.12 + 26, c)
    t.por(np.clip(c, 0, 255), m)
    t.por((255, 255, 255), macio(.8 - np.minimum(np.abs(x) + np.abs(y) * .03, np.abs(y) + np.abs(x) * .05)) * m * .25)
    e = 1 / (1 + (np.abs(x) * np.abs(y)) * .9) * np.clip(1 - np.hypot(x, y) / 22, 0, 1); t.por((255, 255, 250), np.clip(e * 1.5, 0, 1) * m)
    return t.pronto()

def folhinha(n=64, cor=OURO):
    """Folha de latão da rama que liga os botões; a ponta olha para a direita."""
    t = Tela(n); f = t.mascara(lambda g: g.polygon([(a * n / 100 * S, b * n / 100 * S) for a, b in curva([(8, 54), (34, 30), (66, 28), (94, 44), (70, 64), (36, 70)])], fill=255))
    t.relevo(f, cor, 5, .8, contorno=1.8); l = t.mascara(lambda g: g.line([(12 * n / 100 * S, 54 * n / 100 * S), (86 * n / 100 * S, 45 * n / 100 * S)], fill=255, width=int(1.3 * S))); t.por((104, 72, 36), l * .8)
    return t.pronto()

def ramo(w=132, h=64):
    """Raminho sob o clima. Cinza claro: a estação dá a cor."""
    t = Tela(w, h); k = lambda l: [(a * S, b * S) for a, b in l]
    g0 = t.mascara(lambda g: g.line(k([(6, 12), (30, 27), (66, 33), (102, 27), (126, 12)]), fill=255, width=int(1.8 * S), joint="curve")); t.relevo(g0, (150, 156, 150), 1, .3, contorno=1.4)
    for px, py, a in ((16, 16, 60), (32, 26, 100), (32, 24, -20), (50, 31, 70), (66, 33, 90), (82, 31, 110), (100, 24, 200), (100, 26, 80), (116, 16, 120)):
        l = giro([(px + u, py + v) for u, v in curva([(0, 0), (7, -5.5), (16, -5), (22, 0), (15, 4.5), (6, 4.5)])], a, (px, py))
        f = t.mascara(lambda g: g.polygon(k(l), fill=255)); t.relevo(f, (214, 222, 212), 3, .5, contorno=1.5)
    return t.pronto()

def aro_andar(n=300):
    t = Tela(n); x, y = coords_c(t); r = np.hypot(x, y); R = n / 2 - 5
    t.por((16, 20, 28), macio(R - r) * .16)
    t.por((250, 244, 226), macio(R - r) * np.clip(1 - (R - r) / 26, 0, 1) ** 2 * .16)
    t.por((20, 16, 12), macio(2.6 - np.abs(r - R + 2)) * .35); t.por((240, 226, 192), macio(1.35 - np.abs(r - R + 2)) * .85)
    for q in range(4):
        a = q * math.pi / 2; t.relevo(macio(losango_d(x, y, math.cos(a) * (R - 14), math.sin(a) * (R - 14), 6)), (232, 212, 168), 2, .6, contorno=1.4)
    return t.pronto()

def seixo(n=128):
    """Cabeça do analógico: seixo de rio com fio de latão."""
    t = Tela(n); x, y = coords_c(t); r = np.hypot(x, y); R = n / 2 - 5
    t.relevo(macio(R - r), (176, 170, 154), 15, .25, sem=71, contorno=2.4, sujo=.30)
    t.por((214, 208, 190), macio(R - 8 - r) * np.clip(1 - np.hypot(x + 14, y + 16) / 44, 0, 1) * .5)
    anel(t, r, R, 3, OURO, 0)
    return t.pronto()

def estrela(cheia=True, n=48):
    t = Tela(n); p = [(n / 2 + math.sin(q * math.pi / 5) * (21 if q % 2 == 0 else 9.4), n / 2 + 1 - math.cos(q * math.pi / 5) * (21 if q % 2 == 0 else 9.4)) for q in range(10)]
    f = t.mascara(lambda g: g.polygon([(a * S, b * S) for a, b in p], fill=255)); t.relevo(f, (255, 206, 84) if cheia else (58, 54, 62), 4.4, .7 if cheia else .2, contorno=2)
    return t.pronto()

# ---------------------------------------------------------------- desenhos em marfim (tela de 0 a 100)
class Marfim(P.Icone):
    def __init__(s, n=168): Tela.__init__(s, n); s.k = n * S / 100
    def m(s, m, cor=CREME, ch=2.2, br=.35, ct=1.5): s.relevo(m, cor, ch, br, contorno=ct, sujo=.10, escuro=(10, 10, 16), forca_contorno=.8)
    def fita(s, l, w, a=.0):
        """Traço que afina nas duas pontas."""
        l = [np.array(p, float) for p in l]; n = len(l); e, d = [], []
        for q in range(n):
            v = l[min(q + 1, n - 1)] - l[max(q - 1, 0)]; v = v / max(np.hypot(*v), 1e-6); g = w * .5 * max(math.sin(math.pi * (a + (1 - a) * q / (n - 1))), 0) ** .75
            e.append((l[q][0] - v[1] * g, l[q][1] + v[0] * g)); d.append((l[q][0] + v[1] * g, l[q][1] - v[0] * g))
        return s.pol(e + d[::-1])

def espada(i, ang=45, c=(50, 50), k=1.0, larg=1.0):
    """Lâmina larga em folha, um lado aceso e outro na sombra, guarda em asa e cabo enrolado."""
    v = lambda l: i.p(giro([((x - 50) * larg + 50, y) for x, y in l], ang, (50, 50), k)) if False else [(px + c[0] - 50, py + c[1] - 50) for px, py in giro([((x - 50) * larg + 50, y) for x, y in l], ang, (50, 50), k)]
    esq = [(50, -4), (44.5, 6), (42, 20), (43.5, 34), (41.5, 48), (43, 61), (50, 61)]; di = [(100 - x, y) for x, y in esq]
    i.m(i.pol(v(esq + di[::-1])), CREME, 2.6)
    i.por(TERRA, i.pol(v([(50, -2), (54.8, 7), (56.8, 20), (55.4, 34), (57.2, 48), (56, 60), (50, 60)])) * .62)
    i.por((92, 74, 54), i.fio(v([(50, 6), (50, 56)]), .9) * .85)
    for y in (22, 36, 49): i.por((92, 74, 54), i.fio(v([(44, y), (47.5, y + 4)]), .8) * .7)
    i.m(i.fio(v([(50, 66), (50, 84)]), 5.4), (150, 122, 88), 2)
    for y in (69, 73.5, 78, 82.5): i.por((70, 52, 36), i.fio(v([(47, y + 1.4), (53, y - 1.4)]), 1.1) * .8)
    i.m(i.pol(v([(29, 56), (36, 62.5), (44, 60), (50, 62), (56, 60), (64, 62.5), (71, 56), (69, 66), (58, 69), (50, 67.5), (42, 69), (31, 66)])), CREME, 2)
    i.m(i.pol(v([(50, 60), (54.5, 65), (50, 70), (45.5, 65)])), OURO, 1.6)
    i.m(i.eli(*v([(50, 88)])[0], 4.6 * k), CREME, 2)

def pena(i):
    e = curva([(20, 82), (26, 60), (40, 38), (62, 20), (88, 8), (84, 28), (72, 46), (56, 62), (38, 74)])
    i.m(i.pol(e), CREME, 3)
    i.por(TERRA, i.pol(curva([(24, 79), (46, 54), (87, 10), (82, 30), (70, 48), (54, 62), (38, 73)])) * .55)
    for a, b in (((30, 70), (17, 62)), ((44, 53), (34, 38)), ((56, 60), (66, 66)), ((68, 48), (80, 50)), ((57, 40), (52, 24))):    # falhas da barba
        i.a = i.a * (1 - i.fita([a, tuple((np.array(a) + b) / 2), b], 3.2, .1))
    for q in range(9):
        p = np.array([28 + q * 6.4, 72 - q * 7.2]); i.por((110, 90, 66), i.fio([tuple(p), tuple(p + (-6, -7))], .7) * .55); i.por((92, 74, 54), i.fio([tuple(p), tuple(p + (9, 1))], .7) * .55)
    i.m(i.fita([(10, 94), (24, 78), (46, 54), (66, 32), (86, 10)], 3.4, .12), (250, 240, 216), 1.2, .3, .9)

def cruzadas(i):
    i.por((255, 196, 96), np.clip(1 - np.hypot(*(np.array(coords(i)) - np.array([50, 47])[:, None, None] * i.k / S)) / (i.w / S * .46), 0, 1) ** 2 * .55)
    espada(i, -45, (60, 53), .84, .86); espada(i, 45, (40, 53), .84, .86)
    x, y = coords(i); q = i.k / S; x = x / q - 50; y = y / q - 44
    for g, L, w in ((0, 34, 3.0), (45, 17, 2.2)):
        a = math.radians(g); u = x * math.cos(a) + y * math.sin(a); v = -x * math.sin(a) + y * math.cos(a)
        for s, l in ((u, v), (v, u)): i.por((255, 246, 214), np.clip((w * (1 - np.abs(s) / L) - np.abs(l)) * q * 1.2, 0, 1) * (np.abs(s) < L))
    i.por((255, 255, 250), np.clip(1 - np.hypot(x, y) / 11, 0, 1) ** 1.4)

def vento(i):
    """Três rajadas que nascem finas, engrossam e se enrolam na ponta."""
    for x0, x1, y, r, s, w in ((20, 44, 37, 12, -1, 9), (3, 72, 54, 16, -1, 11.5), (17, 57, 71, 12, 1, 9)):
        l = [(x0 + (x1 - x0) * q / 14, y - math.sin(q / 14 * math.pi * 2) * 2.6) for q in range(15)]
        l += [(x1 + math.sin(g) * r * (1 - g / 15), y + s * r - s * math.cos(g) * r * (1 - g / 15)) for g in np.arange(.2, 4.9, .2)]
        i.m(i.fita(l, w, .05), CREME, 2.6, .4, 1.4)

def olho(i):
    i.m(i.arco(50, 50, 32, 0, 360, 4.2), CREME, 1.6)
    for q in range(4): i.m(i.pol(giro([(48, 4), (52, 4), (51.4, 27), (48.6, 27)], q * 90)), CREME, 1.2)
    i.m(i.pol(curva([(26, 50), (38, 39), (50, 35), (62, 39), (74, 50), (62, 61), (50, 65), (38, 61)], 8)), CREME, 2.6)
    i.por((22, 28, 44), i.eli(50, 50, 11)); i.m(i.eli(50, 50, 7.6), OURO, 2, .7, 0); i.por((14, 16, 26), i.eli(50, 50, 3.8)); i.por((255, 255, 255), i.eli(46.6, 46.4, 1.9))

def bolsa(i):
    i.m(i.pol(curva([(38, 38), (62, 38), (78, 56), (84, 78), (72, 92), (50, 95), (28, 92), (16, 78), (22, 56)])), CREME, 8, .3)
    i.m(i.pol(curva([(36, 32), (26, 14), (36, 17), (42, 8), (50, 15), (59, 8), (64, 17), (74, 14), (64, 32), (50, 35)], 8)), CREME, 3)
    for a, b in (((40, 44), (32, 66)), ((60, 44), (68, 66)), ((50, 45), (50, 58)), ((42, 14), (45, 29)), ((58, 14), (55, 29))): i.por((110, 88, 62), i.fita([a, tuple((np.array(a) + b) / 2 + (1, 0)), b], 1.9, .1) * .75)
    i.m(i.fio([(35, 36), (50, 39), (65, 36)], 5.2), OURO, 2, .7); i.m(i.fita([(60, 38), (69, 46), (67, 56)], 3.2, .1), OURO, 1, .5, 1.1)
    i.m(i.pol(giro([(50, 63), (58, 72), (50, 81), (42, 72)], 0)), (190, 156, 104), 1.8, .5, 1)

def mao(i):
    for l, w in (([(38, 60), (33, 26)], 8.4), ([(48, 57), (47, 14)], 8.6), ([(58, 57), (62, 18)], 8.4), ([(67, 62), (76, 32)], 7.6), ([(38, 78), (17, 56)], 8.8)): i.m(i.fio(l, w), CREME, 2.6)
    i.m(i.pol(curva([(33, 55), (52, 50), (71, 56), (69, 76), (60, 93), (43, 93), (31, 78)])), CREME, 5, .3, 0)
    for a, b, c in (((40, 66), (52, 62), (64, 66)), ((40, 74), (48, 78), (52, 88))): i.por((120, 98, 72), i.fita([a, b, c], 1.8, .1) * .7)

def chama(i):
    i.m(i.pol(curva([(54, 4), (62, 26), (80, 46), (80, 72), (64, 92), (38, 93), (20, 74), (22, 52), (35, 58), (38, 30)])), CREME, 6)
    i.por((224, 150, 62), i.pol(curva([(52, 40), (64, 60), (66, 76), (52, 88), (38, 78), (38, 64), (46, 62)])) * .8)

def corda(i):
    i.m(i.arco(50, 58, 34, 0, 360, 5), OURO, 2, .8); i.por((22, 28, 44), i.eli(50, 58, 31)); i.m(i.arco(50, 13, 7, 0, 360, 3.6), OURO, 1.4)
    i.m(i.fio([(50, 58), (50, 36)], 4), CREME, 1); i.m(i.fio([(50, 58), (65, 66)], 4), (214, 62, 46), 1); i.m(i.eli(50, 58, 4), OURO, 1.4)

def pausa(i): [i.m(i.pol([(x, 24), (x + 13, 24), (x + 13, 76), (x, 76)]), CREME, 3) for x in (31, 56)]

def desenho(f, n=168, **q):
    i = Marfim(n); f(i, **q); return i.pronto()

LISOS = ["limpo", "noite", "nublado", "chuva", "neblina", "vento"]
VERBOS = ["machado", "picareta", "colher", "falar", "forjar", "abrir", "diario", "dormir", "atravessar", "moeda", "material", "pocao_outra", "grimorio", "usar", "pocao", "pocao_mana", "pocao_veneno", "pocao_fogo", "bumerangue", "glandula"]
def liso(nome):
    i = P.Icone(); P.desenhos()[nome](i); return i.pronto()

def pecas():
    """nome -> como pinta. Todas entram lisas na folha."""
    r = {"r_miolo": lambda: disco(272, 6.4, True, False), "r_disco": lambda: disco(176), "r_disco_g": lambda: disco(272, 6.4, True), "r_disco_p": lambda: disco(104, 3.4, False, False), "r_mapa": mapa_aro, "r_relogio": relogio, "r_ponteiro": ponteiro,
        "r_lua": meia_lua, "r_casa": casa_losango, "r_casa_sel": lambda: casa_losango(sel=True), "r_gema": gema, "r_gema_a": lambda: gema(cor=(246, 178, 62), base=(96, 56, 14)), "r_gema_r": lambda: gema(cor=(232, 66, 48), base=(88, 16, 14)),
        "r_folha": folhinha, "r_ramo": ramo, "r_andar": aro_andar, "r_seixo": seixo, "r_estrela": estrela, "r_estrela_vazia": lambda: estrela(False), "r_placa": P.placa,
        "r_ataque": lambda: desenho(espada, 208), "r_pular": lambda: desenho(pena, 128), "r_aparar": lambda: desenho(cruzadas, 160), "r_desviar": lambda: desenho(vento, 152), "r_correr": lambda: desenho(vento, 56),
        "r_mirar": lambda: desenho(olho, 112), "r_itens": lambda: desenho(bolsa, 120), "r_usar": lambda: desenho(mao, 120), "r_poder": lambda: desenho(chama, 104), "r_vida": lambda: desenho(corda, 72), "r_pausa": lambda: desenho(pausa, 72)}
    for n in LISOS + VERBOS: r["s_" + n] = lambda n=n: liso(n)
    return r

if __name__ == "__main__":
    from multiprocessing import Pool; from PIL import Image
    l = [k for k in pecas() if k.startswith("r_")]
    with Pool(4) as p: q = p.map(P.fazer, l, 1)
    f = Image.new("RGBA", (1500, 1160), (96, 116, 92, 255)); x = y = h = 0
    for im in q:
        if x + im.width > 1500: x, y, h = 0, y + h + 8, 0
        f.alpha_composite(im, (x, y)); x += im.width + 8; h = max(h, im.height)
    f.convert("RGB").save(sys.argv[1])
