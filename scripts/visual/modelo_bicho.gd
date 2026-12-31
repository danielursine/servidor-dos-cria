class_name ModeloBicho
extends Node3D
## Bichos low poly animados por código. `montar` escolhe pelo campo "modelo" de mobs.json.

var material: ShaderMaterial
var j := {}
var fase := 0.0
var tipo := ""
var variacao := 0
var _pecas: Array = []       ## [Malha, junta] à espera da costura
var _esq: Skeleton3D
static var _prontas := {}    ## espécie -> malha costurada, igual para todos os da mesma espécie

func montar(def: Dictionary) -> void:
	tipo = def.modelo
	variacao = int(def.get("variacao", 0))
	material = Malha.material_novo(0.0 if tipo == "fofuo" else 0.02, {"aceso": 0.8})
	var c: Array = def.cores.map(func(x: String) -> Color: return Color(x))
	call("_" + tipo, c)
	_costurar(tipo + str(def.cores) + str(variacao))
	scale = Vector3.ONE * float(def.escala)
	fase = randf() * 9.0

func _junta(n: String, pai: Node3D, pos: Vector3) -> Node3D:
	var x := Node3D.new()
	x.position = pos
	pai.add_child(x)
	j[n] = x
	return x

func _por(m: Malha, pai: Node3D) -> void:
	_pecas.append([m, pai])

## Junta as peças numa malha só, presa às juntas por um esqueleto: um bicho, uma chamada de desenho.
func _costurar(chave: String) -> void:
	_esq = Skeleton3D.new()
	add_child(_esq)
	var pele := Skin.new()
	var nomes := j.keys()
	for i in nomes.size():
		_esq.add_bone(nomes[i])
		pele.add_bind(i, Transform3D.IDENTITY)
	if not _prontas.has(chave):
		_prontas[chave] = _emendar(_pecas)
		if tipo == "fofuo": _prontas[chave + "l"] = _emendar([[Fofuo.malha(variacao, true), _pecas[0][1]]])
	_pecas.clear()
	var mi := MeshInstance3D.new()
	mi.mesh = _prontas[chave]
	mi.skin = pele
	mi.material_override = material
	mi.custom_aabb = AABB(Vector3(-1.4, -0.6, -1.8), Vector3(2.8, 3.0, 3.6)) if tipo != "morcego" else AABB(Vector3.ONE * -2.8, Vector3.ONE * 5.6)
	_esq.add_child(mi)
	mi.skeleton = NodePath("..")
	mi.visibility_range_end = ModeloPronto.SOME
	if _prontas.has(chave + "l"):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.visibility_range_end = ModeloPronto.PERTO
		for so_sombra: bool in [true, false]:
			var l: MeshInstance3D = mi.duplicate(); l.mesh = _prontas[chave + "l"]
			l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if so_sombra else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			if not so_sombra: l.visibility_range_begin = ModeloPronto.PERTO; l.visibility_range_end = ModeloPronto.SOME
			_esq.add_child(l)
	_posar()

func _emendar(pecas: Array) -> ArrayMesh:
	var nomes := j.keys()
	var v := PackedVector3Array(); var n := PackedVector3Array(); var c := PackedColorArray(); var uv := PackedVector2Array()
	var o := PackedInt32Array(); var w := PackedFloat32Array()
	for p: Array in pecas:
		var m: Malha = p[0]
		v.append_array(m._v); n.append_array(m._n); c.append_array(m._c); uv.append_array(m._uv)
		var osso := nomes.find(j.find_key(p[1]))
		for i in m._v.size():
			o.append_array([osso, 0, 0, 0]); w.append_array([1.0, 0.0, 0.0, 0.0])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_NORMAL] = n; arr[Mesh.ARRAY_COLOR] = c; arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_BONES] = o; arr[Mesh.ARRAY_WEIGHTS] = w
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return am

func _posar() -> void:
	var i := 0
	for n: String in j:
		var x: Node3D = j[n]
		var t := x.transform
		while x.get_parent() != self:
			x = x.get_parent()
			t = x.transform * t
		_esq.set_bone_pose(i, t)
		i += 1

