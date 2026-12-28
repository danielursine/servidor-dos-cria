class_name Mundo
extends Node3D
## Constrói um bioma inteiro a partir de dados/mundos.json: relevo, estradas, líquidos,
## construções, coleta, bichos, runas, passagens e o céu (Sol e Lua).

const CEL := 72

var id := ""
var def := {}
var tam := 160.0
var _alt := PackedFloat32Array()
var _passo := 1.0
var _ruido := FastNoiseLite.new()
var perigos: Array = []         ## [a:Vector2, b:Vector2, raio] líquido que machuca
var solidos: Array = []         ## [Vector2, raio] para bichos trombarem
var sol: DirectionalLight3D
var ceu: ProceduralSkyMaterial
var amb: Environment
var poeira: CPUParticles3D
var _ocupado: Array = []        ## [Vector2, raio]
var _mobs: Array = []           ## grupos: {id, centro, raio, falta:[tempos]}
var _t := 0.0
var _mat_liquido: ShaderMaterial

func montar(mid: String) -> void:
	id = mid
	def = Dados.mundos[mid]
	tam = def.tamanho
	Jogo.mundo = self
	_ruido.seed = int(def.relevo.semente)
	_ruido.frequency = def.relevo.freq
	_ruido.fractal_octaves = 2
	_relevo()
	_estradas_e_liquidos()
	_ceu()
	for e: Dictionary in def.estruturas:
		Estruturas.erguer(self, e)
		_ocupado.append([Dados.v2(e.pos), {"forja": 11.0, "toca_serpente": 22.0, "torre_prata": 6.0, "ruina": 7.0}.get(e.tipo, 4.5)])
	for p: Dictionary in def.passagens: _passagem(p)
	for i in def.runas.size(): _runa(def.runas[i], i)
	_espalhar()
	_tufos()
	_serra()
	for g: Dictionary in def.mobs:
		var grupo := {"id": g.id, "centro": Dados.v2(g.centro), "raio": float(g.raio), "falta": []}
		_mobs.append(grupo)
		for i in int(g.qtd): _nascer_mob(grupo)
	if def.has("boss") and not Jogo.d.bosses.has(def.boss.id):
		var b: Serpente = load("res://cenas/serpente.tscn").instantiate()
		add_child(b)
		var p := Dados.v2(def.boss.pos)
		b.montar(def.boss.id, Vector3(p.x, altura(p.x, p.y), p.y))
	for nid: String in Dados.npcs.moradores:
		if Dados.npcs.moradores[nid].mundo == mid:
			var n: Npc = load("res://cenas/npc.tscn").instantiate()
			add_child(n)
			n.montar(nid)
	Caderno.anotar("lugar", mid, "%s. %s" % [def.nome, def.tema], false)

# ---------------------------------------------------------------- relevo
func _altura_bruta(x: float, z: float) -> float:
	var h := _ruido.get_noise_2d(x, z) * float(def.relevo.amp) * 1.6
	var p := Vector2(x, z)
	for pl: Array in def.planos:
		h *= smoothstep(float(pl[2]) * 0.75, float(pl[2]) * 1.35, p.distance_to(Vector2(pl[0], pl[1])))
	for pc: Array in def.pocas:
		h *= smoothstep(float(pc[2]), float(pc[2]) + 6.0, p.distance_to(Vector2(pc[0], pc[1])))
	for m: Array in def.montes:
		var k := 1.0 - smoothstep(float(m[2]) * 0.58, float(m[2]), p.distance_to(Vector2(m[0], m[1])))
		h = lerpf(h, float(m[3]), k)
	return h

func _relevo() -> void:
	_passo = tam / CEL
	_alt.resize((CEL + 1) * (CEL + 1))
	for j in CEL + 1:
		for i in CEL + 1:
			_alt[j * (CEL + 1) + i] = _altura_bruta(i * _passo - tam * 0.5, j * _passo - tam * 0.5)
	var m := Malha.new()
	m.varia = 0.03
	for j in CEL:
		for i in CEL:
			var a := _pt(i, j); var b := _pt(i + 1, j); var c := _pt(i + 1, j + 1); var d := _pt(i, j + 1)
			var cor := Color(0.5, 0.5, 0.5)   # neutro: quem pinta é chao.gdshader
			var baixo := Vector3(a.x, -999, a.z)
			m.tri(a, b, c, cor, baixo)
			m.tri(a, c, d, cor, baixo)
	var mi := m.no(self)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.material_override = _pintura_do_chao()
	var corpo := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = mi.mesh.create_trimesh_shape()
	corpo.add_child(cs)
	add_child(corpo)

