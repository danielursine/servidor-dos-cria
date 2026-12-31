class_name ModeloArma
## Desenha o item na mão usando o MOLDE real de cada parte: se entortou na forja, está torto aqui.
## Origem no cabo, item apontando para -Z local da mão via rotação do chamador (+Y = ponta).

## Como a peça assenta na mão fechada. No arco, a madeira fica dentro do punho e a corda do lado do arqueiro.
static func assento(it: Dictionary) -> Transform3D:
	if it.get("tipo", "") != "bumerangue": return Transform3D.IDENTITY
	# Segura pela ponta de um braço, como quem vai lançar: o cabo cruza a palma e a dobra fica para a frente.
	return assento_bume(float(it.partes.corpo.molde.comp) * 0.012 * 0.62 * 0.62)

const PEGA_BUME := -0.68          ## ângulo do arco onde a mão fecha
static func assento_bume(r: float) -> Transform3D:
	var b := Basis(Vector3.BACK, -PEGA_BUME)      # a tangente do braço vira o "para cima" da mão
	return Transform3D(b, b * -Vector3(sin(PEGA_BUME) * r, (cos(PEGA_BUME) - 0.62) * r, 0.0))

## A peça como se mostra na bolsa: a mesma do corpo, com ombreiras no peitoral e o par das botas.
static func vitrine(it: Dictionary) -> ArrayMesh:
	var esp := str(Dados.tipos[it.tipo].espaco)
	if not esp in ["peito", "cabeca", "pes"]: return malha(it)
	var fam := Equipo.familia(it); var cor := Equipo.cores(it, fam)
	var m := Malha.new(); m.varia = 0.03
	if Equipo.aberta(it):
		for l: float in [-1.0, 1.0]: Jogador.sandalia(l, Color(it.partes.sola.props.cor), Equipo._da(it, "tiras", "#6b4329"), Transform3D(Basis(), Vector3(l * 0.13, 0, 0)), m)
		return m.pronta()
	for nome: String in {"peito": ["peito_" + fam, "ombro_" + (fam if fam != "manto" else "couro")], "cabeca": ["elmo_" + (fam if fam != "manto" else "pano")], "pes": ["greva_" + fam]}[esp]:
		if Equipo.tem(nome): Equipo.por_em(m, nome, cor)
	return m.pronta() if m._v.size() > 0 else malha(it)

static func malha(it: Dictionary, corda := true) -> ArrayMesh:
	if it.has("lenda"):
		var pronta := Lendas.malha(it.lenda)
		if pronta: return pronta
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
			if it.tipo == "adaga": _faca(m, it, p, kl, y)
			else: _empunhadura(m, it, p, y)
			if p.has("lamina") and it.tipo != "adaga": _lamina(m, it, p.lamina, kl, y + 0.012)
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
			if it.tipo == "machado" and p.has("cabeca"): _machado(m, p.cabeca, k * 1.5, 0.46)
			elif it.tipo == "picareta" and p.has("cabeca"): _picareta(m, p.cabeca, k * 1.1, 0.5)
			else: _transversal(m, p, "cabeca", k * 1.5, 0.5, 2.2)
			_cabo_enrolado(m, p, Color(it.cor))
			_peca(m, p, "reforco", k * 1.4, Vector3(0, 0.42, 0), false)
			_peca(m, p, "nucleo", k, Vector3(0, 0.6, 0), false)
		"arremesso": _bumerangue(m, it, k)
		"distancia":
			var parte: Dictionary = p[FabricaItem.id_principal(it.tipo)]
			var cor := Color(parte.props.cor)
			var c := comprimento(it)
			if it.tipo == "arco": _arco(m, it, c, cor, corda)
			else: _besta(m, p, c, cor, corda)
		"magica":
			var hasteid := "haste" if p.has("haste") else "suporte"
			if it.tipo == "cajado": _cajado(m, it, p, p.get("haste", p.get("suporte", {})))
			else:
				m.em(Vector3(0, 0.12, 0)).bola(0.13, 7, 5, Color(it.cor).lightened(0.15))
				_transversal(m, p, "aro", k * 1.2, 0.1)
		"defesa": _escudo(m, it, p.placa if p.has("placa") else p.values()[0], k)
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

