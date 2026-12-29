"""Ler e gravar glTF com pele, só o que a montagem do herói precisa. Metros, frente = +z, direita dele = -x."""
import json, os, struct
import numpy as np
T = {5121: 'u1', 5123: 'u2', 5125: 'u4', 5126: 'f4'}; C = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4, 'MAT4': 16}

def quat(q):
    x, y, z, w = q; return np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)], [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)], [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])

def ler(caminho):
    """{'juntas': [nome], 'pai': [i], 'loc': [(t, q)], 'pecas': {nome: {P, N, U, W, F}}}; W é denso, por nome de junta."""
    b = open(caminho, 'rb').read()
    if b[:4] == b'glTF': n = struct.unpack('<I', b[12:16])[0]; g = json.loads(b[20:20 + n]); bins = [b[28 + n:]]
    else: g = json.loads(b); bins = [open(os.path.join(os.path.dirname(caminho), x['uri']), 'rb').read() for x in g['buffers']]
    def ac(i):
        a = g['accessors'][i]; v = g['bufferViews'][a['bufferView']]; t = np.dtype(T[a['componentType']]); c = C[a['type']]; o = v.get('byteOffset', 0) + a.get('byteOffset', 0); passo = v.get('byteStride', t.itemsize * c)
        cru = np.frombuffer(bins[v['buffer']], 'u1', passo * (a['count'] - 1) + t.itemsize * c, o); return np.lib.stride_tricks.as_strided(cru, (a['count'], t.itemsize * c), (passo, 1)).copy().view(t).reshape(-1, c)
    nos = g['nodes']; J = g['skins'][0]['joints']; nome = [nos[k]['name'] for k in J]; pai = [-1] * len(J)
    for i, k in enumerate(J):
        for f in nos[k].get('children', []):
            if f in J: pai[J.index(f)] = i
    loc = [(np.array(nos[k].get('translation', [0, 0, 0]), float), np.array(nos[k].get('rotation', [0, 0, 0, 1]), float)) for k in J]; pecas = {}
    for no in nos:
        if 'mesh' not in no or 'skin' not in no: continue
        mapa = np.array([nome.index(nos[k]['name']) for k in g['skins'][no['skin']]['joints']]); base = 0; L = []
        for p in g['meshes'][no['mesh']]['primitives']:
            a = p['attributes']; v = ac(a['POSITION']).astype(float); j = mapa[ac(a['JOINTS_0']).astype(int)]; w = ac(a['WEIGHTS_0']).astype(float); D = np.zeros((len(v), len(nome)))
            for k in range(4): np.add.at(D, (np.arange(len(v)), j[:, k]), w[:, k])
            L.append((v, ac(a['NORMAL']).astype(float), ac(a['TEXCOORD_0']).astype(float), D / D.sum(1, keepdims=True), ac(p['indices']).reshape(-1, 3).astype(int) + base)); base += len(v)
        pecas[no['name']] = dict(zip('PNUWF', (np.vstack([x[i] for x in L]) for i in range(5))))
    return dict(juntas=nome, pai=pai, loc=loc, pecas=pecas)

def repouso(e, esc=None):
    """posição e rotação globais de cada junta; esc = escala da distância até os filhos, no eixo do próprio osso."""
    n = len(e['juntas']); pos, rot = [None] * n, [None] * n
    def anda(i):
        if pos[i] is not None: return
        t, q = e['loc'][i]; r = quat(q); p = e['pai'][i]
        if p < 0: pos[i], rot[i] = t.copy(), r; return
        anda(p); pos[i] = pos[p] + rot[p] @ (t * (esc[p] if esc is not None else 1)); rot[i] = rot[p] @ r
    [anda(i) for i in range(n)]; return np.array(pos), np.array(rot)