## Mapa de 384x384 que diz onde vai estrada (r), variação (g) e margem de líquido (b).
func _pintura_do_chao() -> ShaderMaterial:
	const N := 384
	var px := N / tam
	var im := Image.create(N, N, false, Image.FORMAT_RGB8)
	for j in N / 4:
		for i in N / 4:
			var n := _ruido.get_noise_2d(i * 4 / px * 2.7 + 90, j * 4 / px * 2.7) * 0.5 + 0.5
			im.fill_rect(Rect2i(i * 4, j * 4, 4, 4), Color(0, n * float(def.pintura.get("quanto", 1.0)), 0))
	var riscar := func(a: Vector2, b: Vector2, raio: float, borda: float, canal: int) -> void:
		var f := raio + borda
		var q := Rect2(a, Vector2.ZERO).expand(b).grow(f)
		var p0 := Vector2i(((q.position + Vector2.ONE * tam * 0.5) * px).floor()).clampi(0, N - 1)
		var p1 := Vector2i(((q.end + Vector2.ONE * tam * 0.5) * px).ceil()).clampi(0, N - 1)
		for y in range(p0.y, p1.y + 1):
			for x in range(p0.x, p1.x + 1):
				var d := _dist_seg(Vector2(x + 0.5, y + 0.5) / px - Vector2.ONE * tam * 0.5, a, b)
				if d >= f: continue
				var c := im.get_pixel(x, y)
				c[canal] = maxf(c[canal], 1.0 - smoothstep(raio - borda, f, d))
				im.set_pixel(x, y, c)
	for e: Array in def.estradas: riscar.call(Vector2(e[0], e[1]), Vector2(e[2], e[3]), float(e[4]) * 0.5, 0.6, 0)
	for r: Array in def.riachos:
		for i in r.size() - 1: riscar.call(Dados.v2(r[i]), Dados.v2(r[i + 1]), 2.0, 0.7, 2)
	for pc: Array in def.pocas: riscar.call(Vector2(pc[0], pc[1]), Vector2(pc[0], pc[1]), float(pc[2]) * 1.15, 0.7, 2)
	var m := ShaderMaterial.new()
	m.shader = load("res://recursos/sombreadores/chao.gdshader")
	for k: String in ["base", "variacao", "estrada"]:
		m.set_shader_parameter(k, load("res://recursos/texturas/%s/%s.png" % [id, def.pintura[k]]))
	m.set_shader_parameter("mapa", ImageTexture.create_from_image(im))
	m.set_shader_parameter("tamanho", tam)
	return m

func _pt(i: int, j: int) -> Vector3:
	return Vector3(i * _passo - tam * 0.5, _alt[j * (CEL + 1) + i], j * _passo - tam * 0.5)

## Altura do chão, na mesma triangulação da malha.
func altura(x: float, z: float) -> float:
	var u := clampf((x + tam * 0.5) / _passo, 0.0, CEL - 0.001)
	var v := clampf((z + tam * 0.5) / _passo, 0.0, CEL - 0.001)
	var i := int(u); var j := int(v)
	var fu := u - i; var fv := v - j
	var w := CEL + 1
	var a := _alt[j * w + i]; var c := _alt[(j + 1) * w + i + 1]
	if fu >= fv:
		var b := _alt[j * w + i + 1]
		return a + (b - a) * fu + (c - b) * fv
	var d := _alt[(j + 1) * w + i]
	return a + (d - a) * fv + (c - d) * fu

func no_chao(p: Vector2, sobe := 0.0) -> Vector3:
	return Vector3(p.x, altura(p.x, p.y) + sobe, p.y)

