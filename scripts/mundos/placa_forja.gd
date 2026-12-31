class_name PlacaForja
extends Node3D
## A placa entalhada em cima da entrada e o que a fama traz para a casa: flâmulas, a melhor peça na parede e troféus.
## A placa muda de cara a cada nível; o nome é entalhado de novo quando a forja é rebatizada.

const L := 2.75
const A := 0.68
const MAD := "gaia_madeira_casa"
const LATAO := "comum_metal_latao"
const FERRO := "comum_metal_ferro"

## Onde pendura a melhor peça e os troféus, por tamanho da casa: [x, y].
const PAREDE := [Vector2(0.35, 2.15), Vector2(1.05, 2.45), Vector2(0.75, 2.85)]

var _casa: ForjaCasa

static func por(casa: ForjaCasa, onde: Vector3) -> PlacaForja:
	var p := PlacaForja.new()
	p._casa = casa; p.position = onde
	casa.add_child(p)
	return p

func _ready() -> void:
	Jogo.forja_mudou.connect(_refazer)
	_refazer()

func _refazer() -> void:
	if not is_inside_tree(): return
	Jogo.mundo.ambiente.esquecer(self)
	for f in get_children(): f.queue_free()
	var n := Fama.nivel(); var m := Malha.new(); m.varia = 0.03
	var torta := -3.5 if n == 0 else 0.0
	m.base = Transform3D(Basis(Vector3.BACK, deg_to_rad(torta)), Vector3.ZERO)
	_tabua(m, n)
	_lampioes(m, n)
	m.base = Transform3D(Basis.IDENTITY, -position)
	if n >= 2: _flamulas(m)
	if n >= 2: _na_parede(m, n)
	var mi := m.no(self); mi.visibility_range_end = 60.0; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_nome(n, torta)

## Um lampião de cada lado, para o nome ser lido de noite; o barraco só tem um.
func _lampioes(m: Malha, n: int) -> void:
	for x: float in ([-1.0] if n == 0 else [-1.0, 1.0]):
		var p := Vector3(x * (L * 0.5 - 0.14), A * 0.5 + 0.10, 0.30); m.tex()
		m.em(p + Vector3(0, 0.15, -0.14)).caixa(Vector3(0.03, 0.03, 0.34), Color("#2c2e38")); m.em(p + Vector3(0, 0.07, -0.29)).caixa(Vector3(0.03, 0.18, 0.03), Color("#2c2e38"))
		m.em(p + Vector3(0, 0.08, 0)).cilindro(0.085, 0.02, 0.07, 6, Color("#2c2e38")); m.em(p + Vector3(0, -0.12, 0)).cilindro(0.055, 0.075, 0.03, 6, Color("#2c2e38"))
		m.brasa().em(p + Vector3(0, -0.09, 0)).cilindro(0.05, 0.07, 0.17, 6, Color("#ffc860")); m.tex()
	Jogo.mundo.ambiente.acender(self, Vector3(-0.8 if n == 0 else 0.0, A * 0.5 + 0.15, 0.75), Color("#ffb45a"), 0.0, 1.5, 3.4, 0.3, 0.0)

