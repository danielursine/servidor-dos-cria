class_name ControlesToque
extends Control
## Os botões de latão, cada um com a sua silhueta: oito lados bate, escudo apara, seis lados move, quadrado guarda e usa.
## No toque recebem o dedo; no controle e no teclado encolhem e mostram a tecla.
## Só apertam AÇÕES; o resto do jogo nem sabe que existe vidro.

const RAIO_ANALOG := 88.0
const SEGURAR := 0.17          ## acima disto, segurar item abre a roda
const PLACA := {"atacar": "botao", "aparar": "botao_e", "pular": "botao_p", "desviar": "botao_p", "habilidade": "botao_p", "travar_mira": "botao_p"}
var _dedo_andar := -1
var _origem := Vector2.ZERO
var _ponta := Vector2.ZERO
var _dedo_cam := -1
var _dedo_roda := -1
var _t_roda := 0.0
var _de_roda := Vector2.ZERO
var _dedos := {}      ## dedo -> ação
var _botoes: Array = []        ## [ação, centro, raio, ícone, rótulo]
var _repouso := Vector2.ZERO
var _folha: FolhaSolta
var _k := 1.0

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	_folha = FolhaSolta.nova(self, _pintar)
	resized.connect(_arrumar)
	Acoes.dispositivo_mudou.connect(func(_n: String) -> void: _arrumar())
	_arrumar()

func _arrumar() -> void:
	var no_toque := Acoes.dispositivo == "toque"
	_k = float(Jogo.opcoes.tamanho_toque) if no_toque else 0.66
	var b := Arte.seguro(self)
	var c := size - Vector2(b.z, b.w)
	var p := func(x: float, y: float) -> Vector2: return c + Vector2(x, y) * _k
	_repouso = lugar("analogico", Vector2(131 + b.x, size.y - b.w - 122), RAIO_ANALOG)
	_folha.modulate.a = float(Jogo.opcoes.opacidade_toque) if no_toque else 1.0
	_botoes = [
		["atacar", p.call(-126, -111), 84 * _k, "ataque", "Ataque"], ["aparar", p.call(-86, -275), 54 * _k, "aparar", "Aparar"],
		["pular", p.call(-277, -177), 44 * _k, "pular", "Pulo"], ["desviar", p.call(-287, -66), 44 * _k, "rolar", "Rolar"],
		["interagir", p.call(-396, -256), 38 * _k, "usar", "Usar"], ["itens", p.call(-396, -352), 38 * _k, "itens", "Itens"],
		["ferramenta", p.call(-198, -246), 45 * _k, "", ""],
		["habilidade", p.call(-292, -300), 38 * _k, "poder", "Poder"], ["travar_mira", p.call(-190, -350), 34 * _k, "travar", "Travar"]]
	if no_toque:
		var x := size.x - 32 - b.z; var y := 146.0 + b.y
		_botoes += [["pausar", Vector2(x - 24, y), 27.0, "pausa", ""], ["inventario", Vector2(x - 88, y), 27.0, "diario", ""], ["ver_vida", Vector2(x - 152, y), 27.0, "relogio", ""]]
		var h: Hud = Jogo.ui.hud if Jogo.ui else null
		for bt: Array in _botoes: bt[1] = lugar(bt[0], bt[1], bt[2])
		_botoes.append(["mapa", Vector2(26 + b.x, 12 + b.y) + Vector2.ONE * Minimapa.LADO * 0.5, Minimapa.LADO * 0.46, "", ""])     # o próprio minimapa abre o grande
		if h and h.is_inside_tree(): _botoes += [["usar_pocao", h.centro_frasco(), 46.0, "", ""], ["trocar_magia", h.centro_especial(), 30.0, "", ""]]
	_folha.queue_redraw()

## Onde o jogador pôs este botão, sem nunca sair da tela.
func lugar(nome: String, padrao: Vector2, r: float) -> Vector2:
	var d: Variant = Jogo.opcoes.toque_pos.get(nome, null) if Acoes.dispositivo == "toque" else null
	return (padrao + d).clamp(Vector2.ONE * r, (size - Vector2.ONE * r).max(Vector2.ONE * r)) if d is Vector2 else padrao

func _visivel(acao: String) -> bool:
	var j: Jogador = Jogo.jogador if is_instance_valid(Jogo.jogador) else null
	if j == null: return false
	match acao:
		"habilidade": return not j.habilidades().is_empty()
		"trocar_magia": return j.especial() != "" or j.habilidades().size() > 1
		"travar_mira": return is_instance_valid(j.alvo_travado) or is_instance_valid(j.alvo_perto)
	return true

