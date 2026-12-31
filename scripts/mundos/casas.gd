class_name Casas
## As casas dos dois mundos. Três plantas por mundo; "modelo" em dados/mundos.json escolhe.

const TELHA := "gaia_telhado_telha-barro"
const REBOCO := "gaia_parede_reboco-creme"
const PEDRA := "gaia_pedra_cinza-quente"
const CLARA := "mercurio_parede_pedra-clara"
const PRATA := "mercurio_telhado_prateado"
const CREME := Color("#f0dfb8")

static func gaia(n: Node3D, e: Dictionary) -> void:
	var o := Obra.new()
	var telha := Color(e.get("cor", "#b8452c"))
	var venez: Color = Obra.cor(e.get("janela", "#3f7a5a"))
	match int(e.get("modelo", 0)):
		0: _chale(n, o, telha, venez)
		1: _sobrado(n, o, telha, venez)
		_: _em_l(n, o, telha, venez, str(e.get("placa", "")))

static func mercurio(n: Node3D, e: Dictionary) -> void:
	var o := Obra.new()
	o.madeira = "mercurio_madeira_meio-prateada"
	o.viga = Color("#8a8890")
	o.folha_porta = Color("#d86a28")
	match int(e.get("modelo", 0)):
		0: _loja(n, o, str(e.get("placa", "pote")))
		1: _sobrado_prata(n, o, str(e.get("placa", "")))
		_: _armazem(n, o)

# ---------------------------------------------------------------- Gaia
## Corpo de uma casa: base de pedra, quatro paredes com vãos e o vigamento à vista.
## vaos: {"f": frente, "t": trás, "d": direita, "e": esquerda}, cada um com [x, y, w, h, tipo]
static func _corpo(o: Obra, w: float, p: float, y: float, h: float, vaos: Dictionary, venez: Color, pedra := true) -> void:
	var m := o.m
	m.sombras = [[y, y + 1.1, 0.20], [y + h + 0.1, y + h - 0.7, 0.24]]
	if pedra:
		m.sombras = [[-0.2, 0.5, 0.3]]
		m.tex(PEDRA, 0.4)
		Obra.bloco(m, Vector3(0, -0.6, 0), Vector3(w + 0.3, 0.6 + y - 0.02, p + 0.3), Color("#a89d90"), 0.06)
		m.tex()
		Obra.bloco(m, Vector3(0, y - 0.06, 0), Vector3(w + 0.38, 0.09, p + 0.38), Obra.cor("#a89d90"), 0.06)
		m.sombras = [[y, y + 1.1, 0.20], [y + h + 0.1, y + h - 0.7, 0.24]]
	for q: Array in [["f", Vector3(0, y, p * 0.5), 0.0, w], ["t", Vector3(0, y, -p * 0.5), 180.0, w], ["d", Vector3(w * 0.5, y, 0), 90.0, p], ["e", Vector3(-w * 0.5, y, 0), -90.0, p]]:
		var vs: Array = vaos.get(q[0], [])
		m.tex(REBOCO, 0.3)
		o.parede(q[1], q[2], q[3], h, vs, CREME)
		for v: Array in vs:
			if v[4] == "porta": o.porta(q[1], q[2], v, o.viga)
			else: o.janela(q[1], q[2], v, o.viga, v[4] == "flor", venez if v[4] != "nua" else Color(0, 0, 0, 0))
	# Vigas: cantos, pé, topo.
	m.tex(o.madeira, 0.8)
	var e := 0.24
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]: Obra.bloco(m, Vector3(w * 0.5 * sx, y, p * 0.5 * sz), Vector3(e, h, e), o.viga, 0.035)
	for sz: float in [-1.0, 1.0]:
		for yy: float in [y + 0.08, y + h - 0.11]:
			if yy < y + 1.0 and sz > 0 and vaos.get("f", []).any(func(v: Array) -> bool: return v[4] == "porta"):
				# O pé da frente para antes da porta.
				for v: Array in vaos.f:
					if v[4] != "porta": continue
					var a := -w * 0.5; var b: float = v[0] - v[2] * 0.5 - 0.14; var c: float = v[0] + v[2] * 0.5 + 0.14
					m.em(Vector3((a + b) * 0.5, yy, p * 0.5)).caixa(Vector3(b - a, 0.18, 0.13), o.viga)
					m.em(Vector3((c - a) * 0.5, yy, p * 0.5)).caixa(Vector3(-a - c, 0.18, 0.13), o.viga)
			else: m.em(Vector3(0, yy, p * 0.5 * sz)).caixa(Vector3(w, 0.2, 0.13), o.viga)
	for sx: float in [-1.0, 1.0]:
		for yy: float in [y + 0.08, y + h - 0.11]: m.em(Vector3(w * 0.5 * sx, yy, 0)).caixa(Vector3(0.13, 0.19, p), o.viga)
	m.sombras = []

static func _empenas(o: Obra, w: float, p: float, y: float, alt: float, lados: Array, janela := true) -> void:
	for s: float in lados:
		o.m.sombras = [[y + alt, y, 0.22]]
		o.empena(w, p, y, alt, s, REBOCO, CREME)
		o.m.sombras = []
		o.m.tex(o.madeira, 0.8)
		var x := (w * 0.5 + 0.02) * s
		Obra.viga_de(o.m, Vector3(x, y, 0), Vector3(x, y + alt * 0.94, 0), 0.17, o.viga, 0.11)
		for z: float in [-1.0, 1.0]: Obra.viga_de(o.m, Vector3(x, y, p * 0.30 * z), Vector3(x, y + alt * 0.52, 0), 0.14, o.viga, 0.10)

static func _degraus(o: Obra, x: float, z: float, larg: float, tex := PEDRA, c := Color("#b0a598")) -> void:
	o.m.tex(tex, 0.4)
	Obra.bloco(o.m, Vector3(x, -0.4, z + 0.62), Vector3(larg + 0.5, 0.55, 0.62), c, 0.05)
	Obra.bloco(o.m, Vector3(x, -0.4, z + 0.26), Vector3(larg + 0.2, 0.70, 0.5), c.lightened(0.05), 0.05)

