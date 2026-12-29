class_name ModeloArma
## Desenha o item na mão usando o MOLDE real de cada parte: se entortou na forja, está torto aqui.
## Origem no cabo, item apontando para -Z local da mão via rotação do chamador (+Y = ponta).

## Como a peça assenta na mão fechada. No arco, a madeira fica dentro do punho e a corda do lado do arqueiro.
static func assento(it: Dictionary) -> Transform3D:
	if it.get("tipo", "") != "arco": return Transform3D.IDENTITY
	var c := float(it.partes[FabricaItem.id_principal("arco")].molde.comp) * 0.012
	return Transform3D(Basis(Vector3.UP, -PI / 2), Vector3(-c * 0.18, 0, 0))

static func malha(it: Dictionary) -> ArrayMesh:
	var m := Malha.new()
	m.varia = 0.07
	if it.get("origem", "") == "martelo_hefesto":
		_hefesto(m)
		return m.pronta()
	var k := 0.012    # cm -> m, um pouco maior que o real para ler bem na tela do celular
	var p: Dictionary = it.partes
	var t: Dictionary = Dados.tipos[it.tipo]
	match str(t.grupo):
		"lamina":
			var y := 0.06
			var kl := k * (1.35 if it.tipo == "adaga" else 1.0)
			_empunhadura(m, it, p, y)
			if p.has("lamina"): _lamina(m, it, p.lamina, kl, y + 0.012)
			if p.has("lamina") and str(p.lamina.props.get("principal", "")) == "garra_dodo": _farpas(m, p.lamina, k * (1.35 if it.tipo == "adaga" else 1.0), y)
		"haste":
			_peca(m, p, "haste", k, Vector3(0, -0.75, 0), false)
			if not p.has("haste"): m.em(Vector3(0, -0.4, 0)).cilindro(0.02, 0.02, 1.2, 5, Color(it.cor).darkened(0.3))
			_peca(m, p, "contrapeso", k, Vector3(0, -0.8, 0), false)
			_peca(m, p, "reforco", k * 1.2, Vector3(0, 0.95, 0), false)
			_peca(m, p, "ponta", k * 1.2, Vector3(0, 1.05, 0), true)
		"impacto":
			_peca(m, p, "cabo", k * 1.1, Vector3(0, -0.12, 0), false)
			if not p.has("cabo"): m.em(Vector3(0, -0.1, 0)).cilindro(0.022, 0.022, 0.6, 5, Color(it.cor).darkened(0.3))
			_transversal(m, p, "cabeca", k * 1.5, 0.5, 2.2 if it.tipo == "martelo" else 1.0)
			_peca(m, p, "reforco", k * 1.4, Vector3(0, 0.42, 0), false)
			_peca(m, p, "nucleo", k, Vector3(0, 0.6, 0), false)
		"distancia":
			var parte: Dictionary = p[FabricaItem.id_principal(it.tipo)]
			var cor := Color(parte.props.cor)
			var c := float(parte.molde.comp) * k
			if it.tipo == "arco":
				_arcar(m, c, cor, Vector3.ZERO, Vector3.ZERO)
			else:
				m.em(Vector3(0, 0.1, 0)).caixa(Vector3(0.06, 0.62, 0.07), Color(p.coronha.props.cor) if p.has("coronha") else cor.darkened(0.3))
				_arcar(m, c, cor, Vector3(0, 0.36, 0), Vector3(0, 0, 90))
		"magica":
			var hasteid := "haste" if p.has("haste") else "suporte"
			if it.tipo == "cajado":
				_peca(m, p, hasteid, k, Vector3(0, -0.7, 0), false)
				if not p.has("haste"): m.em(Vector3(0, -0.6, 0)).cilindro(0.02, 0.02, 1.4, 5, Color("#7a5a3a"))
				if FabricaItem.efeito(it, "caduceu") > 0: _caduceu(m)
				else:
					_transversal(m, p, "foco", k * 1.3, 0.93)
					_transversal(m, p, "asa", k * 1.6, 1.05)
				m.em(Vector3(0, 1.08, 0), Vector3.ZERO, Vector3(0.8, 1.25, 0.8)).bola(0.085, 5, 3, Color(it.cor).lightened(0.15))
			else:
				m.em(Vector3(0, 0.12, 0)).bola(0.13, 7, 5, Color(it.cor).lightened(0.15))
				_transversal(m, p, "aro", k * 1.2, 0.1)
		_:
			var parte: Dictionary = p[FabricaItem.id_principal(it.tipo)]
			m.em(Vector3.ZERO).perfil(_esc(parte.molde.w, k), _esc(parte.molde.c, k), float(parte.molde.comp) * k, 0.05, Color(parte.props.cor), it.tipo != "peitoral")
	return m.pronta()

