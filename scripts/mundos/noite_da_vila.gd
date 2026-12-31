class_name NoiteDaVila
## Vila de Gaia com cara de conto escuro: calçada de pedra na rua, tocha na beira e uma torre torta de telhado pontudo.
## Enfeite do projeto, em poucas malhas: a calçada inteira é uma chamada de desenho, as tochas são outra.

const CENTRO := Vector2(42, -22)
const TORRE := Vector2(63, -36)
const TOCHAS := [[28.4, -7.0], [30.2, -15.6], [36.6, -15.2], [36.2, -21.6], [46.6, -26.6], [54.0, -29.2]]

static func erguer(m: Mundo) -> void:
	_calcada(m); _torre(m)
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = tocha(); mm.instance_count = TOCHAS.size()
	var no := Node3D.new(); m.add_child(no)
	for i in TOCHAS.size():
		var p := m.no_chao(Vector2(TOCHAS[i][0], TOCHAS[i][1])); mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, i * 1.7), p))
		m.ambiente.acender(no, p + Vector3(0, 1.95, 0), Color("#ff9a3c"), 0.0, 1.5, 9.5, 1.0, 1.0); Estruturas.parede(no, p + Vector3(0, 0.8, 0), Vector3(0.22, 1.7, 0.22))
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = Malha.material(); mi.visibility_range_end = 75.0; m.add_child(mi)

static func tocha() -> Mesh:
	return Malha.guardada("tocha_da_vila", func() -> Mesh:
		var m := Malha.new(); m.varia = 0.05; m.tex("gaia_madeira_casa", 0.6)
		m.em(Vector3(0, -0.1, 0), Vector3(3, 0, -2)).cilindro(0.075, 0.055, 1.75, 6, Color("#6a4630")); m.tex()
		for k in 4: m.em(Vector3(cos(k * PI / 2) * 0.10, 1.62, sin(k * PI / 2) * 0.10), Vector3(sin(k * PI / 2) * 16, 0, -cos(k * PI / 2) * 16)).cilindro(0.016, 0.016, 0.26, 4, Color("#3a3440"))
		m.em(Vector3(0, 1.60, 0)).tubo(0.07, 0.15, 0.12, 7, Color("#3a3440")); m.brasa()
		m.em(Vector3(0, 1.72, 0)).tubo(0.10, 0.12, 0.10, 6, Color("#ff7a1c")); m.em(Vector3(0.01, 1.82, 0)).cilindro(0.11, 0.0, 0.34, 6, Color("#ffb23c")); m.em(Vector3(-0.02, 1.80, 0.02)).cilindro(0.06, 0.0, 0.24, 5, Color("#fff0a0"))
		return m.pronta())

## Pedras chatas, tortas e gastas ao longo da rua, mais juntas no meio da vila e ralas na chegada.
static func _calcada(m: Mundo) -> void:
	var r := RandomNumberGenerator.new(); r.seed = 77; var ts: Array[Transform3D] = []; var cs: Array[Color] = []
	for e: Array in m.def.estradas:
		var a := Vector2(e[0], e[1]); var b := Vector2(e[2], e[3]); var u := (b - a).normalized(); var l := Vector2(-u.y, u.x); var q := 0.0; var fila := 0
		while q < a.distance_to(b):
			var c := a + u * q; var perto := 1.0 - smoothstep(18.0, 31.0, c.distance_to(CENTRO)); var n := int(float(e[4]) / 0.52)
			if perto > 0.0:
				for i in n:
					if r.randf() > 0.35 + 0.62 * perto: continue
					var p := c + l * ((i - (n - 1) * 0.5) * 0.52 + (0.26 if fila % 2 else 0.0) + r.randf_range(-0.07, 0.07)) + u * r.randf_range(-0.07, 0.07)
					ts.append(Transform3D(Basis.from_euler(Vector3(r.randf_range(-0.05, 0.05), r.randf() * TAU, r.randf_range(-0.05, 0.05))).scaled(Vector3(r.randf_range(0.24, 0.31), 1.0, r.randf_range(0.21, 0.27))), m.no_chao(p, -0.015))); cs.append(Color("#ffffff").lerp(Color("#a89cb8"), r.randf()))
			q += 0.47; fila += 1
	if ts.is_empty(): return
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true
	mm.mesh = Malha.guardada("pedra_de_rua", func() -> Mesh:
		var g := Malha.new(); g.varia = 0.08; g.em(Vector3.ZERO).cilindro(1.0, 0.80, 0.08, 6, Color("#c4bccb")); return g.pronta())
	mm.instance_count = ts.size()
	for i in ts.size(): mm.set_instance_transform(i, ts[i]); mm.set_instance_color(i, cs[i])
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = Malha.material(); mi.visibility_range_end = 60.0; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.add_child(mi)

