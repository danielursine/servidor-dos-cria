"""Corpo do ferreiro em massa: parte do corpo limpo do Quaternius (CC0) e muda a proporção pelo esqueleto.
    python3 -I corpo.py character.glb saida.glb
As rotações de repouso não mudam: os clipes da Universal Animation Library continuam servindo direto.
Frente = +z, direita dele = -x, metros."""
import json, struct, sys
import numpy as np
from scipy.sparse import coo_matrix, diags

T = {5121: 'u1', 5123: 'u2', 5125: 'u4', 5126: 'f4'}; C = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4, 'MAT4': 16}
b = open(sys.argv[1], 'rb').read(); n_ = struct.unpack('<I', b[12:16])[0]; g = json.loads(b[20:20 + n_]); bn = b[28 + n_:]
def ler(i):
    a = g['accessors'][i]; v = g['bufferViews'][a['bufferView']]; return np.frombuffer(bn, T[a['componentType']], a['count'] * C[a['type']], v.get('byteOffset', 0) + a.get('byteOffset', 0)).reshape(-1, C[a['type']])
sm = lambda a, c, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (c - a), 0, 1))
def bola(p, c, r): return np.exp(-(((p - np.array(c)) / np.array(r)) ** 2).sum(1))

# ---------------------------------------------------------------- ler tudo numa peça só
nos = g['nodes']; juntas = g['skins'][0]['joints']; nome = [nos[k]['name'] for k in juntas]; ix = {q: i for i, q in enumerate(nome)}
pai = {}
for i, k in enumerate(juntas):
    for f in nos[k].get('children', []): pai[juntas.index(f)] = i
def quat(q): x, y, z, w = q; return np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)], [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)], [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])
loc = [(np.array(nos[k].get('translation', [0, 0, 0]), float), quat(nos[k].get('rotation', [0, 0, 0, 1]))) for k in juntas]
P, N, U, W, F, peca = [], [], [], [], [], []; base = 0
for no in nos:
    if 'mesh' not in no: continue
    me = g['meshes'][no['mesh']]; sj = g['skins'][no['skin']]['joints']; mapa = np.array([juntas.index(k) for k in sj])
    for p in me['primitives']:
        a = p['attributes']; v = ler(a['POSITION']).astype(float); j = mapa[ler(a['JOINTS_0']).astype(int)]; w = ler(a['WEIGHTS_0']).astype(float)
        if g['accessors'][a['WEIGHTS_0']]['componentType'] != 5126: w /= w.sum(1, keepdims=True)
        D = np.zeros((len(v), len(nome))); [np.add.at(D, (np.arange(len(v)), j[:, k]), w[:, k]) for k in range(4)]
        P.append(v); U.append(ler(a['TEXCOORD_0']).astype(float) if 'TEXCOORD_0' in a else np.zeros((len(v), 2))); W.append(D / D.sum(1, keepdims=True)); F.append(ler(p['indices']).reshape(-1, 3).astype(int) + base); peca += [no['name']] * len(v); base += len(v)
P, U, W, F, peca = np.vstack(P), np.vstack(U), np.vstack(W), np.vstack(F), np.array(peca)
corpo = peca == 'SuperHero_Male'; olho = peca == 'Eyes'; sobr = peca == 'Eyebrows'
_, pri, inv = np.unique(np.c_[(P * 20000).round(), corpo], axis=0, return_index=True, return_inverse=True); inv = inv.ravel()      # costuras de textura unidas
V, Wv = P[pri], W[pri]; Fv = inv[F]; vc, vo, vs = corpo[pri], olho[pri], sobr[pri]; nv = len(V)

# ---------------------------------------------------------------- ossos: repouso e medidas novas
def cadeia(esc):
    pos, rot = [None] * len(nome), [None] * len(nome)
    def anda(i):
        if pos[i] is not None: return
        t, r = loc[i]
        if i not in pai: pos[i], rot[i] = t.copy(), r; return
        q = pai[i]; anda(q); pos[i] = pos[q] + rot[q] @ (t * esc[q]); rot[i] = rot[q] @ r
    [anda(i) for i in range(len(nome))]; return np.array(pos), rot