var _mira_presa := false     ## um toque curto em Mirar deixa a arma erguida até o próximo toque
var _t_aparar := 0.0
func _de_longe() -> bool: return is_instance_valid(Jogo.jogador) and Jogo.jogador.de_longe()

func _process(delta: float) -> void:
	_t_aparar += delta
	if _mira_presa and not _de_longe(): _mira_presa = false; Input.action_release("aparar")
	var ativo := _jogando()
	if visible and not ativo: soltar_tudo()
	visible = ativo
	if not ativo: return
	if _dedo_roda >= 0 and not Jogo.ui.roda.aberta:
		_t_roda += delta
		if _t_roda > SEGURAR: Jogo.ui.roda.abrir(_de_roda)
	var est: Array = [_dedos.values(), _dedo_roda >= 0, Vector2i(_origem) if _dedo_andar >= 0 else Vector2i.ZERO, Vector2i(_ponta) if _dedo_andar >= 0 else Vector2i.ZERO, Jogo.d.equipado.get("arma"), Retrato.versao, Acoes.dispositivo, is_instance_valid(Jogo.jogador.interagivel), Jogo.jogador.carga_visivel(), _de_longe(), _mira_presa]
	for a: String in ["habilidade", "travar_mira"]: est.append(_visivel(a))
	if Acoes.dispositivo != "toque":
		for b: Array in _botoes: est.append(InputMap.has_action(b[0]) and Input.is_action_pressed(b[0]))
	_folha.conferir(est)

func _jogando() -> bool:
	return is_instance_valid(Jogo.jogador) and not Jogo.jogador.congelado and not get_tree().paused and Jogo.jogador.estado != "relogio"

func soltar_tudo() -> void:
	for a: String in _dedos.values(): Input.action_release(a)
	if _mira_presa: _mira_presa = false; Input.action_release("aparar")
	_dedos.clear()
	_dedo_andar = -1
	_dedo_cam = -1
	if _dedo_roda >= 0: Jogo.ui.roda.fechar(false)
	_dedo_roda = -1
	Acoes.direcao_toque = Vector2.ZERO
	Input.action_release("correr")

func _input(e: InputEvent) -> void:
	if not visible: return
	if e is InputEventScreenTouch and Acoes.dispositivo != "toque": Acoes.trocar("toque")   # o primeiro toque depois do controle já vale
	if e is InputEventScreenTouch:
		if e.pressed:
			for b: Array in _botoes:
				if not _visivel(b[0]) or e.position.distance_to(b[1]) >= float(b[2]) * 1.15: continue
				if b[0] in ["itens", "ferramenta"]:
					if _dedo_roda < 0: _dedo_roda = e.index; _t_roda = 0.0; _de_roda = e.position; set_meta("roda_de", b[0])
				else:
					if b[0] == "aparar" and _mira_presa: _mira_presa = false; Input.action_release("aparar"); return
					if b[0] == "aparar": _t_aparar = 0.0
					_dedos[e.index] = b[0]
					Input.action_press(b[0])
				return
			# O analógico mora do lado em que o jogador o deixou (canhoto pode inverter).
			var x: float = e.position.x if _repouso.x < size.x * 0.5 else size.x - e.position.x
			if x < size.x * 0.42 and _dedo_andar < 0:
				_dedo_andar = e.index
				_origem = _repouso if e.position.distance_to(_repouso) < RAIO_ANALOG * 1.2 else e.position
				_ponta = e.position
				_andar()
			elif _dedo_cam < 0: _dedo_cam = e.index
		else:
			if e.index == _dedo_roda:
				_dedo_roda = -1
				if Jogo.ui.roda.aberta: Jogo.ui.roda.fechar(true)
				elif get_meta("roda_de") == "itens": Jogo.ui.abrir_inventario.call_deferred()
				else: Jogo.jogador.trocar_arma()
			if _dedos.has(e.index):
				if _dedos[e.index] == "aparar" and _de_longe() and _t_aparar < 0.28: _mira_presa = true
				else: Input.action_release(_dedos[e.index])
				_dedos.erase(e.index)
			if e.index == _dedo_andar:
				_dedo_andar = -1
				Acoes.direcao_toque = Vector2.ZERO
				Input.action_release("correr")
			if e.index == _dedo_cam: _dedo_cam = -1
	elif e is InputEventScreenDrag:
		if e.index == _dedo_roda:
			if not Jogo.ui.roda.aberta and e.position.distance_to(_de_roda) > 22.0: Jogo.ui.roda.abrir(_de_roda)
			Jogo.ui.roda.apontar(e.position - _de_roda)
		elif e.index == _dedo_andar:
			_ponta = e.position
			_andar()
		elif e.index == _dedo_cam or _de_longe() and _dedos.get(e.index, "") in ["atacar", "aparar"]: Acoes.arrasto_camera += e.relative * 0.0055