static func malha_torre() -> Mesh:
	return Malha.guardada("torre_torta", func() -> Mesh:
		var m := Malha.new(); m.varia = 0.05; var pedra := Color("#8c8494"); var eixo := func(y: float) -> Vector3: return Vector3(0.0036 * y * y, y, -0.0016 * y * y)
		m.tex("gaia_pedra_cinza-quente", 0.75)
		for i in 7: m.em(eixo.call(i * 1.85) + Vector3.DOWN * 0.3, Vector3(-0.5 * i, i * 14, -1.4 * i)).cilindro(2.25 - i * 0.15, 2.12 - i * 0.15, 2.0, 9, pedra.darkened(0.06 * (i % 2)))
		m.tex("gaia_madeira_casa", 0.6); m.em(eixo.call(12.9), Vector3(-3, 20, -10)).cilindro(1.25, 2.05, 0.7, 9, Color("#6a4630")); m.em(eixo.call(13.5), Vector3(-3, 20, -10)).cilindro(1.95, 1.85, 1.9, 9, Color("#b8a08a"))
		m.tex("gaia_telhado_telha-barro", 0.9); m.em(eixo.call(15.3) + Vector3(0.1, 0, 0), Vector3(-4, 20, -12)).cilindro(2.7, 1.25, 1.7, 9, Color("#6a3f8c")); m.em(eixo.call(16.9) + Vector3(0.42, 0, -0.1), Vector3(-6, 20, -17)).cilindro(1.28, 0.42, 2.4, 9, Color("#74469a")); m.em(eixo.call(19.1) + Vector3(1.12, 0, -0.35), Vector3(-9, 20, -28)).cilindro(0.44, 0.0, 2.5, 8, Color("#8250aa"))
		m.tex(); m.em(Vector3(0, 0.95, 2.12), Vector3(-2, 0, 0)).caixa(Vector3(1.15, 2.1, 0.28), Color("#4a2e20")); m.brasa()
		for q: Array in [[3.9, 20.0, 0.5], [6.6, -35.0, 0.42], [9.4, 48.0, 0.42], [14.4, 5.0, 0.6], [14.4, 80.0, 0.55], [14.4, -70.0, 0.55]]:
			var d := Basis(Vector3.UP, deg_to_rad(q[1])) * Vector3(0, 0, (2.2 - float(q[0]) * 0.080) if q[0] < 12.0 else 1.86); m.em(eixo.call(q[0]) + d, Vector3(0, q[1], 0)).caixa(Vector3(float(q[2]), float(q[2]) * 1.7, 0.10), Color("#ffb64a"))
		return m.pronta())

static func _torre(m: Mundo) -> void:
	var n := Node3D.new(); m.add_child(n); n.position = m.no_chao(TORRE); n.rotation.y = atan2(CENTRO.x - TORRE.x, CENTRO.y - TORRE.y)
	var mi := MeshInstance3D.new(); mi.mesh = malha_torre(); mi.material_override = Malha.material(); n.add_child(mi); m.chao.sombra(TORRE, 3.2, 1.0)
	Estruturas.parede(n, Vector3(0, 3.0, 0), Vector3(3.8, 6.4, 3.8))
	m.ambiente.acender(n, Vector3(0.5, 14.4, 3.4), Color("#ffae50"), 0.3, 1.6, 13.0, 0.4, 2.2); m.ambiente.acender(n, Vector3(0, 2.6, 3.2), Color("#ff9a3c"), 0.2, 1.2, 8.0, 0.8, 0.0)