static func _caibros(o: Obra, w: float, p: float, y: float, alt: float, bz: float) -> void:
	o.d.tex(o.madeira, 0.8)
	var incl := alt / (p * 0.5)
	var n := int(w / 0.75)
	for i in n + 1:
		var x := -w * 0.5 + w * i / n
		for s: float in [-1.0, 1.0]:
			Obra.viga_de(o.d, Vector3(x, y - 0.07, p * 0.5 * s), Vector3(x, y - 0.07 - incl * bz * 0.9, (p * 0.5 + bz * 0.9) * s), 0.09, o.viga.lightened(0.06))

static func _chale(n: Node3D, o: Obra, telha: Color, venez: Color) -> void:
	var w := 6.2; var p := 4.8; var y := 0.36; var h := 2.65; var alt := 2.15
	_corpo(o, w, p, y, h, {"f": [[-0.2, 0.0, 1.06, 2.14, "porta"], [-2.0, 0.95, 0.92, 1.0, "flor"], [1.8, 0.95, 1.1, 1.0, "flor"]],
		"d": [[0.0, 0.95, 0.95, 1.0, "janela"]], "e": [[0.0, 0.95, 0.95, 1.0, "janela"]], "t": [[-1.5, 0.95, 0.95, 1.0, "nua"], [1.5, 0.95, 0.95, 1.0, "nua"]]}, venez)
	_empenas(o, w, p, y + h, alt, [-1.0, 1.0])
	o.duas_aguas(w, p, y + h, alt, TELHA, telha, Obra.cor("#7a2a1e"), 0.45, 0.6, Obra.cor("#c2553a"))
	_caibros(o, w, p, y + h, alt, 0.6)
	_degraus(o, -0.2, p * 0.5, 1.06)
	o.lampiao(Vector3(0.62, y + 1.75, p * 0.5))
	var topo := o.chamine(Vector3(1.9, y + h, -1.1), 2.7)
	o.erguer(n)
	Obra.fumaca(n, topo)
	Estruturas.parede(n, Vector3(0, 1.45, 0), Vector3(w + 0.3, 2.9, p + 0.3))      # para abaixo do beiral

static func _sobrado(n: Node3D, o: Obra, telha: Color, venez: Color) -> void:
	var w := 4.8; var p := 4.6; var y := 0.36; var h := 2.6; var w2 := 5.4; var p2 := 5.2; var h2 := 2.3; var alt := 2.5
	var y2 := y + h + 0.16
	_corpo(o, w, p, y, h, {"f": [[-1.1, 0.0, 1.06, 2.14, "porta"], [1.05, 0.95, 1.25, 1.0, "flor"]], "d": [[0.0, 0.95, 0.95, 1.0, "janela"]], "e": [[0.4, 0.95, 0.95, 1.0, "janela"]], "t": [[0.0, 0.95, 0.95, 1.0, "nua"]]}, venez)
	# Andar de cima avança sobre cabeças de viga.
	o.m.tex(o.madeira, 0.8)
	Obra.bloco(o.m, Vector3(0, y + h, 0), Vector3(w2 + 0.1, 0.17, p2 + 0.1), o.viga, 0.03)
	for i in 6:
		for s: float in [-1.0, 1.0]: o.d.tex(o.madeira, 0.8).em(Vector3(-w * 0.5 + 0.25 + i * (w - 0.5) / 5.0, y + h - 0.09, (p * 0.5 + 0.12) * s)).caixa(Vector3(0.16, 0.17, 0.34), o.viga.lightened(0.05))
	# A cumeeira corre para a frente: gira a ala inteira.
	o.em(Vector3.ZERO, 90.0)
	_corpo(o, p2, w2, y2, h2, {"e": [[-1.3, 0.7, 0.9, 1.05, "janela"], [1.3, 0.7, 0.9, 1.05, "janela"]], "d": [[0.0, 0.7, 0.9, 1.05, "nua"]], "f": [[0.0, 0.7, 0.9, 1.05, "janela"]], "t": [[0.0, 0.7, 0.9, 1.05, "janela"]]}, venez, false)
	_empenas(o, p2, w2, y2 + h2, alt, [-1.0, 1.0])
	o.duas_aguas(p2, w2, y2 + h2, alt, TELHA, telha, Obra.cor("#7a2a1e"), 0.5, 0.45, Obra.cor("#c2553a"))
	_caibros(o, p2, w2, y2 + h2, alt, 0.45)
	o.em()
	_degraus(o, -1.1, p * 0.5, 1.06)
	o.lampiao(Vector3(-0.2, y + 1.75, p * 0.5))
	var topo := o.chamine(Vector3(1.75, -0.4, -p * 0.5 - 0.55), 7.6, 0.95)
	o.erguer(n)
	Obra.fumaca(n, topo)
	Estruturas.parede(n, Vector3(0, 1.4, 0), Vector3(w + 0.3, 2.8, p + 0.3))
	Estruturas.parede(n, Vector3(0, 4.2, 0), Vector3(w2, 2.8, p2))

