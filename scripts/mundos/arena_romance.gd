class_name ArenaRomance
extends Node3D
## A beira do lago onde a Sombra Romântica dança: árvores de coração em roda, doces fincados na relva, a cidade grega
## acesa do outro lado da água, pétala caindo e, na luta, luz rosa de um lado e verde do outro.
## Só enfeite e luz: nada aqui muda a regra da luta. Some da conta quando o jogador está longe.

const ROXO := Color("#c86ab0")
var dono: Romantico
var _rosa: OmniLight3D
var _verde: OmniLight3D
var _chuva: CPUParticles3D
var _k := 0.0

static func erguer(d: Romantico, c: Vector3) -> ArenaRomance:
	for a in Jogo.mundo.get_children(): if a is ArenaRomance: a.dono = d; return a
	var n := ArenaRomance.new(); n.dono = d; Jogo.mundo.add_child(n); n.position = c; n._montar()
	return n

func _livre(p: Vector2, folga: float) -> bool:
	var m: Mundo = Jogo.mundo
	if m.def.has("aguas") and Agua.margem(m.def, p) < folga or m._na_estrada(p): return false
	for o: Array in m._ocupado: if p.distance_to(o[0]) < float(o[1]) + folga * 0.6: return false
	return true

func _montar() -> void:
	var c := Vector2(position.x, position.z); var r := RandomNumberGenerator.new(); r.seed = 214
	for i in 11:
		var p := c + Vector2.from_angle(i * TAU / 11.0 + 0.2) * r.randf_range(20.5, 24.0)
		if not _livre(p, 2.0): continue
		var mi := MeshInstance3D.new(); var v := i % 3
		mi.mesh = Malha.guardada("arena_coracao_%d" % v, func() -> Mesh: return Natureza.arvore_coracao(v))
		mi.material_override = Malha.guardado("vento_copa", func() -> Material: return Malha.material_novo(0.0, {"vento": 0.016}))
		add_child(mi); mi.position = _chao(p); mi.rotation.y = atan2(c.x - p.x, c.y - p.y); mi.visibility_range_end = 75.0
		Estruturas.parede(self, mi.position + Vector3.UP, Vector3(0.7, 2.4, 0.7))
	var m := Malha.new(); m.varia = 0.04
	for i in 26:
		var p := c + Vector2.from_angle(i * 2.399) * r.randf_range(12.5, 20.0)
		if _livre(p, 1.0): _doce(m, _chao(p), i, r)
	var doces := m.no(self); doces.visibility_range_end = 60.0; doces.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in 4:
		var p := c + Vector2.from_angle(i * TAU / 4.0 + 0.9) * 18.0
		if not _livre(p, 1.5): continue
		var n := Node3D.new(); add_child(n); n.position = _chao(p); n.rotation.y = i * 1.7; Venus.coluna(n, i % 2 == 1)
	_cidade()
	_chuva = CPUParticles3D.new(); var q := QuadMesh.new(); q.size = Vector2(0.13, 0.09); _chuva.mesh = q
	var mt := StandardMaterial3D.new(); mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mt.cull_mode = BaseMaterial3D.CULL_DISABLED; mt.vertex_color_use_as_albedo = true; _chuva.material_override = mt
	_chuva.amount = [24, 48, 80][int(Jogo.grafico.particulas)]; _chuva.lifetime = 6.0; _chuva.preprocess = 6.0; _chuva.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; _chuva.emission_box_extents = Vector3(17, 0.5, 17)
	_chuva.position.y = 7.0; _chuva.direction = Vector3(0.5, -1, 0.2); _chuva.initial_velocity_min = 0.8; _chuva.initial_velocity_max = 1.4; _chuva.gravity = Vector3(0.12, -0.05, 0.06)
	_chuva.particle_flag_rotate_y = false; _chuva.angle_max = 360.0; _chuva.angular_velocity_min = -160.0; _chuva.angular_velocity_max = 160.0
	var g := Gradient.new(); g.set_color(0, Color("#ff9ac0")); g.set_color(1, Color("#d8305e")); _chuva.color_initial_ramp = g; _chuva.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(_chuva)
	_rosa = _luz(Vector3(-7, 3.4, 5), Color("#ff5a9a")); _verde = _luz(Vector3(7, 3.0, -4), Color("#6aff9a"))

func _luz(p: Vector3, c: Color) -> OmniLight3D:
	var l := OmniLight3D.new(); l.light_color = c; l.omni_range = 17.0; l.omni_attenuation = 0.9; l.light_energy = 0.0; l.shadow_enabled = false; l.visible = false; add_child(l); l.position = p
	return l

func _chao(p: Vector2) -> Vector3: return Jogo.mundo.no_chao(p) - position

