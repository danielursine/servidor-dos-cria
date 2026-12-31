#!/usr/bin/env python3
"""Modela no Blender o relógio de bolso, a corrente e a braçadeira de couro.
Uso: python relogio_blender.py recursos/personagem/relogio_bolso.glb    (precisa de bpy 5)
Frente para +Z, coroa em +Y; raio da caixa 0,084. A cor do vértice é a cor da peça; alfa 1 = metal, 0 = fosco."""
import math, sys
import bpy, bmesh
from mathutils import Matrix, Vector

OURO, CLARO, FUNDO = (0.87, 0.70, 0.40), (0.96, 0.84, 0.58), (0.62, 0.46, 0.24)
COURO, TIRA, LINHA = (0.66, 0.46, 0.32), (0.50, 0.33, 0.225), (0.82, 0.66, 0.46)
bpy.ops.wm.read_factory_settings(use_empty=True)
cena = bpy.context.scene

def linear(c): return tuple(((x + 0.055) / 1.055) ** 2.4 if x > 0.04045 else x / 12.92 for x in c)

class Peca:
    def __init__(s, nome): s.nome = nome; s.b = bmesh.new(); s.cor = s.b.loops.layers.float_color.new("Cor")
    def pinta(s, faces, cor, metal=1.0):
        for f in faces:
            f.smooth = True
            for l in f.loops: l[s.cor] = (*linear(cor), metal)
    def grade(s, aneis, cor, metal=1.0, fecha=True, m=Matrix(), tampas=(False, False)):
        """Liga anéis de pontos vizinhos; cada anel é uma lista de Vector, ou um ponto só (ponta)."""
        v = [[s.b.verts.new(m @ p) for p in a] for a in aneis]; fs = []
        for a, b in zip(v, v[1:]):
            n = max(len(a), len(b))
            for i in range(n if fecha else n - 1):
                k = (i + 1) % n
                q = [a[i], a[k], b[k], b[i]] if len(a) > 1 and len(b) > 1 else [a[i], a[k], b[0]] if len(a) > 1 else [a[0], b[k], b[i]]
                fs.append(s.b.faces.new(q))
        for t, a in zip(tampas, (v[0][::-1], v[-1])):
            if t: fs.append(s.b.faces.new(a))
        s.pinta(fs, cor, metal); return fs
    def torno(s, perfil, cor, n=48, m=Matrix(), metal=1.0, onda=None):
        """Perfil [(raio, z)] girado em volta de Z."""
        an = []
        for r, z in perfil:
            an.append([Vector((0, 0, z))] if r == 0 else [Vector((math.cos(t) * r * (onda(i, r) if onda else 1), math.sin(t) * r * (onda(i, r) if onda else 1), z)) for i, t in ((i, math.tau * i / n) for i in range(n))])
        return s.grade(an, cor, metal, m=m)
    def tubo(s, pontos, g, cor, lados=6, fecha=False, metal=1.0, m=Matrix(), chato=1.0):
        n = len(pontos); an = []; lado = None
        for i, p in enumerate(pontos):
            t = (pontos[(i + 1) % n] - pontos[i - 1]) if fecha else (pontos[min(i + 1, n - 1)] - pontos[max(i - 1, 0)])
            t.normalize()
            lado = (Vector((0, 0, 1)) if abs(t.z) < 0.9 else Vector((1, 0, 0))) if lado is None else lado
            lado = (lado - t * lado.dot(t)).normalized(); o = t.cross(lado)
            an.append([p + (lado * math.cos(a) * chato + o * math.sin(a)) * g for a in (math.tau * k / lados for k in range(lados))])
        if fecha: an.append(an[0])
        s.grade(an, cor, metal, m=m, tampas=(not fecha, not fecha))
    def chapa(s, pts, z0, z1, cor, quina=0.0, metal=1.0, m=Matrix()):
        c = sum((Vector((*p, 0)) for p in pts), Vector()) / len(pts)
        def anel(z, k): return [Vector((*p, 0)) + (c - Vector((*p, 0))).normalized() * k + Vector((0, 0, z)) for p in pts]
        s.grade([anel(z0, 0), anel(z1 - quina, 0), anel(z1, quina)], cor, metal, m=m, tampas=(False, True))
    def pronta(s, origem=(0, 0, 0), angulo=38):
        bmesh.ops.remove_doubles(s.b, verts=s.b.verts, dist=1e-6)
        s.b.normal_update()
        for e in s.b.edges: e.smooth = not (len(e.link_faces) == 2 and e.calc_face_angle(0) > math.radians(angulo))
        me = bpy.data.meshes.new(s.nome); bmesh.ops.translate(s.b, verts=s.b.verts, vec=-Vector(origem)); s.b.to_mesh(me); s.b.free(); me.materials.append(mat)
        me.color_attributes.active_color = me.color_attributes["Cor"]
        o = bpy.data.objects.new(s.nome, me); o.location = origem; cena.collection.objects.link(o)
        print(s.nome, sum(len(p.vertices) - 2 for p in me.polygons), "triângulos"); return o

