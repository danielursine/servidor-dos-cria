class_name Estruturas
## Construções dos biomas. Cada tipo citado em dados/mundos.json tem uma função aqui.

static func erguer(mundo: Mundo, e: Dictionary) -> void:
	var n := Node3D.new()
	var x := float(e.pos[0]); var z := float(e.pos[1])
	mundo.add_child(n)
	n.position = Vector3(x, mundo.altura(x, z), z)
	n.rotation_degrees.y = float(e.get("rot", 0))
	if e.tipo != "forja": n.set_meta("construcao", true)
	match str(e.tipo):
		"forja":
			if mundo.id == "gaia":
				mundo._ja([func() -> void:
					var de := mundo.no_chao(Vector2(Oficina.ONDE.x, Oficina.ONDE.z))
					if Jogo.terra == null or Jogo.terra.devolver("oficina", mundo, de, mundo.ambiente) == null: mundo.add_child(Oficina.new())])
				var a := Oficina.ponto(Vector3(-1.6, 0, 0.2)); var b := Oficina.ponto(Vector3(1.6, 0, 0.2))
				mundo.chao.gasta(Vector2(a.x, a.z), Vector2(b.x, b.z), 3.4)
			if Jogo.terra == null or Jogo.terra.devolver("forja", n, Vector3.ZERO, mundo.ambiente) == null: n.add_child(ForjaCasa.new())
		"casa": Casas.gaia(n, e)
		"casa_prata": Casas.mercurio(n, e)
		"torre_prata": _torre(n)
		"banca": Casas.banca(n, e, mundo.id == "mercurio")
		"mural": _mural(n, mundo.id == "mercurio")
		"poco": _poco(n)
		"fonte_hermes": Fonte.erguer(n)
		"cerca": _cerca(n)
		"bigorna_rua": _bigorna_rua(n)
		"poste": _poste(n)
		"bandeirolas": Casas.bandeirolas(n, float(e.get("vao", 7.2)), float(e.get("alt", 4.5)))
		"placa": Malha.recorte(n, "mercurio_prop_placa-estrada", Vector2(2.4, 2.4), Vector3(0, 1.2, 0)); parede(n, Vector3(0, 0.8, 0), Vector3(0.3, 1.8, 0.3))
		"marco": _marco(n)
		"ruina": _ruina(n)
		"toca_serpente": _toca(n)
		"gruta": _gruta(mundo, n)
		"templo", "stoa", "terraco": Venus.grego(n, e.tipo)
		"coluna": Venus.coluna(n, e.get("quebrada", false))
		"vaso": Venus.vaso(n, int(e.get("cor", 0)))
		"arco_rosas": Venus.arco(n, float(e.get("vao", 6.0)))
		"fonte_afrodite": Venus.fonte(n)
		"colmeia": Colmeia.erguer(n)
		"arvore_gigante": Venus.gigante(n)
	if not str(e.tipo) in ["forja", "casa", "casa_prata", "banca", "bandeirolas", "mural", "poco", "poste", "torre_prata", "fonte_hermes", "gruta", "vaso", "arco_rosas", "colmeia"]: barrar_camera(n)
	_assentar(mundo, n, str(e.tipo))
	if e.has("sala"): PortaCasa.por(n, e)

