extends "res://ferramentas/preparar_equipamento.gd"
## Forja a armadura de ferro a partir do próprio corpo do aprendiz, sem pacote de fora. Cada chapa é uma casca
## medida na superfície dele (tronco, ombro, antebraço, canela, cabeça), com espessura, borda virada e os pesos do
## esqueleto; o gibão e a perna de baixo são a pele dele com pano por cima. Alvo: docs/PROMPT_17_A2_ARMADURA.md.
##   godot --headless res://ferramentas/forjar_armadura.tscn
## Cor do vértice: r = zona, g = tom, b = luz pintada (0,5 é neutro).

var B := {}                            ## osso -> onde a junta está na pose da malha
var _v := PackedVector3Array(); var _n := PackedVector3Array(); var _c := PackedColorArray(); var _b := PackedInt32Array(); var _w := PackedFloat32Array(); var _u := PackedVector2Array()
var ruido := FastNoiseLite.new()

func _ready() -> void:
	corpo(); ruido.frequency = 22.0; ruido.seed = 7
	for mi: MeshInstance3D in get_child(0).find_children("*", "MeshInstance3D", true, false):
		if mi.name == "corpo_curto":
			for i in mi.skin.get_bind_count(): B[osso[i]] = mi.skin.get_bind_pose(i).affine_inverse().origin
	for x: String in ["quadril", "peito", "pescoco", "cabeca", "braco_e", "ante_e", "mao_e", "coxa_e", "canela_e", "pe_e"]: print("  junta ", x, " ", B[x])
	so_peito(); dois(so_ombro, "ombro_metal"); dois(so_perna, "greva_metal"); so_elmo(); esconder()
	print("FIM armadura"); get_tree().quit()

func espelhar() -> void:
	super()
	var g := {}
	for n: String in B: g[n.trim_suffix("_e") + "_d" if n.ends_with("_e") else (n.trim_suffix("_d") + "_e" if n.ends_with("_d") else n)] = B[n] * Vector3(-1, 1, 1)
	B = g

# ------------------------------------------------------------ construção
func limpar() -> void: _u = PackedVector2Array(); _v = PackedVector3Array(); _n = PackedVector3Array(); _c = PackedColorArray(); _b = PackedInt32Array(); _w = PackedFloat32Array()
func pronto() -> Array: return [_v, _n, _c, _b, _w, _u]
func gravar(o: Array, nome: String, ossos := PackedInt32Array(), pesos := PackedFloat32Array()) -> void:
	var a := []; a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = o[0]; a[Mesh.ARRAY_NORMAL] = o[1]; a[Mesh.ARRAY_COLOR] = o[2]; a[Mesh.ARRAY_TEX_UV] = o[5]
	if not ossos.is_empty(): a[Mesh.ARRAY_BONES] = ossos; a[Mesh.ARRAY_WEIGHTS] = pesos
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	print("%s %s %d tri caixa %s" % ["ok" if ResourceSaver.save(m, SAIDA + nome + ".res", ResourceSaver.FLAG_COMPRESS) == OK else "ERRO", nome, o[0].size() / 3, m.get_aabb()])

func fixo(d: Dictionary) -> Callable:
	var m := {}
	for n: String in d: m[osso.find(n)] = d[n]
	var q := em_quatro(m); return func(_p: Vector3) -> Array: return q

## Pesos da pele, em média por altura: a chapa dobra com o tronco, sem ondular.
func por_altura(tri: PackedInt32Array, ossos: Array) -> Callable:
	var feito := {}
	return func(p: Vector3) -> Array:
		var ch := roundi(p.y * 100.0)
		if not feito.has(ch):
			var m := {}
			for i in tri:
				var k := exp(-pow((cv[i].y - p.y) / 0.035, 2.0)); if k < 0.05: continue
				for x in por: var n := osso[cb[i * por + x]]; if n in ossos: m[cb[i * por + x]] = float(m.get(cb[i * por + x], 0.0)) + k * cw[i * por + x]
			feito[ch] = em_quatro(m)
		return feito[ch]

## Pesos copiados da pele mais perto, guardados por posição.
func da_pele(tri: PackedInt32Array, ossos: Array) -> Callable:
	var u := {}; for i in tri: u[i] = true
	var l := PackedInt32Array(u.keys()); var feito := {}
	return func(p: Vector3) -> Array:
		var ch := (p * 120.0).round()
		if not feito.has(ch): feito[ch] = pesos_em(p, l, ossos)
		return feito[ch]

## u: lugar na textura, em metros. Na casca corre pela chapa; no resto sai da própria posição.
func ponto(p: Vector3, n: Vector3, z: int, luz: float, tom: float, pes: Callable, u := Vector2.INF) -> void:
	_v.append(p); _u.append(u if u != Vector2.INF else Vector2(p.x + p.z, -p.y)); _n.append(n.normalized()); _c.append(Color(z / 16.0 + 0.01, tom, clampf(0.5 + luz * 0.5, 0.0, 1.0), 1.0))
	var q: Array = pes.call(p); _b.append_array(PackedInt32Array(q[0])); _w.append_array(PackedFloat32Array(q[1]))

## a, b, c: [posição, normal, luz]. A face vira para o lado das normais.
func face(a: Array, b: Array, c: Array, z: int, tom: float, pes: Callable) -> void:
	var g: Vector3 = (a[0] - c[0]).cross(a[0] - b[0])
	if g.length_squared() < 1e-14: return
	if g.dot(a[1] + b[1] + c[1]) < 0.0: var x := b; b = c; c = x
	for q: Array in [a, b, c]: ponto(q[0], q[1], z, q[2], tom, pes, q[3] if q.size() > 3 else Vector2.INF)
func quadro(a: Array, b: Array, c: Array, d: Array, z: int, tom: float, pes: Callable) -> void: face(a, b, c, z, tom, pes); face(a, c, d, z, tom, pes)

