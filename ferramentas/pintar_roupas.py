"""Pinta as cinco camadas cinzentas da roupa dos moradores (pano, saia, cabelo, pele, couro).
Média 0,5: o jogo multiplica por 2 a cor de cada peça. Gera recursos/texturas/roupas.png."""
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter as gf
N = 256; rn = np.random.default_rng(7)
def ru(sx, sy=None):
    r = gf(rn.standard_normal((N, N)), (sy or sx, sx), mode='wrap'); return r / r.std()
def riscos(n, comp, larg, ang, forca):
    """Pinceladas: linhas curtas com ponta fina, que emendam na borda."""
    t = np.zeros((N, N))
    for _ in range(n):
        x, y, a = rn.uniform(0, N), rn.uniform(0, N), np.radians(rn.normal(ang, 14)); c = rn.uniform(.5, 1.4) * comp; s = rn.choice([-1, 1]) * rn.uniform(.4, 1)
        k = np.linspace(-1, 1, int(c * 2)); l = larg * (1 - k * k)
        for d in np.arange(-larg, larg + .5, .5):
            ok = abs(d) <= l; px = (x + np.cos(a) * k * c / 2 - np.sin(a) * d)[ok]; py = (y + np.sin(a) * k * c / 2 + np.cos(a) * d)[ok]
            t[py.astype(int) % N, px.astype(int) % N] = s
    return gf(t, .7, mode='wrap') * forca
u = np.arange(N); X, Y = np.meshgrid(u, u)
trama = ((X // 2 + Y // 2) % 2 - .5) * .030
pano = .5 + ru(26) * .045 + ru(9, 16) * .028 + riscos(46, 60, 2.6, 68, .10) + riscos(40, 34, 1.6, 110, .08) + trama
dob = np.zeros(N)
for x, l, f in [(10, 13, .9), (44, 9, .6), (78, 15, 1.), (118, 8, .55), (146, 14, .95), (186, 10, .7), (222, 13, .9)]:
    d = (u - x + N / 2) % N - N / 2; dob += f * np.where(d < 0, np.exp(-(d / (l * .35)) ** 2), np.exp(-(d / l) ** 2)) * -1 + f * .6 * np.exp(-((d + l * .9) / (l * .6)) ** 2)
saia = .5 + (dob - dob.mean())[None, :] * .17 * (.85 + .15 * ru(20, 40)) + ru(18) * .03 + riscos(40, 70, 1.8, 90, .07) + trama
fio = gf(rn.standard_normal((N, N)), (60, .9), mode='wrap'); fio /= fio.std(); gro = gf(rn.standard_normal((N, N)), (70, 5), mode='wrap'); gro /= gro.std()
cab = .5 + fio * .05 + np.tanh(gro * 1.5) * .10 + ru(40, 18) * .03
pele = .5 + ru(22) * .016 + ru(5) * .008 + riscos(20, 40, 2.5, 60, .025)
couro = .5 + ru(20) * .03 + ru(3) * .022 + riscos(60, 26, 1.0, 20, .16) + riscos(34, 40, 2.4, 100, .10)
t = np.vstack([np.clip(c - c.mean() + .5, .12, .92) for c in (pano, saia, cab, pele, couro)])
# Poucos tons e pontilhado: a mesma cara de pintura antiga do resto.
b = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16 - .5; q = 22.
t = np.round(t * q + np.tile(b, (t.shape[0] // 4, N // 4)) * .8) / q
Image.fromarray((np.clip(t, 0, 1) * 255).astype(np.uint8)).convert('RGB').save('recursos/texturas/roupas.png')