## Faca de verdade: ponta aguda, nervura no meio, chanfro largo e fio claro; guarda curta e cabo redondo.
## O comprimento, a largura e o torto continuam vindo do que foi forjado, alisados.
static func _faca(m: Malha, it: Dictionary, p: Dictionary, k: float, y: float) -> void:
	var velho := m.varia; m.varia = 0.012; m.tex()
	var metal := Color(p.guarda.props.cor).lerp(Color("#b08a4a"), 0.25) if p.has("guarda") else Color("#8d8f98")
	var de_metal := func(x: Dictionary) -> bool: return Dados.material(str(x.props.get("principal", ""))).get("tipo", "") in ["minerio", "metal"]
	if p.has("guarda") and de_metal.call(p.guarda): metal = Color(p.guarda.props.cor).lerp(Color("#8a94a4"), 0.55)
	var pano := Color(p.cabo.props.cor) if p.has("cabo") and not de_metal.call(p.cabo) else Color("#6b4329")
	var baixo := y - 0.150
	# Cabo: barril de seção oval, com voltas de couro que só marcam a superfície.
	var oval := Vector3(1.0, 1.0, 0.80); var perfil := [0.0155, 0.0178, 0.0190, 0.0186, 0.0172, 0.0158]
	for i in 5:
		var h0 := lerpf(baixo, y - 0.010, i / 5.0); var h1 := lerpf(baixo, y - 0.010, (i + 1) / 5.0)
		m.em(Vector3(0, (h0 + h1) * 0.5, 0), Vector3.ZERO, oval).cilindro(perfil[i], perfil[i + 1], h1 - h0, 10, pano if i % 2 else pano.darkened(0.14))
	for i in 4: m.em(Vector3(0, lerpf(baixo, y - 0.010, (i + 1) / 5.0), 0), Vector3(0, 0, 9), oval).cilindro(perfil[i + 1] + 0.0016, perfil[i + 1] + 0.0016, 0.0045, 10, pano.darkened(0.38))
	m.em(Vector3(0, baixo - 0.003, 0), Vector3.ZERO, oval).cilindro(0.0185, 0.0170, 0.009, 10, metal.darkened(0.10))
	m.em(Vector3(0, baixo - 0.022, 0), Vector3.ZERO, Vector3(1, 1.0, 0.85)).bola(0.021, 10, 6, metal)
	# Guarda pequena: colarinho e dois braços curtos que afinam e sobem um pouco para a lâmina.
	m.em(Vector3(0, y - 0.003, 0), Vector3.ZERO, Vector3(1.0, 1.0, 0.72)).cilindro(0.0205, 0.0225, 0.016, 10, metal.lightened(0.06))
	for s: float in [-1.0, 1.0]:
		m.em(Vector3(0.014 * s, y - 0.002, 0), Vector3(0, 0, -78 * s)).prisma([[0.0, 0.0085, 0.0100, 0.0040], [0.018, 0.0070, 0.0085, 0.0034], [0.034, 0.0050, 0.0062, 0.0026]], metal)
		m.em(Vector3(0.048 * s, y + 0.0055, 0)).bola(0.0078, 8, 5, metal.lightened(0.12))
	if int(it.get("qualidade", 0)) >= 4: m.em(Vector3(0, y - 0.003, 0), Vector3.ZERO, Vector3(1, 1, 1.9)).bola(0.0095, 8, 5, Color(it.get("cor", "#8fd0ff")).lightened(0.2))
	m.em(Vector3.ZERO)
	if not p.has("lamina"): m.varia = velho; return
	var x: Dictionary = p.lamina
	var ws: Array = []; var cs: Array = []
	for i in x.molde.w.size(): if float(x.molde.w[i]) > 0.0: ws.append(float(x.molde.w[i])); cs.append(float(x.molde.c[i]))
	if ws.size() < 3: m.varia = velho; return
	var larga := 0.0
	for w: float in ws: larga += w / ws.size()
	var comp := float(x.molde.comp) * k * ws.size() / float(x.molde.w.size()); larga = clampf(larga * k * 0.85, 0.017, 0.025)
	var liso := func(l: Array, t: float) -> float:
		var s := 0.0; var n := 0.0; var c := t * (l.size() - 1); var r := l.size() * 0.12 + 1.0
		for i in l.size(): var g := maxf(0.0, 1.0 - absf(i - c) / r); s += l[i] * g; n += g
		return s / maxf(n, 0.001)
	var cor := Color(x.props.cor)
	if de_metal.call(x): cor = cor.lerp(Color("#a9b8cc"), 0.60)
	var fio := cor.lightened(0.60); var esp := clampf(float(x.props.espessura) * k * 0.40, 0.0060, 0.0095)
	var y0 := y + 0.005; var c0: float = liso.call(cs, 0.0); var n := 14; var media := larga / k
	var ant: Array = []; var ha := 0.0
	for j in n + 1:
		var t := j / float(n); t = 1.0 - (1.0 - t) * (1.0 - t * 0.25)      # mais anéis perto da ponta
		# Folha: entra estreita no colarinho, abre a um terço e fecha em ponta.
		var forma := lerpf(0.80, 1.0, smoothstep(0.0, 0.30, t)) * (1.0 if t < 0.45 else sqrt(maxf(0.0, 1.0 - pow((t - 0.45) / 0.55, 1.75))) * lerpf(1.0, 0.88, (t - 0.45) / 0.55))
		var w := maxf(larga * forma * clampf(liso.call(ws, t) / media, 0.90, 1.10), 0.0006)
		var c: float = clampf((float(liso.call(cs, t)) - c0) * k, -0.05, 0.05); var h := y0 + comp * t
		var e := esp * lerpf(1.0, 0.45, t) * (0.12 if j == n else 1.0)
		var pts := [Vector2(c - w, 0.0), Vector2(c - w * 0.86, e * 0.20), Vector2(c - w * 0.36, e * 0.80), Vector2(c, e), Vector2(c + w * 0.36, e * 0.80), Vector2(c + w * 0.86, e * 0.20), Vector2(c + w, 0.0)]
		if j > 0:
			var o := Vector3(c, (ha + h) * 0.5, 0)
			for s: float in [-1.0, 1.0]:
				for q in 6:
					var cc: Color = fio if q in [0, 5] else ([cor.lightened(0.22), cor.darkened(0.10)][0 if (q == 1) == (s > 0) else 1] if q in [1, 4] else cor.darkened(0.24 if (q == 2) == (s > 0) else 0.34))
					m.quad(Vector3(ant[q].x, ha, ant[q].y * s), Vector3(ant[q + 1].x, ha, ant[q + 1].y * s), Vector3(pts[q + 1].x, h, pts[q + 1].y * s), Vector3(pts[q].x, h, pts[q].y * s), cc, o)
		ant = pts; ha = h
	var dom := Materiais.dominante(x.props.natureza, 0.22)
	if RAIOS.has(dom):
		m.brasa()
		for s: float in [-1.0, 1.0]: m.risco([[0.0, y0 + comp * 0.08], [(float(liso.call(cs, 0.3)) - c0) * k, y0 + comp * 0.3], [(float(liso.call(cs, 0.62)) - c0) * k, y0 + comp * 0.62]], 0.0045, (esp + 0.0008) * s, 0.002, Color(RAIOS[dom]))
		m.tex()
	if "trincada" in x.defeitos:
		for q in 2:
			var h := y0 + comp * (0.32 + q * 0.24)
			for s: float in [-1.0, 1.0]: m.risco([[-larga * 0.8, h], [-larga * 0.2, h + 0.012], [larga * 0.15, h - 0.005], [larga * 0.6, h + 0.014]], 0.004, (esp + 0.0012) * s, 0.002, Color("#17100e"))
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
	var q := int(it.get("qualidade", 0))
	if q >= 4:
		# Guarda de peça rara: asas que abrem para a lâmina e pedra no meio, como nas espadas de nome.
		var ouro := Color("#e8b84a")
		var pedra := Color(it.get("cor", "#8fd0ff")).lightened(0.25)
		var g := 0.085 * grande
		for s: float in [-1.0, 1.0]:
			for i in 3: m.em(Vector3(g * (0.45 + i * 0.30) * s, y + 0.016 + i * 0.012, 0), Vector3(0, 0, -s * (26 + i * 20))).prisma([[0.0, 0.013, 0.015, 0.004], [0.050 * grande, 0.012 - i * 0.002, 0.010, 0.003], [(0.092 - i * 0.014) * grande, 0.002, 0.003, 0.001]], ouro.darkened(i * 0.10))
		if q >= 5: m.brasa()
		m.em(Vector3(0, y, 0), Vector3(0, 0, 45)).caixa(Vector3(0.024, 0.024, 0.050), pedra)
		if q >= 5: m.em(Vector3(0, baixo - 0.040, 0), Vector3(0, 0, 45)).caixa(Vector3(0.020, 0.020, 0.020), pedra)
		m.tex()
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

## Metal forjado clareia um pouco e puxa para o aço; o resto fica na cor do próprio material.
static func _cor(x: Dictionary) -> Color:
	var c := Color(x.props.cor)
	return c.lerp(Color("#aeb6c4"), 0.40) if Dados.material(str(x.props.get("principal", ""))).get("tipo", "") in ["minerio", "metal"] else c

## Meia-largura em metros do molde no ponto u (0 a 1).
static func _larg(x: Dictionary, u: float, k: float) -> float:
	var w: Array = x.molde.w
	var f := clampf(u, 0.0, 1.0) * (w.size() - 1); var i := mini(int(f), w.size() - 2)
	return lerpf(float(w[i]), float(w[i + 1]), f - i) * k

static func _cabo_enrolado(m: Malha, p: Dictionary, cor: Color) -> void:
	var c := Color(p.cabo.props.cor).darkened(0.35) if p.has("cabo") else cor.darkened(0.5)
	m.tex()
	for i in 6: m.em(Vector3(0, -0.10 + i * 0.030, 0), Vector3(0, 0, 13 if i % 2 else -13)).prisma([[-0.010, 0.027, 0.027, 0.009], [0.010, 0.027, 0.027, 0.009]], c.lightened(0.08 * (i % 2)))
	m.em(Vector3(0, -0.13, 0)).prisma([[-0.016, 0.020, 0.020, 0.007], [0.0, 0.031, 0.031, 0.011], [0.014, 0.026, 0.026, 0.009]], Color("#8a6a3a"))