func _dodo(c: Array) -> void:
	var corpo := _junta("corpo", self, Vector3(0, 0.95, 0))
	var m := Malha.new()
	m.tex("mercurio_dodo_penas", 0.3)
	m.em(Vector3(0, 0, 0.05), Vector3(-12, 0, 0), Vector3(0.9, 0.95, 1.2)).bola(0.55, 8, 6, c[0], 0.04, 1)
	m.em(Vector3(0, -0.08, -0.32), Vector3.ZERO, Vector3(0.85, 1, 0.7)).bola(0.42, 7, 5, c[1])
	for i in 4:
		m.em(Vector3((i - 1.5) * 0.13, 0.28, 0.6), Vector3(40 + i * 5, (i - 1.5) * 25, 0)).caixa(Vector3(0.12, 0.42, 0.05), c[1] if i % 2 == 0 else c[0], 0.5)
	_por(m, corpo)
	var pesc := _junta("pescoco", corpo, Vector3(0, 0.3, -0.45))
	m = Malha.new()
	m.tex("mercurio_dodo_penas", 0.3)
	m.em(Vector3(0, -0.1, 0), Vector3(-14, 0, 0)).cilindro(0.24, 0.17, 0.6, 7, c[0])
	m.em(Vector3(0, 0.58, -0.12)).bola(0.24, 7, 5, c[1])
	m.tex("mercurio_dodo_couro", 0.5)
	m.em(Vector3(0, 0.55, -0.32), Vector3(-90, 0, 0)).cilindro(0.15, 0.1, 0.26, 6, c[2])
	m.tex()
	m.em(Vector3(0, 0.53, -0.56), Vector3(-130, 0, 0)).cilindro(0.11, 0.0, 0.22, 6, Color("#4a4d57"))
	for s: float in [-1.0, 1.0]:
		m.em(Vector3(0.17 * s, 0.66, -0.2)).bola(0.07, 6, 4, Color("#fffdf2"))
		m.em(Vector3(0.21 * s, 0.67, -0.24)).bola(0.034, 5, 3, Color("#1c1512"))
	for i in 3:
		m.em(Vector3((i - 1) * 0.05, 0.78, -0.05), Vector3(20, 0, (1 - i) * 22)).cilindro(0.035, 0.0, 0.24, 4, c[0])
	_por(m, pesc)
	for s: float in [-1.0, 1.0]:
		var asa := _junta("asa" + ("e" if s < 0 else "d"), corpo, Vector3(0.46 * s, 0.12, 0))
		m = Malha.new()
		m.tex("mercurio_dodo_penas", 0.3)
		for i in 3:
			m.em(Vector3(0.05 * s, -0.12 - i * 0.03, i * 0.11 - 0.05), Vector3(-15 * i, 0, 14 * s)).caixa(Vector3(0.06, 0.34 - i * 0.05, 0.14), c[1] if i == 1 else c[0].darkened(0.1), 0.6)
		_por(m, asa)
		_perna(c[2].darkened(0.1), s, corpo, Vector3(0.22 * s, -0.42, 0.05), 0.5, 0.07)

func _perna(cor: Color, s: float, pai: Node3D, pos: Vector3, alt: float, r: float) -> void:
	var p := _junta("perna" + ("e" if s < 0 else "d"), pai, pos)
	var m := Malha.new()
	m.tex("mercurio_dodo_couro", 0.5)
	m.em(Vector3(0, -alt, 0)).cilindro(r * 0.8, r, alt, 5, cor)
	m.tex("comum_metal_prata", 0.3)
	for i in 3:
		m.em(Vector3((i - 1) * 0.07, -alt + 0.03, -0.1), Vector3(0, (1 - i) * 22, 0)).caixa(Vector3(0.05, 0.05, 0.24), cor.darkened(0.15))
	_por(m, p)

