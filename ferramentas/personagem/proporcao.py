"""Ajusta a proporção do ferreiro já pronto: perna mais longa, cabeça menor, barriguinha.
    python3 -I proporcao.py entrada.glb entrada_juntas.json saida.glb saida_juntas.json
Remapeia vértices, juntas e matrizes de repouso juntos.
Não é acumulável: rodar sempre sobre o arquivo que sai de pele.py."""
import json, struct, sys
import numpy as np

PERNA, CABECA, BARRIGA, BOTA = 1.17, 0.915, 0.080, 0.15
ent, ej, sai, sj = sys.argv[1:5]
b = open(ent, 'rb').read()
n = struct.unpack('<I', b[12:16])[0]
g = json.loads(b[20:20 + n])
bruto = bytearray(b[20 + n + 8:])
TIPO = {5126: np.float32, 5123: np.uint16, 5121: np.uint8, 5125: np.uint32}
LARG = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4, 'MAT4': 16}

def ler(i):
    a = g['accessors'][i]; v = g['bufferViews'][a['bufferView']]
    o = v.get('byteOffset', 0) + a.get('byteOffset', 0)
    return np.frombuffer(bruto, TIPO[a['componentType']], a['count'] * LARG[a['type']], o).reshape(a['count'], -1).copy(), o

def gravar(i, m):
    a = g['accessors'][i]; _, o = ler(i)
    d = m.astype(TIPO[a['componentType']]).tobytes()
    bruto[o:o + len(d)] = d
    if 'min' in a: a['min'] = m.min(0).tolist(); a['max'] = m.max(0).tolist()

nomes = [g['nodes'][k]['name'] for k in g['skins'][0]['joints']]
pai = {}
for no in g['nodes']:
    for f in no.get('children', []):
        if 'name' in g['nodes'][f]: pai[g['nodes'][f]['name']] = no['name']
loc = {no['name']: np.array(no.get('translation', [0, 0, 0]), float) for no in g['nodes'] if no.get('name') in nomes}
def mundo(q): return loc[q] + (mundo(pai[q]) if pai.get(q) in loc else 0)
rep = {q: mundo(q) for q in nomes}
anca = rep['coxa_d'][1]
sobe = (anca - BOTA) * (PERNA - 1)

def y_novo(y):
    """Bota intacta, perna esticada, resto só sobe."""
    return np.where(y < BOTA, y, np.where(y < anca, BOTA + (y - BOTA) * PERNA, y + sobe))

novo = {}
for q in nomes:
    p = rep[q].copy()
    p[1] = y_novo(p[1]) if q.split('_')[0] in ('coxa', 'canela', 'pe') else p[1] + sobe
    novo[q] = p
cab0 = rep['cabeca']
ix = {q: i for i, q in enumerate(nomes)}
bracos = [ix[q] for q in nomes if q.split('_')[0] in ('braco', 'ante', 'mao', 'dedos')]
feitos = set()
for m in g['meshes']:
    for pr in m['primitives']:
        at = pr['attributes']
        if at['POSITION'] in feitos: continue
        feitos.add(at['POSITION'])
        P, _ = ler(at['POSITION']); J, _ = ler(at['JOINTS_0']); W, _ = ler(at['WEIGHTS_0']); N, _ = ler(at['NORMAL'])
        def peso(l): return sum(np.where(J == k, W, 0).sum(1) for k in l)
        wb = np.clip(peso(bracos), 0, 1); wc = np.clip(peso([ix['cabeca']]), 0, 1)
        y0 = P[:, 1].copy()
        P[:, 1] = y_novo(y0) * (1 - wb) + (y0 + sobe) * wb
        # Barriga: empurra a frente, mais no meio, sumindo nos lados e no peito.
        wt = np.clip(peso([ix['tronco'], ix['quadril'], ix['peito']]), 0, 1) * (1 - wb)
        frente = np.clip(-P[:, 2] / 0.10, 0, 1)
        meio = np.exp(-((y0 - (rep['tronco'][1] + 0.035)) / 0.115) ** 2) * np.exp(-(P[:, 0] / 0.17) ** 2)
        P[:, 2] -= BARRIGA * wt * frente * meio
        P[:, 0] *= 1 + 0.045 * wt * np.exp(-((y0 - rep['tronco'][1]) / 0.13) ** 2)
        c = novo['cabeca']
        k = 1 - (1 - CABECA) * wc
        P = c + (P - c) * k[:, None]
        gravar(at['POSITION'], P)
print('altura', P[:, 1].max(), 'sobe', sobe)
inv, _ = ler(g['skins'][0]['inverseBindMatrices'])
for q in nomes:
    # A malha nasce de braços abertos: a matriz guarda esse giro. Só a posição muda.
    B = np.linalg.inv(inv[ix[q]].reshape(4, 4).T.astype(float))
    perna = q.split('_')[0] in ('coxa', 'canela', 'pe')
    B[1, 3] = y_novo(B[1, 3]) if perna else B[1, 3] + sobe
    inv[ix[q]] = np.linalg.inv(B).T.reshape(-1)
gravar(g['skins'][0]['inverseBindMatrices'], inv)
info = json.load(open(ej))
for no in g['nodes']:
    q = no.get('name')
    if q in novo:
        t = novo[q] - (novo[pai[q]] if pai.get(q) in novo else 0)
        no['translation'] = [float(x) for x in t]
        info['juntas'][q] = [round(float(x), 4) for x in t]
info['refs']['no'] = [round(x * CABECA, 4) for x in info['refs']['no']]
info['corpo']['cranio'] = round(info['corpo']['cranio'] * CABECA, 4)
t = json.dumps(g, separators=(',', ':')).encode(); t += b' ' * (-len(t) % 4)
bruto += b'\0' * (-len(bruto) % 4)
with open(sai, 'wb') as f:
    f.write(struct.pack('<4sII', b'glTF', 2, 12 + 8 + len(t) + 8 + len(bruto)))
    f.write(struct.pack('<I4s', len(t), b'JSON') + t + struct.pack('<I4s', len(bruto), b'BIN\0') + bruto)
json.dump(info, open(sj, 'w'), indent=1)
