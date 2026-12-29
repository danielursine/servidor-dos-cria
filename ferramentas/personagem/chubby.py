"""Conserta o GLB cru do ferreiro (Tripo, peça única, sem ossos) e grava recursos/personagem/ferreiro.*

  pip install numpy scipy pillow fast-simplification xatlas
  python3 chubby.py /caminho/player-chubby-blacksmith.glb

Passos: recorta o martelo soldado no quadril, tira o ar de brinquedo (cabeça menor, pernas e tronco um pouco
mais longos), amarra a bandana por cima do cabelo, limpa a pintura, reduz para ~11 mil triângulos,
reassa numa pintura 1024 e prende tudo às 18 juntas do Animador."""
import io, json, os, struct, sys
import numpy as np, xatlas, fast_simplification as fs
from PIL import Image
from scipy.ndimage import distance_transform_edt, gaussian_filter1d
from scipy.sparse import coo_matrix, diags
from scipy.sparse.csgraph import connected_components
from scipy.spatial import cKDTree

SAI = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'recursos', 'personagem', '')
TRIS, LADO = 11000, 1024
sm = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))

# ---------------------------------------------------------------- leitura
b = open(sys.argv[1], 'rb').read(); nj = struct.unpack('<I', b[12:16])[0]; g = json.loads(b[20:20 + nj]); base = 28 + nj
def ler(i):
    a = g['accessors'][i]; v = g['bufferViews'][a['bufferView']]; k = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3}[a['type']]
    return np.frombuffer(b, {5126: 'f4', 5125: 'u4', 5123: 'u2'}[a['componentType']], a['count'] * k, base + v.get('byteOffset', 0) + a.get('byteOffset', 0)).reshape(-1, k)
def imagem(i):
    v = g['bufferViews'][g['images'][i]['bufferView']]; return Image.open(io.BytesIO(b[base + v.get('byteOffset', 0):][:v['byteLength']])).convert('RGB')
pr = g['meshes'][0]['primitives'][0]; A = pr['attributes']
P0, U0, F0 = ler(A['POSITION']).astype(float), ler(A['TEXCOORD_0']).astype(float), ler(pr['indices']).reshape(-1, 3).astype(int)
TEX = np.asarray(imagem(0)).astype(float)
_, pri, inv = np.unique((P0 * 20000).round().astype(int), axis=0, return_index=True, return_inverse=True); inv = inv.ravel()
V, F = P0[pri], inv[F0]                       # arquivo: frente = +z, direita do ferreiro = -x, altura 1

def pecas(F, n):
    e = np.vstack([F[:, [0, 1]], F[:, [1, 2]]]); return connected_components(coo_matrix((np.ones(len(e)), (e[:, 0], e[:, 1])), (n, n)), False)[1]

# ---------------------------------------------------------------- 1. fora o martelo soldado
x, y, z = V[F].mean(1).T
flanco = np.interp(y, [.20, .25, .30, .33, .36, .38, .40, .44], [-.160, -.150, -.138, -.136, -.133, -.127, -.130, -.134])
fora = (x / flanco) ** 2 + ((z + .01) / .105) ** 2 > 1.04
mart = (y > .20) & (y < .437) & (x < -.085) & fora & ((x < -.108) | (np.abs(z) > .095)) & ((x > -.2065) | (y < .285))
ok = ~mart; l = pecas(F[ok], len(V)); lf = l[F[ok][:, 0]]
maior = np.bincount(lf).argmax(); F1 = F[ok][lf == maior]; O1 = F0[ok][lf == maior]
print('martelo fora:', len(F) - len(F1), 'faces; peças soltas descartadas', len(np.unique(lf)) - 1)

def tampar(F):
    """Fecha cada buraco com um leque até o centro."""
    global V
    e = np.vstack([F[:, [0, 1]], F[:, [1, 2]], F[:, [2, 0]]]); ch = np.sort(e, 1); _, i, c = np.unique(ch, axis=0, return_index=True, return_counts=True)
    bordas = e[i[c == 1]]
    if not len(bordas): return F
    lb = connected_components(coo_matrix((np.ones(len(bordas)), (bordas[:, 0], bordas[:, 1])), (len(V), len(V))), False)[1]
    novas = [F]
    for q in np.unique(lb[bordas[:, 0]]):
        m = bordas[lb[bordas[:, 0]] == q]; V = np.vstack([V, V[np.unique(m)].mean(0)]); novas.append(np.c_[m[:, 1], m[:, 0], np.full(len(m), len(V) - 1)])
    print('buracos fechados', len(novas) - 1); return np.vstack(novas)

