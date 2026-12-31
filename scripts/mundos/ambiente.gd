class_name Ambiente
extends Node3D
## Céu, sol, neblina, lampiões, partículas e cor do bioma.
##
## Construções registram o que acende (acender) e o que solta fumaça (fumegar). Daqui saem:
##  - no máximo LUZES[q] lâmpadas de verdade, sempre nas fontes mais perto do jogador, sem sombra;
##  - uma auréola pintada para cada fonte, todas numa chamada de desenho;
##  - toda a fumaça e a poeira numa chamada, o ar em outra, os pássaros em outra.

const LUZES := [2, 4, 6]      ## por qualidade: leve, média, alta

static var na_forja := false    ## a bigorna de perto fica no escuro da oficina, só com a luz do fogo
static var na_sala := false     ## dentro de casa: sem sol, luz de lareira e vela
static var campo := 0.0          ## 0 fora; 1 no meio do campo de cogumelos: o céu puxa para o roxo a qualquer hora
static var na_caverna := 0.0     ## 0 fora; 1 no breu; 2 no breu com luz na mão
var def := {}
var ligado := true             ## só o mundo de agora manda em sol, céu, névoa e cor global
var _we: WorldEnvironment
var _domo: MeshInstance3D
var sol: DirectionalLight3D
var amb := Environment.new()
var _fontes: Array = []       ## [dono, posição, cor, energia dia, energia noite, alcance, fogo 0-1, tamanho da auréola]
var _bocas: Array = []        ## [dono, posição, cor]
var _lampadas: Array = []     ## [OmniLight3D, índice da fonte, brilho 0-1]
var _halo: MultiMeshInstance3D
var _fumo: MultiMeshInstance3D
var _ar: MultiMeshInstance3D
var _aves: MultiMeshInstance3D
var _bruma_chao: MultiMeshInstance3D
var _esporos: MultiMeshInstance3D
var _chapeus: Array = []      ## [dono, posição, cor]: cogumelo que solta esporo
var _veu: CanvasLayer
var _ceu: ShaderMaterial
var _sujo := true
var _t := 0.0
var _relogio := 0.0
var _q := 2
static var _sombra_antes := -1
var _dia := 1.0
var _nublado := -1.0           ## quanto o céu fechou, 0 a 1; -1 = ainda não olhou
var _bruma := 0.0
var _sopro := 0.0

