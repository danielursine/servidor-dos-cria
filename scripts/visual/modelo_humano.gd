class_name ModeloHumano
extends Node3D
## Boneco low poly articulado e animado por código.
## Usado pelo jogador, NPCs e clientes; a aparência vem de um dicionário.
## Quem usa faixa (o aprendiz) veste a escultura de recursos/personagem, presa às
## mesmas juntas por um esqueleto; os outros são blocos esculpidos aqui e costurados numa
## malha só, para cada morador custar uma chamada de desenho e não dezesseis.

var j := {}                  ## juntas: nome -> Node3D
var animador := Animador.new()
var material: ShaderMaterial
var mao_d: Node3D            ## onde a arma encaixa: +Y é a ponta
var mao_e: Node3D
var _esq: Skeleton3D
var _pecas: Array = []
var _ossos: Array[Node3D] = []
var _cab := 3

const PAIS := {"quadril": "", "tronco": "quadril", "peito": "tronco", "cabeca": "peito",
	"braco_e": "peito", "ante_e": "braco_e", "mao_e": "ante_e", "dedos_e": "mao_e", "braco_d": "peito", "ante_d": "braco_d", "mao_d": "ante_d", "dedos_d": "mao_d",
	"coxa_e": "quadril", "canela_e": "coxa_e", "pe_e": "canela_e", "coxa_d": "quadril", "canela_d": "coxa_d", "pe_d": "canela_d"}

func montar(ap: Dictionary, contorno := 0.016) -> void:
	for f in get_children(): f.queue_free()
	j.clear()
	_esq = null
	if ap.has("faixa"): _aprendiz(ap)
	else: _blocos(ap, contorno)
	# Medidas tiradas das próprias juntas: o mesmo animador serve a qualquer corpo.
	var m := animador.med
	m.quadril = j.quadril.position.y
	m.anca = j.coxa_d.position.x; m.anca_y = j.coxa_d.position.y; m.anca_z = j.coxa_d.position.z
	m.coxa = -j.canela_d.position.y; m.canela = -j.pe_d.position.y
	m.braco = -j.ante_d.position.y; m.ante = -j.mao_d.position.y; m.mao = 0.11
	m.costas = 0.17; m.cranio = 0.13 if ap.has("faixa") else 0.30
	animador.j = j
	animador.punho_d = mao_d; animador.punho_e = mao_e
	animador.tempo = randf() * 20.0     # cada um respira no seu ritmo
	animar("parado", 0.0, 0.016)

func _punhos() -> void:
	mao_d = _junta("punho_d", j.mao_d, Vector3(-0.03, -0.115, 0))
	mao_e = _junta("punho_e", j.mao_e, Vector3(0.03, -0.115, 0))