## Casca com espessura: P(i, j) devolve o ponto de fora. zona(i, j) diz o material do quadro. Beiradas ganham a chapa virada.
func casca(ni: int, nj: int, P: Callable, meio: Callable, zona_: Callable, luz: Callable, pes: Callable, esp := 0.006, roda := false, dentro := false) -> void:
	var g := []
	for j in nj + 1:
		var l := []
		for i in ni + 1: l.append(P.call(i, j))
		g.append(l)
	var nm := []
	for j in nj + 1:
		var l := []
		for i in ni + 1:
			var e: Vector3 = g[j][i - 1 if i > 0 else (ni - 1 if roda else 0)]; var d: Vector3 = g[j][i + 1 if i < ni else (1 if roda else ni)]
			var x: Vector3 = (d - e).cross(g[mini(j + 1, nj)][i] - g[maxi(j - 1, 0)][i])
			var fora: Vector3 = g[j][i] - meio.call(g[j][i])
			if x.length_squared() < 1e-14: x = fora
			x = x.normalized(); l.append(x if x.dot(fora) >= 0.0 else -x)
		nm.append(l)
	var uu := [0.0]; var uv := [0.0]; var jm := nj / 2; var im := ni / 2; var solto := ruido.get_noise_3dv(g[jm][im] * 7.0) * 3.0
	for i in ni: uu.append(uu[-1] + (g[jm][i + 1] as Vector3).distance_to(g[jm][i]))
	for j in nj: uv.append(uv[-1] + (g[j + 1][im] as Vector3).distance_to(g[j][im]))
	var q := func(i: int, j: int, k := 0.0, vira := 1.0) -> Array: return [g[j][i] - nm[j][i] * k, nm[j][i] * vira, luz.call(i, j, g[j][i]) - (0.45 if k > 0.0 else 0.0), Vector2(uu[i] + solto, uv[j] + solto) * 0.42]
	for j in nj:
		for i in ni:
			var z: int = zona_.call(i, j)
			quadro(q.call(i, j), q.call(i + 1, j), q.call(i + 1, j + 1), q.call(i, j + 1), z, 0.62, pes)
			if dentro: quadro(q.call(i, j, esp, -1.0), q.call(i + 1, j, esp, -1.0), q.call(i + 1, j + 1, esp, -1.0), q.call(i, j + 1, esp, -1.0), PANO, 0.4, pes)
	if esp <= 0.0: return
	# Beirada: da face de fora para a de dentro, com a normal apontando para fora da chapa.
	var bordas := []
	for i in ni: bordas.append([i, 0, i + 1, 0, 0, 1]); bordas.append([i, nj, i + 1, nj, 0, -1])
	if not roda: for j in nj: bordas.append([0, j, 0, j + 1, 1, 0]); bordas.append([ni, j, ni, j + 1, -1, 0])
	for x: Array in bordas:
		var a: Vector3 = g[x[1]][x[0]]; var b: Vector3 = g[x[3]][x[2]]; var n: Vector3 = (a - g[x[1] + x[5]][x[0] + x[4]]).normalized()
		quadro([a, n, 0.15], [b, n, 0.15], [b - nm[x[3]][x[2]] * esp, n, -0.5], [a - nm[x[1]][x[0]] * esp, n, -0.5], zona_.call(mini(mini(x[0], x[2]), ni - 1), mini(mini(x[1], x[3]), nj - 1)), 0.62, pes)

## Fita em relevo sobre um caminho: correia, nervura, filete. pts: [ponto, normal].
func fita(pts: Array, larg: float, alto: float, z: int, pes: Callable, fecha := false, topo := 0.72, base := 0.004, claro := 0.0) -> void:
	var an := []; var n := pts.size()
	for i in n:
		var p: Vector3 = pts[i][0]; var nn: Vector3 = (pts[i][1] as Vector3).normalized()
		var d: Vector3 = (pts[(i + 1) % n if fecha else mini(i + 1, n - 1)][0] - pts[(i - 1 + n) % n if fecha else maxi(i - 1, 0)][0]).normalized()
		var s := d.cross(nn).normalized(); var k := larg * 0.5
		if larg < 0.012 and not fecha: k *= 0.35 + 0.65 * smoothstep(0.0, 0.18, minf(i, n - 1 - i) / float(n))      # filete afina na ponta
		an.append([[p - s * k - nn * base, (nn * 0.2 - s).normalized(), -0.45], [p - s * k * topo + nn * alto, (nn - s * 0.6).normalized(), 0.12 + claro], [p + s * k * topo + nn * alto, (nn + s * 0.6).normalized(), 0.05 + claro], [p + s * k - nn * base, (nn * 0.2 + s).normalized(), -0.45]])
	for i in (n if fecha else n - 1):
		var a: Array = an[i]; var b: Array = an[(i + 1) % n]
		for k in 3: quadro(a[k], a[k + 1], b[k + 1], b[k], z, 0.62, pes)
	if not fecha:
		for e: Array in [[an[0], pts[0][0] - pts[1][0]], [an[-1], pts[-1][0] - pts[-2][0]]]:
			var l := (e[0] as Array).map(func(x: Array) -> Array: return [x[0], (e[1] as Vector3).normalized(), -0.2]); quadro(l[0], l[1], l[2], l[3], z, 0.62, pes)

func bloco(t: Transform3D, tam: Vector3, z: int, pes: Callable, luz := 0.1) -> void:
	for e in 3:
		for s: float in [-1.0, 1.0]:
			if e == 2 and s < 0.0 or tam[e] > maxf(tam[0], tam[1]) * 0.9 and tam[2] < tam[e] * 0.4: continue        # o fundo e as pontas não aparecem
			var n := Vector3.ZERO; n[e] = s; var u := Vector3.ZERO; u[(e + 1) % 3] = 1.0; var w := Vector3.ZERO; w[(e + 2) % 3] = 1.0; var l := []
			for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]: l.append([t * ((n + u * q.x + w * q.y) * tam * 0.5), t.basis * n, luz])
			quadro(l[0], l[1], l[2], l[3], z, 0.62, pes)

## Fivela: aro de quatro barras e o pino. d = para onde a correia corre.
func fivela(p: Vector3, n: Vector3, d: Vector3, larg: float, pes: Callable) -> void:
	n = n.normalized(); d = (d - n * d.dot(n)).normalized(); var s := n.cross(d)
	var t := Transform3D(Basis(s, d, n), p + n * 0.006); var g := larg * 0.17
	for k: float in [-1.0, 1.0]:
		bloco(t * Transform3D(Basis.IDENTITY, Vector3(k * larg * 0.62, 0, 0)), Vector3(g, larg * 0.95, g), BORDA, pes, 0.25)
		bloco(t * Transform3D(Basis.IDENTITY, Vector3(0, k * larg * 0.40, 0)), Vector3(larg * 1.24, g, g), BORDA, pes, 0.25)
	bloco(t * Transform3D(Basis.IDENTITY, Vector3(0, -larg * 0.05, g * 0.5)), Vector3(g * 0.8, larg * 0.75, g * 0.8), BORDA, pes, 0.1)

## Rebite: pirâmide baixa de cinco lados.
func rebite(p: Vector3, n: Vector3, r: float, pes: Callable) -> void:
	n = n.normalized(); var s := n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized(); var u := n.cross(s); var topo := [p + n * r * 0.75, n, 0.35]
	for i in 5:
		var a := s * cos(TAU * i / 5.0) + u * sin(TAU * i / 5.0); var b := s * cos(TAU * (i + 1) / 5.0) + u * sin(TAU * (i + 1) / 5.0)
		face(topo, [p + a * r - n * 0.001, (a + n).normalized(), -0.15], [p + b * r - n * 0.001, (b + n).normalized(), -0.15], BORDA, 0.62, pes)

## Aço gasto: mancha larga. O risco miúdo vem da textura.
func gasto(p: Vector3, k := 1.0) -> float: return ruido.get_noise_3dv(p) * 0.14 * k

static func tab(t: Array, x: float) -> float:
	if x <= t[0][0]: return t[0][1]
	for i in range(1, t.size()):
		if x <= t[i][0]:
			var k: float = (x - t[i - 1][0]) / (t[i][0] - t[i - 1][0]); return lerpf(t[i - 1][1], t[i][1], k)
	return t[-1][1]
static func tabs(t: Array, x: float, r: float) -> float: return (tab(t, x - r) + tab(t, x - r * 0.5) + tab(t, x) + tab(t, x + r * 0.5) + tab(t, x + r)) / 5.0

