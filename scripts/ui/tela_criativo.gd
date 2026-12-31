class_name TelaCriativo
extends TelaInventario
## Catálogo do modo criativo, na mesma moldura da bolsa: pegar, vestir, montar combinação, criar bicho e mexer no mundo.

const QUALIDADES := ["Tosca", "Comum", "Boa", "Obra-prima", "Lendária"]
var _tipo := "nome"
var _m := {"tipo": "espada", "mats": {}, "q": 5, "feitio": "", "defeito": "", "maldito": false}
var _campo := "tipo"

func _init() -> void:
	titulo = "Criativo"
	nomes = ["Peças", "Montar", "Materiais", "Frascos", "Criaturas", "Mundo"]
	figuras = ["espada", "forjar", "material", "pocao", "travar", "opcoes"]

func atualizar() -> void:
	for i in _abas.get_child_count(): Painel.acender(_abas.get_child(i), i == aba)
	_pagina.visible = aba == 5 or _detalhe
	_palco.visible = not _pagina.visible
	_cartao.visible = aba != 5
	_ordem_b.visible = false
	_conta.text = nomes[aba]
	match aba:
		0: _todas()
		1: _montar()
		2:
			_nova_grade()
			for id: String in Dados.materiais: _casa(Arte.ficha_material(id), _pegar_material.bind(id, 10))
			_conta.text = "Materiais   %d" % Dados.materiais.size()
		3:
			_nova_grade()
			for id: String in Dados.alquimia.resultados:
				if id != "lodo": _casa(Arte.ficha_frasco("%s:%d" % [id, 3]), _pegar_frasco.bind("%s:%d" % [id, 3]))
		4: _criaturas()
		5: _mundo()
	if aba != 5 and _sel.is_empty(): _mostrar({})

func _filtros(l: Array, qual: String, f: Callable) -> void:
	var h := HFlowContainer.new()
	h.add_theme_constant_override("h_separation", 5)
	h.add_theme_constant_override("v_separation", 5)
	esq.add_child(h)
	for q: Array in l:
		var b := Button.new()
		b.text = q[1]
		b.custom_minimum_size.y = 46
		b.add_theme_font_size_override("font_size", 21)
		Painel.acender(b, q[0] == qual)
		b.pressed.connect(func() -> void: Som.tocar("menu"); _sel = {}; f.call(q[0]); refazer())
		h.add_child(b)
		_botoes.append(b)

# ---------------------------------------------------------------- peças prontas
func _todas() -> void:
	var l: Array = [["nome", "De nome"], ["conjunto", "Conjuntos"]]
	for t: String in Dados.tipos: l.append([t, Dados.tipos[t].nome])
	_filtros(l, _tipo, func(t: String) -> void: _tipo = t)
	if _tipo == "conjunto":
		for q: Array in CONJUNTOS: botao(esq, q[0], _vestir_conjunto.bind(q), true, Callable(), "elmo")
		botao(esq, "Tirar tudo", func() -> void:
			for c: String in ["cabeca", "peito", "pes", "escudo"]: Jogo.d.equipado[c] = -1
			Jogo.equipamento_mudou.emit(); refazer())
		texto(esq, "Cabeça, tronco com braçadeira, e pés com canela. Cada par conta como uma peça.", 20, Color(Tema.TINTA, 0.8))
		return
	_nova_grade()
	if _tipo == "nome":
		for id: String in Lendas.TODAS: _peca(Criativo.lenda(id))
		for id: String in Dados.forja.inicial:
			var it := FabricaItem.inicial(id, Dados.forja.inicial[id])
			it.uid = -1
			_peca(it)
	else:
		var i := 0
		for m: String in Criativo.materias():
			_peca(Criativo.simples(_tipo, m, 5 - i % 5))      # raridades misturadas: dá para ver todas as bordas
			i += 1
	_conta.text = "Peças   %d" % _grade.get_child_count()

