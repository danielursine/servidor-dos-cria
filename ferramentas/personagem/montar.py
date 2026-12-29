"""Ferreiro montado sobre peças prontas do Quaternius (CC0): roupa Peasant, corpo base (cabeça e mãos) e cabelos.
    python3 montar.py pasta_dos_packs character.glb pasta_saida
Só acessórios que não existem nos packs são nossos (X de couro, avental, bandana, bolsa, relógio, martelo, fivela).
Frente = +z, direita dele = -x, metros. Fontes e licenças em docs/ASSET_CREDITS.md."""
import os, sys
import numpy as np
from PIL import Image, ImageFilter
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
from scipy.spatial import cKDTree
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from gltf_pecas import *
PK, BASE, SAI = sys.argv[1:4]
V3 = lambda *a: np.array(a, float); un = lambda v: v / (np.linalg.norm(v) + 1e-12)
un_n = lambda a: a / (np.linalg.norm(a, axis=-1, keepdims=True) + 1e-12)
sm = lambda a, c, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (c - a), 0, 1))
bola = lambda p, c, r: np.exp(-(((p - np.array(c)) / np.array(r)) ** 2).sum(-1))
hx = lambda h: (np.array([int(h[i:i + 2], 16) for i in (1, 3, 5)]) / 255.) ** 2.2
rng = np.random.default_rng(4)

# ================================================================ ler e pôr tudo no esqueleto da roupa
e = ler(PK + '/outfits/Male_Peasant.gltf'); J = e['juntas']; ix = {q: i for i, q in enumerate(J)}; p0, R = repouso(e)
def trazer(x):
    q, Q = repouso(x); m = [ix[j] for j in x['juntas']]
    for y in x['pecas'].values():
        P = np.zeros_like(y['P']); D = np.zeros((len(P), len(J)))
        for i, k in enumerate(m):
            w = y['W'][:, i]; s = w > 0
            if s.any(): P[s] += w[s, None] * (p0[k] + (y['P'][s] - q[i]) @ (R[k] @ Q[i].T).T)
            D[:, k] = w
        y['P'], y['W'] = P, D
    return x['pecas']
def partes(x):
    _, inv = np.unique((x['P'] * 20000).round(), axis=0, return_inverse=True); inv = inv.ravel(); G = inv[x['F']]
    n, l = connected_components(coo_matrix((np.ones(len(G) * 2), (np.r_[G[:, 0], G[:, 1]], np.r_[G[:, 1], G[:, 2]])), (inv.max() + 1,) * 2), False)
    return [so_faces(x, l[G[:, 0]] == k) for k in range(n)]
def juntar(L):
    b = np.cumsum([0] + [len(x['P']) for x in L]); return dict(P=np.vstack([x['P'] for x in L]), N=np.vstack([x['N'] for x in L]), U=np.vstack([x['U'] for x in L]), W=np.vstack([x['W'] for x in L]), F=np.vstack([x['F'] + b[i] for i, x in enumerate(L)]))
r = e['pecas']; corpo = trazer(ler(BASE)); cab = {f: list(trazer(ler(f'{PK}/base-hairs/{f}.gltf')).values())[0] for f in ('Hair_Buzzed', 'Hair_Long', 'Hair_Buns', 'Eyebrows_Regular')}
M = {}
c = partes(r['Male_Peasant_Body']); c.sort(key=lambda x: -len(x['F'])); camisa, cinto = c[0], c[1]
cy = camisa['P'][camisa['F']].mean(1); camisa = so_faces(camisa, cy[:, 1] > 1.075)                      # camisa para dentro do cinto
M['camisa'] = camisa; M['cinto'] = cinto; M['manga'] = r['Male_Peasant_Arms']; M['calca'] = r['Male_Peasant_Legs']; M['bota'] = r['Male_Peasant_Feet']
y = M['calca']['P']; t = sm(.93, 1.045, y[:, 1]); y[:, 1] += .055 * t; y[:, 0] *= 1 + .05 * t; y[:, 2] *= 1 + .05 * t
pele = corpo['SuperHero_Male']; cy = pele['P'][pele['F']].mean(1)
M['cabeca'] = so_faces(pele, ((cy[:, 1] > 1.52) | ((cy[:, 1] > 1.40) & (cy[:, 2] > -.02) & (abs(cy[:, 0]) < .075))) & (abs(cy[:, 0]) < .115)); y = M['cabeca']; y['P'] -= y['N'] * (.007 * sm(1.53, 1.49, y['P'][:, 1]))[:, None]; M['mao_d'] = so_faces(pele, cy[:, 0] < -.46); M['mao_e'] = so_faces(pele, cy[:, 0] > .46)
for k in ('mao_d', 'mao_e'): y = M[k]; y['P'] -= y['N'] * (.016 * sm(.56, .50, abs(y['P'][:, 0])))[:, None]
M['olho'] = corpo['Eyes']; M['sobrancelha'] = corpo['Eyebrows']