## Pele do corpo coberta de pano: os triângulos dele, um fio para fora, cortados pelos planos.
## A barra da manga desce mais por dentro, para o pano cobrir a axila com o braço erguido.
func barra_da_manga(l: String, comp: float) -> Array:
	var d: Vector3 = (B["ante_" + l] - B["braco_" + l]).normalized(); var n := (d + Vector3(-0.28 if l == "e" else 0.28, 0, 0)).normalized()
	return [n, (B["braco_" + l] as Vector3).dot(n) + comp]

## Só o alto e o lado de fora do ombro somem debaixo da ombreira; a axila fica coberta de pano.
func sob_ombreira(p: Vector3) -> float:
	var o: Vector3 = B.braco_e if p.x < 0.0 else B.braco_d
	return smoothstep(0.105, 0.080, p.distance_to(o)) * smoothstep(o.y - 0.035, o.y - 0.005, p.y) * smoothstep(absf(o.x) - 0.045, absf(o.x) - 0.015, absf(p.x))
func pano_na_pele(tri: PackedInt32Array, aceita: Callable, mangas: Array, planos: Array, fora: float, z: int, ossos: Array) -> void:
	var nn := {}
	for i in tri: var c := (cv[i] * 2000.0).round(); nn[c] = nn.get(c, Vector3.ZERO) + cn[i]
	var pes := da_pele(tri, ossos)
	for t in range(0, tri.size(), 3):
		var m := (cv[tri[t]] + cv[tri[t + 1]] + cv[tri[t + 2]]) / 3.0
		if not aceita.call(m): continue
		var pol := []
		for k in 3: var i := tri[t + k]; pol.append([cv[i], (nn[(cv[i] * 2000.0).round()] as Vector3).normalized()])
		for pl: Array in planos: pol = cortar(pol, pl[0], pl[1])
		if no_braco(tri[t]): var mg: Array = mangas[0 if m.x < 0.0 else 1]; pol = cortar(pol, -mg[0], -mg[1])
		var l := pol.map(func(x: Array) -> Array: return [sob_chapa(x[0] + x[1] * lerpf(fora, -0.012, sob_ombreira(x[0]))), x[1], gasto(x[0], 0.7) - 0.05])
		for f in range(1, l.size() - 1): face(l[0], l[f], l[f + 1], z, 0.55, pes)

# ------------------------------------------------------------ peitoral
# Seção do tronco por altura, tirada do corpo dele com uma folga: [y, meia largura, frente (z), costas (z)].
const LARG := [[0.97, 0.168], [1.00, 0.166], [1.04, 0.157], [1.09, 0.147], [1.15, 0.149], [1.21, 0.155], [1.27, 0.157], [1.32, 0.150], [1.36, 0.133], [1.40, 0.108], [1.43, 0.09]]
const FRENTE := [[0.97, -0.176], [1.00, -0.170], [1.04, -0.160], [1.09, -0.155], [1.15, -0.163], [1.21, -0.163], [1.27, -0.148], [1.32, -0.115], [1.36, -0.080], [1.40, -0.038], [1.43, -0.01]]
const COSTAS := [[0.97, 0.140], [1.00, 0.136], [1.04, 0.132], [1.09, 0.140], [1.15, 0.160], [1.21, 0.186], [1.27, 0.197], [1.32, 0.191], [1.36, 0.183], [1.40, 0.168], [1.43, 0.15]]
const TOPO := [[0.0, 1.362], [26.0, 1.378], [42.0, 1.384], [56.0, 1.340], [70.0, 1.268], [88.0, 1.225], [106.0, 1.262], [122.0, 1.335], [140.0, 1.396], [180.0, 1.404]]
const BAIXO := [[0.0, 0.977], [22.0, 1.012], [50.0, 1.036], [90.0, 1.042], [135.0, 1.034], [180.0, 1.028]]

## Ponto da chapa no ângulo a (0 = frente, positivo para +X) e altura y, com relevo para fora.
func no_tronco(a: float, y: float, rel := 0.0) -> Vector3:
	var g := absf(rad_to_deg(wrapf(a, -PI, PI))); var zf := tabs(FRENTE, y, 0.03); var zc := tabs(COSTAS, y, 0.03); var w := tabs(LARG, y, 0.03) + rel
	var c := (zf + zc) * 0.5; var d := (zc - zf) * 0.5 + rel; var e := 2.0 / 2.35
	d += 0.010 * exp(-pow(g / 9.0, 2.0)) * smoothstep(1.40, 1.30, y) if g < 60.0 else 0.0                                # crista do meio
	d += 0.007 * exp(-pow((g - 38.0) / 24.0, 2.0)) * exp(-pow((y - 1.235) / 0.055, 2.0))                                      # peito cheio dos dois lados
	var s := sin(a); var k := cos(a)
	return Vector3(signf(s) * pow(absf(s), e) * w, y, c - signf(k) * pow(absf(k), e) * d)
func normal_tronco(a: float, y: float) -> Vector3:
	var n := (no_tronco(a + 0.02, y) - no_tronco(a - 0.02, y)).cross(no_tronco(a, y + 0.004) - no_tronco(a, y - 0.004)).normalized()
	return n if n.dot(Vector3(sin(a), 0, -cos(a))) > 0.0 else -n
func no_eixo(p: Vector3) -> Vector3: return Vector3(0, p.y, (tabs(FRENTE, p.y, 0.03) + tabs(COSTAS, p.y, 0.03)) * 0.5)

