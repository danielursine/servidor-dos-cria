class_name Efeitos
## Partículas e marcas curtas, todas de CPU e com poucas unidades.

static func _part(pos: Vector3, cor: Color, n: int, vida: float, vel: float, grav: float, tam: float, abertura := 180.0) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var m := BoxMesh.new()
	m.size = Vector3.ONE * tam
	p.mesh = m
	p.material_override = Malha.brilhante(cor)
	p.amount = n
	p.lifetime = vida
	p.one_shot = true
	p.explosiveness = 0.95
	p.spread = abertura
	p.direction = Vector3.UP
	p.initial_velocity_min = vel * 0.4
	p.initial_velocity_max = vel
	p.gravity = Vector3(0, -grav, 0)
	p.scale_amount_min = 0.4
	p.scale_amount_max = 1.2
	var c := Curve.new()
	c.add_point(Vector2(0, 1)); c.add_point(Vector2(1, 0))
	p.scale_amount_curve = c
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p

static func malha_coracao() -> Mesh:
	return Malha.guardada("coracao", func() -> Mesh:
		var m := Malha.new(); m.varia = 0.0
		m.em(Vector3.ZERO)
		var p := func(i: int) -> Vector3: var c := Natureza._coracao(TAU * i / 18.0) / 34.0; return Vector3(c.x, c.y, 0)
		for i in 18: m.tri(Vector3.ZERO, p.call(i), p.call(i + 1), Color.WHITE, Vector3(0, 0, -1))
		return m.pronta())

static func _de_frente(cor: Color, fica := false) -> StandardMaterial3D:
	return Malha.guardado("coracao%s%s" % [cor.to_html(), fica], func() -> Material:
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = cor; m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; m.billboard_keep_scale = true
		return m)

## Corações que sobem e somem.
static func coracoes(pos: Vector3, n := 7, cor := Color("#ff6f9c")) -> void:
	if quietos or not is_instance_valid(Jogo.mundo): return
	var p := _part(pos, cor, n, 1.0, 1.6, -1.2, 1.0, 70.0)
	p.mesh = malha_coracao()
	p.material_override = _de_frente(cor)
	p.scale_amount_min = 0.16; p.scale_amount_max = 0.34
	p.explosiveness = 0.7
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE; p.emission_sphere_radius = 0.35
	Jogo.mundo.add_child(p)
	p.global_position = pos
	p.emitting = true
	p.finished.connect(p.queue_free)

## Coração preso em cima de alguém. Devolve o nó: quem chamou encolhe e apaga.
static func coracao(pai: Node3D, alto: float, tam: float) -> MeshInstance3D:
	var q := Node3D.new(); pai.add_child(q); q.position.y = alto; q.scale = Vector3.ONE * tam
	var mi := MeshInstance3D.new()
	mi.mesh = malha_coracao(); mi.material_override = _de_frente(Color("#ff5f92"))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	q.add_child(mi)
	return mi

static var quietos := false        ## forja em modo leve: nenhum estouro
static var _folga: Array = []        ## partículas que já terminaram, prontas para outro estouro
const MAX_ESTOUROS := 14             ## além disso, reaproveita o mais antigo em vez de criar

## Estouro curto. Nada é criado se houver um de folga: reaproveita o nó, só troca cor, conta e força.
static func estouro(pos: Vector3, cor: Color, n := 10, vel := 4.0, tam := 0.09, grav := 9.0, pai: Node = null) -> void:
	if quietos: return
	var onde: Node = pai if pai else Jogo.mundo
	if not is_instance_valid(onde): return
	n = maxi(1, int(n * [0.5, 0.75, 1.0][int(Jogo.grafico.particulas)]))
	_folga = _folga.filter(func(x: Variant) -> bool: return is_instance_valid(x))
	var meus: Array = _folga.filter(func(x: CPUParticles3D) -> bool: return x.get_parent() == onde)
	var p: CPUParticles3D = null
	for x: CPUParticles3D in meus:
		if not x.emitting:
			p = x
			break
	if p == null and meus.size() >= MAX_ESTOUROS: p = meus[0]
	if p == null:
		p = _part(pos, cor, n, 0.55, vel, grav, 1.0)
		onde.add_child(p)
	else: _folga.erase(p)
	_folga.append(p)
	p.material_override = Malha.brilhante(cor)
	if p.amount != n: p.amount = n
	p.initial_velocity_min = vel * 0.4
	p.initial_velocity_max = vel
	p.gravity = Vector3(0, -grav, 0)
	p.scale_amount_min = 0.4 * tam
	p.scale_amount_max = 1.2 * tam
	p.global_position = pos
	p.restart()