## Machado barbado: olho de ferro no cabo, bochecha que afina e meia-lua com o fio claro.
static func _machado(m: Malha, x: Dictionary, k: float, y: float) -> void:
	var cor := _cor(x); var fio := cor.lightened(0.5)
	var comp := clampf(float(x.molde.comp) * k * 0.62, 0.16, 0.30); var meia := clampf(_larg(x, 0.85, k) * 1.25, 0.09, 0.20)
	m.tex()
	m.em(Vector3(0, y, 0)).prisma([[-0.075, 0.034, 0.036, 0.012], [-0.045, 0.044, 0.046, 0.014], [0.045, 0.044, 0.046, 0.014], [0.075, 0.034, 0.036, 0.012]], cor.darkened(0.28))
	m.em(Vector3(-0.052, y, 0)).prisma([[-0.032, 0.022, 0.030, 0.008], [0.032, 0.022, 0.030, 0.008]], cor.darkened(0.15))
	var n := 9; var ant: Array = []
	for i in n:
		var u := i / (n - 1.0) * 2.0 - 1.0                        # de baixo (barba) para cima
		var bx := 0.030; var by := u * 0.040
		var gx := comp * (1.0 - 0.34 * u * u) + (0.0 if u > 0 else 0.018 * u * u); var gy := meia * (1.0 if u < 0 else 0.82) * u * (1.0 + 0.10 * u * u)
		var bi := Vector2(gx - 0.030, gy * 0.90)
		var pt := [Vector3(bx, by, 0.022), Vector3(lerpf(bx, bi.x, 0.55), lerpf(by, bi.y, 0.42), 0.017), Vector3(bi.x, bi.y, 0.011), Vector3(gx, gy, 0.0005)]
		if not ant.is_empty():
			for s: float in [-1.0, 1.0]:
				for q in 3:
					var e := func(v: Vector3) -> Vector3: return Vector3(v.x, v.y, v.z * s)
					m.em(Vector3(0, y, 0)).quad(e.call(ant[q]), e.call(ant[q + 1]), e.call(pt[q + 1]), e.call(pt[q]), [cor.darkened(0.18), cor.lightened(0.04 if i % 2 else 0.0), fio][q], Vector3(gx * 0.5, (gy + by) * 0.5, 0))
		if i == 0 or i == n - 1:
			for q in 3: m.quad(pt[q], pt[q + 1], pt[q + 1] * Vector3(1, 1, -1), pt[q] * Vector3(1, 1, -1), cor.darkened(0.35), Vector3(comp * 0.5, 0, 0))
		ant = pt
	m.em(Vector3.ZERO)
	for s: float in [-1.0, 1.0]: m.risco([[0.056, y - 0.022], [0.088, y], [0.056, y + 0.022]], 0.008, 0.022 * s, 0.003, Color("#c89a48"))

## Picareta: olho no meio e dois bicos que descem em arco até a ponta aguda.
static func _picareta(m: Malha, x: Dictionary, k: float, y: float) -> void:
	var cor := _cor(x); var meia := clampf(float(x.molde.comp) * k * 0.5, 0.22, 0.36)
	m.tex().em(Vector3(0, y, 0)).prisma([[-0.060, 0.036, 0.036, 0.012], [-0.035, 0.048, 0.044, 0.014], [0.040, 0.048, 0.044, 0.014], [0.058, 0.032, 0.032, 0.012]], cor.darkened(0.28))
	for s: float in [-1.0, 1.0]:
		var ant := Vector3(0.03 * s, y + 0.004, 0)
		for i in 6:
			var u := (i + 1) / 6.0; var pt := Vector3((0.03 + meia * u) * s, y + 0.004 - 0.115 * u * u, 0)
			var g := lerpf(0.030, 0.003, u * u) * (0.8 + _larg(x, 0.5 - 0.4 * u, 1.0) * 0.10); var g0 := lerpf(0.030, 0.003, pow(i / 6.0, 2.0)) * (0.8 + _larg(x, 0.5 - 0.4 * i / 6.0, 1.0) * 0.10)
			var d := pt - ant
			m.t = Transform3D(Basis(Quaternion(Vector3.UP, d.normalized())), ant)
			m.prisma([[0.0, g0, g0 * 0.85, g0 * 0.3], [d.length(), g, g * 0.85, g * 0.3]], cor.lightened(0.42) if i == 5 else cor.lightened(0.05 * (i % 2)))
			ant = pt
	m.em(Vector3.ZERO)

## Braço de arco: gomos que afinam do punho à ponta e viram para a frente no fim (recurvo).
static func _bracos(m: Malha, c: float, cor: Color, tr: Transform3D, rec := 1.0, grosso := 1.0) -> void:
	var mad := cor.darkened(0.10)
	for s: float in [-1.0, 1.0]:
		var ant := Vector3.ZERO
		for i in 8:
			var u := (i + 1) / 8.0
			var pt := Vector3(0, u * c * 0.5 * s, _curva_arco(u, c, rec))
			var d := pt - ant; var g := lerpf(1.0, 0.42, u) * grosso
			m.t = tr * Transform3D(Basis(Quaternion(Vector3.UP, d.normalized())), (ant + pt) * 0.5)
			m.caixa(Vector3(0.040 * g + 0.006, d.length() * 1.08, 0.026 * g + 0.006), mad.lightened(0.10 * (i % 2)))
			if i in [2, 5]: m.caixa(Vector3(0.046 * g + 0.008, 0.016, 0.032 * g + 0.010), Color("#b98a44"))
			ant = pt
		m.t = tr * Transform3D(Basis.IDENTITY, ant)
		m.caixa(Vector3(0.018, 0.034, 0.026), Color("#d8b060"))
	m.t = tr

## Duas pás que se encontram num cotovelo. A largura de cada trecho é a que a mesa cortou; o miolo leva a tira do cabo.
static func _bumerangue(m: Malha, it: Dictionary, k: float) -> void:
	var x: Dictionary = it.partes.corpo
	var cor := Color(x.props.cor)
	var mat := Dados.material(str(x.props.get("principal", "")))
	var banana := str(x.props.get("principal", "")) == "bananarangue"
	m.tex("gaia_madeira_casa" if mat.get("tipo", "") == "madeira" else "comum_metal_ferro" if mat.get("tipo", "") == "metal" else "", 0.85)
	var c := float(x.molde.comp) * k * 0.62
	var n := 14
	var ant := []
	for i in n + 1:
		var u := i / float(n) * 2.0 - 1.0
		var a := u * 1.02
		var o := Vector3(sin(a) * c * 0.62, (cos(a) - 0.62) * c * 0.62, 0.0)
		var r := Vector3(sin(a), cos(a), 0)
		var w := _larg(x, i / float(n), k) * (1.25 if not banana else 1.5) * (1.0 - 0.55 * smoothstep(0.86, 1.0, absf(u)))
		var e := (0.020 if not banana else 0.040) * (1.0 - 0.5 * absf(u))
		var linha := [o + r * w, o + Vector3(0, 0, e), o - r * w, o - Vector3(0, 0, e)]
		if i > 0:
			var tom := cor.lightened(0.10 * (i % 2)) if not (banana and (i <= 1 or i == n)) else Color("#5a3d1c")
			for q in 4: m.quad(ant[q], ant[(q + 1) % 4], linha[(q + 1) % 4], linha[q], tom.lightened(0.22) if q in [0, 3] else tom.darkened(0.12), (o + ant[1]) * 0.5)
		ant = linha
	var tira := Color(it.partes.empunhadura.props.cor) if it.partes.has("empunhadura") else Color("#6a4a30")
	m.tex()
	for i in 4:
		var a := PEGA_BUME + (i - 1.5) * 0.085      # a tira fica onde a mão fecha
		m.em(Vector3(sin(a) * c * 0.62, (cos(a) - 0.62) * c * 0.62, 0), Vector3(0, 0, -rad_to_deg(a))).caixa(Vector3(0.030, _larg(x, 0.14, k) * 2.9, 0.045), tira.darkened(0.08 * (i % 2)))
	m.em(Vector3.ZERO)