func _blocos(ap: Dictionary, contorno: float) -> void:
	animador.med = {"altura": 0.10, "ponta": 0.19, "calcanhar": 0.09}
	material = Malha.material_novo(contorno)
	var pele := Color(ap.get("pele", "#d8a47c"))
	var roupa := Color(ap.get("roupa", "#8a6a4a"))
	var cab := Color(ap.get("cor_cabelo", ap.get("cabelo", "#1a1620")) if ap.get("cor_cabelo", ap.get("cabelo")) is String else "#1a1620")
	var calca := Color("#4a3c34")
	var couro := Color("#5e3d26")
	var quadril := _junta("quadril", self, Vector3(0, 0.82, 0))
	var tronco := _junta("tronco", quadril, Vector3(0, 0.05, 0))
	var peito := _junta("peito", tronco, Vector3(0, 0.22, 0))
	var m := Malha.new()
	m.em(Vector3(0, 0.02, 0)).caixa(Vector3(0.36, 0.2, 0.24), calca)
	_por(m, quadril)
	m = Malha.new()
	m.em(Vector3(0, 0.13, 0), Vector3(180, 0, 0)).caixa(Vector3(0.39, 0.28, 0.25), roupa, 0.9)
	m.em(Vector3(0, 0.03, 0)).caixa(Vector3(0.38, 0.07, 0.27), couro)
	_por(m, tronco)
	m = Malha.new()
	m.em(Vector3(0, 0.13, 0), Vector3(180, 0, 0)).caixa(Vector3(0.46, 0.27, 0.27), roupa, 0.86)
	_por(m, peito)
	var cabeca := _junta("cabeca", peito, Vector3(0, 0.33, 0))
	m = Malha.new()
	m.varia = 0.03
	m.em(Vector3(0, 0, 0)).cilindro(0.07, 0.07, 0.08, 6, pele.darkened(0.12))
	m.em(Vector3(0, 0.22, 0), Vector3(0, 22.5, 0), Vector3(1, 1.08, 1)).bola(0.19, 8, 5, pele)
	m.em(Vector3(0, 0.19, -0.185)).caixa(Vector3(0.045, 0.06, 0.05), pele.darkened(0.08))
	for s: float in [-1.0, 1.0]:
		m.em(Vector3(0.072 * s, 0.235, -0.172)).caixa(Vector3(0.036, 0.055, 0.02), Color("#1c1512"))
	_cabelo(m, int(ap.cabelo) if ap.get("cabelo") is int else 0, cab)
	if ap.get("barba", false):
		m.em(Vector3(0, 0.09, -0.1), Vector3(-15, 0, 0)).caixa(Vector3(0.22, 0.17, 0.15), cab, 1.1)
	if ap.get("chapeu", false):
		m.em(Vector3(0, 0.34, 0)).cilindro(0.34, 0.32, 0.03, 9, roupa.darkened(0.2))
		m.em(Vector3(0, 0.36, 0), Vector3(8, 0, 6)).cilindro(0.19, 0.01, 0.42, 7, roupa)
	_por(m, cabeca)
	for s: float in [-1.0, 1.0]:
		var l := "e" if s < 0 else "d"
		var ombro := _junta("braco_" + l, peito, Vector3(0.27 * s, 0.22, 0))
		m = Malha.new()
		m.em(Vector3(0, -0.13, 0)).caixa(Vector3(0.13, 0.3, 0.14), roupa.darkened(0.06))
		_por(m, ombro)
		var ante := _junta("ante_" + l, ombro, Vector3(0, -0.27, 0))
		m = Malha.new()
		m.em(Vector3(0, -0.11, 0)).caixa(Vector3(0.1, 0.24, 0.11), pele)
		m.em(Vector3(0, -0.2, 0)).caixa(Vector3(0.12, 0.07, 0.13), couro)
		_por(m, ante)
		var mao := _junta("mao_" + l, ante, Vector3(0, -0.225, 0))
		m = Malha.new()
		m.em(Vector3(0, -0.06, 0)).caixa(Vector3(0.10, 0.12, 0.12), pele)
		_por(m, mao)
		var coxa := _junta("coxa_" + l, quadril, Vector3(0.1 * s, -0.04, 0))
		m = Malha.new()
		m.em(Vector3(0, -0.19, 0)).caixa(Vector3(0.155, 0.4, 0.18), calca)
		_por(m, coxa)
		var canela := _junta("canela_" + l, coxa, Vector3(0, -0.38, 0))
		m = Malha.new()
		m.em(Vector3(0, -0.13, 0)).caixa(Vector3(0.13, 0.28, 0.15), calca.darkened(0.1))
		m.em(Vector3(0, -0.24, 0)).caixa(Vector3(0.15, 0.12, 0.17), couro)
		_por(m, canela)
		var pe := _junta("pe_" + l, canela, Vector3(0, -0.30, 0))
		pe.set_meta("lado", s)
		m = Malha.new()
		m.em(Vector3(0, -0.045, -0.05)).caixa(Vector3(0.15, 0.11, 0.28), couro.darkened(0.15))
		_por(m, pe)
	_costurar()
	_punhos()