static func _em_l(n: Node3D, o: Obra, telha: Color, venez: Color, e_placa := "") -> void:
	var w := 6.8; var p := 4.2; var y := 0.36; var h := 2.55; var alt := 1.9
	_corpo(o, w, p, y, h, {"f": [[0.55, 0.0, 1.06, 2.14, "porta"], [2.2, 0.95, 0.9, 1.0, "nua"]], "d": [[0.0, 0.95, 0.95, 1.0, "flor"]], "e": [[0.0, 0.95, 0.95, 1.0, "janela"]], "t": [[-1.6, 0.95, 0.95, 1.0, "nua"], [1.6, 0.95, 0.95, 1.0, "nua"]]}, venez)
	_empenas(o, w, p, y + h, alt, [-1.0, 1.0])
	o.duas_aguas(w, p, y + h, alt, TELHA, telha, Obra.cor("#7a2a1e"), 0.42, 0.5, Obra.cor("#c2553a"))
	# Ala da frente, com a empena virada para a rua.
	var wa := 2.9; var pa := 3.6
	o.em(Vector3(-1.9, 0, p * 0.5), 90.0)
	_corpo(o, pa, wa, y, h, {"e": [[0.0, 0.9, 1.15, 1.1, "flor"]], "f": [[-0.7, 0.95, 0.8, 0.95, "nua"]]}, venez)
	_empenas(o, pa, wa, y + h, 1.6, [-1.0])
	o.duas_aguas(pa, wa, y + h, 1.6, TELHA, telha.darkened(0.04), Obra.cor("#7a2a1e"), 0.42, 0.45, Obra.cor("#c2553a"))
	o.em()
	# Varanda: a cobertura escora na parede, com dois esteios.
	o.m.tex(o.madeira, 0.8)
	var zf := p * 0.5 + 1.55
	for x: float in [0.0, 3.2]:
		Obra.bloco(o.m, Vector3(x, 0.1, zf), Vector3(0.17, 2.2, 0.17), o.viga, 0.03)
		Obra.viga_de(o.d.tex(o.madeira, 0.8), Vector3(x, 1.75, zf), Vector3(x + (0.45 if x < 1 else -0.45), 2.25, zf), 0.09, o.viga)
	o.m.em(Vector3(1.6, 2.34, zf)).caixa(Vector3(3.6, 0.16, 0.18), o.viga)
	o.m.tex(PEDRA, 0.4)
	Obra.bloco(o.m, Vector3(1.6, -0.5, p * 0.5 + 0.95), Vector3(3.7, 0.68, 1.7), Color("#b0a598"), 0.05)
	o.m.em(Vector3.ZERO).tex(TELHA, 0.75)
	var a := Vector3(-0.35, 2.42, zf + 0.35); var b := Vector3(3.55, 2.42, zf + 0.35); var c := Vector3(3.55, 2.92, p * 0.5 + 0.5); var dd := Vector3(-0.35, 2.92, p * 0.5 + 0.5)
	o.m.quad(a + Vector3.UP * 0.1, b + Vector3.UP * 0.1, c + Vector3.UP * 0.1, dd + Vector3.UP * 0.1, telha, Vector3(1.6, 0, 3))
	o.m.tex(o.madeira, 0.8).quad(a, b, c, dd, o.viga, Vector3(1.6, 9, 3))
	o.laje([a, b, c, dd], Vector3(0, 0.1, 0))
	o.m.tex().quad(a, b, b + Vector3.UP * 0.1, a + Vector3.UP * 0.1, Obra.cor("#7a2a1e"), Vector3(1.6, 2.4, 0))
	o.m.quad(b, c, c + Vector3.UP * 0.1, b + Vector3.UP * 0.1, Obra.cor("#7a2a1e"), Vector3(0, 2.5, 3))
	# Banco na varanda.
	o.d.tex(o.madeira, 0.6).em(Vector3(2.35, 0.62, p * 0.5 + 0.45)).caixa(Vector3(1.2, 0.07, 0.4), o.viga.lightened(0.2))
	for x: float in [1.85, 2.85]: o.d.em(Vector3(x, 0.4, p * 0.5 + 0.45)).caixa(Vector3(0.09, 0.42, 0.34), o.viga)
	o.lampiao(Vector3(1.3, y + 1.75, p * 0.5))
	if e_placa != "": placa(o, Vector3(3.2, 2.2, zf + 0.1), e_placa)
	var topo := o.chamine(Vector3(2.1, y + h, -0.9), 2.5)
	o.erguer(n)
	Obra.fumaca(n, topo)
	Estruturas.parede(n, Vector3(0, 1.45, 0), Vector3(w + 0.3, 2.9, p + 0.3))      # para abaixo do beiral
	Estruturas.parede(n, Vector3(-1.9, 1.45, p * 0.5 + 0.9), Vector3(wa + 0.3, 2.9, 1.9))
	Estruturas.parede(n, Vector3(1.6, -0.1, p * 0.5 + 0.95), Vector3(3.7, 0.56, 1.7))
	for x: float in [0.0, 3.2]: Estruturas.parede(n, Vector3(x, 1.2, zf), Vector3(0.2, 2.4, 0.2))
	Estruturas.parede(n, Vector3(-1.78, 0.1, 4.28), Vector3(1.2, 0.8, 0.7))

# ---------------------------------------------------------------- Mercúrio
const LARANJA := "#ea6a1c"
const MARFIM := "#fff2dc"
const METAL := "#c4ccd6"

static func _corpo_prata(o: Obra, w: float, p: float, y: float, h: float, vaos: Dictionary, soco := true) -> void:
	var m := o.m
	if soco:
		m.sombras = [[-0.2, 0.5, 0.25]]
		m.tex("comum_metal_prata", 0.5)
		Obra.bloco(m, Vector3(0, -0.6, 0), Vector3(w + 0.34, 0.6 + y, p + 0.34), Color("#a9b0bb"), 0.07)
	m.sombras = [[y, y + 1.2, 0.16], [y + h + 0.1, y + h - 0.7, 0.2]]
	for q: Array in [["f", Vector3(0, y, p * 0.5), 0.0, w], ["t", Vector3(0, y, -p * 0.5), 180.0, w], ["d", Vector3(w * 0.5, y, 0), 90.0, p], ["e", Vector3(-w * 0.5, y, 0), -90.0, p]]:
		var vs: Array = vaos.get(q[0], [])
		m.tex(CLARA, 0.45)
		o.parede(q[1], q[2], q[3], h, vs, Color("#f6ecd6"))
		for v: Array in vs:
			if v[4] == "porta" or v[4] == "dupla": o.porta(q[1], q[2], v, Color("#b4bcc8"), Color(0, 0, 0, 0), v[4] == "dupla")
			else: o.janela(q[1], q[2], v, Color("#c2cad4"), false, Obra.cor(LARANJA) if v[4] == "janela" else Color(0, 0, 0, 0), "comum_metal_prata")
	# Pilastras prateadas nos cantos e cornija laranja.
	m.tex("comum_metal_prata", 0.5)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var q := Vector3(w * 0.5 * sx, y, p * 0.5 * sz)
			Obra.bloco(m, q, Vector3(0.34, h, 0.34), Color("#c4ccd6"), 0.06)
			Obra.bloco(m, q, Vector3(0.44, 0.22, 0.44), Color("#aab2be"), 0.06)
			Obra.bloco(m, q + Vector3.UP * (h - 0.42), Vector3(0.44, 0.16, 0.44), Color("#dde3ea"), 0.06)
	m.sombras = []
	m.tex()
	Obra.bloco(m, Vector3(0, y + h - 0.24, 0), Vector3(w + 0.22, 0.17, p + 0.22), Obra.cor(LARANJA), 0.04)
	Obra.bloco(m, Vector3(0, y + h - 0.07, 0), Vector3(w + 0.36, 0.12, p + 0.36), Obra.cor(MARFIM), 0.05)

