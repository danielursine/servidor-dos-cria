class_name ModeloHumano
extends Node3D
## Boneco low poly articulado e animado por código.
## Usado pelo jogador, NPCs e clientes; a aparência vem de um dicionário.
## Quem usa faixa (o aprendiz) veste a escultura de recursos/personagem, com esqueleto
## próprio e clipes do Quaternius; os outros têm o mesmo esqueleto e clipes, vestidos por Corpo numa malha só.

var j := {}                  ## juntas: nome -> Node3D
var animador := Animador.new()
var material: ShaderMaterial
var mao_d: Node3D            ## onde a arma encaixa: +Y é a ponta
var mao_e: Node3D
var refs := {}               ## pontos do corpo do ferreiro: nó da bandana, cinto atrás e do lado
var _esq: Skeleton3D
var _ossos: Array[Node3D] = []
var _cab := 3
var martelo_cinto: MeshInstance3D   ## o martelo da cintura faz parte do aprendiz; some quando está na mão
var _qual := PackedInt32Array()
var _dedos: Array = []
var _mao_ant := Vector3.INF
var _velho := {}
var pele_do_corpo: Skin       ## a pele do aprendiz: armadura e botas usam a mesma
var falando := false         ## mexe a boca
var _palpebra := -1
var _boca := -1
var _pisca := 0.0
var _sob: Array = []
var _cara := Vector2.ZERO
var animo := ""              ## raiva, medo, triste, alegre: muda a sobrancelha e a boca

const PAIS := {"quadril": "", "tronco": "quadril", "peito": "tronco", "cabeca": "peito",
	"braco_e": "peito", "ante_e": "braco_e", "mao_e": "ante_e", "dedos_e": "mao_e", "braco_d": "peito", "ante_d": "braco_d", "mao_d": "ante_d", "dedos_d": "mao_d",
	"coxa_e": "quadril", "canela_e": "coxa_e", "pe_e": "canela_e", "coxa_d": "quadril", "canela_d": "coxa_d", "pe_d": "canela_d"}

const PERTO := 7.0           ## além disso, a pessoa troca para a versão simples
const SOMBRA := 18.0         ## sombra de gente só até aqui
const SOME := 52.0           ## ponto de três pixels no fim da rua: não vale o osso
var _obras: Array = []        ## [tarefa, Corpo, malhas que vão receber o resultado]

## aos_poucos: esculpe em segundo plano e aparece quando fica pronta (alguns quadros).
func montar(ap: Dictionary, contorno := 0.006, aos_poucos := false) -> void:
	for f in get_children(): f.queue_free()
	j.clear()
	_velho = {}; _qual = PackedInt32Array(); _mao_ant = Vector3.INF
	_esq = null
	if ap.has("faixa"): _aprendiz(ap)
	else: _morador(ap, contorno, aos_poucos)
	# Medidas tiradas das próprias juntas: o mesmo animador serve a qualquer corpo.
	var m := animador.med
	m.quadril = j.quadril.position.y
	m.anca = j.coxa_d.position.x; m.anca_y = j.coxa_d.position.y; m.anca_z = j.coxa_d.position.z
	m.coxa = -j.canela_d.position.y; m.canela = -j.pe_d.position.y
	m.braco = -j.ante_d.position.y; m.ante = -j.mao_d.position.y; m.mao = 0.11
	if not m.has("costas"): m.costas = 0.17; m.cranio = 0.24
	animador.j = j if _velho.is_empty() else _velho
	animador.punho_d = animador.j.punho_d; animador.punho_e = animador.j.punho_e
	animador.tempo = randf() * 20.0     # cada um respira no seu ritmo
	animar("parado", 0.0, 0.016)

