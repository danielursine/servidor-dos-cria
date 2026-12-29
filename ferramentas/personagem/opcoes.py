"""Três silhuetas do ferreiro (A Zelda jovem, B chubby fofo, C ferreiro forte), na pose de apresentação.
    python3 opcoes.py character.glb pasta_saida [A B C]
Do Quaternius (CC0) vêm esqueleto, antebraço e mão. O resto é forma própria, feita em peças separadas por anéis (malha limpa).
Frente = +z, direita dele = -x, metros. Medidas lidas das referências do Daniel (docs/REFERENCIAS_HEROI.md)."""
import json, struct, sys
import numpy as np
V3 = lambda *a: np.array(a, float); un = lambda v: v / (np.linalg.norm(v) + 1e-12)
cor = lambda h: np.array([int(h[i:i + 2], 16) / 255 for i in (1, 3, 5)])
PELE, CAMISA, COURO, COURO_E, CALCA, BOTA, SOLA, CABELO, BAND, LATAO, FERRO, PAU = map(cor, ('#d29a70', '#cfc5ae', '#6a4228', '#48301f', '#3b414d', '#64402a', '#6b5642', '#14151b', '#28406e', '#b88c40', '#59606c', '#7d5230'))

OP = dict(      # A segue a proporção das imagens do Daniel (cabeça perto de 1/4,8, perna curta e grossa, passo aberto)
    A=dict(h=.354, ombro=(.186, 1.212), quadril=(.106, .545), pes=(.146, .182), joelho=.375, cinto=.815, braco=.215, ante=.190, mao=(1.42, 1.06, 1.36), anteg=(1.62, 1.62), manga=(.090, .106),
           tronco=[(-.10, .192, .168, .146), (.10, .202, .198, .142), (.28, .203, .202, .136), (.50, .206, .180, .140), (.74, .214, .150, .152), (.90, .192, .112, .134), (1.0, .096, .070, .090)],
           perna=(.120, .112, .108), bota=(.090, .108, .150, .104), bochecha=1.0, queixo=1.0, cabelo=1.0),
    B=dict(abre=50, h=.408, ombro=(.184, 1.130), quadril=(.112, .490), pes=(.150, .184), joelho=.355, cinto=.735, braco=.180, ante=.158, mao=(1.48, 1.0, 1.42), anteg=(1.74, 1.74), manga=(.094, .112),
           tronco=[(-.12, .214, .196, .162), (.08, .238, .250, .162), (.28, .238, .262, .156), (.50, .226, .226, .152), (.72, .210, .172, .150), (.90, .182, .118, .132), (1.0, .096, .072, .094)],
           perna=(.134, .124, .116), bota=(.096, .116, .145, .104), bochecha=1.13, queixo=1.08, cabelo=.96),
    C=dict(h=.342, ombro=(.226, 1.216), quadril=(.116, .560), pes=(.166, .208), joelho=.380, cinto=.815, braco=.218, ante=.196, mao=(1.66, 1.12, 1.58), anteg=(2.02, 2.02), manga=(.108, .126),
           tronco=[(-.10, .200, .166, .152), (.10, .208, .186, .150), (.28, .212, .190, .150), (.52, .230, .182, .160), (.74, .246, .166, .170), (.90, .232, .130, .152), (1.0, .118, .080, .102)],
           perna=(.134, .122, .114), bota=(.098, .120, .160, .110), bochecha=1.03, queixo=1.16, cabelo=.96))
H = 1.70

# ------------------------------------------------------------------ malhas por anéis
class Peca:
    def __init__(s): s.v, s.f, s.c, s.n = [], [], [], 0
    def poe(s, v, f, c):
        v = np.asarray(v, float); f = np.asarray(f, int); c = np.broadcast_to(c, (len(v), 3)) if np.ndim(c) == 1 else c
        s.v.append(v); s.f.append(f + s.n); s.c.append(np.array(c)); s.n += len(v)
def aneis(an, tampa=(True, True)):
    an = np.asarray(an); n, k = an.shape[:2]; v = an.reshape(-1, 3); f = []
    for i in range(n - 1):
        for j in range(k): a, b, c, d = i * k + j, i * k + (j + 1) % k, (i + 1) * k + j, (i + 1) * k + (j + 1) % k; f += [(a, b, d), (a, d, c)]
    for t, r in ((tampa[0], 0), (tampa[1], n - 1)):
        if t: m = len(v); v = np.vstack([v, an[r].mean(0)]); f += [((r * k + (j + 1) % k, r * k + j, m) if r == 0 else (r * k + j, r * k + (j + 1) % k, m)) for j in range(k)]
    f = np.array(f); cc = v[f]; 
    if np.einsum('ij,ij->', cc[:, 0] - v.mean(0), np.cross(cc[:, 1] - v.mean(0), cc[:, 2] - v.mean(0))) < 0: f = f[:, ::-1]
    return v, f
