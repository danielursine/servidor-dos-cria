class_name ModeloArma
## Desenha o item na mão usando o MOLDE real de cada parte: se entortou na forja, está torto aqui.
## Origem no cabo, item apontando para -Z local da mão via rotação do chamador (+Y = ponta).

static func malha(it: Dictionary) -> ArrayMesh:
	var m := Malha.new()
	m.varia = 0.07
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
			m.em(Vector3(cos(a) * 0.06, 0.25 + u * 0.7, sin(a) * 0.06)).bola(0.026, 5, 3, Color("#c9d2dc") if s == 0.0 else Color("#f59a3a"))
		m.em(Vector3(cos(s) * 0.12, 0.98, sin(s) * 0.05)).bola(0.045, 5, 4, Color("#c9d2dc") if s == 0.0 else Color("#f59a3a"))
	for s: float in [-1.0, 1.0]:
		for i in 3:
			m.em(Vector3(0.11 * s + i * 0.05 * s, 1.1 - i * 0.035, 0), Vector3(0, 0, -s * (55 + i * 14))).caixa(Vector3(0.05, 0.2 - i * 0.03, 0.015), Color("#fff4e0"), 0.4)

static func _peca(m: Malha, p: Dictionary, id: String, k: float, pos: Vector3, fio: bool) -> void:
	if not p.has(id): return
	var x: Dictionary = p[id]
	var esp := clampf(float(x.props.espessura) * k * 1.4, 0.014, 0.08) if fio else clampf(float(x.molde.w.max()) * k * 1.8, 0.02, 0.09)
	m.em(pos).perfil(_esc(x.molde.w, k), _esc(x.molde.c, k), float(x.molde.comp) * k, esp, Color(x.props.cor), fio)

static func _transversal(m: Malha, p: Dictionary, id: String, k: float, y: float, grosso := 1.0) -> void:
	if not p.has(id): return
	var x: Dictionary = p[id]
	var c := float(x.molde.comp) * k
	m.em(Vector3(c * 0.5, y, 0), Vector3(0, 0, 90)).perfil(_esc(x.molde.w, k), _esc(x.molde.c, k), c, 0.05 * grosso, Color(x.props.cor), grosso == 1.0 and id == "cabeca")

static func _esc(a: Array, k: float) -> Array:
	return a.map(func(x: float) -> float: return x * k)