# ---------------------------------------------------------------- estradas e mercúrio
func _faixa(m: Malha, a: Vector2, b: Vector2, larg: float, cor: Color, sobe: float) -> void:
	var n := maxi(1, int(a.distance_to(b) / 1.5))
	var lado := (b - a).normalized().orthogonal() * larg * 0.5
	var div := maxi(2, int(larg / 1.3))
	for i in n:
		var p0 := a.lerp(b, float(i) / n); var p1 := a.lerp(b, float(i + 1) / n)
		for k in div:
			var s0 := lerpf(-1, 1, float(k) / div); var s1 := lerpf(-1, 1, float(k + 1) / div)
			# A estrada passa por cima do riacho: ali o líquido some debaixo da pedra.
			if _na_estrada((p0 + p1) * 0.5 + lado * (s0 + s1) * 0.5): continue
			var q0 := no_chao(p0 + lado * s0, sobe); var q1 := no_chao(p0 + lado * s1, sobe)
			var q2 := no_chao(p1 + lado * s1, sobe); var q3 := no_chao(p1 + lado * s0, sobe)
			m.quad(q0, q1, q2, q3, cor, Vector3(q0.x, -999, q0.z))

func _estradas_e_liquidos() -> void:
	if def.pocas.is_empty() and def.riachos.is_empty(): return
	var l := Malha.new()
	for r: Array in def.riachos:
		for i in r.size() - 1:
			var a := Dados.v2(r[i]); var b := Dados.v2(r[i + 1])
			_faixa(l, a, b, 2.8, Color.WHITE, 0.1)
			perigos.append([a, b, 1.35])
	for pc: Array in def.pocas:
		var c := Vector2(pc[0], pc[1])
		perigos.append([c, c, float(pc[2]) * 0.93])
		for i in 16:
			var a0 := TAU * i / 16; var a1 := TAU * (i + 1) / 16
			for q: Array in [[l, 1.0, 0.13, Color.WHITE]]:
				var p0: Vector2 = c + Vector2.from_angle(a0) * float(pc[2]) * (q[1] + sin(i * 2.3) * 0.05)
				var p1: Vector2 = c + Vector2.from_angle(a1) * float(pc[2]) * (q[1] + sin(((i + 1) % 16) * 2.3) * 0.05)
				var cc := no_chao(c, q[2])
				q[0].tri(cc, no_chao(p0, q[2]), no_chao(p1, q[2]), q[3], cc + Vector3.DOWN * 999)
	var li := l.no(self)
	li.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = load("res://recursos/sombreadores/mercurio.gdshader")
	mat.set_shader_parameter("pintura", load("res://recursos/texturas/mercurio/mercurio_liquido_mercurio_01.png"))
	_mat_liquido = mat
	li.material_override = mat

func em_perigo(p: Vector3) -> bool:
	var q := Vector2(p.x, p.z)
	if p.y > altura(p.x, p.z) + 0.35: return false
	# Na estrada há ponte: a pedra clara cobre o riacho.
	if _na_estrada(q): return false
	for d: Array in perigos:
		if _dist_seg(q, d[0], d[1]) < float(d[2]): return true
	return false

func _na_estrada(p: Vector2) -> bool:
	for e: Array in def.estradas:
		if _dist_seg(p, Vector2(e[0], e[1]), Vector2(e[2], e[3])) < float(e[4]) * 0.5: return true
	return false

static func _dist_seg(p: Vector2, a: Vector2, b: Vector2) -> float:
	return p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b))

func livre(p: Vector2, folga: float) -> bool:
	if p.length() > tam * 0.46: return false
	for o: Array in _ocupado:
		if p.distance_to(o[0]) < float(o[1]) + folga: return false
	for e: Array in def.estradas:
		if _dist_seg(p, Vector2(e[0], e[1]), Vector2(e[2], e[3])) < float(e[4]) * 0.5 + folga: return false
	for d: Array in perigos:
		if _dist_seg(p, d[0], d[1]) < float(d[2]) + folga: return false
	return true

# ---------------------------------------------------------------- povoar
func _espalhar() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = hash(id)
	for c: Dictionary in def.coleta:
		for i in int(c.qtd):
			for tenta in 14:
				var p := Vector2.from_angle(r.randf() * TAU) * r.randf_range(float(c.rmin), float(c.rmax))
				if not livre(p, 1.6): continue
				var n := NoColeta.new()
				add_child(n)
				n.position = no_chao(p)
				n.montar(c.id, r.randi() % 1000)
				_ocupado.append([p, n.raio + 0.6])
				if n.def.ferramenta != "": solidos.append([p, n.raio, n])
				break

