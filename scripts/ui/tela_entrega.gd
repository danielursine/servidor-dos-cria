class_name TelaEntrega
extends Control
## A peça do contratado chega como carta: vira na mesa e mostra raridade, qualidade e defeito.

signal fechou

var entrega := {}
var _carta: PanelContainer

func _ready() -> void:
	theme = Tema.pegar()
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	process_mode = PROCESS_MODE_ALWAYS
	var fundo := ColorRect.new()
	fundo.color = Color(0.05, 0.03, 0.04, 0.72)
	fundo.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(fundo)
	var it: Dictionary = entrega.item
	var q := Dados.qualidade(int(it.qualidade))
	var cor := Color(q.cor)
	_carta = PanelContainer.new()
	_carta.custom_minimum_size = Vector2(430, 0)
	_carta.set_anchors_and_offsets_preset(PRESET_CENTER)
	_carta.grow_horizontal = GROW_DIRECTION_BOTH
	_carta.grow_vertical = GROW_DIRECTION_BOTH
	var cx := StyleBoxFlat.new()
	cx.bg_color = Color("#efe0bd")
	cx.border_color = cor.darkened(0.25)
	cx.set_border_width_all(9)
	cx.set_corner_radius_all(16)
	cx.set_content_margin_all(18)
	cx.shadow_color = Color(cor, 0.45)
	cx.shadow_size = 6 + 6 * int(it.qualidade)
	_carta.add_theme_stylebox_override("panel", cx)
	add_child(_carta)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 7)
	_carta.add_child(v)
	_rot(v, it.nome, 30, Tema.TINTA, Tema.titulo())
	_rot(v, "%s  %s" % ["◆".repeat(int(it.qualidade)), q.nome], 22, cor.darkened(0.5), Tema.negrito())
	var foto := FotoItem.new()
	foto.item = it
	foto.tamanho = Vector2i(380, 190)
	var mold := PanelContainer.new()
	var fx := StyleBoxFlat.new()
	fx.bg_color = Color("#3a2a24").lerp(cor, 0.18)
	fx.set_corner_radius_all(10)
	mold.add_theme_stylebox_override("panel", fx)
	mold.add_child(foto)
	v.add_child(mold)
	var pr: Dictionary = it.partes[FabricaItem.id_principal(it.tipo)]
	_rot(v, "Obra de %s, em %s." % [Encomendas.apelido(entrega.quem), Dados.material(pr.props.principal).nome], 20, Color(Tema.TINTA, 0.8))
	if pr.defeitos.is_empty(): _rot(v, "Sem defeito à vista.", 20, Color("#3f6a34"))
	else: _rot(v, "Defeito: %s" % Dados.forja.defeitos[pr.defeitos[0]].texto, 20, Color("#9a2c1c"))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	v.add_child(h)
	var a := _bt(h, "Guardar", _guardar.bind(false))
	_bt(h, "Pôr à venda", _guardar.bind(true)).disabled = Jogo.d.vitrine.size() >= Loja.lugares()
	a.grab_focus.call_deferred()
	# A carta chega de costas e vira.
	await get_tree().process_frame
	_carta.pivot_offset = _carta.size * 0.5
	_carta.scale = Vector2(0.05, 0.92)
	var tw := create_tween()
	tw.tween_property(_carta, "scale", Vector2.ONE, 0.30).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Som.tocar("revelar" if int(it.qualidade) >= 3 else "metal", 1.1, 0.7)

func _rot(v: Container, t: String, tam: int, cor: Color, f: Font = null) -> void:
	var l := Tema.rotulo(t, tam, cor, f) if f else Tema.rotulo(t, tam, cor)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l)

func _bt(h: Container, t: String, f: Callable) -> Button:
	var b := Button.new()
	b.text = t
	b.custom_minimum_size.y = 54
	b.size_flags_horizontal = SIZE_EXPAND_FILL
	b.pressed.connect(f)
	h.add_child(b)
	return b

func _guardar(vender: bool) -> void:
	var it := Encomendas.receber(entrega)
	if vender:
		var e := {"item": it.uid}
		e.valor = Loja.valor_exposto(e)
		e.preco = 10
		Jogo.d.vitrine.append(e)
		Jogo.vitrine_mudou.emit()
		Jogo.avisar("Na vitrine por 10 de ouro. Acerte o preço quando quiser.")
	Som.tocar("ok")
	Jogo.salvar()
	var resto: Array = Jogo.d.entregas
	fechou.emit()
	queue_free()
	if not resto.is_empty(): Jogo.ui.abrir_entrega.call_deferred(resto[0])

func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel") or e.is_action_pressed("pausar") or e.is_action_pressed("inventario"):
		get_viewport().set_input_as_handled()
		_guardar(false)