const RAIOS := {"fogo": "#ff7a28", "gelo": "#8fe0ff", "veneno": "#9a5cff", "vento": "#c8fff0", "sagrado": "#fff0a8", "demoniaco": "#ff3050", "raio": "#ffe45a", "agua": "#58b8ff"}

## Lâmina de verdade: costado, sulco, bisel e um fio claro que corre até a ponta.
## Curva: fio só do lado de fora, com a linha ondulada da têmpera.
static func _lamina(m: Malha, it: Dictionary, x: Dictionary, k: float, y: float) -> void:
	var ws: Array = x.molde.w; var cs: Array = x.molde.c
	var a := -1; var b := -1
	for i in ws.size():
		if ws[i] > 0.0:
			if a < 0: a = i
			b = i
	if a < 0: return
	var alt := float(x.molde.comp) * k / ws.size()
	var cor := Color(x.props.cor)
	var mat := str(x.props.get("principal", ""))
	if Dados.material(mat).get("tipo", "") in ["minerio", "metal"]: cor = cor.lerp(Color("#c3ccd8"), 0.45)
	var fio := cor.lightened(0.55)
	var esp := clampf(float(x.props.espessura) * k * 0.55, 0.010, 0.026)
	var cv := Leitura.curvatura(cs, ws, float(x.molde.comp))
	var so := signf(cv) if absf(cv) >= 0.04 else 0.0
	var velho := m.varia
	m.varia = 0.015
	m.tex().em(Vector3(0, y - a * alt, 0))
	var c0: float = cs[a]
	var ant: Array = []
	for i in range(a, b + 1):
		var w := maxf(float(ws[i]) * k, 0.002)
		var c := (float(cs[i]) - c0) * k
		var e := esp * clampf(w / (0.022 if it.tipo != "espadao" else 0.03), 0.25, 1.0)
		# [x, z] do costado ao fio, de -1 a 1.
		var pts: Array = []
		for u: float in [-1.0, -0.80, -0.30, 0.30, 0.80, 1.0]:
			var z := e
			if absf(u) == 1.0: z = 0.001 if so == 0.0 or signf(u) == so else e * 0.75
			elif absf(u) == 0.80: z = e * 0.34 if so == 0.0 or signf(u) == so else e
			pts.append(Vector2(c + w * u, z))
		if not ant.is_empty():
			var y0 := (i - 1) * alt; var y1 := i * alt
			var o := Vector3(c, (y0 + y1) * 0.5, 0)
			for s: float in [-1.0, 1.0]:
				for q in 5:
					var cc := cor
					var borda := q == 0 or q == 4
					var do_fio := so == 0.0 or (q == 4) == (so > 0.0)
					if borda: cc = fio if do_fio else cor.darkened(0.35)
					elif q == 2: cc = cor.darkened(0.22) if so == 0.0 else cor.darkened(0.08)
					elif so != 0.0 and (q == 3) == (so > 0.0): cc = cor.lightened(0.34 if i % 4 < 2 else 0.22)
					elif so != 0.0: cc = cor.darkened(0.18)
					else: cc = cor.lightened(0.14 if (q == 3) == (s > 0) else 0.02)
					m.quad(Vector3(ant[q].x, y0, ant[q].y * s), Vector3(ant[q + 1].x, y0, ant[q + 1].y * s), Vector3(pts[q + 1].x, y1, pts[q + 1].y * s), Vector3(pts[q].x, y1, pts[q].y * s), cc, o)
				if so != 0.0:
					var l := 5 if so < 0.0 else 0
					m.quad(Vector3(ant[l].x, y0, 0), Vector3(ant[l].x, y0, ant[l].y * s), Vector3(pts[l].x, y1, pts[l].y * s), Vector3(pts[l].x, y1, 0), cor.darkened(0.4), o)
		ant = pts
	# O que ela guarda corre aceso pelo sulco; a trinca aparece onde é.
	var dom := Materiais.dominante(x.props.natureza, 0.22)
	var sulco: Array = []
	for i in range(a + 2, a + int((b - a) * 0.72), 3): sulco.append([(float(cs[i]) - c0) * k, i * alt])
	if RAIOS.has(dom) and sulco.size() > 1:
		m.brasa()
		for s: float in [-1.0, 1.0]: m.risco(sulco, 0.009, (esp + 0.001) * s, 0.003, Color(RAIOS[dom]))
		m.tex()
	if "trincada" in x.defeitos:
		for q in 3:
			var i := a + int((b - a) * (0.3 + q * 0.2))
			var cx := (float(cs[i]) - c0) * k; var w := float(ws[i]) * k
			for s: float in [-1.0, 1.0]: m.risco([[cx - w * 0.9, i * alt], [cx - w * 0.2, i * alt + 0.016], [cx + w * 0.1, i * alt - 0.006], [cx + w * 0.7, i * alt + 0.020]], 0.005, (esp + 0.002) * s, 0.003, Color("#17100e"))
	m.varia = velho

