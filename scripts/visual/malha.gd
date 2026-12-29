class_name Malha
extends RefCounted
## Escultor low poly: junta primitivas facetadas com cor por vértice numa malha só.
## Tudo do jogo é feito aqui, então cada objeto custa uma única chamada de desenho.

var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _c := PackedColorArray()
var _uv := PackedVector2Array()
var t := Transform3D.IDENTITY     ## transformação aplicada às próximas primitivas
var base := Transform3D.IDENTITY  ## moldura da peça: em() parte daqui (ala de casa, item apoiado)
var sombras: Array = []            ## [y escuro, y claro, força]: sombra pintada no pé e sob o beiral
var varia := 0.05                 ## variação de tom por face (pincelada)
var grosso := 1.0                 ## < 1 tira lados de cilindros e bolas (versão de longe)
var _camada := 255                ## camada em camadas.webp; 255 = sem textura
var _metros := 1.0
var _media := Color.WHITE
var _tinge := 0.0
var _caber := Vector2.ZERO        ## se definido, a textura inteira cabe nesta medida

const CAMADAS := "res://recursos/texturas/camadas.webp"
const RELEVO := "res://recursos/texturas/comum/relevo_camadas.webp"

static var _mat: ShaderMaterial
static var _cache := {}
static var _sh_contorno: Shader

func em(pos: Vector3, rot_graus := Vector3.ZERO, escala := Vector3.ONE) -> Malha:
	t = base * Transform3D(Basis.from_euler(rot_graus * (PI / 180.0)).scaled_local(escala), pos)
	return self

## Próximas primitivas usam esta pintura de dados/texturas.json ("" volta à cor lisa).
## tinge: quanto a cor pedida puxa a pintura (0 = pintura pura, 1 = média igual à cor).
## caber: largura e altura em que a imagem entra uma vez só (baú, barril).
func tex(nome := "", tinge := 0.35, caber := Vector2.ZERO) -> Malha:
	_camada = 255
	if nome != "":
		var d: Dictionary = Dados.texturas[nome]
		_camada = int(d.camada)
		_metros = d.metros
		_media = Color(d.media)
	_tinge = tinge
	_caber = caber
	return self

## Próximas primitivas brilham sozinhas, na cor pedida.
func brasa() -> Malha:
	_camada = 200
	return self

func _tinta(cor: Color) -> Color:
	if _camada >= 200: return Color(cor, _camada / 255.0)
	var k := func(x: float, m: float) -> float: return clampf(lerpf(1.0, x / maxf(m, 0.05), _tinge) * 0.5, 0.0, 1.0)
	return Color(k.call(cor.r, _media.r), k.call(cor.g, _media.g), k.call(cor.b, _media.b), _camada / 255.0)

func tri(a: Vector3, b: Vector3, c: Vector3, cor: Color, fora := Vector3.INF) -> void:
	var la := a; var lb := b; var lc := c
	a = t * a; b = t * b; c = t * c
	var n := (a - c).cross(a - b)
	if n.length_squared() < 1e-12:
		return
	n = n.normalized()
	# As primitivas são convexas: vira a face para longe do centro.
	if fora != Vector3.INF and n.dot((a + b + c) / 3.0 - t * fora) < 0.0:
		var x := b; b = c; c = x
		x = lb; lb = lc; lc = x
		n = -n
	var k := fposmod(sin(a.x * 12.9 + b.y * 78.2 + c.z * 37.7 + a.y * 5.1) * 43758.5, 1.0) - 0.5
	var cb := _tinta(cor)
	var cf := cb.lightened(k * varia * 2.0) if k > 0.0 else cb.darkened(-k * varia * 2.0)
	if _camada < 200:
		# A pintura é projetada no plano da própria face, com o "para cima" da peça.
		var esc := t.basis.get_scale()
		la *= esc; lb *= esc; lc *= esc
		var nl := (la - lc).cross(la - lb).normalized()
		var u := Vector3.RIGHT if absf(nl.y) > 0.93 else Vector3.UP.cross(nl).normalized()
		var v := nl.cross(u)
		if absf(nl.y) > 0.93: v = Vector3.BACK * -1.0
		var m := Vector2(_metros, _metros) if _caber == Vector2.ZERO else _caber
		var o := Vector2.ZERO if _caber == Vector2.ZERO else Vector2(0.5, 0.5)
		for p: Vector3 in [la, lb, lc]: _uv.append(Vector2(p.dot(u), -p.dot(v)) / m + o)
	else:
		_uv.append_array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
	_v.append_array([a, b, c]); _n.append_array([n, n, n])
	if sombras.is_empty() or _camada == 200: _c.append_array([cf, cf, cf])
	else:
		for p: Vector3 in [a, b, c]:
			var e := 1.0
			for q: Array in sombras: e *= 1.0 - float(q[2]) * (1.0 - clampf((p.y - float(q[0])) / (float(q[1]) - float(q[0])), 0.0, 1.0))
			_c.append(Color(cf.r * e, cf.g * e, cf.b * lerpf(e, 1.0, 0.15), cf.a))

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