## Auréola pintada presa a algo que brilha (magia, brasa). É o "bloom" sem passada de tela.
static func aureola(pai: Node3D, cor: Color, tam: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = Malha.guardada("aureola", func() -> Mesh: return QuadMesh.new())
	mi.material_override = Malha.guardado("aur" + cor.to_html(), func() -> ShaderMaterial:
		var m := ShaderMaterial.new()
		m.shader = load("res://recursos/sombreadores/halo.gdshader")
		m.set_shader_parameter("solto", true)
		m.set_shader_parameter("tinta", cor)
		return m)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.scale = Vector3.ONE * tam
	pai.add_child(mi)
	return mi

## Clarão de magia que cresce e some.
static func clarao(pos: Vector3, cor: Color, tam: float, tempo := 0.35) -> void:
	var mi := aureola(Jogo.mundo, cor, tam)
	mi.global_position = pos
	var tw := mi.create_tween()
	tw.tween_property(mi, "scale", Vector3.ONE * 0.02, tempo).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(mi.queue_free)

static var _numeros: Array = []

## Número de dano que salta e some. Doze no máximo; o mais velho é reaproveitado.
static func numero(pos: Vector3, valor: float, forte := false, cor := Color("#fff1cf")) -> void:
	if not is_instance_valid(Jogo.mundo) or valor < 0.5: return
	_numeros = _numeros.filter(func(x: Variant) -> bool: return is_instance_valid(x) and x.get_parent() == Jogo.mundo)
	var l: Label3D = null
	for x: Label3D in _numeros: if not x.visible: l = x; break
	if l == null and _numeros.size() >= 12: l = _numeros[0]
	if l == null:
		l = Label3D.new()
		l.font = load("res://recursos/fontes/alegreya-latin-700-normal.woff2")
		l.font_size = 72
		l.outline_modulate = Color("#24140c")
		l.outline_size = 20
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.no_depth_test = true
		Jogo.mundo.add_child(l)
	else: _numeros.erase(l)
	_numeros.append(l)
	if l.has_meta("tw") and (l.get_meta("tw") as Tween).is_valid(): (l.get_meta("tw") as Tween).kill()
	l.visible = true
	l.text = str(roundi(valor))
	l.modulate = cor
	l.outline_modulate = Color("#24140c")
	l.pixel_size = 0.0078 if forte else 0.0052
	l.global_position = pos + Vector3(randf_range(-0.25, 0.25), 0.1, randf_range(-0.25, 0.25))
	l.scale = Vector3.ONE * 0.4
	var tw := l.create_tween()
	l.set_meta("tw", tw)
	tw.tween_property(l, "scale", Vector3.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(l, "global_position:y", l.global_position.y + (1.0 if forte else 0.7), 0.75).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.25).set_delay(0.5)
	tw.parallel().tween_property(l, "outline_modulate:a", 0.0, 0.25).set_delay(0.5)
	tw.tween_callback(func() -> void: l.visible = false)

## Pedaço sólido que voa, quica uma vez e some: lasca de tronco, naco de pedra.
static func naco(malha: Mesh, pos: Vector3, vel: Vector3, tempo := 0.9, tam := 1.0) -> void:
	if not is_instance_valid(Jogo.mundo): return
	var mi := MeshInstance3D.new()
	mi.mesh = malha
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Jogo.mundo.add_child(mi)
	mi.global_position = pos
	mi.scale = Vector3.ONE * tam
	var chao: float = Jogo.mundo.altura(pos.x, pos.z) + 0.08
	var gira := Vector3(randf_range(-9, 9), randf_range(-9, 9), randf_range(-9, 9))
	var tw := mi.create_tween()
	tw.tween_method(func(t: float) -> void:
		var p := pos + vel * t + Vector3.DOWN * 7.0 * t * t
		if p.y < chao: p.y = chao + absf(sin((t - tempo * 0.6) * 9.0)) * 0.14 * (1.0 - t / tempo)
		mi.global_position = p
		mi.rotation = gira * minf(t, tempo * 0.7), 0.0, tempo, tempo)
	tw.tween_property(mi, "scale", Vector3.ONE * 0.01, 0.2)
	tw.tween_callback(mi.queue_free)

## Anel que cresce no chão: aviso de ataque em área ou onda.
static func anel(pos: Vector3, r: float, cor: Color, tempo: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 0.92; t.outer_radius = 1.0; t.rings = 24; t.ring_segments = 4
	mi.mesh = t
	mi.material_override = Malha.brilhante(cor, 0.8)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Jogo.mundo.add_child(mi)
	mi.global_position = pos + Vector3.UP * 0.08
	mi.scale = Vector3.ONE * 0.1
	var tw := mi.create_tween()
	tw.tween_property(mi, "scale", Vector3(r, 1, r), tempo)
	tw.tween_callback(mi.queue_free)
	return mi

## Vulto: cópia parada e transparente do corpo, na pose de agora, que se apaga. Serve a qualquer modelo.
static func fantasma(dono: Node3D, cor := Color("#cfe4ff"), tempo := 0.42, forca := 0.5) -> void:
	if not is_instance_valid(Jogo.mundo): return
	var f := Node3D.new()
	Jogo.mundo.add_child(f)
	var mt := StandardMaterial3D.new()
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mt.albedo_color = Color(cor, forca)
	var esqs := {}
	var n := 0
	for mi: MeshInstance3D in dono.find_children("*", "MeshInstance3D", true, false):
		if n >= 14 or mi.mesh == null or not mi.is_visible_in_tree() or mi.visibility_range_begin > 0.0 or mi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY: continue
		if mi.material_override is StandardMaterial3D: continue        # brilho, coração, bolha: não são corpo
		n += 1
		var c := MeshInstance3D.new()
		c.mesh = mi.mesh; c.material_override = mt; c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var e := mi.get_node_or_null(mi.skeleton) as Skeleton3D if mi.skin else null
		if e == null:
			f.add_child(c); c.global_transform = mi.global_transform
			continue
		if not esqs.has(e):
			var s := Skeleton3D.new()
			for i in e.get_bone_count():
				s.add_bone(e.get_bone_name(i))
				s.set_bone_parent(i, e.get_bone_parent(i))
				s.set_bone_rest(i, e.get_bone_rest(i))
				s.set_bone_pose(i, e.get_bone_pose(i))
			f.add_child(s); s.global_transform = e.global_transform
			esqs[e] = s
		c.skin = mi.skin
		c.extra_cull_margin = 2.0
		esqs[e].add_child(c); c.skeleton = NodePath(".."); c.global_transform = mi.global_transform
	var tw := f.create_tween()
	tw.tween_property(mt, "albedo_color:a", 0.0, tempo).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(f.queue_free)

## Onda de som: arco que sai da boca e cresce na direção de quem ouve.
static func eco(pos: Vector3, dir: Vector3, espera: float, cor: Color) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = Malha.guardada("eco", func() -> Mesh:
		var t := TorusMesh.new()
		t.inner_radius = 0.90; t.outer_radius = 1.0; t.rings = 20; t.ring_segments = 3
		return t)
	mi.material_override = Malha.brilhante(cor, 0.7)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Jogo.mundo.add_child(mi)
	mi.global_position = pos
	mi.basis = Basis(Quaternion(Vector3.UP, dir.normalized())).scaled_local(Vector3.ONE * 0.05)
	var b := mi.basis.orthonormalized()
	var tw := mi.create_tween()
	tw.tween_interval(espera)
	tw.tween_method(func(k: float) -> void:
		mi.global_position = pos + dir * k * 6.5
		mi.basis = b.scaled_local(Vector3(0.3 + k * 1.9, 0.5 * (1.0 - k) + 0.02, 0.3 + k * 1.9)), 0.0, 1.0, 0.45)
	tw.tween_callback(mi.queue_free)

## Fio de sangue que sai de um corpo e é puxado para outro, com a presa fechando na ferida.
static func fio(de: Vector3, para: Node3D, alto := 0.0) -> void:
	var pr := MeshInstance3D.new()
	pr.mesh = Malha.guardada("presas", func() -> Mesh:
		var m := Malha.new()
		for s: float in [-1.0, 1.0]:
			m.em(Vector3(0.10 * s, 0.26, 0), Vector3(180, 0, 6 * s)).tubo(0.045, 0.0, 0.26, 5, Color("#fff4e2"))
			m.em(Vector3(0.07 * s, -0.24, 0), Vector3(0, 0, 0)).tubo(0.032, 0.0, 0.15, 5, Color("#fff4e2"))
		return m.pronta())
	pr.material_override = Malha.brilhante(Color("#ffe9dc"))
	pr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Jogo.mundo.add_child(pr)
	pr.global_position = de
	var cam := Jogo.get_viewport().get_camera_3d()
	if cam: pr.look_at(cam.global_position); pr.global_position = de.move_toward(cam.global_position, 0.7)
	pr.scale = Vector3(1.5, 2.0, 1.5)
	var tp := pr.create_tween()
	tp.tween_property(pr, "scale", Vector3(1.1, 0.75, 1.1), 0.16).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BACK)
	tp.tween_interval(0.14)
	tp.tween_property(pr, "scale", Vector3.ONE * 0.02, 0.10)
	tp.tween_callback(pr.queue_free)
	var im := ImmediateMesh.new()
	var mi := MeshInstance3D.new()
	mi.mesh = im
	mi.material_override = Malha.guardado("fio_sangue", func() -> Material:
		var mt := StandardMaterial3D.new()
		mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mt.albedo_color = Color("#ff2038")
		mt.cull_mode = BaseMaterial3D.CULL_DISABLED
		return mt)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3.ONE * -200, Vector3.ONE * 400)
	Jogo.mundo.add_child(mi)
	var lado := Vector3(randf_range(-1, 1), 0.9, randf_range(-1, 1)).normalized()
	var tw := mi.create_tween()
	tw.tween_interval(0.10)
	tw.tween_method(func(k: float) -> void:
		im.clear_surfaces()
		if not is_instance_valid(para): return
		var fim := para.global_position + Vector3.UP * alto
		var cabeca := clampf(k * 1.9, 0.0, 1.0); var rabo := clampf(k * 1.9 - 0.9, 0.0, 1.0)
		if cabeca - rabo < 0.02: return
		var olhando := Jogo.get_viewport().get_camera_3d()
		var olho := olhando.global_position if olhando else de + Vector3.UP * 5.0
		im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for i in 15:
			var u := lerpf(rabo, cabeca, i / 14.0)
			var p := de.lerp(fim, u) + lado * sin(u * PI) * 0.7 + lado.cross(Vector3.UP) * sin(u * 14.0 + k * 9.0) * 0.07
			var ad := (fim - de).normalized()
			var g := (olho - p).cross(ad).normalized() * 0.055 * sin(PI * clampf(i / 14.0 * 0.92 + 0.04, 0.0, 1.0)) * (1.0 + 0.5 * sin(u * 22.0 - k * 20.0))
			im.surface_add_vertex(p - g); im.surface_add_vertex(p + g)
		im.surface_end(), 0.0, 1.0, 0.62)
	tw.tween_callback(mi.queue_free)

