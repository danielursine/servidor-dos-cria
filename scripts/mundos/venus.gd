class_name Venus
extends RefCounted
## Construções dos Jardins de Afrodite: prédios gregos em mármore rosado, fonte da concha,
## arco de rosas, vasos e a árvore do Bananarangue.
## Os três prédios vêm de recursos/modelos (fora do Git); sem eles, vale a versão em código daqui.

const CLARO := Color("#fbeee8")
const ROSADO := Color("#f3cfcb")
const FUNDO := Color("#dba9a8")
const COBRE := Color("#d98a78")
const REBOCO := "gaia_parede_reboco-creme"

## [meia largura, meio comprimento, altura do piso] de cada prédio, para a rampa de entrada.
const PISO := {"templo": [6.1, 13.2, 0.6], "stoa": [7.35, 2.4, 0.35], "terraco": [5.9, 5.1, 0.55]}

static func grego(n: Node3D, qual: String) -> void:
	var malha: Mesh = Modelos.pegar("grego_%s.res" % qual) if Modelos.tem("grego_%s.res" % qual) else Malha.guardada("grego_reserva_" + qual, func() -> Mesh: return _reserva(qual))
	var mi := MeshInstance3D.new()
	mi.mesh = malha
	mi.material_override = Malha.material()
	n.add_child(mi)
	var b := StaticBody3D.new()
	var c := CollisionShape3D.new()
	var f := ConcavePolygonShape3D.new()
	f.backface_collision = true
	f.set_faces(malha.get_faces())
	c.shape = f
	b.add_child(c)
	# Degrau de verdade trava o pé: uma rampa por cima deixa subir de qualquer lado.
	var p: Array = PISO[qual]
	var r := CollisionShape3D.new()
	var cv := ConvexPolygonShape3D.new()
	var pts := PackedVector3Array()
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			pts.append(Vector3(sx * p[0], p[2], sz * p[1])); pts.append(Vector3(sx * (p[0] + p[2] * 1.6), -0.1, sz * (p[1] + p[2] * 1.6)))
	cv.points = pts
	r.shape = cv
	b.add_child(r)
	n.add_child(b)

static func _coluna(m: Malha, p: Vector3, alt: float, r: float, cor := CLARO) -> void:
	m.tex(REBOCO, 0.95)
	m.em(p).caixa(Vector3(r * 3.0, r * 0.9, r * 3.0), ROSADO)
	m.em(p + Vector3(0, r * 0.45, 0)).cilindro(r * 1.35, r * 1.12, r * 0.45, 12, cor)
	for i in 10: m.em(p + Vector3(cos(i * TAU / 10) * r * 0.80, r * 0.9, sin(i * TAU / 10) * r * 0.80)).cilindro(r * 0.27, r * 0.22, alt - r * 2.3, 5, cor.darkened(0.03 * (i % 2)))
	m.em(p + Vector3(0, r * 0.9, 0)).cilindro(r * 0.92, r * 0.76, alt - r * 2.3, 10, FUNDO)
	m.em(p + Vector3(0, alt - r * 1.4, 0)).cilindro(r * 0.85, r * 1.45, r * 0.7, 12, cor)
	for l: float in [-1.0, 1.0]: m.em(p + Vector3(r * 1.32 * l, alt - r * 0.95, 0), Vector3(90, 0, 0)).cilindro(r * 0.42, r * 0.42, r * 1.7, 9, ROSADO)
	m.em(p + Vector3(0, alt - r * 0.4, 0)).caixa(Vector3(r * 3.1, r * 0.8, r * 2.6), cor)

