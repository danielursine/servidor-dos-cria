#!/usr/bin/env python3
"""Pinta o pacote de texturas de Gaia, Mercúrio e materiais comuns.

  python3 ferramentas/pintar_texturas.py                 pinta tudo
  python3 ferramentas/pintar_texturas.py telhado         só as que têm "telhado" no nome
  python3 ferramentas/pintar_texturas.py telhado --variacao 2    cria ..._02.png

Precisa de: pip install numpy pillow scipy
"""
import math, os, random, sys
from multiprocessing import Pool
from PIL import Image
from pincel import *

RAIZ = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
SAIDA = os.path.join(RAIZ, 'recursos', 'texturas')
FONTE = os.path.join(RAIZ, 'ferramentas', 'originais')
T = {}


def textura(nome, n=512, normal=None, rug=None):
    def g(f):
        T[nome] = (f, n, normal, rug); return f
    return g


def original(nome): return Image.open(os.path.join(FONTE, nome + '.webp'))


# ---------------------------------------------------------------- pedaços comuns
def tabuas(t, k, cores, veio, vao, horizontal=False, pregos=True):
    """Tábuas de topo a topo. O veio corre no sentido V da textura."""
    r = t.r; L = 1 / k
    vira = (lambda p: [(b, a) for a, b in p]) if horizontal else (lambda p: p)
    for i in range(k):
        c = tom(rgb(r.choice(cores)), r.uniform(-.1, .1)); x = i * L
        t.pol(vira([(x, 0), (x + L, 0), (x + L, 1), (x, 1)]), c)
        for _ in range(46):
            px, py = x + r.uniform(.08, .92) * L, r.random(); co = r.uniform(.06, .3); la = r.uniform(.04, .16) * L
            q = [(px, py), (px + la, py + co * .3), (px + la * .8, py + co * .8), (px, py + co), (px - la * .3, py + co * .5)]
            t.pol(vira(q), tom(rgb(veio), r.uniform(-.05, .2)) if r.random() < .5 else tom(c, r.uniform(.05, .28)), r.uniform(.2, .5))
        if r.random() < .75:
            nx, ny = x + L * r.uniform(.35, .65), r.random()
            for e, kk in ((.24, -.32), (.16, -.12), (.08, -.45)):
                t.pol(vira([(nx + math.cos(a) * L * e, ny + math.sin(a) * L * e * 1.7) for a in np.arange(0, 6.2, .8)]), tom(c, kk), .8)
        corte = r.random()
        t.pol(vira([(x, corte), (x + L, corte + .004), (x + L, corte + .014), (x, corte + .012)]), rgb(vao), .9)
        t.pol(vira([(x, corte + .014), (x + L, corte + .016), (x + L, corte + .024), (x, corte + .022)]), tom(c, .35), .6)
        if pregos:
            for yy in (corte - .035, corte + .055):
                for xx in (.25, .75): t.pedra(*vira([(x + L * xx, yy)])[0], .009, '#4a4a52', 1, .3)
        t.pol(vira([(x, 0), (x + L * .07, 0), (x + L * .05, 1), (x, 1)]), tom(c, .4), .55)
        t.pol(vira([(x + L * .9, 0), (x + L, 0), (x + L, 1), (x + L * .93, 1)]), tom(c, -.35), .6)
        t.pol(vira([(x + L - .006, 0), (x + L + .004, 0), (x + L + .005, 1), (x + L - .005, 1)]), rgb(vao))


def blocos(t, linhas, por_linha, cores, junta, folga=.012, forca=1.0):
    """Alvenaria de pedra, juntas desencontradas e quinas lascadas."""
    r = t.r; H = 1 / linhas
    t.pol([(0, 0), (1, 0), (1, 1), (0, 1)], rgb(junta))
    for l in range(linhas):
        k = por_linha + (l % 2 if por_linha > 2 else 0); xs = [i / k + (l % 2) * .5 / k + r.uniform(-.12, .12) / k for i in range(k)]; xs.append(xs[0] + 1)
        for i in range(k):
            a, b, y0, y1 = xs[i] + folga, xs[i + 1] - folga, l * H + folga, (l + 1) * H - folga
            q = lambda: r.uniform(.006, .028)
            f = [(a + q(), y0), (b - q(), y0 + q() * .3), (b, y0 + q()), (b - q() * .3, y1 - q()), (b - q(), y1), (a + q(), y1 - q() * .3), (a, y1 - q()), (a + q() * .3, y0 + q())]
            c = tom(rgb(r.choice(cores)), r.uniform(-.1, .1)); mx, my = (a + b) / 2, (y0 + y1) / 2
            t.pol([(x + .006, y + .01) for x, y in f], tom(rgb(junta), -.4), .7)
            d = [(mx + (x - mx) * .88, my + (y - my) * .8) for x, y in f]
            for j in range(8):
                g = (j + 1) % 8; ny = (f[j][1] + f[g][1]) / 2 - my; nx = (f[j][0] + f[g][0]) / 2 - mx
                t.pol([f[j], f[g], d[g], d[j]], tom(c, (-ny / H * .9 - nx / (b - a) * .35) * forca))
            t.pol(d, tom(c, .06))
            for _ in range(9):
                x, y = r.uniform(a + .02, b - .02), r.uniform(y0 + .02, y1 - .02)
                t.pincelada(x, y, r.gauss(.2, .5), (b - a) * r.uniform(.2, .5), H * r.uniform(.08, .22), tom(c, r.uniform(-.16, .24)), .45)
            t.traco([d[0], d[1]], .005, tom(c, .5), .7)