## Área de perigo preenchida, que enche até o golpe cair.
static func zona(pos: Vector3, r: float, cor: Color, tempo: float) -> Node3D:
	var n := Node3D.new()
	Jogo.mundo.add_child(n)
	n.global_position = pos + Vector3.UP * 0.1
	for i in 2:
		var mi := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = r; c.bottom_radius = r; c.height = 0.02; c.radial_segments = 20; c.rings = 0
		mi.mesh = c
		mi.material_override = Malha.brilhante(cor, 0.22 if i == 0 else 0.45)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position.y = i * 0.03
		n.add_child(mi)
		if i == 1:
			mi.scale = Vector3(0.05, 1, 0.05)
			mi.create_tween().tween_property(mi, "scale", Vector3.ONE, tempo)
	n.create_tween().tween_callback(n.queue_free).set_delay(tempo + 0.12)
	return n

static func rastro_continuo(cor: Color, n: int, vida: float, vel: float, tam: float, grav := -1.0) -> CPUParticles3D:
	var p := _part(Vector3.ZERO, cor, n, vida, vel, grav, tam, 25.0)
	p.one_shot = false
	p.explosiveness = 0.0
	return p

## Balão de fala/reação curto acima de alguém.
static func fala(alvo: Node3D, texto: String, alt := 2.3, tempo := 2.6, cor := Color("#fff4da")) -> void:
	var l := Label3D.new()
	l.text = texto
	l.font = load("res://recursos/fontes/alegreya-latin-700-normal.woff2")
	l.font_size = 44
	l.outline_size = 14
	l.outline_modulate = Color("#2a1c14")
	l.modulate = cor
	l.pixel_size = 0.0055
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.width = 620
	alvo.add_child(l)
	l.position = Vector3(0, alt, 0)
	var tw := l.create_tween()
	tw.tween_property(l, "position:y", alt + 0.25, tempo)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.5).set_delay(tempo - 0.5)
	tw.tween_callback(l.queue_free)

