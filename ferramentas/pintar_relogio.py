#!/usr/bin/env python3
"""Pinta o mostrador do relógio de bolso e a janela de sol e lua.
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
    anel(0.965, tinta, 7); anel(0.885, tinta, 4); anel(0.62, ouro, 4)
    for i in range(100):
        a = i / 100 * math.tau; g = i % 5 == 0
        p = lambda q: (m + math.sin(a) * q * m, m - math.cos(a) * q * m)
        d.line([p(0.885), p(0.962)], fill=tinta, width=11 if g else 4)
    # Rosa dos ventos gravada no miolo.
    for i in range(16):
        a = i / 16 * math.tau; c1 = 0.50 if i % 4 == 0 else (0.38 if i % 2 == 0 else 0.26); w = 0.05
        p = lambda ang, q: (m + math.sin(ang) * q * m, m - math.cos(ang) * q * m)
        d.polygon([p(a, c1), p(a + 0.35, w * 1.6), p(a, 0.0)], fill=(196, 160, 98)); d.polygon([p(a, c1), p(a - 0.35, w * 1.6), p(a, 0.0)], fill=(218, 188, 130))
    # I a XX: cada número vale um coração. Número comprido é apertado na largura para caber nos 18 graus dele.
    f = fonte(104)
    romanos = ["XX", "I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X", "XI", "XII", "XIII", "XIV", "XV", "XVI", "XVII", "XVIII", "XIX"]
    for i, n in enumerate(romanos):
        q = Image.new("L", (520, 160), 0)
        ImageDraw.Draw(q).text((260, 80), n, font=f, fill=255, anchor="mm", stroke_width=2)
        q = q.crop(q.getbbox())
        if q.width > 104: q = q.resize((104, q.height), Image.LANCZOS)
        q = q.rotate(-i * 18, expand=True, resample=Image.BICUBIC)
        a = i / 20 * math.tau
        im.paste(tinta, (int(m + math.sin(a) * 0.76 * m - q.width / 2), int(m - math.cos(a) * 0.76 * m - q.height / 2)), q)
    im.resize((768, 768), Image.LANCZOS).save(os.path.join(SAI, "comum_relogio_mostrador_01.png"))

def astros():
    n = 512; im = Image.new("RGB", (n * 2, n)); d = ImageDraw.Draw(im)
    for lado, (alto, baixo) in enumerate([((70, 140, 190), (240, 190, 110)), ((20, 22, 62), (92, 58, 128))]):
        for y in range(n):
            k = y / n; d.line([(lado * n, y), (lado * n + n, y)], fill=tuple(int(a + (b - a) * k) for a, b in zip(alto, baixo)))
    c = n // 2
    for i in range(12):
        a = i / 12 * math.tau; r = 205 if i % 2 == 0 else 168
        d.polygon([(c + math.cos(a) * r, c + math.sin(a) * r), (c + math.cos(a + 0.2) * 120, c + math.sin(a + 0.2) * 120), (c + math.cos(a - 0.2) * 120, c + math.sin(a - 0.2) * 120)], fill=(246, 180, 60))
    d.ellipse([c - 118, c - 118, c + 118, c + 118], fill=(255, 214, 96), outline=(176, 104, 30), width=10)
    for _ in range(26):
        x, y, r = n + sorte.integers(40, n - 40), sorte.integers(40, n - 80), sorte.integers(3, 8)
        d.ellipse([x - r, y - r, x + r, y + r], fill=(236, 226, 255))
    lua = Image.new("L", (n, n), 0); dl = ImageDraw.Draw(lua)
    dl.ellipse([c - 150, c - 150, c + 150, c + 150], fill=255); dl.ellipse([c - 60, c - 175, c + 230, c + 115], fill=0)
    im.paste((238, 228, 190), (n, 0), lua)
    im.resize((256, 128), Image.LANCZOS).save(os.path.join(SAI, "comum_relogio_astros_01.png"))

mostrador(); astros()