## Asa de Hermes: três penas de cada lado de um pino.
static func asas(k: Malha, p: Vector3, tam: float, c := Obra.cor(MARFIM)) -> void:
	k.tex()
	for s: float in [-1.0, 1.0]:
		for i in 3: k.em(p, Vector3(0, 0, -s * (38 + i * 24))).prisma([[0.03 * tam, 0.03 * tam, 0.02 * tam, 0.008], [(0.62 - i * 0.1) * tam, 0.09 * tam, 0.022 * tam, 0.008], [(0.95 - i * 0.16) * tam, 0.02 * tam, 0.01 * tam, 0.004]], c.darkened(0.06 * i))
	k.em(p).bola(0.12 * tam, 8, 5, Obra.cor(LARANJA))

## Placa pendurada num braço de ferro. icone: pote, pena, moeda, bigorna.
static func placa(o: Obra, p: Vector3, icone: String) -> void:
	var d := o.d
	d.tex("comum_metal_prata", 0.5)
	d.em(p + Vector3(0, 0, 0.5)).caixa(Vector3(0.06, 0.06, 1.05), Color("#8d95a2"))
	Obra.viga_de(d, p + Vector3(0, -0.4, 0), p + Vector3(0, 0, 0.45), 0.045, Color("#8d95a2"))
	d.tex()
	for z: float in [0.33, 0.83]: d.em(p + Vector3(0, -0.11, z)).caixa(Vector3(0.02, 0.18, 0.02), Obra.cor("#3a3c46"))
	var c := p + Vector3(0, -0.55, 0.58)
	Obra.bloco(d, c - Vector3.UP * 0.36, Vector3(0.09, 0.72, 0.80), Obra.cor(LARANJA), 0.02)
	Obra.bloco(d, c - Vector3.UP * 0.31, Vector3(0.11, 0.62, 0.70), Obra.cor(MARFIM), 0.02)
	var t := Obra.cor("#8a3a14")
	for s: float in [-1.0, 1.0]:
		var f := c + Vector3(0.06 * s, 0, 0)
		match icone:
			"pote":
				d.em(f + Vector3(0, -0.2, 0), Vector3.ZERO, Vector3(0.15, 1, 1)).cilindro(0.1, 0.19, 0.18, 8, t)
				d.em(f + Vector3(0, -0.02, 0), Vector3.ZERO, Vector3(0.15, 1, 1)).cilindro(0.19, 0.09, 0.15, 8, t)
				d.em(f + Vector3(0, 0.13, 0), Vector3.ZERO, Vector3(0.15, 1, 1)).cilindro(0.13, 0.13, 0.05, 8, t)
			"pena": d.em(f + Vector3(0, -0.24, -0.1), Vector3(24, 0, 0)).prisma([[0.0, 0.012, 0.02, 0.005], [0.14, 0.016, 0.10, 0.005], [0.34, 0.016, 0.09, 0.005], [0.52, 0.01, 0.015, 0.004]], t)
			"caneca":
				d.em(f + Vector3(0, -0.17, 0.03), Vector3.ZERO, Vector3(0.15, 1, 1)).cilindro(0.15, 0.17, 0.30, 8, t)
				d.em(f + Vector3(0, 0.13, 0.03), Vector3.ZERO, Vector3(0.15, 1, 1)).cilindro(0.19, 0.16, 0.08, 8, Obra.cor("#e8b050"))
				for w: Array in [[0.07, -0.23, 0.05, 0.12], [-0.11, -0.23, 0.05, 0.12], [-0.02, -0.27, 0.22, 0.05]]: d.em(f + Vector3(0, w[0], w[1])).caixa(Vector3(0.03, w[2], w[3]), t)
			"bigorna":
				d.em(f + Vector3(0, -0.13, 0)).caixa(Vector3(0.03, 0.12, 0.3), t, 0.7)
				d.em(f + Vector3(0, 0.03, 0)).caixa(Vector3(0.03, 0.14, 0.46), t)
			_: d.em(f, Vector3(0, 0, 90)).cilindro(0.2, 0.2, 0.03, 12, Obra.cor("#d8a030"))

