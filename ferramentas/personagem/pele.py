"""Separa a manga da camisa e refaz ombro, cotovelo e pesos do ferreiro.
    python3 -I pele.py entrada.glb entrada_juntas.json saida.glb saida_juntas.json
Na escultura a manga nasceu soldada na lateral da camisa, da axila ao cotovelo: levantar o braço
puxava o tronco junto. Aqui a costura é achada por corte mínimo (passa pelas dobras côncavas),
aberta abaixo da axila e fechada dos dois lados. Ordem: chubby.py -> pele.py -> proporcao.py"""
import json, struct, sys
import numpy as np
from scipy.sparse import csr_matrix, coo_matrix, diags
from scipy.sparse.csgraph import maximum_flow, breadth_first_order

AXILA = 1.21          # acima daqui a manga continua presa ao ombro
ESPALHA = 24          # passadas que espalham o giro do ombro pelo pano
COTOVELO = 1.035      # altura do cotovelo na pose da escultura
ent, ej, sai, sj = sys.argv[1:5]
b = open(ent, 'rb').read(); n = struct.unpack('<I', b[12:16])[0]
g = json.loads(b[20:20 + n]); bn = b[28 + n:]
T = {5121: np.uint8, 5123: np.uint16, 5126: np.float32}; C = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4, 'MAT4': 16}
sm = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
def ler(i):
    a = g['accessors'][i]; v = g['bufferViews'][a['bufferView']]; o = v.get('byteOffset', 0) + a.get('byteOffset', 0)
    return np.frombuffer(bn, T[a['componentType']], a['count'] * C[a['type']], o).reshape(a['count'], -1)
nomes = [g['nodes'][k]['name'] for k in g['skins'][0]['joints']]; jx = {q: i for i, q in enumerate(nomes)}
pr = [m['primitives'][0] for m in g['meshes']]
P = ler(pr[0]['attributes']['POSITION']); P2 = ler(pr[1]['attributes']['POSITION'])
UV = ler(pr[0]['attributes']['TEXCOORD_0']); J = ler(pr[0]['attributes']['JOINTS_0']); W = ler(pr[0]['attributes']['WEIGHTS_0'])
F0 = ler(pr[0]['indices']).reshape(-1, 3).astype(int)
_, pri, inv = np.unique((P * 20000).round().astype(int), axis=0, return_index=True, return_inverse=True); inv = inv.ravel()
V, V2 = P[pri].astype(float), P2[pri].astype(float); F = inv[F0]; FU = UV[F0].astype(float)
boa = (F[:, 0] != F[:, 1]) & (F[:, 1] != F[:, 2]) & (F[:, 0] != F[:, 2]); F, FU = F[boa], FU[boa]
D = np.zeros((len(V), len(nomes)))
for k in range(4): np.add.at(D, (np.arange(len(V)), J[pri][:, k]), W[pri][:, k])
de_braco = [jx[q] for q in nomes if q.split('_')[0] in ('braco', 'ante', 'mao', 'dedos')]
br = D[:, de_braco].sum(1)

# ---------------------------------------------------------------- 1. a costura
nf = np.cross(V[F[:, 1]] - V[F[:, 0]], V[F[:, 2]] - V[F[:, 0]]); nf /= np.linalg.norm(nf, axis=1)[:, None] + 1e-12; cf = V[F].mean(1)
e = np.vstack([F[:, [0, 1]], F[:, [1, 2]], F[:, [2, 0]]]); fi = np.tile(np.arange(len(F)), 3); ch = np.sort(e, 1)
o = np.lexsort((ch[:, 1], ch[:, 0])); ch, fi = ch[o], fi[o]; i = np.where((ch[1:] == ch[:-1]).all(1))[0]; A, B, E = fi[i], fi[i + 1], ch[i]
L = np.linalg.norm(V[E[:, 0]] - V[E[:, 1]], axis=1); ang = np.arccos(np.clip((nf[A] * nf[B]).sum(1), -1, 1)); conc = ((cf[B] - cf[A]) * nf[A]).sum(1) > 0
lado = np.zeros(len(F), int); fb = br[F].mean(1); y = cf[:, 1]
for sg in (1, -1):
    x = cf[:, 0] * sg; N = len(F)
    a = (x > .25) & (y < 1.32) & (fb > .9) | (y < .98) & (fb > .95) & (x > .1); t = (x < .13) | (y > 1.385) | (y < .99) & (fb < .3)
    custo = np.where(conc, np.exp(-ang / .25) + .03, 1 + ang * .3) * L * (1 + 120 * np.clip(np.abs(x[A] - .185) - .04, 0, 1)); cap = (custo * 1e5).astype(np.int64) + 1
    r = np.r_[A, B, np.full(a.sum(), N), np.where(t)[0]]; k = np.r_[B, A, np.where(a)[0], np.full(t.sum(), N + 1)]; w = np.r_[cap, cap, np.full(a.sum() + t.sum(), 10 ** 8)]
    G = csr_matrix((w.astype(np.int32), (r, k)), (N + 2, N + 2)); R = G - maximum_flow(G, N, N + 1).flow; R.data[R.data < 0] = 0; R.eliminate_zeros()
    q = breadth_first_order(R, N, return_predecessors=False); lado[q[q < N]] = sg