func _javali(c: Array) -> void:
	# Barril de ombro alto, crina em leque, focinho comprido e presa clara: silhueta de javali de longe.
	var corpo := _junta("corpo", self, Vector3(0, 0.6, 0))
	var m := Malha.new()
	m.em(Vector3(0, 0.0, 0.26), Vector3(4, 0, 0), Vector3(0.78, 0.82, 1.1)).bola(0.42, 9, 6, c[0], 0.03, 2)
	m.em(Vector3(0, 0.10, -0.16), Vector3(-8, 0, 0), Vector3(0.88, 1.02, 0.95)).bola(0.44, 9, 6, c[0].lightened(0.05), 0.03, 3)
	m.em(Vector3(0, -0.20, 0.06), Vector3.ZERO, Vector3(0.66, 0.42, 1.2)).bola(0.40, 8, 4, c[0].lightened(0.22))
	for i in 8:
		var u := i / 7.0
		m.em(Vector3(0, 0.44 - 0.20 * u + 0.05 * sin(u * PI), -0.46 + u * 0.98), Vector3(34, 0, 0)).cilindro(0.075, 0.0, 0.30 - 0.12 * u, 4, c[1])
	m.em(Vector3(0, 0.12, 0.70), Vector3(70, 0, 0)).cilindro(0.028, 0.018, 0.16, 5, c[0])
	m.em(Vector3(0, 0.16, 0.86), Vector3(20, 0, 0)).bola(0.05, 5, 3, c[1])
	_por(m, corpo)
	var cab := _junta("pescoco", corpo, Vector3(0, 0.02, -0.50))
	m = Malha.new()
	m.em(Vector3(0, 0.02, -0.06), Vector3.ZERO, Vector3(0.82, 0.88, 1)).bola(0.31, 9, 6, c[0].lightened(0.03))
	m.em(Vector3(0, -0.05, -0.22), Vector3(-96, 0, 0)).cilindro(0.18, 0.115, 0.36, 8, c[0].lerp(c[1], 0.35))
	m.em(Vector3(0, -0.09, -0.59), Vector3(-90, 0, 0)).cilindro(0.125, 0.12, 0.05, 8, Color("#d99a86"))
	for s: float in [-1.0, 1.0]:
		m.em(Vector3(0.042 * s, -0.08, -0.645)).caixa(Vector3(0.03, 0.045, 0.015), Color("#5a2c26"))
		m.em(Vector3(0.11 * s, -0.13, -0.42), Vector3(-24, 0, -40 * s)).cilindro(0.045, 0.026, 0.15, 6, c[2])
		m.em(Vector3(0.205 * s, -0.02, -0.47), Vector3(-10, 0, 12 * s)).cilindro(0.027, 0.0, 0.17, 6, c[2])
		m.em(Vector3(0.18 * s, 0.22, 0.02), Vector3(-8, 0, -34 * s), Vector3(1, 1, 0.45)).cilindro(0.10, 0.0, 0.24, 5, c[1])
		m.em(Vector3(0.175 * s, 0.09, -0.25)).bola(0.042, 6, 4, Color("#fff6dc"))
		m.em(Vector3(0.196 * s, 0.09, -0.275)).bola(0.026, 5, 3, Color("#1c1512"))
		m.em(Vector3(0.17 * s, 0.15, -0.26), Vector3(0, 0, -20 * s)).caixa(Vector3(0.11, 0.035, 0.09), c[1])
	_por(m, cab)
	for q: Array in [["pernae", -1, -0.3], ["pernad", 1, -0.3], ["traze", -1, 0.4], ["trazd", 1, 0.4]]:
		var p := _junta(q[0], corpo, Vector3(0.21 * q[1], -0.16, q[2]))
		m = Malha.new()
		m.em(Vector3(0, -0.30, 0)).cilindro(0.065, 0.13, 0.34, 6, c[0].darkened(0.08))
		m.em(Vector3(0, -0.44, -0.01)).cilindro(0.075, 0.062, 0.15, 6, Color("#3a2a24"))
		_por(m, p)