## Sombra de contato e terra gasta em volta do que foi erguido.
static func _assentar(mundo: Mundo, n: Node3D, tipo: String) -> void:
	var frente := func(x: float, z: float) -> Vector2:
		var p := mundo.daqui(n.global_transform * Vector3(x, 0, z))
		return Vector2(p.x, p.z)
	var c := Vector2(n.position.x, n.position.z)
	match tipo:
		"bandeirolas", "toca_serpente", "arco_rosas": return
		"coluna", "vaso": mundo.chao.sombra(c, 1.0, 0.8)
		"arvore_gigante":
			mundo.chao.sombra(c, 7.5, 0.8)
			mundo.chao.gasta(c, c, 5.5)
		"gruta":
			mundo.chao.sombra(c, 9.5, 1.0)
			mundo.chao.gasta(c, c, 11.0)
			mundo.chao.gasta(frente.call(0, 1.0), frente.call(0, 9.5), 3.6, 0.9)
		"poste", "marco", "placa": mundo.chao.sombra(c, 1.1, 0.8)
		"cerca": mundo.chao.sombra_caixa(n, AABB(Vector3(-3.1, 0, -0.05), Vector3(6.2, 1, 0.1)), 0.7, 0.6)
		"ruina": for i in 5: mundo.chao.sombra(c + Vector2.from_angle(i * 1.3) * 3.0, 2.6, 0.5)
		"poco", "fonte_hermes", "torre_prata", "bigorna_rua", "fonte_afrodite":
			var r: float = {"fonte_afrodite": 3.8, "poco": 1.3, "fonte_hermes": 3.6, "torre_prata": 4.4, "bigorna_rua": 0.9}[tipo]
			mundo.chao.sombra(c, r + 1.3, 0.95)
			mundo.chao.gasta(c, c, r + 2.6)
		_:
			# A malha maior dá a planta da casa, com beiral e tudo.
			var alvo: Node3D = n.get_child(0) if tipo == "forja" else n
			var caixa := AABB()
			for mi in alvo.get_children():
				if mi is MeshInstance3D and mi.mesh is ArrayMesh and mi.mesh.get_aabb().size.x * mi.mesh.get_aabb().size.z > caixa.size.x * caixa.size.z: caixa = mi.mesh.get_aabb()
			mundo.chao.sombra_caixa(n, caixa.grow(-0.35), 0.95 if tipo != "forja" else 0.8)
			var z := caixa.end.z
			match tipo:
				"banca": mundo.chao.gasta(frente.call(-1.4, z + 0.5), frente.call(1.4, z + 0.5), 2.4)
				"mural": mundo.chao.gasta(frente.call(-0.6, 0.9), frente.call(0.6, 0.9), 1.9)
				"forja": mundo.chao.gasta(frente.call(-4.0, z + 0.2), frente.call(4.0, z + 0.2), 2.6)
				_:
					mundo.chao.gasta(frente.call(0, z - 0.6), frente.call(0, z + 2.0), 1.9)   # diante da porta
					if mundo.id == "mercurio": _canteiros(mundo, n, caixa)

## Flor roxa em jardineira de pedra dos dois lados da casa: o único acento frio do chão laranja.
static func _canteiros(mundo: Mundo, n: Node3D, planta: AABB) -> void:
	if mundo.canteiros == null: mundo.canteiros = Malha.new()
	var m := mundo.canteiros
	m.base = n.transform
	for s: float in [-1.0, 1.0]:
		var c := Vector3(s * (planta.size.x * 0.5 - 0.15) + planta.get_center().x, 0, planta.end.z - 0.95)
		m.tex("mercurio_parede_pedra-clara", 0.4)
		for f: float in [-1.0, 1.0]:
			Obra.bloco(m, c + Vector3(0, 0.13, 0.34 * f), Vector3(1.5, 0.34, 0.14), Color("#ece6da"), 0.04)
			Obra.bloco(m, c + Vector3(0.70 * f, 0.13, 0), Vector3(0.14, 0.34, 0.6), Color("#ece6da"), 0.04)
		m.tex().em(c + Vector3(0, 0.20, 0)).caixa(Vector3(1.3, 0.1, 0.56), Color("#5a3226"))
		parede(n, c + Vector3(0, 0.38, 0), Vector3(1.55, 0.9, 0.82))
		for i in 11:
			var p := c + Vector3(-0.56 + 0.112 * i, 0.24, 0.17 * sin(i * 2.6))
			var h := 0.26 + 0.14 * absf(sin(i * 1.9 + s))
			var roxo := Color("#8a4fd0") if i % 3 else Color("#c08af0")
			m.em(p, Vector3(8.0 * sin(i * 3.1), 0, 10.0 * cos(i * 2.3))).cilindro(0.05, 0.012, h, 4, Color("#5f8a4a"))
			for k in 3: m.em(p + Vector3(0.05 * cos(k * 2.1 + i), h * (0.62 + 0.24 * k), 0.05 * sin(k * 2.1 + i)), Vector3(0, 40 * i, 0), Vector3(1, 0.7, 1)).bola(0.085 - 0.014 * k, 5, 3, roxo.lightened(0.08 * k))

## A câmera precisa bater em tudo que se vê (telhado, viga, beiral), mesmo onde o jogador passa.
## Usa a própria malha da construção numa camada que só a câmera enxerga.
static func barrar_camera(n: Node3D) -> void:
	for mi in n.get_children():
		if mi is MeshInstance3D and mi.mesh is ArrayMesh and mi.mesh.get_surface_count() > 0: barrar_camera_de(mi)

static func barrar_camera_de(mi: MeshInstance3D) -> void:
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

static func parede(pai: Node3D, pos: Vector3, tam: Vector3, giro := 0.0) -> void:
	var b := StaticBody3D.new()
	var c := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = tam
	c.shape = s
	b.add_child(c)
	b.position = pos; b.rotation_degrees.y = giro
	pai.add_child(b)