## Bloco de cantos chanfrados ao longo de Y. secoes = [[y, meia largura x, meia largura z, chanfro], ...]
func prisma(secoes: Array, cor: Color) -> Malha:
	var aneis: Array = []
	for s: Array in secoes:
		var x: float = s[1]; var z: float = s[2]; var b: float = minf(s[3], minf(x, z) * 0.99)
		var y: float = s[0]
		aneis.append([Vector3(x, y, -z + b), Vector3(x, y, z - b), Vector3(x - b, y, z), Vector3(-x + b, y, z), Vector3(-x, y, z - b), Vector3(-x, y, -z + b), Vector3(-x + b, y, -z), Vector3(x - b, y, -z)])
	for i in aneis.size() - 1:
		var o := Vector3(0, (float(secoes[i][0]) + float(secoes[i + 1][0])) * 0.5, 0)
		for k in 8:
			var q := (k + 1) % 8
			# Os chanfros pegam luz: um tom acima das faces.
			quad(aneis[i][k], aneis[i][q], aneis[i + 1][q], aneis[i + 1][k], cor.lightened(0.10) if k % 2 == 1 else cor, o)
	for p: int in [0, aneis.size() - 1]:
		var c := Vector3(0, secoes[p][0], 0)
		var o := c + Vector3(0, 0.1 if p == 0 else -0.1, 0)
		for k in 8: tri(c, aneis[p][k], aneis[p][(k + 1) % 8], cor.darkened(0.08) if p == 0 else cor.lightened(0.06), o)
	return self

## Face vista dos dois lados (toldo, bandeira).
func pano2(a: Vector3, b: Vector3, c: Vector3, d: Vector3, cor: Color) -> void:
	var n := (b - a).cross(d - a).normalized()
	quad(a, b, c, d, cor, a - n)
	quad(a, b, c, d, cor.darkened(0.12), a + n)

## Linha quebrada desenhada como fita em relevo no plano XY, à altura z.
func risco(pts: Array, larg: float, z: float, esp: float, cor: Color) -> Malha:
	for i in pts.size() - 1:
		var a := Vector3(pts[i][0], pts[i][1], z); var b := Vector3(pts[i + 1][0], pts[i + 1][1], z)
		var d := b - a
		t = Transform3D(Basis(Vector3.BACK, atan2(-d.x, d.y)), (a + b) * 0.5)
		caixa(Vector3(larg, d.length() + larg * 0.6, esp), cor)
	return self

## Cilindro/cone facetado, base em y=0.
func cilindro(r0: float, r1: float, alt: float, lados: int, cor: Color, cor_topo := Color(0, 0, 0, 0)) -> Malha:
	if grosso < 1.0: lados = maxi(4, int(lados * grosso))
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

## Cone ou tubo sem as tampas: metade dos triângulos quando elas não aparecem.
func tubo(r0: float, r1: float, alt: float, lados: int, cor: Color, cor_topo := Color(0, 0, 0, 0)) -> Malha:
	var o := Vector3(0, alt * 0.5, 0)
	var u := Vector3(0, alt, 0)
	for i in lados:
		var pa := Vector3(cos(TAU * i / lados), 0, sin(TAU * i / lados)); var pb := Vector3(cos(TAU * (i + 1) / lados), 0, sin(TAU * (i + 1) / lados))
		if r1 < 0.001: tri(pa * r0, pb * r0, u, cor, o)
		elif r0 < 0.001: tri(pa * r1 + u, pb * r1 + u, Vector3.ZERO, cor, o)
		else: quad(pa * r0, pb * r0, pb * r1 + u, pa * r1 + u, cor if cor_topo.a == 0.0 else cor.lerp(cor_topo, 0.5), o)
	return self

## Bola facetada. tremor deixa irregular (pedra, copa).
func bola(r: float, lados: int, aneis: int, cor: Color, tremor := 0.0, sem := 0) -> Malha:
	if grosso < 1.0: lados = maxi(4, int(lados * grosso)); aneis = maxi(2, int(aneis * grosso))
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
	arr[Mesh.ARRAY_TEX_UV] = _uv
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
		_mat.set_shader_parameter("camadas_pintadas", load(CAMADAS))
		_mat.set_shader_parameter("relevo_camadas", load(RELEVO))
	return _mat

## Material próprio (brilho, tom, vento). contorno em metros.
static func material_novo(contorno := 0.0, params := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://recursos/sombreadores/gravura.gdshader")
	m.set_shader_parameter("camadas_pintadas", load(CAMADAS))
	m.set_shader_parameter("relevo_camadas", load(RELEVO))
	for k: String in params: m.set_shader_parameter(k, params[k])
	if contorno > 0.0:
		var o := ShaderMaterial.new()
		o.shader = load("res://recursos/sombreadores/contorno.gdshader")
		o.set_shader_parameter("espessura", contorno)
		m.next_pass = o
	return m

## Imagem recortada em pé (flor, bandeirola, placa).
static func recorte(pai: Node, nome: String, tam: Vector2, pos: Vector3, giro := 0.0, vento := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = tam
	mi.mesh = q
	var k := "r%s%.2f" % [nome, vento]
	if not _cache.has(k):
		var m := ShaderMaterial.new()
		m.shader = load("res://recursos/sombreadores/recorte.gdshader")
		m.set_shader_parameter("imagem", load("res://recursos/texturas/%s/%s_01.png" % [nome.get_slice("_", 0), nome]))
		m.set_shader_parameter("vento", vento)
		_cache[k] = m
	mi.material_override = _cache[k]
	mi.position = pos
	mi.rotation.y = giro
	pai.add_child(mi)
	return mi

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

## O mesmo para qualquer coisa que valha a pena fazer uma vez só.
static func guardado(chave: String, fazer: Callable) -> Variant:
	if not _cache.has(chave): _cache[chave] = fazer.call()
	return _cache[chave]

static func guardada(chave: String, fazer: Callable) -> Mesh:
	if not _cache.has(chave):
		_cache[chave] = fazer.call()
	return _cache[chave]