func montar(d: Dictionary) -> void:
	def = d
	var a: Dictionary = def.ambiente
	sol = DirectionalLight3D.new()
	sol.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sol.directional_shadow_fade_start = 0.72
	sol.shadow_bias = 0.05
	sol.shadow_normal_bias = 1.5
	add_child(sol)
	amb.background_mode = Environment.BG_COLOR
	amb.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	amb.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	amb.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	amb.fog_enabled = true
	amb.fog_mode = Environment.FOG_MODE_DEPTH
	amb.fog_depth_begin = a.nevoa[1]
	amb.fog_depth_end = a.nevoa[2]
	amb.fog_depth_curve = 0.8
	amb.fog_density = a.nevoa[3]
	_we = WorldEnvironment.new()
	_we.environment = amb
	add_child(_we)
	var ruido: Texture2D = load("res://recursos/texturas/comum/ruido.png")
	var esf := SphereMesh.new()
	esf.radius = 235.0; esf.height = 470.0; esf.radial_segments = 24; esf.rings = 12
	_ceu = _mat("ceu")
	_ceu.set_shader_parameter("ruido", ruido)
	_ceu.set_shader_parameter("nuvem", Color(a.nuvem))
	_ceu.set_shader_parameter("cobre", float(a.cobre))
	for k: String in ["sol", "lua"]: _ceu.set_shader_parameter("face_" + k, load("res://recursos/texturas/ceu/%s.png" % k))
	_ceu.render_priority = -100
	var ceu := MeshInstance3D.new()
	ceu.mesh = esf
	ceu.material_override = _ceu
	_solto(ceu); _domo = ceu
	_halo = _multi(QuadMesh.new(), _mat("halo"))
	var mf := _mat("fumaca")
	mf.set_shader_parameter("ruido", ruido)
	_fumo = _multi(QuadMesh.new(), mf)
	var ma := _mat("ar")
	ma.set_shader_parameter("cor_po", Color(a.po[0]))
	ma.set_shader_parameter("ligeiro", float(a.po[1]))
	ma.set_shader_parameter("folha_a", Color(a.folhas[0]))
	ma.set_shader_parameter("folha_b", Color(a.folhas[1]))
	var quadro := QuadMesh.new()
	quadro.size = Vector2(2, 2)
	_ar = _multi(quadro, ma)
	var r := RandomNumberGenerator.new()
	r.seed = 11
	var n := int(a.po[2])
	var tudo: Array[Color] = []
	for i in n: tudo.append(Color(r.randf(), r.randf(), r.randf(), r.randf() * 0.78))
	for i in int(a.folhas[2]): tudo.insert(r.randi() % tudo.size(), Color(r.randf(), r.randf(), r.randf(), r.randf_range(0.82, 1.0)))
	_ar.multimesh.instance_count = tudo.size()
	for i in tudo.size(): _ar.multimesh.set_instance_transform(i, Transform3D.IDENTITY); _ar.multimesh.set_instance_custom_data(i, tudo[i])
	_aves = _multi(_ave(), _mat("passaro"))
	_aves.multimesh.instance_count = 9
	for i in 9:      # dois bandos soltos
		_aves.multimesh.set_instance_transform(i, Transform3D.IDENTITY)
		_aves.multimesh.set_instance_custom_data(i, Color(r.randf(), 0.1 + 0.6 * (i % 2) + r.randf() * 0.2, 0.4 * (i % 2) + r.randf() * 0.09, 0))
	_esporos = _multi(QuadMesh.new(), _mat("esporo"))
	_neblinar(ruido)
	_veu = CanvasLayer.new()
	_veu.layer = -1
	var cr := ColorRect.new()
	cr.set_anchors_preset(Control.PRESET_FULL_RECT)
	cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cr.material = _mat("vinheta")
	cr.material.set_shader_parameter("canto", Color(a.vinheta[0]))
	cr.material.set_shader_parameter("centro", Color(a.vinheta[1]))
	_veu.add_child(cr)
	add_child(_veu)
	for i in LUZES[2]:
		var l := OmniLight3D.new()
		l.visible = false
		l.omni_attenuation = 1.2
		add_child(l)
		_lampadas.append([l, -1, 0.0])
	_serra()
	if _quem() == "gaia": _burgo()
	_global("g_vento", Vector4(a.vento[0], a.vento[1], a.vento[2], 0))
	qualidade()

static func _mat(nome: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://recursos/sombreadores/%s.gdshader" % nome)
	return m

func _global(nome: String, v: Variant) -> void: if ligado: RenderingServer.global_shader_parameter_set(nome, v)

func _solto(g: GeometryInstance3D) -> void:
	g.custom_aabb = AABB(Vector3.ONE * -400, Vector3.ONE * 800)
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(g)

func _multi(malha: Mesh, mat: Material) -> MultiMeshInstance3D:
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = MultiMesh.new()
	mi.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	mi.multimesh.use_colors = true
	mi.multimesh.use_custom_data = true
	mi.multimesh.mesh = malha
	mi.material_override = mat
	_solto(mi)
	return mi

static func _ave() -> Mesh:
	var v := PackedVector3Array([Vector3(0, 0, 0.35), Vector3(0, 0, -0.45), Vector3(0.95, 0, -0.12), Vector3(0, 0, 0.35), Vector3(-0.95, 0, -0.12), Vector3(0, 0, -0.45), Vector3(-0.07, 0, 0), Vector3(0.07, 0, 0), Vector3(0, 0.02, 0.6)])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m

## Névoa colorida: poça, ruína e baixada, sempre nas cores do bioma.
func _neblinar(ruido: Texture2D) -> void:
	var mt := _mat("bruma")
	mt.set_shader_parameter("ruido", ruido)
	_bruma_chao = _multi(QuadMesh.new(), mt)
	var b: Array = def.ambiente.get("bruma", [])
	if b.is_empty(): return
	var lugares: Array = []
	for pc: Array in def.pocas: for i in 2: lugares.append([Vector2(pc[0], pc[1]) + Vector2.from_angle(i * 2.6 + pc[0]) * float(pc[2]) * 0.8, 0, 0.5])
	for e: Dictionary in def.estruturas: if e.tipo in ["ruina", "gruta"]: for i in 3: lugares.append([Dados.v2(e.pos) + Vector2.from_angle(i * 2.1) * 5.0, 1, 0.6])
	for i in 12: lugares.append([Vector2.from_angle(i * 2.399) * (22.0 + i * 4.2), i % 2, 0.3])
	_bruma_chao.multimesh.instance_count = lugares.size()
	for i in lugares.size():
		var p: Vector2 = lugares[i][0]
		_bruma_chao.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, Jogo.mundo.no_chao(p)))
		_bruma_chao.multimesh.set_instance_color(i, Color(b[lugares[i][1]]))
		_bruma_chao.multimesh.set_instance_custom_data(i, Color(fposmod(i * 0.618, 1.0), 0.5 + 0.25 * (i % 3), 0.30 + 0.10 * (i % 3), lugares[i][2]))