## Piso alto com saia em rampa: sobe-se andando, sem degrau que prenda o pé nem laje que se atravesse.
static func piso(pai: Node3D, meio: Vector2, topo: float, saia := 1.6, fundo := -1.0) -> void:
	var b := StaticBody3D.new(); var c := CollisionShape3D.new(); var f := ConvexPolygonShape3D.new(); var p := PackedVector3Array()
	for x: float in [-1.0, 1.0]: for z: float in [-1.0, 1.0]: p.append(Vector3(x * meio.x, topo, z * meio.y)); p.append(Vector3(x * (meio.x + saia), fundo, z * (meio.y + saia)))
	f.points = p; c.shape = f; b.add_child(c); pai.add_child(b)

static func _torre(n: Node3D) -> void:
	var o := Obra.new()
	o.madeira = "mercurio_madeira_meio-prateada"; o.viga = Color("#8a8890"); o.folha_porta = Color("#d86a28")
	var m := o.m
	m.tex("comum_metal_prata", 0.5).em(Vector3(0, -0.5, 0)).cilindro(4.3, 4.2, 0.9, 12, Color("#b4bcc8"))
	m.em(Vector3(0, 0.4, 0)).cilindro(3.7, 3.6, 0.3, 12, Color("#c9d0d9"))
	m.sombras = [[0.7, 3.0, 0.2]]
	m.tex(Casas.CLARA, 0.2).em(Vector3(0, 0.7, 0)).cilindro(2.9, 2.3, 8.6, 12, Color("#ece4d2"))
	m.sombras = []
	m.tex("comum_metal_prata", 0.5)
	for i in 6: Obra.viga_de(m, Vector3(cos(i * TAU / 6 + 0.52) * 2.95, 0.7, sin(i * TAU / 6 + 0.52) * 2.95), Vector3(cos(i * TAU / 6 + 0.52) * 2.34, 9.3, sin(i * TAU / 6 + 0.52) * 2.34), 0.3, Color("#c4ccd6"))
	m.tex()
	for q: Array in [[3.6, 2.78, 0.22], [6.6, 2.56, 0.22]]: m.em(Vector3(0, q[0], 0)).cilindro(q[1], q[1] - 0.02, q[2], 12, Obra.cor(Casas.LARANJA))
	# Mirante: piso, colunas, sino e cobertura.
	m.tex("comum_metal_prata", 0.5).em(Vector3(0, 9.3, 0)).cilindro(2.35, 2.95, 0.35, 12, Color("#c4ccd6"))
	m.em(Vector3(0, 9.65, 0)).cilindro(2.95, 2.95, 0.14, 12, Color("#dde3ea"))
	for i in 6: m.em(Vector3(cos(i * TAU / 6 + 0.52) * 2.45, 9.79, sin(i * TAU / 6 + 0.52) * 2.45)).cilindro(0.17, 0.15, 2.0, 8, Color("#dde3ea"))
	m.tex("comum_metal_latao", 0.5).em(Vector3(0, 10.55, 0)).cilindro(0.72, 0.42, 0.75, 10, Color("#d8a030")); m.em(Vector3(0, 11.3, 0)).cilindro(0.42, 0.1, 0.28, 10, Color("#d8a030"))
	m.tex().em(Vector3(0, 11.79, 0)).cilindro(3.05, 3.05, 0.2, 12, Obra.cor(Casas.LARANJA), Obra.cor("#a84a14"))
	m.tex(Casas.PRATA, 0.5).em(Vector3(0, 11.99, 0)).cilindro(3.0, 0.12, 3.4, 12, Color("#c0c8d2"))
	Casas.asas(m, Vector3(0, 15.6, 0), 1.9)
	for s: float in [-1.0, 1.0]:
		m.em(Vector3(2.2 * s, 7.6, 1.1)).tex()
		for i in 4: m.em(Vector3(2.3 * s, 7.4 - i * 0.28, 0.5), Vector3(0, 0, -s * (42 + i * 13))).prisma([[0.0, 0.16, 0.08, 0.03], [1.5 - i * 0.2, 0.3, 0.07, 0.03], [2.7 - i * 0.4, 0.05, 0.03, 0.01]], Obra.cor(Casas.MARFIM).darkened(0.05 * i))
	# Entrada: portal avançado com porta dupla.
	m.tex(Casas.CLARA, 0.2)
	for s: float in [-1.0, 1.0]: Obra.bloco(m, Vector3(1.22 * s, 0.7, 2.85), Vector3(0.6, 2.7, 0.7), Color("#ece4d2"), 0.05)
	Obra.bloco(m, Vector3(0, 3.35, 2.85), Vector3(3.2, 0.5, 0.8), Color("#ece4d2"), 0.05)
	m.tex(); Obra.bloco(m, Vector3(0, 3.85, 2.85), Vector3(3.4, 0.16, 0.95), Obra.cor(Casas.LARANJA), 0.04)
	o.porta(Vector3(0, 0.7, 3.05), 0.0, [0.0, 0.0, 1.7, 2.5, "dupla"], Color("#b4bcc8"), Color(0, 0, 0, 0), true)
	for s: float in [-1.0, 1.0]: o.lampiao(Vector3(1.22 * s, 2.5, 3.2))
	Casas._degraus(o, 0.0, 3.5, 2.2, "comum_metal_prata", Color("#c9d0d9"))
	o.erguer(n)
	for g: float in [0.0, 45.0]: parede(n, Vector3(0, 4, 0), Vector3(5.4, 8, 5.4), g)
	parede(n, Vector3(0, 1.6, 2.95), Vector3(3.1, 3.6, 0.8))
	piso(n, Vector2(2.75, 2.75), 0.7, 1.7, -0.6)

