class_name TelaMapa
extends Control
## O mapa inteiro do mundo em que se está, no mesmo pergaminho do canto. Só mostra o que já foi andado.
## Um dedo arrasta, dois dedos aproximam; no controle, analógico e gatilhos; no mouse, arrastar e rodinha.

signal fechou

const NOMES := {"forja": "Forja", "casa_prata": "Casa", "casa": "Casa", "torre_prata": "Torre", "mural": "Mural", "fonte_hermes": "Fonte", "ruina": "Ruína", "banca": "Vitrine", "gruta": "Gruta", "templo": "Templo", "stoa": "Galeria", "terraco": "Casa", "fonte_afrodite": "Fonte", "arvore_gigante": "Árvore velha"}
const SINAIS := {"forja": ["forjar", 34], "casa_prata": ["casa", 27], "casa": ["casa", 27], "torre_prata": ["arco_pedra", 28], "mural": ["placa", 26], "fonte_hermes": ["estrela", 26], "ruina": ["arco_pedra", 28], "banca": ["moeda", 28], "gruta": ["dormir", 26], "templo": ["arco_pedra", 32], "stoa": ["casa", 27], "terraco": ["casa", 27], "fonte_afrodite": ["estrela", 26], "arvore_gigante": ["arvore", 36]}
var centro := Vector2.ZERO       ## metros
var alcance := 90.0              ## metros que cabem na altura
var _mapa: ColorRect
var _folha: FolhaSolta
var _m: Mundo
var _dedos := {}
var _quadro: StyleBoxTexture
var _placa: StyleBoxTexture
var _copas := PackedVector2Array()
var _area := Rect2()
var _t := 0.0

func _ready() -> void:
	theme = Tema.pegar()
	process_mode = PROCESS_MODE_ALWAYS
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	_m = Jogo.mundo
	var fundo := ColorRect.new()
	fundo.color = Color(0.03, 0.03, 0.06, 0.72)
	fundo.mouse_filter = MOUSE_FILTER_IGNORE
	fundo.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(fundo)
	_mapa = ColorRect.new()
	_mapa.mouse_filter = MOUSE_FILTER_IGNORE
	var mt := ShaderMaterial.new()
	mt.shader = load("res://recursos/sombreadores/minimapa.gdshader")
	mt.set_shader_parameter("ruido", load("res://recursos/texturas/comum/ruido.png"))
	mt.set_shader_parameter("mapa", _m.chao.material.get_shader_parameter("mapa"))
	mt.set_shader_parameter("explorado", ImageTexture.create_from_image(Image.create_from_data(Minimapa.N, Minimapa.N, false, Image.FORMAT_R8, Minimapa.mascara(_m.id))))
	var cor: Array = _m.def.get("minimapa", [])
	for i in cor.size(): mt.set_shader_parameter(["mato", "mata", "trilha", "agua"][i], Color(cor[i]))
	_mapa.material = mt
	add_child(_mapa)
	_quadro = Arte.caixa("mapa", 58, 0)
	_quadro.draw_center = false
	_placa = Arte.caixa("placa", 20, 8)
	_folha = FolhaSolta.nova(self, _pintar)
	_copas = Minimapa.copas(_m)
	centro = eu()
	var col := VBoxContainer.new()
	col.set_anchors_and_offsets_preset(PRESET_RIGHT_WIDE)
	_col = col
	col.offset_top = 24; col.offset_bottom = -24
	col.add_theme_constant_override("separation", 10)
	add_child(col)
	for q: Array in [["Voltar", "sair", fechar], ["Aproximar", "travar", func() -> void: aproximar(0.75)], ["Afastar", "atravessar", func() -> void: aproximar(1.34)], ["Onde estou", "relogio", func() -> void: centro = eu(); _ajeitar()]]:
		var bt := Button.new()
		bt.text = q[0]
		bt.icon = Arte.tex("i_" + q[1])
		bt.alignment = HORIZONTAL_ALIGNMENT_LEFT
		bt.custom_minimum_size.y = 56
		bt.pressed.connect(func() -> void: Som.tocar("menu"); q[2].call())
		col.add_child(bt)
	(col.get_child(0) as Button).grab_focus.call_deferred()
	resized.connect(_ajeitar)
	recuar()

