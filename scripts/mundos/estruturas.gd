class_name Estruturas
## Construções dos biomas. Cada tipo citado em dados/mundos.json tem uma função aqui.

static func erguer(mundo: Mundo, e: Dictionary) -> void:
	var n := Node3D.new()
	var x := float(e.pos[0]); var z := float(e.pos[1])
	mundo.add_child(n)
	n.position = Vector3(x, mundo.altura(x, z), z)
	n.rotation_degrees.y = float(e.get("rot", 0))
	match str(e.tipo):
		"forja":
			var f := ForjaCasa.new()
			n.add_child(f)
		"casa": _casa(n, Color(e.cor))
		"casa_prata": _casa_prata(n, int(x * 3 + z))
		"torre_prata": _torre(n)
		"banca": _banca(n, Color(e.cor))
		"mural": _mural(n)
		"poco": _poco(n)
		"fonte_hermes": _fonte(n)
		"cerca": _cerca(n)
		"poste": _poste(n)
		"bandeirolas": Malha.recorte(n, "mercurio_prop_bandeirola", Vector2(float(e.get("vao", 7.2)), 3.2), Vector3(0, 3.0, 0), 0.0, 0.25)
		"placa": Malha.recorte(n, "mercurio_prop_placa-estrada", Vector2(2.4, 2.4), Vector3(0, 1.2, 0))
		"marco": _marco(n)
		"ruina": _ruina(n)
		"toca_serpente": _toca(n)
	if str(e.tipo) != "forja": barrar_camera(n)

## A câmera precisa bater em tudo que se vê (telhado, viga, beiral), mesmo onde o jogador passa.
## Usa a própria malha da construção numa camada que só a câmera enxerga.
static func barrar_camera(n: Node3D) -> void:
	for mi in n.get_children():
		if mi is MeshInstance3D and mi.mesh is ArrayMesh and mi.mesh.get_surface_count() > 0:
			var b := StaticBody3D.new()
			b.collision_layer = 8
			b.collision_mask = 0
			var c := CollisionShape3D.new()
			var f := ConcavePolygonShape3D.new()
			f.backface_collision = true
			f.set_faces(mi.mesh.get_faces())
			c.shape = f
			b.add_child(c)
			mi.add_child(b)

static func parede(pai: Node3D, pos: Vector3, tam: Vector3) -> void:
	var b := StaticBody3D.new()
	var c := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = tam
	c.shape = s
	b.add_child(c)
	pai.add_child(b)
	b.position = pos

static func _telhado(m: Malha, y: float, lx: float, lz: float, alt: float, cor: Color, pintura := "gaia_telhado_telha-barro") -> void:
	m.tex(pintura, 0.75)
	m.t = Transform3D.IDENTITY
	var a := Vector3(-lx, y, -lz); var b := Vector3(lx, y, -lz); var c := Vector3(lx, y, lz); var d := Vector3(-lx, y, lz)
	var e := Vector3(-lx, y + alt, 0); var f := Vector3(lx, y + alt, 0)
	var o := Vector3(0, y + alt * 0.3, 0)
	m.quad(a, b, f, e, cor, o); m.quad(d, c, f, e, cor.darkened(0.06), o)
	m.tex("gaia_madeira_casa", 0.1)
	m.tri(a, d, e, cor, o); m.tri(b, c, f, cor, o)
	m.quad(a, b, c, d, cor.darkened(0.4), o)

static func _casa(n: Node3D, cor: Color) -> void:
	var m := Malha.new()
	var cal := Color("#efe2c4"); var viga := Color("#6a4428")
	m.tex("gaia_pedra_cinza-quente").em(Vector3(0, 0.25, 0)).caixa(Vector3(5.3, 0.9, 4.5), Color("#a59a8c"))
	m.tex("gaia_parede_reboco-creme").em(Vector3(0, 1.8, 0)).caixa(Vector3(5, 2.6, 4.2), cal)
	m.tex("gaia_madeira_casa")
	for sx: float in [-1, 1]:
		for sz: float in [-1, 1]:
			m.em(Vector3(2.5 * sx, 1.8, 2.1 * sz)).caixa(Vector3(0.24, 2.7, 0.24), viga)
	m.em(Vector3(0, 3.05, 2.12)).caixa(Vector3(5, 0.2, 0.14), viga)
	m.em(Vector3(0, 1.4, 2.14)).caixa(Vector3(1.0, 1.9, 0.1), viga.darkened(0.2))
	for sx: float in [-1, 1]:
		m.tex().em(Vector3(1.65 * sx, 1.95, 2.13)).caixa(Vector3(0.8, 0.8, 0.1), Color("#ffd98a"))
		m.tex("gaia_madeira_casa").em(Vector3(1.65 * sx, 1.95, 2.19)).caixa(Vector3(0.07, 0.8, 0.05), viga)
		m.em(Vector3(1.65 * sx, 1.45, 2.2)).caixa(Vector3(1.0, 0.14, 0.24), viga)
	_telhado(m, 3.05, 3.0, 2.9, 1.9, cor)
	m.tex("gaia_pedra_cinza-quente").em(Vector3(1.5, 4.0, -0.9)).caixa(Vector3(0.6, 1.9, 0.6), Color("#a08a78"))
	m.no(n)
	parede(n, Vector3(0, 1.6, 0), Vector3(5.2, 3.2, 4.4))

