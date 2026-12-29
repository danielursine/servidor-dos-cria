GROSSO = {0: 1.13, 1: 1.12}      # braço (eixo x) e perna (eixo y)
SOBR = .022
# Escultura por cima da proporção (executado dentro de corpo.py). Y = pontos, vc/vo/vs = corpo, olhos, sobrancelha.
def norm_(q, passadas=6):
    r = np.zeros_like(q); f_ = np.cross(q[Fv[:, 1]] - q[Fv[:, 0]], q[Fv[:, 2]] - q[Fv[:, 0]]); [np.add.at(r, Fv[:, a], f_) for a in range(3)]
    for _ in range(passadas): r = .4 * r + .6 * (M @ r)
    return r / (np.linalg.norm(r, axis=1, keepdims=True) + 1e-12)
pos = lambda q: p1[ix[q]]
W_ = lambda *q: Wv[:, [ix[k] for k in q]].sum(1)
def suave(w, k=8):
    for _ in range(k): w = .5 * w + .5 * (M @ w)
    return w
# ---- tronco: barril gordinho com barriga jovem (alta e redonda), em vez de peito de herói e cintura fina
tab = np.array([[.76, .165, .100, .140], [.82, .196, .118, .168], [.88, .209, .152, .176], [.94, .216, .194, .162], [1.00, .218, .216, .146], [1.06, .214, .210, .137], [1.13, .208, .184, .138], [1.20, .200, .152, .142], [1.27, .180, .122, .134], [1.35, .110, .080, .100]])
wl, fr, tr_ = [np.interp(Y[:, 1], tab[:, 0], tab[:, k]) for k in (1, 2, 3)]
z0 = (fr - tr_) / 2; dz = (fr + tr_) / 2
ex = 2.35
f_ = (np.abs(Y[:, 0] / wl) ** ex + np.abs((Y[:, 2] - z0) / dz) ** ex) ** (1 / ex)
alvo = np.c_[Y[:, 0] / np.maximum(f_, .05), Y[:, 1], z0 + (Y[:, 2] - z0) / np.maximum(f_, .05)]
q = suave(vc * W_('pelvis', 'spine_01', 'spine_02', 'spine_03') ** 1.5) * sm(.76, .92, Y[:, 1]) * sm(1.33, 1.22, Y[:, 1]) * sm(.12, .32, f_) * .9
Y += (alvo - Y) * q[:, None]
# ---- membros: grossos e macios, medidos a partir do eixo de cada um
def membro(w, eixo, raios, forca):
    k = [a_ for a_ in range(3) if a_ != eixo]; m = w > .5; t = Y[:, eixo]; bi = np.linspace(t[m].min(), t[m].max(), 26); cen = []
    for a_, c_ in zip(bi[:-1], bi[1:]): z_ = Y[m & (t >= a_) & (t <= c_)][:, k]; cen.append((z_.min(0) + z_.max(0)) / 2 if len(z_) > 5 else [np.nan] * 2)
    cen = np.array(cen); mb = (bi[1:] + bi[:-1]) / 2; bom = ~np.isnan(cen[:, 0]); ce = np.stack([np.interp(t, mb[bom], np.convolve(np.pad(cen[bom, a_], 2, 'edge'), np.ones(5) / 5, 'valid')) for a_ in (0, 1)], 1)
    d = Y[:, k] - ce; r = np.hypot(*d.T); ra = np.array(raios); u = np.argsort(ra[:, 0]); R_ = np.interp(t, ra[u, 0], ra[u, 1]) * GROSSO[eixo]; G_ = suave(w.copy(), 4) * forca * np.interp(t, ra[u, 0], ra[u, 2])
    Y[:, k] = ce + d * (1 + (R_ / np.maximum(r, .01) - 1) * G_)[:, None]
for s_, sg in (('l', 1), ('r', -1)):
    om, co, pu = [abs(pos(q_ + s_)[0]) for q_ in ('upperarm_', 'lowerarm_', 'hand_')]
    membro(vc * W_('upperarm_' + s_, 'lowerarm_' + s_), 0, [(sg * x_, r_, g_) for x_, r_, g_ in ((om - .03, .104, .3), (om + .03, .101, 1), (om + .09, .090, 1), (co - .04, .074, 1), (co + .01, .071, 1), (co + .06, .078, 1), (co + .10, .074, 1), (pu - .05, .058, 1), (pu - .01, .049, .6), (pu + .02, .048, 0))], .85)
    co, jo, to = [pos(q_ + s_)[1] for q_ in ('thigh_', 'calf_', 'foot_')]
    membro(vc * W_('thigh_' + s_, 'calf_' + s_), 1, [(co + .02, .140, 0), (co - .07, .134, .7), (co - .16, .124, 1), (jo + .09, .102, 1), (jo + .01, .086, 1), (jo - .10, .092, 1), (jo - .17, .084, 1), (to + .10, .072, 1), (to + .03, .062, 1), (to, .06, 0)], .85)