# ---------------------------------------------------------------- marcas de golpe
static var _marcas: Array = []
const MAX_MARCAS := 14
enum M {RISCO, ESTRELA, NUVEM, ONDA, RAIO}

## Quadrado pintado por sombreador: risco de corte, estrela de impacto, nuvem, onda no chão ou raio.
static func marca(modo: M, pos: Vector3, cor: Color, cor2: Color, tam: float, tempo: float, angulo := 0.0) -> void:
	if quietos or not is_instance_valid(Jogo.mundo): return
	_marcas = _marcas.filter(func(x: Variant) -> bool: return is_instance_valid(x) and x.get_parent() == Jogo.mundo)
	var mi: MeshInstance3D = null
	for x: MeshInstance3D in _marcas: if not x.visible: mi = x; break
	if mi == null and _marcas.size() >= MAX_MARCAS: mi = _marcas[0]
	if mi == null:
		mi = MeshInstance3D.new()
		mi.mesh = Malha.guardada("marca", func() -> Mesh: return QuadMesh.new())
		var m := ShaderMaterial.new()
		m.shader = load("res://recursos/sombreadores/impacto.gdshader")
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.extra_cull_margin = 3.0
		Jogo.mundo.add_child(mi)
	else: _marcas.erase(mi)
	_marcas.append(mi)
	if mi.has_meta("tw") and (mi.get_meta("tw") as Tween).is_valid(): (mi.get_meta("tw") as Tween).kill()
	var mt: ShaderMaterial = mi.material_override
	mt.set_shader_parameter("modo", int(modo))
	mt.set_shader_parameter("cor", cor)
	mt.set_shader_parameter("cor2", cor2)
	mt.set_shader_parameter("angulo", angulo)
	mt.set_shader_parameter("sorte", randf() * 20.0)
	mt.set_shader_parameter("t", 0.0)
	mi.global_transform = Transform3D(Basis.from_scale(Vector3.ONE * tam), pos)
	mi.visible = true
	var tw := mi.create_tween()
	mi.set_meta("tw", tw)
	tw.tween_method(func(x: float) -> void: mt.set_shader_parameter("t", x), 0.0, 1.0, tempo)
	tw.tween_callback(func() -> void: mi.visible = false)

