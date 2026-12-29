"""Pinta o rosto (textura 256, pixel visível) por opção.  python3 rosto.py pasta
u = x/altura da cabeça de -0,5 a 0,5 (esquerda dele à direita da imagem); v = 0 no queixo, 1 no topo."""
import sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
N, K = 224, 4
OP = dict(A=dict(ol=1.0, sep=.170, y=.405, br=.520, inc=.12, boca=.062, esp=.021), B=dict(ol=1.14, sep=.178, y=.392, br=.522, inc=.02, boca=.054, esp=.021), C=dict(ol=.94, sep=.168, y=.408, br=.508, inc=.20, boca=.070, esp=.028))
for q, o in OP.items():
    s = N * K; im = Image.new('RGBA', (s, s), (0, 0, 0, 0)); X = lambda u: (u + .5) * s; Y = lambda v: (1 - v) * s; W = lambda a: a * s
    def ov(d, u, v, a, b, c): d.ellipse((X(u) - W(a), Y(v) - W(b), X(u) + W(a), Y(v) + W(b)), fill=c)
    m = Image.new('RGBA', (s, s), (0, 0, 0, 0)); d = ImageDraw.Draw(m)          # rubor e sombra
    for g in (1, -1): ov(d, g * .235, .265, .085, .055, (206, 96, 72, 70))
    ov(d, 0, .262, .040, .016, (150, 78, 52, 120)); ov(d, 0, .085, .070, .018, (160, 90, 62, 70)); ov(d, 0, .325, .036, .030, (222, 120, 90, 90)); im.alpha_composite(m.filter(ImageFilter.GaussianBlur(W(.016))))
    d = ImageDraw.Draw(im); e = o['ol']; a, b = .078 * e, .066 * e; tr = (30, 20, 22, 255)
    for g in (1, -1):
        u, v = g * o['sep'], o['y']; mk = Image.new('L', (s, s), 0); dm = ImageDraw.Draw(mk)            # amêndoa: canto de fora um pouco mais alto
        arco = lambda k_, q_: [(X(u + g * a * k_ * np.cos(t)), Y(v + g * 0 + b * k_ * np.sin(t) * q_(t) + b * .16 * np.cos(t))) for t in np.linspace(0, 2 * np.pi, 60)]
        dm.polygon(arco(1, lambda t: .92 if np.sin(t) > 0 else .84), fill=255)
        ol = Image.new('RGBA', (s, s), (236, 228, 216, 255)); do = ImageDraw.Draw(ol); r = .056 * e; iu = u - g * .008
        ov(do, iu, v + .004, r, r * 1.08, (40, 23, 16, 255)); ov(do, iu, v - .014 * e, r * .74, r * .62, (82, 47, 26, 255)); ov(do, iu, v - .026 * e, r * .50, r * .30, (120, 72, 38, 255)); ov(do, iu, v + .006, r * .48, r * .54, (16, 11, 13, 255))
        do.rectangle((0, 0, s, Y(v + b * .62)), fill=None); ov(do, u, v + b * 1.35, a * 1.3, b * .62, (24, 16, 18, 120)); ov(do, iu - .020 * e, v + .022 * e, .0165 * e, .0175 * e, (255, 252, 244, 255))
        im.paste(ol, (0, 0), mk); d = ImageDraw.Draw(im)
        ci = [(X(u + g * a * 1.02 * np.cos(t)), Y(v + b * .92 * np.sin(t) + b * .16 * np.cos(t))) for t in np.linspace(.0, np.pi * .97, 40)]; cf = [(X(u + g * a * 1.10 * np.cos(t)), Y(v + b * (1.10 + .16 * np.sin(t)) * np.sin(t) + b * .20 * np.cos(t))) for t in np.linspace(np.pi * .97, -.05, 40)]
        d.polygon(ci + [(X(u + g * a * 1.26), Y(v + b * .34))] + cf[::-1][:0] + cf[::-1][::-1], fill=tr); d.line(arco(1, lambda t: .84)[33:56], fill=(120, 66, 46, 255), width=int(W(.007)))
        i, f = u - g * a * .98, u + g * a * 1.34; h0 = o['br'] - o['inc'] * .10; h1 = o['br'] + .016; h2 = h1 - .024; t = o['esp']                # sobrancelha cheia
        d.polygon([(X(i), Y(h0 - t * .9)), (X(i - g * .004), Y(h0 + t * .8)), (X(i * .45 + f * .55), Y(h1 + t * 1.25)), (X(f), Y(h2)), (X(i * .45 + f * .55), Y(h1 - t * .75))], fill=(26, 21, 26, 255))
    bw = o['boca']; d.arc((X(-bw), Y(.196), X(bw), Y(.140)), 25, 155, fill=(112, 48, 38, 255), width=int(W(.013))); ov(d, bw * .93, .160, .010, .008, (112, 48, 38, 255))
    im = im.resize((N, N), Image.BOX); im.save(f'{sys.argv[1]}/rosto_{q}.png')
