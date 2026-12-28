class_name Malha
extends RefCounted
## Escultor low poly: junta primitivas facetadas com cor por vértice numa malha só.
## Tudo do jogo é feito aqui, então cada objeto custa uma única chamada de desenho.

var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _c := PackedColorArray()
var t := Transform3D.IDENTITY     ## transformação aplicada às próximas primitivas
var varia := 0.05                 ## variação de tom por face (pincelada)

static var _mat: ShaderMaterial
static var _cache := {}
static var _sh_contorno: Shader

func em(pos: Vector3, rot_graus := Vector3.ZERO, escala := Vector3.ONE) -> Malha:
	t = Transform3D(Basis.from_euler(rot_graus * (PI / 180.0)).scaled_local(escala), pos)
	return self

func tri(a: Vector3, b: Vector3, c: Vector3, cor: Color, fora := Vector3.INF) -> void:
	a = t * a; b = t * b; c = t * c
	var n := (a - c).cross(a - b)
	if n.length_squared() < 1e-12:
		return
	n = n.normalized()
	# As primitivas são convexas: vira a face para longe do centro.
	if fora != Vector3.INF and n.dot((a + b + c) / 3.0 - t * fora) < 0.0:
		var x := b; b = c; c = x
		n = -n
	var k := fposmod(sin(a.x * 12.9 + b.y * 78.2 + c.z * 37.7 + a.y * 5.1) * 43758.5, 1.0) - 0.5
	var cf := cor.lightened(k * varia * 2.0) if k > 0.0 else cor.darkened(-k * varia * 2.0)
	_v.append_array([a, b, c]); _n.append_array([n, n, n]); _c.append_array([cf, cf, cf])

func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, cor: Color, fora := Vector3.INF) -> void:
	tri(a, b, c, cor, fora)
	tri(a, c, d, cor, fora)

func caixa(tam: Vector3, cor: Color, afina := 1.0) -> Malha:
	var h := tam * 0.5
	var p: Array[Vector3] = []
	for y: float in [-1.0, 1.0]:
		var k := afina if y > 0 else 1.0
		for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			p.append(Vector3(q.x * h.x * k, y * h.y, q.y * h.z * k))
	var o := Vector3.ZERO
	quad(p[0], p[1], p[2], p[3], cor.darkened(0.15), o)
	quad(p[4], p[5], p[6], p[7], cor.lightened(0.08), o)
	for i in 4:
		quad(p[i], p[(i + 1) % 4], p[(i + 1) % 4 + 4], p[i + 4], cor, o)
	return self

## Cilindro/cone facetado, base em y=0.
func cilindro(r0: float, r1: float, alt: float, lados: int, cor: Color, cor_topo := Color(0, 0, 0, 0)) -> Malha:
	var o := Vector3(0, alt * 0.5, 0)
	var ct := cor if cor_topo.a == 0.0 else cor_topo
	for i in lados:
		var a := TAU * i / lados
		var b := TAU * (i + 1) / lados
		var pa := Vector3(cos(a), 0, sin(a)); var pb := Vector3(cos(b), 0, sin(b))
		var u := Vector3(0, alt, 0)
		quad(pa * r0, pb * r0, pb * r1 + u, pa * r1 + u, cor, o)
		if r1 > 0.001: tri(pa * r1 + u, pb * r1 + u, u, ct, o)
		if r0 > 0.001: tri(pa * r0, pb * r0, Vector3.ZERO, cor.darkened(0.2), o)
	return self

## Bola facetada. tremor deixa irregular (pedra, copa).
func bola(r: float, lados: int, aneis: int, cor: Color, tremor := 0.0, sem := 0) -> Malha:
	var pts: Array = []
	for j in aneis + 1:
		var fi := PI * j / aneis
		var linha: Array[Vector3] = []
		for i in lados:
			var th := TAU * (i + (j % 2) * 0.5) / lados
			var rr := r
			if tremor > 0.0:
				rr *= 1.0 + (fposmod(sin((i + 1) * 12.7 + (j + 1) * 31.3 + sem * 7.7) * 4375.5, 1.0) - 0.5) * 2.0 * tremor
			if j == 0 or j == aneis: rr = r
			linha.append(Vector3(sin(fi) * cos(th), cos(fi), sin(fi) * sin(th)) * rr)
		pts.append(linha)
	for j in aneis:
		for i in lados:
			var k := (i + 1) % lados
			var a: Vector3 = pts[j][i]; var b: Vector3 = pts[j][k]
			var d: Vector3 = pts[j + 1][i]; var e: Vector3 = pts[j + 1][k]
			var sombra := cor.darkened(0.12 * float(j) / aneis)
			if j % 2 == 0:
				tri(a, b, d, sombra, Vector3.ZERO); tri(b, e, d, sombra, Vector3.ZERO)
			else:
				tri(a, b, e, sombra, Vector3.ZERO); tri(a, e, d, sombra, Vector3.ZERO)
	return self

