# Acessórios em peças separadas, moldados sobre a roupa pronta. Azulejos de uma textura pequena só (montar_cor.py).
AZ = dict(couro=(0, 0), escuro=(1, 0), latao=(2, 0), aco=(3, 0), madeira=(0, 1), pano=(1, 1), mostrador=(2, 1), luva=(3, 1))
def uvs(q, tile): q = np.asarray(q, float); a = AZ[tile]; return (np.clip(q, .02, .98) + a) * V3(.25, .5)[:2]
rig = lambda n, osso: np.eye(len(J))[np.full(n, ix[osso])]
def tri(*nomes): return np.vstack([M[k]['P'][M[k]['F']] for k in nomes])
def raio(O, D, T, longe=True):
    a = T[:, 0]; e1 = T[:, 1] - a; e2 = T[:, 2] - a; out = np.full(len(O), np.nan)
    for i, (o, d) in enumerate(zip(O, D)):
        h = np.cross(d, e2); det = (e1 * h).sum(1); ok = abs(det) > 1e-12; iv = np.where(ok, 1 / np.where(ok, det, 1), 0); s = o - a; u = (s * h).sum(1) * iv; q = np.cross(s, e1); v = q @ d * iv; t = (e2 * q).sum(1) * iv; k = ok & (u >= -1e-6) & (v >= -1e-6) & (u + v <= 1 + 1e-6) & (t > 1e-5)
        if k.any(): out[i] = t[k].max() if longe else t[k].min()
    return out
def pesos_de(P, *nomes):
    A = np.vstack([M[k]['P'] for k in nomes]); W = np.vstack([M[k]['W'] for k in nomes]); d, i = cKDTree(A).query(P, 6); w = 1 / (d + .004); w /= w.sum(1, keepdims=True); return (W[i] * w[..., None]).sum(1)
def facetada(P, F, uv, W):       # vértice por face: quina viva
    F = np.asarray(F); i = F.ravel(); P = np.asarray(P)[i]; return dict(P=P, F=np.arange(len(i)).reshape(-1, 3), U=np.asarray(uv)[i], W=np.asarray(W)[i], N=np.repeat(un_(np.cross(P[1::3] - P[::3], P[2::3] - P[::3])), 3, 0))
un_ = lambda a: a / (np.linalg.norm(a, axis=-1, keepdims=True) + 1e-12)
def caixa(c, ex, ey, ez, tile, osso, bis=.18, topo=1.):
    """caixa com quina chanfrada; ex/ey/ez = meio-eixos."""
    c, ex, ey, ez = map(np.asarray, (c, ex, ey, ez)); L = []
    for s, k in ((-1, 1.), (1, topo)):
        for a, b_ in ((-1, -1 + bis), (-1 + bis, -1), (1 - bis, -1), (1, -1 + bis), (1, 1 - bis), (1 - bis, 1), (-1 + bis, 1), (-1, 1 - bis)): L.append(c + ex * a * k + ey * b_ * k + ez * s)
    P = np.array(L); F = [(0, k + 1, k) for k in range(1, 7)] + [(8, 8 + k, 9 + k) for k in range(1, 7)]
    for k in range(8): n = (k + 1) % 8; F += [(k, n, 8 + n), (k, 8 + n, 8 + k)]
    q = P - c; uv = np.c_[(q @ ex / (ex @ ex) + (q @ ez) / (ez @ ez) * .3) * .35 + .5, (q @ ey / (ey @ ey)) * .42 + .5]; F = np.array(F)
    if np.cross(ex, ey) @ ez < 0: F = F[:, ::-1]
    return facetada(P, F, uvs(uv, tile), rig(16, osso) if isinstance(osso, str) else np.repeat(osso[None], 16, 0))
