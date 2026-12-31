#!/usr/bin/env python3
"""Prepara a mão esquerda que segura o relógio de bolso.
Base: corpo do MakeHuman (malha hm08, pesos e formas), CC0 1.0, na cópia que vem no pacote PyPI anny 0.6.2, pasta
anny/data/mpfb2 (licença em LICENSE.md dela). É mão anatômica: três segmentos, nós, comprimentos diferentes e unha
modelada no dorso da ponta. Aqui ela vira um homem jovem, perde o resto do corpo e ganha ossos com nome do jogo.
Eixos de cada osso: -Z aponta para a ponta do dedo, +Y para o dorso (o lado da unha), X é o eixo da dobra.
O antebraço vai nu até o cotovelo: o aprendiz usa regata. Unha, vinco e nó são pintados em mao_pintura.png (alfa 0 = unha).
Uso (precisa de bpy 5 e pillow): python preparar_mao.py /pasta/mpfb2 recursos/personagem/mao_relogio.glb"""
import gzip, json, struct, sys
import bpy
import numpy as np

D, SAI = sys.argv[-2].rstrip("/") + "/", sys.argv[-1]
V, UV, F, FT, grupo, cubo = [], [], [], [], "", {}
for l in open(D + "3dobjs/base.obj"):
    p = l.split()
    if not p: continue
    if p[0] == "v": V.append([float(x) for x in p[1:4]])
    elif p[0] == "vt": UV.append([float(x) for x in p[1:3]])
    elif p[0] == "g": grupo = p[1]
    elif p[0] == "f":
        q = [[int(y) - 1 for y in x.split("/")[:2]] for x in p[1:]]
        if grupo == "body": F.append([x[0] for x in q]); FT.append([x[1] for x in q])
        elif grupo.startswith("joint-l"): cubo.setdefault(grupo, set()).update(x[0] for x in q)
V = np.array(V); UV = np.array(UV)
for nome, k in (("macrodetails/universal-male-young-averagemuscle-averageweight", 0.7), ("macrodetails/universal-male-young-maxmuscle-averageweight", 0.3),
        ("macrodetails/caucasian-male-young", 0.5), ("hands/l-hand-fingers-length-decr", 0.35), ("hands/l-hand-fingers-distance-decr", 0.3), ("hands/l-hand-fingers-diameter-decr", 0.45)):
    for l in gzip.open(D + "targets/" + nome + ".target.gz", "rt"):
        p = l.split()
        if len(p) == 4 and p[0][0] != "#": V[int(p[0])] += k * np.array([float(x) for x in p[1:]])
V *= 0.1      # o MakeHuman mede em decímetros

rig = json.load(open(D + "rigs/standard/rig.default.json")); pesos = json.load(open(D + "rigs/standard/weights.default.json"))["weights"]
def junta(osso, lado):
    q = rig[osso][lado]; assert q["strategy"] == "CUBE", q
    return V[sorted(cubo[q["cube_name"]])].mean(0)
DEDOS = {"polegar": 1, "indicador": 2, "medio": 3, "anelar": 4, "minimo": 5}
nomes = ["punho"] + [f"{d}_{k}" for d in DEDOS for k in ((0, 1, 3, 4) if d == "polegar" else (0, 1, 2, 3, 4))]
de = {"wrist.L": "punho", "lowerarm01.L": "punho", "lowerarm02.L": "punho"}; de.update({f"metacarpal{k}.L": "punho" for k in (1, 2, 3, 4)})
lugar = {"punho": junta("wrist.L", "head")}
for d, n in DEDOS.items():
    for k in (1, 2, 3):
        alvo = f"{d}_{(0, 1, 3)[k - 1] if d == 'polegar' else k}"; de[f"finger{n}-{k}.L"] = alvo; lugar[alvo] = junta(f"finger{n}-{k}.L", "head")
    lugar[d + "_4"] = junta(f"finger{n}-3.L", "tail")
    if d != "polegar": lugar[d + "_0"] = lugar["punho"] * 0.6 + lugar[d + "_1"] * 0.4