# ================================================================ rosto jovem: deforma o rosto pronto
olho = M['olho']['P']; ce = olho[olho[:, 0] > 0].mean(0); ce[0] = abs(ce[0]); H = M['cabeca']['P']; frente = H[H[:, 1] > 1.6]
queixo = 1.585; topo = H[:, 1].max(); nariz = H[np.argmax(np.where(abs(H[:, 0]) < .012, H[:, 2], -9))]; print('olho', ce.round(4), 'nariz', nariz.round(4), 'topo', topo.round(3))
def rosto(P):
    P = P.copy()
    # nariz pequeno
    f = .62 * bola(P, nariz + V3(0, .004, -.004), (.016, .024, .022)); P[:, 2] -= f * np.clip(P[:, 2] - (nariz[2] - .022), 0, 1); P[:, 0] *= 1 - .35 * bola(P, nariz, (.02, .02, .02))
    # olho grande: a órbita cresce em volta do centro, a pálpebra acompanha
    for s in (1, -1):
        c = ce * V3(s, 1, 1); d = P - c; q = np.sqrt((d[:, 0] / .040) ** 2 + (d[:, 1] / .034) ** 2 + (d[:, 2] / .06) ** 2); f = np.exp(-q ** 4); P += (f * .46)[:, None] * d * V3(1, 1.55, .15)
    for s in (1, -1): P[:, 1] += .0042 * bola(P, ce * V3(s, 1, 1) + V3(0, .015, 0), (.024, .010, .03))      # pálpebra mais aberta
    # rosto curto e bochecha: terço de baixo encolhe, queixo afina, bochecha enche
    b = sm(ce[1] - .008, queixo + .012, P[:, 1]); P[:, 1] += .016 * b * sm(1.50, 1.58, P[:, 1])
    P[:, 0] *= 1 - .10 * bola(P, (0, 1.60, .03), (9, .030, .08))
    for s in (1, -1): P += (bola(P, (s * .046, 1.652, .045), (.026, .024, .032)) * .0085)[:, None] * un(V3(s * .75, -.10, .65))
    # boca: canto levanta um pouco, lábio menos saltado
    for s in (1, -1): P[:, 1] += .0095 * bola(P, (s * .025, 1.640, .085), (.013, .012, .03))
    P[:, 2] -= .0035 * bola(P, (0, 1.640, .098), (.024, .012, .03))
    return P
for k in ('cabeca', 'sobrancelha'): M[k]['P'] = rosto(M[k]['P'])
x = M['cabeca']; pesc = sm(1.60, 1.53, x['P'][:, 1]); x['P'][:, 0] *= 1 - .10 * pesc
# alisa vincos de adulto (testa, bochecha, queixo, pescoço), menos olho, orelha e boca
_, inv = np.unique((x['P'] * 20000).round(), axis=0, return_inverse=True); inv = inv.ravel(); nv = inv.max() + 1; Q = np.zeros((nv, 3)); Q[inv] = x['P']; G = inv[x['F']]; E = np.unique(np.sort(np.vstack([G[:, [0, 1]], G[:, [1, 2]], G[:, [2, 0]]]), 1), axis=0); A = coo_matrix((np.ones(len(E) * 2), (np.r_[E[:, 0], E[:, 1]], np.r_[E[:, 1], E[:, 0]])), (nv, nv)).tocsr(); gr = np.asarray(A.sum(1)).ravel()[:, None]
liv = np.ones(nv)
for s in (1, -1): liv *= 1 - np.clip(1.6 * bola(Q, ce * V3(s, 1, 1), (.036, .028, .05)), 0, 1); liv *= 1 - np.clip(1.5 * bola(Q, (s * .083, 1.69, -.01), (.022, .045, .04)), 0, 1)
liv *= 1 - .8 * bola(Q, nariz, (.02, .022, .03)); liv *= 1 - .7 * bola(Q, (0, 1.633, .085), (.028, .012, .03)); borda = np.zeros(nv, bool); ed, ct = np.unique(np.sort(np.vstack([G[:, [0, 1]], G[:, [1, 2]], G[:, [2, 0]]]), 1), axis=0, return_counts=True); borda[ed[ct == 1].ravel()] = True; liv[borda] = 0
for _ in range(7): Q += .55 * liv[:, None] * (A @ Q / gr - Q); Q -= .42 * liv[:, None] * (A @ Q / gr - Q)
x['P'] = Q[inv]
o = M['olho']['P']; s = np.sign(o[:, 0])[:, None]; c = ce * np.hstack([s, s * 0 + 1, s * 0 + 1]); M['olho']['P'] = c + (o - c) * V3(1.44, 1.62, 1.18) - V3(0, 0, .0015)
so = partes(M['sobrancelha']); so.sort(key=lambda x: -x['P'][:, 1].mean()); print('sobr', [(len(x['F']), x['P'][:, 1].mean().round(4)) for x in so])
for x in so[:2]: b = x['P']; m = b[:, 1].mean(); dx = abs(b[:, 0]) - .036; b[:, 1] = m + .0005 + (b[:, 1] - m) * .82 + .0020 - dx * .10; b[:, 0] *= 1.04; b[:, 2] += .0025
for x in so[2:]: b = x['P']; m = b.mean(0); b[:, 1] = m[1] + (b[:, 1] - m[1]) * .80; b[:, 0] = m[0] + (b[:, 0] - m[0]) * .93      # cílio mais discreto
M['sobrancelha'] = juntar(so)