def torno(c, eixo, perfil, n, tile, osso, liso=True, sx=1.):
    """perfil [(avanço no eixo, raio)] girado."""
    eixo = un(np.asarray(eixo, float)); u = un(np.cross(eixo, V3(0, 1, 0) if abs(eixo[1]) < .9 else V3(0, 0, 1))); v = np.cross(eixo, u); a = np.arange(n + 1) / n * 2 * np.pi; P, U = [], []
    for k, (t, q) in enumerate(perfil): P += [np.asarray(c) + eixo * t + (u * np.cos(x) * sx + v * np.sin(x)) * q for x in a]; U += [(.5 + .45 * np.cos(x) * min(1, q / max(p[1] for p in perfil)), .5 + .45 * np.sin(x) * min(1, q / max(p[1] for p in perfil))) if tile == 'mostrador' else (x / 2 / np.pi, k / max(1, len(perfil) - 1)) for x in a]
    F = []; m = n + 1
    for k in range(len(perfil) - 1):
        for i in range(n): A, B, C_, D = k * m + i, k * m + i + 1, (k + 1) * m + i + 1, (k + 1) * m + i; F += [(A, B, C_), (A, C_, D)]
    F = np.array(F); P = np.array(P); q = P[F].mean(1) - (np.asarray(c) + eixo * (perfil[0][0] - .004)); F = F if (np.cross(P[F[:, 1]] - P[F[:, 0]], P[F[:, 2]] - P[F[:, 0]]) * q).sum() > 0 else F[:, ::-1]; W = rig(len(P), osso) if isinstance(osso, str) else np.repeat(osso[None], len(P), 0); a_ = np.linalg.norm(np.cross(P[F[:, 1]] - P[F[:, 0]], P[F[:, 2]] - P[F[:, 0]]), axis=1); F = F[a_ > 1e-10]; U = uvs(U, tile)
    return dict(P=P, F=F, U=U, W=W, N=normais(P, F)) if liso else facetada(P, F, U, W)
def bloco(c, ex, ey, ez, tile, osso):
    P = np.array([c + ex * a + ey * b_ + ez * d for a in (-1, 1) for b_ in (-1, 1) for d in (-1, 1)]); F = np.array([(0, 1, 3), (0, 3, 2), (4, 6, 7), (4, 7, 5), (0, 4, 5), (0, 5, 1), (2, 3, 7), (2, 7, 6), (1, 5, 7), (1, 7, 3)])
    if np.cross(ex, ey) @ ez < 0: F = F[:, ::-1]
    return facetada(P, F, uvs(np.c_[(P - c) @ ex / (ex @ ex) * .3 + .5, (P - c) @ ey / (ey @ ey) * .3 + .5], tile), rig(8, osso) if isinstance(osso, str) else np.repeat(osso[None], 8, 0))
def quadro(c, ex, ey, ez, e_, tile, osso):      # fivela: quatro barras
    c, ex, ey, ez = map(np.asarray, (c, ex, ey, ez)); a, b_ = un(ex), un(ey); X, Y = np.linalg.norm(ex), np.linalg.norm(ey)
    return [bloco(c + a * (X - e_) * s, a * e_, ey, ez, tile, osso) for s in (1, -1)] + [bloco(c + b_ * (Y - e_) * s, ex * .9, b_ * e_, ez * .9, tile, osso) for s in (1, -1)]
def fita(G, larg, esp, tile, W=None, colar=None, u_rep=1.):
    """tira grossa por pontos G com normais; colar(P) devolve ponto e normal na superfície."""
    G = np.asarray(G, float); tg = un_(np.gradient(G, axis=0)); _, N = colar(G); lat = un_(np.cross(N, tg)); q = [colar(G + lat * larg / 2 * s) for s in (1, 0, -1)]
    fora = [p + n * esp for p, n in q]; base = [p - n * .006 for p, n in q]; n = len(G); s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(G, axis=0), axis=1))]; s /= s[-1]
    P = np.vstack([base[0], fora[0], fora[1], fora[2], base[2]]); u = np.vstack([np.c_[(s * u_rep) % 1 * .96 + .02, np.full(n, v)] for v in (.0, .06, .5, .94, 1.)]); F = []
    for k in range(4):
        for i in range(n - 1): A, B, C_, D = k * n + i, k * n + i + 1, (k + 1) * n + i + 1, (k + 1) * n + i; F += [(A, C_, B), (A, D, C_)]
    F = np.array(F); fn = np.cross(P[F[:, 1]] - P[F[:, 0]], P[F[:, 2]] - P[F[:, 0]]); mid = np.vstack([q[1][1]] * 5)[F[:, 0]]
    if (fn * mid).sum() < 0: F = F[:, ::-1]
    return dict(P=P, F=F, U=uvs(u, tile), W=pesos_de(P, 'camisa') if W is None else np.repeat(W[None], len(P), 0), N=normais(P, F))
def spline(K, n):
    K = np.asarray(K, float); s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(K, axis=0), axis=1))]; from scipy.interpolate import PchipInterpolator, CubicSpline
    return CubicSpline(s, K)(np.linspace(0, s[-1], n))
wp = np.eye(len(J))[ix['pelvis']]