static func _reserva(qual: String) -> Mesh:
	var m := Malha.new(); m.varia = 0.03
	var p: Array = PISO[qual]; var x: float = p[0]; var z: float = p[1]; var h: float = p[2]
	var alt: float = {"templo": 4.6, "stoa": 2.9, "terraco": 2.7}[qual]
	m.tex(REBOCO, 0.95)
	m.em(Vector3(0, h * 0.25, 0)).caixa(Vector3(x * 2 + 0.8, h * 0.5, z * 2 + 0.8), FUNDO); m.em(Vector3(0, h * 0.75, 0)).caixa(Vector3(x * 2, h * 0.5, z * 2), CLARO)
	var nx := maxi(2, int(x * 2 / 2.4)); var nz := maxi(2, int(z * 2 / 2.6))
	for i in nx + 1:
		for l: float in [-1.0, 1.0]: if qual != "stoa" or l > 0.0: _coluna(m, Vector3(lerpf(-x + 0.5, x - 0.5, i / float(nx)), h, (z - 0.5) * l), alt, 0.32)
	if qual == "templo": for i in range(1, nz): for l: float in [-1.0, 1.0]: _coluna(m, Vector3((x - 0.5) * l, h, lerpf(-z + 0.5, z - 0.5, i / float(nz))), alt, 0.32)
	m.tex(REBOCO, 0.95)
	var cz := -z * 0.35 if qual == "stoa" else 0.0; var fz := z * (0.7 if qual != "stoa" else 0.5)
	for l: float in [-1.0, 1.0]: m.em(Vector3(x * 0.68 * l, h + alt * 0.5, cz)).caixa(Vector3(0.3, alt, fz * 2), ROSADO)
	m.em(Vector3(0, h + alt * 0.5, cz - fz)).caixa(Vector3(x * 1.36, alt, 0.3), ROSADO)
	for l: float in [-1.0, 1.0]: m.em(Vector3(x * 0.42 * l, h + alt * 0.5, cz + fz)).caixa(Vector3(x * 0.52, alt, 0.3), ROSADO)
	m.em(Vector3(0, h + alt + 0.3, 0)).caixa(Vector3(x * 2, 0.6, z * 2), CLARO)
	var y := h + alt + 0.6; var c := x * 0.42
	m.tex("gaia_telhado_telha-barro", 0.95).em(Vector3.ZERO)
	for l: float in [-1.0, 1.0]: m.quad(Vector3((x + 0.35) * l, y, -z - 0.3), Vector3((x + 0.35) * l, y, z + 0.3), Vector3(0, y + c, z + 0.3), Vector3(0, y + c, -z - 0.3), Color("#d9707f"), Vector3(0, y - 3, 0))
	m.tex(REBOCO, 0.95)
	for l: float in [-1.0, 1.0]: m.tri(Vector3(-x, y, z * l), Vector3(x, y, z * l), Vector3(0, y + c, z * l), ROSADO, Vector3(0, y, 0))
	return m.pronta()

## Coluna solta do caminho. "quebrada" deixa um toco e o tambor caído ao lado.
static func coluna(n: Node3D, quebrada: bool) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = Malha.guardada("venus_coluna_%s" % quebrada, func() -> Mesh:
		var m := Malha.new(); m.varia = 0.03
		if not quebrada:
			_coluna(m, Vector3.ZERO, 3.7, 0.30)
			m.tex(REBOCO, 0.95).em(Vector3(0, 3.70, 0)).cilindro(0.20, 0.44, 0.34, 9, CLARO)
			_rosas(m, Vector3(0, 4.05, 0), 0.36, 9, 1)
		else:
			_coluna(m, Vector3.ZERO, 1.9, 0.30)
			m.tex(REBOCO, 0.95)
			for i in 2: m.em(Vector3(0.95 + 0.75 * i, 0.27, 0.3 + 0.35 * i), Vector3(90, 60 + 40 * i, 0)).cilindro(0.29, 0.27, 0.75, 10, ROSADO)
			_rosas(m, Vector3(-0.35, 0.12, 0.40), 0.30, 7, 2)
		return m.pronta())
	mi.material_override = Malha.material()
	n.add_child(mi)
	Estruturas.parede(n, Vector3(0, 1.4, 0), Vector3(0.9, 2.8, 0.9))
	if quebrada: for i in 2: Estruturas.parede(n, Vector3(0.95 + 0.75 * i, 0.35, 0.3 + 0.35 * i) + Basis(Vector3.UP, deg_to_rad(60 + 40 * i)) * Vector3(0, 0, 0.38), Vector3(0.6, 0.75, 0.8), 60 + 40 * i)

