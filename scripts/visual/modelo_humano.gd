class_name ModeloHumano
extends Node3D
## Boneco low poly articulado e animado por código (sem esqueleto nem arquivos).
## Usado pelo jogador, NPCs e clientes; a aparência vem de um dicionário.
## Quem usa faixa (o aprendiz) veste a escultura de recursos/personagem, presa às
## mesmas juntas por um esqueleto; os outros são blocos esculpidos aqui.

var j := {}                  ## juntas: nome -> Node3D
var fase := 0.0
var _alvo := {}
var material: ShaderMaterial
var mao_d: Node3D
var mao_e: Node3D
var _esq: Skeleton3D
var _quadril := 0.82         ## altura do quadril em pé; as poses foram escritas para 0.82

const OSSOS := ["quadril", "tronco", "cabeca", "braco_e", "ante_e", "braco_d", "ante_d", "coxa_e", "canela_e", "coxa_d", "canela_d"]

func montar(ap: Dictionary, contorno := 0.016) -> void:
	for f in get_children(): f.queue_free()
	j.clear()
	_esq = null
	_quadril = 0.82
	if ap.has("faixa"):
		_aprendiz(ap)
		return
	material = Malha.material_novo(contorno)
	var pele := Color(ap.get("pele", "#d8a47c"))
	var roupa := Color(ap.get("roupa", "#8a6a4a"))
	var cab := Color(ap.get("cor_cabelo", ap.get("cabelo", "#1a1620")) if ap.get("cor_cabelo", ap.get("cabelo")) is String else "#1a1620")
	var calca := Color("#4a3c34")
	var couro := Color("#5e3d26")
	var quadril := _junta("quadril", self, Vector3(0, 0.82, 0))
	var tronco := _junta("tronco", quadril, Vector3(0, 0.05, 0))
	var m := Malha.new()
	m.em(Vector3(0, 0.02, 0)).caixa(Vector3(0.36, 0.2, 0.24), calca)
	_por(m, quadril)
	m = Malha.new()
	m.em(Vector3(0, 0.26, 0), Vector3(180, 0, 0)).caixa(Vector3(0.46, 0.5, 0.27), roupa, 0.76)
	m.em(Vector3(0, 0.06, 0)).caixa(Vector3(0.38, 0.07, 0.28), couro)
	_por(m, tronco)
	var cabeca := _junta("cabeca", tronco, Vector3(0, 0.55, 0))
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
		var ombro := _junta("braco_" + l, tronco, Vector3(0.27 * s, 0.45, 0))
		m = Malha.new()
		m.em(Vector3(0, -0.13, 0)).caixa(Vector3(0.13, 0.3, 0.14), roupa.darkened(0.06))
		_por(m, ombro)
		var ante := _junta("ante_" + l, ombro, Vector3(0, -0.27, 0))
		m = Malha.new()
		m.em(Vector3(0, -0.11, 0)).caixa(Vector3(0.1, 0.24, 0.11), pele)
		m.em(Vector3(0, -0.2, 0)).caixa(Vector3(0.12, 0.07, 0.13), couro)
		m.em(Vector3(0, -0.285, 0)).caixa(Vector3(0.11, 0.11, 0.12), pele)
		_por(m, ante)
		var mao := _junta("mao_" + l, ante, Vector3(0, -0.28, 0))
		if l == "d": mao_d = mao
		else: mao_e = mao
		var coxa := _junta("coxa_" + l, quadril, Vector3(0.1 * s, -0.04, 0))
		m = Malha.new()
		m.em(Vector3(0, -0.19, 0)).caixa(Vector3(0.155, 0.4, 0.18), calca)
		_por(m, coxa)
		var canela := _junta("canela_" + l, coxa, Vector3(0, -0.38, 0))
		m = Malha.new()
		m.em(Vector3(0, -0.15, 0)).caixa(Vector3(0.13, 0.3, 0.15), calca.darkened(0.1))
		m.em(Vector3(0, -0.3, 0)).caixa(Vector3(0.15, 0.14, 0.17), couro)
		m.em(Vector3(0, -0.355, -0.05)).caixa(Vector3(0.15, 0.09, 0.27), couro.darkened(0.15))
		_por(m, canela)
		var pe := _junta("pe_" + l, canela, Vector3(0, -0.32, 0.05))
		pe.set_meta("lado", s)