static func _casa_prata(n: Node3D, v: int) -> void:
	var m := Malha.new()
	var prata := Color("#c9d2dc"); var laranja := Color("#f58220")
	var alt := 3.6 + absi(v % 3) * 0.9
	m.tex("mercurio_chao_estrada-pedra").em(Vector3(0, 0.2, 0)).caixa(Vector3(6.2, 0.8, 5.2), Color("#e8d9c0"))
	m.tex("mercurio_parede_pedra-clara").em(Vector3(0, alt * 0.5 + 0.3, 0)).caixa(Vector3(5.6, alt, 4.6), Color("#e6dccb"), 0.94)
	for sx: float in [-1, 1]:
		m.tex("comum_metal_prata").em(Vector3(2.2 * sx, 0.5, 2.45)).cilindro(0.2, 0.16, alt - 0.4, 7, prata.lightened(0.2))
		m.tex().em(Vector3(1.4 * sx, alt * 0.62, 2.28)).caixa(Vector3(0.7, 1.1, 0.12), Color("#ffb860"))
	m.tex("mercurio_madeira_meio-prateada", 0.5).em(Vector3(0, 1.35, 2.32)).caixa(Vector3(1.2, 2.1, 0.14), laranja.darkened(0.2))
	m.tex("mercurio_tecido_tenda", 0.0).em(Vector3(0, 2.6, 2.75), Vector3(18, 0, 0)).caixa(Vector3(2.8, 0.08, 1.1), laranja)
	m.tex("mercurio_telhado_prateado", 0.0).em(Vector3(0, alt + 0.25, 0), Vector3(0, 45, 0)).cilindro(4.1, 0.5, 1.5, 4, prata)
	m.tex().em(Vector3(0, alt + 1.72, 0)).bola(0.42, 7, 5, laranja)
	m.em(Vector3(0, alt + 1.6, 0)).cilindro(0.1, 0.0, 1.0, 5, prata.lightened(0.3))
	m.no(n)
	parede(n, Vector3(0, alt * 0.5, 0), Vector3(5.8, alt, 4.8))

static func _torre(n: Node3D) -> void:
	var m := Malha.new()
	var prata := Color("#c9d2dc")
	m.tex("mercurio_chao_estrada-pedra").em(Vector3.ZERO).cilindro(4.2, 4.0, 0.8, 10, Color("#e8d9c0"))
	m.tex("mercurio_parede_pedra-clara").em(Vector3(0, 0.8, 0)).cilindro(3.0, 2.3, 9.0, 9, Color("#e6dccb"))
	m.tex()
	m.em(Vector3(0, 9.8, 0)).cilindro(2.9, 2.9, 0.6, 9, Color("#f58220"))
	m.tex("mercurio_telhado_prateado", 0.0).em(Vector3(0, 10.4, 0)).cilindro(2.6, 0.0, 4.2, 9, prata)
	m.tex()
	for s: float in [-1, 1]:
		for i in 4:
			m.em(Vector3((2.6 + i * 0.7) * s, 9.6 - i * 0.35, 0), Vector3(0, 0, -s * (38 + i * 12))).caixa(Vector3(0.6, 2.6 - i * 0.4, 0.16), Color("#fff4e0"), 0.4)
	m.tex("mercurio_madeira_meio-prateada").em(Vector3(0, 1.9, 2.85)).caixa(Vector3(1.6, 2.6, 0.3), Color("#b06a40"))
	m.no(n)
	parede(n, Vector3(0, 4, 0), Vector3(5.4, 8, 5.4))

