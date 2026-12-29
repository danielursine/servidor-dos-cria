# Volumes cinza (bota, cabelo, short) só para julgar a silhueta do corpo; a roupa de verdade é o passo 2. Executado dentro de corpo.py.
from skimage.measure import marching_cubes
from scipy.spatial import cKDTree
import fast_simplification
def el(p, c, r): q_ = (p - np.array(c)) / np.array(r); k_ = np.linalg.norm(q_, axis=-1); return (k_ - 1) * min(r)
def cone(p, a, b_, ra, rb): a, b_ = np.array(a, float), np.array(b_, float); d = b_ - a; t = np.clip(((p - a) @ d) / (d @ d), 0, 1); return np.linalg.norm(p - a - t[..., None] * d, axis=-1) - (ra + (rb - ra) * t)
def une(k, *d): r = d[0]; [r := np.minimum(r, x) - np.maximum(k - np.abs(r - x), 0) ** 2 / (4 * k) for x in d[1:]]; return r
def malha(f, lo, hi, passo, tris):
    ax = [np.arange(l, h, passo) for l, h in zip(lo, hi)]; vol = f(np.stack(np.meshgrid(*ax, indexing='ij'), -1)); v, t, _, _ = marching_cubes(vol, 0, spacing=(passo,) * 3); v = v + np.array(lo)
    E_ = np.unique(np.sort(np.vstack([t[:, [0, 1]], t[:, [1, 2]], t[:, [2, 0]]]), 1), axis=0); n_ = len(v); A_ = coo_matrix((np.ones(len(E_) * 2), (np.r_[E_[:, 0], E_[:, 1]], np.r_[E_[:, 1], E_[:, 0]])), (n_, n_)).tocsr(); m2 = diags(1 / np.asarray(A_.sum(1)).ravel()) @ A_
    for _ in range(6): v = v + .55 * (m2 @ v - v); v = v - .50 * (m2 @ v - v)
    v, t = fast_simplification.simplify(v.astype('f4'), t[:, ::-1].astype('i4'), target_count=tris) if len(t) > tris else (v, t[:, ::-1])
    c = v[t]; vol6 = np.einsum('ij,ij->', c[:, 0], np.cross(c[:, 1], c[:, 2])); return v.astype(float), (t if vol6 > 0 else t[:, ::-1]).astype(int)
arv = cKDTree(Y[vc]); Wc = Wv[vc]
peso = lambda v: (lambda d, i: (Wc[i] / np.maximum(d, .004)[..., None] ** 2).sum(1) / (1 / np.maximum(d, .004) ** 2).sum(1)[:, None])(*arv.query(v, 6))
so = lambda v, *q: np.tile(np.eye(len(nome))[ix[q[0]]], (len(v), 1))
for s_, sg in (('l', 1), ('r', -1)):
    pe = Y[vc & (W_('foot_' + s_, 'ball_' + s_) > .6)]; ce, z0_, z1_ = pe[:, 0].mean(), pe[:, 2].min(), pe[:, 2].max(); xp = pos('foot_' + s_)
    pa_ = Y[vc & (W_('calf_' + s_) > .5) & (np.abs(Y[:, 1] - .28) < .03)]; pan = (pa_.min(0) + pa_.max(0))[[0, 2]] / 2
    def bota(p):
        cano = cone(p, [ce, .11, xp[2] + .004], [ce, .285, pan[1]], .096, .136)
        pe_ = une(.05, el(p, [ce, .070, z0_ + .075], [.074, .085, .085]), el(p, [ce, .070, (z0_ + z1_) / 2 + .01], [.080, .078, .110]), el(p, [ce + sg * .004, .066, z1_ - .045], [.092, .074, .092]))
        d = np.maximum(une(.04, cano, pe_), .012 - p[..., 1]); d = np.maximum(d, p[..., 1] - .305)
        return np.minimum(np.minimum(d, np.maximum(np.maximum(pe_ - .010, p[..., 1] - .034), .0 - p[..., 1])), np.maximum(np.abs(p[..., 1] - .285) - .026, cano - .012))
    v, t = malha(bota, (ce - .19, -.02, z0_ - .10), (ce + .19, .34, z1_ + .08), .006, 2600); extra.append(('bota', v, t, peso(v)))
cr = np.array([0, oy + .040, -.012]); top = Y[vc, 1].max()
def cabelo(p):       # massa simples: o cabelo bagunçado de verdade entra no passo 2
    d = el(p, cr + [0, .010, -.012], [.122, .142, .148])
    for x_, dx, dy in ((-.02, -.085, .040), (.03, .030, .052), (.06, .105, .034)): d = une(.030, d, cone(p, cr + [x_ + .02, .085, .070], cr + [dx, dy, .122 - abs(dx) * .3], .042, .016))
    d = une(.03, d, cone(p, cr + [0, .02, -.10], cr + [0, -.095, -.105], .060, .040))
    rosto = np.maximum(el(p, cr + [0, -.060, .100], [.110, .098, .120]), -(p[..., 2] - .01)); return np.maximum(np.maximum(d, -rosto), np.maximum(cr[1] - .105 - p[..., 1], -1))
v, t = malha(cabelo, (-.2, oy - .10, -.24), (.2, top + .10, .20), .007, 1500); extra.append(('cabelo', v, t, so(v, 'Head')))
mk = vc & (Y[:, 1] > .60) & (Y[:, 1] < .925) & (W_('pelvis', 'spine_01', 'thigh_l', 'thigh_r') > .6); fs = Fv[mk[Fv].all(1)]; us, iv = np.unique(fs, return_inverse=True); iv = iv.reshape(-1, 3)
Z = Y + norm_(Y, 3) * .013; ea = np.sort(np.vstack([fs[:, [0, 1]], fs[:, [1, 2]], fs[:, [2, 0]]]), 1); eu, ec = np.unique(ea, axis=0, return_counts=True); bo = np.unique(eu[ec == 1])
Z[bo, 1] = np.where(Y[bo, 1] < .75, .615, .915); extra.append(('short', Z[us], iv, Wv[us]))
print('volumes', {q: len(t) for q, _, t, _ in extra})