const OSSOS_T := ["quadril", "tronco", "peito"]
var _tr_t: PackedInt32Array
func so_peito() -> void:
	limpar()
	var tt := pele(["quadril", "tronco", "peito", "pescoco", "ombro_e", "ombro_d", "braco_e", "braco_d"]); _tr_t = tt
	var pes := por_altura(pele(OSSOS_T), OSSOS_T)
	# Gibão: o tronco e a manga curta dele, em pano escuro.
	var pl := []
	for l: String in ["e", "d"]: pl.append(barra_da_manga(l, 0.137))
	pano_na_pele(tt, func(m: Vector3) -> bool: return m.y > 1.03 and not dentro_da_chapa(m, 0.012), pl, [[Vector3(0, -1, 0.4), -1.442]], 0.0055, PANO, ["quadril", "tronco", "peito", "pescoco", "ombro_e", "ombro_d", "braco_e", "braco_d"])
	print("  gibão ", _v.size() / 3)
	# Chapa: frente e costas numa casca só, com cava, gola aberta e V embaixo.
	var ni := 40; var js := [0.0, 0.014, 0.030]; for q in 8: js.append(-1.0 - q)
	js.append_array([2.030, 2.014, 2.0]); var nj := js.size() - 1
	var ang := func(i: int) -> float: return deg_to_rad(-180.0 + 360.0 * i / ni)
	var ay := func(i: int, j: int) -> float:
		var g := absf(-180.0 + 360.0 * i / ni); var y0 := tab(BAIXO, g); var y1 := tabs(TOPO, g, 6.0); var q: float = js[j]
		return y0 + q * 0.62 if q >= 0.0 and q < 1.0 else (y1 - (q - 2.0) * 0.40 if q >= 2.0 else lerpf(y0 + 0.0186, y1 - 0.012, (-q) / 9.0))
	var P := func(i: int, j: int) -> Vector3:
		var q: float = js[j]; var y: float = ay.call(i, j); var baixo := q >= 0.0 and q < 1.0
		var rel: float = 0.0
		if baixo: rel = 0.010 - q * 0.10 + (0.005 if q > 0.001 and q < 0.029 else 0.0) if q < 0.029 else 0.003
		elif q >= 2.0: rel = 0.005 if q - 2.0 < 0.029 and q > 2.001 else 0.0
		return no_tronco(ang.call(i), y, rel)
	var luz := func(i: int, j: int, p: Vector3) -> float:
		var g := absf(-180.0 + 360.0 * i / ni); var l := gasto(p)
		l += 0.42 * exp(-pow((g - 26.0) / 22.0, 2.0)) * exp(-pow((p.y - 1.27) / 0.065, 2.0)) + 0.22 * exp(-pow(g / 5.0, 2.0)) - 0.34 * smoothstep(48.0, 92.0, g) * (1.0 - smoothstep(110.0, 150.0, g)) - 0.24 * smoothstep(1.17, 1.07, p.y)
		return l + (0.12 if js[j] >= 0.0 else 0.0)
	casca(ni, nj, P, no_eixo, func(_i: int, j: int) -> int: return BORDA if j < 1 or j >= nj - 1 else METAL, luz, pes, 0.007, true)
	# Nervuras: descem do peito para o lado e da cintura para o V.
	for s: float in [-1.0, 1.0]:
		for cam: Array in [[[10.0, 1.352], [15.0, 1.30], [26.0, 1.235], [42.0, 1.180], [60.0, 1.155], [76.0, 1.150]], [[58.0, 1.135], [45.0, 1.100], [31.0, 1.075], [19.0, 1.050], [9.0, 1.024]]]:
			var pts := []; var n := 11
			for i in n:
				var u := float(i) / (n - 1) * (cam.size() - 1); var k := mini(int(u), cam.size() - 2); var f := u - k
				var p0: Array = cam[maxi(k - 1, 0)]; var p1: Array = cam[k]; var p2: Array = cam[k + 1]; var p3: Array = cam[mini(k + 2, cam.size() - 1)]
				var a := deg_to_rad(cubic_interpolate(p1[0], p2[0], p0[0], p3[0], f)) * s; var y := cubic_interpolate(p1[1], p2[1], p0[1], p3[1], f)
				pts.append([no_tronco(a, y), normal_tronco(a, y)])
			fita(pts, 0.0105, 0.0065, BORDA, pes, false, 0.30, 0.002, 0.15)
		# Fecho do lado: duas correias que unem frente e costas.
		for y: float in [1.085, 1.165]:
			var pts := []
			for i in 5: var a := deg_to_rad(lerpf(72.0, 110.0, i / 4.0)) * s; pts.append([no_tronco(a, y, 0.001), normal_tronco(a, y)])
			fita(pts, 0.020, 0.004, COURO, pes); fivela(pts[1][0], pts[1][1], pts[2][0] - pts[0][0], 0.020, pes)
		# Correia do ombro: da frente às costas, por cima do trapézio.
		var tiras := []; var de := no_tronco(deg_to_rad(33.0) * s, 1.352, 0.002); var ate := no_tronco(deg_to_rad(146.0) * s, 1.365, 0.002)
		for i in 13:
			var u := i / 12.0; var p := de.lerp(ate, u); p.x = lerpf(p.x, 0.098 * s, sin(u * PI) * 0.9)
			var y := lerpf(de.y, ate.y, u); var h := topo_do_corpo(p.x, p.z); if h > 0.0: y = lerpf(y, maxf(y, h + 0.012), smoothstep(0.02, 0.16, minf(u, 1.0 - u)))
			tiras.append(Vector3(p.x, y, p.z))
		var pts := []
		for i in 13:
			var a: Vector3 = tiras[maxi(i - 1, 0)]; var b: Vector3 = tiras[mini(i + 1, 12)]; var m: Vector3 = (a + tiras[i] * 2.0 + b) * 0.25 if i > 0 and i < 12 else tiras[i]
			var d := (b - a).normalized(); var n := Vector3(0.25 * s, 0, 0) + Vector3(0, 1, 0); n = normal_tronco(deg_to_rad(33.0) * s, 1.352) if i < 2 else (normal_tronco(deg_to_rad(146.0) * s, 1.365) if i > 10 else n)
			pts.append([m, (n - d * n.dot(d)).normalized()])
		var pt := da_pele(tt, ["peito", "ombro_e", "ombro_d"])
		fita(pts, 0.032, 0.006, COURO, pt); fivela(pts[2][0], pts[2][1], pts[3][0] - pts[1][0], 0.032, pt); rebite(pts[0][0] + pts[0][1] * 0.006, pts[0][1], 0.006, pt); rebite(pts[12][0] + pts[12][1] * 0.006, pts[12][1], 0.006, pt)
	print("  chapa+tiras ", _v.size() / 3); gola(); abas(); print("  gola+abas ", _v.size() / 3)
	for l in 2:
		var antes := pronto(); limpar()
		if l == 1: espelhar()
		bracadeira()
		var novo := pronto(); if l == 1: espelhar(); novo = virar(novo)
		_v = antes[0]; _n = antes[1]; _c = antes[2]; _b = antes[3]; _w = antes[4]; _u = antes[5]
		_v.append_array(novo[0]); _n.append_array(novo[1]); _c.append_array(novo[2]); _b.append_array(novo[3]); _w.append_array(novo[4]); _u.append_array(novo[5])
	gravar(pronto(), "peito_metal", _b, _w)

func dois(fazer: Callable, nome: String) -> void:
	var e: Array = fazer.call(); espelhar(); var d: Array = virar(fazer.call()); espelhar()
	for k in 6: e[k].append_array(d[k])
	gravar(e, nome, e[3], e[4])

func virar(d: Array) -> Array:
	var v := PackedVector3Array(); var n := PackedVector3Array(); var c := PackedColorArray(); var b := PackedInt32Array(); var w := PackedFloat32Array(); var u := PackedVector2Array()
	for t in range(0, d[0].size(), 3):
		for k: int in [0, 2, 1]:
			u.append(d[5][t + k])
			v.append(d[0][t + k] * Vector3(-1, 1, 1)); n.append(d[1][t + k] * Vector3(-1, 1, 1)); c.append(d[2][t + k])
			for x in 4: b.append(d[3][(t + k) * 4 + x]); w.append(d[4][(t + k) * 4 + x])
	return [v, n, c, b, w, u]

func topo_do_corpo(x: float, z: float) -> float:
	var r := -1.0
	for t in range(0, _tr_t.size(), 3):
		var a := cv[_tr_t[t]]; var b := cv[_tr_t[t + 1]]; var c := cv[_tr_t[t + 2]]
		if minf(a.x, minf(b.x, c.x)) > x or maxf(a.x, maxf(b.x, c.x)) < x or minf(a.z, minf(b.z, c.z)) > z or maxf(a.z, maxf(b.z, c.z)) < z: continue
		var h: Variant = Geometry3D.ray_intersects_triangle(Vector3(x, 1.7, z), Vector3.DOWN, a, b, c)
		if h != null: r = maxf(r, (h as Vector3).y)
	return r

