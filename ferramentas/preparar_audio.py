#!/usr/bin/env python3
"""Corta, nivela e converte para OGG os sons CC0 usados no jogo, e escreve de onde veio cada um.

uso: python3 ferramentas/preparar_audio.py PASTA_SOUNDS MORE_SOUNDS_JSON
PASTA_SOUNDS: public/sounds do pacote npm game-sound-effects 0.2.6 (Kenney, OpenGameArt e FSD50K, tudo CC0).
MORE_SOUNDS_JSON: more-sounds.json do repositório ChrisWu132/game-sfx (origem de cada arquivo).
"""
import json, os, subprocess, sys
import numpy as np
from scipy.signal import butter, sosfilt, resample_poly
FONTE, ORIGEM = sys.argv[1], json.load(open(sys.argv[2]))
HZ = 44100
RAIZ = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "recursos", "sons")
SFX, AMB = os.path.join(RAIZ, "sfx"), os.path.join(RAIZ, "ambiente")
os.makedirs(SFX, exist_ok=True); os.makedirs(AMB, exist_ok=True)
usados = {}

def ler(n):
    r = subprocess.run(["ffmpeg", "-v", "error", "-i", f"{FONTE}/{n}.mp3", "-ac", "1", "-ar", str(HZ), "-f", "f32le", "-"], capture_output=True, check=True).stdout
    return np.frombuffer(r, np.float32).astype(np.float64)

def filtro(x, tipo, f): return sosfilt(butter(2, f, tipo, fs=HZ, output="sos"), x)
def tom(x, k):
    """k > 1 sobe o tom e encurta."""
    return np.interp(np.arange(0, len(x) - 1, k), np.arange(len(x)), x)
def sem_silencio(x, lim=0.02):
    a = np.abs(x); v = np.where(a > lim * a.max())[0]
    return x[max(0, v[0] - 60):v[-1] + 1]
def gravar(x, destino, q):
    p = subprocess.run(["ffmpeg", "-y", "-v", "error", "-f", "f32le", "-ar", str(HZ), "-ac", "1", "-i", "-", "-map_metadata", "-1", "-c:a", "libvorbis", "-q:a", str(q), destino], input=x.astype(np.float32).tobytes())
    assert p.returncode == 0, destino

def origem(n):
    pasta, arq = n.split("/")
    if pasta in ("opengameart", "freesound"):
        ev, i = arq.rsplit("-", 1)
        s = ORIGEM[ev][int(i) - 1]["from"]
        return ("OpenGameArt: " + "/".join(s.split("/")[2:])) if pasta == "opengameart" else "Freesound %s (FSD50K, marcado CC0)" % os.path.splitext(os.path.basename(s))[0]
    return "Kenney, " + {"rpg-audio": "RPG Audio", "impact-sounds": "Impact Sounds", "interface-sounds": "Interface Sounds"}[pasta] + ": " + arq

def camada(p):
    """p = nome ou (nome, {tom, ini, dur, ganho, grave, agudo})."""
    n, o = (p, {}) if isinstance(p, str) else p
    x = ler(n)
    if "ini" in o: x = x[int(o["ini"] * HZ):]
    x = sem_silencio(x)
    if "tom" in o: x = tom(x, o["tom"])
    if "dur" in o: x = x[:int(o["dur"] * HZ)]
    if "grave" in o: x = filtro(x, "lowpass", o["grave"])
    if "agudo" in o: x = filtro(x, "highpass", o["agudo"])
    return x / max(np.abs(x).max(), 1e-6) * o.get("ganho", 1.0), n