# ---------------------------------------------------------------- serra
## Três camadas de silhueta, da mata baixa ao pico azulado. Cada bioma tem a sua forma: Gaia em crista,
## Mercúrio em mesa cortada, Vênus em morro redondo. É pano de fundo: a terra que se vê perto é do Chao.
const CAMADAS := [[172.0, 21.0, 84], [214.0, 46.0, 60], [262.0, 80.0, 44]]      ## [raio, altura, facetas na volta]
var _fundo: MeshInstance3D
func _serra() -> void:
	var a: Dictionary = def.ambiente
	var rd := FastNoiseLite.new()
	rd.seed = int(def.relevo.semente) + 40; rd.frequency = 1.0
	var r := RandomNumberGenerator.new(); r.seed = int(def.relevo.semente) + 41
	var porte := float(a.serra[3]) / 30.0; var id := _quem()
	var v := PackedVector3Array(); var no := PackedVector3Array(); var c := PackedColorArray()
	for k in CAMADAS.size():
		var raio: float = CAMADAS[k][0]; var alto: float = CAMADAS[k][1] * porte; var voltas: int = CAMADAS[k][2]
		var pts: Array = []
		for i in voltas:
			var ang := TAU * (i + r.randf_range(-0.28, 0.28)) / voltas; var d := Vector3(cos(ang), 0, sin(ang))
			var h := rd.get_noise_3d(d.x * (2.0 + k), d.z * (2.0 + k), k * 7.0) * 0.5 + 0.5
			if id == "mercurio": h = snappedf(smoothstep(0.30, 0.66, h), 0.34) * 0.72 + 0.26 + r.randf() * 0.05
			elif id == "venus": h = 0.34 + 0.62 * h
			else: h = 0.22 + 0.55 * h + (0.34 if i % 2 == 0 else 0.0) * (0.4 + 0.6 * k * 0.5) * r.randf_range(0.5, 1.0)
			var quebra := r.randf_range(0.40, 0.62) if id != "mercurio" else 0.80
			pts.append([d * (raio - 26.0) + Vector3(0, -9, 0), d * (raio - r.randf_range(7.0, 15.0)) + Vector3(0, alto * h * quebra, 0), d * raio + Vector3(0, alto * h, 0)])
		for i in voltas:
			var p: Array = pts[i]; var q: Array = pts[(i + 1) % voltas]
			for f in 2:
				for t: Array in ([[p[f], q[f], q[f + 1]], [p[f], q[f + 1], p[f + 1]]] if (i + f) % 2 else [[p[f], q[f], p[f + 1]], [q[f], q[f + 1], p[f + 1]]]):
					var n: Vector3 = ((t[2] - t[0]) as Vector3).cross(t[1] - t[0]).normalized()
					if n.dot(Vector3(t[0].x, 0, t[0].z)) > 0.0: n = -n
					var s := r.randf()
					for u: Vector3 in t: v.append(u); no.append(n); c.append(Color(k * 0.5, s, clampf(u.y / alto, 0.0, 1.0)))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_NORMAL] = no; arr[Mesh.ARRAY_COLOR] = c
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	_fundo = MeshInstance3D.new()
	_fundo.mesh = am
	var mt := _mat("serra")
	for k: Array in [["baixa", 0], ["media", 1], ["rocha", 2]]: mt.set_shader_parameter(k[0], Color(a.serra[k[1]]))
	_fundo.material_override = mt
	_solto(_fundo)

