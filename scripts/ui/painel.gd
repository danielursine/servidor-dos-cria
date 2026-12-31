class_name Painel
extends Control
## Base de toda tela de menu: papel com título, lista à esquerda e detalhe à direita.
## Navegável por controle (foco), toque e mouse. Filhas implementam atualizar().

signal fechou

var titulo := ""
var pode_fechar := true
var largura := 1080.0
var esq: VBoxContainer
var dir: VBoxContainer
var topo: HBoxContainer
var rolagem: ScrollContainer
var _tit: Label
var _ouro: Label
var _moeda: TextureRect
var _foco := 0
var _botoes: Array[Button] = []

func _ready() -> void:
	theme = Tema.pegar()
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	process_mode = PROCESS_MODE_ALWAYS
	var fundo := ColorRect.new()
	fundo.color = Color(0.03, 0.03, 0.06, 0.66)
	fundo.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(fundo)
	var centro := MarginContainer.new()
	centro.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	for m: String in ["left", "right"]: centro.add_theme_constant_override("margin_" + m, 70)
	for m: String in ["top", "bottom"]: centro.add_theme_constant_override("margin_" + m, 18)
	add_child(centro)
	var pc := PanelContainer.new()
	pc.size_flags_horizontal = SIZE_SHRINK_CENTER
	pc.custom_minimum_size.x = largura
	centro.add_child(pc)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	pc.add_child(v)
	topo = HBoxContainer.new()
	topo.add_theme_constant_override("separation", 12)
	v.add_child(topo)
	v.add_child(Fio.new())
	_tit = Tema.rotulo(titulo, 40, Color("#ffe2a0"), Tema.titulo())
	_tit.size_flags_horizontal = SIZE_EXPAND_FILL
	topo.add_child(_tit)
	_moeda = TextureRect.new()
	_moeda.texture = Arte.tex("i_moeda")
	_moeda.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_moeda.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_moeda.custom_minimum_size = Vector2(34, 34)
	topo.add_child(_moeda)
	_ouro = Tema.rotulo("", 30, Color("#ffd98a"), Tema.negrito())
	topo.add_child(_ouro)
	if pode_fechar:
		var x := Button.new()
		x.text = "Voltar"
		x.icon = Arte.tex("i_sair")
		x.focus_mode = FOCUS_NONE
		x.pressed.connect(fechar)
		topo.add_child(x)
	var h := HBoxContainer.new()
	h.size_flags_vertical = SIZE_EXPAND_FILL
	h.add_theme_constant_override("separation", 26)
	v.add_child(h)
	rolagem = ScrollContainer.new()
	rolagem.size_flags_horizontal = SIZE_EXPAND_FILL
	rolagem.size_flags_stretch_ratio = 1.05
	rolagem.follow_focus = true
	rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	h.add_child(rolagem)
	esq = VBoxContainer.new()
	esq.size_flags_horizontal = SIZE_EXPAND_FILL
	esq.custom_minimum_size.x = 0
	esq.add_theme_constant_override("separation", 7)
	rolagem.add_child(esq)
	var rd := ScrollContainer.new()
	rd.size_flags_horizontal = SIZE_EXPAND_FILL
	rd.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rd.follow_focus = true
	h.add_child(rd)
	dir = VBoxContainer.new()
	dir.size_flags_horizontal = SIZE_EXPAND_FILL
	dir.add_theme_constant_override("separation", 9)
	rd.add_child(dir)
	refazer()

func atualizar() -> void: pass

## Aba escolhida vira pergaminho com letra de nanquim; as outras ficam na noite.
static func acender(b: Button, sim: bool) -> void:
	var cx := Arte.caixa("placa_sel" if sim else "placa", 20, 6)
	for e: String in ["normal", "hover"]: b.add_theme_stylebox_override(e, cx)
	for e: String in ["font_color", "font_hover_color"]: b.add_theme_color_override(e, Tema.NANQUIM if sim else Arte.CREME)


func refazer() -> void:
	# Lembra onde estava o foco, para o polegar não se perder ao comprar várias vezes.
	for i in _botoes.size():
		if is_instance_valid(_botoes[i]) and _botoes[i].has_focus(): _foco = i
	for c: Container in [esq, dir]:
		for f in c.get_children():
			c.remove_child(f)
			f.queue_free()
	_botoes.clear()
	_ouro.text = str(int(Jogo.d.ouro)) if Jogo.slot >= 0 else ""
	_moeda.visible = Jogo.slot >= 0
	atualizar()
	_tit.text = titulo
	_focar.call_deferred()

func _focar() -> void:
	if _botoes.is_empty() or not is_inside_tree(): return
	var i := clampi(_foco, 0, _botoes.size() - 1)
	while i < _botoes.size() and _botoes[i].disabled: i += 1
	if i >= _botoes.size(): i = 0
	if not _botoes[i].disabled: _botoes[i].grab_focus()