## Guarda, cabo enrolado e pomo. O que não foi forjado vira remendo de pano e uma chapa simples.
static func _empunhadura(m: Malha, it: Dictionary, p: Dictionary, y: float) -> void:
	var velho := m.varia
	m.varia = 0.03
	var grande: float = {"adaga": 0.8, "espada_curta": 0.95, "espada": 1.05, "espadao": 1.35}.get(it.tipo, 1.0)
	var feitio := str(p.lamina.get("feitio", "")) if p.has("lamina") else ""
	var metal := Color(p.guarda.props.cor).lerp(Color("#b08a4a"), 0.25) if p.has("guarda") else Color("#7a6248")
	var pano := Color(p.cabo.props.cor) if p.has("cabo") else Color("#b8a58a")
	var baixo := y - 0.20 * grande
	m.tex().em(Vector3.ZERO).prisma([[baixo, 0.017, 0.013, 0.006], [(baixo + y) * 0.5, 0.021, 0.016, 0.007], [y - 0.008, 0.017, 0.013, 0.006]], pano.darkened(0.25))
	var voltas := 6
	for i in voltas:
		var h := lerpf(baixo + 0.016, y - 0.022, float(i) / (voltas - 1))
		m.em(Vector3(0, h, 0), Vector3(0, 0, 14 if i % 2 else -14)).prisma([[-0.007, 0.023, 0.018, 0.008], [0.007, 0.023, 0.018, 0.008]], pano if i % 2 else pano.darkened(0.12))
	m.em(Vector3(0, y, 0))
	if feitio == "katana":
		m.em(Vector3(0, y - 0.004, 0)).cilindro(0.046, 0.046, 0.012, 10, metal)
	elif p.has("guarda") or feitio in ["larga", "cimitarra"]:
		var g := 0.085 * grande
		m.em(Vector3(0, y, 0)).caixa(Vector3(0.050, 0.030, 0.036), metal.lightened(0.08))
		for s: float in [-1.0, 1.0]:
			m.em(Vector3(g * 0.5 * s, y + 0.004, 0), Vector3(0, 0, 8 * s)).caixa(Vector3(g, 0.018, 0.024), metal)
			m.em(Vector3(g * s, y + 0.012, 0), Vector3(0, 0, 45)).caixa(Vector3(0.026, 0.026, 0.028), metal.lightened(0.15))
	else: m.em(Vector3(0, y, 0)).prisma([[-0.010, 0.050 * grande, 0.018, 0.006], [0.010, 0.044 * grande, 0.016, 0.006]], metal)
	var pc := Color(p.pomo.props.cor) if p.has("pomo") else metal
	m.em(Vector3(0, baixo - 0.014, 0), Vector3.ZERO, Vector3(1, 0.9, 0.75)).bola(0.030 if p.has("pomo") else 0.024, 7, 4, pc)
	if int(it.get("qualidade", 0)) >= 4: m.em(Vector3(0, y, 0), Vector3(0, 0, 45)).caixa(Vector3(0.018, 0.018, 0.046), Color("#e8b84a"))
	m.varia = velho