# Pontos pintados da escultura original: de onde a pintura nova copia a cor.
w = [(1 / 3, 1 / 3), (.12, .12), (.76, .12), (.12, .76), (.45, .45), (.1, .45), (.45, .1)]
pts, cor, npt = [], [], []
n1 = np.cross(V[F1[:, 1]] - V[F1[:, 0]], V[F1[:, 2]] - V[F1[:, 0]]); n1 /= np.linalg.norm(n1, axis=1, keepdims=True) + 1e-15
H = TEX.shape[0]
for a_, b_ in w:
    c_ = 1 - a_ - b_; pts.append(V[F1[:, 0]] * c_ + V[F1[:, 1]] * a_ + V[F1[:, 2]] * b_)
    npt.append(n1); u = U0[O1[:, 0]] * c_ + U0[O1[:, 1]] * a_ + U0[O1[:, 2]] * b_; cor.append(TEX[(u[:, 1] * H).astype(int).clip(0, H - 1), (u[:, 0] * H).astype(int).clip(0, H - 1)])
pts, cor, npt = np.vstack(pts), np.vstack(cor), np.vstack(npt)

# ---------------------------------------------------------------- 2. bandana por cima do cabelo
C0 = np.array([.0, 0, -.022]); INCL = .20; ALT = .914; MEIA = .0165
plano = lambda p: p[:, 1] - (ALT + INCL * (p[:, 2] - .08))
def polar(p): d = p - C0; return np.arctan2(d[:, 0], d[:, 2]), np.hypot(d[:, 0], d[:, 2])
cab = V[:, 1] > .80; t_, r_ = polar(V); u_ = plano(V); B_ = 72
faixa_ = cab & (np.abs(u_) < MEIA); ib = ((t_ / (2 * np.pi) + .5) * B_).astype(int) % B_
raio = np.array([np.percentile(r_[faixa_ & (ib == k)], 62) if (faixa_ & (ib == k)).any() else np.nan for k in range(B_)])
raio = np.where(np.isnan(raio), np.nanmedian(raio), raio); raio = gaussian_filter1d(raio, 4, mode='wrap')
R = lambda t: np.interp(((t / (2 * np.pi) + .5) * B_ - .5) % B_, np.arange(B_ + 1), np.r_[raio, raio[0]])
def amarrar(p):
    """O pano aperta: o cabelo sob a bandana recua para dentro dela."""
    t, r = polar(p); u = np.abs(plano(p)); k = (p[:, 1] > .80) * sm(MEIA + .022, MEIA + .001, u); lim = R(t) - .003
    f = np.where(r > lim, 1 + k * (lim / np.maximum(r, 1e-6) - 1), 1.0); q = p.copy(); q[:, [0, 2]] = C0[[0, 2]] + (p[:, [0, 2]] - C0[[0, 2]]) * f[:, None]; return q

# ---------------------------------------------------------------- 3. proporção: menos brinquedo, mesmo peso
CORTE = np.array([0, .10, .33, .47, .70, .748]); ESTICA = np.array([1.0, 1.26, 1.05, 1.08, 1.0])
ALTOS = np.r_[0, np.cumsum(np.diff(CORTE) * ESTICA)]
CAB = .90; PESC = np.array([0, .748, -.015])
def proporcao(p):
    q = p.copy(); yy = p[:, 1]; q[:, 1] = np.where(yy <= CORTE[-1], np.interp(yy, CORTE, ALTOS), ALTOS[-1] + (yy - CORTE[-1]))
    k = sm(.735, .775, yy)[:, None]; pe = np.array([0, ALTOS[-1], PESC[2]]); return q * (1 - k) + (pe + (q - pe) * CAB) * k
topo = proporcao(np.array([[0, 1.0, 0]]))[0, 1]; K = 1.76 / topo
print('altura em cabeças', round(topo / ((1.0 - .752) * CAB), 2), 'escala', round(K, 3))
conv = lambda p: np.stack([-p[..., 0], p[..., 1], -(p[..., 2] - Z0)], -1) * K
Z0 = -.012

# ---------------------------------------------------------------- 4. reduzir (o rosto conta mais)
F1 = tampar(F1); VA = amarrar(V)
usa = np.unique(F1); mp = np.full(len(V), -1); mp[usa] = range(len(usa)); X = VA[usa]; Fx = mp[F1]
def inflar(p, s): k = 1 + (s - 1) * sm(.76, .80, p[:, 1]); c = np.array([0, .76, 0]); return c + (p - c) * k[:, None], k
Xi = X.copy(); c0 = np.array([0, .76, 0]); ki = 1 + .9 * sm(.76, .80, X[:, 1]); Xi = c0 + (X - c0) * ki[:, None]
Pl, Fl = fs.simplify(Xi.astype('f4'), Fx.astype('i4'), target_count=TRIS, agg=3)
for ag in (5, 7, 9):
    if len(Fl) < TRIS * 1.1: break
    Pl, Fl = fs.simplify(Pl, Fl, target_count=TRIS, agg=ag)