# ---------------------------------------------------------------- 2. abrir e fechar
rot = np.zeros(len(V))                              # 1 = braço, 0 = tronco, .5 = costura do ombro
rot[np.unique(F[lado != 0])] = 1
def ponto(p, p2, d, r):
    global V, V2, D, rot
    V = np.vstack([V, p]); V2 = np.vstack([V2, p2]); D = np.vstack([D, d]); rot = np.r_[rot, r]; return len(V) - 1
nF, nU = [F.copy()], [FU]
for sg in (1, -1):
    s = (lado[A] == sg) != (lado[B] == sg); viz = {}
    for p, q in E[s]: viz.setdefault(p, []).append(q); viz.setdefault(q, []).append(p)
    assert all(len(v) == 2 for v in viz.values()), 'costura precisa ser um anel só'
    anel = [next(iter(viz))]; ant = -1
    while True:
        a_, c_ = viz[anel[-1]]; prox = c_ if a_ == ant else a_; ant = anel[-1]
        if prox == anel[0]: break
        anel.append(prox)
    ys = V[anel, 1]; k = int(np.argmax(ys)); anel = anel[k:] + anel[:k]; ys = V[anel, 1]
    baixo = np.where(ys < AXILA)[0]; ini, fim = baixo[0] - 1, baixo[-1] + 1
    cam = [anel[k % len(anel)] for k in range(ini, fim + 1)]              # da axila da frente à de trás, por baixo
    rot[anel] = .5
    novo = {}
    for p in cam[1:-1]: rot[p] = 0; novo[p] = ponto(V[p], V2[p], D[p], 1.0)   # tronco fica com o original
    fs = np.where(lado == sg)[0]; FN = nF[0]
    for p, q in novo.items(): m = FN[fs] == p; FN[fs] = np.where(m, q, FN[fs])
    # cor da tampa: um ponto da própria manga, no meio da costura
    meio_ = cam[len(cam) // 2]; cand = fs[(F[fs] == cam[2]).any(1)][0]; uvc = FU[cand].mean(0)
    for eh_braco in (True, False):
        c = [novo.get(p, p) if eh_braco else p for p in cam]
        Q = V[c]; cen = Q.mean(0); fora = np.array([-sg * .045 if eh_braco else sg * .018, 0, 0])
        r_ = 1.0 if eh_braco else 0.0; dd = D[c].mean(0)
        dentro = [ponto(cen + (q - cen) * .55 + fora * .8, cen + (q - cen) * .55 + fora * .8, dd, r_) for q in Q]; mio = ponto(cen + fora, cen + fora, dd, r_)
        tris = []; m = len(c)
        for k in range(m):          # o último lado liga as duas axilas: as duas tampas dividem essa aresta
            u, v = k, (k + 1) % m
            tris += [[c[u], c[v], dentro[v]], [c[u], dentro[v], dentro[u]], [dentro[u], dentro[v], mio]]
        tris = np.array(tris); nn = np.cross(V[tris[:, 1]] - V[tris[:, 0]], V[tris[:, 2]] - V[tris[:, 0]]).sum(0)
        if nn @ fora < 0: tris = tris[:, ::-1]
        nF.append(tris); nU.append(np.tile(uvc, (len(tris), 3, 1)))
    print('lado', sg, 'anel', len(anel), 'abertos', len(cam) - 2)
F = np.vstack(nF); FU = np.vstack(nU)

# ---------------------------------------------------------------- 3. juntas do braço no lugar
IB = ler(g['skins'][0]['inverseBindMatrices']).astype(float); rep = {q: np.linalg.inv(IB[jx[q]].reshape(4, 4).T) for q in nomes}
pos = {q: rep[q][:3, 3].copy() for q in nomes}
for s, sg in (('d', 1), ('e', -1)):
    m = (rot == 1) & (V[:, 0] * sg > .1)
    q = V[m & (np.abs(V[:, 1] - COTOVELO) < .02)]; pos['ante_' + s] = (q.min(0) + q.max(0)) / 2
    q = V[m & (np.abs(V[:, 1] - 1.25) < .05)]; pos['braco_' + s] = np.array([sg * .200, 1.275, (q[:, 2].min() + q[:, 2].max()) / 2 - .01])
for q in ('braco', 'ante', 'mao', 'dedos'):         # simétrico: a média dos dois lados
    m = (pos[q + '_d'] * [1, 1, 1] + pos[q + '_e'] * [-1, 1, 1]) / 2
    if q == 'braco': pos[q + '_d'], pos[q + '_e'] = m, m * [-1, 1, 1]
def gira(a, c):
    a = a / np.linalg.norm(a); c = c / np.linalg.norm(c); v = np.cross(a, c); Q = np.array([[0, -v[2], v[1]], [v[2], 0, -v[0]], [-v[1], v[0], 0]]); return np.eye(3) + Q + Q @ Q / (1 + a @ c)
baixo_ = np.array([0, -1., 0]); comp = {}
for s in 'de':
    for a, c in (('braco', 'ante'), ('ante', 'mao'), ('mao', 'dedos')):
        v = pos[f'{c}_{s}'] - pos[f'{a}_{s}']; comp.setdefault(a, []).append(np.linalg.norm(v))
        if a != 'mao': rep[f'{a}_{s}'][:3, :3] = gira(baixo_, v)
    for q in ('mao_', 'dedos_'): rep[q + s][:3, :3] = rep['ante_' + s][:3, :3]
    for q in ('braco_', 'ante_'): rep[q + s][:3, 3] = pos[q + s]
print('braço %.3f antebraço %.3f mão %.3f' % tuple(np.mean(comp[k]) for k in ('braco', 'ante', 'mao')), 'ombro', pos['braco_d'].round(3))

# ---------------------------------------------------------------- 4. pesos
n = len(V); E = np.unique(np.sort(np.vstack([F[:, [0, 1]], F[:, [1, 2]], F[:, [2, 0]]]), 1), axis=0)
Ad = coo_matrix((np.ones(len(E) * 2), (np.r_[E[:, 0], E[:, 1]], np.r_[E[:, 1], E[:, 0]])), (n, n)).tocsr(); M = diags(1 / np.maximum(1, np.asarray(Ad.sum(1)).ravel())) @ Ad
wb = rot.copy()
for _ in range(ESPALHA): wb = .4 * wb + .6 * (M @ wb)
wb[(rot == 0) & (np.abs(V[:, 0]) < .09)] = 0
tr = D.copy(); tr[:, de_braco] = 0; tem = tr.sum(1)
sao = np.where((tem > .6) & (rot == 0) & (V[:, 1] > .9))[0]; ordem = sao[np.argsort(V[sao, 1])]      # tronco de quem é todo braço: o da mesma altura
falta = np.where(tem < .6)[0]; tr[falta] = tr[ordem[np.searchsorted(V[ordem, 1], V[falta, 1]).clip(0, len(ordem) - 1)]]; tr /= tr.sum(1, keepdims=True)
Wn = tr * (1 - wb)[:, None]
for s, sg in (('d', 1), ('e', -1)):
    m = V[:, 0] * sg > 0; q = V - pos['ante_' + s]
    d1 = pos['ante_' + s] - pos['braco_' + s]; d2 = pos['mao_' + s] - pos['ante_' + s]; d = d1 / np.linalg.norm(d1) + d2 / np.linalg.norm(d2); d /= np.linalg.norm(d)
    a = sm(-.028, .040, q @ d)                      # o punho da manga fica no braço; a pele do antebraço é que dobra
    fora = D[:, [jx['mao_' + s], jx['dedos_' + s]]] / np.maximum(D[:, de_braco].sum(1), .001)[:, None]; mf = np.clip(fora.sum(1), 0, 1) * (V[:, 1] < .98); fora = fora * (V[:, 1] < .98)[:, None]
    Wn[:, jx['braco_' + s]] += m * wb * (1 - mf) * (1 - a); Wn[:, jx['ante_' + s]] += m * wb * (1 - mf) * a
    Wn[:, jx['mao_' + s]] += m * wb * fora[:, 0]; Wn[:, jx['dedos_' + s]] += m * wb * fora[:, 1]
# coxa, bolsa e avental: a virada do quadril para a perna se espalha pelo pano em vez de acontecer numa aresta
perna = (V[:, 1] > .36) & (V[:, 1] < .92) & (rot == 0)
for _ in range(10): Q = .4 * Wn + .6 * (M @ Wn); Wn[perna] = Q[perna]
Wn /= Wn.sum(1, keepdims=True)

# ---------------------------------------------------------------- 5. gravar
def normais(X):
    r = np.zeros_like(X); fn = np.cross(X[F[:, 1]] - X[F[:, 0]], X[F[:, 2]] - X[F[:, 0]]); [np.add.at(r, F[:, a], fn) for a in range(3)]; return r / (np.linalg.norm(r, axis=1, keepdims=True) + 1e-12)
canto = np.c_[F.ravel(), (FU.reshape(-1, 2) * 65535).round().astype(int)]
_, pc, ic = np.unique(canto, axis=0, return_index=True, return_inverse=True); vm = F.ravel()[pc]; uv = FU.reshape(-1, 2)[pc]; Fi = ic.ravel().reshape(-1, 3)
o = np.argsort(-Wn[vm], 1)[:, :4]; ww = np.take_along_axis(Wn[vm], o, 1); ww[ww < .015] = 0; ww /= ww.sum(1, keepdims=True); o[ww == 0] = 0
bufs, views, acc = [], [], []
def add(a, ct, tp, tgt=None, mm=False):
    bb = a.tobytes(); off = sum(map(len, bufs)); bufs.append(bb + b'\0' * (-len(bb) % 4)); views.append(dict(buffer=0, byteOffset=off, byteLength=len(bb), **({'target': tgt} if tgt else {})))
    acc.append(dict(bufferView=len(views) - 1, componentType=ct, count=len(a), type=tp, **(dict(min=a.min(0).tolist(), max=a.max(0).tolist()) if mm else {}))); return len(acc) - 1
uA = add(uv.astype('<f4'), 5126, 'VEC2', 34962); jA = add(o.astype('u1'), 5121, 'VEC4', 34962); wA = add(ww.astype('<f4'), 5126, 'VEC4', 34962); iA = add(Fi.astype('<u2').ravel(), 5123, 'SCALAR', 34963)
for p, X in zip(pr, (V, V2)):
    p['attributes'] = dict(POSITION=add(X[vm].astype('<f4'), 5126, 'VEC3', 34962, True), NORMAL=add(normais(X)[vm].astype('<f4'), 5126, 'VEC3', 34962), TEXCOORD_0=uA, JOINTS_0=jA, WEIGHTS_0=wA); p['indices'] = iA
g['skins'][0]['inverseBindMatrices'] = add(np.array([np.linalg.inv(rep[q]).T for q in nomes], '<f4').reshape(-1, 16), 5126, 'MAT4')
info = json.load(open(ej)); peito = rep['peito'][:3, 3]
tx = {}
for s in 'de':
    tx['braco_' + s] = pos['braco_' + s] - peito
    for f_, p_ in (('ante', 'braco'), ('mao', 'ante'), ('dedos', 'mao')): tx[f'{f_}_{s}'] = np.array([0, -float(np.mean(comp[p_])), 0])
for no in g['nodes']:
    if no.get('name') in tx: no['translation'] = [float(v) for v in tx[no['name']]]; info['juntas'][no['name']] = [round(float(v), 4) for v in tx[no['name']]]
g['accessors'], g['bufferViews'] = acc, views; bb = b''.join(bufs); g['buffers'] = [dict(byteLength=len(bb))]
js = json.dumps(g, separators=(',', ':')).encode(); js += b' ' * (-len(js) % 4)
open(sai, 'wb').write(struct.pack('<4sII', b'glTF', 2, 28 + len(js) + len(bb)) + struct.pack('<I4s', len(js), b'JSON') + js + struct.pack('<I4s', len(bb), b'BIN\0') + bb)
json.dump(info, open(sj, 'w'), indent=1); print('vértices', len(vm), 'triângulos', len(Fi))
