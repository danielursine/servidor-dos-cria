# Cor: recolore a textura pronta por peça, sem perder a pintura do autor (dobra, costura, desgaste)
def ruido(P, esc, sem=0):
    q = P * esc + 31.7 * sem; i = np.floor(q).astype(int); f = q - i; f = f * f * (3 - 2 * f); s = 0
    for a in (0, 1):
        for b_ in (0, 1):
            for c_ in (0, 1): h = np.modf(np.sin((i[..., 0] + a) * 127.1 + (i[..., 1] + b_) * 311.7 + (i[..., 2] + c_) * 74.7) * 43758.5453)[0] % 1; s = s + h * (f[..., 0] if a else 1 - f[..., 0]) * (f[..., 1] if b_ else 1 - f[..., 1]) * (f[..., 2] if c_ else 1 - f[..., 2])
    return s
TX = 1024; T0 = np.array(Image.open(PK + '/outfits/T_Peasant_BaseColor.png').convert('RGB')).astype(float) / 255; lum = T0 @ V3(.3, .59, .11); novo = T0.copy(); pos = np.full((TX, TX, 3), np.nan); qual = np.zeros((TX, TX), int); nomes = ['', 'camisa', 'cinto', 'manga', 'calca', 'bota']
for k, x in enumerate(nomes):
    if not k: continue
    U = x_ = M[x]['U'] * TX; P = M[x]['P']
    for f in M[x]['F']:
        u = U[f]; u = u - np.floor(u.mean(0) / TX) * TX; a, b_ = np.floor(u.min(0) - 1).astype(int), np.ceil(u.max(0) + 1).astype(int); a = np.clip(a, 0, TX - 1); b_ = np.clip(b_, 1, TX); X, Y = np.meshgrid(np.arange(a[0], b_[0]) + .5, np.arange(a[1], b_[1]) + .5); d = (u[1, 1] - u[2, 1]) * (u[0, 0] - u[2, 0]) + (u[2, 0] - u[1, 0]) * (u[0, 1] - u[2, 1])
        if abs(d) < 1e-9: continue
        l0 = ((u[1, 1] - u[2, 1]) * (X - u[2, 0]) + (u[2, 0] - u[1, 0]) * (Y - u[2, 1])) / d; l1 = ((u[2, 1] - u[0, 1]) * (X - u[2, 0]) + (u[0, 0] - u[2, 0]) * (Y - u[2, 1])) / d; l2 = 1 - l0 - l1; m = (l0 > -.08) & (l1 > -.08) & (l2 > -.08); yy, xx = np.where(m); L3 = np.c_[l0[m], l1[m], l2[m]]; pos[yy + a[1], xx + a[0]] = L3 @ P[f]; qual[yy + a[1], xx + a[0]] = k
srgb = lambda h: np.array([int(h[i:i + 2], 16) for i in (1, 3, 5)]) / 255.
CL = Image.fromarray((lum * 255).astype('u1')); larga = np.array(CL.filter(ImageFilter.GaussianBlur(40))).astype(float) / 255
def pinta(m, cor, forca=.9, ref=None):
    r_ = np.clip(lum[m] / (np.median(lum[m]) if ref is None else ref), .30, 1.9) ** forca; novo[m] = np.clip(srgb(cor) * r_[:, None], 0, 1)