def super_(k, e, fase=0): t = np.arange(k) / k * 2 * np.pi + fase; c, s = np.cos(t), np.sin(t); r = (np.abs(c) ** e + np.abs(s) ** e) ** (-1 / e); return c * r, s * r
def deitado(tab, cz=0, k=20, e=2.3, cx=0):          # tab: (y, meia largura, frente, trás)
    c, s = super_(k, e); return np.array([np.c_[cx + c * w, np.full(k, y), cz + np.where(s > 0, s * fr, s * tr)] for y, w, fr, tr in tab])
def tubo(pts, raios, k=12, e=2.1, lado=V3(0, 0, 1), fase=0):   # raios: r ou (lado, cima)
    pts = np.asarray(pts, float); c, s = super_(k, e, fase); o = []
    for i, p in enumerate(pts):
        t = un(pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]); a = un(lado - t * (lado @ t)); b = np.cross(t, a); r = raios[i]; ra, rb = r if np.ndim(r) else (r, r); o.append(p + np.outer(c * ra, a) + np.outer(s * rb, b))
    return np.array(o)
def pano(an, q, sem=1): an = np.array(an, float); g = np.random.default_rng(sem); ce = an.mean(1, keepdims=True); k = 1 + g.uniform(-q, q, an.shape[:2]); k[0] = k[-1] = 1; return ce + (an - ce) * k[..., None]
def esfera(c, r, k=12, n=8, R=np.eye(3)):
    a = np.linspace(-np.pi / 2, np.pi / 2, n + 2)[1:-1]; t = np.arange(k) / k * 2 * np.pi; an = [np.c_[np.cos(x) * np.cos(t), np.full(k, np.sin(x)), np.cos(x) * np.sin(t)] * r @ R.T + c for x in a]; return aneis(an)
def caixa(c, m, R=np.eye(3), chanfro=.18):
    m = np.array(m); q = np.array([[-1, -1], [1, -1], [1, 1], [-1, 1]], float); an = []
    for z, e in ((-1, 1 - chanfro), (-1 + chanfro, 1), (1 - chanfro, 1), (1, 1 - chanfro)): an.append(np.c_[q * e, np.full(4, z)] * m @ R.T + c)
    return aneis(an)
def interp(tab, t): tab = np.array(tab); return [np.interp(t, tab[:, 0], tab[:, k]) for k in range(1, tab.shape[1])]
def giro(e, g): e = un(np.array(e, float)); g = np.radians(g); K = np.array([[0, -e[2], e[1]], [e[2], 0, -e[0]], [-e[1], e[0], 0]]); return np.eye(3) + np.sin(g) * K + (1 - np.cos(g)) * K @ K
def bez(a, b, c, n): t = np.linspace(0, 1, n)[:, None]; return (1 - t) ** 2 * a + 2 * t * (1 - t) * b + t * t * c

# ------------------------------------------------------------------ esqueleto e mãos do Quaternius
T = {5121: 'u1', 5123: 'u2', 5125: 'u4', 5126: 'f4'}; NC = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4, 'MAT4': 16}
raw = open(sys.argv[1], 'rb').read(); n_ = struct.unpack('<I', raw[12:16])[0]; g = json.loads(raw[20:20 + n_]); bn = raw[28 + n_:]
def ler(i): a = g['accessors'][i]; w = g['bufferViews'][a['bufferView']]; return np.frombuffer(bn, T[a['componentType']], a['count'] * NC[a['type']], w.get('byteOffset', 0) + a.get('byteOffset', 0)).reshape(-1, NC[a['type']])
def quat(q): x, y, z, w = q; return np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)], [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)], [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])
nos = g['nodes']; juntas = g['skins'][0]['joints']; nome = [nos[k]['name'] for k in juntas]; ix = {q: i for i, q in enumerate(nome)}; pai = {}
for i, k in enumerate(juntas):
    for f in nos[k].get('children', []): pai[juntas.index(f)] = i
p0, R0 = [None] * len(nome), [None] * len(nome)
def anda(i):
    if p0[i] is None:
        t, r = V3(*nos[juntas[i]].get('translation', [0, 0, 0])), quat(nos[juntas[i]].get('rotation', [0, 0, 0, 1]))
        if i in pai: anda(pai[i]); p0[i] = p0[pai[i]] + R0[pai[i]] @ t; R0[i] = R0[pai[i]] @ r
        else: p0[i], R0[i] = t, r
