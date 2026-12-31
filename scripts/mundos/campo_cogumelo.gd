class_name CampoCogumelo
extends Node3D
## O campo dos cogumelos, em Gaia: chapéus altos como casa, três deles moradia de duende com janela acesa, névoa roxa
## e verde rente ao chão, esporo subindo. Quem entra vê o céu escurecer para o roxo, a qualquer hora do dia.

const CORES := [["#8a3ae0", "#d8c8f0"], ["#2a9ae0", "#d0e4e8"], ["#e0508a", "#f0d8d0"], ["#3ac08a", "#dcecd0"]]
var raio := 18.0
var _esporos: CPUParticles3D
var _nevoa: Array[CPUParticles3D] = []

static func centro(m: Mundo) -> Vector2: return Dados.v2(m.def.campo_cogumelo.pos)

static func erguer(m: Mundo) -> void:
	var c := CampoCogumelo.new(); c.raio = float(m.def.campo_cogumelo.raio); c.name = "CampoCogumelo"; m.add_child(c); c.position = m.no_chao(centro(m)); c._montar(m)

## Chapéu gigante: talo grosso e torto, saia de brasa por baixo, pinta que acende. v escolhe a cor.
static func gigante(v: int) -> Mesh:
	return Malha.guardada("cogumelao_%d" % v, func() -> Mesh:
		var m := Malha.new(); m.varia = 0.05; var c := Color(CORES[v][0]); var t := Color(CORES[v][1]); var tomba := Vector3(0.10, 0, -0.06) * (1.0 + 0.4 * v)
		# Talo inteiriço: anéis ligados um no outro, subindo numa curva só.
		var ant := Vector3(0, -0.15, 0); var ra := 0.42; var lados := 11
		m.tex("gaia_parede_reboco-creme", 0.8).em(Vector3.ZERO)
		for q in 7:
			var u := (q + 1) / 7.0; var o := Vector3(sin(u * 1.6) * tomba.x * 2.2, -0.15 + u * 2.25, sin(u * 1.6) * tomba.z * 2.2); var rb: float = [0.29, 0.235, 0.205, 0.19, 0.185, 0.20, 0.25][q]
			for k in lados:
				var a0 := TAU * k / lados; var a1 := TAU * (k + 1) / lados; var d0 := Vector3(cos(a0), 0, sin(a0)); var d1 := Vector3(cos(a1), 0, sin(a1))
				m.quad(ant + d0 * ra, ant + d1 * ra, o + d1 * rb, o + d0 * rb, t.darkened(0.20 - 0.03 * q + 0.05 * (k % 2)), (ant + o) * 0.5)
			ant = o; ra = rb
		m.tex().em(ant + Vector3(0, -0.42, 0)).tubo(0.40, 0.21, 0.10, 11, t.lightened(0.1))
		m.brasa().em(ant).tubo(1.12, 0.20, 0.13, 14, c.lightened(0.28)); m.tex("gaia_parede_reboco-creme", 1.0)
		m.em(ant).tubo(1.15, 1.10, 0.15, 14, c.darkened(0.18)); m.em(ant + Vector3(0, 0.15, 0)).tubo(1.10, 0.86, 0.28, 14, c); m.em(ant + Vector3(0, 0.43, 0)).tubo(0.86, 0.46, 0.24, 14, c.lightened(0.06)); m.em(ant + Vector3(0, 0.67, 0)).tubo(0.46, 0.0, 0.13, 14, c.lightened(0.14))
		m.brasa()
		for i in 15:
			var a := i * 2.399; var u := sqrt((i + 0.7) / 15.0); var y := lerpf(0.76, 0.20, pow(u, 1.8)); var r := lerpf(0.12, 1.08, u)
			m.em(ant + Vector3(cos(a) * r, y, sin(a) * r), Vector3(0, -rad_to_deg(a), -lerpf(10, 62, u)), Vector3(1, 0.35, 1)).bola(0.12 - 0.03 * (i % 3), 7, 3, c.lightened(0.6))
		return m.pronta())