func no_braco(i: int) -> bool: return peso(i, ["braco_e", "braco_d", "ante_e", "ante_d"]) > 0.35
## O pano que passaria pela chapa encosta por dentro dela.
func sob_chapa(p: Vector3) -> Vector3:
	var c := no_eixo(p); var a := atan2(p.x, -(p.z - c.z)); var g := absf(rad_to_deg(a))
	if p.y < tab(BAIXO, g) or p.y > tabs(TOPO, g, 6.0) + 0.02: return p
	var q := no_tronco(a, p.y) - c; var r := p - c; var k := smoothstep(tabs(TOPO, g, 6.0) + 0.02, tabs(TOPO, g, 6.0) + 0.004, p.y)
	return p if r.length() < q.length() - 0.008 else c + r.normalized() * lerpf(r.length(), q.length() - 0.008, k)

## O ponto do corpo está debaixo da chapa?
func dentro_da_chapa(p: Vector3, m := 0.0) -> bool:
	var c := no_eixo(p); var a := atan2(p.x, -(p.z - c.z)); var g := absf(rad_to_deg(a))
	return p.y > tab(BAIXO, g) + 0.016 + m and p.y < tabs(TOPO, g, 6.0) - 0.016 - m and absf(p.x) < 0.19

func gola() -> void:
	var tri := pele(["pescoco", "cabeca", "peito"]); var pes := da_pele(tri, ["peito", "pescoco"]); var ni := 16
	# Gola em pé, aberta na frente.
	var P := func(i: int, j: int) -> Vector3:
		var g := lerpf(-162.0, 162.0, float(i) / ni); var a := deg_to_rad(180.0 + g); var u: float = [0.0, 0.5, 0.82, 0.90, 1.0][j]; var frente := smoothstep(70.0, 162.0, absf(g))
		var y0 := lerpf(1.408, 1.374, frente); var y1 := lerpf(1.468, 1.428, frente)
		var r := lerpf(0.092, 0.074, u) + (0.003 if j == 3 else 0.0); var c := Vector3(0, 0, lerpf(0.058, 0.044, u))
		return c + Vector3(sin(a) * r * 0.98, lerpf(y0, y1, u), -cos(a) * r)
	casca(ni, 4, P, func(p: Vector3) -> Vector3: return Vector3(0, p.y, 0.05), func(i: int, j: int) -> int: return BORDA if j >= 2 or i == 0 or i == ni - 1 else METAL, func(_i: int, j: int, p: Vector3) -> float: return gasto(p) - 0.15 + j * 0.06, pes, 0.005)

## Abas curtas de couro no quadril, saindo de baixo da chapa.
func abas() -> void:
	var pes := da_pele(pele(["quadril", "coxa_e", "coxa_d"]), ["quadril", "coxa_e", "coxa_d"])
	for q: Array in [[-104.0, -66.0], [82.0, 120.0], [-150.0, -114.0], [130.0, 166.0]]:
		var ni := 4
		var P := func(i: int, j: int) -> Vector3:
			var u := float(i) / ni; var a := deg_to_rad(lerpf(q[0], q[1], u)); var v: float = [0.0, 0.45, 0.86, 0.93, 1.0][j]
			var fim := 0.935 - 0.016 * sin(u * PI)
			var y := lerpf(1.050, fim, v); var p := no_tronco(a, maxf(y, 0.975), lerpf(-0.006, 0.016, v)); p.y = y; return p
		casca(ni, 4, P, no_eixo, func(i: int, j: int) -> int: return MADEIRA if j >= 2 or i == 0 or i == ni - 1 else COURO, func(_i: int, j: int, p: Vector3) -> float: return gasto(p) - 0.35 + 0.1 * j, pes, 0.005)

# ------------------------------------------------------------ braço
## Base com Y descendo pelo membro, Z para "frente" pedida.
func descida(de: Vector3, ate: Vector3, frente: Vector3) -> Basis:
	var y := (ate - de).normalized(); var z := (frente - y * frente.dot(y)).normalized(); return Basis(y.cross(z), y, z)

func so_ombro() -> Array:
	limpar()
	var o: Vector3 = B.braco_e; var d := (B.ante_e - B.braco_e as Vector3).normalized()
	# Z sai do ombro para fora; Y desce, um pouco tombado para fora: a calota olha para cima e para o lado.
	var fora := (Vector3(-1, 0.10, 0.02)).normalized(); var b := descida(Vector3.ZERO, (d + Vector3(0.10, 0, 0)).normalized(), fora)
	var mp := mapa(pele(["braco_e", "ombro_e"]), Transform3D(descida(Vector3.ZERO, d, fora), o), 0.0, 0.14, 28, 10, 0.4); var c0 := o + Vector3(0.012, 0.004, 0.004)
	var pes := fixo({"braco_e": 0.68, "ombro_e": 0.32}); var pb := fixo({"braco_e": 1.0})
	var gomo := func(t0: float, t1: float, larg: float, r: float, desce: float, nj: int, aba: float) -> void:
		var ni := 12
		var P := func(i: int, j: int) -> Vector3:
			var u := float(i) / ni * 2.0 - 1.0; var v := float(j) / nj; v = 0.93 if j == nj - 1 else (0.84 * j / (nj - 2) if j < nj - 1 else v)
			var t := deg_to_rad(lerpf(t0, t1, v)); var a := deg_to_rad(larg * u * (1.0 - 0.10 * v))
			var rr := r * sin(t) + aba * smoothstep(0.55, 1.0, v) + 0.005 * exp(-pow(u / 0.10, 2.0)) + (0.003 if j == nj - 1 else 0.0)
			var h := -0.062 * cos(t) * (r / 0.082) + desce + 0.008 * v * (1.0 - u * u)
			return c0 + b * Vector3(sin(a) * rr * 1.02, h, cos(a) * rr)
		var luz := func(i: int, j: int, p: Vector3) -> float: var u := float(i) / ni * 2.0 - 1.0; return gasto(p) + 0.34 * exp(-pow((u + 0.12) / 0.38, 2.0)) * exp(-pow((float(j) / nj - 0.45) / 0.35, 2.0)) - 0.22 * absf(u) - (0.35 if j == 0 and desce > 0.0 else 0.0)
		casca(ni, nj, P, func(_p: Vector3) -> Vector3: return c0 + b * Vector3(0, 0.01, 0), func(i: int, j: int) -> int: return BORDA if j >= nj - 2 or i == 0 or i == ni - 1 else METAL, luz, pes, 0.006)
	gomo.call(52.0, 96.0, 102.0, 0.081, 0.030, 5, 0.006)              # lâmina de baixo primeiro
	gomo.call(8.0, 92.0, 112.0, 0.085, 0.0, 7, 0.007)
	for s: float in [-0.62, 0.62]: var a := deg_to_rad(112.0 * s); rebite(c0 + b * Vector3(sin(a) * 0.0885, -0.016, cos(a) * 0.0865), b * Vector3(sin(a), -0.1, cos(a)), 0.0055, pes)
	# Aba de couro e a correia que prende no braço.
	var eb := descida(Vector3.ZERO, d, fora); var ni2 := 10
	var A := func(i: int, j: int) -> Vector3:
		var u := float(i) / ni2 * 2.0 - 1.0; var v: float = [0.0, 0.5, 0.88, 1.0][j]; var h := lerpf(0.030, 0.105 - 0.030 * u * u, v); var a := deg_to_rad(62.0 * u)
		return o + eb * Vector3(sin(a), 0, cos(a)) * (raio(mp, h, a) + 0.012 + 0.004 * v) + eb.y * h
	casca(ni2, 3, A, func(p: Vector3) -> Vector3: return o + eb.y * (p - o).dot(eb.y), func(i: int, j: int) -> int: return MADEIRA if j == 2 or i == 0 or i == ni2 - 1 else COURO, func(_i: int, j: int, p: Vector3) -> float: return gasto(p) - 0.4 + 0.18 * j, pb, 0.005)
	anel(o, eb, mp, 0.090, 0.0165, 0.017, pb, 24.0)
	return pronto()