static func _loja(n: Node3D, o: Obra, icone: String) -> void:
	var w := 6.0; var p := 4.8; var y := 0.3; var h := 3.1; var alt := 1.9
	_corpo_prata(o, w, p, y, h, {"f": [[-1.55, 0.0, 1.1, 2.2, "porta"], [1.15, 0.75, 2.3, 1.35, "vitrine"]], "d": [[0.0, 1.0, 1.0, 1.15, "janela"]], "e": [[0.0, 1.0, 1.0, 1.15, "janela"]], "t": [[0.0, 1.0, 1.0, 1.15, "nua"]]})
	for s: float in [-1.0, 1.0]: o.empena(w, p, y + h, alt, s, CLARA, Color("#f6ecd6"))
	o.duas_aguas(w, p, y + h, alt, PRATA, Color("#b9c0ca"), Obra.cor(LARANJA), 0.4, 0.5, Obra.cor(METAL), "mercurio_madeira_meio-prateada")
	for s: float in [-1.0, 1.0]: asas(o.d, Vector3(3.4 * s, y + h + alt + 0.35, 0), 0.8)
	o.toldo(Vector3(1.15, y + 2.62, p * 0.5 + 0.04), 0.0, 2.9, 1.15, 0.45, Obra.cor(LARANJA), Obra.cor(MARFIM))
	for x: float in [-0.2, 2.5]: Obra.viga_de(o.d.tex("comum_metal_prata", 0.5), Vector3(x, y + 1.5, p * 0.5), Vector3(x, y + 2.18, p * 0.5 + 1.1), 0.05, Color("#8d95a2"))
	# Mercadoria na vitrine.
	for i in 4: _pote(o.d, Vector3(0.35 + i * 0.52, y + 0.82, p * 0.5 + 0.08), 0.11, [Obra.cor(LARANJA), Obra.cor("#8fa4c0"), Obra.cor("#d8a030"), Obra.cor("#c9d2dc")][i])
	_degraus(o, -1.55, p * 0.5, 1.1, "comum_metal_prata", Color("#aab2be"))
	placa(o, Vector3(-0.72, y + 2.95, p * 0.5 + 0.1), icone)
	o.lampiao(Vector3(-2.42, y + 1.8, p * 0.5))
	_caixote(o.d, Vector3(2.55, 0, p * 0.5 + 0.75), 0.62, 12)
	_saco(o.d, Vector3(1.85, 0, p * 0.5 + 0.72), 0.3)
	o.erguer(n)
	Estruturas.parede(n, Vector3(0, 1.7, 0), Vector3(w + 0.34, 3.4, p + 0.34))
	Estruturas.parede(n, Vector3(2.3, 0.4, p * 0.5 + 0.73), Vector3(1.3, 0.9, 0.75))

static func _sobrado_prata(n: Node3D, o: Obra, e_placa := "") -> void:
	var w := 5.4; var p := 4.8; var y := 0.3; var h := 2.9; var h2 := 2.7; var y2 := y + h + 0.05
	_corpo_prata(o, w, p, y, h, {"f": [[0.0, 0.0, 1.16, 2.2, "porta"], [-1.75, 0.95, 0.95, 1.15, "janela"], [1.75, 0.95, 0.95, 1.15, "janela"]], "d": [[0.0, 0.95, 1.0, 1.15, "janela"]], "e": [[0.0, 0.95, 1.0, 1.15, "janela"]], "t": [[0.0, 0.95, 1.0, 1.15, "nua"]]})
	_corpo_prata(o, w - 0.2, p - 0.2, y2, h2, {"f": [[0.0, 0.1, 1.0, 1.95, "nua"], [-1.75, 0.8, 0.9, 1.1, "nua"], [1.75, 0.8, 0.9, 1.1, "nua"]], "d": [[0.0, 0.8, 1.0, 1.1, "janela"]], "e": [[0.0, 0.8, 1.0, 1.1, "janela"]], "t": [[0.0, 0.8, 1.0, 1.1, "nua"]]}, false)
	o.quatro_aguas(w, p, y2 + h2, 2.2, PRATA, Color("#b9c0ca"), Obra.cor(LARANJA))
	asas(o.m, Vector3(0, y2 + h2 + 2.55, 0), 1.25)
	# Sacada com guarda-corpo.
	var z := p * 0.5
	o.m.tex("comum_metal_prata", 0.5)
	Obra.bloco(o.m, Vector3(0, y2 - 0.06, z + 0.45), Vector3(2.5, 0.14, 1.0), Color("#c4ccd6"), 0.04)
	for x: float in [-0.95, 0.95]: Obra.viga_de(o.m, Vector3(x, y2 - 0.65, z), Vector3(x, y2 - 0.05, z + 0.75), 0.13, Color("#aab2be"))
	o.m.em(Vector3(0, y2 + 0.92, z + 0.9)).caixa(Vector3(2.5, 0.08, 0.1), Color("#dde3ea"))
	for s: float in [-1.0, 1.0]: o.m.em(Vector3(1.21 * s, y2 + 0.92, z + 0.47)).caixa(Vector3(0.08, 0.08, 0.9), Color("#dde3ea"))
	o.d.tex()
	for i in 9: o.d.em(Vector3(-1.2 + i * 0.3, y2 + 0.08, z + 0.9)).cilindro(0.03, 0.03, 0.82, 5, Obra.cor(METAL))
	# Estandarte laranja pendurado na sacada.
	o.d.em(Vector3.ZERO)
	o.toldo(Vector3(0, y + 2.62, z + 0.05), 0.0, 1.9, 0.85, 0.28, Obra.cor(LARANJA), Obra.cor(MARFIM))
	_degraus(o, 0.0, z, 1.16, "comum_metal_prata", Color("#aab2be"))
	if e_placa != "": placa(o, Vector3(-2.45, y + 2.75, z + 0.08), e_placa)
	for s: float in [-1.0, 1.0]:
		o.lampiao(Vector3(0.95 * s, y + 1.75, z))
		_vaso(o.d, Vector3(1.75 * s, 0, z + 0.55))
	o.erguer(n)
	Estruturas.parede(n, Vector3(0, 2.9, 0), Vector3(w + 0.34, 5.8, p + 0.34))
	for s: float in [-1.0, 1.0]: Estruturas.parede(n, Vector3(1.75 * s, 0.5, z + 0.55), Vector3(0.6, 1.1, 0.6))

