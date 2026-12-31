#!/usr/bin/env python3
"""Prepara a mão esquerda que segura o relógio de bolso.
Base: corpo do MakeHuman (malha hm08, pesos e formas), CC0 1.0, na cópia que vem no pacote PyPI anny 0.6.2, pasta
anny/data/mpfb2 (licença em LICENSE.md dela). É mão anatômica: três segmentos, nós, comprimentos diferentes e unha
modelada no dorso da ponta. Aqui ela vira um homem jovem, perde o resto do corpo e ganha ossos com nome do jogo.
Eixos de cada osso: -Z aponta para a ponta do dedo, +Y para o dorso (o lado da unha), X é o eixo da dobra.
Uso (precisa de bpy 5): python preparar_mao.py /pasta/mpfb2 recursos/personagem/mao_relogio.glb"""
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
BASE = lugar["punho"][1] - 0.030      # onde o antebraço é cortado, dentro da braçadeira
ok = [i for i, f in enumerate(F) if W[f].sum(1).min() > 0.02 and V[f][:, 1].max() > BASE - 0.01 and np.abs(V[f]).max() < 0.25]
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
uv = np.zeros((len(pos), 2))
for l in me.loops: uv[l.vertex_index] = me.uv_layers[0].data[l.index].uv
im = bpy.data.images.load(D + "textures/mpfb_fingernails.jpg"); larg, alt = im.size; px = np.array(im.pixels[:]).reshape(alt, larg, -1)[..., 0]
unha = px[np.clip((uv[:, 1] * alt).astype(int), 0, alt - 1), np.clip((uv[:, 0] * larg).astype(int), 0, larg - 1)]
print("unha", unha.min(), unha.max(), (unha > 0.5).sum())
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

# O dedo afina até a ponta: a partir da junta do meio, a seção encolhe em volta do osso.
for d in DEDOS:
    a, b = ("1", "3") if d == "polegar" else ("2", "3")
    for q, ini, fim in ((a, 1.0, 0.93), (b, 0.93, 0.80)):
        g = glob[f"{d}_{q}"]; prox = glob[d + "_" + ("4" if q == "3" else "3")]; comp = np.linalg.norm(prox[:3, 3] - g[:3, 3]); l = (pos - g[:3, 3]) @ g[:3, :3]
        u = np.clip(-l[:, 2] / comp, 0, 1); k = 1 + (ini + (fim - ini) * u - 1) * W[:, nomes.index(f"{d}_{q}")]
        l[:, :2] *= k[:, None]; pos = l @ g[:3, :3].T + g[:3, 3]

# Tom por vértice, multiplicado pela cor da pele no jogo: nó e ponta corados, vinco mais fundo; o alfa diz onde é unha (0).
cor = np.ones((len(pos), 3)); corado = np.array([1.06, 0.80, 0.74])
def mistura(k, c): global cor; cor = cor + (np.asarray(c) - cor) * np.clip(k, 0, 1)[:, None]
for d in DEDOS:
    for k in ((1, 3) if d == "polegar" else (1, 2, 3)):
        g = glob[f"{d}_{k}"]; l = (pos - g[:3, 3]) @ g[:3, :3]; perto = np.exp(-(l[:, 2] / 0.0055) ** 2) * (np.hypot(l[:, 0], l[:, 1]) < 0.016)
        dorsal = np.clip((nor @ g[:3, 1]) * 1.2, 0, 1); mistura(perto * dorsal * 0.40, corado)
        vinco = np.exp(-(l[:, 2] / 0.0018) ** 2) * (np.hypot(l[:, 0], l[:, 1]) < 0.016); mistura(vinco * np.clip(-(nor @ g[:3, 1]), 0, 1) * 0.5, [0.80, 0.58, 0.50])
    g = glob[d + "_4"]; r = np.linalg.norm(pos - g[:3, 3], axis=1); mistura(np.clip(1 - r / 0.014, 0, 1) * 0.6, corado)
mistura(np.clip(nor[:, 2], 0, 1) * (dono == "punho") * 0.30, [1.05, 0.88, 0.82])
mistura(unha, [1.12, 0.96, 0.90])
cor = np.clip(cor / 1.18, 0, 1)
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
    "COLOR_0": poe(f(np.c_[cor, 1 - unha]), "VEC4", 5126, 34962), "JOINTS_0": poe(jo, "VEC4", 5121, 34962), "WEIGHTS_0": poe(f(pe), "VEC4", 5126, 34962)}, "indices": poe(ind.astype("<u2"), "SCALAR", 5123, 34963), "material": 0}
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