UM = np.ones((len(nome), 3)); p0, R = cadeia(UM); S = UM.copy()
# por osso: [lado, comprimento, profundidade] no eixo do próprio osso (y = ao longo do osso)
MED = {'pelvis': (1.30, .92, 1.34), 'spine_01': (1.34, .92, 1.34), 'spine_02': (1.26, .92, 1.30), 'spine_03': (1.10, .92, 1.16), 'neck_01': (1.06, .54, 1.02), 'Head': (1.50, 1.42, 1.42),
       'clavicle': (1.12, .92, 1.12), 'upperarm': (1.62, .86, 1.62), 'lowerarm': (1.62, .84, 1.62), 'hand': (1.46, 1.14, 1.32), 'thigh': (1.50, .86, 1.48), 'calf': (1.62, .84, 1.58), 'foot': (1.46, 1.12, 1.24), 'ball': (1.46, 1.08, 1.24)}
for q, i in ix.items():
    c = q.split('_')[0] if q.split('_')[-1] in 'lr' else q
    if c in MED: S[i] = MED[c]
    elif c in ('index', 'middle', 'ring', 'pinky', 'thumb'): S[i] = (1.48, 1.0, 1.48)
esc_filho = S.copy()
for s in 'lr': esc_filho[ix['hand_' + s]] = S[ix['hand_' + s]]; esc_filho[ix['pelvis']] = (1.16, .95, 1.0)
p1, _ = cadeia(esc_filho)

# ---------------------------------------------------------------- músculo de super-herói vira massa lisa
E = np.unique(np.sort(np.vstack([Fv[:, [0, 1]], Fv[:, [1, 2]], Fv[:, [2, 0]]]), 1), axis=0)
Ad = coo_matrix((np.ones(len(E) * 2), (np.r_[E[:, 0], E[:, 1]], np.r_[E[:, 1], E[:, 0]])), (nv, nv)).tocsr(); M = diags(1 / np.maximum(1, np.asarray(Ad.sum(1)).ravel())) @ Ad
dedos = np.array([q.split('_')[0] in ('index', 'middle', 'ring', 'pinky', 'thumb', 'hand', 'Head', 'ball', 'foot') for q in nome]); lisa = vc * np.clip(1 - 1.3 * Wv[:, dedos].sum(1), 0, 1)
X = V.copy()
for _ in range(14):
    X += .55 * lisa[:, None] * (M @ X - X); X -= .50 * lisa[:, None] * (M @ X - X)
for _ in range(6): X += .5 * lisa[:, None] * (M @ X - X)
Y = np.zeros_like(X)
for i in range(len(nome)):
    k = Wv[:, i] > 0
    if k.any(): Y[k] += Wv[k, i][:, None] * (p1[i] + (X[k] - p0[i]) @ (R[i] @ np.diag(S[i]) @ R[i].T).T)
chao = Y[:, 1].min(); Y[:, 1] -= chao; p1[:, 1] -= chao; p1[ix['root']] = 0
ESCALA = 1.72
exec(open(__file__.replace('corpo.py', 'corpo_escultura.py')).read())

alt = Y[vc, 1].max(); print('altura %.3f' % alt, 'juntas', {q: p1[ix[q]].round(3).tolist() for q in ('pelvis', 'spine_03', 'Head', 'upperarm_r', 'lowerarm_r', 'hand_r', 'thigh_r', 'calf_r', 'foot_r')})

extra = []
if '--volumes' in sys.argv: exec(open(__file__.replace('corpo.py', 'volumes.py')).read())

# ---------------------------------------------------------------- gravar
nr = np.zeros_like(Y); fn = np.cross(Y[Fv[:, 1]] - Y[Fv[:, 0]], Y[Fv[:, 2]] - Y[Fv[:, 0]]); [np.add.at(nr, Fv[:, a], fn) for a in range(3)]; nr /= np.linalg.norm(nr, axis=1, keepdims=True) + 1e-12
bufs, views, acc = [], [], []
def add(a, ct, tp, mm=False):
    bb = a.tobytes(); off = sum(map(len, bufs)); bufs.append(bb + b'\0' * (-len(bb) % 4)); views.append(dict(buffer=0, byteOffset=off, byteLength=len(bb)))
    acc.append(dict(bufferView=len(views) - 1, componentType=ct, count=len(a), type=tp, **(dict(min=a.min(0).tolist(), max=a.max(0).tolist()) if mm else {}))); return len(acc) - 1