Pl = X[cKDTree(Xi).query(Pl)[1]]              # volta para a superfície original
ruim = (Fl[:, 0] == Fl[:, 1]) | (Fl[:, 1] == Fl[:, 2]) | (Fl[:, 0] == Fl[:, 2]); Fl = Fl[~ruim]
u = np.unique(Fl); mp = np.full(len(Pl), -1); mp[u] = range(len(u)); Pl = Pl[u]; Fl = mp[Fl]; nc = len(Pl)

# ---- o pano: tira de 40 gomos com dobra, por cima do cabelo apertado
S_ = 40; an = np.arange(S_) / S_ * 2 * np.pi - np.pi; perfil = [(-1.12, -.004), (-.92, .0065), (-.2, .0050), (.25, .0085), (.92, .0060), (1.12, -.004)]
tira = []
for h, e in perfil:
    rr = R(an) + e + .0012 * np.sin(an * 7 + h * 3); p = np.c_[C0[0] + np.sin(an) * rr, np.zeros(S_), C0[2] + np.cos(an) * rr]
    p[:, 1] = ALT + INCL * (p[:, 2] - .08) + h * MEIA + .0015 * np.sin(an * 3 + 1); tira.append(p)
tira = np.vstack(tira); ft = []
for r in range(len(perfil) - 1):
    for s in range(S_):
        a, c = r * S_ + s, r * S_ + (s + 1) % S_; d, e = a + S_, c + S_; ft += [[a, c, e], [a, e, d]]
ft = np.array(ft) + nc
# nó: uma bola achatada atrás (as pontas soltas balançam à parte, no jogo)
atras = np.array([0, 0, C0[2] - R(np.array([np.pi]))[0] - .010]); atras[1] = ALT + INCL * (atras[2] - .08); no_, fno = [], []
for i in range(5):
    for s in range(8):
        f1, f2 = np.pi * i / 4, 2 * np.pi * s / 8; no_.append(atras + np.array([np.sin(f1) * np.cos(f2) * .021, np.cos(f1) * .020, np.sin(f1) * np.sin(f2) * .014]))
for i in range(4):
    for s in range(8):
        a, c = i * 8 + s, i * 8 + (s + 1) % 8; fno += [[a, c + 8, a + 8], [a, c, c + 8]]
fno = np.array(fno) + nc + len(tira)
PB = np.vstack([Pl, tira, no_]); FB = np.vstack([Fl, ft, fno]); pano = np.arange(len(PB)) >= nc
print('triângulos', len(FB), 'pontos', len(PB))
def volume(F, P): return np.einsum('ij,ij->i', P[F[:, 0]], np.cross(P[F[:, 1]], P[F[:, 2]])).sum()
cm = PB[nc:nc + len(tira)].mean(0)
if volume(ft - 0, PB - cm) < 0: FB[len(Fl):len(Fl) + len(ft)] = FB[len(Fl):len(Fl) + len(ft)][:, ::-1]
if volume(fno, PB - atras) < 0: FB[-len(fno):] = FB[-len(fno):][:, ::-1]

# ---------------------------------------------------------------- 5. pintura
PM = PB.copy(); kr = 1 + 1.1 * sm(.12, .06, np.linalg.norm(PB - np.array([0, .85, .09]), axis=1)); PM = np.array([0, .85, .09]) + (PB - np.array([0, .85, .09])) * kr[:, None]
at = xatlas.Atlas(); at.add_mesh(PM.astype('f4'), FB.astype('u4')); po = xatlas.PackOptions(); po.resolution = LADO; po.padding = 5; co = xatlas.ChartOptions(); co.max_cost = 5.0; co.max_iterations = 3   # ilhas maiores: menos emenda no rosto
at.generate(co, po)
vm, Fi, UV = at[0]; Pm = PB[vm]; print('ilhas', at.chart_count, 'verts', len(vm), 'atlas', at.width, at.height, 'uso', round(at.utilization, 2))
cel, pos, epano, nor, den = [], [], [], [], []
NF = np.cross(PB[FB[:, 1]] - PB[FB[:, 0]], PB[FB[:, 2]] - PB[FB[:, 0]]); NF /= np.linalg.norm(NF, axis=1, keepdims=True) + 1e-12
for t, tri in enumerate(Fi):
    q = UV[tri] * LADO; mn = np.floor(q.min(0) - 1).astype(int); mx = np.ceil(q.max(0) + 1).astype(int)
    yy, xx = np.mgrid[mn[1]:mx[1] + 1, mn[0]:mx[0] + 1]; xx, yy = xx.ravel(), yy.ravel(); w_ = np.c_[xx + .5, yy + .5] - q[0]; e1, e2 = q[1] - q[0], q[2] - q[0]; de = e1[0] * e2[1] - e1[1] * e2[0]
    if abs(de) < 1e-9: continue
    s = (w_[:, 0] * e2[1] - w_[:, 1] * e2[0]) / de; r = (e1[0] * w_[:, 1] - e1[1] * w_[:, 0]) / de
    o = (s >= -.02) & (r >= -.02) & (s + r <= 1.02) & (xx >= 0) & (yy >= 0) & (xx < LADO) & (yy < LADO)
    den.append(np.minimum(np.minimum(s, r), 1 - s - r)[o] >= 0); pos.append(Pm[tri[0]] * (1 - s[o] - r[o])[:, None] + Pm[tri[1]] * s[o, None] + Pm[tri[2]] * r[o, None]); cel.append(yy[o] * LADO + xx[o]); epano.append(np.full(o.sum(), pano[vm[tri[0]]])); nor.append(np.repeat(NF[t][None], o.sum(), 0))
