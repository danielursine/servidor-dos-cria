#!/usr/bin/env python3
"""Prepara a mão que segura o relógio de bolso.
Base: @webxr-input-profiles/assets 1.0.20 (npm), generic-hand/left.glb, MIT, Copyright (c) 2019 Amazon.
O original tem os 25 ossos soltos, um ao lado do outro; aqui viram dedos de verdade (osso pai e filho), a palma
olha para +Z com os dedos em +Y, e os vértices ganham tom: unha clara, com lâmina própria, nó do dedo e palma corados, vinco escuro.
Uso: python3 -I ferramentas/preparar_mao.py left.glb recursos/personagem/mao_relogio.glb"""
import json, struct, sys
import numpy as np

CORPO = {5126: ("f4", 4), 5121: ("u1", 1), 5123: ("u2", 2)}
LADO = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}
b = open(sys.argv[1], "rb").read()
n = struct.unpack("<I", b[12:16])[0]
j = json.loads(b[20:20 + n]); bin_ = b[28 + n:]

def le(i):
    a = j["accessors"][i]; v = j["bufferViews"][a["bufferView"]]
    t, _ = CORPO[a["componentType"]]
    o = v.get("byteOffset", 0) + a.get("byteOffset", 0)
    return np.frombuffer(bin_, "<" + t, a["count"] * LADO[a["type"]], o).reshape(a["count"], -1)

def matriz(no):
    x, y, z, w = no.get("rotation", [0, 0, 0, 1]); m = np.eye(4)
    m[:3, :3] = [[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)], [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)], [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]]
    m[:3, 3] = no.get("translation", [0, 0, 0]); return m

def quat(m):
    k = np.array([[m[0, 0] - m[1, 1] - m[2, 2], 0, 0, 0], [m[1, 0] + m[0, 1], m[1, 1] - m[0, 0] - m[2, 2], 0, 0], [m[2, 0] + m[0, 2], m[2, 1] + m[1, 2], m[2, 2] - m[0, 0] - m[1, 1], 0], [m[2, 1] - m[1, 2], m[0, 2] - m[2, 0], m[1, 0] - m[0, 1], np.trace(m)]]) / 3
    w, v = np.linalg.eigh(k, UPLO="L"); return v[:, np.argmax(w)]

at = j["meshes"][0]["primitives"][0]["attributes"]
pos, nor, uv, jo, pe = (le(at[k]).copy() for k in ["POSITION", "NORMAL", "TEXCOORD_0", "JOINTS_0", "WEIGHTS_0"])
ind = le(j["meshes"][0]["primitives"][0]["indices"]).ravel()
sk = j["skins"][0]["joints"]; nomes = [j["nodes"][i]["name"] for i in sk]
ibm = le(j["skins"][0]["inverseBindMatrices"]).reshape(-1, 4, 4).transpose(0, 2, 1)
glob = {q: np.linalg.inv(ibm[k]) for k, q in enumerate(nomes)}      # a pose em que a pele foi presa

# Palma para +Z, dedos para +Y, polegar para -X; origem no meio da palma.
R = np.eye(4); R[:3, :3] = [[0, 0, 1], [0, -1, 0], [1, 0, 0]]
meio = (glob["wrist"][:3, 3] + glob["middle-finger-phalanx-proximal"][:3, 3]) / 2
R[:3, 3] = -R[:3, :3] @ meio
pos = pos @ R[:3, :3].T + R[:3, 3]; nor = nor @ R[:3, :3].T
glob = {q: R @ m for q, m in glob.items()}
for m in glob.values(): m[:3, :3] /= np.linalg.norm(m[:3, :3], axis=0)

DEDOS = {"thumb": "polegar", "index-finger": "indicador", "middle-finger": "medio", "ring-finger": "anelar", "pinky-finger": "minimo"}
def curto(q):
    for d, t in DEDOS.items():
        if q.startswith(d): return t + "_" + {"metacarpal": "0", "phalanx-proximal": "1", "phalanx-intermediate": "2", "phalanx-distal": "3", "tip": "4"}[q[len(d) + 1:]]
    return "punho"
glob = {curto(q): m for q, m in glob.items()}; nomes = [curto(q) for q in nomes]
pai = {}
for d in DEDOS.values():
    antes = "punho"
    for k in "01234":
        if d + "_" + k in glob: pai[d + "_" + k] = antes; antes = d + "_" + k