func _tabua(m: Malha, n: int) -> void:
	var tab: Color = [Color("#a87448"), Color("#b07a48"), Color("#8f5f3a"), Color("#6e432b"), Color("#5a3424"), Color("#3a2620")][n]
	var viga := tab.darkened(0.38)
	m.tex(MAD, 0.7)
	if n == 0:      # três tábuas que sobraram, cada uma de um tamanho
		for k in 3: Obra.bloco(m, Vector3([0.05, -0.04, 0.02][k], -A * 0.5 + k * A / 3.0, 0), Vector3(L - [0.10, 0.0, 0.22][k], A / 3.0 - 0.012, 0.07), tab.darkened([0.0, 0.10, 0.05][k]), 0.015)
		for x: float in [-1.12, 1.12]: Obra.bloco(m, Vector3(x, -A * 0.5 - 0.03, -0.045), Vector3(0.11, A + 0.06, 0.05), viga, 0.01)
		m.tex()
		for x: float in [-1.12, 1.12]: for k in 3: m.em(Vector3(x, -A * 0.5 + (k + 0.5) * A / 3.0, 0.038), Vector3(90, 0, 0)).cilindro(0.018, 0.012, 0.012, 6, Color("#33353e"))
	else:
		Obra.bloco(m, Vector3(0, -A * 0.5, 0), Vector3(L, A, 0.07), tab, 0.03)
		# Moldura.
		var latao := n >= 3
		var c := Color("#c9983c") if latao else viga
		if latao: m.tex(LATAO, 0.5)
		for s: float in [-1.0, 1.0]:
			Obra.bloco(m, Vector3(0, s * A * 0.5 - 0.045, 0.02), Vector3(L + 0.10, 0.09, 0.09), c, 0.02)
			Obra.bloco(m, Vector3(s * L * 0.5, -A * 0.5, 0.02), Vector3(0.09, A, 0.09), c, 0.02)
	if n >= 2:
		m.tex(FERRO if n == 2 else LATAO, 0.6)
		var c := Color("#4a4d58") if n == 2 else Color("#e6bc58")
		for x: float in [-1.0, 1.0]:
			for y: float in [-1.0, 1.0]:
				m.em(Vector3(x * (L * 0.5 - 0.10), y * A * 0.5, 0.075)).caixa(Vector3(0.32, 0.11, 0.03), c)
				m.em(Vector3(x * L * 0.5, y * (A * 0.5 - 0.09), 0.075)).caixa(Vector3(0.11, 0.28, 0.03), c)
				m.em(Vector3(x * L * 0.5, y * A * 0.5, 0.095), Vector3(90, 0, 0)).cilindro(0.030, 0.018, 0.02, 8, c.lightened(0.2))
	m.tex()
	if ForjaCasa.nivel() < 2:      # de pé na beira do telhado, escorada nele, para o beiral não fazer sombra no nome
		m.tex(MAD, 0.7)
		for x: float in [-0.95, 0.95]:
			Obra.viga_de(m, Vector3(x, -A * 0.5 - 0.30, -0.10), Vector3(x, A * 0.5 - 0.04, -0.07), 0.10, viga)
			Obra.viga_de(m, Vector3(x, A * 0.5 - 0.16, -0.10), Vector3(x, -0.02, -0.95), 0.08, viga)
		m.tex()
	else: for x: float in [-1.0, 1.0]: for k in 3: m.em(Vector3(x, A * 0.5 + 0.05 + k * 0.055, 0), Vector3(0, 90 * (k % 2), 0)).caixa(Vector3(0.045, 0.06, 0.016), Color("#33353e"))
	if n >= 3:      # dois martelos cruzados no alto
		for s: float in [-1.0, 1.0]:
			m.tex(MAD, 0.6).em(Vector3(s * 0.04, A * 0.5 + 0.16, 0.05 + s * 0.012), Vector3(0, 0, s * 48)).caixa(Vector3(0.045, 0.52, 0.03), Color("#7a4a2c"))
			m.tex(LATAO, 0.5).em(Vector3(s * 0.04, A * 0.5 + 0.16, 0.05 + s * 0.012) + Basis(Vector3.BACK, deg_to_rad(s * 48)) * Vector3(0, 0.24, 0), Vector3(0, 0, s * 48)).caixa(Vector3(0.25, 0.13, 0.08), Color("#e6bc58"))
	if n >= 4:      # louro abraçando a placa pelos lados
		m.tex()
		for s: float in [-1.0, 1.0]:
			for k in 9:
				var a := lerpf(-1.15, 1.15, k / 8.0)
				var p := Vector3(s * (L * 0.5 + 0.10 + cos(a) * 0.10), sin(a) * (A * 0.5 + 0.10), 0.06)
				for q: float in [-1.0, 1.0]: m.em(p + Vector3(q * 0.045, 0, 0), Vector3(0, 0, rad_to_deg(a) * s * 0.6 - q * 42), Vector3(1, 1, 0.35)).cilindro(0.040, 0.004, 0.15, 5, Color("#5f8f3c") if (k + int(q)) % 2 else Color("#7fae4a"))

## O nome: um sulco escuro com a beirada de baixo acesa, como madeira cortada a formão. Mais fama, ouro; no fim, brasa.
func _nome(n: int, torta: float) -> void:
	var t := Fama.nome(); var fo := Tema.titulo()
	var larg := fo.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 96).x
	var px := minf(0.0042, (L - 0.46) / maxf(1.0, larg))
	var camadas: Array = [[Color("#e2b27c"), Vector3(0.006, -0.008, 0.0)], [Color("#26150c"), Vector3(0, 0, 0.002)]]
	if n >= 2: camadas = [[Color("#1c0f0a"), Vector3(0.008, -0.010, 0.0)], [Color("#f2dcae"), Vector3(0, 0, 0.002)]]
	if n >= 4: camadas = [[Color("#1c0f0a"), Vector3(0.008, -0.010, 0.0)], [Color("#ffd45e"), Vector3(0, 0, 0.002)]]
	if n >= 5: camadas = [[Color("#5a1408"), Vector3(0.008, -0.010, 0.0)], [Color("#ffa53c"), Vector3(0, 0, 0.002)]]
	for i in 2:
		var l := Label3D.new()
		l.text = t; l.font = fo; l.font_size = 96; l.outline_size = 9; l.outline_modulate = camadas[i][0]; l.pixel_size = px
		l.modulate = camadas[i][0]; l.shaded = n < 2 or i == 0; l.double_sided = false; l.render_priority = i * 2 + 1; l.outline_render_priority = i * 2
		l.position = (camadas[i][1] as Vector3) + Vector3(0, 0, 0.045 if n == 0 else 0.042); l.rotation_degrees.z = torta
		l.visibility_range_end = 45.0; l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		add_child(l)