# ---------------------------------------------------------------- X de couro
TC = tri('camisa', 'cinto'); C_ = M['camisa']['P']; zm = (C_[abs(C_[:, 0]) < .08][:, 2].max() + C_[abs(C_[:, 0]) < .08][:, 2].min()) / 2; yo = p1[ix['upperarm_l'], 1]; topo_o = C_[(abs(abs(C_[:, 0]) - .105) < .02)][:, 1].max(); yc = cq + .002
def colar(P):
    P = np.asarray(P, float); I = np.c_[P[:, 0] * .55, np.clip(P[:, 1], cq - .02, yo - .06), np.full(len(P), zm)]; D = un_(P - I); t = raio(I, D, TC); ruim = np.isnan(t); t[ruim] = np.linalg.norm(P - I, axis=1)[ruim]; X = I + D * t[:, None]
    e_ = .012; a = un_(np.cross(D, V3(0, 1, 0) + D[:, [2, 0, 1]] * .3)); b_ = np.cross(D, a); ts = [raio(I, un_(D + k * e_ / t[:, None]), TC) for k in (a, -a, b_, -b_)]; Xs = [I + un_(D + k * e_ / t[:, None]) * np.where(np.isnan(z), t, z)[:, None] for k, z in zip((a, -a, b_, -b_), ts)]; N = un_(np.cross(Xs[0] - Xs[1], Xs[2] - Xs[3])); N *= np.sign((N * D).sum(1))[:, None]; return X, un_(N * .5 + D * .5)
fz = C_[:, 2].max(); bz = C_[:, 2].min(); yx = cq + (topo_o - cq) * .50; tiras = []; pecas_l = []
for s in (1, -1):
    K = [(-s * .150, yc - .01, bz * .7 + zm * .3), (-s * .085, yc + (yx - yc) * .5, bz), (0, yx + .02, bz), (s * .075, topo_o - .10, bz), (s * .112, topo_o - .01, zm - .05), (s * .112, topo_o + .01, zm), (s * .100, topo_o - .07, fz * .9), (0, yx, fz + .01), (-s * .085, yc + (yx - yc) * .5, fz + .02), (-s * .150, yc - .01, fz * .75)]
    g_ = spline(K, 60); g_ = colar(g_)[0]
    for _ in range(3): g_[1:-1] = g_[1:-1] * .5 + (g_[2:] + g_[:-2]) * .25
    g_ = spline(g_[::4], 30); tiras.append(fita(g_, .040, .009 + (.003 if s < 0 else 0), 'couro', colar=colar, u_rep=3.))
    for pt in ((s * .088, topo_o - .085, fz), (s * .085, topo_o - .10, bz)):
        X, N = colar(np.array([pt])); X, N = X[0], N[0]; tg = un(V3(-s * .75, -.9, 0)); tg = un(tg - N * (tg @ N)); w_ = pesos_de(X[None], 'camisa')[0]; pecas_l += quadro(X + N * .014, un(np.cross(N, tg)) * .027, tg * .021, N * .005, .0055, 'latao', w_)
X, N = colar(np.array([(0, yx, fz)])); N = un(N[0]); w_ = pesos_de(X, 'camisa')[0]; u_ = un(V3(1, 1, 0) - N * (V3(1, 1, 0) @ N)); pecas_l += quadro(X[0] + N * .019, u_ * .025, np.cross(N, u_) * .025, N * .005, .0065, 'latao', w_)
# ---------------------------------------------------------------- fivela, avental, bolsa
TT = tri('camisa', 'cinto', 'calca'); fr = lambda x_, y_: raio(np.array([[x_, y_, zm]]), np.array([[0, 0, 1.]]), TT)[0] + zm
zb = fr(0, cq); pecas_l += quadro(V3(0, cq, zb + .008), V3(.037, 0, 0), V3(0, .031, 0), V3(0, 0, .006), .0075, 'latao', wp) + [caixa(V3(.002, cq, zb + .012), V3(.028, 0, 0), V3(0, .0035, 0), V3(0, 0, .004), 'latao', wp, .3)]
nx, ny = 9, 7; ya, yb = cq - .022, cq - .245; X_ = np.linspace(-1, 1, nx); Y_ = np.linspace(0, 1, ny); Pz = np.zeros((ny, nx)); Px = np.zeros((ny, nx))
for i, t in enumerate(Y_):
    for k, x_ in enumerate(X_): Px[i, k] = x_ * (.135 + .022 * t); z = fr(Px[i, k], ya + (yb - ya) * t); Pz[i, k] = zm + .05 if np.isnan(z) else z