func _nascer_mob(g: Dictionary) -> void:
	for tenta in 20:
		var p: Vector2 = g.centro + Vector2.from_angle(randf() * TAU) * sqrt(randf()) * g.raio
		if not livre(p, 0.8): continue
		if is_instance_valid(Jogo.jogador) and no_chao(p).distance_to(Jogo.jogador.global_position) < 22.0: continue
		var m: Mob = load("res://cenas/mob.tscn").instantiate()
		add_child(m)
		m.montar(g.id, no_chao(p))
		m.morreu.connect(func() -> void: g.falta.append(randf_range(60, 110)))
		return
	g.falta.append(10.0)

func _tufos() -> void:
	var m := Malha.new()
	for i in 4:
		var a := i * 1.6
		m.em(Vector3(cos(a) * 0.1, 0, sin(a) * 0.1), Vector3(sin(a) * 18, a * 50, -cos(a) * 18)).cilindro(0.045, 0.0, 0.42 + (i % 2) * 0.16, 3, Color.WHITE)
	var malha := m.pronta()
	malha.surface_set_material(0, null)
	for k in def.tufos.size():
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = malha
		var pts: Array[Vector3] = []
		for i in 420:
			var p := Vector2(randf_range(-0.46, 0.46), randf_range(-0.46, 0.46)) * tam
			if livre(p, -0.4): pts.append(no_chao(p))
		mm.instance_count = pts.size()
		for i in pts.size():
			mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, randf() * TAU).scaled(Vector3.ONE * randf_range(0.6, 1.3)), pts[i]))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = Malha.material_novo(0.0, {"tom": Color(def.tufos[k]), "vento": 0.16})
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)

## Montanhas ao fundo: fecham o mapa sem parede invisível à vista.
func _serra() -> void:
	var m := Malha.new()
	m.varia = 0.08
	var c1 := Color(def.chao[2]).lerp(Color(def.ceu[1]), 0.3)
	for i in 34:
		var a := TAU * i / 34
		var r := tam * (0.56 + 0.06 * sin(i * 2.7))
		var h := 12.0 + 9.0 * absf(sin(i * 1.9 + 1.0))
		m.em(Vector3(cos(a) * r, -2.0, sin(a) * r), Vector3(0, i * 37, 0), Vector3(tam * 0.1, h * 0.72, tam * 0.08)).bola(1.0, 8, 5, c1.darkened(0.06 * (i % 3)), 0.17, i)
	var mi := m.no(self)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _runa(r: Dictionary, i: int) -> void:
	var p := Dados.v2(r.pos)
	var n := Node3D.new()
	add_child(n)
	n.position = no_chao(p)
	n.rotation.y = i * 1.3
	var m := Malha.new()
	m.tex("mercurio_pedra_marco-gravado", 0.5)
	m.em(Vector3(0, 0.7, 0), Vector3(-6, 0, 4)).caixa(Vector3(1.0, 1.7, 0.35), Color("#b8ae9c"), 0.8)
	m.no(n)
	# Meia runa: glifo cortado ao meio, gerado do próprio nome da palavra.
	var g := Malha.new()
	var h := absi(hash(r.runa))
	var lado := 1.0 if i % 2 == 0 else -1.0
	for k in 4:
		var bit := (h >> (k * 3)) % 8
		g.em(Vector3((0.05 + (bit % 3) * 0.09) * lado, 0.5 + k * 0.17, 0.2 - k * 0.018), Vector3(0, 0, bit * 25)).caixa(Vector3(0.05, 0.24, 0.05), Color.WHITE)
	var gm := g.no(n)
	gm.material_override = Malha.brilhante(Color("#ffd98a"))
	var marca := "%s_runa_%d" % [id, i]
	Interagivel.criar(n, Vector3(0, 0, 0.5), "Passar a mão na inscrição", func() -> void:
		Jogo.avisar(Magia.achar_metade(r.runa, marca), Color("#ffe9a8"))
		gm.material_override = Malha.brilhante(Color("#8a8070")), 2.0)
	_ocupado.append([p, 2.0])