static func _armazem(n: Node3D, o: Obra) -> void:
	var w := 5.6; var p := 5.6; var y := 0.18; var h := 3.2; var alt := 2.3
	o.em(Vector3.ZERO, 90.0)     # cumeeira para a rua
	_corpo_prata(o, p, w, y, h, {"e": [[0.0, 0.0, 2.3, 2.45, "dupla"]], "f": [[0.0, 1.5, 1.2, 0.9, "nua"]], "t": [[0.0, 1.5, 1.2, 0.9, "nua"]], "d": [[0.0, 1.2, 1.2, 1.0, "nua"]]})
	for s: float in [-1.0, 1.0]: o.empena(p, w, y + h, alt, s, CLARA, Color("#f6ecd6"))
	o.duas_aguas(p, w, y + h, alt, PRATA, Color("#aeb6c2"), Obra.cor(LARANJA), 0.6, 0.4, Obra.cor(METAL), "mercurio_madeira_meio-prateada")
	o.em()
	var z := p * 0.5
	# Escudo de Hermes na empena, braço de carga e a talha.
	o.m.tex().em(Vector3(0, y + h + 0.85, z + 0.03), Vector3(90, 0, 0)).cilindro(0.52, 0.48, 0.06, 14, Obra.cor(LARANJA))
	o.m.em(Vector3(0, y + h + 0.85, z + 0.07), Vector3(90, 0, 0)).cilindro(0.42, 0.42, 0.04, 14, Obra.cor(MARFIM))
	asas(o.m, Vector3(0, y + h + 0.72, z + 0.14), 0.42, Obra.cor(METAL))
	o.m.tex("mercurio_madeira_meio-prateada", 0.7).em(Vector3(0, y + h + alt - 0.45, z + 0.75)).caixa(Vector3(0.16, 0.18, 1.7), Color("#9a9296"))
	o.d.tex().em(Vector3(1.0, 0, 0))
	for s: float in [-1.0, 1.0]:
		o.lampiao(Vector3(1.6 * s, y + 2.0, z))
	_caixote(o.d, Vector3(-2.15, 0, z + 0.7), 0.8, 8); _caixote(o.d, Vector3(-2.2, 0.8, z + 0.72), 0.55, -14); _caixote(o.d, Vector3(-1.45, 0, z + 0.95), 0.5, 30)
	_saco(o.d, Vector3(1.75, 0, z + 0.65), 0.34); _saco(o.d, Vector3(2.35, 0, z + 0.7), 0.3)
	_barril(o.d, Vector3(2.3, 0, z + 1.35), 0.3, 0.8, "mercurio_madeira_meio-prateada", Color("#a89c96"))
	o.erguer(n)
	Estruturas.parede(n, Vector3(0, 1.69, 0), Vector3(w + 0.34, 3.38, p + 0.34))
	Estruturas.parede(n, Vector3(-1.9, 0.5, z + 0.78), Vector3(1.4, 1.1, 0.95))
	Estruturas.parede(n, Vector3(2.1, 0.45, z + 0.95), Vector3(1.2, 1.0, 1.3))

# ---------------------------------------------------------------- mercadoria e miudezas
static func _caixote(k: Malha, p: Vector3, l: float, giro := 0.0, madeira := "mercurio_madeira_meio-prateada", c := Color("#b0a298")) -> void:
	k.tex(madeira, 0.6)
	k.em(p + Vector3.UP * l * 0.5, Vector3(0, giro, 0)).caixa(Vector3.ONE * l * 0.93, c.darkened(0.12))
	var b := Basis(Vector3.UP, deg_to_rad(giro))
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]: k.em(p + b * Vector3(sx * l * 0.45, l * 0.5, sz * l * 0.45), Vector3(0, giro, 0)).caixa(Vector3(l * 0.13, l, l * 0.13), c.lightened(0.1))
		for y: float in [0.07, 0.93]:
			k.em(p + b * Vector3(0, l * y, sx * l * 0.45), Vector3(0, giro, 0)).caixa(Vector3(l * 0.8, l * 0.13, l * 0.12), c.lightened(0.06))
			k.em(p + b * Vector3(sx * l * 0.45, l * y, 0), Vector3(0, giro, 0)).caixa(Vector3(l * 0.12, l * 0.13, l * 0.8), c.lightened(0.06))

static func _saco(k: Malha, p: Vector3, r: float, c := Obra.cor("#c9a878")) -> void:
	k.tex().em(p, Vector3(0, r * 400, 0))
	k.cilindro(r * 0.78, r, r * 0.7, 8, c.darkened(0.08))
	k.em(p + Vector3.UP * r * 0.7, Vector3(0, r * 400, 0)).cilindro(r, r * 0.42, r * 0.85, 8, c)
	k.em(p + Vector3.UP * r * 1.5, Vector3(0, r * 400, 0)).cilindro(r * 0.34, r * 0.34, r * 0.1, 8, Obra.cor("#7a4a28"))
	k.em(p + Vector3.UP * r * 1.6, Vector3(0, r * 400, 0)).cilindro(r * 0.36, r * 0.55, r * 0.28, 8, c.lightened(0.1))

static func _pote(k: Malha, p: Vector3, r: float, c: Color) -> void:
	k.tex().em(p).cilindro(r * 0.6, r, r * 1.0, 8, c)
	k.em(p + Vector3.UP * r).cilindro(r, r * 0.55, r * 0.8, 8, c.lightened(0.08))
	k.em(p + Vector3.UP * r * 1.8).cilindro(r * 0.62, r * 0.7, r * 0.26, 8, c.lightened(0.2), Obra.cor("#2a1c18"))

static func _vaso(k: Malha, p: Vector3) -> void:
	k.tex().em(p).cilindro(0.2, 0.3, 0.45, 8, Obra.cor(LARANJA), Obra.cor("#3a2418"))
	k.em(p + Vector3.UP * 0.62, Vector3.ZERO, Vector3(1, 1.25, 1)).bola(0.32, 8, 5, Obra.cor("#e8a02a"), 0.08, 3)
	k.em(p + Vector3(0.08, 0.98, 0)).bola(0.2, 7, 4, Obra.cor("#f2bc3c"), 0.08, 5)

