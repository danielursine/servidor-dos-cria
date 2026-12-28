class_name ModeloArma
## Desenha o item na mão usando o MOLDE real de cada parte: se entortou na forja, está torto aqui.
## Origem no cabo, item apontando para -Z local da mão via rotação do chamador (+Y = ponta).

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
			_peca(m, p, "cabo", k, Vector3(0, -0.08, 0), false)
			_peca(m, p, "pomo", k, Vector3(0, -0.14, 0), false)
			_transversal(m, p, "guarda", k * 1.1, y)
			_peca(m, p, "lamina", k * (1.35 if it.tipo == "adaga" else 1.0), Vector3(0, y + 0.01, 0), true)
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

## O martelo do deus: cabeça pesada de duas faces, miolo rachado com brasa, cabo enfaixado.
static func _hefesto(m: Malha) -> void:
	var y := 0.5
	m.tex("gaia_madeira_casa", 0.2).em(Vector3(0, -0.12, 0)).cilindro(0.03, 0.03, 0.6, 8, Color("#8a5a34"))
	m.tex("comum_couro_marrom", 0.2)
	for i in 6: m.em(Vector3(0, -0.1 + i * 0.045, 0), Vector3(14 if i % 2 == 0 else -14, i * 40, 0)).cilindro(0.037, 0.037, 0.036, 8, Color("#7a4a2c"))
	m.tex("gaia_forja_bigorna-ferro", 0.2)
	var fer := Color("#5a5e6a")
	m.em(Vector3(0, -0.17, 0)).cilindro(0.034, 0.045, 0.06, 8, fer)
	m.em(Vector3(0, 0.17, 0)).cilindro(0.041, 0.041, 0.04, 8, fer)
	m.em(Vector3(0, y - 0.135, 0)).cilindro(0.045, 0.055, 0.06, 8, fer)
	m.em(Vector3(0, y + 0.075, 0)).cilindro(0.04, 0.028, 0.03, 8, fer.lightened(0.15))
	m.em(Vector3(0, y, 0)).caixa(Vector3(0.2, 0.15, 0.13), fer)
	for s: float in [-1.0, 1.0]:
		m.em(Vector3(0.1 * s, y, 0), Vector3(0, 22.5, -90 * s)).cilindro(0.098, 0.115, 0.03, 8, fer.lightened(0.05))
		m.em(Vector3(0.13 * s, y, 0), Vector3(0, 22.5, -90 * s)).cilindro(0.115, 0.115, 0.05, 8, fer)
		m.em(Vector3(0.18 * s, y, 0), Vector3(0, 22.5, -90 * s)).cilindro(0.115, 0.085, 0.025, 8, fer.lightened(0.12))
	m.brasa()
	for f: float in [-1.0, 1.0]:
		for q: Array in [[-0.06, 0.03, 40, 0.07], [-0.025, 0.0, -35, 0.08], [0.02, 0.02, 50, 0.07], [0.055, -0.015, -20, 0.08], [0.0, -0.045, 80, 0.06], [-0.05, -0.04, 10, 0.05]]:
			m.em(Vector3(q[0], y + q[1], 0.0655 * f), Vector3(0, 0, q[2])).caixa(Vector3(0.011, q[3], 0.004), Color("#ff7a1e"))
			m.em(Vector3(q[0], y + q[1], 0.067 * f), Vector3(0, 0, q[2])).caixa(Vector3(0.004, q[3] * 0.8, 0.004), Color("#ffd75a"))
	for q: Array in [[-0.04, 30], [0.03, -40]]: m.em(Vector3(q[0], y + 0.076, 0.03), Vector3(0, q[1], 0)).caixa(Vector3(0.01, 0.004, 0.06), Color("#ff7a1e"))
	m.tex()

## Lâmina de garra: farpas de pena nas bordas e uma gema roxa acesa na guarda.
static func _farpas(m: Malha, l: Dictionary, k: float, y: float) -> void:
	var c := float(l.molde.comp) * k
	var cor := Color("#4a505e")
	for i in 7:
		for s: float in [-1.0, 1.0]:
			m.em(Vector3(0.022 * s, y + 0.03 + i * c * 0.085, 0), Vector3(0, 0, -s * 28)).caixa(Vector3(0.03, 0.075 - i * 0.004, 0.012), cor.lightened(0.12 * (i % 2)), 0.15)
	for s: float in [-1.0, 1.0]: m.em(Vector3(0.04 * s, y, 0), Vector3(0, 0, -s * 62)).cilindro(0.014, 0.0, 0.07, 4, cor.darkened(0.2))
	m.brasa().em(Vector3(0, y + 0.01, 0), Vector3(0, 0, 45)).caixa(Vector3(0.034, 0.034, 0.05), Color("#a44aff"))
	m.em(Vector3(0, y + 0.01, 0), Vector3(0, 0, 45)).caixa(Vector3(0.016, 0.016, 0.054), Color("#ecc8ff"))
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