## A vila torta no alto da serra, debaixo da lua: só silhueta e janela acesa, uma malha, uma chamada.
func _burgo() -> void:
	var v := PackedVector3Array(); var c := PackedColorArray(); var ix := PackedInt32Array()
	var r := RandomNumberGenerator.new(); r.seed = 7
	var quadro := func(q: Array, cor: Color) -> void:
		var n := v.size()
		for p: Vector3 in q: v.append(p); c.append(cor)
		ix.append_array([n, n + 1, n + 2, n, n + 2, n + 3])
	# Cor: r = tom da pedra, g = 1 telhado, b = janela (0 não, 0,5 laranja, 1 roxa).
	var torre := func(x: float, z: float, y0: float, larg: float, alto: float, torto: float, bico: float) -> void:
		var ant := []; var eixo := func(u: float) -> Vector3: return Vector3(x + torto * sin(u * 2.6) * alto * 0.16, y0 + alto * u, z)
		for k in 5:
			var u := k / 4.0; var e: Vector3 = eixo.call(u); var anel := []
			for i in 6: var a := TAU * i / 6.0 + 0.3; anel.append(e + Vector3(cos(a), 0, sin(a)) * larg * (1.12 - 0.24 * u + 0.16 * float(k == 4)))
			if k > 0: for i in 6: quadro.call([ant[i], ant[(i + 1) % 6], anel[(i + 1) % 6], anel[i]], Color(0.35 + 0.3 * (i % 3) / 2.0, 0, 0))
			ant = anel
		var topo: Vector3 = eixo.call(1.0); var ponta := topo + Vector3(torto * bico * 0.35, bico, 0)
		for i in 6:
			var a: Vector3 = topo + (ant[i] - topo) * 1.35; var b: Vector3 = topo + (ant[(i + 1) % 6] - topo) * 1.35
			quadro.call([a, b, ponta, ponta], Color(0.25 + 0.2 * (i % 2), 1, 0))
		for k in int(alto / 3.4):
			var u := (k + 0.8) / (alto / 3.4); if u > 0.95 or r.randf() < 0.25: continue
			var e: Vector3 = eixo.call(u) + Vector3(r.randf_range(-0.4, 0.4) * larg, 0, -larg * 1.16)
			quadro.call([e + Vector3(-0.42, -0.65, 0), e + Vector3(0.42, -0.65, 0), e + Vector3(0.42, 0.65, 0), e + Vector3(-0.42, 0.65, 0)], Color(1, 0, 0.5 if r.randf() < 0.6 else 1.0))
	# Morro em degraus: as torres altas no meio, a casaria descendo.
	for i in 34:
		var x := (i - 16.5) * 2.5 + r.randf_range(-0.9, 0.9); var m := 1.0 - absf(x) / 46.0
		var forte := i in [11, 14, 17, 19, 23]
		torre.call(x, r.randf_range(-3.0, 3.0), 15.0 * m * m, r.randf_range(1.5, 2.3), r.randf_range(5.0, 8.0) + (13.0 * m if forte else 2.0 * m), r.randf_range(-1.0, 1.0), r.randf_range(3.2, 5.0) + (3.5 if forte else 0.0))
	for i in 24:      # o próprio morro
		var a := (i - 12) * 4.2; var b := a + 4.2; var ha := 17.0 * pow(maxf(0.0, 1.0 - absf(a) / 50.0), 2.0) + 2.0; var hb := 17.0 * pow(maxf(0.0, 1.0 - absf(b) / 50.0), 2.0) + 2.0
		quadro.call([Vector3(a, -30, -4), Vector3(b, -30, -4), Vector3(b, hb, -1), Vector3(a, ha, -1)], Color(0.15 + 0.12 * (i % 2), 0, 0))
	var arr := []; arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_COLOR] = c; arr[Mesh.ARRAY_INDEX] = ix
	var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi := MeshInstance3D.new(); mi.mesh = am; mi.material_override = _mat("burgo")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = Vector3(-44, 13, 176)
	mi.scale = Vector3.ONE * 0.74; mi.extra_cull_margin = 60.0
	add_child(mi)

# ---------------------------------------------------------------- registro
## Algo que ilumina. dia e noite: energia da lâmpada; fogo: quanto treme; halo: metros.
func acender(dono: Node3D, pos: Vector3, cor: Color, dia: float, noite: float, alcance: float, fogo := 0.0, halo := 1.0) -> void:
	_fontes.append([dono, _local(dono, pos), cor, dia, noite, alcance, fogo, halo])
	_sujo = true