Pz = np.maximum.accumulate(Pz * 1., 0) * .75 + .25 * Pz.max(0); Pz[0] = [fr(x_ * .135, ya) for x_ in X_]
for _ in range(2): Pz[1:, 1:-1] = np.maximum(Pz[1:, 1:-1], (Pz[1:, :-2] + Pz[1:, 2:]) / 2)
Pz += .010 + .012 * Y_[:, None]; g3 = np.dstack([Px, np.repeat((ya + (yb - ya) * Y_)[:, None], nx, 1) - .010 * (1 - X_ ** 2) * Y_[:, None], Pz]); fr3 = g3.reshape(-1, 3); tr3 = fr3 - V3(0, 0, .010); P = np.vstack([fr3, tr3]); F = []
for i in range(ny - 1):
    for k in range(nx - 1): A, B, C2, D = i * nx + k, i * nx + k + 1, (i + 1) * nx + k + 1, (i + 1) * nx + k; F += [(A, D, C2), (A, C2, B)]
bd = [(i, i + 1) for i in range(nx - 1)] + [(i * nx + nx - 1, (i + 1) * nx + nx - 1) for i in range(ny - 1)] + [((ny - 1) * nx + i + 1, (ny - 1) * nx + i) for i in reversed(range(nx - 1))] + [((i + 1) * nx, i * nx) for i in reversed(range(ny - 1))]; o_ = nx * ny
for a, b_ in bd: F += [(a, b_, b_ + o_), (a, b_ + o_, a + o_)]
uv = np.tile(np.dstack([np.repeat((X_ * .5 + .5)[None], ny, 0), np.repeat((1 - Y_)[:, None], nx, 1)]).reshape(-1, 2), (2, 1)); W = pesos_de(P, 'calca'); W = .55 * W + .45 * wp; avental = dict(P=P, F=np.array(F), U=uvs(uv, 'escuro'), W=W); avental['N'] = normais(P, avental['F'])
for x_, i in ((-.80, 0), (.80, 0), (-.80, 6), (.80, 6)): k = np.argmin(abs(X_ - x_)); c_ = g3[i, k] + V3(0, -.018 if i == 0 else .018, .003); pecas_l.append(torno(c_, (0, 0, 1), [(-.003, .0085), (.004, .007), (.006, 0)], 7, 'latao', avental['W'][i * nx + k]))
lad = lambda s, y_, z_: raio(np.array([[0, y_, z_]]), np.array([[s, 0, 0.]]), TT)[0]
xb = lad(1, cq - .05, zm + .02); bolsa = [caixa(V3(xb + .030, cq - .085, zm + .045), V3(0, 0, .058), V3(0, .066, 0), V3(.034, 0, 0), 'couro', wp, .25, .86), caixa(V3(xb + .044, cq - .050, zm + .045), V3(0, 0, .063), V3(0, .038, 0), V3(.028, 0, 0), 'escuro', wp, .25, .9), caixa(V3(xb + .073, cq - .082, zm + .045), V3(0, 0, .009), V3(0, .010, 0), V3(.004, 0, 0), 'latao', wp, .3)]
# ---------------------------------------------------------------- martelo na cintura, por fora da perna direita
xm = -max(lad(-1, y_, zm) for y_ in np.linspace(cq - .30, cq, 7)) - .050; cm = V3(xm, cq - .085, zm - .005); eh = un(V3(.10, .98, .14)); ec = un(np.cross(V3(1, 0, 0), eh)); martelo = [torno(cm - eh * .285, eh, [(0, 0), (.0, .015), (.03, .0165), (.18, .0135), (.325, .0125)], 8, 'madeira', wp), torno(cm - ec * .085, ec, [(0, 0), (0, .036), (.009, .043), (.050, .043), (.058, .033), (.112, .033), (.120, .043), (.161, .043), (.170, .036), (.170, 0)], 8, 'aco', wp, False), torno(cm + eh * .038, eh, [(0, .0135), (.010, .0135), (.012, 0)], 8, 'madeira', wp)]
martelo.append(caixa(cm + V3(.020, .008, 0) - eh * .045, V3(.030, 0, 0), eh * .011, V3(0, 0, .022), 'couro', wp, .3))
# ---------------------------------------------------------------- relógio atrás, no cinto
tras = lambda x_, y_: zm - raio(np.array([[x_, y_, zm]]), np.array([[0, 0, -1.]]), TT)[0]
xr, yr = .030, cq - .112; zr = min(tras(xr + a, yr + b_) for a in (-.04, 0, .04) for b_ in (-.045, 0, .045)) - .004; cr_ = V3(xr, yr, zr); pt = V3(0, 0, -1)
relogio = [torno(cr_, pt, [(0, 0), (0, .054), (.006, .064), (.016, .064), (.021, .057), (.017, .051)], 20, 'latao', wp), torno(cr_, pt, [(.0165, .0515), (.0170, .0)], 20, 'mostrador', wp), torno(cr_ + V3(0, .068, -.010), (0, 1, 0), [(-.008, .008), (.008, .008), (.010, 0)], 8, 'latao', wp)]
for y_, q in ((yr + .088, .013), (cq - .012, .009)): a = np.arange(6) / 6 * 2 * np.pi; relogio += [bloco(V3(xr + np.cos(x) * q, y_ + np.sin(x) * q, zr - .014), un(V3(np.cos(x), np.sin(x), 0)) * .0042, un(V3(-np.sin(x), np.cos(x), 0)) * q * .62, V3(0, 0, .0045), 'latao', wp) for x in a]
brilho = torno(cr_, pt, [(.0172, .015), (.0225, .012), (.025, 0)], 10, 'latao', wp)
# ---------------------------------------------------------------- luva marrom na esquerda dele
me = M['mao_e']; xh = p1[ix['hand_l'], 0]; cx = me['P'][me['F']].mean(1)[:, 0]; luva = so_faces(me, cx > xh - .060); M['mao_e'] = so_faces(me, cx <= xh - .040); luva['P'] = luva['P'] + normais(luva['P'], luva['F']) * .0035; d = luva['P'] - p1[ix['hand_l']]; luva['U'] = uvs(np.c_[(d[:, 0] * 4) % 1, (d[:, 2] * 4 + .5) % 1], 'luva'); luva['N'] = normais(luva['P'], luva['F'])
an = M['mao_e']['P']; ra = lambda x_: (lambda q: ((q.min(0) + q.max(0)) / 2, (q.max(0) - q.min(0))[1:].max() / 2))(an[abs(an[:, 0] - x_) < .02]); (c0, r0), (c1_, r1) = ra(xh - .035), ra(xh - .095); ek = un(V3(xh - .035, *c0[1:]) - V3(xh - .095, *c1_[1:])); L_ = .072
punho = torno(V3(xh - .098, *c1_[1:]), ek, [(.004, r1 * .92), (0, r1 + .014), (.012, r1 + .016), (.018, r1 + .010), (.060, r0 + .015), (.092, r0 + .013), (.092, r0 * .8)], 14, 'luva', np.eye(len(J))[ix['lowerarm_l']])
# ---------------------------------------------------------------- bandana: faixa, nó e duas pontas
TH = tri('cabeca', 'touca'); hb = p1[ix['Head']]; ch = M['touca']['P']; meio = V3(0, 0, (ch[:, 2].max() + ch[:, 2].min()) / 2); yf, yt = bfr, btr; na = 32; faixa = []
def anel(yoff, a): z_ = np.cos(a); y_ = (yf + yt) / 2 + (yf - yt) / 2 * z_ + yoff; O = np.c_[a * 0, y_, a * 0 + meio[2]]; D = np.c_[np.sin(a), a * 0, z_]; t = raio(O, D, TH); t = np.where(np.isnan(t), np.nanmean(t), t); return O, D, t
a = np.arange(na + 1) / na * 2 * np.pi; O, D, t1 = anel(.026, a); O2, _, t2 = anel(-.026, a); O3, _, t3 = anel(0, a); t_ = np.maximum(np.maximum(t1, t2), t3)
for _ in range(2): t_ = np.maximum(t_, (np.roll(t_[:-1], 1)[np.r_[0:na, 0]] + np.roll(t_[:-1], -1)[np.r_[0:na, 0]]) / 2)
P = np.vstack([O + D * (np.maximum(t1, t_ - .012) + .002)[:, None], O + D * (np.maximum(t1, t_ - .010) + .010)[:, None], O3 + D * (t_ + .013)[:, None], O2 + D * (np.maximum(t2, t_ - .010) + .010)[:, None], O2 + D * (np.maximum(t2, t_ - .012) + .002)[:, None]]); m = na + 1; F = []
for k in range(4):
    for i in range(na): A, B, C2, D_ = k * m + i, k * m + i + 1, (k + 1) * m + i + 1, (k + 1) * m + i; F += [(A, D_, C2), (A, C2, B)]
