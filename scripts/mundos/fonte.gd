class_name Fonte
extends RefCounted
## Fonte de Hermes: bacia de pedra clara, mercúrio de verdade caindo das taças e o deus em prata.
## A estátua sai do mesmo escultor dos moradores (Corpo), posada uma vez e congelada numa malha só.

const PRATA := Color("#a4adba")
const OURO := Color("#e0a63a")
const ESC := 1.62

## Giro de cada junta, em graus. Ele acaba de pousar: um pé no pedestal, o braço mostra o caminho.
const POSE := {"quadril": Vector3(-7, -14, 0), "tronco": Vector3(-3, 6, 2), "peito": Vector3(2, 8, 3), "cabeca": Vector3(12, 8, -4),
	"braco_d": Vector3(14, 0, 152), "ante_d": Vector3(10, 0, 12), "braco_e": Vector3(16, 0, -50), "ante_e": Vector3(58, 0, -26),
	"coxa_e": Vector3(10, 0, -2), "canela_e": Vector3(-6, 0, 0), "coxa_d": Vector3(-16, 0, 5), "canela_d": Vector3(-62, 0, 0), "pe_d": Vector3(-24, 0, 0)}

static func erguer(n: Node3D) -> void:
	var o := Obra.new()
	var m := o.m
	var pedra := Color("#dcd3c4")
	var clara := Color("#ece6da")
	# Degraus e bacia de oito lados.
	m.tex("comum_metal_prata", 0.5)
	m.sombras = [[-0.2, 0.35, 0.30]]
	m.em(Vector3(0, -0.3, 0), Vector3(0, 22.5, 0)).cilindro(3.75, 3.7, 0.48, 8, Color("#aeb6c2"), Color("#c3cad4"))
	m.sombras = []
	m.tex("mercurio_parede_pedra-clara", 0.4)
	for i in 8:
		var a := TAU * i / 8 + PI / 8; var b := TAU * (i + 1) / 8 + PI / 8
		var pa := Vector3(cos(a), 0, sin(a)); var pb := Vector3(cos(b), 0, sin(b))
		m.em(Vector3.ZERO)
		var y0 := Vector3(0, 0.18, 0); var y1 := Vector3(0, 0.80, 0)
		m.quad(pa * 3.05 + y0, pb * 3.05 + y0, pb * 3.0 + y1, pa * 3.0 + y1, pedra, Vector3.ZERO)
		m.quad(pa * 2.62 + y0, pb * 2.62 + y0, pb * 2.62 + y1, pa * 2.62 + y1, pedra.darkened(0.35), (pa + pb) * 3.0)
	for i in 8:            # borda em lajes, com pilarete em cada canto
		var a := TAU * i / 8 + PI / 8; var b := TAU * (i + 1) / 8 + PI / 8
		var pa := Vector3(cos(a), 0, sin(a)) * 2.83; var pb := Vector3(cos(b), 0, sin(b)) * 2.83
		m.tex("comum_metal_prata", 0.9)
		Obra.viga_de(m, pa + Vector3(0, 0.86, 0), pb + Vector3(0, 0.86, 0), 0.15, clara, 0.58)
		m.tex("mercurio_parede_pedra-clara", 0.4)
		Obra.bloco(m, pa * 1.02 + Vector3(0, 0.1, 0), Vector3(0.62, 0.94, 0.62), clara, 0.1, Vector3(0, -rad_to_deg(a), 0))
		m.tex().em(pa * 1.02 + Vector3(0, 1.04, 0), Vector3(0, -rad_to_deg(a), 0)).prisma([[0.0, 0.2, 0.2, 0.05], [0.10, 0.12, 0.12, 0.04]], Obra.cor(Casas.LARANJA))
	# Pedestal: base, fuste canelado, cinta de ouro e capitel.
	m.tex("mercurio_parede_pedra-clara", 0.4)
	m.em(Vector3(0, 0.2, 0)).cilindro(1.0, 0.86, 0.75, 8, pedra)
	m.em(Vector3(0, 0.95, 0)).cilindro(0.92, 0.70, 0.16, 8, clara)
	for i in 12: m.em(Vector3(cos(i * TAU / 12) * 0.50, 1.1, sin(i * TAU / 12) * 0.50)).cilindro(0.15, 0.13, 1.0, 6, clara.darkened(0.04 * (i % 2)))
	m.em(Vector3(0, 1.1, 0)).cilindro(0.52, 0.48, 1.0, 12, pedra.darkened(0.25))
	m.em(Vector3(0, 2.08, 0)).cilindro(0.62, 0.84, 0.18, 12, clara); m.em(Vector3(0, 2.26, 0)).cilindro(0.88, 0.88, 0.14, 12, clara.lightened(0.1))
	m.tex("comum_metal_latao", 0.7).em(Vector3(0, 1.98, 0)).cilindro(0.66, 0.66, 0.09, 12, OURO); m.em(Vector3(0, 1.12, 0)).cilindro(0.72, 0.68, 0.08, 12, OURO)
	for i in 4:            # taças em concha de onde o mercúrio cai
		var a := TAU * i / 4 + PI / 4
		var d := Vector3(cos(a), 0, sin(a))
		m.tex("comum_metal_prata", 0.6)
		Obra.viga_de(m, d * 0.6 + Vector3(0, 1.32, 0), d * 1.02 + Vector3(0, 1.42, 0), 0.16, PRATA)
		m.em(d * 1.14 + Vector3(0, 1.34, 0)).cilindro(0.12, 0.34, 0.2, 10, PRATA, PRATA.darkened(0.3))
	# Rochedo prateado em que ele pousa.
	m.tex("comum_metal_prata", 0.6)
	Natureza.pedra(m, Vector3(0, 2.44, 0), Vector3(0.52, 0.34, 0.5), PRATA, 4, 11, Color(0, 0, 0, 0), 0.1)
	o.erguer(n)
	# Estátua: inteira até 24 m; dali em diante, e na sombra, a versão de poucos triângulos.
	var inteira := Malha.new(); var simples := Malha.new()
	var a1 := MeshInstance3D.new(); var a2 := MeshInstance3D.new()
	n.add_child(a1); n.add_child(a2)
	var pe := Vector3(0.0, 2.63, 0)
	if Jogo.mundo.ativo():
		_hermes(inteira, pe, false); _hermes(simples, pe, true)
		a1.mesh = inteira.pronta(); a2.mesh = simples.pronta()
	else:                  # o jogador está a caminho: esculpe em segundo plano
		var obra := Obrando.new()
		obra.fazer = func() -> void: _hermes(inteira, pe, false); _hermes(simples, pe, true)
		obra.acabar = func() -> void: a1.mesh = inteira.pronta(); a2.mesh = simples.pronta()
		n.add_child(obra)
	a1.visibility_range_end = 24.0
	a1.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	a2.visibility_range_begin = 24.0
	# Mercúrio: espelho da bacia, das taças e os quatro fios que caem.
	var l := Malha.new()
	l.varia = 0.0
	l.tex()
	for i in 24: l.em(Vector3(0, 0.62, 0)).tri(Vector3.ZERO, Vector3(cos(TAU * i / 24), 0, sin(TAU * i / 24)) * 2.8, Vector3(cos(TAU * (i + 1) / 24), 0, sin(TAU * (i + 1) / 24)) * 2.8, Color.WHITE, Vector3.DOWN * 9)
	for i in 4:
		var a := TAU * i / 4 + PI / 4
		var d := Vector3(cos(a), 0, sin(a)); var s := Vector3(-sin(a), 0, cos(a))
		l.em(d * 1.14 + Vector3(0, 1.55, 0)).cilindro(0.31, 0.31, 0.004, 10, Color.WHITE)
		l.em(Vector3.ZERO)
		var antes: Array = []
		for k in 7:
			var u := k / 6.0
			var c := d * (1.42 + 0.42 * u) + Vector3(0, 1.56 - 0.94 * u * u, 0)
			var w := lerpf(0.16, 0.10, u) * (1.0 + 0.6 * smoothstep(0.85, 1.0, u))
			var linha := [c - s * w, c + d * 0.05, c + s * w, c - d * 0.03]
			if k > 0:
				for q in 4: l.quad(antes[q], antes[(q + 1) % 4], linha[(q + 1) % 4], linha[q], Color(0.0, 1.0, 1.0), c)
			antes = linha
	var li := l.no(n)
	li.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mt := ShaderMaterial.new()
	mt.shader = load("res://recursos/sombreadores/mercurio.gdshader")
	mt.set_shader_parameter("ruido", load("res://recursos/texturas/comum/ruido.png"))
	li.material_override = mt
	var b := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var cy := CylinderShape3D.new()
	cy.radius = 3.1; cy.height = 2.0
	cs.shape = cy
	b.add_child(cs)
	n.add_child(b)