func _quem() -> String: return (get_parent() as Mundo).id
func _local(dono: Node3D, pos: Vector3) -> Vector3: return (get_parent() as Mundo).daqui(dono.to_global(pos))

func fumegar(dono: Node3D, pos: Vector3, cor: Color) -> void:
	_bocas.append([dono, _local(dono, pos), cor])
	_sujo = true

func esporear(dono: Node3D, pos: Vector3, cor: Color) -> void:
	_chapeus.append([dono, _local(dono, pos), cor])
	_sujo = true

## Some com o que pertencia a uma construção que vai ser refeita.
func esquecer(dono: Node3D) -> void:
	_fontes = _fontes.filter(func(f: Array) -> bool: return is_instance_valid(f[0]) and f[0] != dono)
	_bocas = _bocas.filter(func(f: Array) -> bool: return is_instance_valid(f[0]) and f[0] != dono)
	_chapeus = _chapeus.filter(func(f: Array) -> bool: return is_instance_valid(f[0]) and f[0] != dono)
	for l: Array in _lampadas: l[1] = -1; l[2] = 0.0; l[0].visible = false
	_sujo = true

## Passa o comando de um mundo para o outro. Os dois já pintavam a mesma mistura, então nada pisca.
func ligar(sim: bool, de: Ambiente = null) -> void:
	ligado = sim
	if de: _nublado = de._nublado; _bruma = de._bruma; _sopro = de._sopro; _relogio = de._relogio
	_we.environment = amb if sim else null
	sol.visible = sim; _domo.visible = sim; _fundo.visible = sim
	if sim: qualidade()
	else:
		_veu.visible = false
		for g: Node3D in [_ar, _aves, _bruma_chao, _esporos]: g.visible = false
		for l: Array in _lampadas: l[0].visible = false; l[1] = -1; l[2] = 0.0
	set_process(sim)

func _arrumar() -> void:
	_sujo = false
	var mh := _halo.multimesh
	mh.instance_count = _fontes.size()
	for i in _fontes.size():
		var f: Array = _fontes[i]
		mh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * float(f[7])), f[1]))
		mh.set_instance_color(i, f[2])
		mh.set_instance_custom_data(i, Color(0.42 if f[6] >= 1.0 else 0.10, 0.85, f[6], fposmod(i * 0.37, 1.0)))
	var me := _esporos.multimesh
	me.instance_count = _chapeus.size() * 7
	for i in me.instance_count:
		var f: Array = _chapeus[i / 7]
		me.set_instance_transform(i, Transform3D(Basis.IDENTITY, f[1]))
		me.set_instance_color(i, f[2])
		me.set_instance_custom_data(i, Color(fposmod(i * 0.618, 1.0), fposmod(i * 0.37, 1.0), fposmod(i * 0.271, 1.0), 0))
	var bafos: Array = []
	for b: Array in _bocas:
		for i in 7: bafos.append([b[1], b[2], Color(i / 7.0 + fposmod(b[1].x * 0.13, 0.14), 0, 1.0, 0)])
	var p: Dictionary = def.ambiente
	for i in int(p.rajadas):
		var q := Vector2.from_angle(i * 2.4) * (6.0 + 3.4 * i)
		if i % 2 == 0: q += Vector2(def.ambiente.centro[0], def.ambiente.centro[1])
		bafos.append([Jogo.mundo.no_chao(q), Color(p.poeira), Color(fposmod(i * 0.618, 1.0), 1, 0.9 + 0.5 * (i % 3), 0)])
	var mf := _fumo.multimesh
	mf.instance_count = bafos.size()
	for i in bafos.size():
		mf.set_instance_transform(i, Transform3D(Basis.IDENTITY, bafos[i][0]))
		mf.set_instance_color(i, bafos[i][1])
		mf.set_instance_custom_data(i, bafos[i][2])