def gravar(caminho, e, pos, rot, malhas, materiais):
    """malhas: {nome: dict(P, N, U, W, F, mat, cor?)}; materiais: {nome: dict(base=png|None, normal=png|None, cor, rug, metal, emite)}"""
    bl = bytearray(); bv, ac, im, tx, mt = [], [], [], [], []
    def junta(x, alvo=None):
        while len(bl) % 4: bl.append(0)
        bv.append({'buffer': 0, 'byteOffset': len(bl), 'byteLength': len(x), **({'target': alvo} if alvo else {})}); bl.extend(x); return len(bv) - 1
    def acc(a, ct, ty, alvo=None, mm=False):
        d = {'bufferView': junta(a.tobytes(), alvo), 'componentType': ct, 'count': len(a), 'type': ty}
        if mm: d['min'] = a.min(0).tolist(); d['max'] = a.max(0).tolist()
        ac.append(d); return len(ac) - 1
    def tex(f): im.append({'bufferView': junta(open(f, 'rb').read()), 'mimeType': 'image/png'}); tx.append({'source': len(im) - 1, 'sampler': 0}); return {'index': len(tx) - 1}
    nm = list(materiais); feitas = {}
    for k in nm:
        m = materiais[k]; d = {'name': k, 'pbrMetallicRoughness': {'baseColorFactor': list(m.get('cor', (1, 1, 1))) + [1], 'roughnessFactor': m.get('rug', .9), 'metallicFactor': m.get('metal', 0)}, 'doubleSided': m.get('dois', False)}
        if m.get('base'): d['pbrMetallicRoughness']['baseColorTexture'] = tex(m['base'])
        if m.get('normal'): d['normalTexture'] = tex(m['normal'])
        if m.get('emite'): d['emissiveFactor'] = list(m['emite'])
        mt.append(d)
    n = len(e['juntas']); nos = []
    for i in range(n):
        p = e['pai'][i]; t = pos[i] if p < 0 else rot[p].T @ (pos[i] - pos[p]); nos.append({'name': e['juntas'][i], 'translation': [float(x) for x in t], 'rotation': [float(x) for x in e['loc'][i][1]]})
    for i in range(n):
        f = [k for k in range(n) if e['pai'][k] == i]
        if f: nos[i]['children'] = f
    ib = np.zeros((n, 4, 4), 'f4')
    for i in range(n): m = np.eye(4); m[:3, :3] = rot[i].T; m[:3, 3] = -rot[i].T @ pos[i]; ib[i] = m.T
    raizes = [i for i in range(n) if e['pai'][i] < 0]; pele = [{'joints': list(range(n)), 'inverseBindMatrices': acc(ib.reshape(-1, 16), 5126, 'MAT4'), 'skeleton': raizes[0]}]; ms = []; cena = list(raizes)
    for k, x in malhas.items():
        o = np.argsort(-x['W'], 1)[:, :4]; w = np.take_along_axis(x['W'], o, 1); w /= w.sum(1, keepdims=True); o = np.where(w > 0, o, 0)
        at = {'POSITION': acc(x['P'].astype('f4'), 5126, 'VEC3', 34962, True), 'NORMAL': acc(x['N'].astype('f4'), 5126, 'VEC3', 34962), 'TEXCOORD_0': acc(x['U'].astype('f4'), 5126, 'VEC2', 34962), 'JOINTS_0': acc(o.astype('u2'), 5123, 'VEC4', 34962), 'WEIGHTS_0': acc(w.astype('f4'), 5126, 'VEC4', 34962)}
        if 'cor' in x: at['COLOR_0'] = acc(np.c_[x['cor'], np.ones(len(x['P']))].astype('f4'), 5126, 'VEC4', 34962)
        ms.append({'name': k, 'primitives': [{'attributes': at, 'indices': acc(x['F'].reshape(-1).astype('u4'), 5125, 'SCALAR', 34963), 'material': nm.index(x['mat'])}]}); nos.append({'name': k, 'mesh': len(ms) - 1, 'skin': 0}); cena.append(len(nos) - 1)
    g = {'asset': {'version': '2.0'}, 'scene': 0, 'scenes': [{'nodes': cena}], 'nodes': nos, 'skins': pele, 'meshes': ms, 'materials': mt, 'accessors': ac, 'bufferViews': bv, 'buffers': [{'byteLength': len(bl)}]}
    if im: g['images'] = im; g['textures'] = tx; g['samplers'] = [{'magFilter': 9729, 'minFilter': 9987}]
    j = json.dumps(g).encode(); j += b' ' * (-len(j) % 4); bl += b'\0' * (-len(bl) % 4)
    open(caminho, 'wb').write(struct.pack('<4sII', b'glTF', 2, 28 + len(j) + len(bl)) + struct.pack('<I4s', len(j), b'JSON') + j + struct.pack('<I4s', len(bl), b'BIN\0') + bytes(bl))

def normais(P, F, chave=None):
    """normal suave, costuras de textura unidas pela posição."""
    _, inv = np.unique((P * 20000).round(), axis=0, return_inverse=True) if chave is None else (0, chave); inv = inv.ravel(); fn = np.cross(P[F[:, 1]] - P[F[:, 0]], P[F[:, 2]] - P[F[:, 0]]); n = np.zeros((inv.max() + 1, 3))
    for a in range(3): np.add.at(n, inv[F[:, a]], fn)
    n = n[inv]; return n / (np.linalg.norm(n, axis=1, keepdims=True) + 1e-12)

def so_faces(x, m):
    F = x['F'][m]; u, i = np.unique(F, return_inverse=True); return {**{k: v[u] for k, v in x.items() if isinstance(v, np.ndarray) and k != 'F'}, 'F': i.reshape(-1, 3), **{k: v for k, v in x.items() if not isinstance(v, np.ndarray)}}