cel, pos, epano, nor = np.concatenate(cel), np.vstack(pos), np.concatenate(epano), np.vstack(nor)
# a sobra das bordas entra primeiro: nunca por cima do miolo de outra ilha (era isso a mancha na bochecha)
o_ = np.argsort(np.concatenate(den), kind='stable'); cel, pos, epano, nor = cel[o_], pos[o_], epano[o_], nor[o_]
arv = cKDTree(amarrar(pts)); d_, i_ = arv.query(pos, k=10, workers=-1)
# só vale vizinho que olha para o mesmo lado: senão a camada de dentro mancha a de fora
pe_ = 1 / (d_ + 1e-4) ** 2 * (.001 + np.clip((npt[i_] * nor[:, None]).sum(-1), 0, 1) ** 2); C = (cor[i_] * pe_[..., None]).sum(1) / pe_.sum(1, keepdims=True)
X_, Y_, Z_ = pos.T; r_, g_, b_ = np.maximum(C, 1).T; lum = C @ [.3, .59, .11]; sat = r_ / b_
cabeca = (Y_ > .752) & ~epano
rosto = cabeca & (Z_ > .03) & (Y_ < .895) & (np.abs(X_) < .085)
olhos = rosto & (Y_ > .840) & (Y_ < .868) & (np.abs(X_) > .012) & (np.abs(X_) < .060) & ((sat < 1.30) | (lum < 60))
cabelo = cabeca & (lum < np.where(rosto, 62, 78)) & ~olhos & ~((Y_ < .80) & (Z_ > .055) & (np.abs(X_) < .05))
bochecha = rosto & (Y_ > .768) & (Y_ < .850) & (np.abs(X_) < .064) & (Z_ > .040); cabelo &= ~bochecha
lado_rosto = cabeca & (Y_ > .765) & (Y_ < .850) & (np.abs(X_) < .072) & (Z_ > -.004) & (lum > 26); cabelo &= ~lado_rosto
cabelo |= cabeca & (((Z_ < -.02) & (Y_ > .762)) | (Y_ > .915) | ((np.abs(X_) > .058) & (Z_ < .035) & (Y_ < .805) & (Y_ > .765)))   # nuca, copa e pontas são cabelo
braco_d = (X_ < -.165) & (Y_ < .548) & (Y_ > .27); braco_e = (X_ > .185) & (Y_ < .535) & (Y_ > .455)
pele = ((cabeca & ~cabelo & ~olhos) | (braco_d & (lum > 20) & ((Y_ < .515) | (sat > 1.5))) | (braco_e & (sat > 1.30) & (lum > 85)) | ((Y_ > .665) & (Y_ <= .752) & (np.abs(X_) < .052) & (Z_ > -.02) & (sat > 1.32) & (lum > 50)))
manga = braco_d & (sat < 1.40) & (lum > 120) & (Y_ > .49); pele &= ~manga
luva = (X_ > .185) & (Y_ < .468) & ~pele
tras_aba = (Y_ > .285) & (np.abs(X_) < .112) & ((Z_ > .040) | (Z_ < -.119))
bolsa_ = (X_ > .112) & (X_ < .185) & (Y_ > .355)
remendo = (sat > 1.75) & (lum > 42) & (Z_ > .0) & (Y_ > .17) & (Y_ < .30)
calca = (Y_ > .152) & (Y_ < .425) & (np.abs(X_) < .185) & ~tras_aba & ~bolsa_ & ~remendo
bota = (Y_ < .108)
def cinza(m, piso=.55, teto=1.35, alvo=150.):
    f = np.clip(lum[m] / max(np.median(lum[m]), 1), piso, teto); C[m] = alvo * f[:, None]