# ---------------------------------------------------------------- qualidade
func qualidade() -> void:
	if not ligado: return
	_q = int(Jogo.grafico.efeitos)
	var s := int(Jogo.grafico.sombras)
	sol.shadow_enabled = s > 0
	sol.directional_shadow_max_distance = 18.0 if s == 1 else 24.0
	if s != _sombra_antes:       # refazer o mapa de sombra engasga: só quando muda
		_sombra_antes = s
		RenderingServer.directional_shadow_atlas_set_size(1024 if s < 2 else 2048, true)
		RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_HARD if s < 2 else RenderingServer.SHADOW_QUALITY_SOFT_LOW)
	var k := Ajustes.tela("nevoa")
	amb.fog_density = float(def.ambiente.nevoa[3]) * k
	_veu.get_child(0).material.set_shader_parameter("forca", Ajustes.tela("vinheta"))
	_global("g_relevo", 0.0 if _q == 0 else 1.0)
	_ar.visible = _q > 0
	_ar.multimesh.visible_instance_count = -1 if _q == 2 else _ar.multimesh.instance_count / 2
	_aves.visible = _q > 0
	_esporos.visible = _q > 0
	_bruma_chao.visible = _q > 0 and k > 0.0
	_bruma_chao.multimesh.visible_instance_count = -1 if _q == 2 else _bruma_chao.multimesh.instance_count / 2
	(_bruma_chao.material_override as ShaderMaterial).set_shader_parameter("forca", k * 0.62)
	# Fumaça de chaminé e poeira: sem, uma nuvem sim outra não, todas.
	var fu := int(Jogo.grafico.fumaca)
	_fumo.visible = fu > 0
	_fumo.material_override.set_shader_parameter("fartura", 1.0 if fu == 2 else 0.5)
	_veu.visible = Ajustes.tela("vinheta") > 0.0
	pintar()

# ---------------------------------------------------------------- hora do dia
## As cores deste mundo já misturadas com as do vizinho, conforme o jogador anda pelo desfiladeiro.
var _mistura := {}
var _quanto := -1.0
func cores() -> Dictionary:
	var k := 0.0; var o := ""
	if Jogo.terra and Jogo.terra.passo and is_instance_valid(Jogo.jogador):
		var l: Dictionary = Jogo.terra.liga; var j: Vector3 = Jogo.jogador.global_position
		k = Jogo.terra.mistura(Vector2(j.x, j.z)); o = str(l.b)
		if _quem() == str(l.b): k = 1.0 - k; o = str(l.a)
	k = snappedf(k, 0.01)
	if k != _quanto or _mistura.is_empty():
		_quanto = k
		_mistura = {}
		for q: String in ["ambiente", "ceu", "sol"]: _mistura[q] = def[q] if k <= 0.0 else _juntar(def[q], Dados.mundos[o][q], k)
	return _mistura

static func _juntar(a: Variant, b: Variant, k: float) -> Variant:
	if a is Dictionary:
		var r := {}
		for q: String in a: r[q] = _juntar(a[q], b[q], k) if b.has(q) else a[q]
		return r
	if a is Array:
		var r := []
		for i in a.size(): r.append(_juntar(a[i], b[i], k) if i < b.size() else a[i])
		return r
	if a is String: return Color(a).lerp(Color(b), k) if a.begins_with("#") else a
	return lerpf(float(a), float(b), k) if a is float or a is int else a

## A cara da lua e do sol: chefe em luta, campo mágico, Vênus, madrugada. O resto do tempo, a de sempre.
static func humor() -> int:
	if not BarraDeChefe.em_briga().is_empty(): return 1
	if campo > 0.4: return 3
	if is_instance_valid(Jogo.mundo) and Jogo.mundo.id == "venus": return 2
	return 4 if float(Jogo.d.hora) >= 2.0 and float(Jogo.d.hora) < 7.0 else 0