## Junta por junta do esqueleto do aprendiz, na escala da pessoa, com os clipes ligados.
func _esqueleto_de_clipes(info: Dictionary, pos: Dictionary, e: float) -> void:
	for n: String in info.juntas:
		if n.right(3).left(1).is_valid_int(): continue      # dedos ficam só no esqueleto
		_junta(n, self if info.pai[n] == "" else j[info.pai[n]], pos[n])
	# Corpo invisível para as poses que ainda não têm clipe: as mesmas medidas, sem clavícula nem pescoço.
	var velho := {}
	var par := {"cabeca": pos.pescoco + pos.cabeca, "dedos_e": Vector3(0, -0.135, 0) * e, "dedos_d": Vector3(0, -0.135, 0) * e,
		"braco_e": pos.ombro_e + pos.braco_e, "braco_d": pos.ombro_d + pos.braco_d}
	for n: String in PAIS:
		var no := Node3D.new()
		no.position = par.get(n, pos.get(n, Vector3.ZERO))
		(self if n == "quadril" else velho[PAIS[n]]).add_child(no)
		velho[n] = no
	var clipes := AnimadorClipes.new()
	animador = clipes
	clipes.escala = e if e != 1.0 else 1.0
	for k: String in info.pe: clipes.med[k] = float(info.pe[k]) * e
	clipes.med.merge({"costas": 0.17 * e, "cranio": 0.24 * e})
	mao_d = _junta("punho_d", j.mao_d, _v(info.pegada.centro_d) * e)
	mao_e = _junta("punho_e", j.mao_e, _v(info.pegada.centro_e) * e)
	mao_d.basis = AnimadorClipes.PEGADA; mao_e.basis = AnimadorClipes.PEGADA
	clipes.punho_vis = mao_d
	clipes.ligar(load("res://recursos/personagem/movimentos.res"), j)
	for l: String in ["d", "e"]:
		var no := Node3D.new()
		no.position = Vector3(-0.03 if l == "d" else 0.03, -0.115, 0) * e
		velho["mao_" + l].add_child(no)
		velho["punho_" + l] = no
	_velho = velho

## Liga cada osso à sua junta; os dedos, à pose de punho e de cabo.
func _ligar_ossos(info: Dictionary) -> void:
	_ossos = []; _qual = PackedInt32Array(); _dedos = []
	for i in _esq.get_bone_count():
		var n := _esq.get_bone_name(i)
		if j.has(n): _ossos.append(j[n]); _qual.append(i)
		elif info.pegada.punho.has(n):
			var a: Array = info.pegada.punho[n]; var b: Array = info.pegada.cabo[n]
			_dedos.append([i, 0 if n.ends_with("_d") else 1, Quaternion(a[0], a[1], a[2], a[3]), Quaternion(b[0], b[1], b[2], b[3])])
	_cab = _esq.find_bone("cabeca")