static func _mural(n: Node3D, prata: bool) -> void:
	var o := Obra.new()
	var m := o.m
	if prata:
		o.madeira = "mercurio_madeira_meio-prateada"; o.viga = Color("#8a8890")
	m.tex(o.madeira, 0.75)
	for sx: float in [-1.0, 1.0]:
		Obra.bloco(m, Vector3(1.2 * sx, -0.3, 0), Vector3(0.16, 2.75, 0.16), o.viga, 0.025)
		Obra.viga_de(m, Vector3(1.2 * sx, 0.0, 0.32), Vector3(1.2 * sx, 0.6, 0), 0.09, o.viga)
	for i in 5: m.em(Vector3(0, 0.98 + i * 0.25, 0)).caixa(Vector3(2.3, 0.242, 0.08), (Color("#c4b8b0") if prata else Color("#b0804e")).lightened(0.05 * (i % 2)))
	for y: float in [0.82, 2.14]: m.em(Vector3(0, y, 0)).caixa(Vector3(2.5, 0.12, 0.14), o.viga)
	if prata: o.duas_aguas(2.4, 0.5, 2.42, 0.3, Casas.PRATA, Color("#b9c0ca"), Obra.cor(Casas.LARANJA), 0.22, 0.24, Obra.cor(Casas.METAL), o.madeira)
	else: o.duas_aguas(2.4, 0.5, 2.42, 0.3, Casas.TELHA, Color("#d0603f"), Obra.cor("#7a2a1e"), 0.22, 0.24, Obra.cor("#c2553a"))
	var papel := [Obra.cor("#fbf0d4"), Obra.cor("#f2dfb4"), Obra.cor("#ffe9b8")]
	for lado: float in [-1.0, 1.0]:
		var k := 0
		for q: Array in [[-0.78, 1.66, 4, 0.42, 0.54], [-0.2, 1.72, -3, 0.46, 0.40], [0.38, 1.6, 2, 0.40, 0.58], [0.88, 1.74, -5, 0.34, 0.38], [-0.24, 1.18, 3, 0.52, 0.36], [0.86, 1.18, 4, 0.38, 0.42]]:
			var r := Vector3(0, 0 if lado > 0 else 180, q[2])
			o.d.tex().em(Vector3(q[0], q[1], 0.05 * lado), r).caixa(Vector3(q[3], q[4], 0.012), papel[k % 3])
			for l in 3: o.d.em(Vector3(q[0], q[1] + q[4] * (0.16 - l * 0.17), 0.059 * lado), r).caixa(Vector3(q[3] * (0.7 - 0.12 * (l % 2)), 0.022, 0.004), Obra.cor("#a07a50"))
			o.d.em(Vector3(q[0], q[1] + q[4] * 0.42, 0.065 * lado)).bola(0.026, 5, 3, Obra.cor("#d8382a"))
			k += 1
	o.erguer(n)
	parede(n, Vector3(0, 1.2, 0), Vector3(2.5, 2.4, 0.3))
	Interagivel.criar(n, Vector3(0, 0, 0.6), "Ler o mural", func() -> void: Jogo.ui.abrir_pedidos(), 2.4)