static func _curva_arco(u: float, c: float, rec := 1.0) -> float: return c * (0.20 * u * u - 0.085 * rec * smoothstep(0.72, 1.0, u))

## Onde a corda prende, no espaço da malha do arco.
static func ponta_corda(c: float, rec := 1.0) -> Vector3: return Vector3(0, c * 0.5, _curva_arco(1.0, c, rec))

## Comprimento da arma de corda em metros, já com o feitio (curto, recurvo, longo).
static func comprimento(it: Dictionary) -> float:
	var pr: Dictionary = it.partes[FabricaItem.id_principal(it.tipo)]
	return float(pr.molde.comp) * 0.012 * float({"arco_curto": 0.78, "arco_longo": 1.32}.get(str(pr.get("feitio", "")), 1.0))

static func recurvo(it: Dictionary) -> float: return float({"arco_curto": 0.5, "arco_longo": 0.0, "arco_recurvo": 1.7}.get(str(it.partes.bracos.get("feitio", "")), 1.0))

static func _arco(m: Malha, it: Dictionary, c: float, cor: Color, corda: bool) -> void:
	var mat := Dados.material(str(it.partes.bracos.props.get("principal", "")))
	var tipo := str(mat.get("tipo", ""))
	var rec := recurvo(it)
	m.tex("gaia_madeira_casa" if tipo == "madeira" else "comum_metal_ferro" if tipo == "metal" else "", 0.85)
	# O corte da mesa aparece: braço que ficou grosso é grosso, o que ficou fino é fino.
	var w: Array = it.partes.bracos.molde.w
	var corpo := clampf(FabricaItem._media(w) / 1.45, 0.6, 1.6) if not w.is_empty() else 1.0
	_bracos(m, c, cor, Transform3D.IDENTITY, rec, (1.18 if str(it.partes.bracos.get("feitio", "")) == "arco_longo" else 1.0) * corpo)
	if tipo in ["osso", "metal"]:      # espinhos ou garras de metal nas costas do arco
		for s: float in [-1.0, 1.0]:
			for u: float in [0.42, 0.62, 0.82]: m.em(Vector3(0, u * c * 0.5 * s, _curva_arco(u, c, rec) - 0.012), Vector3(-90 + 18 * s, 0, 0)).cilindro(0.013, 0.0, 0.055 - 0.02 * u, 4, cor.lightened(0.18))
	if int(it.get("qualidade", 0)) >= 4:      # obra boa ganha ponteira de latão com gema
		m.tex()
		for s: float in [-1.0, 1.0]:
			m.em(Vector3(0, 0.20 * c * s, _curva_arco(0.40, c, rec) - 0.018)).bola(0.017, 6, 4, Color(it.partes.get("nucleo", {}).get("props", {}).get("cor", "#f4bd48")).lightened(0.15))
	m.tex()
	var pega := Color(it.partes.empunhadura.props.cor) if it.partes.has("empunhadura") else Color("#5a3a28")
	for i in 5: m.em(Vector3(0, -0.056 + i * 0.028, 0.002), Vector3(12 if i % 2 else -12, 0, 0)).prisma([[-0.014, 0.027, 0.023, 0.008], [0.014, 0.027, 0.023, 0.008]], pega.lightened(0.08 * (i % 2)))
	for s: float in [-1.0, 1.0]: m.em(Vector3(0, 0.082 * s, 0.003)).prisma([[-0.008, 0.032, 0.027, 0.009], [0.008, 0.032, 0.027, 0.009]], Color("#c89a48"))
	if corda:
		var q := ponta_corda(c, rec); m.em(Vector3(0, 0, q.z)).caixa(Vector3(0.006, c, 0.006), Color("#efe6d0"))
	m.em(Vector3.ZERO)

static func _besta(m: Malha, p: Dictionary, c: float, cor: Color, corda: bool) -> void:
	var mad := Color(p.coronha.props.cor) if p.has("coronha") else Color("#7a4e30"); var ferro := Color("#7f8692")
	m.tex("gaia_madeira_casa", 0.85)
	# Coronha: ombro largo atrás, corpo e trilho do virote na frente. O cano corre em +Y.
	m.em(Vector3.ZERO).prisma([[-0.26, 0.026, 0.060, 0.014], [-0.16, 0.030, 0.046, 0.014], [-0.04, 0.026, 0.030, 0.010], [0.10, 0.032, 0.036, 0.012], [0.40, 0.028, 0.030, 0.010]], mad)
	m.tex()
	m.em(Vector3(0, -0.262, 0)).prisma([[-0.014, 0.028, 0.062, 0.012], [0.006, 0.030, 0.064, 0.012]], ferro.darkened(0.25))
	m.em(Vector3(0, 0.22, -0.036)).caixa(Vector3(0.022, 0.36, 0.010), ferro)
	m.em(Vector3(0, 0.09, -0.044)).cilindro(0.016, 0.016, 0.022, 8, Color("#c89a48"))
	m.em(Vector3(0, 0.030, 0.050), Vector3(-24, 0, 0)).caixa(Vector3(0.010, 0.060, 0.012), ferro)          # gatilho
	m.em(Vector3(0, -0.055, 0.080), Vector3(129.7, 0, 0)).prisma([[-0.060, 0.022, 0.024, 0.008], [0.055, 0.019, 0.021, 0.008], [0.068, 0.024, 0.026, 0.008]], mad.darkened(0.18))      # punho
	m.em(Vector3(0, 0.392, 0)).prisma([[-0.030, 0.040, 0.042, 0.012], [0.018, 0.040, 0.042, 0.012]], ferro.darkened(0.1))
	for s: float in [-1.0, 1.0]: m.em(Vector3(0.030 * s, 0.44, 0), Vector3(0, 0, -8 * s)).caixa(Vector3(0.012, 0.08, 0.018), ferro)     # estribo
	m.em(Vector3(0, 0.478, 0)).caixa(Vector3(0.082, 0.012, 0.018), ferro)
	var metal: bool = cor.s < 0.25
	var tr := Transform3D(Basis(Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, -1, 0)), Vector3(0, 0.385, -0.02))
	m.tex("" if metal else "gaia_madeira_casa", 0.85)
	_bracos(m, c, cor, tr, 0.6, 0.95)
	m.tex()
	if corda:
		var q := ponta_corda(c, 0.6)
		m.em(Vector3(0, 0.385 - q.z, -0.045)).caixa(Vector3(c, 0.006, 0.006), Color("#efe6d0"))
	m.em(Vector3.ZERO)

