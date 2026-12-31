#!/usr/bin/env python3
"""Pinta o mostrador do relógio de bolso: romanos de I a XX e trilho dos corações.
Uso: python3 ferramentas/pintar_relogio.py    (precisa de pillow, numpy, fonttools e brotli)"""
import io, math, os
import numpy as np
from fontTools.ttLib import TTFont
from PIL import Image, ImageDraw, ImageFilter, ImageFont

AQUI = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SAI = os.path.join(AQUI, "recursos/texturas/comum")
G = 1024
sorte = np.random.default_rng(7)

def fonte(tam):
    f = TTFont(os.path.join(AQUI, "recursos/fontes/titulo.woff2")); f.flavor = None
    b = io.BytesIO(); f.save(b); b.seek(0)
    return ImageFont.truetype(b, tam)

def ruido(n, passo):
    a = Image.fromarray((sorte.random((passo, passo)) * 255).astype("uint8")).resize((n, n), Image.BICUBIC)
    return np.asarray(a).astype(float) / 255 - 0.5

def mostrador():
    y, x = np.mgrid[0:G, 0:G] / (G / 2) - 1
    r = np.hypot(x, y)
    base = np.array([236, 217, 172.0])
    c = base * (1 + 0.10 * ruido(G, 9) + 0.07 * ruido(G, 40))[..., None]
    c = c * (1 - 0.42 * np.clip((r - 0.55) / 0.45, 0, 1) ** 2)[..., None]
    c = c + (np.array([150, 96, 44.0]) - c) * (np.clip(ruido(G, 6) * 2 - 0.25, 0, 1) * 0.5)[..., None]
    im = Image.fromarray(np.clip(c, 0, 255).astype("uint8")).convert("RGB")
    d = ImageDraw.Draw(im); m = G / 2
    tinta = (52, 33, 22); ouro = (150, 104, 44)
    def anel(raio, cor, larg): d.ellipse([m - raio * m, m - raio * m, m + raio * m, m + raio * m], outline=cor, width=larg)
    n = 20
    anel(0.975, tinta, 8); anel(0.925, tinta, 4)
    for i in range(n * 5):
        a = i / (n * 5) * math.tau; g = i % 5 == 0
        p = lambda q: (m + math.sin(a) * q * m, m - math.cos(a) * q * m)
        d.line([p(0.925), p(0.970)], fill=tinta, width=12 if g else 4)
    # Trilho dos corações: a mesma louça, um tom mais quente, entre dois filetes de ouro.
    faixa = Image.new("L", (G, G), 0); de = ImageDraw.Draw(faixa)
    de.ellipse([m - 0.665 * m, m - 0.665 * m, m + 0.665 * m, m + 0.665 * m], fill=90); de.ellipse([m - 0.415 * m, m - 0.415 * m, m + 0.415 * m, m + 0.415 * m], fill=0)
    im.paste((205, 172, 112), (0, 0), faixa); d = ImageDraw.Draw(im)
    anel(0.680, ouro, 9); anel(0.415, ouro, 6)
    # Miolo com raios finos gravados, quase da cor da louça.
    for i in range(72):
        a = i / 72 * math.tau
        d.line([(m + math.sin(a) * q * m, m - math.cos(a) * q * m) for q in (0.09, 0.385)], fill=(214, 190, 140), width=3)
    f = fonte(88)
    for i, t in enumerate("XX I II III IV V VI VII VIII IX X XI XII XIII XIV XV XVI XVII XVIII XIX".split()):
        q = Image.new("L", (460, 160), 0)
        ImageDraw.Draw(q).text((230, 80), t, font=f, fill=255, anchor="mm", stroke_width=2)
        q = q.crop(q.getbbox())
        if q.width > 112: q = q.resize((112, q.height), Image.LANCZOS)      # XVIII cabe na casa dele
        q = q.rotate(-i * 360 / n, expand=True, resample=Image.BICUBIC)
        a = i / n * math.tau
        im.paste(tinta, (int(m + math.sin(a) * 0.80 * m - q.width / 2), int(m - math.cos(a) * 0.80 * m - q.height / 2)), q)
    im.resize((512, 512), Image.LANCZOS).save(os.path.join(SAI, "comum_relogio_mostrador_01.png"))

mostrador()