def acertar(m, cor_, piso=.5):    # pontos cinzentos da geração voltam à cor da peça
    f = np.clip(lum[m] / max(np.median(lum[m]), 1), piso, 1.4); C[m] = np.array(cor_) * f[:, None]
rubor = pele & rosto & (sat > 1.9); C0_ = C.copy()
lisa = pele & ~(rosto & ((Y_ > .846) | ((np.abs(X_) < .030) & (Y_ < .800)) | ((np.abs(X_) < .022) & (Y_ < .85)))); med_ = np.median(lum[pele])
risco = lisa & ((lum < .80 * med_) | (sat < 1.38)); lum = np.where(risco, np.clip(lum, .86 * med_, med_), lum); C0_[risco] = np.median(C0_[pele & rosto], 0) * .94
labio = pele & rosto & (Y_ < .805) & (Y_ > .775) & (np.abs(X_) < .032); lum[labio] = np.clip(lum[labio], .74 * med_, 2 * med_); C0_[labio] = np.maximum(C0_[labio], np.median(C0_[pele & rosto], 0) * np.array([.80, .66, .64]))
cinza(pele, .62, 1.2, 116)
C[pele & rosto] = .35 * C[pele & rosto] + .65 * (C0_[pele & rosto] / np.median(C0_[pele & rosto], 0) * 116)
lum = np.where(cabelo & (lum > 60), 40, lum); cinza(cabelo, .55, 1.5); lum = np.where(calca, np.clip(lum, 32, 95) * .5 + 32, lum); cinza(calca, .66, 1.25); acertar(luva, (112, 68, 42))
C[olhos] = np.clip((C0_[olhos] - 25) * 1.25 + 8, 0, 255)
fr = bota & ((sat < 1.45) | (lum > 95)); C[bota] = np.where(fr[bota][:, None], np.array([96, 60, 38]) * np.clip(lum[bota] / 80, .7, 1.15)[:, None], C[bota]); sat = np.where(bota, 1.8, sat); lum = np.where(bota, np.minimum(lum, 80), lum)
couro = ~(pele | cabelo | calca | olhos | luva | epano | manga) & (sat > 1.5) & (lum < 95); C[couro] = np.clip(C[couro] * np.clip(72 / np.maximum(lum[couro], 20), 1.0, 1.9)[:, None], 0, 255)
camisa = ~(pele | cabelo | calca | olhos | luva | epano | couro) & (Y_ > .45) & (Y_ < .76) & (lum > 95); C[camisa] = np.clip(C[camisa] * np.array([1.36, 1.30, 1.17]), 0, 246)
manchado = (Y_ > .48) & (Y_ < .745) & ~pele & ~epano & ~luva & (sat < 1.42) & (lum <= 95) & (np.abs(X_) > .07); C[manchado] = np.array([176, 160, 134]) * np.clip(lum[manchado] / 70, .8, 1.1)[:, None]; camisa |= manchado
# encardido de verdade: barra, punhos e pingos de fuligem, sem bola repetida
fino = np.sin(X_ * 90 + np.sin(Y_ * 60) * 2) * np.sin(Y_ * 75 + np.sin(Z_ * 70) * 2)
C[camisa] *= (1 - .16 * sm(.53, .49, Y_[camisa]) - .07 * (fino[camisa] > .35) - .10 * (fino[camisa] > .82))[:, None]
hp = plano(pos) / MEIA; tp = polar(pos)[0]; dob = np.sin(tp * 11 + hp * 2.2) * .10 + np.sin(tp * 23 - hp * 4) * .06 - .22 * (np.abs(hp) > .86); C[epano] = (112 * (1 + dob[epano]))[:, None]
# sombra de contato pintada: embaixo é mais fundo (nada de volume chapado longe da luz)
C *= (1 - .16 * np.clip(-nor[:, 1], 0, 1))[:, None]
IM = np.zeros((LADO * LADO, 3)); MA = np.zeros((LADO * LADO, 4)); dono = np.zeros(LADO * LADO, bool)
IM[cel] = np.clip(C, 0, 255); MA[cel] = np.stack([pele, cabelo, epano, calca], 1) * 255.; dono[cel] = True
j_ = distance_transform_edt(~dono.reshape(LADO, LADO), return_distances=False, return_indices=True)
IM = IM.reshape(LADO, LADO, 3)[j_[0], j_[1]]; MA = MA.reshape(LADO, LADO, 4)[j_[0], j_[1]]
Image.fromarray(IM.astype('u1')).save(SAI + 'ferreiro_pintura.png', optimize=True)
Image.merge('RGBA', [Image.fromarray(MA[..., q].astype('u1'))for q in range(4)]).save(SAI + 'ferreiro_mascara.png', optimize=True)