static func onda(pos: Vector3, r: float, cor: Color) -> void:
	marca(M.ONDA, pos + Vector3.UP * 0.12, cor, cor.darkened(0.35), r * 2.3, 0.42)

## O que cada arma deixa onde bate.
static func golpe(pos: Vector3, g: Dictionary) -> void:
	var forte: bool = g.get("pesado", false)
	var cor := Color(g.get("cor", "#fff1cf"))
	var claro := cor.lerp(Color.WHITE, 0.65)
	var a := float(g.get("angulo", 0.0))
	var k := 1.45 if forte else 1.0
	match str(g.get("estilo", "")):
		"espada": marca(M.RISCO, pos, claro, cor, 1.9 * k, 0.16, a)
		"katana": marca(M.RISCO, pos, Color.WHITE, cor, 2.9 * k, 0.12, a * 0.5)
		"cimitarra":
			marca(M.RISCO, pos, claro, cor, 1.9 * k, 0.17, a)
			marca(M.RISCO, pos, claro, cor, 1.5 * k, 0.20, a + 0.9)
		"larga":
			marca(M.RISCO, pos, claro, cor, 2.5 * k, 0.22, a)
			marca(M.ESTRELA, pos, claro, cor, 1.3 * k, 0.16)
		"adaga":
			marca(M.RISCO, pos, claro, cor, 1.1 * k, 0.11, a + 0.6)
			if forte: marca(M.RISCO, pos, claro, cor, 1.5, 0.13, a - 0.8)
		"machado":
			marca(M.RISCO, pos, claro, cor, 1.8 * k, 0.2, a + 1.2)
			estouro(pos, Color("#b58a58"), 10 if forte else 6, 4.6, 0.13)
		"picareta":
			marca(M.ESTRELA, pos, Color("#fff3b8"), Color("#ffb030"), 1.0 * k, 0.14)
			estouro(pos, Color("#ffd76a"), 14 if forte else 9, 8.0, 0.045, 12.0)
		"martelo":
			marca(M.ESTRELA, pos, claro, Color("#ffb45a"), 1.6 * k, 0.18)
			if forte: marca(M.NUVEM, pos, Color("#d9c7a8"), Color("#8c7b66"), 1.9, 0.4)
		"lanca": marca(M.ESTRELA, pos, claro, cor, 0.95 * k, 0.12)
		"arco", "besta": marca(M.ESTRELA, pos, claro, cor, 0.7 * k, 0.10)
		_: marca(M.RISCO, pos, claro, cor, 1.4 * k, 0.15, a)
	if g.get("critico", false): marca(M.ESTRELA, pos, Color.WHITE, Color("#ffb52a"), 2.1, 0.22)
	natureza(pos, g.get("naturezas", {}), g.get("untado", {}), forte)