func _peca(it: Dictionary) -> void: _casa(Arte.ficha(it), _vestir_peca.bind(it))

func _pegar_peca(it: Dictionary) -> void:
	Criativo.pegar(it)
	Som.tocar("pegar")
	_dizer("Na bolsa: %s" % it.nome)

func _vestir_peca(it: Dictionary) -> void:
	var n := Criativo.pegar(it)
	Jogo.equipar(n)
	Som.tocar("menu", 1.2)
	_dizer("Equipado: %s" % it.nome)

const CONJUNTOS := [
	["Conjunto de ferro", [["elmo", {"casco": "minerio_ferro", "correias": "couro_javali"}], ["peitoral", {"placas": "minerio_ferro", "correias": "couro_javali"}], ["botas", {"cano": "couro_javali", "reforco": "minerio_ferro", "correias": "couro_javali"}], ["escudo", {"placa": "minerio_ferro", "correia": "couro_javali"}]]],
	["Conjunto de couro, com botas", [["elmo", {"casco": "couro_javali", "correias": "fibra"}], ["peitoral", {"placas": "couro_javali", "correias": "fibra"}], ["botas", {"cano": "couro_javali", "correias": "fibra"}]]],
	["Couro com sandália de pena", [["peitoral", {"placas": "couro_javali", "correias": "fibra"}], ["sandalias", {"sola": "pena_dodo", "tiras": "fibra", "asas": "pena_dodo"}]]]]
func _vestir_conjunto(q: Array) -> void:
	for x: Array in q[1]: Jogo.equipar(Criativo.pegar(Criativo.monta(x[0], x[1], 4)))
	Som.tocar("menu", 1.2)
	refazer()
	_dizer("Vestido: %s" % q[0])

func _dizer(t: String) -> void: _conta.text = t

# ---------------------------------------------------------------- montar qualquer combinação
func _montar() -> void:
	var t: Dictionary = Dados.tipos[_m.tipo]
	for pa: Dictionary in t.partes:
		if not _m.mats.has(pa.id): _m.mats[pa.id] = "minerio_mercurio" if pa.classe == "principal" else Criativo.RESTO[pa.classe]
	for k: String in _m.mats.keys():
		if not t.partes.any(func(pa: Dictionary) -> bool: return pa.id == k): _m.mats.erase(k)
	var l: Array = [["tipo", t.nome]]
	for pa: Dictionary in t.partes: l.append([pa.id, "%s: %s" % [pa.nome, Dados.material(_m.mats[pa.id]).curto if _m.mats[pa.id] != "" else "sem"]])
	l.append(["q", QUALIDADES[int(_m.q) - 1]])
	if t.grupo == "lamina": l.append(["feitio", "Feitio: " + (Dados.forja.feitios[_m.feitio].nome if _m.feitio != "" else "reto")])
	l.append(["defeito", "Defeito: " + (str(Dados.forja.defeitos[_m.defeito].nome[0]).to_lower() if _m.defeito != "" else "nenhum")])
	_filtros(l, _campo, func(c: String) -> void: _campo = c)
	var mats := {}
	for k: String in _m.mats:
		if _m.mats[k] != "": mats[k] = _m.mats[k]
	var it := Criativo.monta(_m.tipo, mats, int(_m.q), _m)
	_conta.text = it.nome
	match _campo:
		"tipo": _opcoes(Dados.tipos.keys().map(func(x: String) -> Array: return [x, Dados.tipos[x].nome]), "tipo")
		"q": _opcoes(range(1, 6).map(func(x: int) -> Array: return [x, "%s  %s" % [Raridade.letra(x), QUALIDADES[x - 1]]]), "q")
		"feitio": _opcoes([["", "Reto"]] + Dados.forja.feitios.keys().filter(func(x: String) -> bool: return not x.begins_with("arco")).map(func(x: String) -> Array: return [x, Dados.forja.feitios[x].nome]), "feitio")
		"defeito":
			_opcoes([["", "Nenhum"]] + Dados.forja.defeitos.keys().map(func(x: String) -> Array: return [x, Dados.forja.defeitos[x].nome[0]]), "defeito")
			botao(esq, "Amaldiçoado: " + ("sim" if _m.maldito else "não"), func() -> void: _m.maldito = not _m.maldito; refazer())
		_:
			_nova_grade()
			for m: String in Criativo.materias():
				var d := Arte.ficha_material(m)
				d.uso = _m.mats.get(_campo) == m
				d.qtd = 1
				_casa(d, func() -> void: _m.mats[_campo] = m; refazer())
			if t.partes[0].id != _campo: botao(esq, "Deixar sem esta parte", func() -> void: _m.mats[_campo] = ""; refazer())
	_mostrar.call_deferred(Arte.ficha(it))

