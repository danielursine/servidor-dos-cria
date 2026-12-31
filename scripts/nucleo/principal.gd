extends Node
## Raiz do jogo: troca entre menu, mundos e forja. Também cuida de tremor, câmera lenta e escurecer.

var _mundo: Mundo              ## o mundo de agora
var _terra: Terra              ## o que segura ele, o vizinho e o caminho
var _menu: MenuPrincipal
var _ui: Interface
var _forja: TelaForja
var _cam_menu: Camera3D
var _boneco: ModeloHumano
var _preto: ColorRect
var _camada: CanvasLayer
var _avulsas: CanvasLayer
var _ocupado := false
var _imp := 0.0               ## quanto falta da micro pausa, em segundos de verdade
var lento := 1.0              ## câmera lenta pedida pela roda de itens
var _t := 0.0
var _encomenda := 0.0

func _ready() -> void:
	Jogo.principal = self
	process_mode = PROCESS_MODE_ALWAYS
	_camada = CanvasLayer.new()
	_camada.layer = 50
	add_child(_camada)
	_preto = ColorRect.new()
	_preto.color = Color(0.06, 0.04, 0.03, 1)
	_preto.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_preto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_camada.add_child(_preto)
	_avulsas = CanvasLayer.new()
	_avulsas.layer = 60          ## por cima da capa, que fica em _camada
	add_child(_avulsas)
	voltar_menu()
	if Vigia.caiu: abrir_avulsa.call_deferred(TelaQueda.new(), null)

# ---------------------------------------------------------------- menu
func voltar_menu() -> void:
	_desmontar()
	Jogo.slot = -1
	Jogo.d = Jogo.estado_novo()
	Jogo.d.hora = 17.6
	_erguer("gaia")
	_terra.process_mode = Node.PROCESS_MODE_INHERIT
	_cam_menu = Camera3D.new()
	_mundo.add_child(_cam_menu)
	_cam_menu.fov = 50
	_cam_menu.make_current()
	_menu = load("res://cenas/menu_principal.tscn").instantiate()
	_camada.add_child(_menu)
	_camada.move_child(_menu, 0)
	_clarear()

func boneco_menu() -> ModeloHumano:
	if not is_instance_valid(_boneco):
		_boneco = ModeloHumano.new()
		_mundo.add_child(_boneco)
		_boneco.position = Vector3(1.6, 0.1, 4.6)
		_boneco.rotation.y = PI + 0.25
	return _boneco

func abrir_avulsa(p: Painel, depois: Control) -> void:
	_avulsas.add_child(p)
	p.tree_exited.connect(func() -> void:
		if is_instance_valid(depois) and depois.is_inside_tree(): depois.grab_focus())

func tem_avulsa() -> bool: return _avulsas.get_child_count() > 0

## O "voltar" do Android (botão ou deslizar da borda) fechava o jogo na hora, sem aviso e sem salvar.
## Aqui ele é só um passo atrás: fecha a tela de cima, recua na forja ou abre a pausa.
func _notification(o: int) -> void:
	if o == NOTIFICATION_WM_GO_BACK_REQUEST: voltar_atras.call_deferred()

func voltar_atras() -> void:
	Vigia.passo("voltar do Android")
	if _ocupado: return
	if tem_avulsa(): _avulsas.get_child(-1).fechar()
	elif is_instance_valid(_ui) and _ui.tem_tela():
		var t := _ui.telas.get_child(-1)
		if t is Painel: t.fechar()
	elif is_instance_valid(_forja): _forja.voltar_um_passo()
	elif is_instance_valid(_menu): _menu.voltar_atras()
	elif is_instance_valid(Jogo.jogador) and not Jogo.jogador.congelado and not Jogo.jogador.morto: _ui.abrir(TelaPausa.new())

func _process(delta: float) -> void:
	var real := delta / maxf(Engine.time_scale, 0.01)
	_imp = maxf(0.0, _imp - real)
	# Único dono do relógio do mundo: pancada e roda pedem, aqui se decide.
	Engine.time_scale = 0.06 if _imp > 0.0 else 1.0 if get_tree().paused else lento
	_t += delta
	# Com o mundo dormindo, o tempo e as encomendas continuam por aqui.
	if is_instance_valid(_forja) and is_instance_valid(_mundo) and not get_tree().paused:
		Jogo.avancar_tempo(delta)
		_encomenda -= delta
		if _encomenda <= 0.0: _encomenda = 0.5; Encomendas.andar()
	if is_instance_valid(_cam_menu):
		var criando := is_instance_valid(_boneco)
		var alvo := Vector3(1.0, 1.35, 8.0) if criando else Vector3(-3.5 + sin(_t * 0.1) * 1.5, 2.3, 9.5)
		var foco := Vector3(0.4, 1.0, 4.6) if criando else Vector3(-1.8, 1.7, 0)
		_cam_menu.position = _cam_menu.position.lerp(alvo, delta * 2.5) if _cam_menu.position != Vector3.ZERO else alvo
		_cam_menu.look_at(foco)
		if criando: _boneco.animar("parado", 0, delta)

# ---------------------------------------------------------------- partida
func comecar(slot: int, nome: String, ap: Dictionary, criativo := false, forja := "") -> void:
	escurecer(func() -> void:
		_desmontar()
		Jogo.nova_partida(slot, nome, ap, criativo, forja)
		_entrar())

func continuar(slot: int) -> void:
	escurecer(func() -> void:
		_desmontar()
		if Jogo.carregar(slot): _entrar()
		else: voltar_menu())