var _col: Control
## O celular virou de lado: o furo da câmera mudou de beirada.
func recuar() -> void:
	var b := Arte.seguro(self)
	_col.offset_left = -236 - b.z; _col.offset_right = -24 - b.z
	_ajeitar()

func eu() -> Vector2:
	return Vector2(Jogo.jogador.global_position.x, Jogo.jogador.global_position.z) if is_instance_valid(Jogo.jogador) else Vector2.ZERO

func aproximar(k: float) -> void:
	alcance = clampf(alcance * k, 42.0, _m.tam * 1.02)
	_ajeitar()

func _ajeitar() -> void:
	var b := Arte.seguro(self)
	_area = Rect2(24 + b.x, 20, size.x - 24 - b.x - 262 - b.z, size.y - 40)
	var dentro := _area.grow(-34)
	_mapa.position = dentro.position; _mapa.size = dentro.size
	var raz := dentro.size.x / maxf(dentro.size.y, 1.0)
	var meio := Vector2(maxf(0.0, _m.tam * 0.5 - alcance * raz * 0.5), maxf(0.0, _m.tam * 0.5 - alcance * 0.5))
	centro = centro.clamp(-meio, meio)
	var mt: ShaderMaterial = _mapa.material
	mt.set_shader_parameter("janela", alcance / _m.tam)
	mt.set_shader_parameter("razao", Vector2(raz, 1.0))
	mt.set_shader_parameter("centro", centro / _m.tam + Vector2.ONE * 0.5)
	_folha.queue_redraw()

func _onde(p: Vector2) -> Vector2: return _area.get_center() + (p - centro) / alcance * _mapa.size.y

func _process(d: float) -> void:
	var real := d / maxf(Engine.time_scale, 0.01)
	_t += real
	if Acoes.dispositivo == "controle":
		var v := Input.get_vector("camera_esquerda", "camera_direita", "camera_cima", "camera_baixo", 0.25)
		if v != Vector2.ZERO: centro += v * alcance * real * 0.8; _ajeitar()
		var z := Input.get_action_strength("atacar") - Input.get_action_strength("aparar")
		if absf(z) > 0.1: aproximar(1.0 - z * real * 1.2)
	_folha.queue_redraw()       # o viajante pulsa

func _gui_input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed and _mapa.get_rect().has_point(e.position): _dedos[e.index] = e.position
		else: _dedos.erase(e.index)
		accept_event()
	elif e is InputEventScreenDrag and _dedos.has(e.index):
		if _dedos.size() >= 2:
			var k: Array = _dedos.keys()
			var antes: float = _dedos[k[0]].distance_to(_dedos[k[1]])
			_dedos[e.index] = e.position
			aproximar(antes / maxf(20.0, _dedos[k[0]].distance_to(_dedos[k[1]])))
		else:
			_dedos[e.index] = e.position
			_mover(e.relative)
		accept_event()
	elif Acoes.dispositivo != "toque" and e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT: _mover(e.relative)
	elif e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP: aproximar(0.85)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN: aproximar(1.18)

func _mover(v: Vector2) -> void:
	centro -= v / _mapa.size.y * alcance
	_ajeitar()

func _ve(p: Vector2) -> bool: return Minimapa.conhecido(_m.id, p, _m.tam) and _mapa.get_rect().grow(-10).has_point(_onde(p))

