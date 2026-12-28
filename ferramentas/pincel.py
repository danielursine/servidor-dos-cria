"""Pincel: motor de pintura que sempre emenda nas bordas (seamless).

Tudo é desenhado no dobro do tamanho e reduzido no fim. Cada forma que passa da
borda reaparece do outro lado, por isso as texturas podem repetir sem emenda.
"""
import math, random
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy.ndimage import gaussian_filter


def rgb(h):
    h = h.lstrip('#')
    return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], float)


def mistura(a, b, t):
    return a + (b - a) * t


def tom(c, k):
    """k > 0 clareia puxando para luz quente; k < 0 escurece puxando para roxo frio."""
    alvo = np.array([255, 240, 205.]) if k > 0 else np.array([38, 20, 40.])
    return mistura(np.asarray(c, float), alvo, min(abs(k), 1))


class Tela:
    def __init__(self, n, cor, semente=1, alfa=False):
        self.n, self.S, self.alfa = n, n * 2, alfa
        self.emenda_v = True  # desligue para desenhar fileiras de telha na ordem certa
        self.r = random.Random(semente)
        self.np = np.random.default_rng(semente)
        base = tuple(int(x) for x in rgb(cor))
        self.im = Image.new('RGBA', (self.S, self.S), base + ((0,) if alfa else (255,)))
        self.d = ImageDraw.Draw(self.im, 'RGBA')
        # nos recortes, a silhueta é guardada à parte: pincelada translúcida não fura a figura
        self.sil = Image.new('L', (self.S, self.S), 0)
        self.ds = ImageDraw.Draw(self.sil)

    # coordenadas sempre de 0 a 1
    def pol(self, pts, cor, a=1.0):
        P = np.asarray(pts, float)
        c = tuple(int(min(255, max(0, x))) for x in cor) + (int(255 * a),)
        mn, mx = P.min(0), P.max(0)
        for ox in range(-math.floor(mx[0]), 1 - math.floor(mn[0])) if not self.alfa else [0]:
            for oy in range(-math.floor(mx[1]), 1 - math.floor(mn[1])) if self.emenda_v and not self.alfa else [0]:
                self.d.polygon([((x + ox) * self.S, (y + oy) * self.S) for x, y in P], fill=c)
        if self.alfa and a >= .9: self.ds.polygon([(x * self.S, y * self.S) for x, y in P], fill=255)

    def pincelada(self, x, y, ang, comp, larg, cor, a=.6):
        """Traço chanfrado, mais grosso no meio, com ponta quebrada."""
        r = self.r
        u, v = np.array([math.cos(ang), math.sin(ang)]), np.array([-math.sin(ang), math.cos(ang)])
        c = np.array([x, y])
        q = [c - u * comp * .5 + v * larg * r.uniform(-.3, .3), c - u * comp * .28 + v * larg * .5,
             c + u * comp * .2 + v * larg * r.uniform(.35, .6), c + u * comp * .5 + v * larg * r.uniform(-.2, .3),
             c + u * comp * .25 - v * larg * .5, c - u * comp * .3 - v * larg * r.uniform(.3, .5)]
        self.pol(q, cor, a)

    def pinceladas(self, n, comp, larg, cores, ang=None, a=(.25, .6), abre=.35, onde=None):
        r = self.r
        cores = [rgb(c) if isinstance(c, str) else c for c in cores]
        for _ in range(n):
            x, y = r.random(), r.random()
            if onde and not onde(x, y): continue
            an = r.uniform(0, math.pi) if ang is None else (ang(x, y) if callable(ang) else ang) + r.gauss(0, abre)
            k = r.uniform(.5, 1.4)
            self.pincelada(x, y, an, comp * k, larg * k * r.uniform(.7, 1.3), tom(r.choice(cores), r.uniform(-.08, .08)), r.uniform(*a))

    def mosaico(self, celulas, cores, forca=.12):
        """Facetas grandes: triângulos em torno de pontos sorteados."""
        for c in self.pontos(celulas):
            for _ in range(2):
                self.lasca(c[0], c[1], .75 / math.sqrt(celulas), rgb(self.r.choice(cores)), forca)

    def lasca(self, x, y, raio, cor, forca=.12, a=.55):
        r = self.r
        k = r.randint(4, 6); a0 = r.random() * 6
        p = [(x + math.cos(a0 + i * 6.283 / k) * raio * r.uniform(.7, 1.25), y + math.sin(a0 + i * 6.283 / k) * raio * r.uniform(.7, 1.25)) for i in range(k)]
        m = (x + r.uniform(-.3, .3) * raio, y + r.uniform(-.3, .3) * raio)
        for i in range(k):
            q = p[(i + 1) % k]
            luz = -((p[i][0] + q[0]) / 2 - x + (p[i][1] + q[1]) / 2 - y) / raio * .6
            self.pol([p[i], q, m], tom(cor, luz * forca * 1.6 + r.uniform(-forca, forca) * .5), a)

    def pontos(self, n):
        """Pontos bem espalhados, respeitando a emenda."""
        pts = []
        for _ in range(n):
            best, bd = None, -1
            for _ in range(12):
                c = np.array([self.r.random(), self.r.random()])
                dd = min((np.linalg.norm((c - p + .5) % 1 - .5) for p in pts), default=1)
                if dd > bd: best, bd = c, dd
            pts.append(best)
        return pts

    def pedra(self, x, y, raio, cor, achata=.8, sombra=.4, ang=None):
        """Pedra facetada: sombra, saia escura, topo claro com brilhos."""
        r = self.r; cor = rgb(cor) if isinstance(cor, str) else cor
        k = r.randint(6, 9); giro = r.random() * 3 if ang is None else ang
        cg, sg = math.cos(giro), math.sin(giro)
        def pt(i, e):
            a = i * 6.283 / k; q = rr[i % k] * raio * e
            u, v = math.cos(a) * q, math.sin(a) * q * achata
            return (x + u * cg - v * sg, y + u * sg + v * cg)
        rr = [r.uniform(.82, 1.12) for _ in range(k)]
        fora = [pt(i, 1) for i in range(k)]
        if sombra: self.pol([(a + raio * .12, b + raio * .18) for a, b in fora], (45, 18, 30), sombra)
        dentro = [(a - raio * .06, b - raio * .1) for a, b in (pt(i, r.uniform(.5, .68)) for i in range(k))]
        for i in range(k):
            j = (i + 1) % k
            mx, my = (fora[i][0] + fora[j][0]) / 2 - x, (fora[i][1] + fora[j][1]) / 2 - y
            luz = -(mx * .45 + my * .9) / raio
            self.pol([fora[i], fora[j], dentro[j], dentro[i]], tom(cor, luz * .42 + r.uniform(-.05, .05)))
        m = (x + r.uniform(-.2, .2) * raio, y + r.uniform(-.25, .1) * raio)
        for i in range(k): self.pol([dentro[i], dentro[(i + 1) % k], m], tom(cor, .14 + r.uniform(-.07, .1)))
        for i in range(k):
            j = (i + 1) % k
            if dentro[i][1] + dentro[j][1] < 2 * y - raio * .3:
                self.traco([dentro[i], dentro[j]], raio * .05, tom(cor, .5), .6)

    def traco(self, pts, larg, cor, a=1.0, afina=False):
        for i in range(len(pts) - 1):
            p, q = np.array(pts[i], float), np.array(pts[i + 1], float)
            d = q - p; L = np.linalg.norm(d)
            if L < 1e-6: continue
            v = np.array([-d[1], d[0]]) / L * .5
            k0, k1 = (1 - i / (len(pts) - 1), 1 - (i + 1) / (len(pts) - 1)) if afina else (1, 1)
            self.pol([p - v * larg * k0, q - v * larg * k1, q + v * larg * k1, p + v * larg * k0], cor, a)

    def racha(self, x, y, comp, larg, cor, ang=None, ramos=2, a=.9):
        r = self.r; an = r.random() * 6.283 if ang is None else ang
        pts = [(x, y)]
        for i in range(9):
            an += r.uniform(-.55, .55)
            pts.append((pts[-1][0] + math.cos(an) * comp / 9, pts[-1][1] + math.sin(an) * comp / 9))
        self.traco([(p[0] + larg * .5, p[1] + larg * .6) for p in pts], larg * .7, tom(cor, .45), .35, True)
        self.traco(pts, larg, cor, a, True)
        for _ in range(ramos):
            i = r.randint(2, 6)
            self.racha(*pts[i], comp * .45, larg * .6, cor, an + r.choice([-1, 1]) * r.uniform(.6, 1.2), 0, a)

    def folha(self, x, y, ang, comp, larg, cor, luz=.1):
        u = np.array([math.cos(ang), math.sin(ang)]); v = np.array([-u[1], u[0]]); p = np.array([x, y])
        a, b = p + u * comp, p + u * comp * .45
        self.pol([p, b + v * larg * .5, a], tom(cor, luz)); self.pol([p, b - v * larg * .5, a], tom(cor, luz - .16))
        self.traco([p, a], larg * .07, tom(cor, luz + .25), .5, True)

    def flor(self, x, y, raio, cor, miolo='#f7c93a', petalas=5):
        a0 = self.r.random() * 6
        for i in range(petalas):
            a = a0 + i * 6.283 / petalas
            self.folha(x, y, a, raio, raio * .75, rgb(cor), .12)
        self.pedra(x, y, raio * .24, miolo, 1, 0)

    def pronta(self, granulo=2.0):
        if self.alfa: self.im.putalpha(self.sil)
        im = self.im.resize((self.n, self.n), Image.LANCZOS)
        a = np.asarray(im).astype(float)
        if not self.alfa and granulo:
            # Cerdas do pincel: riscos longos de baixo contraste, nunca ruído de foto.
            z = self.np.standard_normal((self.n, self.n))
            z = gaussian_filter(z, (1.0, 7), mode='wrap'); z /= z.std()
            a[..., :3] += z[..., None] * granulo
        return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).convert('RGBA' if self.alfa else 'RGB')