## Pirulito em espiral, bengala listrada, macaron e bala de goma.
func _doce(m: Malha, o: Vector3, i: int, r: RandomNumberGenerator) -> void:
	var gira := r.randf() * 360.0; var cores: Array = [["#ff6a9e", "#fff0f4"], ["#8fe0a0", "#fff6e0"], ["#c79aff", "#fff0ff"], ["#ffd06a", "#fff6e6"]][i % 4]
	var a := Color(cores[0]); var b := Color(cores[1])
	match i % 4:
		0, 2:
			var h := r.randf_range(1.0, 1.9); var raio := r.randf_range(0.34, 0.52)
			m.em(o + Vector3.DOWN * 0.1, Vector3(3, gira, 4)).cilindro(0.035, 0.03, h + 0.1, 5, Color("#fff6ea"))
			for k in 4: m.em(o + Vector3(0, h + raio * 0.8, 0), Vector3(90, gira, 0)).cilindro(raio * (1.0 - k * 0.24), raio * (1.0 - k * 0.24), 0.10 + k * 0.022, 12, a if k % 2 == 0 else b)
		1:
			for k in 9:
				var u := k / 8.0; var y := minf(u * 1.5, 1.05); var x := 0.0 if u < 0.7 else (1.0 - cos((u - 0.7) / 0.3 * PI)) * 0.19
				if u >= 0.7: y = 1.05 + sin((u - 0.7) / 0.3 * PI) * 0.20
				m.em(o + Basis(Vector3.UP, deg_to_rad(gira)) * Vector3(x, y - 0.05, 0), Vector3(0, gira, 0)).bola(0.085, 6, 4, a if k % 2 else b)
				if u < 0.7: m.em(o + Vector3(0, y - 0.05, 0), Vector3(0, gira, 0)).cilindro(0.075, 0.075, 0.18, 6, b if k % 2 else a)
		3:
			for k in 2:
				var y := 0.10 + k * 0.30
				m.em(o + Vector3(0.03 * k, y, 0)).cilindro(0.27, 0.25, 0.10, 10, a); m.em(o + Vector3(0.03 * k, y + 0.10, 0)).cilindro(0.23, 0.23, 0.05, 10, b); m.em(o + Vector3(0.03 * k, y + 0.15, 0)).cilindro(0.25, 0.20, 0.10, 10, a.lightened(0.08))

## Do outro lado do lago: templos, muro e escadaria, com janela quente. Uma malha só, de longe.
func _cidade() -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = Malha.guardada("arena_cidade_grega", func() -> Mesh:
		var m := Malha.new(); m.varia = 0.05; var r := RandomNumberGenerator.new(); r.seed = 9
		var pedra := Color("#e8c8cc"); var telha := Color("#b0586e")
		for i in 17:
			var x := (i - 8) * 3.1 + r.randf_range(-0.8, 0.8); var nivel := 5.4 * maxf(0.0, 1.0 - absf(i - 8) / 9.0); var l := r.randf_range(2.0, 3.3); var h := r.randf_range(2.0, 3.6); var z := r.randf_range(-2.5, 2.5)
			m.em(Vector3(x, nivel * 0.5 - 1.5, z)).caixa(Vector3(l + 1.4, nivel + 3.0, 4.6), pedra.darkened(0.30)); m.em(Vector3(x, nivel + h * 0.5, z)).caixa(Vector3(l, h, 2.6), pedra.darkened(0.10 * (i % 3)))
			m.em(Vector3(x, nivel + h, z)).prisma([[0.0, l * 0.56, 1.5, 0.05], [0.95, 0.06, 1.5, 0.05]], telha)
			if i % 3 == 2: for k in 4: m.em(Vector3(x - l * 0.42 + k * l * 0.28, nivel, z + 1.75)).cilindro(0.15, 0.12, h, 6, Color("#fff0ea"))
			m.brasa()
			for k in 2: m.em(Vector3(x - 0.45 + k * 0.9, nivel + h * 0.55, z + 1.32)).caixa(Vector3(0.32, 0.55, 0.06), Color("#ffc878"))
			m.tex()
		return m.pronta())
	mi.material_override = Malha.material(); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi)
	var c := Vector2(position.x, position.z); var p := c + Vector2(1.0, -0.62).normalized() * 47.0
	mi.position = _chao(p) + Vector3.DOWN * 0.4; mi.rotation.y = atan2(c.x - p.x, c.y - p.y); mi.visibility_range_end = 95.0

func _process(delta: float) -> void:
	var j: Jogador = Jogo.jogador
	if not is_instance_valid(j): return
	var d := j.global_position.distance_to(global_position)
	_chuva.visible = d < 42.0; _chuva.emitting = d < 42.0
	var briga := is_instance_valid(dono) and dono.vivo() and dono.modo != "espera"
	_k = move_toward(_k, (1.0 if briga else 0.30) if d < 42.0 else 0.0, delta * 0.7)
	for l: OmniLight3D in [_rosa, _verde]: l.visible = _k > 0.01 and int(Jogo.grafico.efeitos) > 0; l.light_energy = _k * 1.25
	var t := Time.get_ticks_msec() * 0.00035
	_rosa.position = Vector3(cos(t) * 8.0, 3.4, sin(t) * 8.0); _verde.position = Vector3(cos(t + PI) * 8.0, 3.0, sin(t + PI) * 8.0)