## O que o material solta: uma marca e poucas partículas por natureza, nunca a tela inteira.
static func natureza(pos: Vector3, nat: Dictionary, untado: Dictionary, forte: bool) -> void:
	var k := 1.5 if forte else 1.0
	if int(untado.get("golpes", 0)) > 0 and untado.get("slime", false):
		marca(M.NUVEM, pos, Color("#b6ff5a"), Color("#3aa03a"), 1.3 * k, 0.32)
		estouro(pos, Color("#8cf53a"), 8, 4.0, 0.14, 5.0)
	var mais := ""; var pico := 0.12
	for n: String in nat: if float(nat[n]) > pico: pico = nat[n]; mais = n
	match mais:
		"fogo":
			marca(M.NUVEM, pos, Color("#ffd060"), Color("#e8481a"), 1.5 * k, 0.30)
			estouro(pos, Color("#ff9020"), 9, 3.6, 0.09, -4.0)
			if forte: clarao(pos, Color("#ff9a3a"), 2.6, 0.25)
		"veneno":
			marca(M.NUVEM, pos, Color("#b457ff"), Color("#3f9a3a"), 1.6 * k, 0.62)
			estouro(pos, Color("#62d850"), 6, 1.8, 0.09, -1.5)
		"gelo":
			marca(M.ESTRELA, pos, Color("#f0fcff"), Color("#5ab8ff"), 1.5 * k, 0.26)
			estouro(pos, Color("#bfeaff"), 9, 4.4, 0.13, 11.0)
		"eletrico":
			marca(M.RAIO, pos, Color("#fffbd0"), Color("#ffd42a"), 1.9 * k, 0.16, randf() * TAU)
			marca(M.RAIO, pos, Color("#fffbd0"), Color("#ffd42a"), 1.5 * k, 0.22, randf() * TAU)
		"sagrado":
			marca(M.ESTRELA, pos, Color.WHITE, Color("#ffd873"), 2.0 * k, 0.32)
			estouro(pos, Color("#fff0b0"), 7, 2.6, 0.06, -3.0)
		"demoniaco": marca(M.NUVEM, pos, Color("#5a1f86"), Color("#160a22"), 1.8 * k, 0.5)
		"vento": marca(M.ONDA, pos + Vector3.DOWN * 0.4, Color("#e4fff4"), Color("#9ad8c4"), 2.2 * k, 0.28)
		"peso": marca(M.ONDA, pos + Vector3.DOWN * 0.5, Color("#d8c9b0"), Color("#7c6a55"), 2.6 * k, 0.34)