static var _mat_longe: ShaderMaterial
static func _tinta(contorno: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://recursos/sombreadores/gente.gdshader")
	m.set_shader_parameter("camadas_pintadas", load(Malha.CAMADAS))
	m.set_shader_parameter("roupas", load("res://recursos/texturas/roupas.png"))
	m.set_shader_parameter("pintura", load("res://recursos/personagem/aprendiz_pintura.png"))
	if contorno > 0.0:
		var o := ShaderMaterial.new()
		o.shader = load("res://recursos/sombreadores/contorno.gdshader")
		o.set_shader_parameter("espessura", contorno)
		o.set_shader_parameter("por_tangente", 1.0)
		m.next_pass = o
	return m

## Morador ou freguês: esqueleto, mãos, botas e movimentos do aprendiz; roupa, rosto e cabelo de Corpo.
func _morador(ap: Dictionary, contorno: float, aos_poucos: bool) -> void:
	var c := Corpo.new(ap)
	var e := c.esc
	var info := Corpo.INFO
	var pos := c.juntas()
	_esqueleto_de_clipes(info, pos, e)
	animador.curvado = 13.0 if c.velho else 0.0
	material = _tinta(contorno)
	_esq = Skeleton3D.new()
	add_child(_esq)
	var pele := Skin.new()
	var ix := {}; var rep := {}
	var pais: Dictionary = info.pai.duplicate()
	pais.punho_d = "mao_d"; pais.punho_e = "mao_e"
	for n: String in ["palpebra", "boca", "sob_e", "sob_d"]: pais[n] = "cabeca"
	pos.punho_d = mao_d.position; pos.punho_e = mao_e.position
	for n: String in pais:
		var i := _esq.add_bone(n)
		rep[n] = pos[n] + (rep[pais[n]] if pais[n] != "" else Vector3.ZERO)
		if pais[n] != "": _esq.set_bone_parent(i, ix[pais[n]])
		ix[n] = i
		var b: Basis = AnimadorClipes.PEGADA if n.begins_with("punho") else Basis.IDENTITY
		_esq.set_bone_rest(i, Transform3D(b, pos[n]))
		_esq.reset_bone_pose(i)
		pele.add_bind(i, Transform3D(b, rep[n]).affine_inverse())
	_ligar_ossos(info)
	_palpebra = ix.palpebra; _boca = ix.boca; _sob = [ix.sob_e, ix.sob_d]
	_pisca = randf() * 4.0
	# Perto: tudo, com traço. Longe: um terço dos triângulos, sem traço. A sombra é sempre a simples.
	if _mat_longe == null: _mat_longe = _tinta(0.0)
	var corpos: Array[MeshInstance3D] = []
	for q: int in 3:
		var mi := MeshInstance3D.new()
		mi.skin = pele
		mi.material_override = material if q == 0 else _mat_longe
		mi.custom_aabb = AABB(Vector3(-1.2, -0.3, -1.2), Vector3(2.4, 2.8, 2.4))
		mi.cast_shadow = [GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY][q]
		if q == 1: mi.visibility_range_begin = PERTO
		mi.visibility_range_end = [PERTO, SOME, SOMBRA][q]
		_esq.add_child(mi)
		mi.skeleton = NodePath("..")
		corpos.append(mi)
	var simples := Corpo.new(ap)
	simples.longe = true
	for o: Array in [[c, [corpos[0]]], [simples, [corpos[1], corpos[2]]]]:
		if aos_poucos:
			var arr := []
			_obras.append([WorkerThreadPool.add_task(func() -> void: arr.append(o[0].esculpir(ix, rep))), arr, o[1]])
		else: _vestir(o[0].esculpir(ix, rep), o[1])

static func _vestir(arr: Array, onde: Array) -> void:
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	for mi: MeshInstance3D in onde: mi.mesh = m

## Recolhe o que o segundo plano terminou. No máximo uma malha por quadro.
func _recolher() -> void:
	for o: Array in _obras:
		if not WorkerThreadPool.is_task_completed(o[0]): continue
		WorkerThreadPool.wait_for_task_completion(o[0])
		_vestir(o[1][0], o[2])
		_obras.erase(o)
		return

func _exit_tree() -> void:
	for o: Array in _obras: WorkerThreadPool.wait_for_task_completion(o[0])
	_obras.clear()

func _process(_d: float) -> void:
	if _obras.is_empty(): set_process(false)
	else: _recolher()

## O jogador: o aprendiz de regata e bermuda, animado pelos clipes do Quaternius (AnimadorClipes).
func _aprendiz(ap: Dictionary) -> void:
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://recursos/personagem/aprendiz_juntas.json"))
	var pos := {}
	for n: String in info.juntas: pos[n] = Vector3(info.juntas[n][0], info.juntas[n][1], info.juntas[n][2])
	_esqueleto_de_clipes(info, pos, 1.0)
	refs = {"cinto_atras": Vector3(0.0, 0.075, 0.150), "cinto_lado": Vector3(0.16, 0.05, 0.0)}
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
		if mi.name == "corpo_curto": pele_do_corpo = mi.skin
		if mi.name == "martelo_cinto": martelo_cinto = mi
		else: mi.visible = (mi.name == "corpo") == (estilo == 0)
		mi.extra_cull_margin = 1.0
		if str(mi.name).begins_with("corpo"):      # a sombra sai da malha simplificada que o importador já fez
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var so := MeshInstance3D.new(); so.name = "sombra"
			so.mesh = mi.mesh; so.skin = mi.skin; so.material_override = _tinta(0.0); so.lod_bias = 0.02; so.extra_cull_margin = 1.0
			so.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
			mi.add_child(so); so.skeleton = NodePath("../..")
	if estilo == 2:   # preso atrás
		var m := Malha.new()
		var cor := Color(ap.get("cor_cabelo", "#1a1620"))
		m.em(Vector3(0, 0.2, 0.13), Vector3(30, 0, 0)).bola(0.075, 7, 5, cor, 0.08, 2)
		m.em(Vector3(0, 0.2, 0.17), Vector3(205, 0, 0)).cilindro(0.06, 0.015, 0.3, 6, cor)
		m.no(j.cabeca)
	_ligar_ossos(info)

static func _v(a: Array) -> Vector3: return Vector3(a[0], a[1], a[2])

## O corpo recolhe embaixo das peças ("elmo", "peito", "manto", "pes"); sem elas, volta inteiro.
func vestido(partes: Array) -> void:
	if _esq == null: return
	for mi: Node in _esq.get_children():
		if not (mi is MeshInstance3D and str(mi.name).begins_with("corpo")): continue
		if not mi.has_meta("solta"): mi.set_meta("solta", mi.mesh)
		mi.mesh = Equipo.corpo_vestido(mi.get_meta("solta"), mi.name, partes) if not partes.is_empty() else mi.get_meta("solta")
		if mi.has_node("sombra"): mi.get_node("sombra").mesh = mi.mesh

func _posar_ossos() -> void:
	if _esq == null: return
	for i in _ossos.size(): _esq.set_bone_pose_rotation(_qual[i], _ossos[i].quaternion)
	_fechar_dedos()
	_esq.set_bone_pose_position(0, j.quadril.position)
	# A câmera de dentro da cabeça esconde a junta; o osso encolhe junto.
	_esq.set_bone_pose_scale(_cab, Vector3.ONE if j.cabeca.visible else Vector3.ONE * 0.01)

## Dedos: abertos, punho fechado ou em volta do cabo. Só mexe quando muda.
func _fechar_dedos() -> void:
	var a := animador as AnimadorClipes
	var quer := Vector3(a.pega[0], a.pega[1], 1.0 if a.empunha != "" else 0.0)
	if quer.distance_squared_to(_mao_ant) < 0.0001: return
	_mao_ant = quer
	for d: Array in _dedos:
		var cabo: bool = d[1] == 0 and a.empunha != ""
		_esq.set_bone_pose_rotation(d[0], Quaternion.IDENTITY.slerp(d[3] if cabo else d[2], a.pega[d[1]]))

## Pisca de vez em quando e abre a boca enquanto fala.
func _viver(delta: float) -> void:
	if _palpebra < 0: return
	_pisca -= delta
	if _pisca < -0.13: _pisca = randf_range(1.8, 5.0)
	_esq.set_bone_pose_scale(_palpebra, Vector3(1, 1.0 if _pisca < 0.0 else 0.04, 1))
	var a := absf(sin(animador.tempo * 9.0) * sin(animador.tempo * 5.3 + 1.0)) if falando else 0.0
	if animo == "medo": a = maxf(a, 0.85)
	_esq.set_bone_pose_scale(_boca, Vector3(1.0 if a > 0.05 else 0.01, maxf(a * 1.25, 0.01), 1))
	# Raiva junta e desce as sobrancelhas; medo e tristeza erguem o meio.
	var g: Array = {"raiva": [20.0, -0.006], "medo": [-18.0, 0.010], "triste": [-14.0, 0.002], "alegre": [-4.0, 0.006]}.get(animo, [0.0, 0.0])
	_cara = _cara.lerp(Vector2(g[0], g[1]), 1.0 - exp(-12.0 * delta))
	for k in 2:
		_esq.set_bone_pose_rotation(_sob[k], Quaternion(Vector3.BACK, deg_to_rad(_cara.x * (-1.0 if k == 0 else 1.0))))
		_esq.set_bone_pose_position(_sob[k], _esq.get_bone_rest(_sob[k]).origin + Vector3(0, _cara.y, 0))

func _junta(nome: String, pai: Node3D, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.name = nome
	n.position = pos
	pai.add_child(n)
	j[nome] = n
	return n

## estado: parado, andar, golpe, rolar, ar, voar... (ver Animador._calcular)
func animar(estado: String, vel: float, delta: float, prog := 0.0, anim := "") -> void:
	animador.passar(estado, vel, delta, prog, anim)
	_posar_ossos()
	_viver(delta)