def metal(t, cores, marcas=26):
    t.pol([(0, 0), (1, 0), (1, 1), (0, 1)], rgb(cores[1])); t.mosaico(12, cores[:3], .1)
    t.pinceladas(240, .3, .06, cores[:3], .15, (.12, .32), .15)
    for _ in range(marcas):
        x, y, s = t.r.random(), t.r.random(), t.r.uniform(.03, .07)
        c = rgb(t.r.choice(cores)); t.lasca(x, y, s, c, .3, .6)
    t.pinceladas(22, .14, .008, [tom(rgb(cores[-1]), .35)], .15, (.3, .6), .2)
    t.pinceladas(40, .07, .005, [tom(rgb(cores[0]), -.3)], None, (.4, .7))


def rocha(t, cores, k=26):
    t.mosaico(k, cores, .3); t.mosaico(k * 2, cores, .22)
    t.pinceladas(260, .1, .022, cores, -.5, (.2, .45), .5)
    for _ in range(4): t.racha(t.r.random(), t.r.random(), .35, .008, tom(rgb(cores[0]), -.6))


def fileiras(t, linhas, colunas, peca):
    """Telhas e penas: pinta de baixo para cima, cada fileira cobrindo a de baixo.

    Desenha uma fileira a mais em cada ponta com o mesmo sorteio, e assim a
    emenda de cima fica igual à de baixo.
    """
    t.emenda_v = False
    base = t.r.random()
    for l in range(linhas + 1, -3, -1):
        for i in range(colunas):
            t.r = random.Random(f'{base}{l % linhas}/{i}')
            peca((i + (l % 2) * .5) / colunas, l / linhas, 1 / colunas, 1 / linhas)
    t.emenda_v = True


# ---------------------------------------------------------------- MUNDO 0: GAIA
@textura('gaia_chao_grama_01', 1024)
def _(t): return emendar(original('grama_flores'), t.n, (797, 805))

@textura('gaia_chao_terra-batida_01', 1024)
def _(t):
    c = ['#a9713f', '#b87f49', '#99633a', '#c08b55']
    t.mosaico(40, c, .1); t.mosaico(90, c, .1); t.pinceladas(1500, .09, .02, c, .3, (.15, .4), .7)
    for _ in range(5): t.racha(t.r.random(), t.r.random(), .28, .006, rgb('#6a4028'))
    for x, y in t.pontos(70): t.pedra(x, y, t.r.uniform(.006, .02), t.r.choice(['#c9a77c', '#a58a70', '#8d6a4c', '#bfae96']))
    for _ in range(26):
        x, y = t.r.random(), t.r.random()
        for _ in range(5): t.folha(x, y, -1.57 + t.r.gauss(0, .7), .03, .008, rgb(t.r.choice(['#7fae3c', '#5f9636'])))

@textura('gaia_pedra_cinza-quente_01')
def _(t): blocos(t, 5, 3, ['#a59a8c', '#94897c', '#b3a797', '#8b8177'], '#5e5148')

@textura('gaia_madeira_casa_01')
def _(t): tabuas(t, 5, ['#8c5a34', '#7c4d2c', '#99653c', '#84532f'], '#5e3820', '#3a2016')

@textura('gaia_telhado_telha-barro_01', 1024)
def _(t):
    c = ['#b8452c', '#c9553a', '#a63c28', '#d0654a', '#b04a34']
    def telha(x, y, w, h):
        co = tom(rgb(t.r.choice(c)), t.r.uniform(-.08, .08))
        arc = [(x + w * (.5 - .5 * math.cos(a)), y + h * (.75 + .5 * math.sin(a))) for a in np.linspace(0, math.pi, 9)]
        t.pol([(x, y - h * .1)] + [(p, q + .02) for p, q in arc] + [(x + w, y - h * .1)], rgb('#5a1c18'), .85)
        t.pol([(x + .004, y)] + arc[1:-1] + [(x + w - .004, y)], co)
        t.pol([(x + w * .1, y), (x + w * .12, y + h * .8), (x + w * .36, y + h * 1.1), (x + w * .4, y)], tom(co, .2), .7)
        t.pol([(x + w * .8, y), (x + w * .78, y + h * 1.05), (x + w * .95, y + h * .85), (x + w * .97, y)], tom(co, -.28), .7)
        for _ in range(4): t.pincelada(x + w * t.r.uniform(.2, .8), y + h * t.r.uniform(.3, .8), 1.57, h * .5, w * .1, tom(co, t.r.uniform(-.15, .2)), .4)
        t.traco(arc[2:7], .008, tom(co, .42), .75)
    fileiras(t, 8, 7, telha)