# O exportador só leva a cor do vértice quando algum material a usa.
mat = bpy.data.materials.new("Cor"); mat.use_nodes = True
no = mat.node_tree.nodes.new("ShaderNodeVertexColor"); no.layer_name = "Cor"; bsdf = next(n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
mat.node_tree.links.new(no.outputs[0], bsdf.inputs["Base Color"]); mat.node_tree.links.new(no.outputs[1], bsdf.inputs["Alpha"])

EIXO_Y = Matrix.Rotation(math.radians(-90), 4, "X")      # torno em volta de Y

# ------------------------------------------------ caixa
c = Peca("Caixa")
c.torno([(0, -0.024), (0.040, -0.0235), (0.066, -0.020), (0.0785, -0.012), (0.0825, -0.0035)], OURO)
c.torno([(0.0825, -0.0035), (0.0845, -0.0030), (0.0852, 0.0000), (0.0845, 0.0030), (0.0825, 0.0035)], CLARO)
c.torno([(0.0825, 0.0035), (0.0832, 0.0060), (0.0822, 0.0088), (0.0795, 0.0106), (0.0762, 0.0110)], OURO)
c.torno([(0.0762, 0.0110), (0.0750, 0.0124), (0.0732, 0.0126), (0.0718, 0.0116), (0.0708, 0.0085)], CLARO)
c.torno([(0.0105, 0.080), (0.0095, 0.0855), (0.0078, 0.0875), (0.0078, 0.0905)], OURO, 16, EIXO_Y)
c.torno([(0.0078, 0.0905), (0.0118, 0.0915), (0.0128, 0.0935), (0.0128, 0.0995), (0.0112, 0.1020), (0, 0.1030)], CLARO, 32, EIXO_Y, onda=lambda i, r: 1.0 if r < 0.0125 else (1.03 if i % 2 else 0.94))
c.tubo([Vector((math.cos(a) * 0.0165, 0.1005 + math.sin(a) * 0.0150, 0)) for a in (math.radians(-28 + 236 * i / 18) for i in range(19))], 0.0021, OURO, 8)
for x in (-0.0115, 0.0, 0.0115): c.torno([(0, x - 0.0052), (0.0034, x - 0.0052), (0.0034, x + 0.0052), (0, x + 0.0052)], FUNDO if x else CLARO, 12, Matrix.Translation((0, -0.0850, 0.0105)) @ Matrix.Rotation(math.radians(90), 4, "Y"))
c.pronta()

# ------------------------------------------------ tampa, fechada; a origem é a dobradiça
t = Peca("Tampa"); HZ = 0.0115; LR = 0.0775; Z = 0.0135
def volta(perfil, cor): t.torno(perfil[::-1], cor)      # escrito do centro para a beira e de volta por dentro
volta([(0, Z + 0.0088), (0.020, Z + 0.0084), (0.040, Z + 0.0072), (0.0560, Z + 0.0052)], OURO)
volta([(0.0560, Z + 0.0052), (0.0566, Z + 0.0062), (0.0582, Z + 0.0062), (0.0590, Z + 0.0050)], CLARO)
volta([(0.0590, Z + 0.0050), (0.0700, Z + 0.0030), (0.0745, Z + 0.0018)], OURO)
volta([(0.0745, Z + 0.0018), (LR, Z + 0.0014), (LR + 0.0006, Z - 0.0004), (LR - 0.0010, Z - 0.0014)], CLARO)
# Por dentro: aro, espelho côncavo e um friso gravado.
volta([(LR - 0.0010, Z - 0.0014), (0.0745, Z - 0.0014), (0.0725, Z - 0.0002)], CLARO)
volta([(0.0725, Z - 0.0002), (0.0690, Z + 0.0016), (0.0620, Z + 0.0028), (0.0530, Z + 0.0032)], FUNDO)
volta([(0.0530, Z + 0.0032), (0.0522, Z + 0.0024), (0.0500, Z + 0.0024), (0.0492, Z + 0.0034)], CLARO)
volta([(0.0492, Z + 0.0034), (0.0380, Z + 0.0028), (0.0230, Z + 0.0014), (0.0110, Z + 0.0005), (0, Z + 0.0002)], FUNDO)
# Raios finos em relevo entre o friso e a beira, por fora.
for i in range(36):
    a = math.tau * i / 36; d = Vector((math.cos(a), math.sin(a), 0)); o = Vector((-d.y, d.x, 0)) * 0.0009
    p = d * 0.0618 + Vector((0, 0, Z + 0.0046)); q = d * 0.0712 + Vector((0, 0, Z + 0.0029)); h = Vector((0, 0, 0.0008))
    t.grade([[q - o, q + h, q + o], [p - o, p + h, p + o]], CLARO, fecha=False)
# Martelo de Hefesto gravado, pequeno e na mesma cor do ouro.
M = Matrix.Rotation(math.radians(-38), 4, "Z")
t.chapa([(-0.0021, -0.026), (0.0021, -0.026), (0.0018, 0.008), (-0.0018, 0.008)], Z + 0.0074, Z + 0.0100, CLARO, 0.0006, m=M)
t.chapa([(-0.0135, 0.008), (0.0125, 0.008), (0.0140, 0.010), (0.0140, 0.017), (0.0125, 0.019), (-0.0100, 0.019), (-0.0160, 0.0135)], Z + 0.0074, Z + 0.0106, CLARO, 0.0009, m=M)
for x in (-0.0058, 0.0058): t.torno([(0, x - 0.0052), (0.0030, x - 0.0052), (0.0030, x + 0.0052), (0, x + 0.0052)], OURO, 12, Matrix.Translation((0, -0.0850, HZ - 0.001)) @ Matrix.Rotation(math.radians(90), 4, "Y"))
t.chapa([(-0.010, -0.0850), (0.010, -0.0850), (0.0125, -0.0750), (-0.0125, -0.0750)], Z - 0.0022, Z + 0.0016, OURO, 0.0004)
t.pronta((0, -0.0850, HZ - 0.001))

# ------------------------------------------------ ponteiros (origem no pino, apontando para +Y)
def ponteiro(nome, comp, larg, cor, pera):
    p = Peca(nome); g = 0.0009
    p.chapa([(-larg * 0.42, -comp * 0.30), (larg * 0.42, -comp * 0.30), (larg * 0.30, comp * 0.62), (-larg * 0.30, comp * 0.62)], 0, g, cor, 0.0002, 0)
    p.torno([(larg * 1.0, 0), (larg * 1.0, g * 1.2), (0, g * 1.2)], cor, 16, metal=0)
    p.torno([(larg * 0.62, 0), (larg * 0.62, g * 1.2), (0, g * 1.2)], cor, 12, Matrix.Translation((0, -comp * 0.30, 0)), metal=0)
    k = larg * pera
    p.chapa([(0, comp * 0.50), (k * 0.55, comp * 0.56), (k, comp * 0.68), (k * 0.62, comp * 0.80), (0, comp), (-k * 0.62, comp * 0.80), (-k, comp * 0.68), (-k * 0.55, comp * 0.56)], 0, g * 1.3, cor, 0.0004, 0)
    p.pronta()
ponteiro("Coracao", 0.0325, 0.0044, (0.07, 0.05, 0.045), 1.25)
ponteiro("Numero", 0.0500, 0.0028, (0.25, 0.58, 0.98), 1.45)
s = Peca("Pino"); s.torno([(0.0040, 0), (0.0040, 0.0012), (0.0026, 0.0024), (0, 0.0027)], CLARO, 16); s.pronta()

# ------------------------------------------------ corrente: da argola ela passa pelo vão entre o polegar e o indicador e cai por trás da mão
k = Peca("Corrente")
A, B, C, D = Vector((-0.002, 0.1155, 0.000)), Vector((-0.030, 0.128, -0.004)), Vector((-0.062, 0.105, -0.020)), Vector((-0.070, 0.050, -0.070))
E, F, G = Vector((-0.074, 0.028, -0.098)), Vector((-0.074, -0.020, -0.125)), Vector((-0.072, -0.090, -0.130))
bez = lambda a, b, c, d, u: a * (1 - u) ** 3 + b * 3 * u * (1 - u) ** 2 + c * 3 * u * u * (1 - u) + d * u ** 3
cam = [bez(A, B, C, D, i / 300) for i in range(300)] + [bez(D, E, F, G, i / 150) for i in range(151)]
PASSO, soma = 0.0088, 0.0
elos = [cam[0]]
for a, b in zip(cam, cam[1:]):
    soma += (b - a).length
    if soma >= PASSO: soma -= PASSO; elos.append(b)
for i, (a, b) in enumerate(zip(elos, elos[1:])):
    d = (b - a).normalized(); f = Vector((0.25, 0, 1)); f = (f - d * f.dot(d)).normalized(); l = d.cross(f)
    if i % 2: f, l = l, -f
    # elo oval de verdade: dois lados retos e duas pontas redondas
    pts = [(a + b) / 2 + d * (math.cos(q) * 0.0032 + (0.0024 if math.cos(q) > 0.01 else -0.0024 if math.cos(q) < -0.01 else 0)) + l * math.sin(q) * 0.0032 for q in (math.tau * (j + 0.5) / 8 for j in range(8))]
    k.tubo(pts, 0.00115, OURO if i % 2 else CLARO, 4, True)
k.pronta(tuple(A), 60)

# ------------------------------------------------ braçadeira, nas medidas da mão (dedos em +Y, palma em +Z)
b = Peca("Bracadeira"); achata = Matrix.Translation((-0.0015, 0, 0.0065)) @ Matrix.Diagonal((1, 1, 0.84, 1)); ALTO = -0.068
def raio(y): return 0.0296 + (ALTO - y) * 0.085
def anel(perfil, cor, metal=0.0): b.torno(perfil[::-1], cor, 28, achata @ EIXO_Y, metal)      # de baixo para cima: a face olha para fora
anel([(0.0225, ALTO - 0.012), (0.0262, ALTO - 0.0005), (0.0284, ALTO + 0.0016), (0.0304, ALTO + 0.0003), (0.0308, ALTO - 0.0040), (raio(ALTO - 0.0055), ALTO - 0.0055)], LINHA)
anel([(raio(ALTO - q), ALTO - q) for q in (0.0055, 0.025, 0.055, 0.090, 0.130, 0.175, 0.215)], COURO)
for y in (ALTO - 0.018, ALTO - 0.058, ALTO - 0.100):
    r = raio(y)
    anel([(r - 0.0006, y + 0.0062), (r + 0.0014, y + 0.0056), (r + 0.0018, y), (r + 0.0018, y - 0.0050), (r + 0.0002, y - 0.0062)], TIRA)
    q = Matrix.Translation((0.006, y, r * 0.84 + 0.0077))
    b.tubo([q @ Vector(p) for p in ((-0.0062, -0.0072, 0), (0.0062, -0.0072, 0), (0.0062, 0.0072, 0), (-0.0062, 0.0072, 0))], 0.0011, OURO, 5, True)
    b.tubo([q @ Vector((-0.0062, 0, 0.0008)), q @ Vector((0.0070, 0, 0.0012))], 0.0008, CLARO, 5)
for x in (-0.0085, 0.0165):      # costura
    for i in range(14):
        y = ALTO - 0.009 - i * 0.0085; r = raio(y); z = math.sqrt(max(0, r * r - x * x)) * 0.84 + 0.0071
        b.tubo([Vector((x, y, z)), Vector((x, y - 0.0045, z + 0.0002))], 0.0007, LINHA, 4, metal=0)
b.pronta()

bpy.ops.export_scene.gltf(filepath=sys.argv[-1], export_format="GLB", export_yup=False, export_vertex_color="MATERIAL", export_texcoords=False, export_animations=False)
