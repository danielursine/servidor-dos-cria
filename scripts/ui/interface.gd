class_name Interface
extends CanvasLayer
## Guarda o HUD, o toque e a pilha de telas. Abrir uma tela pausa o mundo.

var hud: Hud
var toque: ControlesToque
var roda: RodaDeItens
var telas: Control
var _girar: Control

func _ready() -> void:
	Jogo.ui = self
	layer = 10
	process_mode = PROCESS_MODE_ALWAYS
	hud = Hud.new()
	add_child(hud)
	toque = ControlesToque.new()
	add_child(toque)
	roda = RodaDeItens.new()
	add_child(roda)
	telas = Control.new()
	telas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	telas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(telas)
	telas.child_exiting_tree.connect(func(_n: Node) -> void: _conferir.call_deferred())
	_girar = ColorRect.new()
	_girar.color = Color("#1a120c")
	_girar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_girar)
	var l := Tema.rotulo("Deite o celular.\nEste jogo é na horizontal.", 44, Tema.CLARO, Tema.titulo())
	l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_girar.add_child(l)
	_girar.visible = false

func abrir(t: Control) -> Control:
	telas.add_child(t)
	_conferir()
	return t

func tem_tela() -> bool:
	return telas.get_child_count() > 0

func _conferir() -> void:
	if not is_inside_tree(): return
	get_tree().paused = tem_tela() or _girar.visible
	_mouse()

func _mouse() -> void:
	var jogando: bool = is_instance_valid(Jogo.jogador) and not Jogo.jogador.congelado and not tem_tela()
	var quer := Input.MOUSE_MODE_CAPTURED if jogando and Acoes.dispositivo == "teclado" and not OS.has_feature("mobile") else Input.MOUSE_MODE_VISIBLE
	if Input.mouse_mode != quer: Input.mouse_mode = quer

func _process(_d: float) -> void:
	var s := get_window().size
	var em_pe := s.y > s.x
	if em_pe != _girar.visible:
		_girar.visible = em_pe
		_conferir()
	_mouse()

func _unhandled_input(e: InputEvent) -> void:
	if tem_tela() or not is_instance_valid(Jogo.jogador) or Jogo.jogador.congelado or Jogo.jogador.morto: return
	if e.is_action_pressed("pausar"): _marcar(); abrir(TelaPausa.new())
	elif e.is_action_pressed("inventario"): _marcar(); abrir(TelaInventario.new())

func _marcar() -> void: get_viewport().set_input_as_handled()

## Botões virtuais não geram evento, só estado: confere aqui.
func _physics_process(_d: float) -> void:
	if Acoes.dispositivo != "toque" or tem_tela() or not is_instance_valid(Jogo.jogador) or Jogo.jogador.congelado: return
	if Input.is_action_just_pressed("pausar"): abrir(TelaPausa.new())
	elif Input.is_action_just_pressed("inventario"): abrir(TelaInventario.new())

func abrir_inventario() -> void:
	if not tem_tela(): abrir(TelaInventario.new())

func piscar_dano() -> void: hud.piscar()

func abrir_dialogo(n: Npc, fala: String) -> void:
	var t := TelaDialogo.new()
	t.npc = n
	t.fala = fala
	abrir(t)

func abrir_pedidos() -> void: abrir(TelaPedidos.new())
func abrir_bancada() -> void: abrir(TelaBancada.new())
func abrir_vitrine() -> void: abrir(TelaVitrine.new())
func abrir_secador() -> void: abrir(TelaSecador.new())
func abrir_encantamento() -> void: abrir(TelaEncantamento.new())
func abrir_alquimia() -> void: abrir(TelaAlquimia.new())
func abrir_loja(nid: String) -> void:
	var t := TelaLoja.new()
	t.nid = nid
	abrir(t)