## Moita redonda de rosa: folhas por baixo, botões de duas voltas por cima.
static func _rosas(m: Malha, p: Vector3, r: float, q: int, sem: int, cores := ["#d8344f", "#ff9cc0", "#fff0f4"]) -> void:
	m.tex("gaia_arbusto_folhas", 0.9)
	m.em(p, Vector3(0, sem * 40, 0), Vector3(1, 0.75, 1)).bola(r, 8, 5, Color("#4f8a46"), 0.18, sem)
	m.tex()
	for i in q:
		var a := i * 2.399 + sem; var y := 1.0 - 0.95 * (i + 0.5) / q; var h := sqrt(1.0 - y * y)
		var o := p + Vector3(cos(a) * h, y * 0.75, sin(a) * h) * r * 0.98; var c := Color(cores[(i + sem) % cores.size()])
		var g := Vector3(rad_to_deg(sin(a) * h), 0, -rad_to_deg(cos(a) * h))
		m.em(o, g).tubo(r * 0.14, r * 0.42, r * 0.24, 6, c.darkened(0.12), c)
		m.em(o, g).cilindro(r * 0.10, r * 0.25, r * 0.30, 5, c.darkened(0.05), c.lightened(0.22))

## Vaso de mármore com roseira; a cor muda com o lugar.
static func vaso(n: Node3D, v: int) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = Malha.guardada("venus_vaso_%d" % (v % 3), func() -> Mesh:
		var m := Malha.new(); m.varia = 0.03; m.tex(REBOCO, 0.95)
		m.em(Vector3(0, 0.09, 0)).caixa(Vector3(0.62, 0.18, 0.62), FUNDO)
		m.em(Vector3(0, 0.18, 0)).cilindro(0.24, 0.13, 0.16, 10, ROSADO); m.em(Vector3(0, 0.34, 0)).cilindro(0.15, 0.40, 0.34, 10, CLARO); m.em(Vector3(0, 0.68, 0)).cilindro(0.40, 0.34, 0.10, 10, CLARO); m.em(Vector3(0, 0.78, 0)).cilindro(0.44, 0.44, 0.07, 10, ROSADO)
		m.tex("comum_metal_latao", 0.9).em(Vector3(0, 0.63, 0)).cilindro(0.405, 0.405, 0.05, 10, COBRE)
		_rosas(m, Vector3(0, 0.98, 0), 0.40, 13, v % 3, [["#d8344f", "#e8566a", "#ff9cc0"], ["#fff6ee", "#ffd9e4", "#fff0f4"], ["#7f98f0", "#5f7fe0", "#c9d6ff"]][v % 3])
		return m.pronta())
	mi.material_override = Malha.material()
	mi.visibility_range_end = 60.0
	n.add_child(mi)
	Estruturas.parede(n, Vector3(0, 0.6, 0), Vector3(0.8, 1.2, 0.8))

## Arco de treliça coberto de rosas por cima do caminho.
static func arco(n: Node3D, vao: float) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = Malha.guardada("venus_arco_%.1f" % vao, func() -> Mesh:
		var m := Malha.new(); m.varia = 0.03
		var x := vao * 0.5
		var pt := func(k: float, z: float, r: float) -> Vector3: return Vector3(-cos(PI * k) * (x + r), 2.3 + sin(PI * k) * (x * 0.72 + r), z)
		for z: float in [-0.42, 0.42]:
			m.tex(REBOCO, 0.95)
			for l: float in [-1.0, 1.0]: Obra.bloco(m, Vector3(x * l, 0, z), Vector3(0.26, 2.3, 0.26), CLARO, 0.04)
			for i in 10: Obra.viga_de(m.em(Vector3.ZERO), pt.call(i / 10.0, z, 0.0), pt.call((i + 1) / 10.0, z, 0.0), 0.17, CLARO)
		for i in 9: Obra.viga_de(m.em(Vector3.ZERO), pt.call((i + 1) / 10.0, -0.42, 0.0), pt.call((i + 1) / 10.0, 0.42, 0.0), 0.09, ROSADO)
		for i in 15: _rosas(m, pt.call(i / 14.0, 0.34 * sin(i * 2.3), 0.12), 0.34 + 0.07 * sin(i * 1.7), 8, i)
		for l: float in [-1.0, 1.0]: for i in 3: _rosas(m, Vector3(x * l + 0.12 * sin(i * 2.0), 0.25 + 0.8 * i, 0.32 * cos(i * 2.5)), 0.32 - 0.03 * i, 7, i + 3)
		return m.pronta())
	mi.material_override = Malha.guardado("vento_enfeite_v", func() -> Material: return Malha.material_novo(0.0, {"vento": 0.02}))
	n.add_child(mi)
	for l: float in [-1.0, 1.0]: Estruturas.parede(n, Vector3(vao * 0.5 * l, 1.2, 0), Vector3(0.5, 2.4, 1.2))