## O martelo do deus: bloco de ferro chanfrado, duas faces iguais, miolo rachado com brasa.
static func _hefesto(m: Malha) -> void:
	var y := 0.5
	var ferro := Color("#565b69"); var escuro := Color("#3b3e49"); var aro := Color("#6d7382")
	m.varia = 0.02
	m.tex("gaia_madeira_casa", 0.35).em(Vector3.ZERO).prisma([[-0.13, 0.026, 0.026, 0.011], [y - 0.07, 0.024, 0.024, 0.010]], Color("#8a5632"))
	m.tex()
	# Couro trançado: duas voltas cruzadas, sempre no mesmo passo.
	for i in 5:
		for s: float in [-1.0, 1.0]:
			m.em(Vector3(0, -0.095 + i * 0.047, 0), Vector3(s * 16, 0, s * 9)).prisma([[-0.012, 0.032, 0.032, 0.013], [0.012, 0.032, 0.032, 0.013]], Color("#6b4128") if s > 0 else Color("#7d4e31"))
	m.em(Vector3.ZERO)
	m.prisma([[-0.175, 0.028, 0.028, 0.012], [-0.160, 0.042, 0.042, 0.017], [-0.125, 0.036, 0.036, 0.015]], ferro)
	m.prisma([[0.128, 0.037, 0.037, 0.015], [0.165, 0.037, 0.037, 0.015]], aro)
	m.prisma([[y - 0.135, 0.034, 0.034, 0.014], [y - 0.110, 0.050, 0.046, 0.018], [y - 0.075, 0.050, 0.046, 0.018]], ferro)
	m.prisma([[y + 0.070, 0.046, 0.042, 0.017], [y + 0.092, 0.040, 0.036, 0.015], [y + 0.102, 0.026, 0.024, 0.010]], ferro)
	var deitado := Vector3(0, 0, 90)
	m.em(Vector3(0, y, 0), deitado).prisma([[-0.115, 0.078, 0.070, 0.022], [0.115, 0.078, 0.070, 0.022]], escuro)
	for s: float in [-1.0, 1.0]:
		m.em(Vector3(0.098 * s, y, 0), deitado).prisma([[-0.013, 0.088, 0.080, 0.027], [0.013, 0.088, 0.080, 0.027]], aro)
		m.em(Vector3(0.112 * s, y, 0), Vector3(0, 0, -90 * s)).prisma([[0.0, 0.086, 0.078, 0.028], [0.016, 0.106, 0.098, 0.034], [0.070, 0.106, 0.098, 0.034], [0.096, 0.086, 0.078, 0.028]], ferro)
	m.brasa()
	var fendas: Array = [[[-0.084, 0.028], [-0.052, 0.004], [-0.024, 0.030], [0.004, 0.0], [0.034, 0.020], [0.058, -0.016], [0.084, -0.002]],
		[[-0.052, 0.004], [-0.040, -0.052]], [[0.004, 0.0], [-0.004, -0.034], [0.014, -0.056]], [[0.034, 0.020], [0.028, 0.056]], [[-0.024, 0.030], [-0.034, 0.056]], [[0.058, -0.016], [0.052, -0.054]]]
	for f: float in [-1.0, 1.0]:
		for l: Array in fendas:
			var pts := l.map(func(q: Array) -> Array: return [q[0], y + q[1]])
			m.risco(pts, 0.013, 0.070 * f, 0.004, Color("#e8501a"))
			m.risco(pts, 0.006, 0.0712 * f, 0.004, Color("#ffc24d"))
	m.tex()

## Lâmina de garra: farpas simétricas nas bordas e uma gema roxa acesa na guarda.
static func _farpas(m: Malha, l: Dictionary, k: float, y: float) -> void:
	var cheias: Array = l.molde.w.filter(func(x: float) -> bool: return x > 0.0)
	if cheias.size() < 2: return
	var c: float = float(l.molde.comp) * k * (cheias.size() - 1) / l.molde.w.size()
	var cor := Color("#4a505e")
	for i in 5:
		var u := 0.05 + i * 0.13
		var larg := float(cheias[int(u * (cheias.size() - 1))]) * k
		for s: float in [-1.0, 1.0]:
			m.em(Vector3(larg * 0.7 * s, y + 0.01 + u * c, 0), Vector3(0, 0, -s * 32), Vector3(1, 1, 0.4)).cilindro(0.017, 0.0, 0.062 - i * 0.006, 4, cor.lightened(0.06 if i % 2 else 0.0))
	var fim := 0.004
	m.em(Vector3(0, y + c, 0), Vector3.ZERO, Vector3(1, 1, 0.45)).cilindro(fim, 0.0, 0.03, 4, cor)
	for s: float in [-1.0, 1.0]:
		m.em(Vector3(0.018 * s, y, 0), Vector3(0, 0, -s * 68), Vector3(1, 1, 0.6)).cilindro(0.022, 0.0, 0.105, 4, cor.darkened(0.15))
		m.em(Vector3(0.014 * s, y - 0.012, 0), Vector3(0, 0, -s * 118), Vector3(1, 1, 0.6)).cilindro(0.016, 0.0, 0.06, 4, cor.darkened(0.25))
	m.em(Vector3(0, y, 0), Vector3(0, 0, 45)).caixa(Vector3(0.046, 0.046, 0.040), cor.darkened(0.3))
	m.brasa().em(Vector3(0, y, 0), Vector3(0, 0, 45)).caixa(Vector3(0.034, 0.034, 0.050), Color("#a44aff"))
	m.em(Vector3(0, y, 0), Vector3(0, 0, 45)).caixa(Vector3(0.015, 0.015, 0.054), Color("#ecc8ff"))
	m.tex()

