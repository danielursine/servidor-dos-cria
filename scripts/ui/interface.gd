class_name Interface
extends CanvasLayer
## Guarda o HUD, o toque e a pilha de telas. Abrir uma tela pausa o mundo.

var hud: Hud
var toque: ControlesToque
var roda: RodaDeItens
var gaveta: GavetaDeFrascos
var chefe: BarraDeChefe
var telas: Control
var tela: EfeitosTela           ## o que mexe na imagem do mundo, sempre por baixo do HUD
var medidor: Medidor
var _fps: Label
var _girar: Control
var _recuo := Vector4.ZERO       ## beirada livre da última conta
var _olha := 0.0

func _ready() -> void:
	Jogo.ui = self
	layer = 10
	process_mode = PROCESS_MODE_ALWAYS
	add_child(Crt.new())
	tela = EfeitosTela.new()
	add_child(tela)
	medidor = Medidor.new()
	add_child(medidor)
	hud = Hud.new()
	add_child(hud)
	gaveta = GavetaDeFrascos.new()   # antes do toque: é ela que diz onde fica o botão
	add_child(gaveta)
	toque = ControlesToque.new()
	add_child(toque)
	chefe = BarraDeChefe.new()
	add_child(chefe)
	roda = RodaDeItens.new()
	add_child(roda)
	telas = Control.new()
	telas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	telas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(telas)
	telas.child_exiting_tree.connect(func(_n: Node) -> void: _conferir.call_deferred())
	_fps = Tema.rotulo("", 17, Tema.CLARO, Tema.negrito())
	_fps.add_theme_color_override("font_outline_color", Color(0.06, 0.04, 0.03, 0.9))
	_fps.add_theme_constant_override("outline_size", 5)
	_fps.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_fps.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_fps.offset_top = 4
	_fps.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fps)
	aplicar_opcoes()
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

func aplicar_opcoes() -> void:
	if _fps: _fps.visible = Jogo.opcoes.ver_fps
	if toque and toque.is_node_ready(): toque._arrumar()
	if hud: hud.arrumar()
	if tela: tela.conferir()

func tem_tela() -> bool:
	return telas.get_child_count() > 0

func _conferir() -> void:
	if not is_inside_tree(): return
	get_tree().paused = tem_tela() or _girar.visible
	hud.visible = not tem_tela()        # menu aberto cobre tudo: nada da HUD vaza por trás
	_mouse()

func _mouse() -> void:
	var jogando: bool = is_instance_valid(Jogo.jogador) and not Jogo.jogador.congelado and not tem_tela()
	var quer := Input.MOUSE_MODE_CAPTURED if jogando and Acoes.dispositivo == "teclado" and not OS.has_feature("mobile") else Input.MOUSE_MODE_VISIBLE
	if Input.mouse_mode != quer: Input.mouse_mode = quer

## Virar o celular 180 graus não muda o tamanho da tela, então ninguém avisa: confere de tempo em tempo
## se o furo da câmera trocou de beirada e, se trocou, põe HUD, botões e telas no lugar certo.
func conferir_recuo() -> bool:
	var b := Arte.seguro(hud)
	if b == _recuo: return false
	_recuo = b
	hud.arrumar()
	toque._arrumar()
	gaveta.redesenhar()
	for t in telas.get_children():
		if t.has_method("recuar"): t.recuar()
	return true

func _process(d: float) -> void:
	_olha -= d
	if _olha <= 0.0: _olha = 0.25; conferir_recuo()
	var s := get_window().size
	var em_pe := s.y > s.x
	if em_pe != _girar.visible:
		_girar.visible = em_pe
		_conferir()
	_mouse()
	if _fps.visible:
		var q := int(Jogo.opcoes.qualidade)
		_fps.text = "%d FPS   %s" % [roundi(medidor.fps), Ajustes.NOMES[q] + ("" if q != Ajustes.AUTOMATICO else " %d/%d" % [Ajustes.DEGRAUS.size() - int(Jogo.opcoes.degrau), Ajustes.DEGRAUS.size()])]
		# Quem mede no celular precisa do resto junto: tempo de quadro, chamadas, triângulos e memória de vídeo.
		_fps.text += "   %.1f ms   %d chamadas   %d mil tri   %d MB" % [1000.0 / maxf(medidor.fps, 1.0), int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)), int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000.0), int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0)]

func _unhandled_input(e: InputEvent) -> void:
	if tem_tela() or not is_instance_valid(Jogo.jogador) or Jogo.jogador.congelado or Jogo.jogador.morto: return
	if e.is_action_pressed("pausar"): _marcar(); abrir(TelaPausa.new())
	elif e.is_action_pressed("inventario"): _marcar(); abrir(TelaInventario.new())
	elif e.is_action_pressed("mapa"): _marcar(); abrir_mapa()

func _marcar() -> void: get_viewport().set_input_as_handled()

## Botões virtuais não geram evento, só estado: confere aqui.
func _physics_process(_d: float) -> void:
	if Acoes.dispositivo != "toque" or tem_tela() or not is_instance_valid(Jogo.jogador) or Jogo.jogador.congelado: return
	if Input.is_action_just_pressed("pausar"): abrir(TelaPausa.new())
	elif Input.is_action_just_pressed("inventario"): abrir(TelaInventario.new())
	elif Input.is_action_just_pressed("mapa"): abrir_mapa()

func abrir_mapa() -> void:
	if not tem_tela() and is_instance_valid(Jogo.mundo) and Jogo.mundo.chao: Som.tocar("menu"); abrir(TelaMapa.new())

func abrir_inventario() -> void:
	if not tem_tela(): abrir(TelaInventario.new())

func piscar_dano() -> void:
	hud.piscar()
	tela.pulso(0.8)

func abrir_dialogo(n: Npc, fala: String) -> void:
	var t := TelaDialogo.new()
	t.npc = n
	t.fala = fala
	abrir(t)

func abrir_encomendas(quem: String) -> void:
	var t := TelaEncomenda.new()
	t.quem = quem
	abrir(t)
func abrir_entrega(e: Dictionary) -> void:
	var t := TelaEntrega.new()
	t.entrega = e
	abrir(t)

func abrir_pedidos() -> void: abrir(TelaPedidos.new())
func abrir_bancada() -> void: abrir(TelaBancada.new())
func abrir_marcenaria() -> void: abrir(TelaMarcenaria.new())
func abrir_bau(i: int, ao_fechar := Callable()) -> void:
	Som.tocar("bau")
	var t := TelaBau.new(); t.qual = i; t.ao_fechar = ao_fechar
	abrir(t)
func abrir_vitrine() -> void: abrir(TelaVitrine.new())
func abrir_secador() -> void: abrir(TelaSecador.new())
func abrir_encantamento() -> void: abrir(TelaEncantamento.new())
func abrir_alquimia() -> void: abrir(TelaAlquimia.new())
func abrir_loja(nid: String) -> void:
	var t := TelaLoja.new()
	t.nid = nid
	abrir(t)