## Gota de brejo: corpo mole, olhos grandes, miolo claro e um broto na cabeça.
func _slime(c: Array) -> void:
	var corpo := _junta("corpo", self, Vector3.ZERO)
	var m := Malha.new()
	m.em(Vector3(0, 0.02, 0), Vector3.ZERO, Vector3(1.12, 0.22, 1.12)).bola(0.50, 12, 4, c[1])
	m.em(Vector3(0, 0.30, 0), Vector3.ZERO, Vector3(1, 0.86, 1)).bola(0.46, 12, 8, c[0])
	m.em(Vector3(0, 0.62, 0.03), Vector3(14, 0, 0)).cilindro(0.17, 0.02, 0.24, 8, c[0].lightened(0.08))
	m.em(Vector3(-0.15, 0.52, -0.20), Vector3(20, 20, 30), Vector3(1, 0.5, 0.5)).bola(0.11, 6, 4, c[2])
	m.em(Vector3(0, 0.80, 0.08), Vector3(20, 0, 24), Vector3(1, 0.2, 0.55)).bola(0.12, 6, 3, Color("#4fae3a"))
	m.em(Vector3(-0.09, 0.80, 0.05), Vector3(20, 0, -30), Vector3(1, 0.2, 0.55)).bola(0.10, 6, 3, Color("#62c244"))
	for s: float in [-1.0, 1.0]:
		m.em(Vector3(0.16 * s, 0.38, -0.37), Vector3.ZERO, Vector3(0.85, 1.1, 0.5)).bola(0.105, 8, 6, Color("#fffdf0"))
		m.em(Vector3(0.155 * s, 0.37, -0.425), Vector3.ZERO, Vector3(0.8, 1.15, 0.4)).bola(0.056, 7, 5, Color("#16301a"))
	m.em(Vector3(0, 0.20, -0.44), Vector3.ZERO, Vector3(1.5, 0.5, 0.4)).bola(0.06, 6, 4, c[1].darkened(0.35))
	_por(m, corpo)

## Fofúo: um pompom só, que estica e achata. O desenho vive em Fofuo.
func _fofuo(_c: Array) -> void: _por(Fofuo.malha(variacao), _junta("corpo", self, Vector3.ZERO))

## Reservas em código dos bichos de Vênus, para quando os modelos do pacote não estão na pasta.
func _lebre(c: Array) -> void:
	var corpo := _junta("corpo", self, Vector3(0, 0.0, 0)); var m := Malha.new()
	m.em(Vector3(0, 0.17, 0.06), Vector3(-12, 0, 0), Vector3(0.75, 0.8, 1.25)).bola(0.15, 10, 7, c[0])
	m.em(Vector3(0, 0.20, 0.22)).bola(0.05, 7, 5, c[2])
	for s: float in [-1.0, 1.0]: m.em(Vector3(0.07 * s, 0.05, 0.10), Vector3.ZERO, Vector3(0.7, 0.8, 1.8)).bola(0.055, 7, 4, c[1])
	_por(m, corpo)
	var p := _junta("pescoco", corpo, Vector3(0, 0.27, -0.12)); m = Malha.new()
	m.em(Vector3(0, 0.02, -0.03), Vector3.ZERO, Vector3(0.9, 0.95, 1.15)).bola(0.085, 10, 7, c[0])
	for s: float in [-1.0, 1.0]:
		m.em(Vector3(0.035 * s, 0.08, 0.0), Vector3(12, 0, -10 * s), Vector3(1, 1, 0.45)).cilindro(0.022, 0.030, 0.20, 7, c[1])
		m.em(Vector3(0.068 * s, 0.04, -0.07)).bola(0.016, 6, 4, Color("#2a1430"))
	_por(m, p)
	for q: Array in [["pernad", 0.05], ["pernae", -0.05]]:
		var j2 := _junta(q[0], corpo, Vector3(q[1], 0.12, -0.10)); m = Malha.new(); m.em(Vector3(0, -0.11, 0)).cilindro(0.022, 0.028, 0.12, 6, c[2]); _por(m, j2)

func _cordeiro(c: Array) -> void:
	var corpo := _junta("corpo", self, Vector3.ZERO); var m := Malha.new()
	for i in 14:
		var a := i * 2.4; var y := 1.0 - 2.0 * (i + 0.5) / 14.0
		m.em(Vector3(cos(a) * sqrt(1.0 - y * y) * 0.16, 0.46 + y * 0.14, sin(a) * sqrt(1.0 - y * y) * 0.24)).bola(0.15, 8, 5, c[0].lightened(0.05 * (i % 3)))
	_por(m, corpo)
	var p := _junta("pescoco", corpo, Vector3(0, 0.60, -0.30)); m = Malha.new()
	m.em(Vector3(0, 0.0, -0.07), Vector3(18, 0, 0), Vector3(0.8, 0.85, 1.25)).bola(0.11, 9, 6, c[1]); m.em(Vector3(0, 0.08, 0.0)).bola(0.09, 8, 5, c[0])
	for s: float in [-1.0, 1.0]:
		m.em(Vector3(0.12 * s, 0.03, -0.01), Vector3(0, 0, -20 * s), Vector3(1.5, 0.6, 0.8)).bola(0.05, 7, 4, c[1])
		m.em(Vector3(0.068 * s, 0.03, -0.13)).bola(0.018, 6, 4, Color("#2a1430"))
	_por(m, p)
	for q: Array in [["pernad", 0.10, -0.18], ["pernae", -0.10, -0.18], ["trazd", 0.10, 0.18], ["traze", -0.10, 0.18]]:
		var j2 := _junta(q[0], corpo, Vector3(q[1], 0.36, q[2])); m = Malha.new(); m.em(Vector3(0, -0.36, 0)).cilindro(0.035, 0.045, 0.36, 6, c[1]); _por(m, j2)