func _pintar(f: FolhaSolta) -> void:
	var perto := alcance < 110.0
	_ditos.clear()
	for p in _copas: if _ve(p): Arte.icone(f, "arvore", _onde(p), clampf(1900.0 / alcance, 13.0, 34.0))
	var tem := {}
	for e: Dictionary in _m.def.estruturas:
		var p := Dados.v2(e.pos)
		if not SINAIS.has(e.tipo) or not _ve(p): continue
		tem[SINAIS[e.tipo][0]] = Fama.nome() if e.tipo == "forja" else NOMES[e.tipo] if not e.tipo in ["torre_prata", "ruina"] else "Ruína e torre"
		Arte.icone(f, SINAIS[e.tipo][0], _onde(p), SINAIS[e.tipo][1] * (1.3 if perto else 1.0))
		if perto and not e.tipo in ["casa", "casa_prata"]: _nome(f, Fama.nome() if e.tipo == "forja" else str(e.get("nome", NOMES[e.tipo])), _onde(p) + Vector2(0, 30))
	for n: Npc in _m.find_children("*", "Npc", false, false):
		var p := Vector2(n.global_position.x, n.global_position.z)
		if not n.visible or not _ve(p): continue
		tem["falar"] = "Gente"
		Arte.icone(f, "falar", _onde(p) + Vector2(0, -8), 24 if perto else 18)
		if perto and n.def.has("nome"): _nome(f, str(n.def.nome).get_slice(",", 0), _onde(p) + Vector2(0, 14), 19)
	for e: Dictionary in _m.def.passagens:
		var p := Dados.v2(e.pos)
		if not _ve(p): continue
		tem["atravessar"] = "Passagem"
		Arte.icone(f, "atravessar", _onde(p), 36)
		_nome(f, str(Dados.mundos[e.destino].planeta if Dados.mundos[e.destino].planeta != "" else Dados.mundos[e.destino].nome), _onde(p) + Vector2(0, 30))
	for p: Vector2 in Minimapa.furtos(_m.id):
		if not _mapa.get_rect().grow(-10).has_point(_onde(p)): continue
		Minimapa.marca_de_furto(f, _onde(p), 40)
		_nome(f, "Goblin com o saco", _onde(p) + Vector2(0, 30))
	var c := _onde(eu())
	if _mapa.get_rect().has_point(c):
		Arte.em(f, "brilho", c, 78 + sin(_t * 4.0) * 12, Color(1, 0.86, 0.45, 0.7))
		f.draw_set_transform(c, -Jogo.jogador.rotation.y)
		Arte.em(f, "seta", Vector2.ZERO, 42)
		f.draw_set_transform(Vector2.ZERO)
	_quadro.draw(f.get_canvas_item(), _area)
	var nome: String = Dados.mundos[_m.id].nome
	var l := Tema.titulo().get_string_size(nome, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x + 56
	_placa.draw(f.get_canvas_item(), Rect2(_area.get_center().x - l * 0.5, _area.position.y - 6, l, 50))
	Arte.escrever(f, nome, Vector2(_area.get_center().x, _area.position.y + 19), 30, Color("#ffe2a0"), true, Tema.titulo(), 0)
	var n := Vector2(_area.end.x - 46, _area.position.y + 46)
	Arte.em(f, "norte", n, 62); Arte.escrever(f, "N", n, 28, Arte.CREME)
	# Legenda do que aparece agora, e quanto do mundo já foi andado.
	var x := size.x - 230 - Arte.seguro(self).z; var y := 300.0
	var alto := 58.0 + (tem.size() + 1) * 34.0
	_placa.draw(f.get_canvas_item(), Rect2(x - 6, y, 212, alto))
	y += 26
	Arte.em(f, "seta", Vector2(x + 22, y), 26); Arte.escrever(f, "Você", Vector2(x + 44, y), 23, Arte.CREME, false, null, 0)
	for k: String in tem:
		y += 34
		Arte.icone(f, k, Vector2(x + 22, y), 26); Arte.escrever(f, tem[k], Vector2(x + 44, y), 23, Arte.CREME, false, null, 0)
	Arte.escrever(f, "Andado: %d%%" % andado(_m.id), Vector2(x + 12, y + 36), 21, Arte.LATAO, false, null, 0)

static func andado(id: String) -> int:
	var m := Minimapa.mascara(id); var q := 0; var de := 0
	for y in Minimapa.N:
		for x in Minimapa.N:
			if Vector2(x - 31.5, y - 31.5).length() > 29.0: continue
			de += 1
			if m[y * Minimapa.N + x] > 110: q += 1
	return roundi(100.0 * q / de)

## Nome só entra onde cabe: na vila apertada, quem chega depois espera a pessoa aproximar o mapa.
var _ditos: Array[Rect2] = []
func _nome(f: FolhaSolta, t: String, p: Vector2, tam := 22) -> void:
	var l := Tema.negrito().get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	var r := Rect2(p.x - l * 0.5 - 4, p.y - tam * 0.5, l + 8, tam)
	for q in _ditos: if q.intersects(r): return
	_ditos.append(r)
	Arte.escrever(f, t, p, tam, Color("#fff0cc"), true, null, 7)

func fechar() -> void:
	Som.tocar("menu", 0.8)
	fechou.emit()
	queue_free()

func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel") or e.is_action_pressed("pausar") or e.is_action_pressed("mapa"):
		get_viewport().set_input_as_handled()
		fechar()