static func _banca(n: Node3D, cor: Color) -> void:
	var m := Malha.new()
	var mad := Color("#8a5a34")
	m.tex("gaia_madeira_casa").em(Vector3(0, 0.5, 0)).caixa(Vector3(2.8, 1.0, 0.9), mad)
	m.em(Vector3(0, 1.04, 0)).caixa(Vector3(3.0, 0.1, 1.1), mad.lightened(0.15))
	for sx: float in [-1, 1]:
		m.em(Vector3(1.4 * sx, 0, -0.5)).cilindro(0.06, 0.06, 2.7, 5, mad)
		m.em(Vector3(1.4 * sx, 0, 0.6)).cilindro(0.06, 0.06, 2.3, 5, mad)
	if Jogo.mundo and Jogo.mundo.id == "mercurio":
		m.tex("mercurio_tecido_tenda", 0.0).em(Vector3(0, 2.5, 0.05), Vector3(20, 0, 0)).caixa(Vector3(3.12, 0.06, 1.7), cor)
		m.tex()
	else:
		m.tex()
		for i in 6: m.em(Vector3((i - 2.5) * 0.52, 2.5, 0.05), Vector3(20, 0, 0)).caixa(Vector3(0.52, 0.06, 1.7), cor if i % 2 == 0 else Color("#fff4e0"))
	for i in 5:
		m.em(Vector3((i - 2) * 0.5, 1.18, 0.1)).bola(0.13, 5, 4, cor.lightened(0.1 * i), 0.1, i)
	m.no(n)
	parede(n, Vector3(0, 0.6, 0), Vector3(3, 1.2, 1.1))

static func _mural(n: Node3D) -> void:
	var m := Malha.new()
	var mad := Color("#7a4e2e")
	m.tex("gaia_madeira_casa")
	for sx: float in [-1, 1]: m.em(Vector3(1.0 * sx, 0, 0)).cilindro(0.08, 0.07, 2.4, 5, mad)
	m.em(Vector3(0, 1.5, 0)).caixa(Vector3(2.3, 1.3, 0.12), mad.lightened(0.12))
	_telhado(m, 2.2, 1.4, 0.45, 0.4, Color("#a8503a"))
	m.tex()
	for q: Array in [[-0.65, 1.7, 5], [0.05, 1.55, -4], [0.7, 1.72, 7], [-0.3, 1.2, -8], [0.55, 1.15, 3]]:
		for lado: float in [-1, 1]:
			m.em(Vector3(q[0], q[1], 0.08 * lado), Vector3(0, 0, q[2])).caixa(Vector3(0.42, 0.42, 0.02), Color("#f4e6c4"))
	m.no(n)
	parede(n, Vector3(0, 1.2, 0), Vector3(2.3, 2.4, 0.3))
	Interagivel.criar(n, Vector3(0, 0, 0.6), "Ler o mural", func() -> void: Jogo.ui.abrir_pedidos(), 2.4)

static func _poco(n: Node3D) -> void:
	var m := Malha.new()
	m.tex("gaia_pedra_cinza-quente").em(Vector3.ZERO).cilindro(1.1, 1.05, 0.9, 9, Color("#a59a8c"))
	m.tex().em(Vector3(0, 0.9, 0)).cilindro(0.85, 0.85, 0.02, 9, Color("#4a90b8"))
	m.tex("gaia_madeira_casa")
	for sx: float in [-1, 1]: m.em(Vector3(0.95 * sx, 0.8, 0)).cilindro(0.07, 0.07, 1.7, 5, Color("#7a4e2e"))
	_telhado(m, 2.4, 1.4, 0.9, 0.7, Color("#b0563a"))
	m.no(n)
	parede(n, Vector3(0, 0.5, 0), Vector3(1.9, 1, 1.9))

static func _fonte(n: Node3D) -> void:
	var m := Malha.new()
	var pr := Color("#dfe6ee")
	m.tex("mercurio_chao_estrada-pedra").em(Vector3.ZERO).cilindro(3.4, 3.2, 0.7, 12, Color("#e8d9c0"))
	m.tex("comum_metal_prata")
	m.em(Vector3(0, 0.5, 0)).cilindro(0.8, 0.5, 1.8, 7, pr)
	# Hermes: silhueta simples, elmo e pés alados, caduceu erguido
	m.em(Vector3(0, 3.1, 0), Vector3(180, 0, 0)).caixa(Vector3(0.7, 1.0, 0.4), pr, 0.65)
	m.em(Vector3(0, 3.9, 0)).bola(0.28, 7, 5, pr)
	m.em(Vector3(0.12, 2.0, 0), Vector3(0, 0, 4)).cilindro(0.13, 0.17, 0.8, 5, pr)
	m.em(Vector3(-0.2, 2.1, 0.2), Vector3(40, 0, -6)).cilindro(0.12, 0.16, 0.8, 5, pr)
	m.em(Vector3(0.35, 3.4, 0), Vector3(0, 0, -28)).cilindro(0.12, 0.08, 1.2, 5, pr)
	m.tex()
	m.em(Vector3(0.88, 3.7, 0)).cilindro(0.04, 0.04, 1.6, 5, Color("#f58220"))
	for s: float in [-1, 1]:
		m.em(Vector3(0.34 * s, 4.15, 0.05), Vector3(0, 0, -s * 35)).caixa(Vector3(0.1, 0.5, 0.05), Color("#f58220"), 0.4)
		m.em(Vector3(0.88 + 0.22 * s, 5.15, 0), Vector3(0, 0, -s * 55)).caixa(Vector3(0.1, 0.5, 0.05), Color("#f58220"), 0.4)
	m.no(n)
	parede(n, Vector3(0, 0.6, 0), Vector3(5.8, 1.2, 5.8))