[anda(i) for i in range(len(nome))]
no = [q for q in nos if q.get('name') == 'SuperHero_Male'][0]; pr = g['meshes'][no['mesh']]['primitives'][0]['attributes']; mapa = np.array([juntas.index(k) for k in g['skins'][no['skin']]['joints']])
BV = ler(pr['POSITION']).astype(float); BJ = mapa[ler(pr['JOINTS_0']).astype(int)]; bw = ler(pr['WEIGHTS_0']).astype(float); bw /= bw.sum(1, keepdims=True); BF = ler(g['meshes'][no['mesh']]['primitives'][0]['indices']).reshape(-1, 3).astype(int)
_, pri, inv = np.unique((BV * 20000).round(), axis=0, return_index=True, return_inverse=True); inv = inv.ravel(); BW = np.zeros((len(BV), len(nome))); [np.add.at(BW, (np.arange(len(BV)), BJ[:, k]), bw[:, k]) for k in range(4)]; BV, BW, BF = BV[pri], BW[pri], inv[BF]

def braco(o, s, curva):
    """Antebraço e mão na pose de apresentação. Devolve ombro, cotovelo, punho, base de giro da mão e a malha."""
    sg = 1 if s == 'l' else -1; q = lambda n: ix[n + '_' + s]; ox, oy = o['ombro']; pos = {}; rot = {}; om = V3(sg * ox, oy, -.012)
    Ro = giro((0, 0, 1), -sg * o.get('abre', 60)); Rc = giro((1, 0, 0), -16) @ giro((0, 0, 1), -sg * 12) @ Ro; Rm = giro((1, 0, 0), -6) @ giro((0, 0, 1), sg * 4) @ Rc
    co = om + Ro @ V3(sg * o['braco'], 0, 0); pu = co + Rc @ V3(sg * o['ante'], 0, 0); esc = {}
    la, ha = q('lowerarm'), q('hand'); pos[la], rot[la], esc[la] = co, Rc, (o['anteg'][0], o['ante'] / np.linalg.norm(p0[ha] - p0[la]), o['anteg'][1]); pos[ha], rot[ha], esc[ha] = pu, Rm, o['mao']
    for d in ('index', 'middle', 'ring', 'pinky', 'thumb'):
        for k in (1, 2, 3):
            b = q(f'{d}_0{k}'); P = pai[b]; A = R0[P] @ np.diag(esc[P]) @ R0[P].T; pos[b] = pos[P] + rot[P] @ A @ (p0[b] - p0[P]); eixo = R0[b][:, 0]; a = curva[k - 1] * (.45 if d == 'thumb' else 1); rot[b] = rot[P] @ giro(eixo, a); esc[b] = (o['mao'][0], o['mao'][1] * .94, o['mao'][2])
    folhas = {ix[n]: pai[ix[n]] for n in nome if 'leaf' in n and n.endswith('_' + s)}
    W = BW.copy(); [W.__setitem__((slice(None), v), W[:, v] + W[:, k]) for k, v in folhas.items()]; us = list(pos); ok = W[:, us].sum(1) > .55; X = np.zeros((len(BV), 3)); tot = W[:, us].sum(1)
    for b in us: X += W[:, b][:, None] / np.maximum(tot, 1e-6)[:, None] * (pos[b] + (BV - p0[b]) @ (rot[b] @ R0[b] @ np.diag(esc[b]) @ R0[b].T).T)
    f = BF[ok[BF].all(1)]; u, iv = np.unique(f, return_inverse=True); return om, co, pu, Rm, X[u], iv.reshape(-1, 3), pos