## Cajado comprido (KayKit) com a cabeça do que foi posto nela: chapéu de cogumelo, flor aberta, gema ou orbe.
static func _cajado(m: Malha, it: Dictionary, p: Dictionary, haste: Dictionary) -> void:
	var nuc := str(p.nucleo.props.get("principal", "")) if p.has("nucleo") else ""
	var tipo := str(Dados.material(nuc).get("tipo", "")); var cor := _cor(p.nucleo) if p.has("nucleo") else Color(it.cor)
	var pau := (_cor(haste) if not haste.is_empty() else Color("#7a5a3a")).lightened(0.22); var foco := (Color(p.foco.props.cor) if p.has("foco") else Color("#c89a48")).lerp(Color("#9a6428"), 0.6).darkened(0.12)
	var de_pau: bool = haste.is_empty() or str(Dados.material(str(haste.props.get("principal", ""))).get("tipo", "")) == "madeira"
	var planta := "cogumelo" if "cogumelo" in nuc else "flor" if nuc in ["flor_roxa", "rosa_carmim", "lirio_perola", "cacto_acafrao"] else ""
	var gema: bool = planta == "" and tipo in ["gema", "cristal", "runa", "pedra"]
	var e := clampf(float(haste.molde.comp) / 140.0, 0.75, 1.12) * 0.84 if not haste.is_empty() else 0.84
	var tex := "gaia_madeira_casa" if de_pau else ""
	var c := {Equipo.MADEIRA: [pau, tex], Equipo.METAL: [foco, ""], Equipo.BORDA: [foco.lightened(0.2), ""], Equipo.COURO: [pau.lightened(0.10), tex], Equipo.LATAO: [foco, ""], Equipo.CLARO: [pau.lightened(0.2), tex]}
	m.t = Transform3D(Basis.from_scale(Vector3.ONE * e), Vector3.ZERO)
	Equipo.por_em(m, "cajado_orbe", c)
	# O cabo do pacote é grosso demais para a mão: afina a haste e deixa a cabeça em proporção.
	for i in m._v.size():
		var q := m._v[i]; var f := lerpf(0.46, 0.78, smoothstep(0.42, 0.72, q.y / e)); m._v[i] = Vector3(q.z * f, q.y, -q.x * minf(f, 0.36 if q.y / e > 0.45 else 0.46))
		m._n[i] = Vector3(m._n[i].z, m._n[i].y, -m._n[i].x)            # o gancho aparece de frente e de costas, que é como a câmera vê
	m.tex(); m.t = Transform3D.IDENTITY
	var topo := Vector3(0, 0.93 * e, 0)
	if FabricaItem.efeito(it, "caduceu") > 0: _caduceu(m)
	elif planta == "cogumelo":
		m.em(topo).cilindro(0.040, 0.030, 0.16, 7, Color("#efe2c6"))
		m.em(topo + Vector3(0, 0.12, 0), Vector3(0, 0, 8), Vector3(1.0, 0.62, 1.0)).bola(0.165, 10, 5, cor)
		m.em(topo + Vector3(0, 0.095, 0), Vector3(0, 0, 8)).cilindro(0.150, 0.120, 0.035, 10, Color("#d8c8a8"))
		for i in 6: m.em(topo + Vector3(cos(i * 1.05) * 0.112, 0.175 + 0.02 * (i % 2), sin(i * 1.05) * 0.112)).bola(0.024 + 0.008 * (i % 2), 5, 3, Color("#fff6de"))
		m.em(topo + Vector3(0.085, 0.0, 0.03), Vector3(0, 0, -28)).cilindro(0.014, 0.011, 0.07, 5, Color("#efe2c6"))
		m.em(topo + Vector3(0.108, 0.045, 0.03), Vector3(0, 0, -28), Vector3(1, 0.65, 1)).bola(0.048, 7, 4, cor.lightened(0.12))
	elif planta == "flor":
		m.em(topo + Vector3(0, 0.03, 0)).cilindro(0.045, 0.030, 0.10, 6, Color("#4a7a3a"))
		for anel in 2:
			for i in 6:
				var a := i / 6.0 * TAU + anel * 0.52; var d := Vector3(cos(a), 0, sin(a))
				m.em(topo + Vector3(0, 0.11 + anel * 0.03, 0) + d * (0.098 - anel * 0.035), Vector3(0, -rad_to_deg(a), 24.0 + anel * 28.0), Vector3(1.0, 0.24, 0.62)).bola(0.088 - anel * 0.018, 6, 4, cor.lightened(0.10 + anel * 0.12))
		m.em(topo + Vector3(0, 0.155, 0)).bola(0.040, 7, 5, Color("#ffd56a"))
	elif gema:
		m.em(Vector3(0, 0.93 * e, 0), Vector3(0, 20, 0), Vector3(1.0, 1.9, 1.0)).bola(0.075, 6, 2, cor.lightened(0.15))
		for i in 3: m.em(Vector3(cos(i * 2.1) * 0.05, 0.83 * e, sin(i * 2.1) * 0.05), Vector3(24.0 * sin(i * 2.1), 0, -24.0 * cos(i * 2.1)), Vector3(1.0, 2.0, 1.0)).bola(0.030, 5, 2, cor.lightened(0.3))
	else:
		# Orbe do material, preso no gancho.
		m.em(Vector3(0, 0.92 * e, 0)).bola(0.092, 10, 7, cor.lightened(0.10))
		m.em(Vector3(-0.030, 0.92 * e + 0.035, -0.060)).bola(0.026, 6, 4, cor.lightened(0.6))
	m.em(Vector3.ZERO)