# ---------------------------------------------------------------- 6. ossos
J = ['quadril', 'tronco', 'peito', 'cabeca'] + [f'{o}_{s}' for s in 'ed' for o in ('braco', 'ante', 'mao', 'dedos')] + [f'{o}_{s}' for s in 'ed' for o in ('coxa', 'canela', 'pe')]
jx = {k: i for i, k in enumerate(J)}; x, y, z = PB.T; W = np.zeros((len(PB), len(J))); lado = np.where(x > 0, 1, 0); ax = np.abs(x)
# coluna
t1 = sm(.49, .56, y); t2 = sm(.56, .64, y); t3 = sm(.728, .768, y); W[:, jx['tronco']] = t1 * (1 - t2); W[:, jx['peito']] = t2 * (1 - t3); W[:, jx['cabeca']] = t3
resto = 1 - t1; k = sm(.385, .285, y); e = sm(-.028, .028, x)
desce = sm(.245, .195, y); pe_ = sm(.125, .085, y)
for s, m in (('e', e), ('d', 1 - e)):
    c = resto * k * m; W[:, jx['coxa_' + s]] = c * (1 - desce); W[:, jx['canela_' + s]] = c * desce * (1 - pe_); W[:, jx['pe_' + s]] = c * desce * pe_
W[:, jx['quadril']] = resto * (1 - k)
# avental, bolsa e abas: só acompanham meia coxa, como couro pendurado
aba = (y < .47) & (y > .285) & (((z > .040) & (ax < .112)) | ((z < -.119) & (ax < .112)))
W[aba] = 0; ka = .75 * sm(.40, .29, y[aba]); W[aba, jx['quadril']] = 1 - ka; W[aba, jx['coxa_e']] = ka * e[aba]; W[aba, jx['coxa_d']] = ka * (1 - e[aba])
bolsa = (x > .108) & (x < .185) & (y > .355) & (y < .478) & ~((x > .158) & (y > .456)); W[bolsa] = 0; W[bolsa, jx['quadril']] = 1
# braços: separados do tronco pela fresta da axila
divisa = np.interp(y, [.29, .44, .47, .60, .635, .69, .72], [.187, .183, .142, .116, .108, .092, .080]); larg = np.interp(y, [.56, .64, .70], [.002, .022, .026])
br = sm(-1, 1, (ax - divisa) / larg) * (y < .735) * (y > .27); br[bolsa] = 0; br[(y < .44) & (ax < .183)] = 0
a = sm(.565, .505, y); m_ = sm(.462, .425, y); d_ = sm(.392, .352, y)
W *= (1 - br)[:, None]
for s, sg in (('e', 1), ('d', -1)):
    q = br * (sg * x > 0); W[:, jx['braco_' + s]] += q * (1 - a); W[:, jx['ante_' + s]] += q * a * (1 - m_); W[:, jx['mao_' + s]] += q * a * m_ * (1 - d_); W[:, jx['dedos_' + s]] += q * a * m_ * d_
W[pano] = 0; W[pano, jx['cabeca']] = 1; W[(y > .80)] = 0; W[(y > .80), jx['cabeca']] = 1
E = np.unique(np.sort(np.vstack([FB[:, [0, 1]], FB[:, [1, 2]], FB[:, [2, 0]]]), 1), axis=0); n = len(PB)
Ad = coo_matrix((np.ones(len(E) * 2), (np.r_[E[:, 0], E[:, 1]], np.r_[E[:, 1], E[:, 0]])), (n, n)).tocsr(); D = diags(1 / np.maximum(1, np.asarray(Ad.sum(1)).ravel())) @ Ad
fixo = bolsa | pano | (y > .80)
for _ in range(4): W2 = .5 * W + .5 * (D @ W); W2[fixo] = W[fixo]; W = W2

PF = proporcao(PB)
def meio(cond):                                 # centro da fatia, já com a proporção nova
    q = PF[cond]; return (q.min(0) + q.max(0)) / 2