# ================================================================ cabelo: touca do pack + mechas soltas do pack
touca = cab['Hair_Buzzed']; lg = partes(cab['Hair_Long']); bn = partes(cab['Hair_Buns']); mecha = sorted([x for x in lg if len(x['F']) < 230], key=lambda x: x['P'][:, 0].mean()) + sorted([x for x in bn if len(x['F']) < 90], key=lambda x: x['P'][:, 0].mean())
print('mechas', [len(x['F']) for x in mecha]); iC = ix['Head']; cc = V3(0, 1.712, -.012); rr = V3(.083, .098, .098)
def normal_mecha(x):
    P = x['P']; o = np.argsort(-P[:, 1]); n = max(4, len(P) // 8); a, b = P[o[:n]].mean(0), P[o[-n:]].mean(0); d = un(b - a); f = P.mean(0) - (a + b) / 2; fora = un(V3(P.mean(0)[0] * .6, 0, 1)); fora = un(fora - d * (fora @ d)); B = np.c_[np.cross(d, fora), d, fora]; return (P - a) @ B, x['N'] @ B, np.linalg.norm(b - a)
NM = [normal_mecha(x) for x in mecha]
def poe(k, az, el, tam, giro=0, sai=0., larg=1., fundo=.94):
    """mecha k com a raiz no crânio em (az, el); giro torce na superfície, sai levanta da cabeça."""
    a, l = np.radians(az), np.radians(el); n = V3(np.sin(a) * np.cos(l), np.sin(l), np.cos(a) * np.cos(l)); raiz = cc + n * rr * fundo; n = un(n / rr); baixo = un(V3(np.sin(a) * np.sin(l), -np.cos(l), np.cos(a) * np.sin(l)) + 1e-6 * n); baixo = un(baixo - n * (n @ baixo)); lado = np.cross(baixo, n); g = np.radians(giro); d = baixo * np.cos(g) + lado * np.sin(g); s = np.radians(sai); d2 = d * np.cos(s) + n * np.sin(s); f2 = n * np.cos(s) - d * np.sin(s); B = np.c_[np.cross(d2, f2), d2, f2]
    P, N, c = NM[k]; e_ = tam / c; P = P * V3(e_ * larg, e_, e_ * .5 * (1 + larg)); return dict(P=raiz + P @ B.T, N=N @ B.T, U=mecha[k]['U'], F=mecha[k]['F'], W=np.eye(len(J))[np.full(len(P), iC)])
exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'montar_cabelo.py')).read())
M['touca'] = touca; M['cabelo'] = juntar(L)

# ================================================================ proporção chubby pelo esqueleto
S = np.ones((len(J), 3))
MED = {'pelvis': (1.22, .90, 1.26), 'spine_01': (1.24, .86, 1.28), 'spine_02': (1.18, .86, 1.22), 'spine_03': (1.06, .86, 1.12), 'neck_01': (1.16, .44, 1.14), 'Head': (1.80, 1.62, 1.70), 'clavicle': (1.10, .84, 1.10),
       'upperarm': (1.36, .80, 1.34), 'lowerarm': (1.42, .80, 1.42), 'hand': (1.42, 1.18, 1.36), 'thigh': (1.38, .84, 1.36), 'calf': (1.52, .56, 1.48), 'foot': (1.84, 1.30, 1.50), 'ball': (1.84, 1.30, 1.55)}
for q, i in ix.items():
    c = q.split('_')[0] if q.split('_')[-1] in 'lr' else q
    if c in MED: S[i] = MED[c]
    elif c in ('index', 'middle', 'ring', 'pinky', 'thumb'): S[i] = (1.40, 1.06, 1.40)