def normal_de(im, forca=2.0, suave=1.2):
    """Normal map (OpenGL, Y para cima) tirado do claro/escuro da pintura."""
    h = gaussian_filter(np.asarray(im.convert('L')).astype(float) / 255, suave, mode='wrap')
    dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * forca * 4
    dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * forca * 4
    v = np.dstack([-dx, dy, np.ones_like(h)]); v /= np.linalg.norm(v, axis=2, keepdims=True)
    return Image.fromarray(((v * .5 + .5) * 255).astype(np.uint8))


def rugosidade_de(im, base, varia):
    """Claro = mais liso. base e varia de 0 a 1."""
    h = gaussian_filter(np.asarray(im.convert('L')).astype(float), 1.5, mode='wrap'); h = (h - h.mean()) / (h.std() + 1e-6)
    return Image.fromarray((np.clip(base - h * varia, .05, 1) * 255).astype(np.uint8))


def emendar(im, n, periodo=None, margem=.09):
    """Recorta um período e dissolve as bordas para a repetição fechar."""
    a = np.asarray(im.convert('RGB')).astype(float)
    px, py = periodo or (int(a.shape[1] / (1 + margem)), int(a.shape[0] / (1 + margem)))
    for eixo, p in ((1, px), (0, py)):
        m = min(a.shape[eixo] - p, int(p * margem))
        t = np.linspace(0, 1, m); t = (t * t * (3 - 2 * t))
        t = t[None, :, None] if eixo else t[:, None, None]
        ini, fim = np.take(a, range(m), eixo), np.take(a, range(p, p + m), eixo)
        junto = fim * (1 - t) + ini * t
        a = np.concatenate([junto, np.take(a, range(m, p), eixo)], eixo)
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).resize((n, n), Image.LANCZOS)


def recolorir(im, rampa, satura=1.0):
    """Troca a paleta mantendo as pinceladas: luminância -> rampa de cores."""
    g = np.asarray(im.convert('L')).astype(float); lo, hi = np.percentile(g, [1, 99])
    g = np.clip((g - lo) / (hi - lo), 0, 1); R = np.array([rgb(c) for c in rampa]); x = np.linspace(0, 1, len(R))
    return Image.fromarray(np.dstack([np.interp(g, x, R[:, i]) for i in range(3)]).astype(np.uint8))