## Afrodite saindo da concha, vestida até o pé, uma pomba na mão erguida.
const POSE := {"quadril": Vector3(0, -8, 4), "tronco": Vector3(-2, 5, -4), "peito": Vector3(-3, 6, -2), "cabeca": Vector3(6, 14, 5),
	"braco_d": Vector3(38, 0, 38), "ante_d": Vector3(62, 0, 10), "braco_e": Vector3(8, 0, -14), "ante_e": Vector3(24, 0, 10), "coxa_e": Vector3(8, 0, -2), "canela_e": Vector3(-10, 0, 0)}
const DEUSA := {"sexo": "f", "altura": 1.80, "pele": "#ffffff", "roupa": "#e8e8e8", "roupa2": "#ffffff", "calca": "#e0e0e0", "bota": "#d0d0d0", "cor_cabelo": "#c8c8c8", "olhos": "#d0d0d0", "cabelo": "longo", "traje": "vestido", "manga": "larga", "chapeu": "coroa", "metal": "#e8e8e8"}

static func fonte(n: Node3D) -> void:
	var m := Malha.new(); m.varia = 0.03
	m.tex(REBOCO, 0.95); m.sombras = [[-0.2, 0.35, 0.25]]
	m.em(Vector3(0, -0.3, 0)).cilindro(3.95, 3.85, 0.46, 16, FUNDO, ROSADO)
	m.sombras = []
	for i in 16:
		var a := TAU * i / 16; var b := TAU * (i + 1) / 16
		var pa := Vector3(cos(a), 0, sin(a)); var pb := Vector3(cos(b), 0, sin(b)); var y0 := Vector3(0, 0.15, 0); var y1 := Vector3(0, 0.74, 0)
		m.tex(REBOCO, 0.95).em(Vector3.ZERO)
		m.quad(pa * 3.05 + y0, pb * 3.05 + y0, pb * 3.15 + y1, pa * 3.15 + y1, ROSADO if i % 2 else CLARO, Vector3.ZERO)
		m.quad(pa * 2.72 + y0, pb * 2.72 + y0, pb * 2.72 + y1, pa * 2.72 + y1, FUNDO.darkened(0.2), (pa + pb) * 3.0)
		Obra.viga_de(m, pa * 2.94 + Vector3(0, 0.78, 0), pb * 2.94 + Vector3(0, 0.78, 0), 0.14, CLARO, 0.52)
		if i % 4 == 0:
			m.tex("comum_metal_latao", 0.9).em(pa * 3.13 + Vector3(0, 0.44, 0), Vector3(0, -rad_to_deg(a), 0), Vector3(0.4, 1, 1)).bola(0.15, 9, 6, COBRE)
	# Pedestal de onda e a concha aberta em leque, com nervura e beira de cobre.
	m.tex(REBOCO, 0.95).em(Vector3(0, 0.1, 0)).cilindro(1.15, 0.62, 0.75, 12, ROSADO)
	m.em(Vector3(0, 0.85, 0)).cilindro(0.62, 0.70, 0.25, 12, CLARO)
	for q in 2:
		for i in 14:
			var a := lerpf(-1.25, 1.25, i / 14.0) if q == 1 else TAU * i / 14.0; var b := lerpf(-1.25, 1.25, (i + 1) / 14.0) if q == 1 else TAU * (i + 1) / 14.0
			var d := func(x: float, k: float) -> Vector3:
				var onda := 1.0 + 0.06 * (1.0 if absf(fposmod(x * 14.0 / (2.5 if q == 1 else TAU), 1.0) - 0.5) < 0.25 else 0.0)
				if q == 0: return Vector3(cos(x) * 1.55 * k * onda, 1.12 + 0.34 * k * k, sin(x) * 1.35 * k * onda)
				return Vector3(sin(x) * 1.75 * k * onda, 1.35 + cos(x) * 2.35 * k * onda, -1.00 - 0.55 * k * k)
			m.em(Vector3.ZERO)
			for k in 3:
				var k0 := k / 3.0; var k1 := (k + 1) / 3.0
				m.tex(REBOCO, 0.95).pano2(d.call(a, k0), d.call(b, k0), d.call(b, k1), d.call(a, k1), CLARO.lerp(Color("#f2a8b4"), 0.75 * k1 if i % 2 else 0.35 * k1))
			m.tex("comum_metal_latao", 0.9); Obra.viga_de(m, d.call(a, 1.0), d.call(b, 1.0), 0.09, COBRE)
	m.no(n)
	var perto := Malha.new(); var longe := Malha.new()
	for q: Malha in [perto, longe]:
		q.tex(REBOCO, 0.95)
		Fonte.estatua(q, Vector3(0, 1.22, 0.05), q == longe, DEUSA, POSE, 1.42, CLARO)
	perto.em(Vector3(0.62, 3.95, 0.62)); perto.tex(REBOCO, 0.95)
	var a1 := perto.no(n); var a2 := longe.no(n)
	a1.visibility_range_end = 24.0; a1.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; a2.visibility_range_begin = 24.0
	# Água: espelho da bacia e oito véus que escorrem da concha.
	var l := Malha.new(); l.varia = 0.0; l.tex()
	for i in 24: l.em(Vector3(0, 0.58, 0)).tri(Vector3.ZERO, Vector3(cos(TAU * i / 24), 0, sin(TAU * i / 24)) * 2.74, Vector3(cos(TAU * (i + 1) / 24), 0, sin(TAU * (i + 1) / 24)) * 2.74, Color.WHITE, Vector3.DOWN * 9)
	for i in 6:
		var a := TAU * i / 6 + 0.52 + PI * 0.0; var d := Vector3(cos(a), 0, sin(a)); var s := Vector3(-sin(a), 0, cos(a)); var antes: Array = []
		l.em(Vector3.ZERO)
		for k in 6:
			var u := k / 5.0; var c := d * (1.50 + 0.36 * u) + Vector3(0, 1.46 - 0.88 * u * u, 0); var w := lerpf(0.20, 0.12, u)
			var linha := [c - s * w, c + d * 0.04, c + s * w, c - d * 0.03]
			if k > 0: for q in 4: l.quad(antes[q], antes[(q + 1) % 4], linha[(q + 1) % 4], linha[q], Color(0.0, 1.0, 1.0), c)
			antes = linha
	var li := l.no(n)
	li.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mt := ShaderMaterial.new()
	mt.shader = load("res://recursos/sombreadores/mercurio.gdshader")
	mt.set_shader_parameter("ruido", load("res://recursos/texturas/comum/ruido.png")); mt.set_shader_parameter("agua", 1.0)
	li.material_override = mt
	var b := StaticBody3D.new(); var cs := CollisionShape3D.new(); var cy := CylinderShape3D.new()
	cy.radius = 3.2; cy.height = 2.0; cs.shape = cy
	b.add_child(cs); n.add_child(b)

