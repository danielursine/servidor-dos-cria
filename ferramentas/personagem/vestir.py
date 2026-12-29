"""Veste o aprendiz já assado: calça comprida, manga até a braçadeira, avental de couro e uma luva.
Não mexe em rosto, ossos nem UV: empurra os pontos da pele para fora e repinta os mesmos lugares.
Rodar UMA vez sobre a saída de assar.py:  python3 vestir.py PASTA_DE_ENTRADA PASTA_DE_SAIDA"""
import json, struct, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

DE, PARA = sys.argv[1].rstrip('/') + '/', sys.argv[2].rstrip('/') + '/'
cru = bytearray(open(DE + 'aprendiz.glb', 'rb').read())
nj = struct.unpack('<I', cru[12:16])[0]
g = json.loads(cru[20:20 + nj]); base = 28 + nj
TIPO = {5126: 'f4', 5121: 'u1', 5123: 'u2'}; LARG = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}


def ler(i):
    a = g['accessors'][i]; v = g['bufferViews'][a['bufferView']]
    return np.frombuffer(cru, TIPO[a['componentType']], a['count'] * LARG[a['type']], base + v.get('byteOffset', 0)).reshape(a['count'], -1).copy()


def gravar(i, d):
    v = g['bufferViews'][g['accessors'][i]['bufferView']]; o = base + v.get('byteOffset', 0)
    b = d.astype('f4').tobytes(); cru[o:o + len(b)] = b


prims = [m['primitives'][0] for m in g['meshes']]
A = prims[0]['attributes']
P, N, UV, J, W = (ler(A[k]) for k in ('POSITION', 'NORMAL', 'TEXCOORD_0', 'JOINTS_0', 'WEIGHTS_0'))
I = ler(prims[0]['indices']).reshape(-1, 3).astype(int)
nomes = [g['nodes'][k]['name'] for k in g['skins'][0]['joints']]
dono = np.array(nomes)[J[np.arange(len(J)), W.argmax(1)]]
pint = np.asarray(Image.open(DE + 'aprendiz_pintura.png').convert('RGB')).astype(float)
masc = np.asarray(Image.open(DE + 'aprendiz_mascara.png').convert('RGBA')).astype(float)
L, M = pint.shape[0], masc.shape[0]

# Cada face: onde está, para onde olha e de que é feita (maioria de 7 amostras).
C = P[I].mean(1); Nf = N[I].mean(1)
am = np.array([[1, 1, 1], [4, 1, 1], [1, 4, 1], [1, 1, 4], [2, 2, 1], [2, 1, 2], [1, 2, 2]], float); am /= am.sum(1, keepdims=True)
uv = np.einsum('ak,fkc->afc', am, UV[I]); q = (uv * M).astype(int).clip(0, M - 1)
feito = (masc[q[..., 1], q[..., 0]] > 128).mean(0) > 0.5
pele, roupa = feito[:, 0], feito[:, 3]
da = dono[I]
em = lambda *n: np.isin(da, n).sum(1) >= 2
x, y, z = C.T
perna = pele & em('coxa_e', 'coxa_d', 'canela_e', 'canela_d', 'quadril') & (y > 0.2) & (y < 0.75)
manga = pele & (em('braco_e', 'braco_d', 'ante_e', 'ante_d') | (em('peito', 'braco_e', 'braco_d') & (np.abs(x) > 0.135))) & (y > 1.02)
luva = pele & em('mao_e', 'dedos_e')
barra = roupa & em('coxa_e', 'coxa_d', 'canela_e', 'canela_d') & (y > 0.46) & (y < 0.665)
avental = roupa & (Nf[:, 2] < -0.25) & (y > 0.665) & em('quadril', 'tronco', 'coxa_e', 'coxa_d', 'peito')
print({k: int(v.sum()) for k, v in dict(perna=perna, manga=manga, luva=luva, barra=barra, avental=avental).items()})

# ---- forma: pontos iguais andam juntos, senão a costura do UV abre
_, u = np.unique((P * 5000).round().astype(int), axis=0, return_inverse=True); u = u.ravel()
nu = u.max() + 1
nm = np.zeros((nu, 3)); np.add.at(nm, u, N); nm /= np.linalg.norm(nm, axis=1, keepdims=True) + 1e-9
pu = np.zeros((nu, 3)); pu[u] = P


def quanto(sel, folga):
    todas = np.zeros(nu); minhas = np.zeros(nu)
    for k in range(3):
        np.add.at(todas, u[I[:, k]], 1); np.add.at(minhas, u[I[sel, k]], 1)
    f = minhas / np.maximum(todas, 1)
    return np.where(f > 0.95, 1.0, f * 0.7) * folga


