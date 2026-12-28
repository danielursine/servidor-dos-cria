#!/usr/bin/env python3
"""Relevo e brilho tirados das próprias pinturas, e o ruído que varia chão, morro e nuvem.

  python3 ferramentas/pintar_relevo.py

Gera (em recursos/texturas/comum):
  relevo_camadas.webp  uma fatia por camada de camadas.webp, 256x256: R e G = inclinação, B = aspereza
  chao_relevo.webp     o mesmo para as cinco pinturas de chão, 512x512
  ruido.png            R manchas grandes, G manchas finas, B rachadura, A pegadas
Rode depois de juntar_camadas.py. Precisa de: pip install numpy pillow scipy
"""
import json, math, os
import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import gaussian_filter, zoom
from scipy.spatial import cKDTree
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'); T = os.path.join(R, 'recursos', 'texturas')
CHAO = ['gaia_chao_grama', 'gaia_chao_terra-batida', 'mercurio_chao_terra-laranja', 'mercurio_chao_terra-pedras', 'mercurio_chao_estrada-pedra']
# (aspereza média, força do relevo). Abaixo de 0,45 o material reflete o céu: é metal ou está molhado.
JEITO = {'comum_metal_prata': (.26, 1.2), 'comum_metal_ferro': (.36, 1.4), 'comum_metal_latao': (.28, 1.2), 'gaia_forja_bigorna-ferro': (.34, 1.4),
         'comum_pedra_molhada': (.5, 2.2), 'mercurio_minerio_mercurio': (.45, 2.2), 'mercurio_telhado_prateado': (.46, 2.4), 'gaia_telhado_telha-barro': (.78, 2.8),
         'gaia_pedra_cinza-quente': (.82, 2.8), 'gaia_forja_fornalha-pedra': (.8, 2.8), 'gaia_madeira_casa': (.8, 2.2), 'mercurio_madeira_meio-prateada': (.66, 2.2),
         'comum_couro_marrom': (.9, 1.2), 'mercurio_tecido_tenda': (.98, .8), 'mercurio_parede_pedra-clara': (.8, 2.2), 'mercurio_chao_estrada-pedra': (.62, 3.0), 'gaia_chao_grama': (.95, 1.2)}

def abrir(n, lado): return Image.open(os.path.join(T, n.split('_')[0], n + '_01.png')).convert('RGB').resize((lado, lado), Image.LANCZOS)

def relevo(n, lado):
    rug, forca = JEITO.get(n, (.9, 1.8))
    h = np.asarray(abrir(n, lado)).astype(float) @ [.35, .5, .15] / 255
    h = gaussian_filter(h, lado / 340, mode='wrap') * .75 + gaussian_filter(h, lado / 80, mode='wrap') * .6
    k = forca * lado / 100
    dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * k; dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * k
    w = np.sqrt(dx * dx + dy * dy + 1)
    claro = (h - h.mean()) / (h.std() + 1e-6)          # o alto, gasto pelo uso, brilha mais que o fundo
    return np.stack([-dx / w * .5 + .5, -dy / w * .5 + .5, np.clip(rug - claro * .05, 0, 1)], -1)

def empilhar(nomes, lado, arq):
    a = np.concatenate([relevo(n, lado) for n in nomes])
    Image.fromarray((a * 255).round().astype(np.uint8)).save(os.path.join(T, 'comum', arq), lossless=True, method=6)

def fbm(r, n, base, oitavas):
    s = np.zeros((n, n)); amp = 1
    for o in range(oitavas):
        k = base * 2 ** o; g = r.random((k, k)); g = np.pad(g, 3, mode='wrap')
        z = zoom(g, n / k, order=3, mode='grid-wrap', grid_mode=True); m = round(3 * n / k); s += z[m:m + n, m:m + n] * amp; amp *= .5
    lo, hi = np.percentile(s, [1, 99]); return np.clip((s - lo) / (hi - lo), 0, 1)

def rachadura(r, n, pontos):
    p = r.random((pontos, 2)); q = np.concatenate([p + [i, j] for i in (-1, 0, 1) for j in (-1, 0, 1)])
    y, x = np.mgrid[0:n, 0:n] / n; torto = np.stack([x + (fbm(r, n, 8, 3) - .5) * .05, y + (fbm(r, n, 8, 3) - .5) * .05], -1)
    d, _ = cKDTree(q).query(torto, k=2); return np.clip((d[..., 1] - d[..., 0]) / .05, 0, 1)

def pegadas(r, n):
    im = Image.new('L', (n * 2, n * 2), 0); d = ImageDraw.Draw(im)
    for _ in range(5):
        x, y, a = r.random() * n * 2, r.random() * n * 2, r.random() * 6.28
        for i in range(7):
            u = np.array([math.cos(a), math.sin(a)]); v = np.array([-u[1], u[0]]); c = np.array([x, y]) + u * i * 34 + v * (11 if i % 2 else -11)
            for e, w, l in ((-7, 5, 5), (4, 6.5, 8)):
                o = c + u * e
                for ox in (-n * 2, 0, n * 2):
                    for oy in (-n * 2, 0, n * 2): d.polygon([tuple(o + [ox, oy] + u * l * math.cos(t) + v * w * math.sin(t)) for t in np.arange(0, 6.28, .5)], fill=255)
    return gaussian_filter(np.asarray(im.resize((n, n), Image.LANCZOS)).astype(float) / 255, .7, mode='wrap')

if __name__ == '__main__':
    info = json.load(open(os.path.join(R, 'dados', 'texturas.json')))
    empilhar(sorted(info, key=lambda k: info[k]['camada']), 256, 'relevo_camadas.webp')
    empilhar(CHAO, 512, 'chao_relevo.webp')
    r = np.random.default_rng(5)
    Image.fromarray((np.stack([fbm(r, 256, 4, 5), fbm(r, 256, 10, 4), rachadura(r, 256, 34), pegadas(r, 256)], -1) * 255).astype(np.uint8), 'RGBA').save(os.path.join(T, 'comum', 'ruido.png'))
    for n in CHAO: print(n, 'media', '#%02x%02x%02x' % tuple(int(v) for v in np.asarray(abrir(n, 64)).reshape(-1, 3).mean(0)))