static func _poco(n: Node3D) -> void:
	var o := Obra.new()
	var m := o.m
	m.tex("gaia_pedra_cinza-quente", 0.4).em(Vector3(0, -0.4, 0)).cilindro(1.12, 1.05, 1.2, 14, Color("#a89d90"))
	# Boca: pedras em anel, com a água lá dentro.
	for i in 14: m.em(Vector3(cos(TAU * i / 14) * 0.96, 0.84, sin(TAU * i / 14) * 0.96), Vector3(0, -rad_to_deg(TAU * i / 14), 0)).caixa(Vector3(0.34, 0.18, 0.41), Color("#bcb1a3").lightened(0.06 * (i % 2)))
	m.tex().em(Vector3(0, 0.805, 0)).cilindro(0.86, 0.86, 0.01, 14, Obra.cor("#3a8cb4"), Obra.cor("#3a8cb4"))
	m.em(Vector3(0.1, 0.82, 0.1)).cilindro(0.45, 0.45, 0.004, 10, Obra.cor("#6ab4d4"))
	m.tex("gaia_madeira_casa", 0.75)
	for sx: float in [-1.0, 1.0]:
		Obra.bloco(m, Vector3(1.02 * sx, 0.6, 0), Vector3(0.16, 1.85, 0.16), o.viga, 0.025)
		Obra.viga_de(m, Vector3(1.02 * sx, 2.0, 0), Vector3(1.02 * sx, 2.42, 0.5), 0.08, o.viga); Obra.viga_de(m, Vector3(1.02 * sx, 2.0, 0), Vector3(1.02 * sx, 2.42, -0.5), 0.08, o.viga)
	m.em(Vector3(-1.2, 1.75, 0), Vector3(0, 0, -90)).cilindro(0.09, 0.09, 2.4, 8, Color("#a87448"))
	m.tex().em(Vector3(-0.2, 1.75, 0), Vector3(0, 0, -90)).cilindro(0.13, 0.13, 0.4, 8, Obra.cor("#d8b880"))
	m.em(Vector3(0, 1.38, 0.12)).caixa(Vector3(0.03, 0.6, 0.03), Obra.cor("#d8b880"))
	Casas._barril(o.d, Vector3(0, 0.88, 0.12), 0.16, 0.26, "gaia_madeira_casa", Color("#a87448"))
	m.tex("comum_metal_ferro", 0.6).em(Vector3(1.24, 1.64, 0)).caixa(Vector3(0.05, 0.28, 0.05), Color("#5a5e6a")); m.em(Vector3(1.34, 1.52, 0)).caixa(Vector3(0.22, 0.05, 0.05), Color("#5a5e6a"))
	o.duas_aguas(2.3, 1.3, 2.42, 0.62, "gaia_telhado_telha-barro", Color("#d0603f"), Obra.cor("#7a2a1e"), 0.25, 0.25, Obra.cor("#c2553a"))
	for x: float in [-1.12, 1.12]:
		m.em(Vector3.ZERO).tex("gaia_madeira_casa", 0.7)
		for s: float in [-1.0, 1.0]: m.tri(Vector3(x, 2.42, -0.65), Vector3(x, 2.42, 0.65), Vector3(x, 3.04, 0), Color("#a87448"), Vector3(x + s, 2.6, 0))
	o.erguer(n)
	parede(n, Vector3(0, 0.5, 0), Vector3(1.9, 1, 1.9))