d = nm * quanto(perna, 0.030)[:, None] + nm * quanto(manga, 0.020)[:, None]
# Pano de trabalho não é meia: dobras largas, fora de compasso.
dobra = 0.004 * np.sin(pu[:, 1] * 70 + pu[:, 0] * 25) * np.sin(pu[:, 2] * 40 + pu[:, 1] * 20)
d += nm * ((quanto(perna, 1) + quanto(manga, 1)) * dobra)[:, None]
# A antiga barra dobrada da bermuda encolhe até virar vinco da calça.
b = quanto(barra, 1)
for lado in (-1, 1):
    s = (b > 0) & (np.sign(pu[:, 0]) == lado)
    eixo = pu[s][:, [0, 2]].mean(0)
    d[s, 0] -= (pu[s, 0] - eixo[0]) * 0.17 * b[s]; d[s, 2] -= (pu[s, 2] - eixo[1]) * 0.17 * b[s]
for p in prims:
    k = p['attributes']['POSITION']; q3 = ler(k) + d[u]
    gravar(k, q3); g['accessors'][k]['min'] = q3.min(0).tolist(); g['accessors'][k]['max'] = q3.max(0).tolist()


# ---- tinta
def mancha(sel, lado):
    def pinta(fs):
        im = Image.new('L', (lado, lado)); de = ImageDraw.Draw(im)
        for f in fs: de.polygon([tuple(t) for t in UV[I[f]] * lado], fill=255, outline=255)
        return im
    dentro = pinta(np.flatnonzero(sel)); fora = np.asarray(pinta(np.flatnonzero(~sel))) > 0
    larga = np.asarray(dentro.filter(ImageFilter.MaxFilter(7))) > 0
    return (np.asarray(dentro) > 0) | (larga & ~fora)


def tingir(sel, cor, canal=None, liso=0.0):
    m = mancha(sel, L); luz = pint[m].mean(1, keepdims=True) / 150.0
    luz = 1 + (luz.clip(0.45, 1.12) - 1) * (1 - liso)
    pint[m] = (np.array(cor) * luz).clip(0, 255)
    mm = mancha(sel, M); masc[mm] = 0
    if canal is not None: masc[mm, canal] = 255


tingir(perna, (138, 138, 138), 3); tingir(barra, (124, 124, 124), 3, 0.85)
tingir(manga, (232, 221, 196)); tingir(luva, (120, 74, 44)); tingir(avental, (126, 80, 48))

# Relevo pintado por altura: joelho gasto, bainha do avental, punho da manga, fuligem.
rng = np.random.default_rng(5)
alt = np.full((L, L), np.nan); xis = np.full((L, L), np.nan)
for f in np.flatnonzero(perna | manga | avental):
    t = UV[I[f]] * L; a, c = np.floor(t.min(0)).astype(int).clip(0, L - 1), np.ceil(t.max(0)).astype(int).clip(0, L - 1)
    X, Y = np.meshgrid(np.arange(a[0], c[0] + 1) + .5, np.arange(a[1], c[1] + 1) + .5)
    T = np.array([t[1] - t[0], t[2] - t[0]]).T
    if abs(np.linalg.det(T)) < 1e-9: continue
    st = np.linalg.solve(T, np.stack([X.ravel() - t[0, 0], Y.ravel() - t[0, 1]]))
    ok = (st[0] > -.05) & (st[1] > -.05) & (st.sum(0) < 1.05)
    pts = P[I[f]]; v = pts[0] + st.T @ (pts[1:] - pts[0])
    yi, xi = Y.ravel()[ok].astype(int), X.ravel()[ok].astype(int)
    alt[yi, xi] = v[ok, 1]; xis[yi, xi] = v[ok, 0]
ma, mp, mm = mancha(avental, L), mancha(perna, L), mancha(manga, L)
faixa = lambda m, y0, y1: m & (alt > y0) & (alt < y1)
pint[faixa(ma, 0.64, 0.690)] *= 0.62                       # bainha
pint[faixa(ma, 0.696, 0.703)] *= 1.45                      # pesponto claro
pint[ma & (np.abs(xis) < 0.006) & (alt < 0.80)] *= 0.5     # fenda no meio
pint[faixa(mp, 0.40, 0.47)] *= 1.12                        # joelho gasto
pint[mp & (np.sin(alt * 210 + xis * 60) > 0.93)] *= 0.80   # vincos
pint[mm & (np.sin(alt * 150 + xis * 90) > 0.93)] *= 0.88
pint[faixa(mm, 1.135, 1.150)] *= 0.72                      # punho arregaçado
for _ in range(7):
    cy = rng.uniform(1.15, 1.38); cx = rng.choice([-1, 1]) * rng.uniform(0.17, 0.26); r = rng.uniform(0.012, 0.028)
    pint[mm & ((alt - cy) ** 2 + (xis - cx) ** 2 < r * r)] *= (0.80, 0.78, 0.76)

js = json.dumps(g, separators=(',', ':')).encode(); js += b' ' * (-len(js) % 4)
corpo = bytes(cru[20 + nj:])
open(PARA + 'aprendiz.glb', 'wb').write(struct.pack('<III', 0x46546C67, 2, 20 + len(js) + len(corpo)) + struct.pack('<II', len(js), 0x4E4F534A) + js + corpo)
Image.fromarray(pint.clip(0, 255).astype('u1')).save(PARA + 'aprendiz_pintura.png', optimize=True)
Image.fromarray(masc.astype('u1')).save(PARA + 'aprendiz_mascara.png', optimize=True)