func _andar() -> void:
	var v := (_ponta - _origem) / RAIO_ANALOG
	Acoes.direcao_toque = v.limit_length(1.0) if v.length() > 0.15 else Vector2.ZERO
	# Puxar além da borda = correr.
	if v.length() > 1.25: Input.action_press("correr")
	elif v.length() < 1.05: Input.action_release("correr")

func _pintar(f: FolhaSolta) -> void:
	var j: Jogador = Jogo.jogador if is_instance_valid(Jogo.jogador) else null
	if j == null: return
	var no_toque := Acoes.dispositivo == "toque"
	if no_toque:
		var o := _origem if _dedo_andar >= 0 else _repouso
		Arte.em(f, "analog", o, 196)
		Arte.em(f, "pino", o + ((_ponta - _origem).limit_length(RAIO_ANALOG * 0.8) if _dedo_andar >= 0 else Vector2.ZERO), 78)
	for b: Array in _botoes:
		var c: Vector2 = b[1]; var r: float = b[2]
		if not _visivel(b[0]) or b[0] in ["usar_pocao", "trocar_magia", "mapa"]: continue
		var ap: bool = _dedos.values().has(b[0]) if no_toque else InputMap.has_action(b[0]) and Input.is_action_pressed(b[0])
		if b[0] in ["itens", "ferramenta"]: ap = _dedo_roda >= 0 and get_meta("roda_de", "") == b[0]
		if ap: Arte.em(f, "brilho", c, r * 3.2, Color(1.0, 0.72, 0.30, 0.55))
		var tinta := Color(1.25, 1.12, 0.95) if ap else Color.WHITE
		if b[0] == "ferramenta":
			var a := Jogo.equipado("arma")
			if a.is_empty(): Arte.em(f, "quadro", c, r * 2.0, tinta)
			else: Arte.casa(f, Arte.ficha(a).merged({"uso": false}, true), c, r * 2.0, false, tinta)
			if not no_toque: Arte.escrever(f, Acoes.icone("trocar_arma"), c + Vector2(0, r + 11), 19, Arte.LATAO)
			continue
		if b[0] == "itens" and not no_toque: continue       # no controle, a roda é a própria casa da ferramenta
		if b[0] == "interagir" and not is_instance_valid(j.interagivel): tinta = Color(0.75, 0.72, 0.70, 0.62)
		Arte.em(f, PLACA.get(b[0], "botao_q"), c, r * 2.0, tinta)
		if b[0] == "atacar" and j.carga_visivel() > 0.0:        # segurar enche o aro
			_carga(f, c, r * 0.80, j.carga_visivel())
		var tem_nome: bool = b[4] != ""
		var mira_: bool = b[0] == "aparar" and j.de_longe()
		if mira_ and _mira_presa: f.draw_arc(c, r * 0.92, 0, TAU, 40, Color("#ffe27a"), 4.0, true)
		Arte.icone(f, "travar" if mira_ else b[3], c + Vector2(0, -r * 0.17 if tem_nome else 0.0), r * (1.12 if r > 60 else 1.0), tinta)
		if tem_nome: Arte.escrever(f, ("Mirar" if mira_ else b[4]) if no_toque else Acoes.icone(b[0]), c + Vector2(0, r * (0.50 if b[0] == "aparar" else 0.56)), int(maxf(r * 0.38, 17.0)) if no_toque else 17, Arte.CREME, true, null, 4)

## O golpe forte enche os oito lados do botão, um pedaço de cada vez.
func _carga(f: FolhaSolta, c: Vector2, r: float, q: float) -> void:
	var pts := PackedVector2Array()
	for i in 9: pts.append(c + Vector2.from_angle(-PI / 2 + PI / 8 + i * TAU / 8) * r * 1.08)
	var n := q * 8.0
	var cor := Color("#ffcf6a") if q < 1.0 else Color("#fff3c4")
	for i in ceili(n): f.draw_line(pts[i], pts[i].lerp(pts[i + 1], minf(1.0, n - i)), cor, 6.0 * _k)