## Correia em volta de um membro, com fivela no ângulo dado.
func anel(o: Vector3, b: Basis, mp: Array, h: float, folga: float, larg: float, pes: Callable, fiv := 999.0, de := -180.0, ate := 180.0) -> void:
	var pts := []; var cheio := ate - de > 359.0; var n := 9
	for i in (n if cheio else n + 1):
		var a := deg_to_rad(lerpf(de, ate, float(i) / n)); var r := raio(mp, h, a) + folga; pts.append([o + b * Vector3(sin(a) * r, h, cos(a) * r), b * Vector3(sin(a), 0, cos(a))])
	fita(pts, larg, 0.0045, COURO, pes, cheio)
	if fiv < 900.0: var a := deg_to_rad(fiv); var r := raio(mp, h, a) + folga; fivela(o + b * Vector3(sin(a) * r, h, cos(a) * r), b * Vector3(sin(a), 0, cos(a)), b * Vector3(cos(a), 0, -sin(a)), larg, pes)

func bracadeira() -> void:
	var o: Vector3 = B.ante_e; var b := descida(o, B.mao_e, Vector3(-1, 0, 0.0)); var alto := o.distance_to(B.mao_e)
	var mp := mapa(pele(["ante_e"]), Transform3D(b, o), 0.0, alto - 0.01, 32, 14, 0.9); var pes := fixo({"ante_e": 1.0}); var ni := 10; var nj := 9
	var P := func(i: int, j: int) -> Vector3:
		var u := float(i) / ni * 2.0 - 1.0; u = -0.93 if i == 1 else (0.93 if i == ni - 1 else u)
		var v: float = [0.0, 0.035, 0.075, 0.20, 0.36, 0.52, 0.70, 0.88, 0.955, 1.0][j]; var a := deg_to_rad(78.0 * u)
		var h0 := -0.018 + 0.040 * pow(absf(u), 1.5); var h := lerpf(h0, alto - 0.018 - 0.010 * u * u, v)
		var r := raio(mp, clampf(h, 0.02, alto - 0.02), a) * 0.72 + lerpf(0.060, 0.050, smoothstep(0.0, 0.8, v)) * 0.28 + 0.012
		r += 0.003 * smoothstep(0.25, 0.0, v) + 0.006 * smoothstep(0.85, 1.0, v) + 0.006 * exp(-pow(u / 0.09, 2.0)) + (0.003 if j == 1 or j == nj - 1 or i == 1 or i == ni - 1 else 0.0)
		return o + b * Vector3(sin(a) * r, h, cos(a) * r)
	casca(ni, nj, P, func(p: Vector3) -> Vector3: return o + b.y * (p - o).dot(b.y), func(i: int, j: int) -> int: return BORDA if j < 2 or j >= nj - 2 or i == 0 or i == ni - 1 else METAL,
		func(i: int, j: int, p: Vector3) -> float: var u := float(i) / ni * 2.0 - 1.0; return gasto(p) + 0.36 * exp(-pow((u - 0.25) / 0.3, 2.0)) * (1.0 - 0.6 * j / nj) - 0.18 * absf(u), pes, 0.006)
	for h: float in [0.052, alto - 0.050]: anel(o, b, mp, h, 0.006, 0.018, pes, 105.0, 72.0, 288.0)