## Escudo forjado na casa: placa fina de curva leve, borda chanfrada, umbo discreto e o avesso limpo.
## Sai com a frente em +Z e o alto em +Y; quem prende no braço é "no_braco".
const GROSSURA := 0.011
static func _escudo(m: Malha, it: Dictionary, x: Dictionary, k: float) -> void:
	var mat := str(Dados.material(str(x.props.get("principal", ""))).get("tipo", ""))
	m.varia = 0.012
	var tabua := mat == "madeira"; var metal := mat in ["minerio", "metal"]
	var alt := clampf(float(x.molde.comp) * k * 0.92, 0.50, 0.80)
	var h := alt * 0.5; var w := clampf(_larg(x, 0.6, k), alt * 0.36, alt * 0.44)
	if not metal: h = clampf(alt * 0.46, 0.25, 0.33); w = h
	var cor := _cor(x); var fino := int(it.get("qualidade", 0)) >= 3
	if metal: cor = cor.lerp(Color("#434d5f"), 0.55)          # o mesmo aço da armadura
	var aro := Color("#b98d45") if fino else Color("#7d828c")
	var couro := Color(it.partes.correia.props.cor) if it.partes.has("correia") else Color("#6b4329")
	couro = couro.lerp(Color("#5a3a26"), 0.35)
	var fundo := 0.050 if metal else 0.042
	# Contorno por coluna: alto e baixo da placa em cada x.
	var cima := func(px: float) -> float: return h * (1.0 - 0.055 * (1.0 - cos(px / w * PI)) ) if metal else sqrt(maxf(0.0, 1.0 - px * px / (w * w))) * h
	var baixo := func(px: float) -> float:
		if not metal: return -sqrt(maxf(0.0, 1.0 - px * px / (w * w))) * h
		return -h + h * 1.42 * (0.42 * absf(px / w) + 0.58 * absf(px / w) ** 3.2)
	var z := func(px: float, py: float) -> float:
		var u := px / w; var v := py / h
		return fundo * (1.0 - u * u * 0.95 - v * v * (0.30 if metal else 0.75)) + (0.010 * (1.0 - minf(1.0, absf(u) * 3.2)) if metal else 0.0) - 0.022
	var normal := func(px: float, py: float) -> Vector3:
		var e := 0.004
		return Vector3(z.call(px - e, py) - z.call(px + e, py), z.call(px, py - e) - z.call(px, py + e), e * 2.0).normalized()
	var face := func(a: Vector2, b: Vector2, c: Vector2, d: Vector2, desce: float, tom: Color, frente: bool) -> void:
		for q: Array in [[a, b, c], [a, c, d]]:
			var p: Array = q.map(func(r: Vector2) -> Vector3: return Vector3(r.x, r.y, z.call(r.x, r.y) - desce))
			var de := m._n.size()
			m.tri(p[0], p[1], p[2], tom, (p[0] + p[1] + p[2]) / 3.0 + Vector3(0, 0, -1 if frente else 1))
			if m._n.size() == de: continue
			if metal and frente:                     # trecho da pintura de ferro só com riscos de martelo, sem as manchas
				for i in 3: m._uv[de + i] = Vector2(0.02 + (m._v[de + i].x / w + 1.0) * 0.24, 0.79 + (1.0 - m._v[de + i].y / h) * 0.27)
			for i in 3: m._n[de + i] = (m.t.basis * normal.call(m._v[de + i].x, m._v[de + i].y)).normalized() * (1.0 if frente else -1.0)
	m.em(Vector3.ZERO)
	# Frente e avesso, coluna por coluna. Na madeira cada tábua tem o seu tom e uma junta escura.
	var nt := 6 if tabua else 1; var sub := 2 if tabua else 12
	for i in nt:
		var x0 := lerpf(-w, w, float(i) / nt); var x1 := lerpf(-w, w, float(i + 1) / nt)
		var tom: Color = cor.darkened([0.0, 0.13, 0.04, 0.17, 0.02, 0.10][i % 6]) if tabua else cor
		for s in sub:
			var a := lerpf(x0, x1, float(s) / sub); var b := lerpf(x0, x1, float(s + 1) / sub)
			for r in 6:
				var f0 := r / 6.0; var f1 := (r + 1) / 6.0
				var pa := Vector2(a, lerpf(baixo.call(a), cima.call(a), f0)); var pb := Vector2(b, lerpf(baixo.call(b), cima.call(b), f0))
				var pc := Vector2(b, lerpf(baixo.call(b), cima.call(b), f1)); var pd := Vector2(a, lerpf(baixo.call(a), cima.call(a), f1))
				m.tex("gaia_arvore_tronco" if tabua else "comum_metal_ferro" if metal else "", 0.88)
				var beira := maxf(absf(a + b) * 0.5 / w, absf(f0 + f1 - 1.0) * 0.8); var luz := lerpf(0.10, -0.20, beira ** 2.5)     # clara no bojo, escura junto da aba
				face.call(pa, pb, pc, pd, 0.0, tom if tabua else tom.lightened(luz) if luz > 0.0 else tom.darkened(-luz), true)
				m.tex()
				face.call(pa, pb, pc, pd, GROSSURA, tom.darkened(0.30) if tabua else couro.darkened(0.12), false)
		if tabua and i > 0:
			m.tex()
			for r in 6:
				var y0 := lerpf(baixo.call(x0), cima.call(x0), r / 6.0); var y1 := lerpf(baixo.call(x0), cima.call(x0), (r + 1) / 6.0)
				face.call(Vector2(x0 - 0.0022, y0), Vector2(x0 + 0.0022, y0), Vector2(x0 + 0.0022, y1), Vector2(x0 - 0.0022, y1), -0.0008, cor.darkened(0.62), true)
	# Borda: aba, chanfro e quina, fina. O contorno roda uma vez.
	var pts: Array[Vector2] = []
	if metal:
		for i in 13: pts.append(Vector2(lerpf(-w, w, i / 12.0), cima.call(lerpf(-w, w, i / 12.0))))
		for i in range(1, 24):
			var px := w * cos(PI * i / 24.0); pts.append(Vector2(px, baixo.call(px)))
		pts.append(Vector2(-w, baixo.call(-w)))
	else:
		for i in 32: pts.append(Vector2(cos(TAU * i / 32.0) * w, sin(TAU * i / 32.0) * h))
	var ca := aro if not metal else cor.lightened(0.34)
	m.tex()
	var lg := 0.019 if metal else 0.022
	var dentro: Array[Vector2] = []
	for i in pts.size():
		var tg := (pts[(i + 1) % pts.size()] - pts[i - 1]).normalized(); var nr := Vector2(-tg.y, tg.x)
		dentro.append(nr if nr.dot(-pts[i]) > 0.0 else -nr)
	var sec := [[lg, 0.0005], [lg - 0.003, 0.005], [0.004, 0.005], [-0.003, -0.002], [-0.003, -GROSSURA], [0.004, -GROSSURA - 0.003], [lg * 0.7, -GROSSURA - 0.0005]]
	var pt := func(i: int, s: int) -> Vector3:
		var q: Vector2 = pts[i % pts.size()] + dentro[i % pts.size()] * float(sec[s][0]); return Vector3(q.x, q.y, z.call(q.x, q.y) + float(sec[s][1]))
	for i in pts.size():
		var meio := (pt.call(i, 1) + pt.call(i + 1, 5)) * 0.5 as Vector3
		for s in sec.size() - 1: m.quad(pt.call(i, s), pt.call(i + 1, s), pt.call(i + 1, s + 1), pt.call(i, s + 1), ca.lightened(0.10) if s in [0, 2] else ca.darkened(0.25) if s > 3 else ca, meio)
	# Cravos na aba.
	m.tex()
	var salto := 3 if metal else 4
	for i in range(0, pts.size(), salto):
		var p: Vector3 = pt.call(i, 1).lerp(pt.call(i, 2), 0.45); m.em(p, Vector3.ZERO, Vector3(1, 1, 0.5)).bola(0.0048, 5, 3, ca.lightened(0.25))
	# Reforço do meio: umbo baixo de ferro, com o martelo gravado pequeno quando a peça é fina.
	m.tex()
	var cb := aro if not metal else cor.darkened(0.10); var zb: float = z.call(0.0, 0.0); var rb := 0.052 if metal else 0.066
	var anel := [[rb, 0.000], [rb * 0.94, 0.005], [rb * 0.72, 0.006], [rb * 0.60, 0.015], [rb * 0.34, 0.023], [0.0, 0.026]]
	m.em(Vector3(0, 0, zb))
	for i in 16:
		var d0 := Vector3(cos(TAU * i / 16), sin(TAU * i / 16), 0); var d1 := Vector3(cos(TAU * (i + 1) / 16), sin(TAU * (i + 1) / 16), 0)
		for s in anel.size() - 1:
			var u0 := Vector3(0, 0, anel[s][1]); var u1 := Vector3(0, 0, anel[s + 1][1])
			m.quad(d0 * anel[s][0] + u0, d1 * anel[s][0] + u0, d1 * anel[s + 1][0] + u1, d0 * anel[s + 1][0] + u1, cb.lightened(0.05 * s), Vector3(0, 0, -0.3))
	if metal:      # nervura estreita que desce do umbo, no lugar do emblema grande
		for s: float in [-1.0, 1.0]:
			var fim: float = (cima.call(0.0) - lg) if s > 0 else (baixo.call(0.0) + lg)
			for q in 5:
				var y0 := lerpf(rb * 0.95 * s, fim, q / 5.0); var y1 := lerpf(rb * 0.95 * s, fim, (q + 1) / 5.0); var l0 := lerpf(0.011, 0.005, q / 5.0); var l1 := lerpf(0.011, 0.005, (q + 1) / 5.0)
				m.em(Vector3.ZERO)
				for t2: float in [-1.0, 1.0]: m.quad(Vector3(0, y0, z.call(0, y0) + 0.005), Vector3(0, y1, z.call(0, y1) + 0.005), Vector3(l1 * t2, y1, z.call(l1, y1)), Vector3(l0 * t2, y0, z.call(l0, y0)), aro if fino else cor.lightened(0.16), Vector3(0, (y0 + y1) * 0.5, -0.3))
	# Avesso: braçadeira larga de couro que abraça o antebraço, e punho roliço dentro da mão.
	m.em(Vector3.ZERO).tex()
	var zf: float = z.call(ALCA.x, 0.062) - GROSSURA
	var volta := func(q: int) -> Vector2:
		var a := PI * q / 8.0; return Vector2(cos(a) * 0.064, lerpf(zf, -0.066, minf(1.0, sin(a) * 1.5)) - sin(a) * 0.058)
	for q in 8:
		var a: Vector2 = volta.call(q); var b: Vector2 = volta.call(q + 1)
		for f: float in [1.0, 0.92]:
			m.quad(Vector3(ALCA.x - 0.024, a.x * f, a.y * f), Vector3(ALCA.x + 0.024, a.x * f, a.y * f), Vector3(ALCA.x + 0.024, b.x * f, b.y * f), Vector3(ALCA.x - 0.024, b.x * f, b.y * f), couro if f == 1.0 else couro.darkened(0.3), Vector3(ALCA.x, 0, -0.06) if f == 1.0 else Vector3(ALCA.x, (a.x + b.x) * 2.0, (a.y + b.y) * 0.5 - 0.4 * sin(PI * (q + 0.5) / 8.0)))
	m.tex()
	for s: float in [-1.0, 1.0]:
		m.em(Vector3(ALCA.x, 0.068 * s, z.call(ALCA.x, 0.068) - GROSSURA - 0.002), Vector3.ZERO, Vector3(1, 1, 0.5)).bola(0.009, 6, 4, aro)
		var pe := Vector3(ALCA.y, 0.066 * s, z.call(ALCA.y, 0.066) - GROSSURA); var pu := Vector3(ALCA.y, 0.056 * s, -0.066)
		Obra.viga_de(m, pe, pu, 0.016, aro.darkened(0.25)); m.em(pe, Vector3.ZERO, Vector3(1, 1, 0.4)).bola(0.016, 7, 4, aro.darkened(0.15))
	m.em(Vector3(ALCA.y, -0.060, -0.066)).tex().cilindro(0.0125, 0.0125, 0.120, 8, couro.darkened(0.15))
	m.tex().em(Vector3.ZERO)