func _passagem(p: Dictionary) -> void:
	var dest: Dictionary = Dados.mundos[p.destino]
	var pos := Dados.v2(p.pos)
	var n := Node3D.new()
	add_child(n)
	n.position = no_chao(pos)
	n.rotation.y = atan2(-pos.x, -pos.y)
	var m := Malha.new()
	var pedra := Color("#cfc4ae")
	m.tex("gaia_pedra_cinza-quente", 0.8)
	for s: float in [-1, 1]:
		m.em(Vector3(1.7 * s, 0, 0)).caixa(Vector3(1.1, 0.6, 1.1), pedra.darkened(0.1))
		m.em(Vector3(1.7 * s, 1.9, 0), Vector3(0, 0, -s * 3)).caixa(Vector3(0.75, 3.6, 0.7), pedra, 0.8)
		m.em(Vector3(1.7 * s, 2.6, 0.36)).caixa(Vector3(0.3, 0.3, 0.1), Color(dest.paleta[0]))
	m.em(Vector3(0, 3.8, 0)).caixa(Vector3(4.6, 0.6, 0.9), pedra, 0.94)
	m.em(Vector3(0, 4.3, 0)).bola(0.45, 7, 5, Color(dest.paleta[1]))
	# Gravura no arco: martelo sobre sandália alada (Gaia) — a pista está na pedra.
	m.em(Vector3(-0.2, 3.8, 0.47)).caixa(Vector3(0.5, 0.16, 0.06), Color(dest.paleta[0]))
	m.em(Vector3(-0.2, 3.68, 0.47)).caixa(Vector3(0.1, 0.36, 0.06), Color(dest.paleta[0]))
	m.no(n)
	Estruturas.parede(n, Vector3(1.7, 1.5, 0), Vector3(0.8, 3, 0.8))
	Estruturas.parede(n, Vector3(-1.7, 1.5, 0), Vector3(0.8, 3, 0.8))
	var veu := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(2.7, 3.4)
	veu.mesh = q
	veu.position = Vector3(0, 1.8, 0)
	veu.material_override = Malha.brilhante(Color(dest.paleta[0]), 0.45)
	veu.set_script(null)
	n.add_child(veu)
	veu.name = "Veu"
	veu.visible = _aberta(p)
	n.set_meta("passagem", p)
	n.add_to_group("passagem")
	Interagivel.criar(n, Vector3(0, 0, 0.4), func() -> String: return "Atravessar" if _aberta(p) else "Tocar o arco de pedra", func() -> void: _atravessar(p), 2.3)
	_ocupado.append([pos, 5.0])

func _aberta(p: Dictionary) -> bool:
	var r: String = p.requisito
	if r == "": return true
	if r == "primeira_forja": return float(Jogo.d.contadores.get("pecas_forjadas", 0)) >= 1
	if r.begins_with("boss:"): return Jogo.d.bosses.has(r.substr(5))
	return false

func _atravessar(p: Dictionary) -> void:
	if not _aberta(p):
		Som.tocar("nao")
		Jogo.avisar("A pedra está fria. Há um martelo gravado no alto, ainda sem brilho." if p.requisito == "primeira_forja" else "A pedra vibra, mas não cede. Algo no monte ainda respira.")
		return
	if not Dados.mundos[p.destino].implementado:
		Som.tocar("magia", 0.6)
		Jogo.avisar("Do outro lado há cheiro de rosas e brilho de cobre. O chão de lá ainda não existe.", Color(Dados.mundos[p.destino].paleta[0]).lightened(0.3))
		return
	Jogo.principal.trocar_mundo(p.destino)