# ------------------------------------------------------------------ montar
def montar(o):
    L = {}; P = lambda n: L.setdefault(n, Peca()); h = o['h']; qx = H - h; cinto = o['cinto']; topo = qx - .012; bx, by = o['ombro']; rng = np.random.default_rng(7)
    alt = lambda t: cinto + (topo - cinto) * t
    def tronco(y, folga=0): t = (y - cinto) / (topo - cinto); w, fr, tr = interp(o['tronco'], t); return w + folga, fr + folga, tr + folga
    def sup(ang, y, folga=0, e=2.35):              # ponto na superfície do tronco; ang 0 = frente, + = esquerda dele
        w, fr, tr = tronco(y, folga); s, c = np.sin(ang), np.cos(ang); d = fr if c > 0 else tr; r = ((abs(s) / w) ** e + (abs(c) / d) ** e) ** (-1 / e); return V3(s * r, y, c * r)
    # camisa: tronco com barra solta sobre o cinto
    ts = [-.02, .02, .10, .22, .36, .50, .64, .76, .86, .94, 1.0]; tab = [(alt(t), *[x + (.010 if .02 < t < .15 else 0) for x in tronco(alt(t))]) for t in ts]; P('camisa').poe(*aneis(pano(deitado(tab, k=20, e=2.35), .022, 4)), CAMISA)
    # pescoço e gola aberta
    P('pele').poe(*aneis(deitado([(topo - .06, .062, .060, .064), (topo, .056, .054, .060), (qx + h * .16, .054 * h / .36, .040, .075)], cz=-.008, k=12, e=2)), PELE)
    for sg in (1, -1):
        a = [sup(sg * .06, topo - .155, .006), sup(sg * .36, topo - .070, .012), V3(sg * .074, topo + .006, .058), V3(sg * .084, topo + .020, -.010), V3(sg * .056, topo + .026, -.070), V3(sg * -.004, topo + .028, -.094)]
        P('camisa').poe(*aneis(tubo(a, [(.008, .008), (.010, .022), (.012, .028), (.012, .028), (.012, .026), (.012, .024)], k=6, e=3, lado=V3(sg, .35, .2))), CAMISA * 1.05)
    vs = [sup(-.42, topo - .030, .004), sup(0, topo - .034, .006), sup(.42, topo - .030, .004), sup(-.18, topo - .085, .004), sup(0, topo - .085, .006), sup(.18, topo - .085, .004), sup(0, topo - .150, .004)]
    P('pele').poe(vs, [(0, 3, 1), (1, 3, 4), (1, 4, 5), (1, 5, 2), (3, 6, 4), (4, 6, 5)], PELE * .93)
    # braços
    for s, sg in (('l', 1), ('r', -1)):
        om, co, pu, Rm, hv, hf, pos = braco(o, s, (16, 26, 16)); d = un(co - om); r0, r1 = o['manga']; luva = s == 'l'
        lim = un(pu - co); t_ = (hv - pu) @ lim; c_ = np.where((t_ > -.045)[:, None] & luva, COURO, PELE); P('luva' if luva else 'pele').poe(hv, hf, c_)
        fim = om + d * o['braco'] * .86; lz = V3(0, 0, 1)
        P('manga').poe(*aneis(pano(tubo([om - d * .055, om - d * .015, om + d * .05, om + d * o['braco'] * .45, om + d * o['braco'] * .70, fim], [r0 * .50, r0 * .86, r0 * 1.02, r0 * 1.02, r1 * .98, r1 * .96], k=12, lado=lz), .035, 6)), CAMISA)
        P('manga').poe(*aneis(tubo([fim - d * .030, fim - d * .024, fim + d * .000, fim + d * .024, fim + d * .030], [r1 * .98, r1 * 1.14, r1 * 1.20, r1 * 1.12, r1 * .92], k=14, lado=lz)), CAMISA * 1.07)
        if luva: rp = .034 * o['anteg'][0]; P('luva').poe(*aneis(tubo([pu - lim * .010, pu - lim * .035, pu - lim * .075, pu - lim * .084], [rp * .92, rp * 1.05, rp * 1.34, rp * 1.20], k=12, lado=lz)), COURO * 1.12)
        L.setdefault('_', {})[s] = (om, co, pu, Rm, pos)
    # calça
    qx_, qy = o['quadril']; w, fr, tr = tronco(cinto); c1, c2, c3 = o['perna']; yb = .275
    P('calca').poe(*aneis(deitado([(cinto + .01, w * .97, fr * .95, tr * .97), (cinto - .06, w * 1.05, fr * .95, tr * 1.08), (qy + .07, w * 1.11, fr * .90, tr * 1.14), (qy + .01, w * 1.08, fr * .78, tr * 1.04), (qy - .045, w * .84, fr * .60, tr * .80), (qy - .075, w * .55, fr * .40, tr * .55)], k=20, e=2.4)), CALCA)
    xj, xp_ = o['pes']; yb = .262
    for sg in (1, -1):
        qd, jo, ba = V3(sg * qx_, qy + .02, -.012), V3(sg * xj, o['joelho'], .008), V3(sg * xp_, yb, -.014); m = lambda a, b, t: a + (b - a) * t
        ct_ = o['bota'][0]
        P('calca').poe(*aneis(pano(tubo([qd + V3(0, .055, 0), qd, m(qd, jo, .30), m(qd, jo, .68), jo, m(jo, ba, .30), m(jo, ba, .55), m(jo, ba, .78), ba], [c1 * .45, c1 * .84, c1 * 1.0, c2 * 1.06, c2 * 1.02, c3 * 1.12, c3 * 1.24, c3 * 1.14, ct_ * 1.0], k=13, e=2.4, lado=V3(1, 0, 0)), .040, 8 + sg)), CALCA)
        rem = m(qd, jo, .72) + V3(0, 0, 0); P('couro').poe(*aneis(np.array([[rem + V3(x * e_ + sg * .012, y * e_, z_) for x, y in ((-.045, -.050), (.040, -.056), (.052, .020), (.030, .055), (-.038, .048))] for e_, z_ in ((1, c2 * .90), (1, c2 * 1.07), (.86, c2 * 1.13))])), COURO * .80) if sg < 0 else None
        # bota
        ct, lg, cp, at = o['bota']; bxx = ba[0]; gi = giro((0, 1, 0), sg * 14); pe = lambda p: (np.asarray(p) @ gi.T) + V3(bxx, 0, -.012)
        cano = deitado([(.075, ct * .98, ct * 1.0, ct * 1.02), (.14, ct * .96, ct * .98, ct * .98), (.20, ct * 1.04, ct * 1.04, ct * 1.04), (.245, ct * 1.12, ct * 1.12, ct * 1.10)], k=14, e=2.3); P('bota').poe(*aneis(pe(cano)), BOTA)
        dob = deitado([(.222, ct * 1.16, ct * 1.16, ct * 1.14), (.216, ct * 1.28, ct * 1.28, ct * 1.26), (.262, ct * 1.36, ct * 1.36, ct * 1.32), (.300, ct * 1.33, ct * 1.33, ct * 1.30), (.304, ct * 1.12, ct * 1.12, ct * 1.10)], k=14, e=2.4); P('bota').poe(*aneis(pe(dob)), BOTA * 1.28)
        zt, zf = -at, cp + .045; pf = [(zt, .72, .080), (zt + .025, .90, .105), (-.01, .92, .125), (.055, .95, .120), (.105, 1.05, .108), (zf - .055, 1.08, .098), (zf - .018, .92, .080), (zf, .58, .056)]
        c, s_ = super_(14, 2.6); P('bota').poe(*aneis(pe(np.array([np.c_[c * lg * w_, .020 + (s_ * .5 + .5) * a_, np.full(14, z)] for z, w_, a_ in pf]))), BOTA)
        so = [np.c_[c * lg * (w_ + .055), np.where(s_ > 0, .036, -.0), np.full(14, z + (.010 if z > 0 else -.008))] for z, w_, a_ in pf]; P('bota').poe(*aneis(pe(np.array(so))), SOLA)
        P('bota').poe(*aneis(pe(np.array([np.c_[c * lg * w_ * 1.05, .034 + (s_ * .5 + .5) * a_ * 1.02, np.full(14, z)] for z, w_, a_ in [(zf - .078, 1.075, .101), (zf - .055, 1.08, .098), (zf - .018, .92, .080), (zf + .006, .58, .056)]]))), BOTA * 1.10)
        P('bota').poe(*aneis(pe(tubo([V3(-lg * 1.02, .066, .045), V3(-lg * .72, .138, .040), V3(0, .152, .038), V3(lg * .72, .138, .040), V3(lg * 1.02, .066, .045)], [(.020, .009)] * 5, k=6, e=3, lado=V3(0, 0, 1)))), BOTA * 1.30); P('metal').poe(*caixa(pe(V3(sg * lg * .80, .118, .046)), (.012, .018, .018), gi), LATAO)
    # cinto, fivela, avental, bolsa
    P('couro').poe(*aneis(deitado([(cinto - .034, *[x + .012 for x in tronco(cinto - .03)]), (cinto - .030, *[x + .019 for x in tronco(cinto - .03)]), (cinto + .016, *[x + .019 for x in tronco(cinto)]), (cinto + .020, *[x + .010 for x in tronco(cinto)])], k=22, e=2.35)), COURO_E * 1.15)
    fz = sup(0, cinto, .022)[2]; P('metal').poe(*caixa(V3(0, cinto - .007, fz), (.038, .030, .010)), LATAO); P('couro').poe(*caixa(V3(0, cinto - .007, fz + .006), (.022, .016, .009)), COURO_E * .8)
    comp = (cinto - o['joelho']) * .52; pts = []
    for i, t in enumerate(np.linspace(0, 1, 6)):
        ln = []; larg = .84 + .06 * t
        for a in np.linspace(-larg, larg, 9): p = sup(a, cinto - .028, .020 + .012 * t + .010 * np.sin(np.pi * t)); p[1] = cinto - .028 - comp * t - .012 * np.cos(a * 1.4) * t; ln.append(p)
        pts.append(ln)
    F = np.array(pts); D = F - F * [1, 0, 1] * .045; an = np.concatenate([F, D[:, ::-1]], 1); P('couro').poe(*aneis(an), COURO * .92)
    for x_ in (-.70, .70): P('metal').poe(*esfera(sup(x_, cinto - .062, .036), V3(.010, .010, .006), 6, 3), LATAO)
    p = sup(1.25, cinto - .055, .048); P('couro').poe(*caixa(p, (.042, .052, .030), giro((0, 1, 0), 70)), COURO * 1.02); P('couro').poe(*caixa(p + V3(.004, .026, 0), (.046, .028, .035), giro((0, 1, 0), 70)), COURO * 1.22)
    # suspensório em X, na frente e nas costas
    y0, y1 = cinto + .010, alt(.955)
    for sg in (1, -1):
        for tras in (0, 1):
            pa = []; 
            for t in np.linspace(0, 1, 11):
                a = sg * (-.98 + (1.66) * t); y = y0 + (y1 - y0) * t; pa.append(sup(a + (np.pi - 2 * a if tras else 0), y, .009 + .003 * (sg > 0)))
            t_ = np.array(pa); la_ = V3(0, 0, 1) if not tras else V3(0, 0, -1)
            P('couro').poe(*aneis(tubo(t_, [(.007, .021)] * len(t_), k=6, e=4, lado=la_)), COURO)
        a = [sup(sg * .68, y1, .010), V3(sg * .118, alt(np.interp(.118, [o['tronco'][6][1], o['tronco'][5][1]], [1.0, .90])) - .002, .000), sup(np.pi - sg * .68, y1, .010)]; P('couro').poe(*aneis(tubo(bez(a[0], a[1] * 2 - (a[0] + a[2]) / 2, a[2], 7), [(.007, .021)] * 7, k=6, e=4, lado=V3(0, 1, 0))), COURO)
    P('metal').poe(*caixa(sup(0, y0 + (y1 - y0) * .59, .018) , (.020, .020, .007), giro((1, 0, 0), -8)), LATAO)
    # relógio atrás, no cinto
    rz = V3(.052, cinto - .098, sup(np.pi, cinto - .06, .030)[2] - .004); eix = V3(0, 0, 1)
    disco = lambda c, r, e, k=18: aneis(tubo([c + eix * e, c + eix * e * .6, c - eix * e * .6, c - eix * e], [r * .9, r, r, r * .9], k=k, e=2, lado=V3(1, 0, 0)))
    P('metal').poe(*disco(rz, .060, .014), LATAO * 1.05); P('metal').poe(*disco(rz - eix * .010, .049, .008), cor('#c2ad86')); P('brilho').poe(*esfera(rz - eix * .017, V3(.017, .017, .006), 10, 5), cor('#ff3524'))
    for k_ in range(12): a_ = k_ * np.pi / 6; P('couro').poe(*caixa(rz - eix * .0185 + V3(np.sin(a_), np.cos(a_), 0) * .040, (.0022, .006 if k_ % 3 else .009, .001), giro((0, 0, 1), -k_ * 30)), COURO_E * .6)
    P('metal').poe(*aneis(tubo([rz + V3(0, .058, 0), rz + V3(0, .085, .004)], [.007, .007], k=6)), LATAO)
    # martelo na cintura, do lado direito, por fora da perna
    ml = V3(-(tronco(cinto)[0] + .074), cinto - .055, .010); P('couro').poe(*caixa(ml + V3(.024, .018, 0), (.010, .034, .030)), COURO_E); dc = un(V3(-.10, -1, .06))
    P('martelo').poe(*aneis(tubo([ml + V3(0, .055, 0), ml, ml + dc * .15, ml + dc * .265, ml + dc * .278], [.016, .016, .017, .020, .014], k=8)), PAU)
    c = ml + V3(0, .058, 0); P('martelo').poe(*aneis(tubo([c + V3(0, 0, z) for z in (-.098, -.088, -.040, -.032, .032, .040, .088, .098)], [.033, .042, .042, .033, .033, .042, .042, .033], k=8, e=2.6, lado=V3(1, 0, 0), fase=np.pi / 8)), FERRO)

    # ---------------------------------------------------------- cabeça
    B_, Q_ = o['bochecha'], o['queixo']
    ca = [(0, .085 * Q_, .30, .04), (.035, .165 * Q_, .375, -.05), (.09, .235 * Q_, .405, -.17), (.17, .300 * (B_ + Q_) / 2, .415, -.27), (.26, .352 * B_, .418, -.345), (.36, .378 * (1 + B_) / 2, .412, -.40), (.47, .386, .408, -.44), (.60, .392, .405, -.465), (.72, .372, .370, -.455), (.83, .312, .295, -.40), (.92, .215, .195, -.295), (.98, .10, .085, -.15), (1.0, .03, .02, -.06)]
    def rosto(t): t = np.clip(t, 0, 1); w, zf, zb = interp(ca, t); return w * h, zf * h, zb * h
    def anel(t, k=28, e=2.35, fo=0, zf=None): w, f, b = rosto(t); f = f if zf is None else zf; cz = (f + b) / 2; c, s = super_(k, e); return np.c_[c * (w + fo), np.full(k, qx + t * h), cz + s * ((f - b) / 2 + fo)]
    P('rosto').poe(*aneis([anel(t) for t in (0, .035, .09, .17, .26, .36, .47, .60, .72, .83, .92, .98, 1.0)]), PELE)
    nz_ = np.array([(0, .400, .400), (-.030, .330, .398), (.030, .330, .398), (-.048, .275, .392), (.048, .275, .392), (0, .288, .468), (0, .246, .398), (0, .335, .430)]) * h + V3(0, qx, 0)
    P('rosto').poe(nz_, [(0, 1, 7), (0, 7, 2), (1, 3, 5), (1, 5, 7), (7, 5, 2), (2, 5, 4), (3, 6, 5), (5, 6, 4)], PELE)
    for sg in (1, -1): P('pele').poe(*esfera(V3(sg * .405 * h, qx + .355 * h, -.035 * h), V3(.028, .088, .058) * h, 10, 6, giro((0, 1, 0), sg * -22) @ giro((0, 0, 1), sg * -8)), PELE * .97)
    # cabelo: base sob as mechas
    cabeca = V3(0, qx + .56 * h, -.03 * h); rr = V3(.405, .455, .440) * h
    P('cabelo').poe(*aneis([anel(t, 24, 2.2, .022 * h, zf) for t, zf in ((.27, -.17 * h), (.36, -.10 * h), (.50, -.06 * h), (.60, .02 * h), (.72, .33 * h), (.80, .335 * h), (.90, .23 * h), (.98, .10 * h), (1.01, .03 * h))]), CABELO)
    def dir_(az, el): a, e = np.radians(az), np.radians(el); return V3(np.sin(a) * np.cos(e), np.sin(e), np.cos(a) * np.cos(e))
    def mecha(raiz, meio, ponta, larg, gros=.42):
        n = 6; p = bez(raiz, meio, ponta, n); pf = [.62, .98, 1.0, .80, .46, .03]; fora = un((raiz + ponta) / 2 - cabeca); v, f = aneis(tubo(p, [(larg * q * gros, larg * q) for q in pf], k=6, e=2, lado=fora)); t = np.r_[np.repeat(np.linspace(0, 1, n), 6), 0, 1][:, None]
        P('cabelo').poe(v, f, CABELO * (1 - t) + cor('#262a36') * t)
    def corre(az, e0, e1, larg, abre, torce=0, gros=.45):
        cv = o['cabelo']; A = cabeca + dir_(az, e0) * rr * .95; D = cabeca + dir_(az + torce, e1) * rr * (1 + abre * cv); K_ = cabeca + dir_(az + torce * .35, e0 * .42 + e1 * .58) * rr * (1.26 + abre * .18); mecha(A, K_, D, larg * h, gros)
    j = lambda a: rng.uniform(-a, a)
    for az in range(104, 260, 25): corre(az + j(4), 0, -56 + j(5), .115, .06 + j(.05), j(8), .36)                          # nuca
    for az in range(84, 280, 28): corre(az + j(4), 10, -36 + j(6), .125, .20 + j(.07), j(12), .40)                       # abaixo da bandana
    for az in range(48, 318, 30): corre(az + j(5), 70, 21 + j(4), .150, .30 + j(.08), 12 + j(12))                         # acima da bandana
    for az in range(62, 306, 27): corre(az + j(5), 46, 12 + j(3), .130, .13 + j(.04), j(10), .34)                         # junto à faixa, fecha o domo
    for az in range(5, 360, 45): corre(az + j(8), 88, 40 + j(6), .165, .10 + j(.04), 20 + j(10), .36)                      # coroa, rente
    for az, el, L_, l in ((-8, 66, .36, .125), (48, 60, .34, .120), (100, 58, .33, .125), (150, 62, .36, .130), (196, 50, .31, .125), (238, 60, .34, .125), (290, 60, .33, .120), (340, 82, .40, .120), (130, 84, .38, .125), (170, 34, .26, .115), (222, 30, .26, .110), (112, 34, .27, .115), (262, 36, .25, .110)):
        d = dir_(az + j(6), el + j(4)); r0_ = cabeca + d * rr * .93; vai = un(d * V3(.80, .75, .80) + V3(.72, .10, -.46)); L_ = L_ * (1 + j(.16)) * h * o['cabelo']       # tufos: saem do crânio todo e vão para o mesmo lado
        mecha(r0_, r0_ + d * L_ * .62, r0_ + vai * L_ + d * L_ * .12, l * h, .50)
    for sg in (1, -1):                                                                                              # costeleta, na frente da orelha
        mecha(cabeca + V3(sg * .36, .12, .17) * h, cabeca + V3(sg * .475, -.06, .20) * h, cabeca + V3(sg * .400, -.30 - .03 * sg, .20) * h, .070 * h)
        mecha(cabeca + V3(sg * .30, .22, .26) * h, cabeca + V3(sg * .500, .10, .28) * h, cabeca + V3(sg * .430, -.13, .27) * h, .075 * h)
    # franja: grossa, jogada para um lado, pontas em alturas diferentes
    for x, px, py, pz, l in ((-.20, -.330, -.010, .345, .092), (-.12, -.205, -.040, .428, .098), (-.03, -.070, .035, .462, .094), (.05, .075, -.030, .458, .104), (.13, .215, .020, .425, .098), (.21, .335, -.015, .340, .090)):
        mecha(cabeca + V3(x * .8, .43, .12) * h, cabeca + V3((x + px) / 2 * 1.2, .34, .56) * h, cabeca + V3(px, py, pz) * h, l * h, .36)
    mecha(cabeca + V3(.02, .46, .02) * h, cabeca + V3(.08, .50, .46) * h, cabeca + V3(-.14, .16, .50) * h, .080 * h, .34)
    # bandana: faixa inclinada, nó atrás e duas pontas
    def faixa(y, fo): a = anel(.665 + y, 26, 2.25, fo * h); a[:, 1] += (a[:, 2]) * .16; return a
    P('bandana').poe(*aneis([faixa(-.062, .034), faixa(-.056, .062), faixa(0, .072), faixa(.056, .062), faixa(.062, .030)]), BAND)
    nz = rosto(.62)[2] - .100 * h; nn = V3(0, qx + .585 * h, nz); P('bandana').poe(*esfera(nn, V3(.088, .078, .062) * h, 10, 6), BAND * 1.18)
    for sg in (1, -1):
        for pt, la_ in ((V3(sg * .27, -.36, -.13), .115), (V3(sg * .33, -.02, -.08), .085)):
            p = bez(nn, nn + pt * h * V3(.75, .15, 1.2), nn + pt * h * o['cabelo'], 6); P('bandana').poe(*aneis(tubo(p, [(.010 * h, la_ * h * q) for q in (.35, .85, 1.1, 1.05, .70, .06)], k=6, e=2.5, lado=V3(0, 0, 1))), BAND * (1.10 if pt[1] < 0 else .95))
    return L, dict(h=h, qx=qx, zf=rosto(.42)[1])