F = np.array(F); uv = np.vstack([np.c_[(a / 2 / np.pi * 4) % 1, a * 0 + v] for v in (1, .9, .5, .1, 0)]); faixa = dict(P=P, F=F, U=uvs(uv, 'pano'), W=rig(len(P), 'Head')); faixa['N'] = normais(P, F)
no_ = O3[na // 2] + V3(0, 0, -1) * (t_[na // 2] + .020)
def folha(c, d, comp, larg, curva, n=7):      # ponta de pano: folha com vinco no meio e espessura
    d = un(np.asarray(d, float)); lat = un(np.cross(d, V3(0, 0, -1))); f = np.cross(lat, d); f = f if f[2] < 0 else -f; t = np.linspace(0, 1, n); w = larg * np.sin(np.pi * np.clip(t * .80 + .16, 0, 1)) ** .9; w[-1] = .002; P = []
    for sg in (1, -1):
        for q in (-1, -.5, 0, .5, 1): P += [c + d * comp * x + lat * q * w[i] / 2 + f * (curva * np.sin(x * 2.4) + .010 * (1 - abs(q)) * np.sin(np.pi * x) + sg * .0035 * (1 - abs(q) * .8)) + V3(0, -.03 * x * x, 0) for i, x in enumerate(t)]
    F = []; u = [(x, .5 + q * .45) for _ in (0, 1) for q in (-1, -.5, 0, .5, 1) for x in t]
    for g_ in (0, 1):
        for k in range(4):
            for i in range(n - 1): b0 = g_ * 5 * n; A, B, C2, D = b0 + k * n + i, b0 + k * n + i + 1, b0 + (k + 1) * n + i + 1, b0 + (k + 1) * n + i; F += [(A, B, C2), (A, C2, D)] if g_ == 0 else [(A, C2, B), (A, D, C2)]
    P = np.array(P); F = np.array(F); fn = np.cross(P[F[:, 1]] - P[F[:, 0]], P[F[:, 2]] - P[F[:, 0]])[:4 * (n - 1) * 2]
    if (fn @ f).sum() < 0: F = F[:, ::-1]
    return dict(P=P, F=F, U=uvs(np.array(u), 'pano'), W=rig(len(P), 'Head'), N=normais(P, F, np.arange(len(P))))
bandana = [faixa, torno(no_ - V3(.026, 0, 0), (1, 0, 0), [(0, 0), (.002, .017), (.016, .025), (.036, .025), (.050, .017), (.052, 0)], 9, 'pano', 'Head')]
for s in (1, -1): bandana += [folha(no_ + V3(s * .010, -.004, .004), (s * .62, -.80, -.16), .185 if s > 0 else .165, .088, .020), folha(no_ + V3(s * .012, .004, .002), (s * .96, .20, -.10), .095, .066, .012, 6)]
# ---------------------------------------------------------------- remendo no joelho direito
kx, ky = p1[ix['calf_r'], 0] - .010, p1[ix['calf_r'], 1] + .055; n = 6; g_ = np.linspace(-1, 1, n); GX, GY = np.meshgrid(g_, g_); TL = tri('calca'); O = np.c_[kx + GX.ravel() * .052 * (1 + .06 * np.sin(GY.ravel() * 4)), ky + GY.ravel() * .060 * (1 + .06 * np.cos(GX.ravel() * 5)) + GX.ravel() * .008, np.full(n * n, p1[ix['calf_r'], 2])]; t = raio(O, np.tile([[0, 0, 1.]], (n * n, 1)), TL); P = O + np.c_[t * 0, t * 0, t + .013]; F = []
for i in range(n - 1):
    for k in range(n - 1): A, B, C2, D = i * n + k, i * n + k + 1, (i + 1) * n + k + 1, (i + 1) * n + k; F += [(A, B, C2), (A, C2, D)]
P2 = P.reshape(n, n, 3); P2[[0, -1]] -= V3(0, 0, .005); P2[:, [0, -1]] -= V3(0, 0, .005); P = P2.reshape(-1, 3); F = np.array(F); rem = dict(P=P, F=F, U=uvs(np.c_[GX.ravel() * .5 + .5, GY.ravel() * .5 + .5], 'escuro'), W=pesos_de(P, 'calca'), N=normais(P, F))
M['luva'] = juntar([luva, punho]); M['couro'] = juntar(tiras + [avental] + bolsa + [rem]); M['metal'] = juntar(pecas_l); M['bandana'] = juntar(bandana); M['relogio'] = juntar(relogio); M['martelo'] = juntar(martelo); M['brilho'] = brilho