@textura('gaia_parede_reboco-creme_01', 1024)
def _(t):
    c = ['#e9d6ae', '#f1e2c0', '#dfc99e', '#eddcb6']
    t.mosaico(16, c, .05); t.pinceladas(900, .16, .04, c, None, (.2, .5)); t.pinceladas(50, .1, .012, ['#fbf0d4'], .3, (.4, .7))
    for x, y in ((.3, .4),):
        for i in range(3):
            for j in range(3 - i % 2):
                a, b = x + j * .075 + (i % 2) * .035, y + i * .042
                t.pol([(a, b), (a + .068, b + .002), (a + .066, b + .034), (a + .002, b + .035)], tom(rgb('#b8735a'), t.r.uniform(-.12, .15)))
    for _ in range(3): t.racha(t.r.random(), t.r.random(), .3, .005, rgb('#a58860'))

@textura('gaia_forja_fornalha-pedra_01', 512)
def _(t):
    blocos(t, 4, 2, ['#8a6a5a', '#7a5a4e', '#96705c', '#6e5650'], '#2e1c1a', .016)
    t.pinceladas(90, .12, .05, ['#3a2622'], 1.57, (.05, .16), .3)
    for _ in range(18): t.pincelada(t.r.random(), round(t.r.random() * 4) / 4, 0, .1, .012, rgb(t.r.choice(['#ff8a2a', '#e8581c'])), .75)

@textura('gaia_forja_fogo_01', 512)
def _(t):
    t.pinceladas(200, .3, .1, ['#c22a10', '#a81e0e', '#d83c12'], 1.57, (.4, .8), .2)
    for cor, k, e in (('#e8501a', 34, .3), ('#ff8a22', 34, .22), ('#ffc040', 30, .15), ('#ffeb9a', 20, .08)):
        for x, y in t.pontos(k):
            w = e * .32; s = t.r.choice([-1, 1]) * w * .5
            t.pol([(x, y + e * .4), (x - w * .5, y + e * .1), (x - w * .3, y - e * .25), (x + s, y - e * .7), (x + w * .35, y - e * .2), (x + w * .5, y + e * .15)], tom(rgb(cor), t.r.uniform(-.06, .1)), .85)

@textura('gaia_forja_bigorna-ferro_01', 512, 1.6, (.62, .1))
def _(t): metal(t, ['#3a3c46', '#474a56', '#565a68', '#6e7484'], 40)

@textura('gaia_prop_barril_01', 512)
def _(t):
    tabuas(t, 8, ['#8f5c34', '#7d4d2b', '#a06a3e'], '#5a3520', '#2e1a12', pregos=False)
    for y in (.12, .8):
        t.pol([(0, y), (1, y), (1, y + .09), (0, y + .09)], rgb('#4c505c'))
        t.pol([(0, y), (1, y), (1, y + .018), (0, y + .018)], rgb('#8b91a0')); t.pol([(0, y + .09), (1, y + .09), (1, y + .108), (0, y + .108)], rgb('#24141a'), .55)
        t.pinceladas(60, .1, .015, ['#5d6270', '#3c3f4a', '#767c8c'], 0, (.4, .7), .1, lambda a, b, y=y: 0)
        for i in range(26): t.pincelada(t.r.random(), y + .05 + t.r.uniform(-.02, .02), 0, .12, .014, rgb(t.r.choice(['#5d6270', '#3c3f4a', '#7a8090'])), .6)
        for i in range(8): t.pedra((i + .5) / 8, y + .046, .014, '#7a8090', 1)