W = np.zeros((len(V), len(nomes)))
for osso, alvo in de.items():
    for i, w in pesos[osso]: W[i, nomes.index(alvo)] += w

# Quadro da mão: palma para +Z, dedos para +Y, polegar para -X, origem no meio da palma.
y = lugar["medio_1"] - lugar["punho"]; y /= np.linalg.norm(y); x = lugar["minimo_1"] - lugar["indicador_1"]; x -= y * (x @ y); x /= np.linalg.norm(x)
R = np.stack([x, y, np.cross(x, y)]); meio = (lugar["punho"] + lugar["medio_1"]) / 2
V = (V - meio) @ R.T; lugar = {k: R @ (p - meio) for k, p in lugar.items()}
ok = [i for i, f in enumerate(F) if W[f].sum(1).min() > 0.35 and V[f][:, 1].max() > lugar["punho"][1] - 0.235 and np.abs(V[f][:, 0]).max() < 0.12]
us = sorted({v for i in ok for v in F[i]}); m = {a: i for i, a in enumerate(us)}

# Uma volta de subdivisão no Blender, com pesos e uv, para o contorno do dedo não ter quina.
bpy.ops.wm.read_factory_settings(use_empty=True)
me = bpy.data.meshes.new("Mao"); me.from_pydata([tuple(p) for p in V[us]], [], [[m[v] for v in F[i]] for i in ok]); ob = bpy.data.objects.new("Mao", me); bpy.context.scene.collection.objects.link(ob)
cam = me.uv_layers.new(name="uv")
for pol, i in zip(me.polygons, ok):
    for li, t in zip(pol.loop_indices, FT[i]): cam.data[li].uv = UV[t]
for k, n in enumerate(nomes):
    g = ob.vertex_groups.new(name=n)
    for a, i in m.items():
        if W[a, k] > 1e-4: g.add([i], W[a, k], "REPLACE")
md = ob.modifiers.new("s", "SUBSURF"); md.levels = md.render_levels = 1
mq = ob.modifiers.new("d", "DECIMATE"); mq.vertex_group = "punho"; mq.vertex_group_factor = 4.0; mq.ratio = 0.74
me = bpy.data.meshes.new_from_object(ob.evaluated_get(bpy.context.evaluated_depsgraph_get())); me.calc_loop_triangles()
pos = np.array([v.co for v in me.vertices]); ind = np.array([t.vertices for t in me.loop_triangles]).ravel(); nor = np.array([v.normal for v in me.vertices])
W = np.zeros((len(pos), len(nomes)))
for v in me.vertices:
    for g in v.groups: W[v.index, g.group] = g.weight
W /= W.sum(1, keepdims=True)
# Cada canto com o seu uv: os vértices da costura se dividem.
canto = np.array([me.uv_layers[0].data[k].uv for lt in me.loop_triangles for k in lt.loops]); chave = np.round(np.c_[ind, canto * 65536]).astype(np.int64)
_, um, volta = np.unique(chave, axis=0, return_index=True, return_inverse=True); ind, orig = volta.ravel(), ind[um]; uv = canto[um]; pos, nor, W = pos[orig], nor[orig], W[orig]
im = bpy.data.images.load(D + "textures/mpfb_fingernails.jpg"); larg, alt = im.size; px = np.array(im.pixels[:]).reshape(alt, larg, -1)[..., 0]
def mascara(u):      # bilinear, para a beira da unha não vir em degrau
    x, y = u[..., 0] * larg - 0.5, u[..., 1] * alt - 0.5; i, j = np.clip(x.astype(int), 0, larg - 2), np.clip(y.astype(int), 0, alt - 2); a, b = x - i, y - j
    return (px[j, i] * (1 - a) + px[j, i + 1] * a) * (1 - b) + (px[j + 1, i] * (1 - a) + px[j + 1, i + 1] * a) * b
unha = mascara(uv); print("máscara", larg, alt)
dono = np.array(nomes)[W.argmax(1)]