func pintar() -> void:
	if not ligado: return
	var c := cores()
	var a: Dictionary = c.ambiente
	var h := float(Jogo.d.hora)
	var s := Jogo.forca_do_sol()
	_dia = smoothstep(-0.12, 0.3, s) * (1.0 - 0.62 * campo)
	var crep := clampf(1.0 - absf(s - 0.05) * 3.6, 0.0, 1.0)
	var topo := Color("#150f3c").lerp(Color(c.ceu[0]), _dia).lerp(Color("#5a4a90"), crep * 0.4)
	var hor := Color("#43306f").lerp(Color(c.ceu[1]), _dia).lerp(Color("#ff9050"), crep * 0.6)
	# A noite daqui é roxa: névoa que chega mais perto e fica rente ao chão (ver bruma.gdshader).
	var nev := Color("#4a2f78").lerp(Color(a.nevoa[0]), _dia).lerp(Color("#e88858"), crep * 0.45)
	if campo > 0.0: topo = topo.lerp(Color("#2a1064"), campo * 0.8); hor = hor.lerp(Color("#8a4ab8"), campo * 0.7); nev = nev.lerp(Color("#5e3a8c"), campo * 0.85)
	# O clima chega devagar: nuvem apaga a cor, bruma encurta a vista, vento dobra a grama.
	var cl: String = Jogo.clima()[0]
	var passo := 1.0 if _nublado < 0.0 else 0.03
	_nublado = move_toward(maxf(_nublado, 0.0), {"nublado": 1.0, "neblina": 0.7, "vento": 0.35}.get(cl, 0.0), passo)
	_bruma = move_toward(_bruma, 1.0 if cl == "neblina" else 0.0, passo)
	_sopro = move_toward(_sopro, 1.0 if cl == "vento" else 0.0, passo)
	var cinza := func(x: Color) -> Color: return x.lerp(Color.from_hsv(x.h, x.s * 0.35, x.v * 0.86), _nublado * 0.75)
	topo = cinza.call(topo); hor = cinza.call(hor); nev = cinza.call(nev)
	_ceu.set_shader_parameter("nuvem", Color(a.nuvem))
	amb.fog_density = float(a.nevoa[3]) * Ajustes.tela("nevoa")
	_ceu.set_shader_parameter("cobre", lerpf(float(a.cobre), 0.95, _nublado))
	amb.fog_depth_begin = lerpf(lerpf(float(a.nevoa[1]) * 0.6, a.nevoa[1], _dia), 7.0, _bruma)
	amb.fog_depth_end = lerpf(lerpf(float(a.nevoa[2]) * 0.82, a.nevoa[2], _dia), 62.0, _bruma) * [0.62, 0.82, 1.0][int(Jogo.grafico.visao)]
	_global("g_vento", Vector4(a.vento[0], a.vento[1], float(a.vento[2]) * (1.0 + 0.9 * _sopro), 0))
	amb.background_color = hor
	amb.fog_light_color = nev
	amb.ambient_light_color = Color("#75609f").lerp(Color(a.sombra), _dia)
	amb.ambient_light_energy = lerpf(0.10, 0.20, _dia) + crep * 0.06
	# De dia o Sol, à noite a Lua: a mesma luz troca de papel no horizonte.
	var ang := (h - 6.0) / 12.0 * PI if s >= 0.0 else fposmod(h - 18.0, 24.0) / 12.0 * PI
	var dir := Vector3(cos(ang), maxf(sin(ang), 0.24) * 1.05, 0.55).normalized()
	sol.look_at_from_position(dir * 10.0, Vector3.ZERO)
	var cor := Color("#9ab0ff") if s < 0.0 else Color(c.sol).lerp(Color("#ff9a50"), crep * 0.7)
	sol.light_color = cor
	# O renderizador móvel soma a luz com sombra já em sRGB; sem sombra, em linear.
	# Os fatores diferentes deixam a cena com o mesmo brilho nos dois casos.
	sol.light_energy = lerpf(0.17, 0.35, _dia) * lerpf(0.7, 1.0, smoothstep(0.0, 0.07, absf(s))) * (1.0 if sol.shadow_enabled else 2.4) * (1.0 - 0.38 * _nublado)
	_global("g_ceu_alto", topo); _global("g_ceu_baixo", hor); _global("g_sol", cor)
	_global("g_sol_dir", dir); _global("g_dia", _dia)
	_global("g_luz_ceu", Color(a.luz_ceu).lerp(Color("#ffb080"), crep * 0.3) * lerpf(0.36, 1.0, _dia))
	_global("g_rebote", Color(a.rebote) * lerpf(0.12, 1.0, _dia))
	if na_forja:
		sol.light_energy = 0.0
		_global("g_luz_ceu", Color("#3a3560") * 0.55)
		_global("g_rebote", Color("#7a3c1c") * 0.5)
		_global("g_dia", 0.0)
	if na_sala:
		_global("g_luz_ceu", Color("#8a6a52").lerp(Color("#a89a88"), _dia) * 0.85)
		_global("g_rebote", Color("#7a4c30") * 0.8)
		_global("g_dia", 0.35 * _dia)
		amb.ambient_light_color = Color("#a07a60"); amb.background_color = Color("#120c10")
	if na_caverna > 0.0:
		# Breu: a luz vem da mão, do cristal e do cogumelo. A névoa preta é o que esconde o fundo.
		var claro := na_caverna - 1.0
		_global("g_luz_ceu", Color("#4a4468") * lerpf(0.20, 0.34, claro)); _global("g_rebote", Color("#3a2848") * 0.25); _global("g_dia", 0.0)
		amb.ambient_light_color = Color("#6a5a90"); amb.ambient_light_energy = lerpf(0.05, 0.09, claro)
		amb.background_color = Color("#06040a"); amb.fog_light_color = Color("#06040a"); amb.fog_density = 1.0
		amb.fog_depth_begin = lerpf(2.0, 9.0, claro); amb.fog_depth_end = lerpf(17.0, 40.0, claro)
	_ceu.set_shader_parameter("cor_astro", cor.lightened(0.15))
	_ceu.set_shader_parameter("crepusculo", crep)
	_ceu.set_shader_parameter("humor", Ambiente.humor())
	_ceu.set_shader_parameter("magia", campo)
	# Sol e lua se desenham mais baixos que a luz deles: grandes, rentes à serra, à vista de quem anda.
	_ceu.set_shader_parameter("lua", 1.0 if s < 0.0 else 0.0)
	_ceu.set_shader_parameter("lua_dir", Vector3(dir.x * 0.42, 0.30, 0.80).normalized())
	# À noite tudo puxa para o roxo e perde o verde: o que fica colorido é o que brilha.
	var tinta: Array = a.matiz
	var mz := Vector4(tinta[0], tinta[1], tinta[2], tinta[3]).lerp(Vector4(0.86, 0.70, 1.02, 0.50), 1.0 - _dia)
	_global("g_matiz", Vector4(1, 1, 1, 1).lerp(mz, maxf(Ajustes.tela("nevoa"), 1.0 - _dia) if not na_sala and na_caverna <= 0.0 else 0.0))