## Porta redonda, janela quente e chaminé, encostadas no talo.
static func casinha() -> Mesh:
	return Malha.guardada("cogumelo_casa", func() -> Mesh:
		var m := Malha.new(); m.varia = 0.04
		m.em(Vector3(0, 0.26, 0.335), Vector3(90, 0, 0)).cilindro(0.17, 0.17, 0.06, 10, Color("#6a3e24")); m.em(Vector3(0, 0.10, 0.335)).caixa(Vector3(0.34, 0.30, 0.06), Color("#6a3e24")); m.em(Vector3(0.09, 0.22, 0.375)).bola(0.022, 5, 3, Color("#e0b050"))
		for k in 3: m.em(Vector3(0.05 * sin(k * 2.0), -0.10 + k * 0.012, 0.48 + k * 0.17)).cilindro(0.12, 0.11, 0.05, 7, Color("#a89a90"))
		m.brasa(); m.em(Vector3(0.17, 0.72, 0.20), Vector3(90, 40, 0)).cilindro(0.085, 0.085, 0.05, 9, Color("#ffb850")); m.em(Vector3(-0.18, 0.86, 0.15), Vector3(90, -45, 0)).cilindro(0.065, 0.065, 0.05, 9, Color("#ffb850")); m.tex()
		for q: Array in [[Vector3(0.18, 0.72, 0.215), 40.0], [Vector3(-0.19, 0.86, 0.165), -45.0]]: m.em(q[0], Vector3(0, q[1], 0)).caixa(Vector3(0.17, 0.018, 0.06), Color("#5a3420")); m.em(q[0], Vector3(0, q[1], 0)).caixa(Vector3(0.018, 0.17, 0.06), Color("#5a3420"))
		m.em(Vector3(-0.12, 0.05, 0.60)).cilindro(0.02, 0.02, 0.55, 5, Color("#5a3420")); m.brasa().em(Vector3(-0.12, 0.62, 0.60)).bola(0.05, 6, 4, Color("#ffc060"))
		return m.pronta())

func _montar(m: Mundo) -> void:
	var c := centro(m); var r := RandomNumberGenerator.new(); r.seed = 420
	var postos: Array = []
	for i in 13:
		var casa := i < 3; var a := i * 2.399 + 0.5; var d: float = [8.5, 10.0, 9.0][i] if casa else lerpf(5.0, raio - 1.0, sqrt((i - 2) / 10.0)); var p := c + Vector2.from_angle(a) * d
		var e: float = [3.0, 2.6, 3.4][i] if casa else r.randf_range(1.4, 3.9)
		if postos.any(func(q: Array) -> bool: return p.distance_to(q[0]) < 1.3 * (e + float(q[1])) * 0.62): continue
		postos.append([p, e])
		var n := Node3D.new(); add_child(n); n.position = m.no_chao(p) - position; n.rotation.y = atan2(c.x - p.x, c.y - p.y) if casa else r.randf() * TAU
		var v := i % 4; var mi := MeshInstance3D.new(); mi.mesh = gigante(v); mi.material_override = Malha.material(); mi.scale = Vector3.ONE * e; mi.visibility_range_end = 110.0; n.add_child(mi)
		Estruturas.parede(n, Vector3(0, e * 1.0, 0), Vector3(e * 0.55, e * 2.0, e * 0.55)); m.solidos.append([p, e * 0.3, self]); m.chao.sombra(p, e * 0.5, 1.0)
		if casa:
			var h := MeshInstance3D.new(); h.mesh = casinha(); h.material_override = Malha.material(); h.scale = Vector3.ONE * e; h.visibility_range_end = 70.0; h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.add_child(h)
			m.ambiente.acender(n, Vector3(-0.12, 0.62, 0.9) * e, Color("#ffb060"), 1.0, 1.6, 10.0, 1.0, 0.9)
		elif i % 2 == 1: m.ambiente.acender(n, Vector3(0, e * 1.7, e * 0.8), Color(CORES[v][0]).lightened(0.3), 0.7, 1.7, 12.0, 0.0, 0.0)
	# Os pequenos, todos numa chamada só por cor.
	for v in 2:
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = Malha.guardada("campo_cogumelinho_%d" % v, func() -> Mesh: return Natureza.planta(v, "cogumelo_sonho", [Color("#cfc4e6"), Color("#a24cff"), Color("#3aa4ff")] if v == 0 else [Color("#dcecd0"), Color("#3ac08a"), Color("#e0508a")])); mm.instance_count = 34
		for i in 34:
			var p := c + Vector2.from_angle(r.randf() * TAU) * sqrt(r.randf()) * raio
			mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * r.randf_range(0.7, 1.9)), m.no_chao(p) - position))
		var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = Malha.material(); mi.visibility_range_end = 60.0; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi)
	# Colheita: sonho, cogumelo comum e erva-risonha.
	for i in 14:
		var p := c + Vector2.from_angle(i * 2.399 + 1.1) * lerpf(3.5, raio, i / 13.0)
		if not postos.any(func(q: Array) -> bool: return p.distance_to(q[0]) < float(q[1]) * 0.6): m._fincar(["erva_risonha", "cogumelo_sonho", "erva_risonha", "cogumelo"][i % 4], p, i * 37)
	var de := Dados.v2(m.def.campo_cogumelo.chega); var ate := c + (de - c).normalized() * 4.0; var lado := (ate - de).orthogonal().normalized()
	for i in 6: m.chao.gasta(de.lerp(ate, i / 6.0) + lado * sin(i / 6.0 * PI) * 3.0, de.lerp(ate, (i + 1) / 6.0) + lado * sin((i + 1) / 6.0 * PI) * 3.0, 2.0, 0.85)
	m.chao.gasta(c, c + Vector2(0.1, 0), 6.5, 0.5)
	_ar_do_campo()