const ALCA := Vector2(0.085, -0.170)       ## braçadeira e alça, ao longo do antebraço (x do escudo)

## Do escudo para o antebraço esquerdo: frente para fora do braço, alto para cima com o braço dobrado.
static func no_braco() -> Transform3D:
	return Transform3D(Basis(Vector3(0, 1, 0), Vector3(0, 0, -1), Vector3(-1, 0, 0)), Vector3(-0.066, -0.215, 0.0))

## Peitoral no feitio do corpo: placa do peito com a linha do meio, faixas de barriga, gola, ombreiras em camadas e fivelas.
static func peitoral(m: Malha, it: Dictionary) -> void:
	var c := Color(it.cor)
	var prim: Dictionary = it.partes[FabricaItem.id_principal(it.tipo)]
	var tipo: String = Dados.material(str(prim.props.get("principal", ""))).get("tipo", "")
	var duro := tipo in ["minerio", "metal", "casco", "escama"]
	if duro: c = _cor(prim)
	var pint := "" if duro else "comum_couro_marrom"
	var borda := Color("#c89a48") if int(it.qualidade) >= 3 else c.darkened(0.45)
	# Anéis em volta do tronco: [y, meia largura, fundo na frente, fundo atrás]. y para cima, frente em -Z.
	var an := [[-0.205, 0.168, 0.128, 0.120], [-0.150, 0.166, 0.132, 0.120], [-0.095, 0.170, 0.140, 0.122], [-0.030, 0.180, 0.156, 0.130], [0.040, 0.190, 0.166, 0.138], [0.105, 0.186, 0.156, 0.138], [0.160, 0.160, 0.128, 0.126], [0.190, 0.120, 0.096, 0.106]]
	var lados := 12
	var pt := func(i: int, q: int, fora := 0.0) -> Vector3:
		var a := TAU * q / lados; var r: Array = an[i]
		var z := -cos(a); var ex: float = r[2] if z < 0 else r[3]
		var crista := 0.014 if q == 0 and i in [2, 3, 4, 5] else 0.0
		return Vector3(sin(a) * (r[1] + fora), r[0], z * (ex + fora) - crista)
	for i in an.size() - 1:
		m.tex(pint, 0.85)
		var lamina := i < 3                          # as três de baixo são faixas sobrepostas
		for q in lados:
			var cc := c.darkened(0.10 if lamina and i % 2 else 0.0).lightened(0.05 if q in [0, 11] else 0.0)
			var f0 := 0.010 if lamina else 0.004; var f1 := 0.0 if lamina else 0.004
			m.quad(pt.call(i, q, f0), pt.call(i, q + 1, f0), pt.call(i + 1, q + 1, f1), pt.call(i + 1, q, f1), cc, Vector3(0, (float(an[i][0]) + float(an[i + 1][0])) * 0.5, 0))
	m.tex()
	for i: int in [0, 3, 7]:
		for q in lados: Obra.viga_de(m, pt.call(i, q, 0.010), pt.call(i, q + 1, 0.010), 0.012, borda)
	for s: float in [-1.0, 1.0]:
		for i in 3:       # ombreira em três lâminas que descem pelo braço
			m.tex(pint, 0.85)
			m.em(Vector3((0.185 + i * 0.034) * s, 0.150 - i * 0.040, 0.0), Vector3(0, 0, -(28 + i * 16) * s), Vector3(1.0, 0.62, 1.12)).bola(0.094 - i * 0.008, 10, 5, c.lightened(0.05 - i * 0.05))
			m.tex()
			if i == 0: m.em(Vector3(0.196 * s, 0.196, 0.0)).bola(0.014, 6, 4, borda.lightened(0.2))
		for y: float in [-0.12, -0.02]:
			m.em(Vector3(0.176 * s, y, 0.0)).caixa(Vector3(0.018, 0.028, 0.12), Color("#4a2e1e"))
			m.em(Vector3(0.187 * s, y, -0.030)).caixa(Vector3(0.010, 0.034, 0.030), Color("#d8b060"))
	if FabricaItem.efeito(it, "espinhos") > 0:
		for s: float in [-1.0, 1.0]:
			for i in 3: m.em(Vector3((0.17 + i * 0.045) * s, 0.20 - i * 0.03, 0), Vector3(0, 0, -(12 + i * 24) * s)).cilindro(0.020, 0.0, 0.11, 6, Color("#e8dcc0"))
	if it.tipo == "manto": m.em(Vector3(0, -0.30, 0.17), Vector3(-6, 0, 0)).caixa(Vector3(0.52, 1.0, 0.03), c, 0.72)
	m.em(Vector3.ZERO)