## Oficina de rua do ferreiro de Mercúrio: bigorna no toco e braseiro.
static func _bigorna_rua(n: Node3D) -> void:
	var m := Malha.new()
	var f := Color("#7a808c")
	m.tex("mercurio_arvore_tronco-prateado", 0.4).em(Vector3(0, -0.2, 0)).cilindro(0.32, 0.28, 0.74, 10, Color("#a8a2a0"), Color("#c8b8a4"))
	m.tex("comum_metal_ferro", 0.7).em(Vector3(0, 0.54, 0)).prisma([[0.0, 0.24, 0.16, 0.03], [0.06, 0.24, 0.16, 0.03], [0.12, 0.14, 0.09, 0.03], [0.18, 0.14, 0.09, 0.03], [0.24, 0.29, 0.14, 0.03], [0.33, 0.31, 0.15, 0.02]], f)
	m.em(Vector3(-0.29, 0.81, 0), Vector3(0, 0, 84), Vector3(0.72, 1, 1.15)).cilindro(0.095, 0.012, 0.32, 8, f.lightened(0.08))
	m.brasa().em(Vector3(0.05, 0.885, 0.02), Vector3(0, 12, 0)).caixa(Vector3(0.34, 0.03, 0.05), Color("#ff8a2c"))
	for i in 3: m.tex("comum_metal_ferro", 0.6).em(Vector3(1.0 + cos(i * TAU / 3) * 0.26, -0.2, sin(i * TAU / 3) * 0.26)).cilindro(0.03, 0.03, 0.8, 6, Color("#5a5e6a"))
	m.em(Vector3(1.0, 0.55, 0)).cilindro(0.24, 0.38, 0.24, 10, Color("#5a5e6a"), Color("#2a1c18"))
	m.brasa()
	for i in 9: m.em(Vector3(1.0 + cos(i * 2.4) * 0.07 * sqrt(i), 0.79, sin(i * 2.4) * 0.07 * sqrt(i)), Vector3(0, i * 40, 0)).bola(0.075, 5, 3, Color(["#ff6a1c", "#ff9a2c", "#ffc24a"][i % 3]))
	m.no(n)
	Jogo.mundo.ambiente.acender(n, Vector3(1.0, 1.05, 0), Color("#ff8a3a"), 0.8, 1.8, 6.5, 1.0, 1.7)
	parede(n, Vector3(0, 0.45, 0), Vector3(0.6, 0.9, 0.4))
	parede(n, Vector3(1.0, 0.45, 0), Vector3(0.7, 0.9, 0.7))

static func _cerca(n: Node3D) -> void:
	var m := Malha.new()
	m.tex("gaia_prop_cerca", 0.3)
	for i in 6: Obra.bloco(m, Vector3(i * 1.2 - 3, -0.3, 0), Vector3(0.15, 1.35, 0.15), Color("#96704a"), 0.035)
	for y: float in [0.42, 0.8]: m.em(Vector3(0, y, 0.08)).caixa(Vector3(6.3, 0.13, 0.06), Color("#b08656"))
	m.no(n)
	parede(n, Vector3(0, 0.45, 0.02), Vector3(6.4, 1.2, 0.2))

static func _poste(n: Node3D) -> void:
	var o := Obra.new()
	var m := o.m
	m.tex("comum_metal_prata", 0.5)
	Obra.bloco(m, Vector3(0, -0.3, 0), Vector3(0.5, 0.62, 0.5), Color("#aab2be"), 0.09)
	m.em(Vector3(0, 0.32, 0)).cilindro(0.12, 0.08, 2.7, 8, Color("#c4ccd6"))
	m.em(Vector3(0, 2.96, 0)).cilindro(0.09, 0.2, 0.1, 8, Color("#dde3ea"))
	m.brasa().em(Vector3(0, 3.06, 0)).cilindro(0.14, 0.19, 0.36, 8, Obra.cor("#ffd48a"))
	m.tex()
	for i in 4: m.em(Vector3(cos(i * PI / 2) * 0.18, 3.24, sin(i * PI / 2) * 0.18)).caixa(Vector3(0.03, 0.38, 0.03), Obra.cor("#8a5a28"))
	m.em(Vector3(0, 3.42, 0)).cilindro(0.29, 0.05, 0.22, 8, Obra.cor(Casas.LARANJA))
	Casas.asas(o.d, Vector3(0, 3.66, 0), 0.34)
	o.luzes.append([Vector3(0, 3.1, 0), Color("#ffb050"), 0.0, 1.7, 9.0, 0.35, 2.6])
	o.erguer(n)
	parede(n, Vector3(0, 1.3, 0), Vector3(0.42, 2.8, 0.42))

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
	piso(n, Vector2(4.5, 3.5), 0.2)
	parede(n, Vector3(-0.2, 0.45, 1.4) + Basis(Vector3.UP, deg_to_rad(35)) * Vector3(-1.3, 0, 0), Vector3(2.6, 0.9, 0.72), 35)
	m.em(Vector3(2.5, 4.2, -2.5), Vector3(0, 0, -7)).caixa(Vector3(3.6, 0.5, 0.9), p)
	m.no(n)