## Esculpe, posa e cola na malha, com tudo virado em prata.
static func _hermes(m: Malha, pe: Vector3, longe: bool) -> void:
	estatua(m, pe, longe, {"sexo": "m", "altura": 1.86, "pele": "#d8dee8", "roupa": "#c2cad6", "roupa2": "#eef2f8", "calca": "#d8dee8", "bota": "#b4bcc8", "cor_cabelo": "#aab2be", "olhos": "#c0c8d4",
		"cabelo": "cacheado", "traje": "tunica", "manga": "curta", "capa": "#b2bac8", "chapeu": "elmo", "metal": "#cfd6e0"}, POSE, ESC)

## Estátua de qualquer morador do Corpo. Com `pedra`, sai no mármore dessa cor; sem ela, em prata com asas.
static func estatua(m: Malha, pe: Vector3, longe: bool, visual: Dictionary, pose: Dictionary, esc: float, pedra := Color(0, 0, 0, 0)) -> void:
	var c := Corpo.new(visual)
	c.longe = longe
	var pos := c.juntas()
	var pais: Dictionary = Corpo.INFO.pai.duplicate()
	pais.punho_d = "mao_d"; pais.punho_e = "mao_e"
	for k: String in ["palpebra", "boca", "sob_e", "sob_d"]: pais[k] = "cabeca"
	for l: String in ["d", "e"]: pos["punho_" + l] = ModeloHumano._v(Corpo.INFO.pegada["centro_" + l]) * c.esc
	var ix := {}; var rep := {}; var g: Array[Transform3D] = []; var onde := {}
	for k: String in pais:
		var pai: String = pais[k]
		ix[k] = g.size()
		rep[k] = pos[k] + (rep[pai] if pai != "" else Vector3.ZERO)
		var r: Vector3 = pose.get(k, Vector3.ZERO)
		var t := Transform3D(Basis.from_euler(r * PI / 180.0), pos[k])
		onde[k] = (onde[pai] * t) if pai != "" else t
		g.append(onde[k] * Transform3D(Basis.IDENTITY, -rep[k]))
	var a := c.esculpir(ix, rep)
	var base := Transform3D(Basis.from_scale(Vector3.ONE * esc), pe) * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
	base = base * Transform3D(Basis.IDENTITY, -Vector3(onde.pe_e.origin.x, onde.pe_e.origin.y - 0.07, onde.pe_e.origin.z))
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var no: PackedVector3Array = a[Mesh.ARRAY_NORMAL]; var cor: PackedColorArray = a[Mesh.ARRAY_COLOR]
	var os: PackedInt32Array = a[Mesh.ARRAY_BONES]; var pw: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var camada: float = Dados.texturas["comum_metal_prata"].camada / 255.0
	for i: int in a[Mesh.ARRAY_INDEX]:
		var p := Vector3.ZERO; var q := Vector3.ZERO
		for k in 4:
			var w := pw[i * 4 + k]
			if w <= 0.0: continue
			var t := g[os[i * 4 + k]]
			p += t * v[i] * w; q += t.basis * no[i] * w
		p = base * p; q = (base.basis * q).normalized()
		m._v.append(p); m._n.append(q)
		var l := cor[i].get_luminance()
		var e := lerpf(0.25, 0.47, smoothstep(0.15, 0.85, l)) * lerpf(0.86, 1.06, smoothstep(2.6, 5.4, p.y))
		if pedra.a > 0.0: m._c.append(m._tinta(pedra * lerpf(0.72, 1.0, smoothstep(0.35, 0.95, l)) * lerpf(0.84, 1.0, smoothstep(pe.y, pe.y + 2.0, p.y))))
		else: m._c.append(Color(e * 0.97, e, e * 1.05, camada))
		m._uv.append((Vector2(p.x, p.y) if absf(q.z) > absf(q.x) else Vector2(p.z, p.y)) * 0.9)
	if pedra.a > 0.0: return
	# Asas no elmo e nos calcanhares.
	for s: float in [-1.0, 1.0]:
		_asa(m, base * onde.cabeca * (Corpo.CRANIO * c.esc + Vector3(0.135 * s, 0.25, 0.02)), base.basis * onde.cabeca.basis, s, 0.40)
		for l: String in ["pe_e", "pe_d"]: _asa(m, base * onde[l] * Vector3(0.05 * s, 0.02, 0.05), base.basis * onde[l].basis, s, 0.27)
	# Caduceu na mão esquerda: haste, duas serpentes em hélice e asas.
	var mao: Vector3 = base * onde.punho_e.origin
	m.tex("comum_metal_latao", 0.8)
	m.em(mao + Vector3(0, -0.95, 0)).cilindro(0.030, 0.036, 2.15, 8, OURO)
	m.em(mao + Vector3(0, 1.28, 0)).bola(0.10, 9, 6, OURO.lightened(0.2))
	for s: float in [0.0, PI]:
		var antes := Vector3.INF
		var voltas := 9 if longe else 24
		for k in voltas + 1:
			var u := k / float(voltas)
			var r := lerpf(0.05, 0.19, u) * (1.0 if u < 0.93 else 0.75)
			var p := mao + Vector3(cos(u * TAU * 1.75 + s) * r, 0.12 + u * 0.98, sin(u * TAU * 1.75 + s) * r)
			if antes != Vector3.INF: Obra.viga_de(m.em(Vector3.ZERO), antes, p, lerpf(0.025, 0.05, u), OURO.lightened(0.1))
			antes = p
		m.em(antes, Vector3(0, -rad_to_deg(TAU * 1.75 + s), 0), Vector3(1.4, 0.8, 0.9)).bola(0.055, 7, 4, OURO.lightened(0.25))
	for s: float in [-1.0, 1.0]: _asa(m, mao + Vector3(0.05 * s, 1.18, 0), Basis.IDENTITY, s, 0.55)

## Asa de quatro penas em leque, abrindo para o lado s.
static func _asa(m: Malha, p: Vector3, b: Basis, s: float, tam: float) -> void:
	m.tex("comum_metal_prata", 0.6)
	b = b.orthonormalized()
	for i in 4:
		m.t = Transform3D(b * Basis.from_euler(Vector3(0, 0, -s * deg_to_rad(18 + i * 21))), p)
		var l := tam * (1.0 - i * 0.16)
		m.prisma([[0.0, 0.05 * tam, 0.06 * tam, 0.01], [l * 0.6, 0.12 * tam, 0.05 * tam, 0.012], [l, 0.02 * tam, 0.02 * tam, 0.003]], PRATA.lightened(0.18 - 0.06 * i))