func _pomba(c: Array) -> void:
	var corpo := _junta("corpo", self, Vector3.ZERO); var m := Malha.new()
	m.em(Vector3(0, 0.13, 0.01), Vector3(-18, 0, 0), Vector3(0.75, 0.8, 1.3)).bola(0.085, 9, 6, c[0]); m.em(Vector3(0, 0.12, 0.13), Vector3(-10, 0, 0)).caixa(Vector3(0.06, 0.012, 0.12), c[1])
	for s: float in [-1.0, 1.0]: m.em(Vector3(0.025 * s, 0.0, 0.0)).cilindro(0.006, 0.008, 0.07, 4, Color("#d8604a"))
	_por(m, corpo)
	var p := _junta("pescoco", corpo, Vector3(0, 0.20, -0.06)); m = Malha.new()
	m.em(Vector3(0, 0.02, 0)).bola(0.042, 8, 6, c[0]); m.em(Vector3(0, 0.015, -0.035), Vector3(-90, 0, 0)).cilindro(0.012, 0.0, 0.035, 5, Color("#e8a85a"))
	for s: float in [-1.0, 1.0]: m.em(Vector3(0.034 * s, 0.03, -0.018)).bola(0.008, 5, 3, Color("#2a1430"))
	_por(m, p)
	for q: Array in [["asad", 1.0], ["asae", -1.0]]:
		var a := _junta(q[0], corpo, Vector3(0.055 * q[1], 0.16, 0.0)); m = Malha.new(); m.em(Vector3(0.05 * q[1], -0.01, 0.03), Vector3(0, 10 * q[1], 0), Vector3(1, 0.3, 1.5)).bola(0.055, 8, 4, c[1]); _por(m, a)

func _cobrinha(c: Array) -> void:
	for i in 8:
		var s := _junta("seg%d" % i, self, Vector3(0, 0.1, i * 0.19))
		var r := lerpf(0.13, 0.03, i / 7.0)
		var m := Malha.new()
		m.em(Vector3.ZERO, Vector3.ZERO, Vector3(1, 0.85, 1.35)).bola(r, 6, 4, c[0] if i % 2 == 0 else c[1])
		_por(m, s)
	var cab := _junta("pescoco", self, Vector3(0, 0.2, -0.2))
	var m := Malha.new()
	m.em(Vector3(0, -0.06, 0.08), Vector3(-35, 0, 0)).cilindro(0.1, 0.1, 0.24, 6, c[0])
	m.em(Vector3(0, 0.14, -0.1), Vector3.ZERO, Vector3(1, 0.62, 1.4)).bola(0.15, 6, 4, c[0].lightened(0.1))
	for s: float in [-1.0, 1.0]:
		m.em(Vector3(0.09 * s, 0.2, -0.18)).caixa(Vector3(0.04, 0.05, 0.05), c[2])
		m.em(Vector3(0.05 * s, 0.1, -0.28), Vector3(180, 0, 0)).cilindro(0.016, 0.0, 0.1, 4, Color("#ffffff"))
	_por(m, cab)

