class_name Hud
extends Control
## HUD mínimo: some quando não tem nada a dizer. Sem vida, XP ou minimapa permanentes.

var _avisos: VBoxContainer
var _uso: Label
var _conq: VBoxContainer
var _fila: Array = []
var _conq_t := 0.0
var _dano := 0.0
var _folego_a := 0.0
var _mana_a := 0.0
var _girar: ColorRect

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	theme = Tema.pegar()
	_avisos = VBoxContainer.new()
	_avisos.set_anchors_and_offsets_preset(PRESET_TOP_LEFT)
	_avisos.position = Vector2(34, 74)
	_avisos.custom_minimum_size.x = 390
	_avisos.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_avisos)
	_uso = _sombra(Tema.rotulo("", 26, Tema.CLARO, Tema.negrito()))
	_uso.set_anchors_and_offsets_preset(PRESET_CENTER_BOTTOM)
	_uso.grow_horizontal = GROW_DIRECTION_BOTH
	_uso.position.y -= 118
	_uso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_uso)
	_conq = VBoxContainer.new()
	_conq.set_anchors_and_offsets_preset(PRESET_CENTER_TOP)
	_conq.grow_horizontal = GROW_DIRECTION_BOTH
	_conq.position.y = 70
	_conq.modulate.a = 0.0
	_conq.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_conq)
	Jogo.aviso.connect(avisar)
	Jogo.conquista.connect(func(c: Dictionary) -> void: _fila.append(["Conquista", c.nome, c.texto + "\n" + Conquistas.descrever(c.efeito)]))
	Jogo.caderno_novo.connect(func(_t: String) -> void: avisar("O caderno ganhou uma linha.", Color("#e8c88a")))
	resized.connect(queue_redraw)

func _sombra(l: Label) -> Label:
	l.add_theme_color_override("font_outline_color", Color(0.12, 0.08, 0.05, 0.9))
	l.add_theme_constant_override("outline_size", 6)
	l.mouse_filter = MOUSE_FILTER_IGNORE
	return l

func avisar(t: String, cor := Tema.CLARO) -> void:
	if not is_inside_tree(): return
	for f in _avisos.get_children():
		if f.text == t: return
	if _avisos.get_child_count() > 5: _avisos.get_child(0).free()
	var l := _sombra(Tema.rotulo(t, 26, cor))
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 390
	_avisos.add_child(l)
	var dur := 2.4 + t.length() * 0.045
	var tw := l.create_tween()
	l.modulate.a = 0.0
	tw.tween_property(l, "modulate:a", 1.0, 0.15)
	tw.tween_interval(dur)
	tw.tween_property(l, "modulate:a", 0.0, 0.5)
	tw.tween_callback(l.queue_free)

func piscar() -> void: _dano = 1.0

func _process(delta: float) -> void:
	_dano = maxf(0.0, _dano - delta * 2.2)
	var j: Jogador = Jogo.jogador if is_instance_valid(Jogo.jogador) else null
	if j == null: return
	var txt := ""
	if not j.congelado and is_instance_valid(j.interagivel):
		txt = "%s   %s" % [Acoes.icone("interagir"), j.interagivel.rotulo()] if Acoes.dispositivo != "toque" else j.interagivel.rotulo()
	_uso.text = txt
	_folego_a = move_toward(_folego_a, 0.0 if j.folego >= Evolucao.folego_max() - 0.5 else 1.0, delta * 3.0)
	var magico: bool = not j.habilidades().is_empty() and Jogo.d.mana < Evolucao.mana_max() - 0.5
	_mana_a = move_toward(_mana_a, 1.0 if magico else 0.0, delta * 3.0)
	if _conq_t > 0.0:
		_conq_t -= delta
		_conq.modulate.a = clampf(minf(_conq_t, 6.0 - _conq_t) * 3.0, 0, 1)
	elif not _fila.is_empty():
		var c: Array = _fila.pop_front()
		for f in _conq.get_children(): f.queue_free()
		for q: Array in [[c[0], 22, Color("#ffd98a"), null], [c[1], 46, Tema.CLARO, Tema.titulo()], [c[2], 24, Tema.CLARO, null]]:
			var l := _sombra(Tema.rotulo(q[0], q[1], q[2], q[3]))
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			_conq.add_child(l)
		_conq_t = 6.0
		Som.tocar("conquista")
	queue_redraw()

func _draw() -> void:
	var j: Jogador = Jogo.jogador if is_instance_valid(Jogo.jogador) else null
	var s := size
	if _dano > 0.0 or (j and Jogo.d.vida < Evolucao.vida_max() * 0.25 and not j.morto):
		# Borda vermelha: a dor é lida na moldura, não numa barra.
		var a := maxf(_dano * 0.5, 0.16 + 0.10 * sin(Time.get_ticks_msec() * 0.005))
		for i in 7:
			draw_rect(Rect2(Vector2.ONE * i * 9.0, s - Vector2.ONE * i * 18.0), Color(0.75, 0.08, 0.06, a * (1.0 - i / 7.0)), false, 9.0)
	if j == null: return
	var c := s * 0.5 + Vector2(74, 10)
	if _folego_a > 0.01:
		var f := j.folego / Evolucao.folego_max()
		draw_arc(c, 24, -PI / 2, -PI / 2 + TAU, 28, Color(0.1, 0.07, 0.05, 0.4 * _folego_a), 7)
		draw_arc(c, 24, -PI / 2, -PI / 2 + TAU * f, 28, Color(Color("#f0b040") if f > 0.25 else Color("#e05030"), _folego_a), 5)
	if _mana_a > 0.01:
		var f: float = Jogo.d.mana / Evolucao.mana_max()
		draw_arc(c, 33, -PI / 2, -PI / 2 + TAU * f, 28, Color(0.55, 0.65, 1.0, _mana_a), 4)
	if is_instance_valid(j.alvo_travado):
		var cam := get_viewport().get_camera_3d()
		var p3: Vector3 = j.alvo_travado.global_position + Vector3.UP * 0.8
		if cam and not cam.is_position_behind(p3):
			var p := cam.unproject_position(p3)
			for i in 4: draw_arc(p, 20, i * PI / 2 + 0.35, i * PI / 2 + 1.2, 6, Color("#ffd98a"), 3)
