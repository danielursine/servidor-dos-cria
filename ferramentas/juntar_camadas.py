#!/usr/bin/env python3
"""Empilha as texturas usadas nas construções numa tira só (Texture2DArray).

Assim uma casa inteira, com parede, viga e telhado, continua custando uma única
chamada de desenho no celular. Gera recursos/texturas/camadas.webp e dados/texturas.json.
Rode depois de pintar_texturas.py e confira slices/vertical em camadas.webp.import.
"""
import json, os, re
import numpy as np
from PIL import Image
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'); T = os.path.join(R, 'recursos', 'texturas')
# nome: metros que uma repetição cobre no mundo. A ORDEM é o número da camada: só acrescente no fim.
CAMADAS = {
    'gaia_madeira_casa_01': 1.6, 'gaia_telhado_telha-barro_01': 2.2, 'gaia_parede_reboco-creme_01': 3.0, 'gaia_pedra_cinza-quente_01': 2.0,
    'gaia_forja_fornalha-pedra_01': 1.6, 'gaia_forja_bigorna-ferro_01': 1.0, 'gaia_prop_barril_01': 1.0, 'gaia_prop_bau_01': 1.0,
    'gaia_prop_cerca_01': 1.4, 'gaia_arvore_tronco_01': 1.4, 'gaia_arvore_folhas_01': 1.7, 'gaia_arbusto_folhas_01': 1.3, 'gaia_minerio_ferro_01': 1.6,
    'mercurio_arvore_tronco-prateado_01': 1.4, 'mercurio_arvore_folhas-acafrao_01': 1.7, 'mercurio_madeira_meio-prateada_01': 1.6,
    'mercurio_minerio_mercurio_01': 1.6, 'mercurio_telhado_prateado_01': 2.4, 'mercurio_parede_pedra-clara_01': 2.6, 'mercurio_tecido_tenda_01': 1.8,
    'mercurio_pedra_marco-gravado_01': 1.3, 'mercurio_dodo_penas_01': 1.1, 'mercurio_dodo_couro_01': 0.7, 'mercurio_chao_terra-laranja_01': 3.0,
    'mercurio_chao_estrada-pedra_01': 3.4, 'comum_metal_ferro_01': 0.7, 'comum_metal_latao_01': 0.7, 'comum_metal_prata_01': 0.9,
    'comum_couro_marrom_01': 0.8, 'comum_pedra_molhada_01': 1.8, 'gaia_chao_terra-batida_01': 3.0}
assert len(CAMADAS) <= 31, 'a tira passaria de 16383 pixels'
tira = Image.new('RGB', (512, 512 * len(CAMADAS))); info = {}
for i, (n, m) in enumerate(CAMADAS.items()):
    im = Image.open(os.path.join(T, n.split('_')[0], n + '.png')).convert('RGB').resize((512, 512), Image.LANCZOS); tira.paste(im, (0, 512 * i))
    info[n[:-3]] = {'camada': i, 'metros': m, 'media': '#%02x%02x%02x' % tuple(int(v) for v in np.asarray(im).reshape(-1, 3).mean(0))}
tira.save(os.path.join(T, 'camadas.webp'), quality=88, method=6)
with open(os.path.join(R, 'dados', 'texturas.json'), 'w') as f: f.write('{\n' + ',\n'.join(f' "{k}":{json.dumps(v)}' for k, v in info.items()) + '\n}\n')
print(len(CAMADAS), 'camadas')