func botao(pai: Container, texto: String, f: Callable, ativo := true, ao_focar := Callable(), icone := "") -> Button:
	var b := Button.new()
	b.text = texto
	if icone != "": b.icon = Arte.tex("i_" + icone)
	b.custom_minimum_size.y = 52
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	b.size_flags_horizontal = SIZE_EXPAND_FILL
	b.disabled = not ativo
	b.mouse_filter = MOUSE_FILTER_PASS
	b.pressed.connect(func() -> void:
		Som.tocar("menu")
		_foco = _botoes.find(b)
		f.call())
	b.focus_entered.connect(func() -> void: if _botoes.find(b) != _foco: _foco = _botoes.find(b); Som.tocar("menu", 1.25, 0.35))
	if ao_focar.is_valid(): b.focus_entered.connect(ao_focar)
	pai.add_child(b)
	_botoes.append(b)
	return b

func texto(pai: Container, t: String, tam := 23, cor := Tema.TINTA) -> Label:
	var l := Tema.rotulo(t, tam, cor)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = SIZE_EXPAND_FILL
	pai.add_child(l)
	return l

func cabeca(pai: Container, t: String) -> Label:
	var l := Tema.rotulo(t, 31, Tema.BRASA, Tema.titulo())
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = SIZE_EXPAND_FILL
	pai.add_child(l)
	return l

static func icone_material(id: String) -> String:
	if id.begins_with("madeira"): return "arvore"
	if id.begins_with("minerio") or id in ["cobre", "cristal"]: return "minerio"
	if id.begins_with("erva") or id.begins_with("flor") or id.begins_with("cogumelo") or id in ["fibra", "cacto_acafrao"]: return "colher"
	return "material"

func limpar_dir() -> void:
	for f in dir.get_children():
		if f is Button: _botoes.erase(f)
		dir.remove_child(f)
		f.queue_free()

func ficha_item(it: Dictionary) -> void:
	limpar_dir()
	cabeca(dir, it.nome)
	var q := Dados.qualidade(int(it.qualidade))
	texto(dir, "%s  %s, Nv. %d" % [Raridade.letra(int(it.qualidade)), q.nome, ArmaViva.nivel(it) if ArmaViva.eh_arma(it) else Raridade.nivel(it)], 25, Color(q.cor).lightened(0.2)).add_theme_font_override("font", Tema.negrito())
	var foto := FotoItem.new()
	foto.item = it
	var mold := PanelContainer.new()
	var cx := Arte.caixa("cova", 20, 8)
	mold.add_theme_stylebox_override("panel", cx)
	mold.add_child(foto)
	dir.add_child(mold)
	texto(dir, FabricaItem.descrever(it).substr(str(q.nome).length() + 1), 22)      # a primeira linha já está no alto
	var ps := PackedStringArray()
	for d: Dictionary in Dados.tipos[it.tipo].partes:
		if it.partes.has(d.id):
			var p: Dictionary = it.partes[d.id]
			ps.append("%s: %s, %s" % [d.nome, Dados.material(p.props.principal).curto, str(Dados.qualidade(p.qualidade).nome).to_lower()])
	texto(dir, "\n".join(ps), 20, Color(Tema.TINTA, 0.7))

func ficha_material(id: String) -> void:
	limpar_dir()
	var m := Dados.material(id)
	cabeca(dir, m.nome)
	texto(dir, Materiais.sentir(m))
	texto(dir, "Você tem %d." % Jogo.qtd(id), 20, Color(Tema.TINTA, 0.7))
	if m.has("comer") and is_instance_valid(Jogo.jogador):
		if Caderno.conhece("alquimia", id): texto(dir, "Você já sabe o que ele faz. Cabeça leve, perna mole, e às vezes estômago virado.", 20)
		else: texto(dir, "Brilha demais para ser comida. Ninguém da vila come isso.", 20)
		botao(dir, "Comer mesmo assim", func() -> void:
			fechar()
			Jogo.jogador.comer(id))

func fechar() -> void:
	if not pode_fechar: return
	Som.tocar("voltar")
	fechou.emit()
	queue_free()

func _unhandled_input(e: InputEvent) -> void:
	if not is_visible_in_tree() or get_parent().get_child(-1) != self: return
	if Acoes.fecha(e):
		get_viewport().set_input_as_handled()
		fechar()

## Fio de latão com losango no meio, debaixo do título.
class Fio extends Control:
	func _init() -> void: custom_minimum_size.y = 12; mouse_filter = MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var y := size.y * 0.5; var c := Vector2(size.x * 0.5, y)
		for q: Array in [[3.0, Color("#4a3218")], [1.4, Color("#d8b068")]]: draw_line(Vector2(0, y), Vector2(size.x, y), q[1], q[0])
		for q: Array in [[8.0, Color("#4a3218")], [6.0, Color("#d8b068")], [3.0, Color("#2a2030")]]:
			for x: float in [0.0, size.x * 0.5, size.x]: draw_colored_polygon([Vector2(x, y - q[0]), Vector2(x + q[0], y), Vector2(x, y + q[0]), Vector2(x - q[0], y)], q[1])
