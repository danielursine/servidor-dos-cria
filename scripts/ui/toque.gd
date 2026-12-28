class_name ControlesToque
extends Control
## Controles virtuais. Só apertam AÇÕES; o resto do jogo nem sabe que existe vidro.

const RAIO_ANALOG := 88.0
var _dedo_andar := -1
var _origem := Vector2.ZERO
var _ponta := Vector2.ZERO
var _dedo_cam := -1
var _dedos := {}      ## dedo -> ação
var _botoes: Array = []

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	resized.connect(_arrumar)
	_arrumar()

func _arrumar() -> void:
	var k := float(Jogo.opcoes.tamanho_toque)
	var c := size - Vector2(30, 24)
	# [ação, centro, raio]
	_botoes = [
		["atacar", c + Vector2(-122, -120) * k, 62 * k], ["atacar_forte", c + Vector2(-46, -226) * k, 42 * k],
		["desviar", c + Vector2(-248, -62) * k, 46 * k], ["pular", c + Vector2(-34, -44) * k, 42 * k],
		["aparar", c + Vector2(-236, -170) * k, 46 * k], ["habilidade", c + Vector2(-146, -248) * k, 42 * k],
		["interagir", c + Vector2(-350, -110) * k, 48 * k],
		["travar_mira", Vector2(size.x - 44, 128), 28], ["ver_vida", Vector2(size.x - 330, 44), 32],
		["usar_pocao", Vector2(size.x - 254, 44), 32], ["trocar_arma", Vector2(size.x - 406, 44), 32], ["trocar_magia", Vector2(size.x - 482, 44), 32],
		["inventario", Vector2(size.x - 156, 44), 38], ["pausar", Vector2(size.x - 56, 44), 32]]
	queue_redraw()

func _visivel(acao: String) -> bool:
	var j: Jogador = Jogo.jogador if is_instance_valid(Jogo.jogador) else null
	if j == null: return false
	if acao == "interagir": return is_instance_valid(j.interagivel)
	if acao in ["habilidade", "trocar_magia"]: return not j.habilidades().is_empty() and (acao == "habilidade" or j.habilidades().size() > 1)
	if acao == "usar_pocao": return not Jogo.d.consumiveis.is_empty()
	return true

func _process(_d: float) -> void:
	var ativo := Acoes.dispositivo == "toque" and _jogando()
	if visible and not ativo: soltar_tudo()
	visible = ativo
	if ativo: queue_redraw()

func _jogando() -> bool:
	return is_instance_valid(Jogo.jogador) and not Jogo.jogador.congelado and not get_tree().paused

func soltar_tudo() -> void:
	for a: String in _dedos.values(): Input.action_release(a)
	_dedos.clear()
	_dedo_andar = -1
	_dedo_cam = -1
	Acoes.direcao_toque = Vector2.ZERO
	Input.action_release("correr")

func _input(e: InputEvent) -> void:
	# O primeiro toque depois de usar o controle já vale.
	if not visible and e is InputEventScreenTouch and _jogando():
		Acoes.trocar("toque")
		visible = true
	if not visible: return
	if e is InputEventScreenTouch:
		if e.pressed:
			for b: Array in _botoes:
				if _visivel(b[0]) and e.position.distance_to(b[1]) < float(b[2]) * 1.15:
					_dedos[e.index] = b[0]
					Input.action_press(b[0])
					return
			if e.position.x < size.x * 0.42 and _dedo_andar < 0:
				_dedo_andar = e.index
				_origem = e.position
				_ponta = e.position
			elif _dedo_cam < 0: _dedo_cam = e.index
		else:
			if _dedos.has(e.index):
				Input.action_release(_dedos[e.index])
				_dedos.erase(e.index)
			if e.index == _dedo_andar:
				_dedo_andar = -1
				Acoes.direcao_toque = Vector2.ZERO
				Input.action_release("correr")
			if e.index == _dedo_cam: _dedo_cam = -1
	elif e is InputEventScreenDrag:
		if e.index == _dedo_andar:
			_ponta = e.position
			var v := (_ponta - _origem) / RAIO_ANALOG
			Acoes.direcao_toque = v.limit_length(1.0) if v.length() > 0.15 else Vector2.ZERO
			# Puxar além da borda = correr.
			if v.length() > 1.25: Input.action_press("correr")
			elif v.length() < 1.05: Input.action_release("correr")
		elif e.index == _dedo_cam: Acoes.arrasto_camera += e.relative * 0.0055

func _draw() -> void:
	var tinta := Color(0.12, 0.08, 0.05, 0.38)
	var luz := Color(0.98, 0.93, 0.82, 0.85)
	var f := Tema.negrito()
	if _dedo_andar >= 0:
		draw_circle(_origem, RAIO_ANALOG, tinta)
		draw_arc(_origem, RAIO_ANALOG, 0, TAU, 40, Color(luz, 0.5), 2)
		draw_circle(_origem + (_ponta - _origem).limit_length(RAIO_ANALOG), 34, Color(luz, 0.6))
	else: draw_arc(Vector2(150, size.y - 150), 60, 0, TAU, 32, Color(luz, 0.22), 2)
	for b: Array in _botoes:
		if not _visivel(b[0]): continue
		var ap: bool = _dedos.values().has(b[0])
		draw_circle(b[1], b[2], Color(Tema.BRASA, 0.6) if ap else tinta)
		draw_arc(b[1], b[2], 0, TAU, 36, Color(luz, 0.55), 2)
		var t: String = Acoes.MAPA[b[0]].nome[2]
		var tam := 21 if b[2] > 40 else 14 if t.length() > 4 else 16
		var l := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
		draw_string(f, b[1] + Vector2(-l * 0.5, tam * 0.35), t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, luz)
