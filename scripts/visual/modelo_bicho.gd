class_name ModeloBicho
extends Node3D
## Bichos low poly animados por código. `montar` escolhe pelo campo "modelo" de mobs.json.

var material: ShaderMaterial
var j := {}
var fase := 0.0
var tipo := ""
var _pecas: Array = []       ## [Malha, junta] à espera da costura
var _esq: Skeleton3D
static var _prontas := {}    ## espécie -> malha costurada, igual para todos os da mesma espécie

func montar(def: Dictionary) -> void:
	tipo = def.modelo
	material = Malha.material_novo(0.02, {"aceso": 0.8})
	var c: Array = def.cores.map(func(x: String) -> Color: return Color(x))
	call("_" + tipo, c)
	_costurar(tipo + str(def.cores))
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
		var v := PackedVector3Array(); var n := PackedVector3Array(); var c := PackedColorArray(); var uv := PackedVector2Array()
		var o := PackedInt32Array(); var w := PackedFloat32Array()
		for p: Array in _pecas:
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
		_prontas[chave] = am
	_pecas.clear()
	var mi := MeshInstance3D.new()
	mi.mesh = _prontas[chave]
	mi.skin = pele
	mi.material_override = material
	mi.custom_aabb = AABB(Vector3(-1.4, -0.6, -1.8), Vector3(2.8, 3.0, 3.6))
	_esq.add_child(mi)
	mi.skeleton = NodePath("..")
	_posar()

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
	var corpo := _junta("corpo", self, Vector3(0, 0.6, 0))
	var m := Malha.new()
	m.em(Vector3(0, 0.02, 0.1), Vector3.ZERO, Vector3(0.75, 0.8, 1.35)).bola(0.46, 7, 6, c[0], 0.05, 2)
	for i in 6:
		m.em(Vector3(0, 0.32 - absf(i - 2) * 0.03, -0.35 + i * 0.16), Vector3(25, 0, 0)).cilindro(0.06, 0.0, 0.2, 4, c[1])
	m.em(Vector3(0, 0.1, 0.72), Vector3(60, 0, 0)).cilindro(0.025, 0.01, 0.2, 4, c[1])
	_por(m, corpo)
	var cab := _junta("pescoco", corpo, Vector3(0, 0.02, -0.52))
	m = Malha.new()
	m.em(Vector3(0, 0, -0.05), Vector3.ZERO, Vector3(0.85, 0.9, 1)).bola(0.3, 7, 5, c[0].darkened(0.08))
	m.em(Vector3(0, -0.06, -0.22), Vector3(-90, 0, 0)).cilindro(0.17, 0.12, 0.26, 6, c[1])
	m.em(Vector3(0, -0.06, -0.49)).caixa(Vector3(0.18, 0.14, 0.03), Color("#c08a7a"))
	for s: float in [-1.0, 1.0]:
		m.em(Vector3(0.13 * s, -0.1, -0.38), Vector3(-30, 0, -22 * s)).cilindro(0.035, 0.0, 0.24, 4, c[2])
		m.em(Vector3(0.17 * s, 0.2, 0.02), Vector3(-15, 0, -25 * s)).cilindro(0.08, 0.0, 0.18, 4, c[1])
		m.em(Vector3(0.17 * s, 0.07, -0.26)).caixa(Vector3(0.03, 0.05, 0.05), Color("#1c1512"))
	_por(m, cab)
	for q: Array in [["pernae", -1, -0.3], ["pernad", 1, -0.3], ["traze", -1, 0.4], ["trazd", 1, 0.4]]:
		var p := _junta(q[0], corpo, Vector3(0.2 * q[1], -0.2, q[2]))
		m = Malha.new()
		m.em(Vector3(0, -0.4, 0)).cilindro(0.06, 0.1, 0.4, 5, c[1])
		_por(m, p)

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
	var rot := Vector3.ZERO
	var y := 0.95 if tipo == "dodo" else 0.6 if tipo == "javali" else 0.0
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