def fatia(sg, h, dentro, fora=.4): return meio((np.abs(y - h) < .012) & (sg * x > dentro) & (sg * x < fora))
jt = {'quadril': [0, .375, Z0], 'tronco': [0, .475, Z0], 'peito': [0, .58, Z0 - .008], 'cabeca': [0, .745, -.020]}
jt = {k: proporcao(np.array([v], float))[0] for k, v in jt.items()}
for s, sg in (('e', 1), ('d', -1)):
    om = proporcao(np.array([[sg * .118, .668, -.022]]))[0]
    jt['braco_' + s] = om; jt['ante_' + s] = fatia(sg, .53, .145); jt['mao_' + s] = fatia(sg, .448, .185); jt['dedos_' + s] = fatia(sg, .372, .19)
    jt['coxa_' + s] = proporcao(np.array([[sg * .062, .335, Z0]]))[0]; jt['canela_' + s] = fatia(sg, .22, .02); jt['pe_' + s] = meio((np.abs(y - .085) < .012) & (sg * x > .02) & (z < .03))
giro = {}
for s, sg in (('e', 1), ('d', -1)):
    q = PF[(y < .05) & (sg * x > .01)][:, [0, 2]]; w2, u2 = np.linalg.eigh(np.cov((q - q.mean(0)).T)); d = u2[:, 1] * np.sign(u2[1, 1]); giro[s] = np.arctan2(d[0], d[1])
jt = {k: conv(v) for k, v in jt.items()}
pai = {'quadril': None, 'tronco': 'quadril', 'peito': 'tronco', 'cabeca': 'peito'}
for s in 'ed': pai.update({'braco_' + s: 'peito', 'ante_' + s: 'braco_' + s, 'mao_' + s: 'ante_' + s, 'dedos_' + s: 'mao_' + s, 'coxa_' + s: 'quadril', 'canela_' + s: 'coxa_' + s, 'pe_' + s: 'canela_' + s})
def rot(a, b):
    a = a / np.linalg.norm(a); b = b / np.linalg.norm(b); v = np.cross(a, b); Q = np.array([[0, -v[2], v[1]], [v[2], 0, -v[0]], [-v[1], v[0], 0]]); return np.eye(3) + Q + Q @ Q / (1 + a @ b)
baixo = np.array([0, -1., 0]); RB = {k: np.eye(3) for k in J}; comp = {}
for a, c in (('braco', 'ante'), ('ante', 'mao'), ('mao', 'dedos'), ('coxa', 'canela'), ('canela', 'pe')):
    for s in 'de': v = jt[f'{c}_{s}'] - jt[f'{a}_{s}']; RB[f'{a}_{s}'] = rot(baixo, v); comp.setdefault(a, []).append(np.linalg.norm(v))
for s in 'de':
    RB['mao_' + s] = RB['ante_' + s]; RB['dedos_' + s] = RB['ante_' + s]; c_, s_ = np.cos(giro[s]), np.sin(giro[s]); RB['pe_' + s] = np.array([[c_, 0, s_], [0, 1, 0], [-s_, 0, c_]])
comp = {k: float(np.mean(v)) for k, v in comp.items()}
par = lambda n: np.array([(jt[n + '_d'][0] - jt[n + '_e'][0]) / 2] + list((jt[n + '_d'][1:] + jt[n + '_e'][1:]) / 2))
pos = {'quadril': jt['quadril'], 'tronco': jt['tronco'] - jt['quadril'], 'peito': jt['peito'] - jt['tronco'], 'cabeca': (jt['cabeca'] - jt['peito']) * [0, 1, 1]}
for s, sg in (('e', -1), ('d', 1)):
    pos['braco_' + s] = (par('braco') - jt['peito']) * [sg, 1, 1]; pos['coxa_' + s] = (par('coxa') - jt['quadril']) * [sg, 1, 1]
    for f_, p_ in (('ante', 'braco'), ('mao', 'ante'), ('dedos', 'mao'), ('canela', 'coxa'), ('pe', 'canela')): pos[f'{f_}_{s}'] = np.array([0, -comp[p_], 0])
CP = conv(PF)
q = np.vstack([(CP[(y < .06) & (sg * x > .01)] - jt['pe_' + s]) @ RB['pe_' + s] for s, sg in (('e', 1), ('d', -1))])
pe = {'altura': -float(q[:, 1].min()), 'ponta': -float(q[:, 2].min()), 'calcanhar': float(q[:, 2].max())}
ref = {'no': conv(proporcao(atras[None]))[0] - jt['cabeca'], 'cinto_atras': conv(proporcao(np.array([[0, .465, PB[(ax < .03) & (np.abs(y - .465) < .02), 2].min()]])))[0] - jt['quadril'],
       'cinto_lado': conv(proporcao(np.array([[-.135, .455, -.01]])))[0] - jt['quadril']}