## Elmo de metal com nasal e crista, ou capuz quando o casco é de couro, pele ou pano. Origem na junta da cabeça.
static func elmo(m: Malha, it: Dictionary) -> void:
	var prim: Dictionary = it.partes[FabricaItem.id_principal(it.tipo)]
	var tm: String = Dados.material(str(prim.props.get("principal", ""))).get("tipo", "")
	var borda := Color("#c89a48") if int(it.qualidade) >= 3 else Color("#5a5660")
	const K := 1.0
	if not tm in ["minerio", "metal", "casco", "escama", "osso", "pedra"]:
		var c := Color(it.cor).darkened(0.25)
		var dentro := Color("#1a1218")
		# Anéis deitados do pescoço ao cocuruto; a frente fica aberta em volta do rosto.
		var an := [[-0.05, 0.176, 0.180], [0.04, 0.200, 0.204], [0.14, 0.212, 0.216], [0.24, 0.202, 0.216], [0.315, 0.156, 0.186], [0.365, 0.078, 0.120], [0.385, 0.006, 0.030]]
		var n := 14
		var pt := func(i: int, q: float, f := 1.0) -> Vector3:
			var abre: float = [0.92, 0.80, 0.74, 0.66, 0.42, 0.10, 0.0][i]
			var a := lerpf(abre, TAU - abre, q / n)
			var r: Array = an[i]
			return Vector3(sin(a) * r[1] * f, r[0], -cos(a) * r[2] * f + 0.02 + 0.04 * maxf(0.0, r[0] - 0.2)) * K
		m.tex("comum_couro_marrom", 0.8)
		for i in an.size() - 1:
			for q in n:
				m.quad(pt.call(i, q), pt.call(i, q + 1), pt.call(i + 1, q + 1), pt.call(i + 1, q), c.darkened(0.05 * (q % 2)), Vector3(0, 0.15, 0.02))
				m.quad(pt.call(i, q + 1, 0.95), pt.call(i, q, 0.95), pt.call(i + 1, q, 0.95), pt.call(i + 1, q + 1, 0.95), dentro, Vector3(0, (an[i][0] + an[i + 1][0]) * 0.5, -3.0))
			for q: int in [0, n]: Obra.viga_de(m, pt.call(i, q, 1.0), pt.call(i + 1, q, 1.0), 0.020, c.lightened(0.10))
			m.em(Vector3.ZERO)
		m.tex()
		m.em(Vector3.ZERO)
		return
	var c := _cor(prim)
	var an := [[0.165, 0.198, 0.204], [0.215, 0.202, 0.208], [0.275, 0.188, 0.196], [0.330, 0.150, 0.160], [0.368, 0.088, 0.096], [0.384, 0.006, 0.006]]
	var n := 14
	var pt := func(i: int, q: int, f := 0.0) -> Vector3:
		var a := TAU * q / n; var r: Array = an[i]
		return Vector3(sin(a) * (r[1] + f), r[0], -cos(a) * (r[2] + f) + 0.02)
	for i in an.size() - 1:
		for q in n: m.quad(pt.call(i, q), pt.call(i, q + 1), pt.call(i + 1, q + 1), pt.call(i + 1, q), c.darkened(0.06 * (q % 2)), Vector3(0, 0.12, 0.02))
	for q in n: Obra.viga_de(m, pt.call(1, q, 0.004), pt.call(1, q + 1, 0.004), 0.020, borda)
	m.em(Vector3(0, 0.150, -0.196), Vector3(5, 0, 0)).caixa(Vector3(0.028, 0.115, 0.016), borda, 0.6)
	for s: float in [-1.0, 1.0]: m.em(Vector3(0.180 * s, 0.095, -0.05), Vector3(0, 8 * s, 6 * s)).caixa(Vector3(0.018, 0.165, 0.110), c.darkened(0.10), 0.7)
	m.em(Vector3(0, 0.105, 0.210), Vector3(16, 0, 0)).caixa(Vector3(0.25, 0.14, 0.018), c.darkened(0.10), 0.9)
	for i in 8: m.em(Vector3(0, 0.398 - (i - 3) * (i - 3) * 0.0052, -0.105 + i * 0.040), Vector3(-36 + i * 15, 0, 0)).caixa(Vector3(0.030, 0.085, 0.046), Color("#8c2f2a").lightened(0.06 * (i % 2)))
	m.em(Vector3.ZERO)

## Colar no peito: corrente em V e o pingente que diz o que ele é. frente = quanto a armadura empurra para fora.
static func colar(m: Malha, it: Dictionary, frente := 0.0) -> void:
	var elo := Color("#8f949f")
	var sorte := FabricaItem.efeito(it, "sorte") > 0.0
	var vamp := FabricaItem.efeito(it, "vampirico") > 0.0
	var fundo := Vector3(0, 0.055, -0.182 - frente)
	for s: float in [-1.0, 1.0]:
		var ant := Vector3(0.088 * s, 0.215, -0.040 - frente * 0.5)
		for i in 6:
			var k := (i + 1) / 6.0
			var p := Vector3(lerpf(0.088, 0.012, k) * s, lerpf(0.215, fundo.y + 0.02, k), lerpf(-0.040 - frente * 0.5, fundo.z, sqrt(k)))
			Obra.viga_de(m, ant, p, 0.013 if i % 2 else 0.009, elo.darkened(0.18 * (i % 2)))
			ant = p
	if sorte:
		m.em(fundo + Vector3(0, 0.004, 0)).cilindro(0.020, 0.020, 0.018, 8, Color("#d8a83a"))
		m.em(fundo + Vector3(0, -0.036, -0.004), Vector3(8, 0, 0), Vector3(0.95, 1.5, 0.85)).bola(0.034, 7, 5, Color("#b98a5a"), 0.05, 2)
		m.em(fundo + Vector3(0, -0.090, -0.014), Vector3(20, 0, 0), Vector3(1.0, 0.85, 1.35)).bola(0.032, 7, 5, Color("#d8b48a"), 0.05, 3)
		for k in 3: m.em(fundo + Vector3((k - 1) * 0.016, -0.104, -0.050), Vector3(100, 0, 0)).cilindro(0.006, 0.001, 0.020, 4, Color("#3a2618"))
	elif vamp:
		m.em(fundo + Vector3(0, 0.0, 0), Vector3(90, 0, 0)).cilindro(0.040, 0.034, 0.016, 10, Color("#3a3440"))
		m.em(fundo + Vector3(0, 0.0, -0.010), Vector3.ZERO, Vector3(1, 1.1, 0.7)).bola(0.026, 8, 6, Color("#e0102c"))
		for s: float in [-1.0, 1.0]: m.em(fundo + Vector3(0.026 * s, -0.020, -0.004), Vector3(180, 0, 8 * s)).cilindro(0.011, 0.001, 0.070, 5, Color("#f7ead6"))
	else: m.em(fundo + Vector3(0, -0.012, -0.004), Vector3(0, 0, 45)).caixa(Vector3(0.040, 0.040, 0.020), Color(it.cor).lightened(0.15))
	m.em(Vector3.ZERO)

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