for _ in range(5): Y += .5 * (suave(lisa.copy(), 2) )[:, None] * (M @ Y - Y)
nn_ = norm_(Y)
def forma(c, r, q): Y[:] = Y + nn_ * (vc * bola(Y, c, r) * q)[:, None]
for s_, sg in (('l', 1), ('r', -1)):
    om, co, qu, jo = pos('upperarm_' + s_), pos('lowerarm_' + s_), pos('thigh_' + s_), pos('calf_' + s_)
    forma(om + [sg * .03, .02, .02], (.08, .07, .08), .010)                     # ombro redondo
    forma(om + [sg * .12, .0, .06], (.05, .05, .04), .007)                      # biceps
    forma([sg * .10, om[1] - .075, .12], (.080, .050, .07), .008)               # peito por cima da barriga
    forma(jo + [0, -.10, -.09], (.07, .08, .06), .012); forma(jo + [0, .01, .08], (.05, .04, .04), .007)   # panturrilha, joelho
    forma([sg * .10, qu[1] - .03, -.16], (.09, .09, .08), .020)                 # atrás
# ---------------------------------------------------------------- cabeça
h = pos('Head')[1]; cab = Wv[:, ix['Head']]; topo_ = Y[vc, 1].max(); H_ = topo_ - h
ox = np.abs(Y[vo, 0]).mean(); oy = Y[vo, 1].mean(); oz = Y[vo, 2].max(); print('olho', ox.round(3), oy.round(3), oz.round(3), 'cabeça de', h.round(3), 'a', topo_.round(3))
def move(c, r, d): Y[:] = Y + np.array(d) * (cab * bola(Y, c, r))[:, None]
def lente(c, r, k): Y[:] = Y + (Y - np.array(c)) * np.array(k) * (cab * bola(Y, c, r))[:, None]
frente = sm(oz - .12, oz - .02, Y[:, 2])
# rosto de garoto: metade de baixo mais curta, nariz pequeno, olhos grandes
Y[:, 1] += cab * sm(oy - .02, oy - .14, Y[:, 1]) * .024
lente((0, oy - .050, oz + .03), (.032, .036, .037), (-.34, -.24, -.70))
move((0, oy - .055, oz + .03), (.028, .032, .040), (0, .006, -.010))
for sg in (1, -1):
    lente((sg * ox, oy, oz - .005), (.038, .036, .042), (.46, .98, .14))
    move((sg * .062, oy - .060, oz - .035), (.035, .035, .040), (sg * .017, -.002, .016))      # bochecha
    move((sg * .085, oy - .09, .0), (.03, .05, .06), (-sg * .006, 0, 0))
    lente((sg * .118, oy - .012, -.01), (.022, .040, .040), (-.35, -.22, -.25))            # orelha
# crânio redondo: o do modelo é achatado em cima e quadrado nas têmporas
c_ = np.array([0, oy + .030, -.010]); ra_ = np.array([.104, .128, .128]); d_ = (Y - c_) / ra_; l_ = np.linalg.norm(d_, axis=1)
q = cab * vc * sm(oy + .035, oy + .085, Y[:, 1]) * .8; Y += (c_ + (Y - c_) / np.maximum(l_, .3)[:, None] - Y) * q[:, None]
# boca menor e lábio fino
lente((0, oy - .098, oz + .015), (.040, .018, .035), (-.36, -.62, -.12))
# sobrancelha mais fina, um pouco acima
from scipy.sparse.csgraph import connected_components
rot_ = connected_components(Ad, False)[1]
for r_ in np.unique(rot_[vs]):
    m_ = rot_ == r_; ce_ = Y[m_].mean(0); print('peça', m_.sum(), (ce_ - [0, oy, 0]).round(3))
    if ce_[1] > oy + SOBR:
        Y[m_, 1] = ce_[1] + (Y[m_, 1] - ce_[1]) * .75 + .013 + (np.abs(Y[m_, 0]) - abs(ce_[0])) * .06; Y[m_, 2] += .002
# bochecha, queixo e nuca de garoto: some o vinco do adulto, sem tocar em olho, nariz e boca
q = cab * vc * sm(oy - .035, oy - .065, Y[:, 1]) * (1 - np.clip(1.6 * (bola(Y, (ox, oy, oz), (.040, .034, .05)) + bola(Y, (-ox, oy, oz), (.040, .034, .05))), 0, 1)) * (1 - bola(Y, (0, oy - .06, oz + .03), (.030, .050, .05))) * (1 - bola(Y, (0, oy - .10, oz + .01), (.045, .022, .04)))
nu = vc * suave(vc * W_('neck_01', 'Head'), 2) * (Y[:, 2] < .0) * (Y[:, 1] < oy - .01) * (np.abs(Y[:, 0]) < .085)
for _ in range(14): Y += .5 * np.maximum(np.clip(q, 0, 1) * .8, nu)[:, None] * (M @ Y - Y)
for sg in (1, -1):
    move((sg * ox, oy + .022, oz), (.032, .012, .035), (0, .0075, 0)); move((sg * ox, oy - .024, oz), (.030, .010, .03), (0, -.002, 0))      # olho aberto
    move((sg * .056, oy - .068, oz - .015), (.030, .026, .040), (sg * .006, 0, .010)); move((sg * .036, oy - .098, oz), (.014, .014, .03), (0, .005, 0))
move((0, oy - .155, oz - .01), (.045, .030, .04), (0, .004, .008))
if ESCALA: k_ = ESCALA / Y[vc, 1].max(); Y *= k_; p1 *= k_