# ------------------------------------------------------------------ gravar (posição, normal com quina viva, cor)
def quina(v, f, ang):
    n = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]]); a = np.linalg.norm(n, axis=1, keepdims=True); n1 = n / (a + 1e-12); viz = [[] for _ in v]; [viz[q].append(i) for i, t in enumerate(f) for q in t]; c = np.cos(np.radians(ang)); N = np.zeros((len(f), 3, 3))
    for i, t in enumerate(f):
        for k, q in enumerate(t): z = np.array(viz[q]); z = z[n1[z] @ n1[i] > c]; N[i, k] = un(n[z].sum(0))
    return N
def gravar(L, arq):
    b, vw, ac, ms, nn = b'', [], [], [], []
    def add(a, ct, tp):
        nonlocal b; d = a.tobytes(); vw.append(dict(buffer=0, byteOffset=len(b), byteLength=len(d))); b += d + b'\0' * (-len(d) % 4); ac.append(dict(bufferView=len(vw) - 1, componentType=ct, count=len(a), type=tp, min=a.min(0).tolist(), max=a.max(0).tolist())); return len(ac) - 1
    tri = {}
    for q, p in L.items():
        if q == '_': continue
        v, f, c = np.vstack(p.v), np.vstack(p.f), np.vstack(p.c); ar = np.linalg.norm(np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]]), axis=1); f = f[ar > 1e-9]; tri[q] = len(f)
        N = quina(v, f, {'rosto': 80, 'pele': 75, 'luva': 70, 'cabelo': 50, 'camisa': 38, 'manga': 38, 'calca': 38}.get(q, 42)); var = 1 + np.random.default_rng(3).uniform(-.035, .035, len(f))[:, None, None] * (q not in ('rosto', 'pele'))
        ms.append(dict(name=q, primitives=[dict(attributes=dict(POSITION=add(v[f].reshape(-1, 3).astype('<f4'), 5126, 'VEC3'), NORMAL=add(N.reshape(-1, 3).astype('<f4'), 5126, 'VEC3'), COLOR_0=add(np.clip(c[f] * var, 0, 1).reshape(-1, 3).astype('<f4'), 5126, 'VEC3')))])); nn.append(dict(name=q, mesh=len(ms) - 1))
    G = dict(asset=dict(version='2.0', copyright='Mãos e esqueleto: Quaternius, Universal Base Characters (CC0)'), scene=0, scenes=[dict(nodes=list(range(len(nn))))], nodes=nn, meshes=ms, accessors=ac, bufferViews=vw, buffers=[dict(byteLength=len(b))]); js = json.dumps(G).encode(); js += b' ' * (-len(js) % 4)
    open(arq, 'wb').write(struct.pack('<4sII', b'glTF', 2, 28 + len(js) + len(b)) + struct.pack('<I4s', len(js), b'JSON') + js + struct.pack('<I4s', len(b), b'BIN\0') + b); return tri
info = {}
for q in sys.argv[3:] or 'ABC':
    L, i = montar(OP[q]); t = gravar(L, f'{sys.argv[2]}/op_{q}.glb'); info[q] = i; print(q, 'cabeça 1/%.2f' % (H / i['h']), 'triângulos', sum(t.values()), t)
json.dump(info, open(sys.argv[2] + '/op.json', 'w'))