pp = np.nan_to_num(pos); q_ = np.round(pp * 230) / 230
cl = (qual == 1) & (lum > .36); tr = (qual == 1) & ~cl; pinta(cl, '#a59d8b', .75); pinta(tr, '#94886f', .45)
mg = qual == 3; pinta(mg, '#aaa089', .50); pinta(qual == 2, '#3c2415', .8); pinta(qual == 4, '#242528', .70)
bt = qual == 5; sat = lum > np.median(lum[bt]); pinta(bt, '#3b2516', .65)
# dobra facetada pintada, sujeira e desgaste em pixel discreto, no espaço do corpo (não repete)
sem_ = np.random.default_rng(7).uniform((-.7, 0, -.3), (.7, 1.8, .4), (2600, 3)); mk = qual > 0; idx = cKDTree(sem_).query(pp[mk])[1]; fac = np.random.default_rng(8).uniform(-1, 1, 2600)[idx]; am = np.choose(qual[mk], [0, .055, .02, .05, .08, .04]); novo[mk] *= (1 + fac * am)[:, None]
n1 = ruido(q_, 9., 1) * .6 + ruido(q_, 23., 2) * .4; suj = sm(.54, .70, n1) * np.choose(qual, [0, .42, .2, .38, .30, .30]); baixo = sm(cq + .16, cq + .02, pp[..., 1]) * (qual == 1) * .16; novo = novo * (1 - (suj + baixo)[..., None]) + novo * srgb('#9a6f48') * 1.05 * (suj + baixo)[..., None]
sola = (qual == 5) & (pp[..., 1] < .026); novo[sola] = srgb('#8a7050') * np.clip(lum[sola] / .4, .6, 1.2)[:, None]; bay = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16. - .47; g_ = np.tile(bay, (TX // 8, TX // 8)); nv_ = 22.; p5 = np.array(Image.fromarray((np.clip(novo, 0, 1) * 255).astype('u1')).resize((TX // 2, TX // 2), Image.BOX)).astype(float) / 255; l5 = p5.max(-1); p5 = p5 * (np.round(l5 * nv_ * 1.6 + g_ * .5) / nv_ / 1.6 / np.maximum(l5, .02))[..., None]      # degrau só na luz, sem salpicar cor
fim = np.clip(p5, 0, 1); Image.fromarray((fim * 255).astype('u1')).save(SAI + '/roupa.png'); Image.open(PK + '/outfits/T_Peasant_Normal.png').convert('RGB').resize((512, 512), Image.LANCZOS).save(SAI + '/roupa_normal.png')
# ---------------------------------------------------------------- azulejos dos acessórios (256x128)
A = np.zeros((128, 256, 3)); yy, xx = np.mgrid[0:64, 0:64]; g2 = np.dstack([xx / 64., yy / 64., xx * 0.]); rn = np.random.default_rng(3)
def az(nome, cor, amp, extra=None):
    n = ruido(g2, 6., hash_(nome)) * .6 + ruido(g2, 17., hash_(nome) + 1) * .4; t = srgb(cor)[None, None] * (1 + (n - .5)[..., None] * amp); t = t if extra is None else extra(t); a, b_ = AZ[nome]; A[b_ * 64:b_ * 64 + 64, a * 64:a * 64 + 64] = np.round(np.clip(t, 0, 1) * 24 + np.tile(bay, (16, 16))[..., None] * .8) / 24
hash_ = lambda s: sum(map(ord, s)) % 50
borda_ = lambda w: ((xx < w) | (xx > 63 - w) | (yy < w) | (yy > 63 - w))
def costura(t): t = t.copy(); t[borda_(3)] *= .72; m = ((xx == 6) | (xx == 57) | (yy == 6) | (yy == 57)) & ((xx + yy) % 6 < 3); t[m] = t[m] * .5 + srgb('#b98d5a') * .5; return t
def tira_(t): t = t.copy(); t[(yy < 6) | (yy > 57)] *= .70; m = ((yy == 9) | (yy == 54)) & (xx % 5 < 3); t[m] = t[m] * .5 + srgb('#b98d5a') * .5; return t
az('couro', '#4c2f1d', .5, tira_); az('escuro', '#4b2e1c', .6, costura); az('latao', '#8d6a36', .12); az('aco', '#33383f', .5, lambda t: np.where(((yy < 8) | (yy > 55))[..., None], t * 1.5, t)); az('madeira', '#8a5a33', .3, lambda t: t * (1 + .16 * np.sin(xx * .9 + ruido(g2, 4., 9) * 5))[..., None]); az('pano', '#1c2439', .45); az('luva', '#3f2617', .5)
def mostr(t):
    d = np.hypot(xx - 31.5, yy - 31.5); an = np.degrees(np.arctan2(yy - 31.5, xx - 31.5)) % 30; t = t.copy(); t[(d > 19) & (d < 26) & ((an < 5) | (an > 25))] = srgb('#4a3020'); h = np.exp(-(d / 13) ** 2)[..., None]; return t * (1 - h * .75) + srgb('#ff2a1c') * h * .75
az('mostrador', '#d8caa8', .12, mostr); Image.fromarray((np.clip(A, 0, 1) * 255).astype('u1')).save(SAI + '/acessorios.png')
# ---------------------------------------------------------------- pele (cor por vértice) e olho
base = hx('#cba486')
for k in ('cabeca', 'mao_d', 'mao_e'):
    P = M[k]['P']; c = np.tile(base, (len(P), 1)); M[k]['mat'] = 'pele'
    if k == 'cabeca':
        Lm = lambda x_, y_, z_: corpo_novo(V3(x_, y_, z_)[None], np.eye(len(J))[[ix['Head']]])[0]; mis = lambda c, m, cor: c * (1 - m[:, None]) + hx(cor) * m[:, None]
        for s in (1, -1): c = mis(c, .42 * bola(P, Lm(s * .046, 1.662, .072), (.040, .030, .06)), '#cc7d62'); c = mis(c, .5 * bola(P, Lm(s * .083, 1.69, -.01), (.03, .06, .05)), '#c5835f'); c = mis(c, .38 * bola(P, Lm(s * .034, 1.722, .075), (.045, .014, .05)), '#a97657')
        c = mis(c, .35 * bola(P, Lm(*(nariz - V3(0, 0, .012))), (.022, .022, .03)), '#cc8362'); c = mis(c, np.clip(1.25 * bola(P, Lm(0, 1.6345, .092), (.034, .0095, .05)), 0, .40), '#9c5a45'); c = mis(c, .55 * sm(Lm(0, 1.60, 0)[1], Lm(0, 1.585, 0)[1], P[:, 1]) * sm(.02, -.02, P[:, 2] - Lm(0, 1.6, .07)[2]), '#a5714f')
    M[k]['cor'] = c
o = M['olho']; P = o['P']; W_ = 128; yy, xx = np.mgrid[0:W_, 0:W_] / (W_ - 1.) * 2 - 1; ol = np.ones((W_, W_, 3)) * srgb('#f4efe6')
for s in (1, -1):
    m = np.sign(P[:, 0]) == s; q = P[m]; c0 = (q.min(0) + q.max(0)) / 2; r_ = (q.max(0) - q.min(0))[:2].max() / 2; o['U'][m] = np.c_[(q[:, 0] - c0[0]) / r_ * .5 + .5 + s * .02, .5 - (q[:, 1] - c0[1]) / r_ * .5]
di = np.hypot(xx, (yy - .02) * .94); ri = .64; ol[di < ri] = srgb('#2a1710'); m = di < ri * .88; ol[m] = (srgb('#4a2a18') * (1 - sm(.3, -.4, -yy[m]))[:, None] + srgb('#2a170e') * sm(.3, -.4, -yy[m])[:, None]) ; ol[di < ri * .46] = srgb('#120b0a'); ol[np.hypot(xx + .20, yy + .06) < .13] = 1; ol[np.hypot(xx - .20, yy - .26) < .06] = srgb('#c79a78'); ol *= (1 - .45 * sm(-.12, -.62, yy))[..., None]
Image.fromarray((np.clip(ol, 0, 1) * 255).astype('u1')).save(SAI + '/olho.png'); o['mat'] = 'olho'
for k in ('touca', 'cabelo', 'sobrancelha'):
    M[k]['mat'] = 'cabelo'; P = M[k]['P']; t = sm(M['cabelo']['P'][:, 1].min(), M['cabelo']['P'][:, 1].max(), P[:, 1]); M[k]['cor'] = hx('#38343e') * (.55 + .75 * t[:, None]) if k != 'sobrancelha' else np.tile(hx('#17151a'), (len(P), 1))
for k in nomes[1:]: M[k]['mat'] = 'roupa'
for k in ('luva', 'couro', 'metal', 'bandana', 'relogio', 'martelo'): M[k]['mat'] = 'acessorios'
M['brilho']['mat'] = 'brilho'
MAT = {'roupa': dict(base=SAI + '/roupa.png', normal=SAI + '/roupa_normal.png', dois=True, rug=.92), 'acessorios': dict(base=SAI + '/acessorios.png', rug=.72), 'pele': dict(rug=.75), 'olho': dict(base=SAI + '/olho.png', rug=.35), 'cabelo': dict(dois=True, rug=.85), 'brilho': dict(cor=(.25, .01, .01), emite=(1, .05, .04))}