# ------------------------------------------------------------ perna
func so_perna() -> Array:
	limpar()
	var tri := pele(["canela_e", "pe_e", "coxa_e"]); var j1 := meio_em(pele(["canela_e", "pe_e"]), 0.13, 0.17); var j0 := meio_em(tri, 0.47, 0.51); var alto := j0.distance_to(j1)
	var b := descida(j0, j1, Vector3(0, 0, -1)); print("  perna ", j0, j1, alto)
	var pc := fixo({"canela_e": 1.0}); var pj := fixo({"canela_e": 0.55, "coxa_e": 0.45})
	var pp := func(p: Vector3) -> Array: var k := smoothstep(alto - 0.075, alto - 0.005, (p - j0).dot(b.y)) * 0.75; return em_quatro({osso.find("canela_e"): 1.0 - k, osso.find("pe_e"): k})
	# Perna de baixo dele, fina, em pano: [altura do joelho para baixo, raio, quanto a panturrilha vai para trás].
	const PERNA := [[0.0, 0.050, 0.004], [0.05, 0.051, 0.008], [0.10, 0.055, 0.014], [0.16, 0.053, 0.013], [0.22, 0.046, 0.008], [0.28, 0.042, 0.003], [0.34, 0.046, 0.0]]
	var perna := func(h: float, a: float, f: float) -> Vector3:
		var r := tabs([[0.0, 0.050], [0.05, 0.051], [0.10, 0.055], [0.16, 0.053], [0.22, 0.046], [0.28, 0.042], [0.34, 0.046]], h, 0.02) + f; var z := tabs([[0.0, 0.004], [0.05, 0.008], [0.10, 0.013], [0.16, 0.012], [0.22, 0.007], [0.28, 0.002], [0.34, 0.0]], h, 0.02)
		return j0 + b * Vector3(sin(a) * r, h, cos(a) * r - z)
	var mj := mapa(tri, Transform3D(b, j0), -0.02, 0.08, 24, 8, 0.9)
	casca(10, 8, func(i: int, j: int) -> Vector3:
		var h: float = 0.004 if j == 0 else lerpf(0.030, alto + 0.012, (j - 1) / 7.0); var a := TAU * i / 10.0; var r := raio(mj, h, a) + 0.004
		return (j0 + b * Vector3(sin(a) * r, h, cos(a) * r)).lerp(perna.call(h, a, 0.0), smoothstep(0.02, 0.075, h)), func(p: Vector3) -> Vector3: return j0 + b.y * (p - j0).dot(b.y), func(_i: int, _j: int) -> int: return PANO, func(_i: int, _j: int, p: Vector3) -> float: return gasto(p, 0.6) - 0.05, pp, 0.0, true)
	# Greva: chapa fina na frente e dos lados, crista no meio, aberta atrás, com a boca virada sobre a bota.
	var ni := 12; var vs := [0.0, 0.035, 0.07, 0.25, 0.45, 0.65, 0.82, 0.91, 0.96, 1.0]; var nj := vs.size() - 1
	var G := func(i: int, j: int) -> Vector3:
		var u := float(i) / ni * 2.0 - 1.0; u = -0.94 if i == 1 else (0.94 if i == ni - 1 else u)
		var v: float = vs[j]; var a := deg_to_rad(112.0 * u); var h := lerpf(0.052 + 0.016 * u * u, alto - 0.004 + 0.020 * (1.0 - absf(u)) - 0.012 * absf(u), v)
		var f := 0.0075 + 0.007 * exp(-pow(u / 0.075, 2.0)) + 0.020 * pow(smoothstep(0.74, 1.0, v), 1.6) + (0.003 if j == 1 or j == nj - 1 or i == 1 or i == ni - 1 else 0.0)
		return perna.call(h, a, f)
	var luz := func(i: int, j: int, p: Vector3) -> float: var u := float(i) / ni * 2.0 - 1.0; return gasto(p) + 0.36 * exp(-pow((u + 0.16) / 0.20, 2.0)) * (1.0 - 0.5 * vs[j]) + 0.2 * exp(-pow(u / 0.05, 2.0)) - 0.32 * absf(u) - 0.25 * smoothstep(0.12, 0.0, vs[j])
	casca(ni, nj, G, func(p: Vector3) -> Vector3: return j0 + b.y * (p - j0).dot(b.y), func(i: int, j: int) -> int: return BORDA if j < 2 or j >= nj - 2 or i == 0 or i == ni - 1 else METAL, luz, pp, 0.005)
	for h: float in [0.092, 0.235]:
		var pts := []
		for i in 9: var a := deg_to_rad(lerpf(88.0, 272.0, i / 8.0)); pts.append([perna.call(h, a, 0.0095 if i in [0, 1, 7, 8] else 0.005), b * Vector3(sin(a), 0, cos(a))])
		fita(pts, 0.018, 0.0045, COURO, pp); fivela(pts[7][0], pts[7][1], pts[8][0] - pts[6][0], 0.018, pp)
	# Joelheira: calota com ponta em cima, asa embaixo e correia atrás do joelho.
	var mk := mapa(tri, Transform3D(b, j0), -0.05, 0.05, 28, 8, 0.6); var nk := 10; var K := func(i: int, j: int) -> Vector3:
		var u := float(i) / nk * 2.0 - 1.0; var v: float = [0.0, 0.05, 0.10, 0.25, 0.42, 0.58, 0.74, 0.90, 0.95, 1.0][j]; u = -0.93 if i == 1 else (0.93 if i == nk - 1 else u)
		var h := lerpf(-0.056 + 0.030 * pow(absf(u), 1.6), 0.070 - 0.034 * absf(u), v); var a := deg_to_rad(76.0 * u); var x := (h - 0.004) / 0.066
		var r := 0.058 + 0.015 * sqrt(maxf(0.0, 1.0 - x * x)) * (1.0 - 0.35 * u * u) + 0.007 * exp(-pow(u / 0.10, 2.0)) + (0.003 if j == 1 or j == 8 or i == 1 or i == nk - 1 else 0.0) + 0.006 * smoothstep(0.8, 1.0, v)
		return j0 + b * Vector3(sin(a) * r, h, cos(a) * r)
	casca(nk, 9, K, func(_p: Vector3) -> Vector3: return j0 - b.z * 0.02, func(i: int, j: int) -> int: return BORDA if j < 2 or j >= 7 or i == 0 or i == nk - 1 else METAL, func(i: int, j: int, p: Vector3) -> float: var u := float(i) / nk * 2.0 - 1.0; return gasto(p) + 0.45 * exp(-pow((u + 0.2) / 0.3, 2.0)) * exp(-pow((j - 4.0) / 2.6, 2.0)) - 0.25 * absf(u), pj, 0.006)
	anel(j0, b, mk, 0.012, 0.005, 0.020, pj, 96.0, 68.0, 292.0)
	# Cano da bota: fecha a boca dela em volta da canela, com fivela.
	var mb := mapa(pele(["pe_e", "canela_e"]), Transform3D(b, j0), alto - 0.01, alto + 0.05, 24, 5, 1.0)
	casca(12, 5, func(i: int, j: int) -> Vector3:
		var v: float = [0.0, 0.10, 0.22, 0.5, 0.8, 1.0][j]; var a := TAU * i / 12.0; var h := lerpf(alto - 0.010, alto + 0.036, v)
		return (perna.call(h, a, 0.010) as Vector3).lerp(j0 + b * Vector3(sin(a) * minf(raio(mb, h, a) + 0.006, 0.088), h, cos(a) * minf(raio(mb, h, a) + 0.006, 0.088)), smoothstep(0.0, 0.8, v)) + b * Vector3(sin(a), 0, cos(a)) * (0.004 if j == 1 or j == 2 else 0.0),
		func(p: Vector3) -> Vector3: return j0 + b.y * (p - j0).dot(b.y), func(_i: int, j: int) -> int: return MADEIRA if j < 2 else COURO, func(_i: int, j: int, p: Vector3) -> float: return gasto(p) - 0.12 * j, fixo({"pe_e": 0.8, "canela_e": 0.2}), 0.006, true)
	return pronto()

# ------------------------------------------------------------ elmo
const ABA := [[0.0, 1.580], [9.0, 1.601], [34.0, 1.612], [41.0, 1.596], [47.0, 1.500], [58.0, 1.478], [76.0, 1.486], [98.0, 1.512], [130.0, 1.503], [180.0, 1.497]]
func no_elmo(a: float, y: float, rel := 0.0) -> Vector3:
	var c := Vector3(0, 1.612, 0.026); var alto := 0.145; var w := 0.116; var f := 0.137; var t := 0.137
	var k := sqrt(maxf(0.0, 1.0 - pow(maxf(y - c.y, 0.0) / alto, 2.3)))
	if y < c.y: k = 1.0 - 0.10 * smoothstep(0.0, 0.13, c.y - y) * (1.0 if absf(a) < 1.75 else 0.25)          # segue a mandíbula
	var s := sin(a); var q := cos(a); var e := 2.0 / 2.15
	return Vector3(signf(s) * pow(absf(s), e) * (w * k + rel), y, c.z - signf(q) * pow(absf(q), e) * ((f if q > 0.0 else t) * k + rel))
