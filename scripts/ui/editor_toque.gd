class_name EditorToque
extends Control
## Arrastar os botões de toque para onde a mão alcança. Largar um em cima do outro troca os dois de lugar.

signal saiu

const NOMES := {"analogico": "Andar", "usar_pocao": "Poção", "ferramenta": "Arma", "pausar": "Pausa", "inventario": "Diário", "ver_vida": "Relógio"}
var _t: ControlesToque
var _folha: FolhaSolta
var _pega := ""
var _de := Vector2.ZERO
var _era := Vector2.ZERO
var _base := Vector2.ZERO       ## onde o botão fica sem nenhuma mudança
var _antes := ""

func _ready() -> void:
	theme = Tema.pegar()
	process_mode = PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_filter = MOUSE_FILTER_STOP
	_antes = Acoes.dispositivo
	Acoes.dispositivo = "toque"           # mede e desenha como no toque, sem avisar o jogo
	_t = ControlesToque.new()
	_t.visible = false
	_t.process_mode = PROCESS_MODE_DISABLED
	add_child(_t)
	_folha = FolhaSolta.nova(self, _pintar)
	var h := HBoxContainer.new()
	h.set_anchors_and_offsets_preset(PRESET_CENTER_TOP)
	h.grow_horizontal = GROW_DIRECTION_BOTH
	h.offset_top = 212
	h.add_theme_constant_override("separation", 12)
	add_child(h)
	for q: Array in [["Pronto", "forjar", _pronto], ["Tudo no lugar", "sair", func() -> void: Jogo.opcoes.toque_pos = {}; _folha.queue_redraw()]]:
		var b := Button.new()
		b.text = q[0]
		b.icon = Arte.tex("i_" + q[1])
		b.custom_minimum_size = Vector2(190, 56)
		b.pressed.connect(q[2])
		h.add_child(b)
	(h.get_child(0) as Button).grab_focus.call_deferred()

func _pronto() -> void:
	Acoes.dispositivo = _antes
	Jogo.gravar_opcoes()
	Som.tocar("ok")
	saiu.emit()
	queue_free()

func _exit_tree() -> void: Acoes.dispositivo = _antes

## [nome, centro, raio, ícone, rótulo] de tudo que dá para mudar de lugar.
func pecas() -> Array:
	_t._arrumar()
	var l: Array = _t._botoes.filter(func(b: Array) -> bool: return not b[0] in ["usar_pocao", "trocar_magia", "mapa"])
	l.append(["analogico", _t._repouso, ControlesToque.RAIO_ANALOG, "", ""])
	var b := Arte.seguro(self)
	var p := Vector2(37 + b.x, size.y - b.w - 283.0) + Vector2(209, 53)
	var d: Variant = Jogo.opcoes.toque_pos.get("usar_pocao", null)
	if d is Vector2: p = (p + d).clamp(Vector2(60, 60), size - Vector2(140, 60))
	l.append(["usar_pocao", p, 46.0, "pocao", ""])
	return l

func _gui_input(e: InputEvent) -> void:
	# O toque chega aqui também como mouse, então um caminho só atende os dois.
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			_pega = ""
			for q: Array in pecas():
				if e.position.distance_to(q[1]) < maxf(q[2], 34.0) * 1.1:
					_pega = q[0]; _de = e.position
					_era = Jogo.opcoes.toque_pos.get(q[0], Vector2.ZERO)
					_base = q[1] - _era
		elif _pega != "":
			_largar()
			_pega = ""
		_folha.queue_redraw()
		accept_event()
	elif e is InputEventMouseMotion and _pega != "":
		Jogo.opcoes.toque_pos[_pega] = _era + e.position - _de
		_folha.queue_redraw()
		accept_event()

func _largar() -> void:
	var l := pecas()
	var eu: Array = l.filter(func(q: Array) -> bool: return q[0] == _pega)[0]
	Jogo.opcoes.toque_pos[_pega] = eu[1] - _base
	for q: Array in l:
		if q[0] == _pega or eu[1].distance_to(q[1]) > maxf(eu[2], q[2]) * 0.75: continue
		var dele: Vector2 = Jogo.opcoes.toque_pos.get(q[0], Vector2.ZERO)
		Jogo.opcoes.toque_pos[_pega] = q[1] - _base
		Jogo.opcoes.toque_pos[q[0]] = dele + (_base + _era) - q[1]
		Som.tocar("ok")
		return
	Som.tocar("menu")

## Nomes dos que ficaram um em cima do outro.
func batendo() -> Array:
	var l := pecas(); var r := []
	for i in l.size():
		for k in i:
			if l[i][1].distance_to(l[k][1]) < (l[i][2] + l[k][2]) * 0.9:
				for n: String in [l[i][0], l[k][0]]: if not n in r: r.append(n)
	return r

func _pintar(f: FolhaSolta) -> void:
	f.draw_rect(Rect2(Vector2.ZERO, size), Color(0.07, 0.05, 0.04, 0.88))
	for x in range(0, int(size.x), 80): f.draw_line(Vector2(x, 0), Vector2(x, size.y), Color(1, 1, 1, 0.035), 1.0)
	for y in range(0, int(size.y), 80): f.draw_line(Vector2(0, y), Vector2(size.x, y), Color(1, 1, 1, 0.035), 1.0)
	Arte.escrever(f, "Arraste cada botão para onde o dedo alcança", Vector2(size.x * 0.5, 290), 27)
	Arte.escrever(f, "Largar em cima de outro troca os dois de lugar", Vector2(size.x * 0.5, 320), 20, Color(Arte.CREME, 0.75))
	var mal := batendo()
	var a := maxf(float(Jogo.opcoes.opacidade_toque), 0.35)
	for q: Array in pecas():
		var c: Vector2 = q[1]; var r: float = q[2]
		var na_mao: bool = q[0] == _pega
		if na_mao: Arte.em(f, "brilho", c, r * 3.2, Color(1.0, 0.72, 0.30, 0.7))
		var tinta := Color(1, 1, 1, 1.0 if na_mao else a)
		if q[0] == "analogico":
			Arte.em(f, "analog", c, 196, tinta)
			Arte.em(f, "pino", c, 78, tinta)
		elif q[0] == "usar_pocao": Arte.em(f, "losango", c, 116, tinta); Arte.icone(f, "pocao", c, 56, tinta)
		else:
			Arte.em(f, "quadro" if q[0] == "ferramenta" else ControlesToque.PLACA.get(q[0], "botao_q"), c, r * 2.0, tinta)
			Arte.icone(f, "espada" if q[0] == "ferramenta" else q[3], c + Vector2(0, -r * 0.16 if q[4] != "" else 0.0), r * 1.06, tinta)
		if q[0] in mal: f.draw_arc(c, r * 1.05, 0, TAU, 40, Color("#ff6a3a"), 4.0, true)
		Arte.escrever(f, q[4] if q[4] != "" else NOMES.get(q[0], q[0]), c + Vector2(0, r * (0.60 if q[4] != "" else 0.86)), int(maxf(r * 0.36, 18.0)), Arte.CREME, true, null, 4)
	if not mal.is_empty(): Arte.escrever(f, "Os de aro vermelho estão se tocando", Vector2(size.x * 0.5, 350), 20, Color("#ff9a6a"))