# ---- superfície lisa: uma volta de subdivisão de Loop, levando pesos e uv junto; a ponta do dedo deixa de ter quina.
pesos = np.zeros((len(pos), len(nomes)))
for k in range(4): np.add.at(pesos, (np.arange(len(pos)), jo[:, k]), pe[:, k])
_, um, volta = np.unique(np.round(pos, 6), axis=0, return_index=True, return_inverse=True); volta = volta.ravel()
P, U, W = pos[um], uv[um], pesos[um] / pesos[um].sum(1, keepdims=True)
T = volta[ind].reshape(-1, 3); T = T[(T[:, 0] != T[:, 1]) & (T[:, 1] != T[:, 2]) & (T[:, 2] != T[:, 0])]
def liso(P, U, W, T):
    ar = {}
    for a, b, c in T:
        for u, v, o in ((a, b, c), (b, c, a), (c, a, b)): ar.setdefault((min(u, v), max(u, v)), []).append(o)
    n = len(P); ch = list(ar); no = {e: n + i for i, e in enumerate(ch)}; viz = [set() for _ in range(n)]; borda = [[] for _ in range(n)]
    for (a, b), o in ar.items():
        viz[a].add(b); viz[b].add(a)
        if len(o) == 1: borda[a].append(b); borda[b].append(a)
    novo = [(P[a] + P[b]) * 0.375 + (P[o[0]] + P[o[1]]) * 0.125 if len(o) == 2 else (P[a] + P[b]) / 2 for (a, b), o in ar.items()]
    velho = []
    for i in range(n):
        if borda[i]: velho.append(P[i] * 0.75 + P[borda[i]].mean(0) * 0.25)
        else:
            k = len(viz[i]); q = 3 / 16 if k == 3 else 3 / (8 * k); velho.append(P[i] * (1 - k * q) + P[list(viz[i])].sum(0) * q)
    meio = lambda X: np.r_[X, np.stack([(X[a] + X[b]) / 2 for a, b in ch])]
    TT = [t for a, b, c in T for ab, bc, ca in [(no[min(a, b), max(a, b)], no[min(b, c), max(b, c)], no[min(c, a), max(c, a)])] for t in ((a, ab, ca), (ab, b, bc), (ca, bc, c), (ab, bc, ca))]
    return np.array(velho + novo), meio(U), meio(W), np.array(TT)
def normais(P, T):
    f = np.cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]]); m = np.zeros_like(P)
    for k in range(3): np.add.at(m, T[:, k], f)
    return m / np.maximum(np.linalg.norm(m, axis=1, keepdims=True), 1e-12)
P, U, W, T = liso(P, U, W, T)

# ---- unhas: lâmina curva pousada nas costas da ponta, com o canto redondo; fica por cima da pele meio décimo de milímetro.
def acerta(o, d):
    a, b, c = P[T[:, 0]], P[T[:, 1]], P[T[:, 2]]; e1, e2 = b - a, c - a; h = np.cross(d, e2); det = (e1 * h).sum(1); bom = np.abs(det) > 1e-14; det = np.where(bom, det, 1)
    s = o - a; u = (s * h).sum(1) / det; q = np.cross(s, e1); v = (q @ d) / det; k = (e2 * q).sum(1) / det
    k = np.where(bom & (u >= 0) & (v >= 0) & (u + v <= 1) & (k > 0), k, np.inf); return o + d * k.min() if np.isfinite(k.min()) else None
UP, UT, UW = [], [], []
for d, larg, comp in (("polegar", 0.0122, 0.0140), ("indicador", 0.0092, 0.0112), ("medio", 0.0095, 0.0116), ("anelar", 0.0088, 0.0108), ("minimo", 0.0074, 0.0092)):
    ponta, junta = glob[d + "_4"][:3, 3], glob[d + "_3"]; ax = ponta - junta[:3, 3]; ax /= np.linalg.norm(ax)
    cima = junta[:3, 1] - ax * (junta[:3, 1] @ ax); cima /= np.linalg.norm(cima); sd = np.cross(ax, cima); b0 = len(UP); nu, nv = 9, 7
    for i in range(nu):
        for k in range(nv):
            u = i / (nu - 1) * 2 - 1; v = k / (nv - 1) * 2 - 1; fora = max(abs(u), abs(v))
            r = fora / max(1e-9, (abs(u) ** 4 + abs(v) ** 4) ** 0.25) if fora else 0; x, y = u * r, v * r      # quadrado de canto redondo
            q = ponta + ax * comp * (y * 0.5 - 0.12) + sd * x * larg * 0.5; s = acerta(q + cima * 0.03, -cima); s = q if s is None else s
            UP.append(s + cima * (0.00045 if fora < 0.99 else -0.00025)); w0 = np.zeros(len(nomes)); w0[nomes.index(d + "_3")] = 1; UW.append(w0)
    for i in range(nu - 1):
        for k in range(nv - 1):
            a = b0 + i * nv + k; c = [a, a + nv, a + nv + 1, a + 1]; n0 = np.cross(np.array(UP[c[1]]) - UP[c[0]], np.array(UP[c[3]]) - UP[c[0]])
            if n0 @ cima < 0: c = c[::-1]
            UT += [(c[0], c[1], c[2]), (c[0], c[2], c[3])]