func _aprendiz(ap: Dictionary) -> void:
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://recursos/personagem/aprendiz_juntas.json"))
	for n: String in OSSOS:
		var pai: Node3D = self
		if n in ["tronco", "coxa_e", "coxa_d"]: pai = j.quadril
		elif n in ["cabeca", "braco_e", "braco_d"]: pai = j.tronco
		elif n.begins_with("ante"): pai = j["braco_" + n.right(1)]
		elif n.begins_with("canela"): pai = j["coxa_" + n.right(1)]
		var p: Array = info.juntas[n]
		_junta(n, pai, Vector3(p[0], p[1], p[2]))
	_quadril = float(info.juntas.quadril[1])
	mao_d = _junta("mao_d", j.ante_d, Vector3(0, -float(info.mao), 0))
	mao_e = _junta("mao_e", j.ante_e, Vector3(0, -float(info.mao), 0))
	for s: float in [-1.0, 1.0]:
		var l := "e" if s < 0 else "d"
		_junta("pe_" + l, j["canela_" + l], Vector3(float(info.pe[0]) * s, info.pe[1], info.pe[2])).set_meta("lado", s)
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
	_posar_ossos()

func _posar_ossos() -> void:
	if _esq == null: return
	for n: String in OSSOS:
		var b := _esq.find_bone(n)
		_esq.set_bone_pose_rotation(b, j[n].quaternion)
	_esq.set_bone_pose_position(0, j.quadril.position)
	# A câmera de dentro da cabeça esconde a junta; o osso encolhe junto.
	_esq.set_bone_pose_scale(2, Vector3.ONE if j.cabeca.visible else Vector3.ONE * 0.01)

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