o = np.argsort(-W, 1)[:, :4]; ww = np.take_along_axis(W, o, 1); ww /= ww.sum(1, keepdims=True); o[ww == 0] = 0; prims = []
for m in (corpo, olho, sobr):
    s = np.where(m)[0]; novo = np.full(len(P), -1); novo[s] = range(len(s)); f = novo[F[m[F[:, 0]]]]
    prims.append(dict(material=len(prims), attributes=dict(POSITION=add(Y[inv[s]].astype('<f4'), 5126, 'VEC3', True), NORMAL=add(nr[inv[s]].astype('<f4'), 5126, 'VEC3'), TEXCOORD_0=add(U[s].astype('<f4'), 5126, 'VEC2'), JOINTS_0=add(o[s].astype('u1'), 5121, 'VEC4'), WEIGHTS_0=add(ww[s].astype('<f4'), 5126, 'VEC4')), indices=add(f.astype('<u2').ravel(), 5123, 'SCALAR')))
for q, v_, f_, w_ in extra:
    n2 = np.zeros_like(v_); a_ = np.cross(v_[f_[:, 1]] - v_[f_[:, 0]], v_[f_[:, 2]] - v_[f_[:, 0]]); [np.add.at(n2, f_[:, k], a_) for k in range(3)]; n2 /= np.linalg.norm(n2, axis=1, keepdims=True) + 1e-12
    o2 = np.argsort(-w_, 1)[:, :4]; w2 = np.take_along_axis(w_, o2, 1); w2 /= w2.sum(1, keepdims=True); o2[w2 == 0] = 0
    prims.append(dict(material=len(prims), attributes=dict(POSITION=add(v_.astype('<f4'), 5126, 'VEC3', True), NORMAL=add(n2.astype('<f4'), 5126, 'VEC3'), JOINTS_0=add(o2.astype('u1'), 5121, 'VEC4'), WEIGHTS_0=add(w2.astype('<f4'), 5126, 'VEC4')), indices=add(f_.astype('<u2').ravel(), 5123, 'SCALAR')))
ib = []
for i in range(len(nome)): m = np.eye(4); m[:3, :3] = R[i]; m[:3, 3] = p1[i]; ib.append(np.linalg.inv(m).T)
ibA = add(np.array(ib, '<f4').reshape(-1, 16), 5126, 'MAT4'); nn = []
for i, k in enumerate(juntas):
    t = p1[i] if i not in pai else R[pai[i]].T @ (p1[i] - p1[pai[i]])
    d = dict(name=nome[i], translation=t.tolist(), rotation=nos[k].get('rotation', [0, 0, 0, 1])); f = [q for q in pai if pai[q] == i]
    if f: d['children'] = f
    nn.append(d)
nn.append(dict(name='massa', mesh=0, skin=0)); bb = b''.join(bufs)
G = dict(asset=dict(version='2.0', copyright='Base: Quaternius, Universal Base Characters (CC0)'), scene=0, scenes=[dict(nodes=[ix['root'], len(nome)])], nodes=nn, meshes=[dict(name='massa', primitives=prims)], materials=[dict(name=q) for q in ['pele', 'olhos', 'sobrancelha'] + [e_[0] for e_ in extra]], skins=[dict(joints=list(range(len(nome))), inverseBindMatrices=ibA)], accessors=acc, bufferViews=views, buffers=[dict(byteLength=len(bb))])
js = json.dumps(G).encode(); js += b' ' * (-len(js) % 4); open(sys.argv[2], 'wb').write(struct.pack('<4sII', b'glTF', 2, 28 + len(js) + len(bb)) + struct.pack('<I4s', len(js), b'JSON') + js + struct.pack('<I4s', len(bb), b'BIN\0') + bb)