# ---------------------------------------------------------------- a árvore do macaco
const GALHO := 5.0
const ALTOS := [2.7, 3.7, 3.1, 4.1, 2.9, 3.5]
## Onde o macaco pisa, medido do pé da árvore.
static func poleiro(i: int) -> Vector3:
	var a := i * TAU / 6.0 + 0.3
	return Vector3(cos(a) * GALHO, ALTOS[i % 6] + 0.42, sin(a) * GALHO)

static func gigante(n: Node3D) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = Malha.guardada("venus_gigante", func() -> Mesh:
		var m := Malha.new(); m.varia = 0.04
		var casca := Color("#7d5244")
		m.tex("gaia_arvore_tronco", 0.6)
		var aneis: Array = []
		for i in 9:
			var k := i / 8.0; var linha: Array[Vector3] = []
			for l in 12:
				var a := TAU * l / 12
				var r := lerpf(1.45, 0.75, k) + 1.3 * pow(1.0 - minf(k * 3.2, 1.0), 2.0) * (1.0 if l % 3 == 0 else 0.45) + 0.10 * sin(a * 3.0 + k * 9.0)
				linha.append(Vector3(cos(a) * r + sin(k * 3.0) * 0.4, -0.3 if i == 0 else k * 9.2, sin(a) * r))
			aneis.append(linha)
		m.em(Vector3.ZERO)
		for i in 8: for l in 12: m.quad(aneis[i][l], aneis[i][(l + 1) % 12], aneis[i + 1][(l + 1) % 12], aneis[i + 1][l], casca.darkened(0.14 * float(i == 0) + 0.06 * (l % 2)), Vector3(0, i + 0.5, 0))
		var folha: Array[Color] = [Color("#7fae48"), Color("#f4a8c4"), Color("#3f7a44")]
		for i in 6:
			var p := poleiro(i) - Vector3(0, 0.42, 0); var de := Vector3(p.x * 0.14, p.y - 1.3, p.z * 0.14); var meio := de.lerp(p, 0.5) + Vector3(0, 0.55, 0); var fim := p * Vector3(1.25, 1, 1.25) + Vector3(0, 0.35, 0)
			m.tex("gaia_arvore_tronco", 0.6)
			Obra.viga_de(m.em(Vector3.ZERO), de, meio, 0.95, casca); Obra.viga_de(m, meio, p, 0.78, casca.lightened(0.05)); Obra.viga_de(m, p, fim, 0.5, casca.lightened(0.05))
			# Tufo na ponta e tábua de galho trançado onde o macaco pisa.
			Natureza._nuvem(m, fim + Vector3(0, -0.35, 0), 0.62, p - Vector3(0, 0.6, 0), p.y - 1.0, p.y + 1.6, "gaia_arvore_folhas", folha, i, true)
			m.tex()
			for q in 6:      # cacho de banana pendurado
				var b := q * TAU / 6.0
				m.em(p.lerp(fim, 0.55) + Vector3(cos(b) * 0.10, -0.42, sin(b) * 0.10), Vector3(sin(b) * 24, 0, -cos(b) * 24)).cilindro(0.045, 0.06, 0.30, 5, Color("#ffd23c")); m.em(m.t * Vector3(0, 0.30, 0)).cilindro(0.05, 0.02, 0.07, 5, Color("#8a7a2c"))
			m.tex("gaia_arbusto_folhas", 0.8)
			Obra.viga_de(m.em(Vector3.ZERO), de.lerp(p, 0.75), de.lerp(p, 0.75) + Vector3(0.1, -1.6 - 0.5 * (i % 3), 0), 0.07, Color("#5f9a46"))
		for i in 8:
			var a := i * TAU / 7.0; var c := Vector3(cos(a) * 3.8, 10.2 + 0.8 * sin(i * 2.1), sin(a) * 3.8) if i < 7 else Vector3(0, 12.0, 0)
			if i < 7: m.tex("gaia_arvore_tronco", 0.6); Obra.viga_de(m.em(Vector3.ZERO), Vector3(0, 7.6, 0), c, 0.5, casca)
			Natureza._nuvem(m, c, 2.7 if i < 7 else 3.1, Vector3(0, 9.4, 0), 7.5, 14.0, "gaia_arvore_folhas", folha, 40 + i, false)
		return m.pronta())
	mi.material_override = Malha.guardado("vento_copa", func() -> Material: return Malha.material_novo(0.0, {"vento": 0.016}))
	n.add_child(mi)
	var b := StaticBody3D.new(); var cs := CollisionShape3D.new(); var cy := CylinderShape3D.new()
	cy.radius = 2.0; cy.height = 9.0; cs.shape = cy; cs.position.y = 4.5
	b.add_child(cs); n.add_child(b)