func _junta(nome: String, pai: Node3D, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.name = nome
	n.position = pos
	pai.add_child(n)
	j[nome] = n
	return n

func _por(m: Malha, pai: Node3D) -> void:
	var mi := m.no(pai)
	mi.material_override = material

func _p(nome: String, x: float, y := 0.0, z := 0.0) -> void:
	_alvo[nome] = Vector3(x, y, z)

func _aplicar(rapidez: float, delta: float) -> void:
	var k := 1.0 - exp(-rapidez * delta)
	for n: String in j:
		if n.begins_with("mao") or n.begins_with("pe_"): continue
		var a: Vector3 = _alvo.get(n, Vector3.ZERO)
		j[n].rotation = j[n].rotation.lerp(a * (PI / 180.0), k)

## Rotação positiva em X leva o membro para trás; negativa, para a frente.
func animar(estado: String, vel: float, delta: float, prog := 0.0, anim := "", duas_maos := false) -> void:
	_alvo.clear()
	fase += delta * (3.0 + vel * 1.9)
	var quad_y := 0.82
	var s := sin(fase)
	var rap := 14.0
	match estado:
		"andar":
			var a := clampf(vel * 9.0, 0.0, 48.0)
			_p("coxa_d", -s * a); _p("coxa_e", s * a)
			_p("canela_d", maxf(0.0, cos(fase)) * a * 1.1 + 4); _p("canela_e", maxf(0.0, -cos(fase)) * a * 1.1 + 4)
			_p("braco_e", -s * a * 0.8, 0, -8); _p("ante_e", -12 - vel * 6)
			_p("braco_d", s * a * (0.35 if duas_maos else 0.7), 0, 8); _p("ante_d", -14 - vel * 6)
			_p("tronco", -vel * 1.8, s * 5.0); _p("cabeca", vel * 1.2, -s * 3.0)
			quad_y += absf(cos(fase)) * 0.03 * minf(vel * 0.3, 1.0)
		"parado":
			var r := sin(fase * 0.55)
			_p("braco_e", 2 + r * 2, 0, -9); _p("braco_d", 2 - r * 2, 0, 9)
			_p("ante_e", -12); _p("ante_d", -16)
			_p("tronco", -1 + r * 1.2); _p("cabeca", r * 1.5, sin(fase * 0.13) * 8)
			_p("coxa_e", 0, 0, -3); _p("coxa_d", 0, 0, 3)
		"ar":
			_p("coxa_d", -45); _p("coxa_e", 12); _p("canela_d", 60); _p("canela_e", 35)
			_p("braco_e", -30, 0, -70); _p("braco_d", -30, 0, 70); _p("tronco", -8)
		"voar":
			_p("coxa_d", 22 + s * 4); _p("coxa_e", 12 - s * 4); _p("canela_d", 18); _p("canela_e", 26)
			_p("braco_e", 20, 0, -82 + s * 5); _p("braco_d", 20, 0, 82 - s * 5); _p("tronco", -28); _p("cabeca", 22)
		"rolar":
			rap = 40.0
			_p("coxa_d", -115); _p("coxa_e", -105); _p("canela_d", 120); _p("canela_e", 120)
			_p("tronco", -55); _p("cabeca", -35); _p("braco_d", -70); _p("braco_e", -70); _p("ante_d", -90); _p("ante_e", -90)
			quad_y = 0.5
		"aparar":
			rap = 30.0
			_p("braco_d", -75, 45); _p("ante_d", -75); _p("braco_e", -70, -40); _p("ante_e", -80)
			_p("coxa_d", -25); _p("canela_d", 30); _p("coxa_e", 18); _p("canela_e", 14); _p("tronco", -8)
			quad_y = 0.76
		"dano":
			rap = 26.0
			_p("tronco", 28); _p("cabeca", 18); _p("braco_d", 30, 0, 40); _p("braco_e", 30, 0, -40); _p("coxa_e", -20); _p("canela_e", 30)
		"caido":
			rap = 7.0
			_p("quadril", 86); _p("braco_d", 0, 0, 60); _p("braco_e", 0, 0, -50); _p("coxa_d", -10)
			quad_y = 0.16
		"dormir":
			_p("quadril", 88); quad_y = 0.4
		"coletar":
			rap = 24.0
			var g := sin(clampf(prog, 0, 1) * PI)
			var sobe := 1.0 if prog < 0.45 else 0.0
			_p("braco_d", -40 - 110 * sobe, -15); _p("ante_d", -30 - 40 * sobe); _p("braco_e", -40 - 100 * sobe, 20); _p("ante_e", -45)
			_p("tronco", -12 - 22 * (1.0 - sobe) * g, 12 * sobe); _p("coxa_d", -14); _p("canela_d", 20); _p("coxa_e", 14)
		"pegar":
			_p("tronco", -60); _p("coxa_d", -70); _p("canela_d", 95); _p("coxa_e", -20); _p("canela_e", 85); _p("braco_d", -50); quad_y = 0.55
		"relogio":
			rap = 11.0
			_p("braco_e", -72, -30); _p("ante_e", -62, 0, 0); _p("cabeca", -18, 14); _p("braco_d", 2, 0, 9); _p("ante_d", -14)
		"lancar":
			rap = 26.0
			_p("braco_d", -95); _p("ante_d", -10); _p("braco_e", 20, 0, -30); _p("tronco", -6, -22); _p("coxa_d", -22); _p("canela_d", 26); _p("coxa_e", 16)
		"sentado":
			_p("coxa_d", -88); _p("coxa_e", -88); _p("canela_d", 86); _p("canela_e", 86); _p("braco_d", -30); _p("braco_e", -30); _p("ante_d", -40); _p("ante_e", -40); quad_y = 0.5
		"golpe":
			rap = 34.0
			_golpe(anim, prog)
	_aplicar(rap, delta)
	var q: Node3D = j.quadril
	q.position.y = lerpf(q.position.y, quad_y * _quadril / 0.82, 1.0 - exp(-16.0 * delta))
	_posar_ossos()

func _golpe(anim: String, p: float) -> void:
	# p < 0.38 prepara, 0.38-0.62 golpeia, depois recolhe.
	var prep := p < 0.36
	_p("coxa_d", -28); _p("canela_d", 32); _p("coxa_e", 22); _p("canela_e", 14)
	match anim:
		"corte_d":
			_p("tronco", -8, 48 if prep else -52); _p("braco_d", -70, 0, 75 if prep else -35); _p("ante_d", -35 if prep else -8); _p("braco_e", 15, 0, -35)
		"corte_e":
			_p("tronco", -8, -50 if prep else 46); _p("braco_d", -80, 0, -55 if prep else 70); _p("ante_d", -55 if prep else -8); _p("braco_e", 15, 0, -35)
		"estocada":
			_p("tronco", -14, 40 if prep else -30); _p("braco_d", 35 if prep else -92, 0, 12); _p("ante_d", -100 if prep else -4); _p("braco_e", -30, 0, -20)
		"vertical":
			_p("tronco", 16 if prep else -36); _p("braco_d", -190 if prep else -45, 0, 8); _p("ante_d", -40 if prep else -5); _p("braco_e", -185 if prep else -50, 0, -8); _p("ante_e", -45 if prep else -20)
		"giro":
			_p("tronco", -10, lerpf(70, -200, clampf((p - 0.25) * 2.2, 0, 1))); _p("braco_d", -85, 0, 70); _p("ante_d", -5); _p("braco_e", 0, 0, -60)
		"disparo":
			_p("tronco", 0, -60); _p("cabeca", 0, 55); _p("braco_e", -90, 0, -72); _p("ante_e", 0); _p("braco_d", -90, 0, -30 if p < 0.55 else 30); _p("ante_d", -120)