func _process(delta: float) -> void:
	_t -= delta
	_relogio += delta
	if _t <= 0.0:
		_t = 0.4
		pintar()
		_escolher()
	if _sujo: _arrumar()
	for l: Array in _lampadas:
		var luz: OmniLight3D = l[0]
		if l[1] < 0: continue
		var f: Array = _fontes[l[1]]
		l[2] = move_toward(l[2], 1.0 if l[3] else 0.0, delta * 1.8) if l.size() > 3 else 0.0
		var e: float = lerpf(f[4], f[3], _dia) * l[2]
		luz.visible = e > 0.01
		luz.light_energy = e * (1.0 - f[6] * (0.10 + 0.08 * sin(_relogio * 9.0 + l[1]) + 0.06 * sin(_relogio * 23.0)))
		if l[2] <= 0.0 and not l[3]: l[1] = -1

## As fontes mais úteis perto do jogador ganham lâmpada; quem perde apaga devagar antes de mudar.
func _escolher() -> void:
	if not is_instance_valid(Jogo.jogador): return
	var p: Vector3 = Jogo.jogador.global_position
	var fila: Array = []
	for i in _fontes.size():
		var f: Array = _fontes[i]
		var e := lerpf(f[4], f[3], _dia)
		var d: float = p.distance_to(f[1])
		if e > 0.02 and d < 34.0: fila.append([d / (0.5 + e), i])
	fila.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var quer: Array = fila.slice(0, LUZES[_q]).map(func(x: Array) -> int: return x[1])
	for l: Array in _lampadas:
		if l.size() < 4: l.append(false)
		l[3] = l[1] >= 0 and l[1] in quer
		if l[3]: quer.erase(l[1])
	for l: Array in _lampadas:
		if quer.is_empty(): break
		if l[1] >= 0: continue
		var i: int = quer.pop_front()
		l[1] = i; l[2] = 0.0; l[3] = true
		l[0].position = _fontes[i][1]
		l[0].light_color = _fontes[i][2]
		l[0].omni_range = _fontes[i][5]

## Quanto há de lampião, janela ou fogueira num ponto, de noite. Cogumelo e gruta não contam.
func claridade(p: Vector3) -> float:
	var r := 0.0
	for f: Array in _fontes:
		if f[4] <= 0.0 or f[0] is NoColeta or f[0].has_meta("luz_fria") or f[0] in Jogo.mundo.grutas: continue
		r = maxf(r, lerpf(f[4], f[3], _dia) * (1.0 - p.distance_to(f[1]) / float(f[5])))
	return r

func lampadas_acesas() -> int: return _lampadas.filter(func(l: Array) -> bool: return l[0].visible).size()