filho = S.copy(); filho[ix['pelvis']] = (1.18, .92, 1.0); p1, _ = repouso(e, filho)
def corpo_novo(P, W):
    Y = np.zeros_like(P)
    for i in range(len(J)):
        k = W[:, i] > 0
        if k.any(): Y[k] += W[k, i][:, None] * (p1[i] + (P[k] - p0[i]) @ (R[i] @ np.diag(S[i]) @ R[i].T).T)
    return Y
for x in M.values(): x['P'] = corpo_novo(x['P'], x['W'])
chao = M['bota']['P'][:, 1].min()
for x in M.values(): x['P'][:, 1] -= chao
p1[:, 1] -= chao; p1[ix['root']] = 0; cq = M['cinto']['P'][:, 1].mean(); zc = M['cinto']['P'][:, 2].mean()
for k in ('camisa', 'cinto', 'calca'):      # barriga integrada: cresce para a frente e um pouco para os lados
    P = M[k]['P']; f = np.exp(-((P[:, 1] - cq - .055) / .15) ** 2); fr = sm(-.02, .12, P[:, 2] - zc); P[:, 2] += .084 * f * fr; P[:, 0] *= 1 + .08 * f
P = M['cinto']['P']; P[:, 1] = cq + (P[:, 1] - cq) * 1.55; q = P - V3(0, 0, zc); q[:, 1] = 0; P += un(1) * q / (np.linalg.norm(q, axis=1)[:, None] + 1e-9) * .013      # cinto largo por cima de tudo
for k in ('cabeca', 'mao_d', 'mao_e', 'sobrancelha', 'olho'): M[k]['N'] = normais(M[k]['P'], M[k]['F'])
for k in ('camisa', 'cinto', 'manga', 'calca', 'bota', 'touca', 'cabelo'): M[k]['N'] = normais(M[k]['P'], M[k]['F'])
P = M['cabeca']['P']; ch_ = corpo_novo(V3(0, 1.665, -.012)[None], np.eye(len(J))[[ix['Head']]])[0]      # sombra macia no rosto: normal puxada para uma forma lisa
liso = un_n((P - ch_) / V3(1., 1.45, 1.05) ** 2); f = .72 * sm(1.0, 1.1, 1 + sm(ch_[1] - .20, ch_[1] - .10, P[:, 1]) * .1) * sm(-.02, .05, P[:, 2] - ch_[2]); f *= 1 - .45 * bola(P, corpo_novo(nariz[None], np.eye(len(J))[[ix['Head']]])[0], (.05, .05, .06)); M['cabeca']['N'] = un_n(M['cabeca']['N'] * (1 - f)[:, None] + liso * f[:, None])
nz = corpo_novo(nariz[None], np.eye(len(J))[[ix['Head']]])[0]; alt = M['cabelo']['P'][:, 1].max(); q_ = M['cabeca']['P']; cr = M['touca']['P'][:, 1].max(); qx = q_[(abs(q_[:, 0]) < .02) & (q_[:, 2] > nz[2] - .055)][:, 1].min()
print('altura %.3f' % alt, 'cabeça %.3f' % (cr - qx), '1/%.2f' % (alt / (cr - qx)), 'cinto', cq.round(3))
hy = lambda y: corpo_novo(V3(0, y, 0)[None], np.eye(len(J))[[ix['Head']]])[0][1]
bfr, btr = hy(1.752), hy(1.700)      # altura da bandana na testa e na nuca
exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'montar_acessorios.py')).read())
exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'montar_cor.py')).read())
ALVO = dict(mao_d=800, mao_e=130, luva=800, cabeca=1980, olho=300, sobrancelha=260, bota=1460, camisa=1420, manga=840, calca=880, cinto=260, cabelo=2060, touca=420)
if len(sys.argv) > 4:
    import json, subprocess
    d = {}
    for k, n in ALVO.items():
        x = M[k]; A = [x['N'], x['U']] + ([x['cor']] if 'cor' in x else []); A = np.hstack(A); d[k] = dict(P=x['P'].astype('f4').ravel().tolist(), F=x['F'].ravel().tolist(), A=A.astype('f4').ravel().tolist(), n=A.shape[1], w=[.35] * 3 + [.6] * 2 + [.4] * (A.shape[1] - 5), alvo=n)
    f = SAI + '/simp.json'; json.dump(d, open(f, 'w')); subprocess.run(['node', os.path.join(os.path.dirname(os.path.abspath(__file__)), 'simplificar.mjs'), sys.argv[4], f], check=True)
    for k, i in json.load(open(f)).items(): x = dict(M[k]); x['F'] = np.array(i).reshape(-1, 3); M[k] = so_faces(x, np.ones(len(x['F']), bool))
gravar(SAI + '/ferreiro_novo.glb', e, p1, R, M, MAT); n = {k: len(x['F']) for k, x in M.items()}; print('triângulos', sum(n.values()), n)