static func _cerca(n: Node3D) -> void:
	var m := Malha.new()
	m.tex("gaia_prop_cerca", 0.2)
	for i in 6:
		m.em(Vector3(i * 1.2 - 3, 0, 0)).caixa(Vector3(0.14, 2.0, 0.14), Color("#8a5a34"))
	for y: float in [0.45, 0.8]: m.em(Vector3(0, y, 0)).caixa(Vector3(6.4, 0.1, 0.08), Color("#a06a3e"))
	m.no(n)

static func _poste(n: Node3D) -> void:
	var m := Malha.new()
	m.tex("comum_metal_prata").em(Vector3.ZERO).cilindro(0.16, 0.09, 3.2, 6, Color("#aeb9c4"))
	m.tex()
	m.em(Vector3(0, 3.2, 0)).cilindro(0.3, 0.12, 0.2, 6, Color("#f58220"))
	m.no(n)
	var l := Malha.new().em(Vector3(0, 3.02, 0)).bola(0.2, 6, 4, Color("#ffd080")).no(n)
	l.material_override = Malha.brilhante(Color("#ffd48a"))

static func _marco(n: Node3D) -> void:
	var m := Malha.new()
	m.tex("mercurio_pedra_marco-gravado", 0.2).em(Vector3(0, -0.1, 0), Vector3(2, 20, -3)).caixa(Vector3(0.9, 4.4, 0.6), Color("#d8ccb8"), 0.75)
	m.tex("mercurio_chao_terra-laranja")
	m.em(Vector3(0.05, 0, 0)).bola(0.7, 6, 4, Color("#c0673a"), 0.2, 2)
	m.no(n)
	parede(n, Vector3(0, 0.8, 0), Vector3(0.8, 1.6, 0.7))

static func _ruina(n: Node3D) -> void:
	var m := Malha.new()
	var p := Color("#cfc4ae")
	m.tex("gaia_pedra_cinza-quente", 0.7)
	m.em(Vector3(0, 0.05, 0)).caixa(Vector3(9, 0.3, 7), p.darkened(0.15))
	var q := [[-3.6, -2.6, 3.4], [-1.2, -2.7, 1.3], [1.2, -2.6, 3.8], [3.7, -2.4, 2.2], [-3.7, 2.6, 1.0], [3.6, 2.7, 3.0]]
	for c: Array in q:
		m.em(Vector3(c[0], 0.1, c[1])).caixa(Vector3(1.0, 0.4, 1.0), p)
		m.em(Vector3(c[0], 0.3, c[1])).cilindro(0.38, 0.33, c[2], 8, p.lightened(0.05))
		parede(n, Vector3(c[0], 1, c[1]), Vector3(0.8, 2, 0.8))
	m.em(Vector3(-0.2, 0.5, 1.4), Vector3(0, 35, 90)).cilindro(0.36, 0.34, 2.6, 8, p.darkened(0.05))
	m.em(Vector3(2.5, 4.2, -2.5), Vector3(0, 0, -7)).caixa(Vector3(3.6, 0.5, 0.9), p)
	m.no(n)

static func _toca(n: Node3D) -> void:
	var m := Malha.new()
	m.varia = 0.09
	m.tex("mercurio_chao_terra-laranja", 0.6)
	for i in 13:
		var a := TAU * i / 13
		m.em(Vector3(cos(a) * 3.4, 0.2, sin(a) * 3.4), Vector3(0, -rad_to_deg(a), 14)).bola(0.95 + (i % 3) * 0.2, 6, 4, Color("#8a4428"), 0.25, i)
	m.tex("mercurio_minerio_mercurio", 0.0)
	for i in 9:
		var a := TAU * i / 9 + 0.3
		m.em(Vector3(cos(a) * 17.5, 0.4, sin(a) * 17.5), Vector3(0, i * 50, 0)).caixa(Vector3(1.0, 2.6 + (i % 4) * 0.7, 0.8), Color("#aeb9c4"), 0.5)
	m.no(n)
	var buraco := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 3.1; c.bottom_radius = 3.1; c.height = 0.06; c.radial_segments = 14
	buraco.mesh = c
	buraco.material_override = Malha.brilhante(Color("#140a08"))
	buraco.position.y = 0.08
	n.add_child(buraco)