@textura('gaia_prop_bau_01', 512)
def _(t):
    tabuas(t, 5, ['#7e4626', '#8c5230', '#743e22'], '#4e2a18', '#28140e', True, False)
    def barra(a, b, c, d):
        t.pol([(a + .008, b + .014), (c + .008, b + .014), (c + .008, d + .014), (a + .008, d + .014)], rgb('#1e1014'), .6)
        t.pol([(a, b), (c, b), (c, d), (a, d)], rgb('#50545f'))
        t.pol([(a, b), (c, b), (c, b + .014), (a, b + .014)], rgb('#99a0ae')); t.pol([(a, b), (a + .012, b), (a + .012, d), (a, d)], rgb('#848a98'))
        for _ in range(14): t.pincelada(t.r.uniform(a + .02, c - .02), t.r.uniform(b + .02, d - .02), .2, .04, .02, rgb(t.r.choice(['#646a78', '#434650', '#767c8a'])), .6)
    barra(0, 0, 1, .085); barra(0, .915, 1, 1); barra(.0, 0, .085, 1); barra(.915, 0, 1, 1); barra(.22, 0, .3, 1); barra(.7, 0, .78, 1)
    for x in (.042, .26, .74, .958):
        for y in (.042, .3, .66, .958): t.pedra(x, y, .021, '#8d93a2', 1)
    t.pol([(.41, .3), (.59, .3), (.61, .36), (.6, .56), (.5, .63), (.4, .56), (.39, .36)], rgb('#6a4210')); t.pol([(.42, .31), (.58, .31), (.595, .36), (.585, .55), (.5, .61), (.415, .55), (.405, .36)], rgb('#d2a23c'))
    t.pol([(.42, .31), (.58, .31), (.57, .35), (.43, .35)], rgb('#f6d880')); t.pedra(.5, .43, .03, '#3a2010', 1, 0); t.pol([(.49, .43), (.51, .43), (.52, .53), (.48, .53)], rgb('#2a160c'))

@textura('gaia_prop_cerca_01')
def _(t):
    tabuas(t, 4, ['#a5805a', '#93704c', '#b28e66'], '#6e5034', '#453020')
    for _ in range(9): t.pincelada(t.r.random(), t.r.random(), .3, .1, .03, rgb('#7f9a4a'), .5)

@textura('gaia_arvore_tronco_01')
def _(t): return recolorir(emendar(original('casca_prateada'), t.n, (809, 805)), ['#2e1a14', '#5a3622', '#7e5030', '#a06c40', '#c99a60'])

@textura('gaia_arvore_folhas_01')
def _(t): return recolorir(emendar(original('folhas_acafrao'), t.n, (800, 803)), ['#1c4a26', '#2f7030', '#4c9636', '#79b83e', '#b9d957'])

@textura('gaia_arbusto_folhas_01')
def _(t):
    t.pol([(0, 0), (1, 0), (1, 1), (0, 1)], rgb('#1f4d2a')); t.pinceladas(200, .1, .06, ['#1f4d2a', '#28602e'], None, (.6, .9))
    for k, c, e in ((260, ['#2f6e32', '#377d36'], .075), (240, ['#4a9438', '#58a43c'], .065), (120, ['#7dbb44', '#9ccc50'], .05)):
        for _ in range(k): t.folha(t.r.random(), t.r.random(), t.r.random() * 6.3, e * t.r.uniform(.7, 1.3), e * .5, rgb(t.r.choice(c)))
    for x, y in t.pontos(16): t.pedra(x, y, .014, t.r.choice(['#d84432', '#e8603c']), 1)

@textura('gaia_minerio_ferro_01')
def _(t):
    rocha(t, ['#75716f', '#8a857f', '#9b958c', '#68646a'])
    for _ in range(7):
        x, y, a = t.r.random(), t.r.random(), t.r.uniform(-.9, -.1)
        for i in range(8):
            t.lasca(x, y, t.r.uniform(.035, .06), rgb(t.r.choice(['#9a5228', '#b8652e', '#7c3e20', '#d08440'])), .3, .95)
            a += t.r.uniform(-.4, .4); x += math.cos(a) * .045; y += math.sin(a) * .045

# ---------------------------------------------------------------- MUNDO 1: MERCÚRIO
@textura('mercurio_chao_terra-laranja_01', 1024)
def _(t):
    c = ['#cf4a22', '#dc5a28', '#c24020', '#e66e30', '#b83c20']
    t.mosaico(44, c, .16); t.mosaico(110, c, .16); t.pinceladas(1300, .08, .018, c, -.5, (.15, .4), .6)
    for x, y in t.pontos(9): t.racha(x, y, .42, .011, rgb('#6a1c16'), ramos=3)
    for x, y in t.pontos(12):
        for _ in range(38): t.pedra(x + t.r.gauss(0, .035), y + t.r.gauss(0, .035), t.r.uniform(.0015, .005), t.r.choice(['#f0a832', '#e8922a', '#ffc64a']), 1, 0)
    for x, y in t.pontos(64): t.pedra(x, y, t.r.uniform(.006, .018), t.r.choice(['#d84a28', '#c8842e', '#c23a22', '#cfd4da']))

@textura('mercurio_chao_terra-pedras_01', 1024)
def _(t): return emendar(original('terra_pedras'), t.n, (1500, 1500), .06)