# Ossos: a unha diz para onde é o dorso de cada dedo.
glob, pai = {"punho": np.eye(4)}, {}; glob["punho"][:3, 3] = lugar["punho"]
for d in DEDOS:
    cad = [f"{d}_{k}" for k in ((0, 1, 3, 4) if d == "polegar" else (0, 1, 2, 3, 4))]
    meu = (dono == cad[-2]) & (unha > 0.5); dorso = nor[meu].mean(0); print(d, "vértices de unha", meu.sum(), "dorso", dorso.round(2))
    eixo = np.cross(dorso, lugar[cad[-1]] - lugar[cad[-4 if d != "polegar" else -3]]); eixo /= np.linalg.norm(eixo)
    for i, q in enumerate(cad):
        pai[q] = cad[i - 1] if i else "punho"; a, b = (q, cad[i + 1]) if i + 1 < len(cad) else (cad[i - 1], q)
        z = lugar[a] - lugar[b]; z /= np.linalg.norm(z); xx = -eixo; xx = xx - z * (xx @ z); xx /= np.linalg.norm(xx); yy = np.cross(z, xx)
        if yy @ dorso < 0 and q[-1] in "34": xx, yy = -xx, -yy
        g = np.eye(4); g[:3, :3] = np.stack([xx, yy, z], 1); g[:3, 3] = lugar[q]; glob[q] = g
for q in glob: assert np.linalg.det(glob[q][:3, :3]) > 0.99, q

# O dedo não é um cilindro: junta mais larga, falange com cintura, ponta fina. A seção encolhe em volta do osso.
CINTURA, PONTA = 0.82, 0.70
for d in DEDOS:
    cad = ["1", "3"] if d == "polegar" else ["1", "2", "3"]
    for n, q in enumerate(cad):
        g = glob[f"{d}_{q}"]; prox = glob[f"{d}_{cad[n + 1] if n + 1 < len(cad) else 4}"]; comp = np.linalg.norm(prox[:3, 3] - g[:3, 3]); l = (pos - g[:3, 3]) @ g[:3, :3]
        u = np.clip(-l[:, 2] / comp, 0, 1.15); de, ate = 0.96 - 0.08 * n, (0.96 - 0.08 * (n + 1)) if n + 1 < len(cad) else PONTA
        k = de + (ate - de) * u
        if n + 1 < len(cad): k *= 1 - (1 - CINTURA) * np.sin(np.pi * np.clip(u, 0, 1)) ** 1.5
        l[:, :2] *= (1 + (k - 1) * W[:, nomes.index(f"{d}_{q}")])[:, None]; pos = l @ g[:3, :3].T + g[:3, 3]
# O sulco modelado em volta da unha vira dente depois da redução: a ponta é amaciada (Taubin) e a unha volta na pintura.
tri = ind.reshape(-1, 3); chv = np.unique(orig, return_inverse=True)[1]; nv = chv.max() + 1; viz = np.zeros((nv, nv), bool)
for a, b in ((0, 1), (1, 2), (2, 0)): viz[chv[tri[:, a]], chv[tri[:, b]]] = viz[chv[tri[:, b]], chv[tri[:, a]]] = True
pv = np.zeros((nv, 3)); pv[chv] = pos; mexe = np.zeros(nv)
for d in DEDOS:
    b = glob[d + "_3"]; q = (dono == d + "_3") & (unha > 0.5); m = pos[q].mean(0); raio = np.linalg.norm(pos[q] - m, axis=1).max(); k = np.clip((1.75 - np.linalg.norm(pos - m, axis=1) / raio) / 0.5, 0, 1) * (dono == d + "_3"); mexe[chv] = np.maximum(mexe[chv], k)
adj = viz / np.maximum(viz.sum(1, keepdims=True), 1)
for _ in range(14):
    for passo in (0.55, -0.50): pv += (adj @ pv - pv) * passo * mexe[:, None]
pos = pv[chv]
nf = np.cross(pos[tri[:, 1]] - pos[tri[:, 0]], pos[tri[:, 2]] - pos[tri[:, 0]])
som = np.zeros((chv.max() + 1, 3)); [np.add.at(som, chv[tri[:, k]], nf) for k in range(3)]; nor = som[chv]; nor /= np.linalg.norm(nor, axis=1, keepdims=True)

