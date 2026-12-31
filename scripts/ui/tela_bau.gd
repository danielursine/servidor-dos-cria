class_name TelaBau
extends Painel
## Baú: bolsa de um lado, baú do outro. Toque escolhe, o segundo toque manda para o outro lado.
## Em cima os baús da casa; embaixo filtro, busca, ordem e a ficha com guardar ou retirar 1, metade ou tudo.

const PIADAS := ["Cheira a meia e a futuro.", "Tem uma aranha aqui. Ela paga aluguel.", "O fundo parece mais fundo do que o chão.", "Alguém escreveu na tampa: NÃO É JACARÉ.", "A dobradiça geme em lá menor.", "Lá no canto, um botão que não é de ninguém."]
var qual := 0
var ao_fechar := Callable()
var _g := ""
var _busca := ""
var _ordem := 0
var _sel := {}
var _do_bau := false
var _abas: HBoxContainer
var _filtros: HBoxContainer
var _grades: Array[GridContainer] = []
var _contas: Array[Label] = []
var _cx: HBoxContainer
var _ordem_b: Button
var _toque_em := 0
var _aviso := ""
var _mudou := false

func _init() -> void: titulo = "Baú"

var _folha_toda: Control
## O celular virou de lado: o furo da câmera mudou de beirada.
func recuar() -> void:
	var b := Arte.seguro(self)
	_folha_toda.offset_left = 24 + b.x; _folha_toda.offset_right = -24 - b.z

func _ready() -> void:
	theme = Tema.pegar()
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	process_mode = PROCESS_MODE_ALWAYS
	_aviso = PIADAS[Jogo.rng.randi() % PIADAS.size()]
	var fundo := ColorRect.new()
	fundo.color = Color(0.045, 0.045, 0.075, 0.90)
	fundo.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(fundo)
	var v := VBoxContainer.new()
	_folha_toda = v
	v.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	v.offset_top = 12; v.offset_bottom = -12
	recuar()
	v.add_theme_constant_override("separation", 7)
	add_child(v)
	topo = HBoxContainer.new()
	topo.add_theme_constant_override("separation", 10)
	v.add_child(topo)
	_tit = Tema.rotulo(titulo, 38, Color("#ffe2a0"), Tema.titulo())
	topo.add_child(_tit)
	_abas = HBoxContainer.new()
	_abas.size_flags_horizontal = SIZE_EXPAND_FILL
	_abas.alignment = BoxContainer.ALIGNMENT_CENTER
	_abas.add_theme_constant_override("separation", 6)
	topo.add_child(_abas)
	var n := ForjaCasa.n_baus()
	if n > 1: for i in n: _bt(_abas, "Baú %d" % (i + 1), "material", _trocar.bind(i))
	_bt(topo, "Voltar", "sair", fechar)
	_filtros = HBoxContainer.new()
	_filtros.add_theme_constant_override("separation", 6)
	v.add_child(_filtros)
	for g: Array in Bau.GRUPOS: _bt(_filtros, g[1], g[2], func() -> void: _g = g[0]; _soltar(); refazer())
	var ed := LineEdit.new()
	ed.placeholder_text = "Procurar"
	ed.add_theme_color_override("font_placeholder_color", Color(Tema.NANQUIM, 0.6))
	ed.add_theme_font_size_override("font_size", 22)
	ed.size_flags_horizontal = SIZE_EXPAND_FILL
	ed.custom_minimum_size = Vector2(150, 48)
	ed.clear_button_enabled = true
	for e: String in ["normal", "focus"]:
		var cx := Arte.caixa("placa_sel", 20, 6)
		cx.content_margin_left = 24; cx.content_margin_right = 20
		ed.add_theme_stylebox_override(e, cx)
	ed.text_changed.connect(func(t: String) -> void: _busca = t; _soltar(); refazer())
	ed.text_submitted.connect(func(_t: String) -> void: ed.release_focus())
	_filtros.add_child(ed)
	_ordem_b = _bt(_filtros, "", "trocar", func() -> void: _ordem = (_ordem + 1) % Bau.ORDENS.size(); refazer())
	_ordem_b.custom_minimum_size.x = 200
	var h := HBoxContainer.new()
	h.size_flags_vertical = SIZE_EXPAND_FILL
	h.add_theme_constant_override("separation", 10)
	v.add_child(h)
	for k in 2:
		var pc := PanelContainer.new()
		pc.add_theme_stylebox_override("panel", Arte.caixa("painel", 40, 26))
		pc.size_flags_horizontal = SIZE_EXPAND_FILL
		h.add_child(pc)
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 5)
		pc.add_child(vb)
		var cab := HBoxContainer.new()
		cab.custom_minimum_size.y = 44
		vb.add_child(cab)
		var c := Tema.rotulo("", 25, Color(Arte.CREME, 0.9), Tema.negrito())
		c.size_flags_horizontal = SIZE_EXPAND_FILL
		cab.add_child(c)
		_contas.append(c)
		if k == 0: _bt(cab, "Guardar materiais", "material", _tudo_que_e_material, 44)
		var ro := ScrollContainer.new()
		ro.size_flags_vertical = SIZE_EXPAND_FILL
		ro.follow_focus = true
		ro.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		vb.add_child(ro)
		var g := GridContainer.new()
		g.columns = 6
		for q: String in ["h_separation", "v_separation"]: g.add_theme_constant_override(q, 4)
		g.size_flags_horizontal = SIZE_EXPAND | SIZE_SHRINK_CENTER
		ro.add_child(g)
		_grades.append(g)
	var ca := PanelContainer.new()
	ca.add_theme_stylebox_override("panel", Arte.caixa("painel", 40, 24))
	ca.custom_minimum_size.y = 146
	v.add_child(ca)
	_cx = HBoxContainer.new()
	_cx.add_theme_constant_override("separation", 14)
	ca.add_child(_cx)
	refazer()