func _opcoes(l: Array, chave: String) -> void:
	var g := GridContainer.new()
	g.columns = 2
	esq.add_child(g)
	for q: Array in l:
		var b := botao(g, q[1], func() -> void: _m[chave] = q[0]; refazer())
		Painel.acender(b, _m[chave] == q[0])

# ---------------------------------------------------------------- bicho, chefe e gente
func _criaturas() -> void:
	_nova_grade()
	for id: String in Criativo.bichos():
		var d: Dictionary = Dados.mobs[id]
		_casa({"bicho": id, "nome": d.nome, "icone": "travar", "cor": Color("#d8483a") if d.get("boss", false) else Color("#8a642f"), "chefe": d.get("boss", false)}, _criar.bind(id, 1))
	for id: String in Dados.npcs.moradores:
		_casa({"gente": id, "nome": Dados.npcs.moradores[id].nome, "icone": "casa", "cor": Color("#48b98c")}, _gente.bind(id))

func _criar(id: String, n: int) -> void:
	var f := Criativo.criar_bicho(id, n)
	Som.tocar("magia")
	_dizer("%d × %s na sua frente." % [f, Dados.mobs[id].nome])

func _gente(id: String) -> void:
	Criativo.criar_gente(id)
	Som.tocar("magia")
	_dizer("%s chegou." % Dados.npcs.moradores[id].nome)

# ---------------------------------------------------------------- mundo
func _mundo() -> void:
	var c: Dictionary = Jogo.d.criativo
	cabeca(esq, "Você")
	for q: Array in [["vida", "Vida infinita"], ["dano", "Dano infinito"]]:
		botao(esq, "%s: %s" % [q[1], "sim" if c[q[0]] else "não"], func() -> void: c[q[0]] = not c[q[0]]; refazer())
	botao(esq, "Limpar o que foi criado  (%d)" % Jogo.get_tree().get_nodes_in_group(Criativo.GRUPO).size(), func() -> void: Criativo.limpar(); refazer.call_deferred())
	botao(esq, "Mil moedas", func() -> void: Jogo.ganhar_ouro(1000); refazer())
	cabeca(esq, "Bioma")
	for m: String in Dados.mundos:
		if Dados.mundos[m].implementado: botao(esq, "%s  (%s)" % [Dados.mundos[m].nome, Dados.mundos[m].planeta], func() -> void: fechar(); Jogo.principal.trocar_mundo(m), m != Jogo.d.mundo)
	cabeca(dir, "Hora e clima")
	var h := HBoxContainer.new()
	dir.add_child(h)
	var s := HSlider.new()
	s.min_value = 0.0; s.max_value = 23.9; s.step = 0.1; s.value = float(Jogo.d.hora)
	s.size_flags_horizontal = SIZE_EXPAND_FILL
	s.custom_minimum_size.y = 44
	h.add_child(s)
	var l := Tema.rotulo(RelogioDeBolso.hora_escrita(s.value), 28, Color("#ffd98a"), Tema.negrito())
	l.custom_minimum_size.x = 84
	h.add_child(l)
	s.value_changed.connect(func(v: float) -> void: Jogo.d.hora = v; l.text = RelogioDeBolso.hora_escrita(v))
	botao(dir, "Relógio parado: " + ("sim" if c.parado else "não"), func() -> void: c.parado = not c.parado; refazer())
	var g := GridContainer.new()
	g.columns = 3
	dir.add_child(g)
	for i in range(-1, Jogo.CLIMAS.size()): Painel.acender(botao(g, "Natural" if i < 0 else Jogo.CLIMAS[i][1], func() -> void: c.clima = i; refazer()), int(c.clima) == i)
	cabeca(dir, "Ir para")
	var g2 := GridContainer.new()
	g2.columns = 2
	dir.add_child(g2)
	for q: Array in Criativo.lugares():
		botao(g2, q[0], func() -> void:
			Jogo.jogador.global_position = Jogo.mundo.no_chao(q[1], 0.3)
			fechar())

