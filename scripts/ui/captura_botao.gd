class_name CapturaBotao
extends Control
## "Aperte o botão novo": escuta um botão do controle, uma tecla ou um clique e devolve o que veio.

signal veio(tipo: String, valor: Variant)

const TEMPO := 6.0
var acao := ""
var disp := "controle"
var _t := 0.0
var _conta: Label

func _ready() -> void:
	theme = Tema.pegar()
	process_mode = PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	var f := ColorRect.new()
	f.color = Color(0.05, 0.03, 0.02, 0.78)
	f.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	f.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(f)
	var c := CenterContainer.new()
	c.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	c.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(c)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	c.add_child(v)
	for q: Array in [["%s no %s" % [Acoes.nome_em(acao, "toque"), disp], 30, Color("#ffd98a")], ["Aperte o botão novo" if disp == "controle" else "Aperte a tecla nova ou clique", 46, Tema.CLARO]]:
		var l := Tema.rotulo(q[0], q[1], q[2], Tema.titulo())
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
	_conta = Tema.rotulo("", 24, Tema.CLARO)
	_conta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_conta)

func _process(d: float) -> void:
	_t += d / maxf(Engine.time_scale, 0.01)
	_conta.text = "Fica como está em %d s, ou toque na tela." % ceili(TEMPO - _t) if disp == "controle" else "Fica como está em %d s." % ceili(TEMPO - _t)
	if _t >= TEMPO: queue_free()

func _input(e: InputEvent) -> void:
	if _t < 0.25: return
	var tipo := ""; var valor: Variant
	if disp == "controle":
		if e is InputEventJoypadButton and e.pressed: tipo = "pad"; valor = int(e.button_index)
		elif e is InputEventJoypadMotion and e.axis in [JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT] and e.axis_value > 0.6: tipo = "eixo"; valor = [int(e.axis), 1.0]
		elif e is InputEventScreenTouch and e.pressed: get_viewport().set_input_as_handled(); queue_free(); return
	elif e is InputEventKey and e.pressed and not e.echo: tipo = "tecla"; valor = int(e.physical_keycode if e.physical_keycode != 0 else e.keycode)
	elif e is InputEventMouseButton and e.pressed and e.device != InputEvent.DEVICE_ID_EMULATION: tipo = "mouse"; valor = int(e.button_index)
	if e is InputEventJoypadButton or e is InputEventKey or e is InputEventMouseButton: get_viewport().set_input_as_handled()
	if tipo == "" or is_queued_for_deletion(): return
	veio.emit(tipo, valor)
	queue_free()