## Peça forjada: perfil de meia-largura e centro ao longo do comprimento (eixo +Y).
func perfil(ws: Array, cs: Array, comp: float, esp: float, cor: Color, fio := true) -> Malha:
	var n := ws.size()
	for i in n - 1:
		if ws[i] <= 0.0 and ws[i + 1] <= 0.0:
			continue
		var y0 := comp * i / (n - 1); var y1 := comp * (i + 1) / (n - 1)
		var w0 := maxf(ws[i], 0.001); var w1 := maxf(ws[i + 1], 0.001)
		var c0: float = cs[i]; var c1: float = cs[i + 1]
		var e := esp * 0.5
		var o := Vector3((c0 + c1) * 0.5, (y0 + y1) * 0.5, 0)
		for s: float in [-1.0, 1.0]:
			if fio:
				# Seção em losango: lombada no meio, fio nas beiradas.
				var claro := cor.lightened(0.2) if s > 0 else cor
				quad(Vector3(c0 - w0, y0, 0), Vector3(c0, y0, e * s), Vector3(c1, y1, e * s), Vector3(c1 - w1, y1, 0), cor, o)
				quad(Vector3(c0 + w0, y0, 0), Vector3(c0, y0, e * s), Vector3(c1, y1, e * s), Vector3(c1 + w1, y1, 0), claro, o)
			else:
				quad(Vector3(c0 - w0, y0, e * s), Vector3(c0 + w0, y0, e * s), Vector3(c1 + w1, y1, e * s), Vector3(c1 - w1, y1, e * s), cor, o)
				quad(Vector3(c0 + w0 * s, y0, -e), Vector3(c0 + w0 * s, y0, e), Vector3(c1 + w1 * s, y1, e), Vector3(c1 + w1 * s, y1, -e), cor.darkened(0.1), o)
	return self

## Polígono plano deitado (XZ) com espessura.
func chapa(pol: PackedVector2Array, esp: float, cor: Color) -> Malha:
	var idx := Geometry2D.triangulate_polygon(pol)
	var o := Vector3.ZERO
	for p in pol: o += Vector3(p.x, 0, p.y) / pol.size()
	for i in range(0, idx.size(), 3):
		var a := pol[idx[i]]; var b := pol[idx[i + 1]]; var c := pol[idx[i + 2]]
		var baixo := Vector3(0, -99, 0)
		tri(Vector3(a.x, esp, a.y), Vector3(b.x, esp, b.y), Vector3(c.x, esp, c.y), cor.lightened(0.08), baixo)
	for i in pol.size():
		var a := pol[i]; var b := pol[(i + 1) % pol.size()]
		quad(Vector3(a.x, 0, a.y), Vector3(b.x, 0, b.y), Vector3(b.x, esp, b.y), Vector3(a.x, esp, a.y), cor.darkened(0.12), o + Vector3(0, esp * 0.5, 0))
	return self

func pronta() -> ArrayMesh:
	var m := ArrayMesh.new()
	if _v.is_empty():
		return m
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = _v
	arr[Mesh.ARRAY_NORMAL] = _n
	arr[Mesh.ARRAY_COLOR] = _c
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	m.surface_set_material(0, material())
	return m

func no(pai: Node = null, pos := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = pronta()
	mi.position = pos
	if pai: pai.add_child(mi)
	return mi

# ------------------------------------------------------------ materiais
static func material() -> ShaderMaterial:
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = load("res://recursos/sombreadores/gravura.gdshader")
	return _mat

## Material próprio (brilho, tom, vento). contorno em metros.
static func material_novo(contorno := 0.0, params := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://recursos/sombreadores/gravura.gdshader")
	for k: String in params: m.set_shader_parameter(k, params[k])
	if contorno > 0.0:
		var o := ShaderMaterial.new()
		o.shader = load("res://recursos/sombreadores/contorno.gdshader")
		o.set_shader_parameter("espessura", contorno)
		m.next_pass = o
	return m

static func brilhante(cor: Color, alfa := 1.0) -> StandardMaterial3D:
	var k := "b%s%.2f" % [cor.to_html(), alfa]
	if not _cache.has(k):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(cor, alfa)
		if alfa < 1.0:
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_cache[k] = m
	return _cache[k]

static func guardada(chave: String, fazer: Callable) -> Mesh:
	if not _cache.has(chave):
		_cache[chave] = fazer.call()
	return _cache[chave]