func _aprendiz(ap: Dictionary) -> void:
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://recursos/personagem/aprendiz_juntas.json"))
	for n: String in PAIS:
		var p: Array = info.juntas[n]
		_junta(n, self if n == "quadril" else j[PAIS[n]], Vector3(p[0], p[1], p[2]))
	animador.med = info.pe.duplicate()
	_punhos()
	material = ShaderMaterial.new()
	material.shader = load("res://recursos/sombreadores/personagem.gdshader")
	material.set_shader_parameter("pintura", load("res://recursos/personagem/aprendiz_pintura.png"))
	material.set_shader_parameter("mascara", load("res://recursos/personagem/aprendiz_mascara.png"))
	material.set_shader_parameter("pele", Color(ap.get("pele", "#d8a47c")))
	material.set_shader_parameter("cabelo", Color(ap.get("cor_cabelo", "#1a1620")))
	material.set_shader_parameter("cor_faixa", Color(ap.faixa))
	material.set_shader_parameter("cor_roupa", Color(ap.get("roupa", "#4b423e")))
	var traco := ShaderMaterial.new()
	traco.shader = load("res://recursos/sombreadores/contorno.gdshader")
	traco.set_shader_parameter("espessura", 0.006)
	traco.set_shader_parameter("por_normal", 1.0)
	material.next_pass = traco
	var cena: Node = load("res://recursos/personagem/aprendiz.glb").instantiate()
	add_child(cena)
	_esq = cena.find_children("*", "Skeleton3D", true, false)[0]
	var estilo: int = int(ap.get("cabelo", 0))
	for mi: MeshInstance3D in cena.find_children("*", "MeshInstance3D", true, false):
		mi.material_override = material
		mi.visible = (mi.name == "corpo") == (estilo == 0)
		mi.extra_cull_margin = 1.0
	if estilo == 2:   # preso atrás
		var m := Malha.new()
		var cor := Color(ap.get("cor_cabelo", "#1a1620"))
		m.em(Vector3(0, 0.2, 0.13), Vector3(30, 0, 0)).bola(0.075, 7, 5, cor, 0.08, 2)
		m.em(Vector3(0, 0.2, 0.17), Vector3(205, 0, 0)).cilindro(0.06, 0.015, 0.3, 6, cor)
		m.no(j.cabeca)
	_ossos = []
	for i in _esq.get_bone_count(): _ossos.append(j[_esq.get_bone_name(i)])
	_cab = _esq.find_bone("cabeca")

func _posar_ossos() -> void:
	if _esq == null: return
	for i in _ossos.size(): _esq.set_bone_pose_rotation(i, _ossos[i].quaternion)
	_esq.set_bone_pose_position(0, j.quadril.position)
	# A câmera de dentro da cabeça esconde a junta; o osso encolhe junto.
	_esq.set_bone_pose_scale(_cab, Vector3.ONE if j.cabeca.visible else Vector3.ONE * 0.01)