static func _toca(n: Node3D) -> void:
	var m := Malha.new()
	m.varia = 0.09
	m.tex("mercurio_chao_terra-laranja", 0.6)
	for i in 13:
		var a := TAU * i / 13
		m.em(Vector3(cos(a) * 3.4, 0.2, sin(a) * 3.4), Vector3(0, -rad_to_deg(a), 14)).bola(0.95 + (i % 3) * 0.2, 6, 4, Color("#8a4428"), 0.25, i)
		parede(n, Vector3(cos(a) * 3.4, 0.5, sin(a) * 3.4), Vector3(1.7, 1.4, 1.7), -rad_to_deg(a))
	m.tex("mercurio_minerio_mercurio", 0.0)
	for i in 9:
		var a := TAU * i / 9 + 0.3
		m.em(Vector3(cos(a) * 17.5, 0.4, sin(a) * 17.5), Vector3(0, i * 50, 0)).caixa(Vector3(1.0, 2.6 + (i % 4) * 0.7, 0.8), Color("#aeb9c4"), 0.5)
		parede(n, Vector3(cos(a) * 17.5, 1.0, sin(a) * 17.5), Vector3(0.95, 2.4, 0.75), i * 50)
	m.no(n)
	var buraco := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 3.1; c.bottom_radius = 3.1; c.height = 0.06; c.radial_segments = 14
	buraco.mesh = c
	buraco.material_override = Malha.brilhante(Color("#140a08"))
	buraco.position.y = 0.08
	n.add_child(buraco)
	BocaCaverna.abrir_em(n)

## Gruta: morro oco com a boca virada para o +Z da peça. Casa de morcego e de cogumelo que brilha.
const GRUTA_RAIO := 6.0
const GRUTA_ALTO := 4.9
const ROXO := Color("#a050ff")
const AZUL := Color("#40a8ff")

static func _gruta(mundo: Mundo, n: Node3D) -> void:
	var m := Malha.new(); var prata: bool = mundo.id == "mercurio"
	mundo.ambiente.acender(n, Vector3(-2.6, 1.5, -2.4), ROXO, 1.5, 1.9, 8.5, 0.0, 0.01)
	mundo.ambiente.acender(n, Vector3(2.8, 1.2, -1.6), AZUL, 1.2, 1.6, 7.5, 0.0, 0.01)
	mundo.grutas.append(n)
	if mundo.ativo(): _gruta_malha(m, prata); _gruta_vestir(m, n); return
	var obra := Obrando.new()      # o jogador está a caminho: esculpe em segundo plano
	obra.fazer = _gruta_malha.bind(m, prata); obra.acabar = _gruta_vestir.bind(m, n)
	n.add_child(obra)

static func _gruta_vestir(m: Malha, n: Node3D) -> void:
	var mi := m.no(n)
	var b := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var f := ConcavePolygonShape3D.new()
	f.backface_collision = true
	f.set_faces(mi.mesh.get_faces())
	cs.shape = f
	b.add_child(cs)
	n.add_child(b)