UP, UT, UW = np.array(UP), np.array(UT), np.array(UW)
nor = np.r_[normais(P, T), normais(UP, UT)]; ehunha = np.r_[np.zeros(len(P), bool), np.ones(len(UP), bool)]
T = np.r_[T, UT + len(P)]; pos = np.r_[P, UP]; uv = np.r_[U, np.zeros((len(UP), 2))]; W = np.r_[W, UW]; ind = T.ravel()
jo = np.argsort(-W, axis=1)[:, :4]; pe = np.take_along_axis(W, jo, 1); pe /= pe.sum(1, keepdims=True); jo = jo.astype("u1")

# Tom por vértice, multiplicado pela cor da pele no jogo.
cor = np.ones((len(pos), 3)); corado = np.array([1.05, 0.86, 0.82])
def mistura(k, c): global cor; cor = cor + (np.asarray(c) - cor) * np.clip(k, 0, 1)[:, None]
dono = np.array(nomes)[jo[np.arange(len(jo)), pe.argmax(1)]]
for d in DEDOS.values():
    p4, p3, p2, p1 = (glob[d + "_" + k] for k in ("4", "3", "2" if d != "polegar" else "1", "1"))
    meu = np.char.startswith(dono, d)
    comp = np.linalg.norm(p4[:3, 3] - p3[:3, 3])
    lo = (pos - p4[:3, 3]) @ p3[:3, :3]; ln = nor @ p3[:3, :3]          # x lado, y costas do dedo, -z ponta
    mistura(meu * np.clip(1 - np.abs(lo[:, 2] + 0.002) / comp * 1.4, 0, 1) * 0.55, corado)            # ponta corada
    for q in (p3, p2, p1):
        r = np.linalg.norm(pos - q[:3, 3], axis=1)
        mistura(meu * np.clip(1 - r / 0.013, 0, 1) * 0.55, corado * 0.9)      # nó e vinco
palma = np.clip(nor[:, 2], 0, 1) * np.isin(dono, [q for q in nomes if q[-1] in "0o"])
mistura(palma * 0.35, [1.04, 0.90, 0.86])
cor[ehunha] = [1.05, 0.93, 0.90]
cor = np.clip(cor / 1.05, 0, 1)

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
g = {"asset": {"version": "2.0", "copyright": "MIT, Copyright (c) 2019 Amazon (webxr-input-profiles, generic-hand); adaptado"}, "scene": 0, "scenes": [{"nodes": [len(nos) - 1]}], "nodes": nos,
    "meshes": [{"name": "Mao", "primitives": [prim]}], "materials": [{"name": "Pele", "pbrMetallicRoughness": {"metallicFactor": 0}}], "skins": [{"joints": list(range(len(nomes))), "inverseBindMatrices": poe(inv, "MAT4", 5126)}],
    "accessors": aces, "bufferViews": vistas, "buffers": [{"byteLength": sum(map(len, partes))}]}
t = json.dumps(g, separators=(",", ":")).encode(); t += b" " * (-len(t) % 4); d = b"".join(partes)
open(sys.argv[2], "wb").write(struct.pack("<III", 0x46546C67, 2, 28 + len(t) + len(d)) + struct.pack("<II", len(t), 0x4E4F534A) + t + struct.pack("<II", len(d), 0x004E4942) + d)
print(len(pos), "vértices", len(ind) // 3, "triângulos")
for q in ["punho", "polegar_4", "indicador_1", "indicador_4", "medio_4", "minimo_1", "minimo_4"]: print(q, np.round(glob[q][:3, 3], 3))
print("caixa", pos.min(0).round(3), pos.max(0).round(3), "costas do dedo", glob["medio_2"][:3, 1].round(2), "ponta", (-glob["medio_2"][:3, 2]).round(2))