# ---------------------------------------------------------------- céu
func _ceu() -> void:
	sol = DirectionalLight3D.new()
	sol.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sol.directional_shadow_max_distance = 42.0
	sol.shadow_bias = 0.06
	sol.shadow_normal_bias = 1.6
	add_child(sol)
	ceu = ProceduralSkyMaterial.new()
	ceu.sun_angle_max = 8.0
	ceu.sky_curve = 0.22
	var s := Sky.new()
	s.sky_material = ceu
	s.radiance_size = Sky.RADIANCE_SIZE_32
	s.process_mode = Sky.PROCESS_MODE_QUALITY
	amb = Environment.new()
	amb.background_mode = Environment.BG_SKY
	amb.sky = s
	amb.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	amb.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	amb.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	amb.fog_enabled = true
	amb.fog_mode = Environment.FOG_MODE_DEPTH
	amb.fog_depth_begin = 45.0
	amb.fog_depth_end = 170.0
	amb.fog_density = 0.75
	amb.fog_sky_affect = 0.0
	var we := WorldEnvironment.new()
	we.environment = amb
	add_child(we)
	if str(def.poeira) != "":
		poeira = Efeitos.rastro_continuo(Color(def.poeira), 46, 3.2, 1.0, 0.07, 0.0)
		poeira.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		poeira.emission_box_extents = Vector3(15, 3.5, 13)
		poeira.direction = Vector3(1, 0.05, 0.25)
		poeira.spread = 8.0
		poeira.initial_velocity_min = 4.5
		poeira.initial_velocity_max = 8.0
		add_child(poeira)
	aplicar_opcoes()

func aplicar_opcoes() -> void:
	sol.shadow_enabled = Jogo.opcoes.sombras
	_pintar_ceu()

func _pintar_ceu() -> void:
	var h := float(Jogo.d.hora)
	var s := Jogo.forca_do_sol()
	var dia := smoothstep(-0.12, 0.3, s)
	var crep := clampf(1.0 - absf(s - 0.05) * 3.6, 0.0, 1.0)
	var topo := Color("#0d1230").lerp(Color(def.ceu[0]), dia)
	var hor := Color("#2a3058").lerp(Color(def.ceu[1]), dia).lerp(Color("#ff8a50"), crep * 0.55)
	ceu.sky_top_color = topo
	ceu.sky_horizon_color = hor
	ceu.ground_horizon_color = hor
	ceu.ground_bottom_color = hor.darkened(0.25)
	amb.fog_light_color = hor
	amb.ambient_light_color = Color("#5a68a8").lerp(Color("#d8dcf0").lerp(Color(def.ceu[1]), 0.35), dia)
	amb.ambient_light_energy = lerpf(0.20, 0.27, dia) + crep * 0.06
	# De dia o Sol, à noite a Lua: a mesma luz troca de papel no horizonte.
	var ang := (h - 6.0) / 12.0 * PI if s >= 0.0 else fposmod(h - 18.0, 24.0) / 12.0 * PI
	var elev := maxf(sin(ang), 0.22)
	var dir := Vector3(cos(ang), -elev * -1.0, 0.45).normalized()
	sol.look_at_from_position(dir * 10.0, Vector3.ZERO)
	sol.light_color = Color("#9ab0ff") if s < 0.0 else Color(def.sol).lerp(Color("#ff9a50"), crep * 0.7)
	# O renderizador móvel soma a luz com sombra já em sRGB; sem sombra, em linear.
	# Os fatores diferentes deixam a cena com o mesmo brilho nos dois casos.
	if _mat_liquido: _mat_liquido.set_shader_parameter("luz", Color("#46507e").lerp(Color.WHITE, dia))
	sol.light_energy = lerpf(0.13, 0.30, dia) * lerpf(0.7, 1.0, smoothstep(0.0, 0.07, absf(s))) * (1.0 if sol.shadow_enabled else 2.4)

func _process(delta: float) -> void:
	Jogo.avancar_tempo(delta)
	_t -= delta
	if _t <= 0.0:
		_t = 0.5
		_pintar_ceu()
		for n in get_tree().get_nodes_in_group("passagem"):
			n.get_node("Veu").visible = _aberta(n.get_meta("passagem"))
		for g: Dictionary in _mobs:
			for i in range(g.falta.size() - 1, -1, -1):
				g.falta[i] -= 0.5
				if g.falta[i] <= 0.0:
					g.falta.remove_at(i)
					_nascer_mob(g)
	if poeira and is_instance_valid(Jogo.jogador):
		poeira.global_position = Jogo.jogador.global_position + Vector3(-9, 2.5, 0)