func so_elmo() -> void:
	limpar()
	var j0: Vector3 = B.cabeca; var pes := func(_p: Vector3) -> Array: return [[0, 0, 0, 0], [1.0, 0.0, 0.0, 0.0]]
	var angs := []
	for g: float in [0.0, 9.0, 20.0, 33.0, 41.0, 47.0, 53.0, 64.0, 80.0, 98.0, 116.0, 136.0, 158.0]: angs.append(g)
	angs.append(180.0); var todos := []
	for i in range(angs.size() - 1, 0, -1): todos.append(-angs[i])
	todos.append_array(angs); var ni := todos.size() - 1; var nj := 11
	var P := func(i: int, j: int) -> Vector3:
		var g: float = todos[i]; var a := deg_to_rad(g); var y0 := tab(ABA, absf(g)); var y: float
		if j <= 3: y = y0 + [0.0, 0.005, 0.010, 0.013][j]
		else: y = lerpf(maxf(y0 + 0.013, 1.0), 1.757, sin((j - 3) / 8.0 * PI * 0.5))
		return no_elmo(a, minf(y, 1.7569), (0.0035 if j == 1 or j == 2 else 0.0) + (0.010 * smoothstep(0.03, 0.0, y - y0) if absf(g) > 100.0 else 0.0))
	var luz := func(i: int, j: int, p: Vector3) -> float: var g: float = todos[i]; return gasto(p) + 0.42 * exp(-pow((g + 28.0) / 24.0, 2.0)) * exp(-pow((p.y - 1.685) / 0.035, 2.0)) - 0.22 * smoothstep(60.0, 110.0, absf(g)) - 0.30 * smoothstep(1.60, 1.49, p.y)
	casca(ni, nj, P, func(_p: Vector3) -> Vector3: return Vector3(0, 1.60, 0.026), func(_i: int, j: int) -> int: return BORDA if j < 2 else METAL, luz, pes, 0.006, true)
	# Faixa da testa em ponta, com rebites; guarda da bochecha com filete.
	var faixa := []
	for i in 17: var g := lerpf(-60.0, 60.0, i / 16.0); var y := 1.638 - 0.020 * clampf(absf(g) / 60.0, 0.0, 1.0) + 0.020 * exp(-pow(g / 7.0, 2.0)); faixa.append([no_elmo(deg_to_rad(g), y), (no_elmo(deg_to_rad(g), y) - Vector3(0, 1.60, 0.026)).normalized()])
	fita(faixa, 0.034, 0.007, METAL, pes, false, 0.86, 0.004, 0.14)
	for k: float in [-1.0, 1.0]:
		var fil := []
		for i in 17: var g := lerpf(-60.0, 60.0, i / 16.0); var y := 1.638 - 0.020 * clampf(absf(g) / 60.0, 0.0, 1.0) + 0.020 * exp(-pow(g / 7.0, 2.0)) + k * 0.0165; fil.append([no_elmo(deg_to_rad(g), y, 0.004), faixa[i][1]])
		fita(fil, 0.007, 0.0045, BORDA, pes, false, 0.4, 0.002)
	for g: float in [-46.0, -26.0, 26.0, 46.0]: var y := 1.638 - 0.020 * absf(g) / 60.0; var p := no_elmo(deg_to_rad(g), y, 0.007); rebite(p, p - Vector3(0, 1.60, 0.026), 0.0062, pes)
	for s: float in [-1.0, 1.0]:
		var p := no_elmo(deg_to_rad(88.0) * s, 1.590, 0.002); rebite(p, Vector3(s, 0, 0), 0.012, pes)
		var q := no_elmo(deg_to_rad(62.0) * s, 1.505, 0.002); rebite(q, q - Vector3(0, 1.505, 0.026), 0.006, pes)
	# Crista: lâmina baixa da testa à nuca, com a ponta curta no alto.
	var cr := []
	for i in 15: cr.append(lerpf(-0.06, 1.0, i / 14.0))
	var perto := func(u: float) -> Vector3:
		var t := lerpf(-62.0, 62.0, (u + 0.06) / 1.06); return Vector3(0, 1.612 + 0.145 * pow(cos(deg_to_rad(t)), 2.0 / 2.3), 0.026 + 0.137 * signf(t) * pow(absf(sin(deg_to_rad(t))), 1.0))
	for i in 14:
		var a: Vector3 = perto.call(cr[i]); var b: Vector3 = perto.call(cr[i + 1]); var c := Vector3(0, 1.60, 0.026); var na := (a - c).normalized(); var nb := (b - c).normalized()
		var ha := altura_crista(cr[i]); var hb := altura_crista(cr[i + 1])
		for s: float in [-1.0, 1.0]:
			var x := Vector3(s * 0.011, 0, 0); var n := Vector3(s, 0.35, 0).normalized()
			quadro([a + x - na * 0.004, n, -0.35], [b + x - nb * 0.004, n, -0.35], [b + nb * hb + x * 0.14, n, 0.3], [a + na * ha + x * 0.14, n, 0.3], BORDA if i in [0, 13] else METAL, 0.62, pes)
			quadro([a + na * ha + x * 0.14, na, 0.55], [b + nb * hb + x * 0.14, nb, 0.55], [b + nb * hb, nb, 0.55], [a + na * ha, na, 0.55], BORDA, 0.62, pes)
	for i in _v.size(): _v[i] -= j0
	gravar(pronto(), "elmo_metal")
func altura_crista(u: float) -> float: return 0.011 * smoothstep(-0.10, 0.25, u) * smoothstep(1.05, 0.7, u) + 0.024 * exp(-pow((u - 0.40) / 0.085, 2.0))

# ------------------------------------------------------------ o que some debaixo
## Triângulos do corpo que a peça de ferro substitui: saem da malha enquanto ela está vestida.
func esconder() -> void:
	var r: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SAIDA + "corpo.json"))
	var pl := []
	for l: String in ["e", "d"]: pl.append(barra_da_manga(l, 0.130))
	for mi: MeshInstance3D in get_child(0).find_children("*", "MeshInstance3D", true, false):
		if not str(mi.name).begins_with("corpo"): continue
		var a := mi.mesh.surface_get_arrays(0); cv = a[Mesh.ARRAY_VERTEX]; ci = a[Mesh.ARRAY_INDEX]; cb = a[Mesh.ARRAY_BONES]; cw = a[Mesh.ARRAY_WEIGHTS]; cn = a[Mesh.ARRAY_NORMAL]; por = cb.size() / cv.size()
		var tr := PackedFloat32Array(); var pr := PackedFloat32Array(); var br := PackedFloat32Array()
		for i in cv.size(): tr.append(peso(i, ["quadril", "tronco", "peito", "pescoco", "ombro_e", "ombro_d", "braco_e", "braco_d"])); pr.append(peso(i, ["canela_e", "canela_d", "pe_e", "pe_d", "ponta_e", "ponta_d"])); br.append(peso(i, ["cabeca"]))
		var peito := []; var pes := []; var elmo := []; var cab := {}
		for i: float in r[str(mi.name)].elmo: cab[int(i)] = true
		for t in range(0, ci.size(), 3):
			var p := true; var q := true
			for k in 3:
				var i := ci[t + k]; var y := cv[i].y
				if tr[i] < 0.6 or br[i] > 0.3 or y < 1.045 or y - 0.4 * cv[i].z > 1.437 or (no_braco(i) and cv[i].dot(pl[0 if cv[i].x < 0.0 else 1][0]) > pl[0 if cv[i].x < 0.0 else 1][1]): p = false
				if pr[i] < 0.5 or y < 0.140 or y > 0.482: q = false
			var base := minf(cv[ci[t]].y, minf(cv[ci[t + 1]].y, cv[ci[t + 2]].y))
			if base > 0.140 and base < 0.462 and pr[ci[t]] + pr[ci[t + 1]] + pr[ci[t + 2]] > 1.2: q = true
			var h := true
			for k in 3: var i := ci[t + k]; if not cab.has(i) or cv[i].y < 1.632 and not (cv[i].z > 0.07 and cv[i].y > 1.535): h = false
			if h: elmo.append(t)
			if p: peito.append(t)
			if q: pes.append(t)
		var manga := []
		for i in cv.size(): if no_braco(i) and tr[i] > 0.3 and cv[i].dot(pl[0 if cv[i].x < 0.0 else 1][0]) < pl[0 if cv[i].x < 0.0 else 1][1] + 0.004: manga.append(i)
		r[str(mi.name)]["peito_metal"] = manga; r[str(mi.name)]["some_peito"] = peito; r[str(mi.name)]["some_pes"] = pes; r[str(mi.name)]["some_elmo"] = elmo; print("some elmo ", elmo.size()); print("some ", mi.name, " peito ", peito.size(), " pes ", pes.size(), " de ", ci.size() / 3)
	FileAccess.open(SAIDA + "corpo.json", FileAccess.WRITE).store_string(JSON.stringify(r))