func _bt(p: Container, t: String, ic: String, f: Callable, alt := 48) -> Button:
	var b := Button.new()
	b.text = t
	b.icon = Arte.tex("i_" + ic)
	b.focus_mode = FOCUS_NONE
	b.custom_minimum_size.y = alt
	b.add_theme_constant_override("icon_max_width", 26)
	b.add_theme_font_size_override("font_size", 21)
	if t != "": b.custom_minimum_size.x = Tema.negrito().get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x + 84
	b.pressed.connect(func() -> void: Som.tocar("menu"); f.call())
	p.add_child(b)
	return b

func _soltar() -> void: _sel = {}; _toque_em = 0

func _trocar(i: int) -> void:
	qual = clampi(i, 0, ForjaCasa.n_baus() - 1)
	_foco = 0
	_soltar()
	refazer()

func refazer() -> void:
	for i in _botoes.size():
		if is_instance_valid(_botoes[i]) and _botoes[i].has_focus(): _foco = i
	_botoes.clear()
	for i in _abas.get_child_count(): Painel.acender(_abas.get_child(i), i == qual)
	for i in Bau.GRUPOS.size(): Painel.acender(_filtros.get_child(i), Bau.GRUPOS[i][0] == _g)
	_ordem_b.text = "Por " + str(Bau.ORDENS[_ordem]).to_lower()
	for k in 2:
		var g := _grades[k]
		for f in g.get_children():
			g.remove_child(f)
			f.queue_free()
		var l := Bau.fichas(qual if k == 1 else -1, _g, _busca, _ordem)
		for d: Dictionary in l: _casa(g, d, k == 1)
		var livres := (Bau.CASAS - Bau.usadas(qual) if _g == "" and _busca == "" else 0) if k == 1 else 0
		var alvo := maxi(18, l.size() + livres)
		for i in alvo - l.size() + (6 - alvo % 6) % 6:
			var c := CasaItem.new()
			c.lado = 88.0
			c.disabled = true
			c.focus_mode = FOCUS_NONE
			c.mouse_filter = MOUSE_FILTER_PASS
			g.add_child(c)
		_contas[k].text = "Na bolsa   %d" % l.size() if k == 0 else "No baú   %d de %d casas" % [Bau.usadas(qual), Bau.CASAS]
	_mostrar(_sel, _do_bau)
	if not _digitando(): _focar.call_deferred()

func _digitando() -> bool: return is_inside_tree() and get_viewport().gui_get_focus_owner() is LineEdit

func _casa(g: GridContainer, d: Dictionary, no_bau: bool) -> void:
	var c := CasaItem.new()
	c.ficha = d
	c.lado = 88.0
	c.mouse_filter = MOUSE_FILTER_PASS
	c.focus_entered.connect(_mostrar.bind(d, no_bau))
	c.pressed.connect(func() -> void:
		if Acoes.dispositivo == "toque" and _toque_em != _marca(d, no_bau):
			_toque_em = _marca(d, no_bau)
			Som.tocar("menu")
			return
		_foco = _botoes.find(c)
		_mostrar(d, no_bau)
		_mandar(int(d.get("qtd", 1))))
	g.add_child(c)
	_botoes.append(c)