static func _arcar(m: Malha, c: float, cor: Color, pos: Vector3, rot: Vector3) -> void:
	var ant := Vector3.ZERO
	for i in 9:
		var u := i / 8.0
		var pt := Vector3(0, (u - 0.5) * c, sin(PI * u) * -c * 0.18)
		if i > 0:
			var meio := (ant + pt) * 0.5
			var d := pt - ant
			m.t = Transform3D(Basis.from_euler(rot * (PI / 180.0)), pos) * Transform3D(Basis(Quaternion(Vector3.UP, d.normalized())), meio)
			m.caixa(Vector3(0.035, d.length() * 1.05, 0.03) * Vector3(1.0 + sin(PI * u) * 0.5, 1, 1.0), cor)
		ant = pt
	m.t = Transform3D(Basis.from_euler(rot * (PI / 180.0)), pos)
	m.caixa(Vector3(0.008, c, 0.008), Color("#efe6d0"))

static func _caduceu(m: Malha) -> void:
	for s: float in [0.0, PI]:
		for i in 16:
			var u := i / 16.0
			var a := u * TAU * 2.0 + s
			m.em(Vector3(cos(a) * 0.06, 0.25 + u * 0.7, sin(a) * 0.06)).bola(0.026, 5, 3, Color("#2f8a6a") if s == 0.0 else Color("#d8a83a"))
		m.em(Vector3(cos(s) * 0.12, 0.98, sin(s) * 0.05)).bola(0.045, 5, 4, Color("#2f8a6a") if s == 0.0 else Color("#d8a83a"))
	for s: float in [-1.0, 1.0]:
		for i in 3:
			m.tex()
			m.em(Vector3(0.11 * s + i * 0.05 * s, 1.1 - i * 0.035, 0), Vector3(0, 0, -s * (55 + i * 14))).caixa(Vector3(0.05, 0.2 - i * 0.03, 0.015), Color("#fff4e0"), 0.4)

static func _peca(m: Malha, p: Dictionary, id: String, k: float, pos: Vector3, fio: bool) -> void:
	if not p.has(id): return
	var x: Dictionary = p[id]
	var esp := clampf(float(x.props.espessura) * k * 1.4, 0.014, 0.08) if fio else clampf(float(x.molde.w.max()) * k * 1.8, 0.02, 0.09)
	_pintura(m, x)
	m.em(pos).perfil(_esc(x.molde.w, k), _esc(x.molde.c, k), float(x.molde.comp) * k, esp, Color(x.props.cor), fio)
	m.tex()

static func _transversal(m: Malha, p: Dictionary, id: String, k: float, y: float, grosso := 1.0) -> void:
	if not p.has(id): return
	var x: Dictionary = p[id]
	var c := float(x.molde.comp) * k
	_pintura(m, x)
	m.em(Vector3(c * 0.5, y, 0), Vector3(0, 0, 90)).perfil(_esc(x.molde.w, k), _esc(x.molde.c, k), c, 0.05 * grosso, Color(x.props.cor), grosso == 1.0 and id == "cabeca")
	m.tex()

static func _pintura(m: Malha, parte: Dictionary) -> void:
	var t: String = Dados.material(str(parte.props.get("principal", ""))).get("tipo", "")
	var qual: String = {"madeira": "gaia_madeira_casa", "couro": "comum_couro_marrom", "pele": "comum_couro_marrom"}.get(t, "")
	m.tex(qual, 0.85)

static func _esc(a: Array, k: float) -> Array:
	return a.map(func(x: float) -> float: return x * k)