corpo_ = {'gordo': .07, 'cranio': float((CP[y > .85][:, 1].max() - jt['cabeca'][1]) * .5) + .03, 'costas': float(CP[(y > .5) & (y < .7) & (ax < .08), 2].max())}
print('pé', pe, '\ngiro', {k: round(float(np.degrees(v)), 1) for k, v in giro.items()}, corpo_); print({k: np.round(v, 3).tolist() for k, v in pos.items()}); print({k: v.round(3).tolist() for k, v in ref.items()})
json.dump({'juntas': {k: np.round(v, 4).tolist() for k, v in pos.items()}, 'pe': {k: round(v, 4) for k, v in pe.items()}, 'refs': {k: v.round(4).tolist() for k, v in ref.items()}, 'corpo': {k: round(v, 4) for k, v in corpo_.items()}}, open(SAI + 'ferreiro_juntas.json', 'w'), indent=1)

# ---------------------------------------------------------------- 7. gravar
def curto(P):                                   # cabelo cortado: as pontas recuam até perto do crânio
    Q = P.copy(); q = (PB[:, 1] > .775) & ~pano; q &= ~((z > .055) & (y < .895)); c = np.array([0, .872, -.018]); d = PB[q] - c; m = np.linalg.norm(d / np.array([.098, .100, .118]), axis=1)
    N_ = PB.copy(); N_[q] = c + d * np.where(m > 1, (1 + .30 * (m - 1)) / m, 1)[:, None]; return conv(proporcao(N_))
def normais(P):
    n_ = np.zeros_like(P); fn = np.cross(P[FB[:, 1]] - P[FB[:, 0]], P[FB[:, 2]] - P[FB[:, 0]]); [np.add.at(n_, FB[:, a], fn) for a in range(3)]; return n_ / (np.linalg.norm(n_, axis=1, keepdims=True) + 1e-12)
Wm = W[vm]; o = np.argsort(-Wm, 1)[:, :4]; ww = np.take_along_axis(Wm, o, 1); ww[ww < .02] = 0; ww /= ww.sum(1, keepdims=True); o[ww == 0] = 0
bufs, views, acc = [], [], []
def add(a, ct, tp, tgt=None, mm=False):
    bb = a.tobytes(); off = sum(map(len, bufs)); bufs.append(bb + b'\0' * (-len(bb) % 4)); views.append(dict(buffer=0, byteOffset=off, byteLength=len(bb), **({'target': tgt} if tgt else {})))
    acc.append(dict(bufferView=len(views) - 1, componentType=ct, count=len(a), type=tp, **(dict(min=a.min(0).tolist(), max=a.max(0).tolist()) if mm else {}))); return len(acc) - 1
uvA = add(UV.astype('<f4'), 5126, 'VEC2', 34962); jA = add(o.astype('u1'), 5121, 'VEC4', 34962); wA = add(ww.astype('<f4'), 5126, 'VEC4', 34962); iA = add(Fi.astype('<u2').ravel(), 5123, 'SCALAR', 34963)
meshes = []
for nome, Q in (('corpo', CP), ('corpo_curto', curto(PB))):
    meshes.append(dict(name=nome, primitives=[dict(attributes=dict(POSITION=add(Q[vm].astype('<f4'), 5126, 'VEC3', 34962, True), NORMAL=add(normais(Q)[vm].astype('<f4'), 5126, 'VEC3', 34962), TEXCOORD_0=uvA, JOINTS_0=jA, WEIGHTS_0=wA), indices=iA)]))
ib_ = []
for k_ in J: m = np.eye(4); m[:3, :3] = RB[k_]; m[:3, 3] = jt[k_]; ib_.append(np.linalg.inv(m).T)
ibA = add(np.array(ib_, '<f4').reshape(-1, 16), 5126, 'MAT4')
nodes = [dict(name=k_, translation=pos[k_].tolist()) for k_ in J]
for k_ in J:
    f = [jx[q_] for q_ in J if pai[q_] == k_]
    if f: nodes[jx[k_]]['children'] = f
nodes += [dict(name='corpo', mesh=0, skin=0), dict(name='corpo_curto', mesh=1, skin=0)]
gl = dict(asset=dict(version='2.0'), scene=0, scenes=[dict(nodes=[0, len(J), len(J) + 1])], nodes=nodes, meshes=meshes, skins=[dict(joints=list(range(len(J))), inverseBindMatrices=ibA, skeleton=0)], accessors=acc, bufferViews=views, buffers=[dict(byteLength=sum(map(len, bufs)))])
js = json.dumps(gl).encode(); js += b' ' * (-len(js) % 4); bb = b''.join(bufs)
open(SAI + 'ferreiro.glb', 'wb').write(struct.pack('<4sII', b'glTF', 2, 28 + len(js) + len(bb)) + struct.pack('<I4s', len(js), b'JSON') + js + struct.pack('<I4s', len(bb), b'BIN\0') + bb)