func _marca(d: Dictionary, b: bool) -> int: return hash([d.nome, d.get("item", {}).get("uid", 0), b])

func _mostrar(d: Dictionary, no_bau: bool) -> void:
	_sel = d
	_do_bau = no_bau
	for f in _cx.get_children():
		_cx.remove_child(f)
		f.queue_free()
	if d.is_empty():
		var l := Tema.rotulo(_aviso, 24, Color(Tema.TINTA, 0.75))
		l.size_flags_vertical = SIZE_SHRINK_CENTER
		_cx.add_child(l)
		return
	var foto := CasaItem.new()
	foto.ficha = d.merged({"qtd": 1}, true)
	foto.lado = 112
	foto.focus_mode = FOCUS_NONE
	foto.mouse_filter = MOUSE_FILTER_IGNORE
	_cx.add_child(foto)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 0)
	_cx.add_child(v)
	_linha(v, d.nome, 27, Color("#ffe2a0"), 1).add_theme_font_override("font", Tema.titulo())
	var sub := ""
	if d.has("item"):
		var es: Array = d.item.efeitos.map(func(e: Dictionary) -> String: return str(e.texto))
		_linha(v, "%s %s, Nv. %d%s" % [d.letra, Dados.qualidade(int(d.item.qualidade)).nome, d.nivel, "  (em uso)" if d.uso else ""], 21, Color(d.cor).lightened(0.3), 1)
		sub = " ".join(es) if not es.is_empty() else "Sem efeito especial."
	elif d.has("mat"): sub = Materiais.sentir(Dados.material(d.mat))
	elif d.has("chave"): sub = "Frasco bem fechado. Por enquanto."
	else: sub = "Parte solta, à espera de montagem."
	if _aviso != "" and not _aviso in PIADAS: _linha(v, _aviso, 21, Color("#ffb08a"), 2)
	else: _linha(v, sub, 21, Color(Tema.TINTA, 0.9), 2)
	var q := int(d.get("qtd", 1))
	var verbo := "Retirar" if no_bau else "Guardar"
	var op: Array = [[verbo, q]] if q <= 1 else [["1", 1], ["Metade (%d)" % (q / 2), q / 2], [verbo + " tudo (%d)" % q, q]] if q > 2 else [["1", 1], [verbo + " tudo (2)", 2]]
	for o: Array in op:
		var b := _bt(_cx, o[0], "forjar" if o == op[-1] else "trocar", _mandar.bind(o[1]), 58)
		b.size_flags_vertical = SIZE_SHRINK_CENTER
		Painel.acender(b, o == op[-1])

func _linha(p: Container, t: String, tam: int, cor: Color, linhas: int) -> Label:
	var l := Tema.rotulo(t, tam, cor)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.max_lines_visible = linhas
	l.add_theme_constant_override("line_spacing", -3)
	p.add_child(l)
	return l

func _mandar(n: int) -> void:
	if _sel.is_empty(): return
	var erro := Bau.retirar(qual, _sel, n) if _do_bau else Bau.guardar(qual, _sel, n)
	_toque_em = 0
	if erro != "":
		Som.tocar("nao")
		_aviso = erro
		_mostrar(_sel, _do_bau)
		_aviso = ""
		return
	_aviso = ""
	_mudou = true
	Som.tocar("menu", 0.75 if not _do_bau else 1.25)
	# Se sobrou da mesma pilha, ela continua escolhida.
	var resta := int(_sel.get("qtd", 1)) - n
	if resta > 0 and (_sel.has("mat") or _sel.has("chave")): _sel = _sel.merged({"qtd": resta}, true)
	else: _sel = {}
	refazer()

func _tudo_que_e_material() -> void:
	var n := Bau.guardar_materiais(qual)
	_soltar()
	_aviso = "%d coisas para dentro. A bolsa suspirou." % n if n > 0 else "Nenhum material na bolsa, ou nenhuma casa livre."
	_mudou = _mudou or n > 0
	refazer()

func fechar() -> void:
	if _mudou: Jogo.salvar()
	if ao_fechar.is_valid(): ao_fechar.call()
	super()

func _unhandled_input(e: InputEvent) -> void:
	if Acoes.pagina(e) != 0:
		if ForjaCasa.n_baus() > 1: _trocar(posmod(qual + Acoes.pagina(e), ForjaCasa.n_baus()))
		get_viewport().set_input_as_handled()
	else: super(e)