@textura('mercurio_chao_estrada-pedra_01', 1024)
def _(t):
    t.pinceladas(500, .1, .03, ['#b8502a', '#a5441f', '#c96432'], None, (.4, .8))
    P = t.pontos(46)
    from scipy.spatial import Voronoi
    Q = np.array([p + [a, b] for a in (-1, 0, 1) for b in (-1, 0, 1) for p in P]); V = Voronoi(Q)
    for i in range(4 * len(P), 5 * len(P)):
        f = V.vertices[V.regions[V.point_region[i]]]; m = f.mean(0); s = t.r.uniform(.86, .91)
        f = m + (f - m) * s
        # quinas chanfradas
        g = []
        for j in range(len(f)): g += [f[j] + (f[j - 1] - f[j]) * .16, f[j] + (f[(j + 1) % len(f)] - f[j]) * .16]
        c = tom(rgb(t.r.choice(['#ccd0d4', '#dcd9d2', '#bcc2ca', '#d4d2cc'])), t.r.uniform(-.08, .06))
        t.pol([p + [.006, .01] for p in g], rgb('#5a2018'), .75); d = [m + (p - m) * .86 - [.001, .003] for p in g]
        for j in range(len(g)):
            k = (j + 1) % len(g); n = (g[j] + g[k]) / 2 - m; n /= np.linalg.norm(n) + 1e-9
            t.pol([g[j], g[k], d[k], d[j]], tom(c, -(n[0] * .3 + n[1] * .8) * .38))
        t.pol(d, tom(c, .05)); q = m + [t.r.uniform(-.02, .02), t.r.uniform(-.02, .02)]
        for j in range(0, len(d), 2): t.pol([d[j], d[(j + 2) % len(d)], q], tom(c, t.r.uniform(-.1, .14)), .7)
        if t.r.random() < .35: t.racha(*m, .08, .004, rgb('#7e8490'), ramos=1, a=.7)
    for _ in range(160): t.pedra(t.r.random(), t.r.random(), t.r.uniform(.0015, .005), t.r.choice(['#f0a832', '#e8922a']), 1, 0)

def glifo(t, x, y, s, qual, cor, a=1):
    """Símbolos de Hermes em traço reto: asa, caduceu, seta, encruzilhada, sandália."""
    q = lambda p: [(x + u * s, y + v * s) for u, v in p]; w = s * .11
    L = {'asa': [[(-.5, .3), (.1, .3), (.5, -.35)], [(-.35, .1), (.12, .1), (.38, -.35)], [(-.2, -.1), (.1, -.1), (.24, -.35)]],
         'caduceu': [[(0, -.5), (0, .5)], [(-.24, -.24), (0, -.1), (.24, .06), (0, .24), (-.12, .34)], [(.24, -.24), (0, -.1), (-.24, .06), (0, .24), (.12, .34)], [(-.4, -.45), (0, -.36), (.4, -.45)]],
         'seta': [[(-.45, 0), (.45, 0)], [(.15, -.3), (.45, 0), (.15, .3)]],
         'cruz': [[(-.45, 0), (.45, 0)], [(0, -.45), (0, .45)], [(-.2, -.2), (.2, -.2), (.2, .2), (-.2, .2), (-.2, -.2)]],
         'pe': [[(-.4, .25), (.4, .25), (.4, .1), (.05, .02), (-.1, -.3)], [(-.4, .25), (-.35, -.3), (-.1, -.3)], [(-.35, -.1), (-.5, -.4)], [(-.35, 0), (-.6, -.2)]]}[qual]
    for p in L:
        t.traco([(u + w * .35, v + w * .45) for u, v in q(p)], w, tom(cor, .75), .75 * a); t.traco(q(p), w, cor, a)

