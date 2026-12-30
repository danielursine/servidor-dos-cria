#!/usr/bin/env python3
"""Tira de duas pinturas nossas o chão de Vênus: relva verde com manchas rosadas e laje de mármore.
   python3 ferramentas/texturas_venus.py   (precisa de Pillow e numpy)"""
import numpy as np
from PIL import Image, ImageFilter
R = 'recursos/texturas/'
def ler(p): return np.asarray(Image.open(R + p).convert('RGB').resize((512, 512), Image.LANCZOS)).astype(float) / 255
def rampa(l, cores):
    xs = np.linspace(0, 1, len(cores)); c = np.array([[int(h[i:i + 2], 16) / 255 for i in (1, 3, 5)] for h in cores])
    return np.stack([np.interp(l, xs, c[:, i]) for i in range(3)], -1)
def norma(l): a, b = np.percentile(l, [2, 98]); return np.clip((l - a) / (b - a), 0, 1)
def gravar(a, n): Image.fromarray((np.clip(a, 0, 1) * 255).astype('uint8')).save(R + 'venus/' + n)
g = ler('gaia/gaia_chao_grama_01.png'); l = norma(g @ [.3, .59, .11])
# Mancha que se repete sem emenda: soma de senos de período inteiro.
y, x = np.mgrid[0:512, 0:512] / 512 * 2 * np.pi
m = np.sin(x * 2 + np.sin(y)) * np.cos(y * 3 + 1) + .7 * np.sin(x * 5 - y * 4 + 2) + .5 * np.sin(x * 9 + y * 7)
k = np.clip((m + (l - .5) * 1.6 - .35) * 2.2, 0, 1)[..., None]
gravar(rampa(l, ['#2c5a3c', '#5f9348', '#a8c86a']) * (1 - k) + rampa(l, ['#8a3a60', '#de86ac', '#ffd6e2']) * k, 'venus_chao_relva-rosa_01.png')
p = ler('mercurio/mercurio_chao_estrada-pedra_01.png'); l = norma(p @ [.3, .59, .11])
gravar(rampa(l ** .85, ['#6a4650', '#caa09c', '#ecd2ca', '#fff6f0']), 'venus_chao_laje-marmore_01.png')
for n in ['relva-rosa', 'laje-marmore']:
    a = np.asarray(Image.open(R + f'venus/venus_chao_{n}_01.png')).reshape(-1, 3).mean(0); print(n, '#%02x%02x%02x' % tuple(int(v) for v in a))