func _passaro(c: Array) -> void:
	var corpo := _junta("corpo", self, Vector3(0, 0, 0))
	var m := Malha.new()
	m.em(Vector3.ZERO, Vector3.ZERO, Vector3(0.8, 0.8, 1.4)).bola(0.22, 6, 5, c[0])
	m.em(Vector3(0, 0.12, -0.3)).bola(0.14, 6, 4, c[0])
	m.em(Vector3(0, 0.1, -0.42), Vector3(-90, 0, 0)).cilindro(0.05, 0.0, 0.16, 4, c[2])
	m.em(Vector3(0, 0, 0.42), Vector3(80, 0, 0)).caixa(Vector3(0.2, 0.34, 0.03), c[1], 1.5)
	m.em(Vector3(0, -0.2, 0.05)).caixa(Vector3(0.18, 0.12, 0.2), c[2].darkened(0.2))
	_por(m, corpo)
	for s: float in [-1.0, 1.0]:
		var a := _junta("asa" + ("e" if s < 0 else "d"), corpo, Vector3(0.12 * s, 0.08, 0))
		m = Malha.new()
		m.em(Vector3(0.26 * s, 0, 0.02), Vector3(0, 12 * s, 90)).caixa(Vector3(0.03, 0.5, 0.26), c[0], 0.8)
		m.em(Vector3(0.6 * s, 0, 0.1), Vector3(0, 25 * s, 90)).caixa(Vector3(0.025, 0.34, 0.2), c[1], 0.8)
		_por(m, a)

## Goblin de reserva, para quando a pasta de modelos não está aqui: corcunda, orelhudo e com a faca na mão.
func _goblin(c: Array) -> void:
	var corpo := _junta("corpo", self, Vector3(0, 0.52, 0))
	var pele: Color = c[0] if variacao == 0 else Color("#7a8a5a")
	var m := Malha.new()
	m.em(Vector3(0, 0.02, 0.02), Vector3(10, 0, 0), Vector3(1.0, 1.05, 0.85)).bola(0.19, 8, 6, c[1], 0.03, 1)
	m.em(Vector3(0, 0.20, 0.0), Vector3(16, 0, 0), Vector3(1.15, 0.9, 0.85)).bola(0.18, 8, 6, pele, 0.03, 2)
	m.em(Vector3(0, -0.06, 0)).cilindro(0.19, 0.20, 0.07, 9, Color("#8a5a34"))
	_por(m, corpo)
	var pesc := _junta("pescoco", corpo, Vector3(0, 0.32, -0.08))
	m = Malha.new()
	m.em(Vector3(0, 0.12, -0.03), Vector3.ZERO, Vector3(1.05, 0.95, 1.0)).bola(0.19, 9, 7, pele, 0.02, 3)
	m.em(Vector3(0, 0.09, -0.21), Vector3(-104, 0, 0)).cilindro(0.045, 0.012, 0.15, 6, pele.darkened(0.12))
	for s: float in [-1.0, 1.0]:
		m.em(Vector3(0.17 * s, 0.14, 0.0), Vector3(0, 16 * s, -76 * s), Vector3(1, 1, 0.4)).cilindro(0.075, 0.004, 0.30, 5, pele.lightened(0.06))
		m.em(Vector3(0.075 * s, 0.155, -0.175)).bola(0.040, 6, 4, c[2])
		m.em(Vector3(0.080 * s, 0.155, -0.208)).bola(0.018, 5, 3, Color("#1c1512"))
		m.em(Vector3(0.045 * s, 0.035, -0.185), Vector3(0, 0, 180)).cilindro(0.012, 0.0, 0.045, 4, Color("#f7ead6"))
	_por(m, pesc)
	for s: float in [-1.0, 1.0]:
		var b := _junta("traz" + ("e" if s < 0 else "d"), corpo, Vector3(0.20 * s, 0.22, 0))
		m = Malha.new()
		m.em(Vector3(0.03 * s, -0.36, -0.04), Vector3(10, 0, 5 * s)).cilindro(0.040, 0.052, 0.38, 6, pele)
		m.em(Vector3(0.03 * s, -0.38, -0.06)).bola(0.058, 6, 4, pele.darkened(0.08))
		if s > 0.0: m.em(Vector3(0.04, -0.40, -0.10), Vector3(-80, 0, 0)).prisma([[0.0, 0.022, 0.012, 0.004], [0.20, 0.030, 0.012, 0.004], [0.32, 0.004, 0.004, 0.002]], Color("#aab2bf"))
		_por(m, b)
		var p := _junta("perna" + ("e" if s < 0 else "d"), corpo, Vector3(0.10 * s, -0.10, 0))
		m = Malha.new()
		m.em(Vector3(0, -0.36, 0)).cilindro(0.045, 0.065, 0.36, 6, c[1].darkened(0.1))
		m.em(Vector3(0, -0.38, -0.05), Vector3.ZERO, Vector3(0.9, 0.55, 1.5)).bola(0.075, 6, 4, pele.darkened(0.1))
		_por(m, p)

