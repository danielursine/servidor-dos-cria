#!/usr/bin/env python3
"""Confere nome, tamanho e emenda de cada textura do pacote. Sai com erro se algo falhar."""
import glob, os, re, sys
import numpy as np
from PIL import Image
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'recursos', 'texturas')
ruins = 0; total = 0
for f in sorted(glob.glob(R + '/*/*.png')):
    n = os.path.basename(f)[:-4]; im = Image.open(f); a = np.asarray(im.convert('RGBA')).astype(float); e = []; total += 1
    if not re.fullmatch(r'(comum|gaia|mercurio)_[a-z]+_[a-z-]+(_[a-z-]+)?_\d\d(_normal|_roughness)?', n): e.append('nome')
    if im.size not in ((512, 512), (1024, 1024)): e.append(f'tamanho {im.size}')
    if a[..., 3].min() == 255:
        for eixo, q in ((0, 'horizontal'), (1, 'vertical')):
            # a costura não pode saltar mais do que o maior salto entre linhas vizinhas de dentro
            d = np.abs(np.diff(a[..., :3], axis=eixo)).mean(axis=(1 - eixo, 2))
            c = np.abs(np.take(a, 0, eixo) - np.take(a, -1, eixo))[:, :3].mean()
            if c > np.percentile(d, 99.5) * 1.15 + 1: e.append(f'emenda {q}: {c:.1f} contra {np.percentile(d, 99.5):.1f}')
    if e: ruins += 1; print('RUIM', n, e)
print(total, 'arquivos,', ruins, 'com problema'); sys.exit(ruins > 0)