# A unha é um oval de cantos retos no quadro da última falange, medido na unha modelada: contorno limpo e sempre no dorso da ponta.
FORMA = {}
def base_unha(d, p, y): b = glob[d + "_3"]; z = b[:3, 2]; y = y - z * (y @ z); y = y / np.linalg.norm(y); return (p - b[:3, 3]) @ np.stack([np.cross(y, z), y, z], 1)
for d in DEDOS:
    q = (dono == d + "_3") & (unha > 0.5); yy = nor[q].mean(0); l = base_unha(d, pos, yy); zi, zf = np.percentile(-l[q, 2], [2, 98]); cx = (l[q, 0].min() + l[q, 0].max()) / 2; FORMA[d] = (yy, cx, zi, zi + (zf - zi) * 0.94, np.percentile(np.abs(l[q, 0] - cx), 97) * 0.90)
    b = glob[d + "_3"]; y = yy - b[:3, 2] * (yy @ b[:3, 2]); y /= np.linalg.norm(y); R3 = np.stack([np.cross(y, b[:3, 2]), y, b[:3, 2]], 1); r = np.abs(l[q, 1]).max()
    perto = (dono == d + "_3") & (-l[:, 2] > zi - 0.001) & (l[:, 1] > 0); n = np.c_[(l[:, 0] - cx) / r * 0.5, np.ones(len(l)), np.full(len(l), -0.12)]; n /= np.linalg.norm(n, axis=1, keepdims=True)
    k = np.clip((nor @ y) * 3 - 0.9, 0, 1) * perto; novo = nor + (n @ R3.T - nor) * k[:, None]; nor = novo / np.linalg.norm(novo, axis=1, keepdims=True)
def oval(d, p):      # 0 no meio, 1 na beira; v = da raiz (0) à ponta (1)
    yy, cx, zi, zf, w = FORMA[d]; l = base_unha(d, p, yy); v = (-l[:, 2] - zi) / (zf - zi); u = (l[:, 0] - cx) / w
    k = (np.abs(u) ** 2.8 + np.abs(v * 2 - 1) ** 2.8) ** (1 / 2.8); return np.where(l[:, 1] > 0.0, k, 9.0), v, np.abs(u), w