func animar(estado: String, vel: float, delta: float) -> void:
	_mover(estado, vel, delta)
	_posar()

## estado: parado, andar, correr, aviso, ataque, tonto, dormir, morto
func _mover(estado: String, vel: float, delta: float) -> void:
	fase += delta * (2.0 + vel * 1.8)
	var s := sin(fase)
	var k := 1.0 - exp(-14.0 * delta)
	if tipo == "cobrinha":
		for i in 8:
			var x: Node3D = j["seg%d" % i]
			x.position.x = sin(fase * 1.6 - i * 0.8) * 0.1 * clampf(vel + 0.3, 0.3, 1.4)
		var alvo_y := 0.45 if estado == "aviso" else 0.05 if estado in ["dormir", "morto"] else 0.2
		j.pescoco.position.y = lerpf(j.pescoco.position.y, alvo_y, k)
		j.pescoco.position.z = lerpf(j.pescoco.position.z, -0.7 if estado == "ataque" else 0.0 if estado == "aviso" else -0.2, k)
		return
	var corpo: Node3D = j.corpo
	if tipo in ["slime", "fofuo"]:
		# Tudo nele é esticar e achatar, sempre com o mesmo volume.
		var pulo := absf(sin(fase * 0.9)) if vel > 0.3 or estado == "ataque" else 0.0
		var e := 1.0 + 0.05 * sin(fase * 1.4) + pulo * 0.22 - (0.18 if vel > 0.3 and pulo < 0.25 else 0.0)
		var alto := pulo * 0.30
		match estado:
			"aviso": e = 0.62 + 0.05 * sin(fase * 9.0)
			"ataque": e = 1.35; alto = 0.35
			"tonto": e = 0.8 + 0.12 * sin(fase * 3.0)
			"dormir": e = 0.6
			"morto": e = 0.12
		var f := 1.0 / sqrt(maxf(e, 0.2))
		corpo.scale = corpo.scale.lerp(Vector3(f, e, f), k)
		corpo.position.y = lerpf(corpo.position.y, alto, k)
		corpo.rotation.z = sin(fase * 2.0) * 0.2 if estado == "tonto" else 0.0
		return
	var rot := Vector3.ZERO
	var y := 0.95 if tipo == "dodo" else 0.6 if tipo == "javali" else 0.52 if tipo == "goblin" else 0.0
	var pesc := Vector3.ZERO
	var perna := s * clampf(vel * 10.0, 0, 48)
	match estado:
		"aviso":
			rot.x = 14; pesc.x = 34; perna = sin(fase * 5.0) * 30; y -= 0.08
		"ataque": rot.x = -16; pesc.x = -38
		"tonto": rot.z = sin(fase * 2.0) * 10; pesc.z = sin(fase * 3.0) * 25
		"dormir": y *= 0.45; pesc.x = -50; perna = -70
		"morto": rot.z = 88; y = 0.35; perna = 25
		"parado": pesc.x = maxf(0.0, sin(fase * 0.7)) * (-45 if tipo == "dodo" and sin(fase * 0.21) > 0.4 else 5); pesc.y = sin(fase * 0.4) * 22
		_: pesc.x = s * 9; y += absf(cos(fase)) * 0.06
	corpo.rotation = corpo.rotation.lerp(rot * (PI / 180.0), k)
	corpo.position.y = lerpf(corpo.position.y, y, k)
	if j.has("pescoco"): j.pescoco.rotation = j.pescoco.rotation.lerp(pesc * (PI / 180.0), k)
	for n: String in ["pernad", "trazd"]:
		if j.has(n): j[n].rotation.x = lerpf(j[n].rotation.x, deg_to_rad(perna if n == "pernad" else -perna), k)
	for n: String in ["pernae", "traze"]:
		if j.has(n): j[n].rotation.x = lerpf(j[n].rotation.x, deg_to_rad(-perna if n == "pernae" else perna), k)
	if j.has("asad"):
		var a := sin(fase * (2.4 if tipo == "passaro" else 1.0)) * (0.7 if tipo == "passaro" else 0.15 + vel * 0.08)
		if estado == "aviso": a = sin(fase * 6.0) * 0.8
		j.asad.rotation.z = a + (0.0 if tipo == "passaro" else 0.3)
		j.asae.rotation.z = -a - (0.0 if tipo == "passaro" else 0.3)