@textura('mercurio_pedra_marco-gravado_01', 512)
def _(t):
    c = ['#c9c6c0', '#b9b8b6', '#d6d2c8', '#a9acb0']
    t.mosaico(18, c, .16); t.pinceladas(420, .14, .035, c, None, (.2, .5))
    for i, g in enumerate(['asa', 'caduceu', 'cruz', 'pe']): glifo(t, .25 + (i % 2) * .5, .25 + (i // 2) * .5, .3, g, rgb('#b04a22'))
    for v in (0, .5):
        t.traco([(0, v), (1, v)], .012, rgb('#7c7f88'), .8); t.traco([(0, v + .011), (1, v + .011)], .006, rgb('#f0ece0'), .8)
    for _ in range(3): t.racha(t.r.random(), t.r.random(), .2, .006, rgb('#6e7078'))

@textura('mercurio_arvore_tronco-prateado_01')
def _(t): return emendar(original('casca_prateada'), t.n, (809, 805))

@textura('mercurio_madeira_meio-prateada_01')
def _(t): tabuas(t, 5, ['#a7a19c', '#9a9696', '#b5aba0', '#a08c7a'], '#c06a3c', '#4a3a3c')

@textura('mercurio_arvore_folhas-acafrao_01')
def _(t): return emendar(original('folhas_acafrao'), t.n, (800, 803))

@textura('mercurio_liquido_mercurio_01', 512, 1.2, (.12, .05))
def _(t):
    N = t.S; y, x = np.mgrid[0:N, 0:N] / N * 2 * np.pi
    f = np.sin(x + 1.3 * np.sin(y + .6 * np.sin(2 * x))) + .7 * np.sin(2 * y + 1.5 * np.sin(x) + 1) + .45 * np.sin(3 * x - 2 * y + 1.2 * np.sin(2 * y))
    f = (f - f.min()) / (f.max() - f.min()); k = np.floor(f * 6.999); R = np.array([rgb(c) for c in ['#4a5260', '#6b7585', '#8f9aab', '#b3bdca', '#d2dae2', '#eef3f6', '#ffffff']])
    b = R[k.astype(int)]; borda = ((f * 7) % 1) < .1; b[borda & (k > 0)] = b[borda & (k > 0)] * .5 + 127
    t.im = Image.fromarray(b.astype(np.uint8)).convert('RGBA'); t.d = ImageDraw.Draw(t.im, 'RGBA')
    for p in t.pontos(12): t.pincelada(*p, .4, t.r.uniform(.05, .12), .012, (255, 255, 255), .8)
    return t.pronta(0)

@textura('mercurio_minerio_mercurio_01', 512, 1.6, (.7, .22))
def _(t):
    rocha(t, ['#3a3844', '#474552', '#565260', '#2f2d38'])
    for x, y in t.pontos(34):
        s = t.r.uniform(.012, .042)
        for e, c, dy in ((1.15, '#1c1a24', .2), (1, '#8a96a8', 0), (.78, '#c3cdd8', -.1), (.35, '#ffffff', -.35)):
            t.pol([(x + math.cos(a) * s * e - s * (.3 if e < .5 else 0), y + math.sin(a) * s * e * 1.12 + dy * s) for a in np.linspace(0, 6.0, 11)], rgb(c), .95)

@textura('mercurio_telhado_prateado_01', 1024, 1.4, (.5, .12))
def _(t):
    def placa(x, y, w, h):
        c = tom(rgb(t.r.choice(['#b4bcc8', '#a2abb9', '#c6ccd4', '#98a2b2'])), t.r.uniform(-.06, .06))
        f = [(x + .005, y - h * .1), (x + w - .005, y - h * .1), (x + w - .005, y + h * .8), (x + w * .5, y + h * 1.25), (x + .005, y + h * .8)]
        t.pol([(a, b + .02) for a, b in f], rgb('#3c2a36'), .8); t.pol(f, c); t.pol([f[0], (x + w * .5, y - h * .1), f[3], f[4]], tom(c, .22), .8)
        t.pincelada(x + w * .28, y + h * .5, 1.3, h * .7, w * .1, tom(c, .7), .6); t.pincelada(x + w * .75, y + h * .5, 1.7, h * .7, w * .12, tom(c, -.22), .5)
        t.traco([f[4], f[3], f[2]], .008, tom(c, .7), .8)
        if t.r.random() < .16: t.pol([(x + w * .22, y + h * .99), (x + w * .5, y + h * 1.25), (x + w * .78, y + h * .99), (x + w * .5, y + h * 1.08)], rgb('#e8742c'))
    fileiras(t, 6, 6, placa)

@textura('mercurio_parede_pedra-clara_01', 1024)
def _(t):
    blocos(t, 4, 2, ['#dcd6c8', '#cfccc4', '#e6dfcf', '#c6c6c4'], '#9a9088', .009, .7)
    t.pol([(0, .468), (1, .468), (1, .532), (0, .532)], rgb('#8c3c1c')); t.pol([(0, .474), (1, .474), (1, .524), (0, .524)], rgb('#e8742c'))
    for i in range(8):
        x = i / 8; t.pol([(x, .524), (x + .0625, .478), (x + .125, .524)], rgb('#ffa64a')); t.pol([(x + .0625, .478), (x + .125, .524), (x + .0625, .524)], rgb('#d05c20'), .7)
    t.traco([(0, .472), (1, .472)], .005, rgb('#ffd08a'), .9)

@textura('mercurio_tecido_tenda_01', 512)
def _(t):
    K = 6
    for i in range(K):
        c = rgb('#ef7a26' if i % 2 else '#f4ead6'); x, w = i / K, 1 / K
        t.pol([(x, 0), (x + w, 0), (x + w, 1), (x, 1)], c)
        for _ in range(60): t.pincelada(x + w * t.r.uniform(.12, .88), t.r.random(), 1.57 + t.r.gauss(0, .06), t.r.uniform(.1, .35), w * t.r.uniform(.05, .16), tom(c, t.r.uniform(-.2, .2)), .4)
        t.traco([(x, 0), (x, 1)], .006, tom(c, -.4), .8)
        for j in range(24): t.traco([(x + .012, j / 24), (x + .012, j / 24 + .02)], .003, tom(c, .5), .9)

@textura('mercurio_dodo_penas_01', 512)
def _(t):
    def pena(x, y, w, h):
        x += w / 2; w *= 1.25; h *= 1.9; c = tom(rgb(t.r.choice(['#ee7420', '#f58c26', '#f9a72c', '#e0601c', '#fbbb3c'])), t.r.uniform(-.08, .05))
        f = [(x, y - h * .3), (x + w * .42, y), (x + w * .46, y + h * .35), (x + w * .2, y + h * .62), (x, y + h * .7), (x - w * .2, y + h * .62), (x - w * .46, y + h * .35), (x - w * .42, y)]
        t.pol([(a, b + .014) for a, b in f], rgb('#7a2410'), .6); t.pol(f, c); t.pol(f[:1] + f[4:], tom(c, .16), .8)
        for s in (-1, 1):
            for k in range(4): t.traco([(x, y + h * (.05 + k * .13)), (x + s * w * .4, y + h * (.2 + k * .12))], .004, tom(c, -.3), .5)
        t.traco([(x, y - h * .2), (x, y + h * .66)], .008, tom(c, .55), .9); t.traco([f[3], f[4], f[5]], .006, tom(c, .5), .8)
    fileiras(t, 8, 7, pena)

@textura('mercurio_dodo_couro_01', 512)
def _(t):
    from scipy.spatial import Voronoi
    t.pol([(0, 0), (1, 0), (1, 1), (0, 1)], rgb('#7a3418')); P = t.pontos(150)
    Q = np.array([p + [a, b] for a in (-1, 0, 1) for b in (-1, 0, 1) for p in P]); V = Voronoi(Q)
    for i in range(4 * len(P), 5 * len(P)):
        f = V.vertices[V.regions[V.point_region[i]]]; m = f.mean(0); c = tom(rgb(t.r.choice(['#b8602e', '#a85428', '#c46c36', '#9c4c26'])), t.r.uniform(-.08, .08))
        g = m + (f - m) * .88; t.pol(g, tom(c, -.14)); t.pol(m + (f - m) * .7 - [.002, .004], tom(c, .1)); t.pincelada(*(m - [.008, .012]), .2, .024, .008, tom(c, .4), .6)
    t.pinceladas(50, .16, .04, ['#c87a40', '#8c4422'], .2, (.08, .18), .5)

# ---- recortes com transparência (não repetem)
def recorte(t):
    t.alfa = True; t.im = Image.new('RGBA', (t.S, t.S), (90, 50, 40, 0)); t.d = ImageDraw.Draw(t.im, 'RGBA')

@textura('mercurio_prop_flor-roxa_01', 512)
def _(t):
    recorte(t)
    for x, y, s in ((.5, .3, .19), (.27, .45, .14), (.74, .47, .15), (.4, .6, .1), (.62, .64, .1)):
        t.traco([(x, y), (.5 + (x - .5) * .4, .75), (.5, .99)], .022, rgb('#6a7a2c'))
    for x, a in ((.5, -2.5), (.5, -.6), (.48, -2.1), (.52, -1.1)): t.folha(x, .97, a, .36, .11, rgb('#d8922c'))
    for x, y, s in ((.5, .3, .19), (.27, .45, .14), (.74, .47, .15), (.4, .6, .1), (.62, .64, .1)): t.flor(x, y, s, '#9a48c8', petalas=6)
    return t.pronta()

@textura('mercurio_prop_bandeirola_01', 512)
def _(t):
    recorte(t); c = ['#ef7a26', '#d6dbe2', '#f9b13a', '#f4ead6']
    ys = [.12 + .1 * math.sin(math.pi * i / 16) for i in range(17)]
    for i in range(4):
        a, b = i / 4 + .02, (i + 1) / 4 - .02; k = i * 4; y = (ys[k] + ys[k + 4]) / 2; co = rgb(c[i])
        t.pol([(a, ys[k] + .01), (b, ys[k + 4] + .01), (b - .01, y + .5), ((a + b) / 2, y + .66), (a + .01, y + .5)], co); t.pol([((a + b) / 2, y), (b, ys[k + 4] + .01), (b - .01, y + .5), ((a + b) / 2, y + .66)], tom(co, -.16))
        for _ in range(10): t.pincelada(t.r.uniform(a + .05, b - .05), y + t.r.uniform(.1, .45), 1.57, .14, .02, tom(co, t.r.uniform(-.12, .25)), .5)
        glifo(t, (a + b) / 2, y + .26, .15, ['asa', 'caduceu', 'seta', 'cruz'][i], rgb('#7a2c14'))
    t.traco([(i / 16, ys[i]) for i in range(17)], .022, rgb('#6a4a30')); t.traco([(i / 16, ys[i] - .005) for i in range(17)], .007, rgb('#c09a68'))
    return t.pronta()

@textura('mercurio_prop_placa-estrada_01', 512)
def _(t):
    recorte(t)
    t.pol([(.46, .1), (.54, .1), (.55, 1), (.45, 1)], rgb('#8f8b8c')); t.pol([(.46, .1), (.485, .1), (.48, 1), (.45, 1)], rgb('#c4c0bc'))
    for y, s, g in ((.17, 1, 'asa'), (.47, -1, 'cruz')):
        q = lambda p: [(.5 + s * u, y + v) for u, v in p]; f = [(-.38, 0), (.3, .01), (.45, .11), (.3, .22), (-.38, .21), (-.35, .11)]
        t.pol([(a, b + .02) for a, b in q(f)], rgb('#3a2020')); t.pol(q(f), rgb('#b9aea4')); t.pol(q([(-.38, 0), (.3, .01), (.36, .05), (-.37, .05)]), rgb('#ddd4c8'))
        for _ in range(18): t.pincelada(.5 + s * t.r.uniform(-.28, .24), y + t.r.uniform(.05, .18), .02, .2, .014, rgb(t.r.choice(['#9a8f88', '#cfc5b8', '#c88a5c'])), .5)
        glifo(t, .5 - s * .16, y + .11, .15, g, rgb('#c24e1c')); glifo(t, .5 + s * .14, y + .11, .15 * s, 'seta', rgb('#c24e1c'))
    return t.pronta()

@textura('mercurio_dodo_garra-pena_01', 512, 1.5, (.45, .1))
def _(t):
    recorte(t)
    E = [(.5 + .16 * math.sin(u * 2.2) - .1, .96 - u * .92) for u in np.linspace(0, 1, 15)]; W = [.02, .05, .1, .14, .165, .175, .175, .165, .15, .13, .105, .08, .055, .03, .0]
    for s, c in ((-1, '#6e7684'), (1, '#424855')):
        b = [(E[i][0] + s * W[i], E[i][1] + W[i] * .35) for i in range(15)]; t.pol(E + b[::-1], rgb(c))
        for i in range(2, 13):
            t.pol([E[i], (E[i][0] + s * W[i] * 1.08, E[i][1] + W[i] * .1), (E[i][0] + s * W[i] * .98, E[i][1] + W[i] * .5)], tom(rgb(c), t.r.uniform(-.2, .32)), .85)
            t.traco([E[i], b[i]], .006, tom(rgb(c), -.6), .7)
    t.traco(E, .03, rgb('#23262f')); t.traco([(a - .006, b) for a, b in E], .012, rgb('#dfe6ee'))
    return t.pronta()

# ---------------------------------------------------------------- COMUM
@textura('comum_metal_ferro_01', 512, 1.5, (.6, .1))
def _(t): metal(t, ['#5f636c', '#737882', '#888e98', '#a4aab2'])
@textura('comum_metal_prata_01', 512, 1.2, (.42, .1))
def _(t): metal(t, ['#98a0ac', '#b0b8c2', '#c8ced6', '#e2e6ea'], 18)
@textura('comum_metal_latao_01', 512, 1.3, (.5, .1))
def _(t): metal(t, ['#8c6428', '#aa7e34', '#c69a44', '#e4c06a'], 20)
@textura('comum_couro_marrom_01')
def _(t):
    c = ['#6a4028', '#7a4c30', '#5c3622', '#8a5838']; t.mosaico(26, c, .1); t.pinceladas(700, .1, .025, c, .4, (.2, .45), .6)
    for _ in range(26): t.racha(t.r.random(), t.r.random(), .1, .004, rgb('#3a2014'), ramos=1, a=.6)
    t.pinceladas(60, .06, .006, ['#b88658'], .4, (.3, .6), .5)
@textura('comum_pedra_molhada_01', 512, 1.8, (.35, .16))
def _(t):
    rocha(t, ['#4c545c', '#5a646c', '#687278', '#434a54']); t.pinceladas(16, .1, .014, ['#8fa4b0', '#a8bcc6'], -.4, (.3, .5), .3)


def pintar(a):
    nome, v = a; f, n, normal, rug = T[nome]; biome = nome.split('_')[0]
    t = Tela(n, {'gaia': '#8a6a48', 'mercurio': '#c0562c'}.get(biome, '#6a6660'), sum(map(ord, nome)) * 7 + v * 101)
    im = f(t) or t.pronta()
    base = os.path.join(SAIDA, biome, nome[:-2] + '%02d' % v); os.makedirs(os.path.dirname(base), exist_ok=True)
    im.save(base + '.png', optimize=True)
    if normal: normal_de(im, normal).save(base + '_normal.png', optimize=True)
    if rug: rugosidade_de(im, *rug).save(base + '_roughness.png', optimize=True)
    return nome


if __name__ == '__main__':
    v = int(sys.argv[sys.argv.index('--variacao') + 1]) if '--variacao' in sys.argv else 1
    filtro = sys.argv[1] if len(sys.argv) > 1 and not sys.argv[1].startswith('--') else ''
    with Pool() as p:
        for n in p.imap_unordered(pintar, [(n, v) for n in T if filtro in n]): print('ok', n)