func _cabelo(m: Malha, estilo: int, cor: Color) -> void:
	m.em(Vector3(0, 0.19, 0.075), Vector3(12, 0, 0), Vector3(1.0, 0.95, 0.8)).bola(0.185, 7, 4, cor, 0.06, 5)   # nuca
	m.em(Vector3(0, 0.3, 0.025), Vector3(-14, 0, 0), Vector3(1.08, 0.82, 1.1)).bola(0.195, 7, 4, cor, 0.08, 3)
	match estilo:
		0:  # bagunçado
			for q: Array in [[Vector3(0.09, 0.42, -0.06), Vector3(-40, 0, -30)], [Vector3(-0.08, 0.44, -0.03), Vector3(-25, 0, 28)], [Vector3(0, 0.43, 0.08), Vector3(35, 0, 5)], [Vector3(0.13, 0.36, 0.08), Vector3(30, 0, -60)], [Vector3(-0.14, 0.35, 0.06), Vector3(25, 0, 62)]]:
				m.em(q[0], q[1]).cilindro(0.075, 0.0, 0.15, 4, cor)
			m.em(Vector3(0.05, 0.36, -0.17), Vector3(160, 0, 20)).cilindro(0.06, 0.0, 0.13, 4, cor)
			m.em(Vector3(-0.05, 0.37, -0.17), Vector3(160, 0, -15)).cilindro(0.06, 0.0, 0.12, 4, cor)
		1:  # curto
			m.em(Vector3(0, 0.4, -0.05), Vector3(-10, 0, 0)).caixa(Vector3(0.26, 0.09, 0.24), cor, 0.8)
		2:  # preso atrás
			m.em(Vector3(0, 0.3, 0.2), Vector3(30, 0, 0)).bola(0.09, 6, 4, cor)
			m.em(Vector3(0, 0.27, 0.24), Vector3(200, 0, 0)).cilindro(0.06, 0.02, 0.28, 5, cor)

## Junta as peças numa malha com esqueleto. Cada vértice segue um osso só e fica no espaço dele.
func _costurar() -> void:
	_esq = Skeleton3D.new()
	add_child(_esq)
	_ossos = []
	var pele := Skin.new()
	for n: String in PAIS:
		if not j.has(n): continue
		var i := _esq.add_bone(n)
		if PAIS[n] != "": _esq.set_bone_parent(i, _esq.find_bone(PAIS[n]))
		_esq.set_bone_rest(i, Transform3D(Basis.IDENTITY, j[n].position))
		_esq.reset_bone_pose(i)
		_ossos.append(j[n])
		pele.add_bind(i, Transform3D.IDENTITY)
	_cab = _esq.find_bone("cabeca")
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	var v := PackedVector3Array(); var nn := PackedVector3Array(); var c := PackedColorArray(); var uv := PackedVector2Array()
	var t := PackedFloat32Array(); var os := PackedInt32Array(); var ps := PackedFloat32Array()
	for q: Array in _pecas:
		var a: Array = q[0].pronta().surface_get_arrays(0)
		var av: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var an: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		v.append_array(av); nn.append_array(an); c.append_array(a[Mesh.ARRAY_COLOR]); uv.append_array(a[Mesh.ARRAY_TEX_UV])
		var o := _ossos.find(q[1])
		for i in av.size():
			var d := (av[i] + an[i] * 2.0).normalized()     # para onde o traço de contorno cresce
			t.append_array([d.x, d.y, d.z, 1.0])
			os.append_array([o, 0, 0, 0])
			ps.append_array([1.0, 0.0, 0.0, 0.0])
	_pecas.clear()
	arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_NORMAL] = nn; arr[Mesh.ARRAY_COLOR] = c; arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_TANGENT] = t; arr[Mesh.ARRAY_BONES] = os; arr[Mesh.ARRAY_WEIGHTS] = ps
	var malha := ArrayMesh.new()
	malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi := MeshInstance3D.new()
	mi.mesh = malha
	mi.skin = pele
	mi.material_override = material
	mi.custom_aabb = AABB(Vector3(-1.2, -0.3, -1.2), Vector3(2.4, 2.8, 2.4))
	_esq.add_child(mi)
	mi.skeleton = NodePath("..")
	if material.next_pass: material.next_pass.set_shader_parameter("por_tangente", 1.0)

func _junta(nome: String, pai: Node3D, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.name = nome
	n.position = pos
	pai.add_child(n)
	j[nome] = n
	return n

func _por(m: Malha, pai: Node3D) -> void:
	_pecas.append([m, pai])

## estado: parado, andar, golpe, rolar, ar, voar... (ver Animador._calcular)
func animar(estado: String, vel: float, delta: float, prog := 0.0, anim := "") -> void:
	animador.passar(estado, vel, delta, prog, anim)
	_posar_ossos()