## Barril bojudo com aros. Devolve a altura da boca.
static func _barril(k: Malha, p: Vector3, r: float, h: float, tex := "gaia_madeira_casa", c := Color("#96643c"), cheio := Color(0, 0, 0, 0)) -> void:
	k.tex(tex, 0.7)
	k.em(p).cilindro(r * 0.84, r, h * 0.34, 12, c)
	k.em(p + Vector3.UP * h * 0.34).cilindro(r, r, h * 0.32, 12, c)
	k.em(p + Vector3.UP * h * 0.66).cilindro(r, r * 0.86, h * 0.34, 12, c, c.darkened(0.3))
	k.tex("comum_metal_ferro", 0.7)
	for q: Array in [[0.10, 0.90], [0.30, 1.0], [0.66, 1.0], [0.88, 0.92]]: k.em(p + Vector3.UP * h * q[0]).cilindro(r * q[1] * 1.025, r * q[1] * 1.025, h * 0.055, 12, Color("#5a5e6a"))
	k.tex()
	if cheio.a > 0.0:
		k.em(p + Vector3.UP * (h - 0.012)).cilindro(r * 0.76, r * 0.76, 0.02, 12, cheio)
		k.em(p + Vector3.UP * (h + 0.008), Vector3(0, 30, 0)).cilindro(r * 0.42, r * 0.42, 0.004, 12, cheio.lightened(0.25))

static func _penas(k: Malha, p: Vector3) -> void:
	k.tex()
	for i in 7:
		k.em(p, Vector3(14 * sin(i * 2.1), i * 51, 16 * cos(i * 1.7))).prisma([[0.0, 0.008, 0.012, 0.004], [0.16, 0.012, 0.05, 0.004], [0.36, 0.012, 0.045, 0.004], [0.52, 0.006, 0.008, 0.002]], Obra.cor(["#f2802a", "#f7b52c", "#fff0d8"][i % 3]))

## Banca de feira. O que se vende muda com o mundo e com "carga".
static func banca(n: Node3D, e: Dictionary, prata: bool) -> void:
	var o := Obra.new()
	var m := o.m; var d := o.d
	var tex := "mercurio_madeira_meio-prateada" if prata else "gaia_madeira_casa"
	var mad := Color("#a4989a") if prata else Color("#8f5f3a")
	m.tex(tex, 0.7)
	for sx: float in [-1.0, 1.0]:
		Obra.bloco(m, Vector3(1.42 * sx, 0, -0.55), Vector3(0.13, 2.75, 0.13), mad, 0.025)
		Obra.bloco(m, Vector3(1.42 * sx, 0, 0.62), Vector3(0.13, 2.3, 0.13), mad, 0.025)
		m.em(Vector3(1.42 * sx, 2.5, 0.04), Vector3(20.5, 0, 0)).caixa(Vector3(0.1, 0.1, 1.3), mad)
	for i in 7: m.em(Vector3((i - 3) * 0.392, 0.46, 0.44)).caixa(Vector3(0.38, 0.80, 0.07), mad.lightened(0.05 * (i % 2)))
	for sx: float in [-1.0, 1.0]: m.em(Vector3(1.37 * sx, 0.46, 0.0)).caixa(Vector3(0.07, 0.80, 0.84), mad)
	Obra.bloco(m, Vector3(0, 0.86, 0.0), Vector3(3.0, 0.09, 1.12), mad.lightened(0.18), 0.03)
	var c1: Color = Obra.cor(LARANJA) if prata else Obra.cor(e.get("cor", "#c0392b"))
	o.toldo(Vector3(0, 2.86, -0.78), 0.0, 3.3, 1.8, 0.62, c1, Obra.cor(MARFIM))
	var t := 0.95
	if prata and str(e.get("carga", "potes")) == "penas":
		for x: float in [-1.0, 0.0]:
			_pote(d, Vector3(x, t, 0.05), 0.17, Obra.cor("#8d99ab")); _penas(d, Vector3(x, t + 0.25, 0.05))
		_caixote(d, Vector3(0.95, t, -0.05), 0.42, 10); _saco(d, Vector3(0.52, t, 0.3), 0.13, Obra.cor("#d8b98a"))
	elif str(e.get("carga", "")) == "pocoes": _bruxa(o, n, t)
	elif prata:
		for i in 5: _pote(d, Vector3(-1.15 + i * 0.42, t, 0.12 + 0.12 * (i % 2)), 0.13 + 0.02 * (i % 3), [Obra.cor(LARANJA), Obra.cor(METAL), Obra.cor("#d8a030"), Obra.cor("#7a92b4"), Obra.cor("#b84a20")][i])
		_saco(d, Vector3(1.05, t, 0.0), 0.2)
	else:
		# Três caixas inclinadas de fruta: maçã, abóbora, verdura.
		for i in 3:
			var x := (i - 1) * 0.93
			d.tex(tex, 0.7).em(Vector3(x, t + 0.12, 0.08), Vector3(14, 0, 0)).caixa(Vector3(0.82, 0.16, 0.66), mad.darkened(0.1))
			d.tex()
			for q in 12:
				var pt := Vector3(x + (q % 4 - 1.5) * 0.185, t + 0.24 - (q / 4) * 0.045, -0.12 + (q / 4) * 0.2)
				d.em(pt, Vector3(0, q * 40, 0), Vector3(1, 0.85 if i == 1 else 1.0, 1)).bola(0.098, 6, 4, Obra.cor(["#d8362a", "#ee8a22", "#6fb03a"][i]).lightened(0.07 * (q % 3)))
				d.em(pt + Vector3.UP * 0.08).cilindro(0.014, 0.01, 0.05, 4, Obra.cor("#5a3a1c") if i < 2 else Obra.cor("#a8d860"))
	var p2 := Vector3(1.85, 0, 0.35)
	if prata: _caixote(d, p2, 0.6, 14); _saco(d, p2 + Vector3(0.05, 0.6, 0), 0.2)
	elif str(e.get("carga", "")) != "pocoes": Moveis.por(d, "barril", p2, 15.0, Vector3.ONE * 0.82, Color("#96643c")); Moveis.por(d, "saco", Vector3(-1.85, 0, 0.3), 40.0, Vector3.ONE * 1.1, Color("#c9a878"))
	o.erguer(n)
	Estruturas.parede(n, Vector3(0, 0.6, 0), Vector3(3, 1.2, 1.1))
	Estruturas.parede(n, p2 + Vector3(0, 0.5, 0), Vector3(0.75, 1.1, 0.75))
	if not prata and str(e.get("carga", "")) != "pocoes": Estruturas.parede(n, Vector3(-1.85, 0.4, 0.3), Vector3(0.6, 0.8, 0.6))