func _desmontar() -> void:
	get_tree().paused = false
	_imp = 0.0; lento = 1.0; Engine.time_scale = 1.0
	Ambiente.na_sala = false; Ambiente.na_caverna = 0.0
	Acoes.roda_aberta = false
	Som.laco("fogo", 0.0)
	for n: Variant in [_menu, _ui, _forja, _terra]:
		if is_instance_valid(n):
			n.get_parent().remove_child(n)
			n.queue_free()
	Jogo.jogador = null
	Jogo.mundo = null
	Jogo.terra = null
	_cam_menu = null
	_boneco = null

func _erguer(id: String) -> void:
	_terra = Terra.new()
	_terra.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(_terra)
	move_child(_terra, 0)
	_mundo = _terra.erguer(id)
	Vigia.passo("mundo: " + id)

func _entrar() -> void:
	_erguer(Jogo.d.mundo)
	_ui = load("res://cenas/interface.tscn").instantiate()
	add_child(_ui)
	_por_jogador(Jogo.d.pos)
	if float(Jogo.d.vida) <= 0.0: Jogo.d.vida = 10.0
	Pedidos.garantir()

func _por_jogador(pos: Variant) -> void:
	var j: Jogador = load("res://cenas/jogador.tscn").instantiate()
	var p := Dados.v2(_mundo.def.nascer)
	j.position = pos if pos is Vector3 else _mundo.no_chao(p, 0.2)
	j.position.y = maxf(j.position.y, _mundo.altura(j.position.x, j.position.z) + 0.05)
	j.rotation.y = atan2(p.x, p.y) if not pos is Vector3 and Jogo.d.mundo != "gaia" else 0.0
	_terra.add_child(j)
	_terra.firmar()

## A pé pela fronteira: sem tela preta, sem refazer nada.
func mundo_cruzado(m: Mundo) -> void:
	_mundo = m
	get_tree().create_timer(1.5, false).timeout.connect(func() -> void: if is_instance_valid(Jogo.jogador): Jogo.salvar())

func trocar_mundo(id: String) -> void:
	var de: String = Jogo.d.mundo
	escurecer(func() -> void:
		_desmontar()
		Jogo.d.mundo = id
		Jogo.d.pos = null
		if not Jogo.d.mundos_livres.has(id): Jogo.d.mundos_livres.append(id)
		_erguer(id)
		_ui = load("res://cenas/interface.tscn").instantiate()
		add_child(_ui)
		# Chega pela porta que liga ao mundo de onde veio.
		var chega: Variant = null
		for p: Dictionary in _mundo.def.passagens:
			if p.destino == de:
				var v := Dados.v2(p.pos)
				chega = _mundo.no_chao(v - v.normalized() * 8.5, 0.3)
		_por_jogador(chega)
		if chega is Vector3:
			Jogo.jogador.rotation.y = atan2(chega.x, chega.z)
			Jogo.jogador.camera.guinada = Jogo.jogador.rotation.y
		Jogo.salvar()
		Jogo.avisar(Dados.mundos[id].nome, Color(Dados.mundos[id].paleta[0]).lightened(0.3)))

# ---------------------------------------------------------------- forja
func abrir_forja() -> void:
	if is_instance_valid(_forja) or _ocupado: return
	Jogo.jogador.congelado = true
	Jogo.jogador.ver_relogio(false)
	_ui.toque.soltar_tudo()
	escurecer(func() -> void:
		_forja = load("res://cenas/tela_forja.tscn").instantiate()
		_forja.position = Vector3(0, -300, 0)
		_forja.process_mode = Node.PROCESS_MODE_PAUSABLE
		add_child(_forja)
		# De perto da bigorna o mundo não aparece: não gasta desenho nem sombra com ele.
		_mundo.visible = false
		_terra.dormir(true)
		_ui.hud.visible = false
		_forja.terminou.connect(_fechar_forja))

func _fechar_forja() -> void:
	if _ocupado: return
	escurecer(func() -> void:
		if is_instance_valid(_forja): _forja.queue_free()
		_forja = null
		_terra.dormir(false)
		_mundo.visible = true
		_ui.hud.visible = true
		Jogo.jogador.congelado = false
		Jogo.jogador.camera.cam.make_current()
		Jogo.salvar())

# ---------------------------------------------------------------- transições e impacto
func escurecer(f: Callable) -> void:
	if _ocupado: return
	_ocupado = true
	if is_instance_valid(Jogo.jogador): Jogo.jogador.set_physics_process(false)
	var tw := create_tween()
	tw.tween_property(_preto, "color:a", 1.0, 0.25)
	tw.tween_interval(0.05)
	tw.tween_callback(func() -> void:
		f.call()
		if is_instance_valid(Jogo.jogador): Jogo.jogador.set_physics_process(true)
		_ocupado = false
		_clarear())

## Porta de casa: um piscar de menos de meio segundo, sem tela morta.
func passar_porta(f: Callable) -> void:
	if _ocupado: return
	_ocupado = true
	if is_instance_valid(Jogo.jogador): Jogo.jogador.set_physics_process(false)
	var tw := create_tween()
	tw.tween_property(_preto, "color:a", 1.0, 0.14)
	tw.tween_callback(func() -> void:
		f.call()
		if is_instance_valid(Jogo.jogador): Jogo.jogador.set_physics_process(true)
		_ocupado = false)
	tw.tween_property(_preto, "color:a", 0.0, 0.22).set_delay(0.03)

func _clarear() -> void:
	create_tween().tween_property(_preto, "color:a", 0.0, 0.45).set_delay(0.1)

func tremer(f: float) -> void:
	if is_instance_valid(Jogo.jogador): Jogo.jogador.camera.tremer(f)

## Micro pausa quando o golpe acerta: dá peso sem custar nada.
func congelar_impacto(t: float) -> void:
	t *= Ajustes.tela("hitstop")
	if t < 0.008: return
	_imp = maxf(_imp, t)
	Engine.time_scale = 0.06