## Cordão de bandeirinhas na viga da frente.
func _flamulas(m: Malha) -> void:
	var hx := _casa.hx - 0.3; var pl: Array = ForjaCasa.PLANTA[ForjaCasa.nivel()]; var z := ForjaCasa.FRENTE + 0.74
	var y: float = ForjaCasa.Y + float(pl[2]) + 0.06 - 0.6 * float(pl[3]) / ((ForjaCasa.FRENTE - float(pl[1])) * 0.5 + 0.15)
	var n := int(hx * 2.0 / 0.42); m.tex()
	for k in n:
		var u := (k + 0.5) / n; var x := lerpf(-hx, hx, u); var yy := y - 0.16 * absf(sin(u * PI * 3.0))
		if ForjaCasa.nivel() == 2 and absf(x) < 2.75: continue      # ali fica o pórtico
		var c: Color = [Color("#b8342a"), Color("#e8b83c"), Color("#2f5a8c")][k % 3]
		m.em(Vector3.ZERO)
		for lado: float in [1.0, -1.0]: m.tri(Vector3(x - 0.13, yy, z), Vector3(x + 0.13, yy, z), Vector3(x, yy - 0.30, z + 0.02), c, Vector3(x, yy, z + lado))
		m.em(Vector3(x, yy + 0.01, z)).caixa(Vector3(0.44, 0.018, 0.018), Color("#4a3426"))

## A obra-prima num quadro de madeira e, com mais fama, a prateleira de troféus.
func _na_parede(m: Malha, n: int) -> void:
	var o: Dictionary = Fama.atual().obra
	var q: Vector2 = PAREDE[ForjaCasa.nivel()]; var p := Vector3(q.x, q.y, _casa.fundo + 0.20)
	if not o.is_empty():
		var malha: Mesh = ModeloArma.malha(o); var cx := malha.get_aabb()
		var e := minf(1.0, 1.15 / maxf(0.1, cx.size.y)); e = minf(e, 0.42 / maxf(0.05, cx.size.x))
		m.tex(MAD, 0.7).em(p).caixa(Vector3(1.45, 0.56, 0.05), Color("#b98a58"))
		m.tex(LATAO, 0.5)
		for s: float in [-1.0, 1.0]: m.em(p + Vector3(0, s * 0.28, 0.01)).caixa(Vector3(1.5, 0.05, 0.07), Color("#c9983c")); m.em(p + Vector3(s * 0.73, 0, 0.01)).caixa(Vector3(0.05, 0.56, 0.07), Color("#c9983c"))
		var mi := MeshInstance3D.new(); mi.mesh = malha; mi.visibility_range_end = 26.0; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var b := Basis(Vector3.BACK, PI * 0.5).scaled(Vector3.ONE * e)
		mi.transform = Transform3D(b, p - position + Vector3(0, 0, 0.05 + cx.size.z * 0.5 * e) - b * cx.get_center())
		add_child(mi)
	if n >= 3:
		var s := p + Vector3(0, 0.52, 0.06)
		m.tex(MAD, 0.7).em(s).caixa(Vector3(1.3, 0.05, 0.26), Color("#7a4a2c"))
		for x: float in [-0.5, 0.5]: m.em(s + Vector3(x, -0.08, -0.04)).caixa(Vector3(0.05, 0.13, 0.15), Color("#5a3424"))
		m.tex(LATAO, 0.5)
		for k in mini(3, n - 2):      # uma taça a cada nível
			var t := s + Vector3([0.0, -0.42, 0.42][k], 0.025, 0.0); var c: Color = [Color("#e6bc58"), Color("#c9ccd6"), Color("#f0c860")][k]
			m.em(t).cilindro(0.075, 0.055, 0.035, 10, c.darkened(0.3)); m.em(t + Vector3(0, 0.035, 0)).cilindro(0.018, 0.022, 0.07, 8, c)
			m.em(t + Vector3(0, 0.10, 0)).cilindro(0.030, 0.082, 0.11, 10, c, c.darkened(0.55))
			for l: float in [-1.0, 1.0]: m.em(t + Vector3(l * 0.092, 0.16, 0)).caixa(Vector3(0.018, 0.075, 0.018), c); m.em(t + Vector3(l * 0.078, 0.125, 0)).caixa(Vector3(0.035, 0.016, 0.018), c)
