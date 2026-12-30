"""Tira do aprendiz as mãos e as botas, na pose de repouso, para os moradores usarem as mesmas peças.
Uso: python3 ferramentas/personagem/aldeao_pecas.py  ->  recursos/personagem/aldeao_pecas.json"""
import json, struct, numpy as np
from PIL import Image
R = 'recursos/personagem/'
b = open(R + 'aprendiz.glb', 'rb').read(); n = struct.unpack('<I', b[12:16])[0]; g = json.loads(b[20:20 + n]); d = b[28 + n:]
T = {5126: np.float32, 5125: np.uint32, 5123: np.uint16, 5121: np.uint8}; C = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4, 'MAT4': 16}
def acc(i):
    a = g['accessors'][i]; v = g['bufferViews'][a['bufferView']]
    return np.frombuffer(d, T[a['componentType']], a['count'] * C[a['type']], v.get('byteOffset', 0) + a.get('byteOffset', 0)).reshape(-1, C[a['type']])
pr = g['meshes'][0]['primitives'][0]; at = pr['attributes']
P, N, UV, J, W = (acc(at[k]).astype(float) for k in ('POSITION', 'NORMAL', 'TEXCOORD_0', 'JOINTS_0', 'WEIGHTS_0')); J = J.astype(int); I = acc(pr['indices']).reshape(-1, 3).astype(int)
js = [g['nodes'][i]['name'] for i in g['skins'][0]['joints']]; ib = acc(g['skins'][0]['inverseBindMatrices']).reshape(-1, 4, 4).transpose(0, 2, 1).astype(float)
info = json.load(open(R + 'aprendiz_juntas.json')); rep = {}
def rp(k):
    if k not in rep: rep[k] = np.array(info['juntas'][k]) + (rp(info['pai'][k]) if info['pai'][k] else 0)
    return rep[k]
M = ib.copy()
for i, k in enumerate(js): M[i, :3, 3] += rp(k)
Pn = sum(W[:, k:k + 1] * (np.einsum('nij,nj->ni', M[J[:, k], :3, :3], P) + M[J[:, k], :3, 3]) for k in range(4))
Nn = sum(W[:, k:k + 1] * np.einsum('nij,nj->ni', M[J[:, k], :3, :3], N) for k in range(4)); Nn /= np.maximum(np.linalg.norm(Nn, axis=1, keepdims=True), 1e-9)
dom = np.array([js[x] for x in J[np.arange(len(P)), W.argmax(1)]])
pin = np.asarray(Image.open(R + 'aprendiz_pintura.png').convert('RGB')).astype(float); mas = np.asarray(Image.open(R + 'aprendiz_mascara.png')).astype(float) / 255
uvc = UV[I].mean(1) % 1
cor = pin[(uvc[:, 1] * 1023).astype(int), (uvc[:, 0] * 1023).astype(int)]; pele = mas[(uvc[:, 1] * 511).astype(int), (uvc[:, 0] * 511).astype(int), 0] > .5
def lin(c): return (c / 255) ** 2.2
def peca(tri, nome):
    t = np.where(tri)[0]; vs, inv = np.unique(I[t].ravel(), return_inverse=True)
    # classe por vértice: maioria dos triângulos que o usam
    cl = np.zeros(len(vs)); q = np.zeros(len(vs)); np.add.at(cl, inv, np.repeat(pele[t], 3)); np.add.at(q, inv, 1); cl = cl / q > .5
    osso = sorted({js[j] for v in vs for j, w in zip(J[v], W[v]) if w > .02})
    print(nome, len(t), 'tri', len(vs), 'v', Pn[vs].min(0).round(3), Pn[vs].max(0).round(3), 'pele', cl.mean().round(2), 'ref', lin(cor[t][~pele[t]]).mean(0).round(3) if (~pele[t]).any() else '')
    return {'v': Pn[vs].round(4).ravel().tolist(), 'n': Nn[vs].round(3).ravel().tolist(), 'uv': UV[vs].round(5).ravel().tolist(), 'pele': cl.astype(int).tolist(),
            'ossos': osso, 'o': [osso.index(js[j]) if w > .02 else 0 for v in vs for j, w in zip(J[v], W[v])], 'w': [round(float(w), 3) if w > .02 else 0 for v in vs for w in W[v]], 'i': inv.ravel().tolist()}
c = Pn[I].mean(1); domt = dom[I]
if __name__ == '__main__':
    r = {}
    for l in 'de':
        s = 1 if l == 'd' else -1
        mao = np.isin(domt, [x for x in set(dom) if x.endswith('_' + l) and x[0:3] in ('mao', 'pol', 'ind', 'med', 'ane', 'min')]).all(1)
        r['mao_' + l] = peca(mao, 'mao_' + l)
        pe = np.isin(domt, ['pe_' + l, 'ponta_' + l, 'canela_' + l]).all(1)
        for y in np.arange(.2, .5, .03):
            t = pe & (abs(c[:, 1] - y) < .015); q = c[t]
            if len(q): print(l, round(y, 2), ((q.max(0) - q.min(0)) / 2).round(3)[[0, 2]], ((q.max(0) + q.min(0)) / 2).round(3)[[0, 2]], cor[t].mean(0).astype(int), pele[t].mean().round(2))
        r['bota_' + l] = peca(pe & (Pn[I][:, :, 1].max(1) < .36), 'bota_' + l)
    json.dump(r, open(R + 'aldeao_pecas.json', 'w'), separators=(',', ':'), allow_nan=False)