def sfx(nome, variantes, nivel=0.7, fim=0.04):
    for i, v in enumerate(variantes):
        cs = [camada(p) for p in (v if isinstance(v, list) else [v])]
        x = np.zeros(max(len(c[0]) for c in cs))
        for c, _ in cs: x[:len(c)] += c
        n = min(int(fim * HZ), len(x) // 2); x[-n:] *= np.linspace(1, 0, n); x[:40] *= np.linspace(0, 1, 40)
        # Volume pelo que o ouvido sente (os 80 ms mais fortes), sem passar do pico.
        j = int(0.08 * HZ); e = np.sqrt(np.convolve(x * x, np.ones(j) / j, "same").max())
        x *= min(0.26 * nivel / max(e, 1e-6), 0.92 / np.abs(x).max())
        gravar(x, f"{SFX}/{nome}_{i + 1}.ogg", 2)
        usados[f"sfx/{nome}_{i + 1}.ogg"] = sorted({origem(c[1]) for c in cs})

def laco(nome, fontes, dur, nivel=0.10, cola=1.2, **o):
    """Emenda o fim no começo com cruzamento, para o laço não estalar."""
    x = np.zeros(0)
    for n in fontes:
        y = ler(n)[int(0.05 * HZ):-int(0.05 * HZ)]
        c = min(int(cola * HZ), len(y) // 3)
        if len(x): c = min(c, len(x) // 3); k = np.sqrt(np.linspace(0, 1, c)); y[:c] = y[:c] * k + x[-c:] * k[::-1]; x = np.concatenate([x[:-c], y])
        else: x = y
    c = int(min(cola, len(x) / HZ / 4) * HZ); x = x[:int(dur * HZ) + c]
    k = np.sqrt(np.linspace(0, 1, c)); fim = x[-c:] * k[::-1]; x = x[:-c].copy(); x[:c] = x[:c] * k + fim
    if "grave" in o: x = filtro(x, "lowpass", o["grave"])
    if "agudo" in o: x = filtro(x, "highpass", o["agudo"])
    x *= nivel / max(np.sqrt((x * x).mean()), 1e-6)
    x = np.tanh(x * 1.1) / 1.1
    gravar(x, f"{AMB}/{nome}.ogg", 1); usados[f"ambiente/{nome}.ogg"] = [origem(n) for n in fontes]

O, F, K, I, U = "opengameart/", "freesound/", "rpg-audio/", "impact-sounds/", "interface-sounds/"
def serie(p, ns, **o): return [(p + str(n), o) if o else p + str(n) for n in ns]

# ---- passos
sfx("passo_grama", serie(I + "footstep_grass_00", range(5)), 0.5)
sfx("passo_pedra", serie(I + "footstep_concrete_00", range(5)), 0.5)
sfx("passo_madeira", serie(I + "footstep_wood_00", range(5)), 0.5)
sfx("passo_agua", [(O + "splash-2", {"dur": .3, "tom": 1.1}), (O + "splash-4", {}), (O + "splash-5", {"dur": .32})], 0.5)
# ---- corpo
sfx("pulo", [K + "cloth1", K + "cloth3"], 0.5)
sfx("queda", [[I + "impactSoft_heavy_000", (I + "footstep_grass_002", {"ganho": .6})], [I + "impactSoft_heavy_002", (I + "footstep_grass_004", {"ganho": .6})]], 0.7)
sfx("rolar", [[(K + "cloth2", {}), (O + "leaves-3", {"ganho": .5, "dur": .5})], [(K + "cloth4", {}), (O + "leaves-1", {"ganho": .5, "dur": .5})]], 0.6)
sfx("deslizar", [[(O + "leaves-5", {"dur": .8}), (K + "clothBelt", {"ganho": .5})], [(O + "leaves-2", {"dur": .8}), (K + "clothBelt2", {"ganho": .5})]], 0.6)
sfx("respingo", serie(O + "splash-", [1, 2, 5]), 0.6)
sfx("nadar", [(O + "swim-1", {}), (O + "swim-1", {"tom": 1.15})], 0.5)
sfx("dano", [[I + "impactPunch_heavy_001", (O + "breath-1", {"ganho": .7, "tom": .9})], [I + "impactPunch_heavy_003", (O + "breath-2", {"ganho": .7, "tom": .85})]], 0.9)
# ---- lâminas no ar
sfx("corte_leve", [(O + "whoosh-4", {"dur": .32, "tom": 1.5}), [(O + "whoosh-2", {}), (O + "whoosh-4", {"tom": 1.8, "dur": .25, "ganho": .5})], [(O + "whoosh-5", {}), (O + "whoosh-4", {"tom": 1.65, "dur": .28, "ganho": .5})]], 0.5)
sfx("corte_pesado", [[(O + "whoosh-4", {"tom": .8}), (O + "whoosh-1", {"grave": 700, "dur": .7, "ganho": .8})], [(O + "whoosh-4", {"tom": .7}), (O + "whoosh-1", {"grave": 600, "tom": 1.1, "dur": .7, "ganho": .8})]], 0.8)
sfx("adaga_ar", [(O + "whoosh-2", {"tom": 1.25}), (O + "whoosh-5", {"tom": 1.2}), (O + "whoosh-5", {"tom": 1.4})], 0.42)
sfx("machado_ar", [[(O + "whoosh-4", {"tom": .9}), (K + "beltHandle1", {"ganho": .25, "dur": .3})], [(O + "whoosh-4", {"tom": .82}), (K + "beltHandle2", {"ganho": .25, "dur": .3})]], 0.7)
sfx("lanca_ar", [(O + "whoosh-4", {"tom": 1.25, "dur": .4, "agudo": 500}), (O + "whoosh-4", {"tom": 1.35, "dur": .4, "agudo": 600})], 0.55)
sfx("corte_fino", [[(K + "drawKnife1", {"tom": 1.5, "dur": .3, "ganho": .6}), (O + "whoosh-2", {"tom": 1.3})], [(K + "drawKnife2", {"tom": 1.6, "dur": .3, "ganho": .6}), (O + "whoosh-5", {"tom": 1.3})], [(K + "drawKnife3", {"tom": 1.55, "dur": .3, "ganho": .6}), (O + "whoosh-2", {"tom": 1.5})]], 0.5)
# ---- pancadas
sfx("acerto", [[I + "impactPunch_medium_00%d" % i, (K + "knifeSlice" + ("2" if i % 2 else ""), {"ganho": .55, "dur": .35})] for i in (0, 1, 2, 4)], 0.75)
sfx("acerto_forte", [[I + "impactPunch_heavy_00%d" % i, (I + "impactSoft_heavy_00%d" % i, {"ganho": .9}), (O + "squish-%d" % (i + 1), {"ganho": .4})] for i in (0, 2, 4)], 1.0)
sfx("corte", [(K + "knifeSlice", {"tom": 1.15}), (K + "knifeSlice2", {"tom": 1.1}), (K + "chop", {"tom": 1.2})], 0.45)
sfx("mob_morre", [[I + "impactSoft_heavy_001", (O + "squish-3", {"ganho": .7}), (O + "zombie-3", {"tom": 1.3, "ganho": .35})], [I + "impactSoft_heavy_003", (O + "squish-4", {"ganho": .7}), (O + "zombie-5", {"tom": 1.25, "ganho": .35})]], 0.85)
# ---- defesa
sfx("aparar", [[I + "impactPlate_light_00%d" % i, (O + "clang-%d" % (i + 1), {"tom": 1.5, "dur": .9, "ganho": .8})] for i in (0, 1, 2)], 0.95)
sfx("bloqueio", [[I + "impactMetal_heavy_00%d" % i, (I + "impactWood_heavy_00%d" % i, {"ganho": .5})] for i in (0, 1, 3)], 0.8)
sfx("escudo", [[I + "impactPlate_heavy_00%d" % i, (I + "impactWood_heavy_00%d" % i, {"ganho": .8})] for i in (0, 2, 4)], 0.85)
# ---- arco, besta, bumerangue
sfx("arco", [[(I + "impactWood_light_00%d" % i, {"ganho": .5}), (O + "whip-1", {"tom": 1.5, "dur": .16, "grave": 2600, "ganho": .6}), (O + "whoosh-2", {"tom": .8})] for i in (0, 2, 3)], 0.7)
sfx("besta", [[(O + "lever-1", {}), (I + "impactWood_medium_001", {"ganho": .8}), (O + "whoosh-2", {"tom": .75})], [(O + "lever-2", {}), (I + "impactWood_medium_003", {"ganho": .8}), (O + "whoosh-2", {"tom": .7})]], 0.85)
sfx("flecha_voa", [(O + "arrow-1", {"dur": 1.0, "tom": 1.4}), (O + "arrow-2", {"dur": 1.0, "tom": 1.5})], 0.45, .3)
sfx("flecha_madeira", [[I + "impactWood_light_00%d" % i, (I + "impactPlank_medium_00%d" % i, {"ganho": .5})] for i in (1, 3, 4)], 0.65)
sfx("flecha_carne", [[I + "impactSoft_medium_00%d" % i, (O + "squish-%d" % (i + 1), {"ganho": .5, "tom": 1.2})] for i in (0, 2, 4)], 0.65)
sfx("flecha_metal", [(I + "impactMetal_light_00%d" % i, {"tom": 1.25}) for i in (0, 2, 4)], 0.6)
sfx("flecha_chao", [(I + "impactSoft_medium_001", {"tom": 1.3}), (I + "impactSoft_medium_003", {"tom": 1.35})], 0.45)
sfx("bume_vai", [(O + "whoosh-4", {"tom": 1.05}), (O + "whoosh-4", {"tom": 1.15})], 0.55)
sfx("bume_gira", [(O + "wing_flap-2", {"tom": 1.6, "dur": .2}), (O + "wing_flap-2", {"tom": 1.8, "dur": .2})], 0.3)
sfx("bume_pega", [[I + "impactWood_light_001", (K + "dropLeather", {"ganho": .6})], [I + "impactWood_light_002", (K + "handleSmallLeather", {"ganho": .6, "dur": .25})]], 0.55)
# ---- mundo
sfx("pegar", [K + "handleSmallLeather", K + "handleSmallLeather2"], 0.45)
sfx("moeda", [K + "handleCoins", K + "handleCoins2"], 0.5)
sfx("bau", [[(O + "unlock-1", {}), (K + "creak2", {"dur": .7, "ganho": .8})], [(O + "unlock-2", {}), (K + "creak3", {"dur": .7, "ganho": .8})]], 0.6, .2)
sfx("porta", [K + "doorOpen_1", K + "doorOpen_2"], 0.6)
sfx("porta_fecha", [K + "doorClose_1", K + "doorClose_3"], 0.6)
sfx("machado", [O + "wood_chop-2", O + "wood_chop-3", O + "wood_chop-4"], 0.8)
sfx("picareta", serie(I + "impactMining_00", [0, 1, 3, 4]), 0.75)
sfx("madeira", serie(I + "impactWood_medium_00", [0, 2, 4]), 0.6)
sfx("pedra", serie(I + "impactGeneric_light_00", [0, 2, 3]), 0.6)
sfx("folhas", serie(O + "leaves-", [1, 3, 5]), 0.4)
sfx("arvore_cai", [(O + "wood_chop-1", {})], 0.9, .3)
sfx("raro", [(O + "chime-4", {}), (O + "chime-3", {})], 0.6, .2)
sfx("lendario", [[(O + "chime-1", {}), (O + "magic-1", {"ganho": .6}), (I + "impactBell_heavy_002", {"ganho": .5})]], 0.85, .3)
# ---- interface
sfx("menu", [(U + "select_001", {}), (U + "select_002", {})], 0.32)
sfx("ok", [(U + "confirmation_001", {})], 0.4)
sfx("voltar", [(U + "back_001", {}), (U + "back_002", {})], 0.36)
sfx("nao", [(U + "error_004", {}), (U + "error_006", {})], 0.4)
# ---- forja
sfx("martelo_macio", [[(I + "impactMetal_medium_00%d" % i, {"tom": .8, "grave": 2600}), (I + "impactSoft_heavy_00%d" % i, {"ganho": .7})] for i in (0, 1, 2, 3)], 0.85)
sfx("martelo_duro", [[(O + "clang-%d" % (i + 1), {"tom": 1.15, "dur": 1.1}), (I + "impactMetal_heavy_00%d" % i, {"ganho": .7})] for i in (0, 1, 2)], 0.85, .25)
sfx("trinca", [[(O + "ice-3", {"tom": 1.2, "dur": .5}), (O + "twig_snap-1", {"ganho": .9})], [(O + "ice-4", {"tom": 1.2, "dur": .5}), (O + "twig_snap-2", {"ganho": .9})]], 0.7, .15)
sfx("tempera_agua", [[(F + "frying_sizzle-2", {"dur": 2.4}), (O + "splash-1", {"ganho": .8}), (O + "hiss-1", {"ganho": .9})], [(F + "frying_sizzle-2", {"ini": 4, "dur": 2.4}), (O + "splash-5", {"ganho": .8}), (O + "hiss-3", {"ganho": .9})]], 0.9, 1.6)
sfx("tempera_oleo", [[(F + "frying_sizzle-4", {"dur": 2.0, "grave": 1500}), (O + "bubbles-2", {"ganho": .7, "tom": .7})], [(F + "frying_sizzle-4", {"ini": 5, "dur": 2.0, "grave": 1300}), (O + "bubbles-5", {"ganho": .7, "tom": .7})]], 0.65, 1.2)
sfx("rebolo", [(K + "drawKnife%d" % i, {"tom": .9}) for i in (1, 2, 3)], 0.4, .1)
sfx("montagem", [[(K + "metalLatch", {}), (I + "impactWood_medium_001", {"ganho": .7})], [(K + "metalClick", {}), (I + "impactWood_medium_003", {"ganho": .7})]], 0.7)
sfx("fole", [(O + "breath-3", {"ini": .2, "dur": .9, "tom": .7}), (O + "whoosh-1", {"dur": .9, "grave": 1500})], 0.5, .3)
sfx("res_comum", [[I + "impactMetal_medium_002", (O + "bell-2", {"ganho": .5})]], 0.6)
sfx("res_epico", [[(I + "impactBell_heavy_001", {"dur": 1.6}), (O + "chime-2", {"ganho": .7})]], 0.8, .5)
sfx("res_lendario", [[(I + "impactBell_heavy_000", {"tom": .8}), (O + "chime-1", {"ganho": .9}), (O + "magic-4", {"ganho": .7}), (O + "drum-5", {"ganho": .8})]], 1.0, .5)
# ---- Vênus e o Romântico
sfx("petala", [(O + "leaves-3", {"tom": 1.9, "agudo": 900}), (O + "wing_flap-2", {"tom": 2.1, "agudo": 500}), (O + "leaves-1", {"tom": 2.0, "agudo": 900})], 0.4)
sfx("espinho", [[(O + "twig_snap-1", {}), (O + "ground_slam-3", {"ganho": .7}), (O + "leaves-3", {"ganho": .5, "dur": .4})], [(O + "twig_snap-2", {"tom": 1.1}), (O + "ground_slam-4", {"ganho": .7}), (O + "leaves-1", {"ganho": .5, "dur": .4})]], 0.75)
sfx("rosa", [[(O + "magic-2", {"tom": .85, "ganho": .7}), (O + "leaves-1", {"ganho": .6})], [(O + "magic-3", {"tom": .8, "ganho": .7, "dur": 1.2}), (O + "leaves-3", {"ganho": .6})]], 0.55, .25)
sfx("coracao", [(O + "heartbeat-1", {}), (O + "heartbeat-1", {"tom": .94})], 0.9)
# ---- cogumelos e duendes
sfx("duende_ri", [(O + "laugh-1", {"tom": 2.15, "dur": .8}), (O + "laugh-2", {"tom": 2.2, "dur": .85}), (O + "laugh-1", {"tom": 2.5, "dur": .7})], 0.5, .12)
sfx("garrafa", [[(U + "glass_001", {}), (O + "pop-1", {"ganho": .8})], [(U + "glass_002", {}), (O + "pop-5", {"ganho": .8})]], 0.55)
sfx("rolha", [(O + "pop-3", {"tom": .9}), (O + "pop-2", {"tom": .8})], 0.6)
sfx("cogumelo_estoura", [[(O + "pop-1", {"tom": .6}), (O + "squish-2", {"ganho": .7}), (O + "hiss-2", {"ganho": .6})], [(O + "pop-5", {"tom": .6}), (O + "squish-1", {"ganho": .7}), (O + "hiss-4", {"ganho": .6})]], 0.75, .2)
sfx("fumaca", [(O + "hiss-2", {"tom": .6, "grave": 2400}), (O + "hiss-4", {"tom": .65, "grave": 2400})], 0.4, .4)
sfx("isqueiro", [(F + "lighter-4", {}), (F + "lighter-3", {})], 0.5)
sfx("tragada", [(O + "breath-3", {"dur": 1.1, "tom": .9}), (O + "breath-3", {"dur": 1.1, "tom": .82})], 0.4, .4)
sfx("gota", [(F + "drip-1", {"dur": .5}), (F + "drip-2", {"dur": .5}), (F + "drip-3", {"dur": .5})], 0.4, .15)
sfx("copo", [(O + "dishes-%d" % i, {}) for i in (1, 2, 3, 4)] + [F + "porcelain-2"], 0.4)
sfx("coruja", [(F + "owl-2", {})], 0.35, .3)
sfx("passaro", [(O + "bird-3", {}), (O + "bird-4", {}), (O + "bird-5", {})], 0.35, .2)

# ---- ambiente em laço
laco("vento", [O + "wind-4"], 13, .075, 2.0)
laco("vento_oco", [O + "wind-1", O + "wind-2"], 10, .08, 1.5, grave=1800)
laco("floresta", [O + "forest-1"], 13, .07, 2.0)
laco("jardim", [O + "forest-3"], 13, .07, 2.0, agudo=250)
laco("grilos", [O + "crickets-2"], 13, .055, 2.0)
laco("rio", [O + "water_flow-2"], 7.5, .11, 1.0)
laco("fogueira", [O + "campfire-1"], 13, .10, 1.5)
laco("conversa", [O + "crowd-1"], 13, .08, 2.0, grave=1500)
laco("gotas", [F + "drip-4", F + "drip-3"], 8, .05, .8)

json.dump(usados, open(os.path.join(RAIZ, "origem.json"), "w"), ensure_ascii=False, indent=1)
tam = sum(os.path.getsize(os.path.join(d, f)) for d in (SFX, AMB) for f in os.listdir(d) if f.endswith(".ogg"))
print(len(usados), "arquivos,", round(tam / 1024), "KB")