## Balcão da bruxa: frascos de cor, ervas penduradas e o caldeirão que ferve ao lado.
static func _bruxa(o: Obra, n: Node3D, t: float) -> void:
	var d := o.d
	var vidro := ["#d84a4a", "#5fbf5a", "#8a4fc0", "#4f9ad8", "#e0a030", "#e878a8", "#5fbf5a", "#d84a4a"]
	for i in 8:
		var p := Vector3(-1.22 + i * 0.35, t, 0.22 if i % 2 else -0.10)
		var c := Obra.cor(vidro[i]); var g := 0.10 + 0.022 * (i % 3)
		d.em(p + Vector3(0, g * 0.9, 0)).bola(g, 8, 6, c)
		d.em(p + Vector3(0, g * 2.0, 0)).cilindro(g * 0.34, g * 0.30, g * 0.9, 7, c.lightened(0.35))
		d.em(p + Vector3(0, g * 2.6, 0)).cilindro(g * 0.40, g * 0.36, g * 0.35, 6, Obra.cor("#a87846"))
	for i in 6:      # ervas de cabeça para baixo na viga da frente
		var x := -1.15 + i * 0.46
		d.em(Vector3(x, 2.05, 0.60)).cilindro(0.012, 0.012, 0.22, 4, Obra.cor("#c9a878"))
		for k in 4: d.em(Vector3(x + 0.035 * (k % 2 * 2 - 1), 1.90 - k * 0.055, 0.60), Vector3(0, k * 50, 160)).cilindro(0.055, 0.004, 0.17, 4, Obra.cor(["#5f8f3a", "#8a4fc0", "#7aa84a"][i % 3]).lightened(0.05 * k))
	var c0 := Vector3(2.15, 0, 0.55)
	for i in 3: d.em(c0 + Vector3(cos(i * 2.1) * 0.36, 0.13, sin(i * 2.1) * 0.36), Vector3(0, -i * 120, 74)).cilindro(0.055, 0.05, 0.62, 6, Obra.cor("#6a452c"))
	for i in 7: d.em(c0 + Vector3(cos(i * 0.9) * 0.56, 0.05, sin(i * 0.9) * 0.56), Vector3(0, i * 40, 0), Vector3(1.2, 0.8, 1)).bola(0.12, 6, 4, Obra.cor("#8a8690"))
	d.em(c0 + Vector3(0, 0.52, 0), Vector3.ZERO, Vector3(1, 0.86, 1)).bola(0.42, 12, 8, Obra.cor("#34303a"))
	d.em(c0 + Vector3(0, 0.80, 0)).cilindro(0.40, 0.42, 0.10, 14, Obra.cor("#443f4c"))
	var sopa := MeshInstance3D.new()
	var cil := CylinderMesh.new(); cil.top_radius = 0.35; cil.bottom_radius = 0.35; cil.height = 0.02; cil.radial_segments = 14; cil.rings = 1
	sopa.mesh = cil; sopa.material_override = Malha.brilhante(Color("#8cf05a"))
	sopa.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sopa.position = c0 + Vector3(0, 0.853, 0); sopa.visibility_range_end = 45.0
	n.add_child(sopa)
	if is_instance_valid(Jogo.mundo): (func() -> void:
		if not n.is_inside_tree(): return
		Jogo.mundo.ambiente.acender(n, c0 + Vector3(0, 1.0, 0), Color("#8cf05a"), 0.3, 1.1, 5.0)
		Jogo.mundo.ambiente.fumegar(n, c0 + Vector3(0, 0.9, 0), Color("#b8f090"))).call_deferred()

## Varal de bandeirinhas entre dois pontos, com barriga no meio.
static func bandeirolas(n: Node3D, vao: float, alt: float) -> void:
	var m := Malha.new()
	m.varia = 0.0
	var qtd := int(vao / 0.62)
	var y := func(x: float) -> float: return alt - vao * 0.055 * (1.0 - pow(x / (vao * 0.5), 2.0))
	var cores := [Obra.cor(LARANJA), Obra.cor(MARFIM), Obra.cor("#f7b52c"), Obra.cor(METAL)]
	for i in qtd:
		var x0 := -vao * 0.5 + vao * i / qtd; var x1 := x0 + vao / qtd
		m.em(Vector3.ZERO).tex()
		Obra.viga_de(m, Vector3(x0, y.call(x0), 0), Vector3(x1, y.call(x1), 0), 0.035, Obra.cor("#6a4a30"))
		m.em(Vector3.ZERO)
		var a := Vector3(x0 + 0.06, y.call(x0 + 0.06), 0); var b := Vector3(x1 - 0.06, y.call(x1 - 0.06), 0)
		var p := Vector3((a.x + b.x) * 0.5, minf(a.y, b.y) - 0.62, 0.05)
		var c: Color = cores[i % 4]
		for f: float in [-1.0, 1.0]: m.tri(a, b, p, c if f > 0 else c.darkened(0.12), (a + b + p) / 3.0 + Vector3(0, 0, -f))
	var mi := m.no(n)
	mi.material_override = Malha.material_novo(0.0, {"vento": 0.012})
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_begin = 3.2      # não tapa a câmera quando ela passa por baixo