# Folha de pintura: a ilha da mão embaixo, a do antebraço em cima. Tudo é pintado pelo lugar do ponto na mão, não à mão livre.
LX, LY = 768, 1152; mo = uv[:, 1] < 0.5; m0, a0 = uv[mo].min(0), uv[~mo].min(0); esc = (LX - 16) / np.ptp(uv[mo][:, 0])
folha = np.where(mo[:, None], (uv - m0) * esc + 8, (uv - a0) * esc * 0.86 + [8, np.ptp(uv[mo][:, 1]) * esc + 24]); print("folha usa", folha.max(0).round(), "de", (LX, LY))
# Cada unha ganha uma ilha própria, vista de frente e com 9 texels por milímetro: no uv do corpo ela tem meia dúzia.
faces = ind.reshape(-1, 3).copy(); cx0, cy0 = 390, 770
for n, d in enumerate(DEDOS):
    yy, cx, zi, zf, w = FORMA[d]; l = base_unha(d, pos, yy); k = oval(d, pos)[0]; fn = np.cross(pos[faces[:, 1]] - pos[faces[:, 0]], pos[faces[:, 2]] - pos[faces[:, 0]]); fn /= np.linalg.norm(fn, axis=1, keepdims=True) + 1e-12
    yy = yy - glob[d + "_3"][:3, 2] * (yy @ glob[d + "_3"][:3, 2]); yy /= np.linalg.norm(yy); cent = pos[faces].mean(1); q = (k[faces].min(1) < 1.35) & (fn @ yy > 0.12); q = np.where(q)[0]
    vs, novo = np.unique(faces[q], return_inverse=True); faces[q] = novo.reshape(-1, 3) + len(pos); lugar2 = np.c_[l[vs, 0] - cx, -l[vs, 2] - (zi + zf) / 2] * 9000; lugar2 = np.clip(lugar2 + [62, 90], 2, [122, 178]) + [cx0 + (n % 3) * 125, cy0 + (n // 3) * 186]
    print(d, "ilha da unha", len(q), np.ptp(lugar2, 0).round())
    pos, nor, W, uv, unha, orig = (np.concatenate([x, x[vs]]) for x in (pos, nor, W, uv, unha, orig)); dono = np.concatenate([dono, dono[vs]]); folha = np.concatenate([folha, lugar2])
usa, ind = np.unique(faces, return_inverse=True); ind = ind.ravel(); tri = ind.reshape(-1, 3); pos, nor, W, uv, unha, folha, dono = (x[usa] for x in (pos, nor, W, uv, unha, folha, dono))
buf = {k: np.zeros((LY, LX, c)) for k, c in (("p", 3), ("n", 3), ("w", len(nomes)), ("u", 2))}; cheio = np.zeros((LY, LX), int)
for f in tri:
    A = folha[f]; x0, y0 = np.floor(A.min(0)).astype(int) - 1; x1, y1 = np.ceil(A.max(0)).astype(int) + 2; X, Y = np.meshgrid(np.arange(x0, x1), np.arange(y0, y1)); P = np.stack([X + 0.5, Y + 0.5], -1)
    M = np.array([A[1] - A[0], A[2] - A[0]]).T; det = np.linalg.det(M)
    if abs(det) < 1e-9: continue
    s = (P - A[0]) @ np.linalg.inv(M).T; bar = np.stack([1 - s.sum(-1), s[..., 0], s[..., 1]], -1); den = bar.min(-1) > -0.02
    for k, dado in (("p", pos), ("n", nor), ("w", W), ("u", uv)): buf[k][Y[den], X[den]] = bar[den] @ dado[f]
    cheio[Y[bar.min(-1) > 0.02], X[bar.min(-1) > 0.02]] += 1
print("texel com duas faces:", (cheio > 1).sum(), "de", (cheio > 0).sum())
tem = np.abs(buf["n"]).sum(-1) > 0; P, N, WW = buf["p"][tem], buf["n"][tem], buf["w"][tem]; quem = np.array(nomes)[WW.argmax(1)]
tinta = np.ones((len(P), 3)); so_unha = np.zeros(len(P)); 
def mistura(k, c): tinta[:] = tinta + (np.asarray(c) - tinta) * np.clip(k, 0, 1)[:, None]
CORADO, FUNDO, RISCO = [1.08, 0.80, 0.72], [0.74, 0.55, 0.47], [0.60, 0.40, 0.33]
def linha(d, larg): return np.exp(-(d / larg) ** 2)
for d in DEDOS:
    cad = ["0", "1", "3"] if d == "polegar" else ["1", "2", "3"]; meu = np.char.startswith(quem, d)
    for q in cad[1:] if d == "polegar" else cad:
        g = glob[f"{d}_{q}"]; l = (P - g[:3, 3]) @ g[:3, :3]; z = -l[:, 2]; raio = np.hypot(l[:, 0], l[:, 1]); perto = raio < 0.017; dorso = np.clip((N @ g[:3, 1]) * 1.6 - 0.2, 0, 1) * perto; palma = np.clip(-(N @ g[:3, 1]) * 1.6 - 0.2, 0, 1) * perto
        mistura(linha(z, 0.0060) * dorso * 0.42, CORADO)
        if q != "1" or d == "polegar":
            # nó: três vincos em arco, o do meio mais fundo
            for desl, f in ((-0.0030, 0.45), (0.0, 0.75), (0.0030, 0.45)):
                arco = desl * (1 - 55 * np.abs(l[:, 0])) ; mistura(linha(z - arco, 0.00050) * dorso * f * (np.abs(l[:, 0]) < 0.0062), RISCO)
            mistura(linha(np.abs(z) - 0.0062, 0.0016) * dorso * 0.22, FUNDO)
        mistura(linha(z, 0.0007) * palma * 0.6 * meu, RISCO)
    g = glob[d + "_4"]; r = np.linalg.norm(P - g[:3, 3], axis=1); mistura(np.clip(1 - r / 0.015, 0, 1) * 0.55 * meu, CORADO)
    # unha: beira escura da carne, meia-lua clara, faixa livre na ponta
    k, v, meia, w = oval(d, P); k = np.where(quem == d + "_3", k, 9.0); eu = np.clip((1.0 - k) * w / 0.00035 + 0.5, 0, 1); so_unha = np.maximum(so_unha, eu)
    mistura(np.clip(1 - (k - 1) * w / 0.0011, 0, 1) * (1 - eu) * 0.62, RISCO)      # cutícula
    mistura(eu, [1.10, 0.90, 0.83]); mistura(eu * np.clip((0.25 - 0.14 * meia ** 2 - v) / 0.05, 0, 1) * 0.6, [1.18, 1.08, 1.02]); mistura(eu * np.clip((v - 0.87 + 0.08 * meia ** 2) / 0.04, 0, 1) * 0.85, [1.22, 1.16, 1.06])
    # vão entre os dedos
    if d != "polegar":
        g = glob[d + "_1"]; l = (P - g[:3, 3]) @ g[:3, :3]; lado = np.clip(np.abs(N @ g[:3, 0]) * 1.5 - 0.5, 0, 1); mistura(linha(-l[:, 2] - 0.016, 0.011) * lado * (np.hypot(l[:, 0], l[:, 1]) < 0.02) * 0.45, FUNDO)
        # tendão no dorso, do punho ao nó
        A, B = glob["punho"][:3, 3], g[:3, 3]; e = (B - A) / np.linalg.norm(B - A); s = (P - A) @ e; q = np.linalg.norm(((P - A) - s[:, None] * e)[:, :2], axis=1); vai = np.clip((s - 0.018) / 0.02, 0, 1) * np.clip((np.linalg.norm(B - A) - s) / 0.012, 0, 1) * np.clip(-N[:, 2] * 1.5, 0, 1)
        mistura(linha(q, 0.0022) * vai * 0.18, [1.10, 1.02, 0.96]); mistura(linha(q - 0.0052, 0.0020) * vai * 0.20, FUNDO)
corpo = WW[:, 0]; mistura(np.clip(N[:, 2], 0, 1) * corpo * np.clip((P[:, 1] - lugar["punho"][1]) / 0.02, 0, 1) * 0.30, [1.05, 0.86, 0.80])
dobra = lugar["punho"][1] + 0.002; [mistura(linha(P[:, 1] - dobra - o - 1.6 * P[:, 0] ** 2, 0.0006) * np.clip(N[:, 2] * 1.5, 0, 1) * corpo * f, RISCO) for o, f in ((0, 0.6), (-0.0055, 0.35))]
# mancha larga de sol e grão discreto, em degraus: a pele deixa de ser plástico
def ruido(c): 
    i = np.floor(c).astype(int); f = c - i; f = f * f * (3 - 2 * f); r = 0
    for o in np.ndindex(2, 2, 2): r = r + np.prod(np.where(o, f, 1 - f), 1) * (np.sin((i + o) @ [127.1, 311.7, 74.7]) * 43758.5453 % 1)
    return r
tinta *= (1 + (ruido(P * 70) - 0.5) * 0.13 * (1 - so_unha) + (ruido(P * 420) - 0.5) * 0.07 * (1 - so_unha))[:, None]
TETO = 1.25; img = np.zeros((LY, LX, 4)); img[tem, :3] = np.clip(tinta / TETO, 0, 1); img[tem, 3] = 1 - so_unha; vale = tem.copy()
for _ in range(10):      # sangra para fora da ilha
    for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        o = np.roll(np.roll(vale, a, 0), b, 1) & ~vale; img[o] = np.roll(np.roll(img, a, 0), b, 1)[o]; vale |= o
from PIL import Image
Image.fromarray((img * 255 + 0.5).astype("u1")).save(SAI.replace("mao_relogio.glb", "mao_pintura.png")); uv = folha / [LX, LY]; cor = np.ones((len(pos), 3))
jo = np.argsort(-W, axis=1)[:, :4]; pe = np.take_along_axis(W, jo, 1); pe /= pe.sum(1, keepdims=True); jo = jo.astype("u1")

def quat(m):
    k = np.array([[m[0, 0] - m[1, 1] - m[2, 2], 0, 0, 0], [m[1, 0] + m[0, 1], m[1, 1] - m[0, 0] - m[2, 2], 0, 0], [m[2, 0] + m[0, 2], m[2, 1] + m[1, 2], m[2, 2] - m[0, 0] - m[1, 1], 0], [m[2, 1] - m[1, 2], m[0, 2] - m[2, 0], m[1, 0] - m[0, 1], np.trace(m)]]) / 3
    w, v = np.linalg.eigh(k, UPLO="L"); return v[:, np.argmax(w)]
partes, vistas, aces = [], [], []
def poe(a, tipo, comp, alvo=None, lim=False):
    d = a.tobytes(); d += b"\0" * (-len(d) % 4)
    v = {"buffer": 0, "byteOffset": sum(map(len, partes)), "byteLength": len(d)}
    if alvo: v["target"] = alvo
    partes.append(d); vistas.append(v)
    q = {"bufferView": len(vistas) - 1, "componentType": comp, "count": len(a), "type": tipo}
    if lim: q["min"], q["max"] = a.min(0).tolist(), a.max(0).tolist()
    aces.append(q); return len(aces) - 1
f = lambda a: np.ascontiguousarray(a, "<f4")
prim = {"attributes": {"POSITION": poe(f(pos), "VEC3", 5126, 34962, True), "NORMAL": poe(f(nor), "VEC3", 5126, 34962), "TEXCOORD_0": poe(f(uv), "VEC2", 5126, 34962),
    "COLOR_0": poe(f(np.c_[cor, np.ones(len(cor))]), "VEC4", 5126, 34962), "JOINTS_0": poe(jo, "VEC4", 5121, 34962), "WEIGHTS_0": poe(f(pe), "VEC4", 5126, 34962)}, "indices": poe(ind.astype("<u2"), "SCALAR", 5123, 34963), "material": 0}
nos = []
for q in nomes:
    l = np.linalg.inv(glob[pai[q]]) @ glob[q] if q in pai else glob[q]
    no = {"name": q, "translation": l[:3, 3].tolist(), "rotation": quat(l[:3, :3]).tolist()}
    fi = [nomes.index(x) for x in nomes if pai.get(x) == q]
    if fi: no["children"] = fi
    nos.append(no)
inv = f(np.stack([np.linalg.inv(glob[q]).T.ravel() for q in nomes]))
nos += [{"name": "Mao", "mesh": 0, "skin": 0}, {"name": "Esqueleto", "children": [nomes.index("punho"), len(nomes)]}]
g = {"asset": {"version": "2.0", "copyright": "Mao do MakeHuman (hm08), CC0 1.0; adaptada"}, "scene": 0, "scenes": [{"nodes": [len(nos) - 1]}], "nodes": nos,
    "meshes": [{"name": "Mao", "primitives": [prim]}], "materials": [{"name": "Pele", "pbrMetallicRoughness": {"metallicFactor": 0}}], "skins": [{"joints": list(range(len(nomes))), "inverseBindMatrices": poe(inv, "MAT4", 5126)}],
    "accessors": aces, "bufferViews": vistas, "buffers": [{"byteLength": sum(map(len, partes))}]}
t = json.dumps(g, separators=(",", ":")).encode(); t += b" " * (-len(t) % 4); d = b"".join(partes)
open(SAI, "wb").write(struct.pack("<III", 0x46546C67, 2, 28 + len(t) + len(d)) + struct.pack("<II", len(t), 0x4E4F534A) + t + struct.pack("<II", len(d), 0x004E4942) + d)
print(len(pos), "vértices", len(ind) // 3, "triângulos")
for q in ["punho", "polegar_4", "indicador_1", "indicador_4", "medio_4", "minimo_1", "minimo_4"]: print(q, np.round(glob[q][:3, 3], 3))
print("caixa", pos.min(0).round(3), pos.max(0).round(3), "costas do dedo", glob["medio_2"][:3, 1].round(2), "ponta", (-glob["medio_2"][:3, 2]).round(2))