# ---------------------------------------------------------------- ficha
func _pegar_material(id: String, n: int) -> void:
	Jogo.dar(id, n, true)
	Som.tocar("pegar")
	_dizer("+%d %s  (tem %d)" % [n, Dados.material(id).nome, Jogo.qtd(id)])

func _pegar_frasco(k: String) -> void:
	var par := Alquimia.partir(k)
	Jogo.dar_consumivel(par[0], par[1], 5)
	Jogo.d.na_mao = k
	Som.tocar("pegar")
	_dizer("Na bolsa e à mão: %s" % Alquimia.nome(par[0], par[1]))

func _corpo(v: Container, d: Dictionary) -> void:
	_palco.segurar({})
	if d.has("bicho"):
		var b: Dictionary = Dados.mobs[d.bicho]
		_linha(v, "%s  •  %s" % ["Chefe" if d.chefe else "Bicho", {"calmo": "só briga se apanhar", "bobo": "assustado", "medroso": "foge", "territorial": "predador", "noturno": "faminto de noite"}.get(str(b.get("comportamento", "")), "ataca")], 23, Color(d.cor).lightened(0.35), Tema.negrito())
		if b.has("vida"): _linha(v, "Vida %d, dano %d no nível deste mundo. Deixa: %s." % [int(Nivel.vestir(b, Nivel.em(Jogo.mundo.id, 0.0)).vida), int(Nivel.vestir(b, Nivel.em(Jogo.mundo.id, 0.0)).dano), ", ".join(b.queda.map(func(q: Array) -> String: return Dados.material(q[0]).nome))], 22)
	elif d.has("gente"):
		var n: Dictionary = Dados.npcs.moradores[d.gente]
		_linha(v, "%s, de %s" % [str(n.papel).capitalize(), Dados.mundos[n.mundo].nome], 23, Color(d.cor).lightened(0.35), Tema.negrito())
		_linha(v, str(n.falas[0]), 22, Tema.TINTA, null, 3)

func _botoes_ficha(bs: Container, d: Dictionary) -> void:
	if d.has("item"):
		_acao(bs, "Equipar", "forjar", true, _vestir_peca.bind(d.item))
		_acao(bs, "Pegar", "itens", false, _pegar_peca.bind(d.item))
	elif d.has("mat"):
		if aba == 2:
			_acao(bs, "Pegar 10", "itens", true, _pegar_material.bind(d.mat, 10))
			_acao(bs, "Pegar 99", "itens", false, _pegar_material.bind(d.mat, 99))
	elif d.has("chave"): _acao(bs, "Pegar 5", "itens", true, _pegar_frasco.bind(d.chave))
	elif d.has("bicho"):
		_acao(bs, "Criar 1", "travar", true, _criar.bind(d.bicho, 1))
		if not d.chefe: _acao(bs, "Criar 4", "travar", false, _criar.bind(d.bicho, 4))
	elif d.has("gente"): _acao(bs, "Chamar", "casa", true, _gente.bind(d.gente))