func _ar_do_campo() -> void:
	var q := int(Jogo.grafico.particulas)
	_esporos = CPUParticles3D.new(); var b := BoxMesh.new(); b.size = Vector3.ONE * 0.05; _esporos.mesh = b
	var mt := StandardMaterial3D.new(); mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mt.vertex_color_use_as_albedo = true; _esporos.material_override = mt
	_esporos.amount = [16, 36, 60][q]; _esporos.lifetime = 5.0; _esporos.preprocess = 5.0; _esporos.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; _esporos.emission_box_extents = Vector3(raio * 0.8, 0.4, raio * 0.8)
	_esporos.direction = Vector3.UP; _esporos.spread = 40.0; _esporos.initial_velocity_min = 0.3; _esporos.initial_velocity_max = 0.8; _esporos.gravity = Vector3(0.05, 0.06, 0.0); _esporos.scale_amount_min = 0.5; _esporos.scale_amount_max = 1.3
	var g := Gradient.new(); g.set_color(0, Color("#d0a0ff")); g.set_color(1, Color("#a0ffc8")); _esporos.color_initial_ramp = g; _esporos.position.y = 0.4; add_child(_esporos)
	for k in 2 if q > 0 else 1:
		var n := CPUParticles3D.new(); var qm := QuadMesh.new(); qm.size = Vector2(7.5, 1.9); n.mesh = qm; n.material_override = Nuvem.tinta(Color("#8a4ad8") if k == 0 else Color("#3aa878"))
		n.amount = [6, 9, 13][q]; n.lifetime = 9.0; n.preprocess = 9.0; n.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; n.emission_box_extents = Vector3(raio * 0.85, 0.2, raio * 0.85); n.direction = Vector3(1, 0, 0.3); n.spread = 180.0; n.initial_velocity_min = 0.1; n.initial_velocity_max = 0.35; n.gravity = Vector3.ZERO
		var cr := Gradient.new(); cr.set_color(0, Color(1, 1, 1, 0)); cr.set_color(1, Color(1, 1, 1, 0)); cr.add_point(0.35, Color(1, 1, 1, 0.75)); cr.add_point(0.65, Color(1, 1, 1, 0.75)); n.color_ramp = cr
		n.position.y = 0.95; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(n); _nevoa.append(n)

func vivo() -> bool: return true      # os chapéus barram bicho em investida, como árvore

func _process(_delta: float) -> void:
	var j: Jogador = Jogo.jogador
	if not is_instance_valid(j): return
	var d := Vector2(j.global_position.x - global_position.x, j.global_position.z - global_position.z).length()
	var perto := d < raio + 34.0
	if _esporos.visible != perto:
		for n: CPUParticles3D in [_esporos] + _nevoa: n.visible = perto; n.emitting = perto
	Ambiente.campo = smoothstep(raio + 13.0, raio - 5.0, d) if get_parent() == Jogo.mundo and Jogo.mundo.sala == null else 0.0
	if Ambiente.campo > 0.6 and not Jogo.d.marcas.has("campo_cogumelo"):
		Jogo.d.marcas["campo_cogumelo"] = true; Jogo.avisar("Campo dos Chapéus", Color("#c9a0ff"))
		Caderno.anotar("lugar", "campo_cogumelo", "Campo dos Chapéus, em Gaia: cogumelo do tamanho de casa, céu roxo a qualquer hora e duendes que moram dentro. Cuidado com os que têm pernas.")

func _exit_tree() -> void: Ambiente.campo = 0.0