static func _gruta_malha(m: Malha, prata: bool) -> void:
	var rd := FastNoiseLite.new()
	rd.seed = 9; rd.frequency = 0.34
	var pedra := Color("#8a4a34") if prata else Color("#7d7c78")
	var topo := Color("#c0683a") if prata else Color("#4f7040")
	var dentro := Color("#4a2a38") if prata else Color("#3a3a50")
	const NI := 22; const NJ := 7
	# A boca é um arco: larga no chão, fecha a meia altura.
	var ponto := func(i: float, j: float, fora: bool) -> Vector3:
		var fi := PI * 0.5 * j / NJ
		var boca := deg_to_rad(33.0) * sqrt(maxf(0.0, 1.0 - pow(fi / deg_to_rad(52.0), 2.0)))
		var th := lerpf(boca, TAU - boca, i / NI)
		var d := Vector3(sin(th) * cos(fi), sin(fi), cos(th) * cos(fi))
		var k := 1.0 + rd.get_noise_3dv(d * 5.0 + Vector3.ONE * (3.0 if fora else 0.0)) * (0.30 if fora else 0.20)
		return d * Vector3(8.6, 6.9, 8.6) * k - Vector3.UP * 0.5 if fora else d * Vector3(GRUTA_RAIO, GRUTA_ALTO, GRUTA_RAIO) * k - Vector3.UP * 0.12
	m.sombras = [[-0.4, 2.2, 0.45]]
	# Por fora a malha é duas vezes mais fina: a pedra quebra e o musgo desce em língua, sem placa lisa.
	var musgo := "gaia_arbusto_folhas" if not prata else "mercurio_chao_terra-laranja"
	for j in NJ * 2:
		for i in NI * 2:
			var a: Vector3 = ponto.call(i * 0.5, j * 0.5, true); var b: Vector3 = ponto.call(i * 0.5 + 0.5, j * 0.5, true)
			var c: Vector3 = ponto.call(i * 0.5 + 0.5, j * 0.5 + 0.5, true); var d: Vector3 = ponto.call(i * 0.5, j * 0.5 + 0.5, true)
			for q: Array in ([[a, b, c], [a, c, d]] if (i + j) % 2 else [[a, b, d], [b, c, d]]):
				var g: Vector3 = (q[0] + q[1] + q[2]) / 3.0
				var ny := absf(((q[1] - q[0]) as Vector3).cross(q[2] - q[0]).normalized().y)
				var v := ny + rd.get_noise_3dv(g * 1.3) * 0.55 + (g.y - 4.4) * 0.13
				var verde := v > 0.74
				m.tex(musgo if verde else "comum_pedra_molhada" if not prata else "mercurio_chao_terra-laranja", 0.85 if not verde else 0.8)
				var cor := topo.darkened(0.16 * (1.0 - ny)) if verde else pedra.lerp(topo, 0.45 * smoothstep(0.5, 0.74, v)).darkened(0.22 * smoothstep(2.4, 0.0, g.y))
				m.tri(q[0], q[1], q[2], cor, g * 0.5)
	for j in NJ:
		for i in NI:
			var a: Vector3 = ponto.call(i, j, false); var b: Vector3 = ponto.call(i + 1, j, false)
			var c: Vector3 = ponto.call(i + 1, j + 1, false); var d: Vector3 = ponto.call(i, j + 1, false)
			m.tex("comum_pedra_molhada", 0.85)
			var cor := dentro.lightened(0.10 * absf(sin(i * 2.7 + j)))
			var ref := (a + c) * 0.9
			m.tri(a, b, c, cor, ref); m.tri(a, c, d, cor, ref)
		# Beira da boca: liga o lado de fora ao de dentro.
		m.tex("comum_pedra_molhada" if not prata else "mercurio_chao_terra-laranja", 0.85)
		for i: int in [0, NI]:
			var a: Vector3 = ponto.call(i, j, true); var b: Vector3 = ponto.call(i, j + 1, true)
			var c: Vector3 = ponto.call(i, j + 1, false); var d: Vector3 = ponto.call(i, j, false)
			var ref := (a + c) * 0.5 - Vector3(0, 0, 3.0)
			m.tri(a, b, c, pedra.darkened(0.12), ref); m.tri(a, c, d, pedra.darkened(0.12), ref)
	# Estalactites no teto e pedra grande de cada lado da entrada.
	for i in 11:
		var a := i * 2.399; var r := 0.8 + 3.4 * float(i % 5) / 4.0
		var y := GRUTA_ALTO * sqrt(1.0 - pow(r / GRUTA_RAIO, 2.0)) + 0.25
		var h := 0.7 + 0.6 * absf(sin(i * 3.1))
		m.em(Vector3(cos(a) * r, y, sin(a) * r - 0.6), Vector3(180, i * 40, 0)).cilindro(0.24, 0.02, h, 5, dentro.lightened(0.10))
	m.sombras = [[-0.3, 1.0, 0.45]]
	for q: Array in [[Vector3(-4.5, 0.6, 7.4), Vector3(1.4, 1.7, 1.3), 3], [Vector3(4.7, 0.4, 7.2), Vector3(1.6, 1.3, 1.2), 5], [Vector3(6.3, 0.1, 8.5), Vector3(0.8, 0.7, 0.8), 8], [Vector3(-6.4, 0.1, 8.7), Vector3(0.7, 0.6, 0.8), 11]]:
		m.tex("mercurio_chao_terra-laranja" if prata else "comum_pedra_molhada", 0.8)
		Natureza.pedra(m, q[0], q[1], pedra, q[2], 12, Color(topo, 0.8))
	# Cogumelo preso na parede: não se colhe, só ilumina o caminho.
	m.tex()
	m.sombras = []
	var roxo := ROXO; var azul := AZUL
	for i in 12:
		var th := deg_to_rad(52.0 + i * 23.5)
		var p := Vector3(sin(th) * 5.0, 0.7 + 1.0 * absf(sin(i * 2.3)), cos(th) * 5.0)
		var cor := roxo if i % 2 else azul
		for k in 3:
			var o := p + Vector3(0.22 * (k - 1), 0.24 * (k % 2), 0).rotated(Vector3.UP, th)
			m.tex().em(o, Vector3(12, rad_to_deg(th), 0)).cilindro(0.20 - 0.04 * k, 0.03, 0.13, 7, cor.darkened(0.25))
			m.brasa().em(o - Vector3.UP * 0.03).cilindro(0.13 - 0.03 * k, 0.19 - 0.04 * k, 0.03, 7, cor)
