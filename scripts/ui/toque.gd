class_name ControlesToque
extends Control
## Discos azul-noite com fio de latão, um desenho em marfim em cada e uma rama ligando todos: espada bate, lâminas
## setas pulam, faísca apara, vento desvia, olho mira, corpo baixo agacha. No toque recebem o dedo; no controle mostram a tecla.
## Só apertam AÇÕES; o resto do jogo nem sabe que existe vidro.

const RAIO_ANALOG := 88.0
const SEGURAR := 0.17          ## acima disto, segurar item abre a roda
const DEDO := 30.0             ## nenhum botão tem alvo menor que isto, por menor que seja o desenho
const RAMA := ["travar_mira", "pular", "aparar", "desviar", "agachar", "atacar"]      ## a ordem em que a rama passa
var _dedo_andar := -1
var _origem := Vector2.ZERO
var _ponta := Vector2.ZERO
var _dedo_cam := -1
var _dedo_roda := -1
var _dedo_nulo := -1
var _dedo_gaveta := -1
var _de_gaveta := Vector2.ZERO
var _t_gaveta := 0.0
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
	_repouso = lugar("analogico", Vector2(151 + b.x, size.y - b.w - 128), RAIO_ANALOG)
	_folha.modulate.a = float(Jogo.opcoes.opacidade_toque) if no_toque else 1.0
	_botoes = [
		["atacar", p.call(-130, -192), 66 * _k, "ataque", "Ataque"], ["aparar", p.call(-344, -146), 44 * _k, "aparar", "Aparar"],
		["pular", p.call(-277, -222), 41 * _k, "pular", "Pulo"], ["desviar", p.call(-229, -106), 49 * _k, "desviar", "Rolar"],
		["interagir", p.call(-376, -254), 36 * _k, "usar", "Usar"], ["agachar", p.call(-84, -74), 37 * _k, "agachar", "Agachar"],
		["ferramenta", Vector2(92 + b.x, size.y - b.w - 290) if no_toque else Vector2(76, size.y - 84), 56.0 if no_toque else 48.0, "", ""],
		["habilidade", p.call(-290, -316), 35 * _k, "poder", "Poder"], ["travar_mira", p.call(-194, -276), 33 * _k, "mirar", "Travar"]]
	# Menu e bolsa, pequenos, encostados no mapa.
	var x := 26 + b.x + Minimapa.LADO + 14; var y := 36.0 + b.y
	_botoes += [["pausar", Vector2(x, y), 21.0, "pausa", ""], ["inventario", Vector2(x + 50, y), 21.0, "itens", ""]]
	if no_toque:
		for bt: Array in _botoes: bt[1] = lugar(bt[0], bt[1], bt[2])
		_botoes.append(["mapa", Vector2(26 + b.x, 12 + b.y) + Minimapa.FURO.get_center(), Minimapa.RAIO, "", ""])     # o próprio minimapa abre o grande
		var h: Hud = Jogo.ui.hud if Jogo.ui else null
		if h and h.is_inside_tree():
			_botoes.append(["ver_vida", h.centro_vida(), 58.0, "", ""])
			_botoes.append(["usar_pocao", Jogo.ui.gaveta.centro(), GavetaDeFrascos.RAIO, "", ""])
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
		"interagir": return is_instance_valid(j.interagivel)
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
	if _dedo_gaveta >= 0 and not Jogo.ui.gaveta.aberta:
		_t_gaveta += delta / maxf(Engine.time_scale, 0.01)
		if _t_gaveta > GavetaDeFrascos.SEGURAR: Jogo.ui.gaveta.abrir()
	var est: Array = [_dedos.values(), _dedo_roda >= 0, Vector2i(_origem) if _dedo_andar >= 0 else Vector2i.ZERO, Vector2i(_ponta) if _dedo_andar >= 0 else Vector2i.ZERO, Jogo.d.equipado.get("arma"), Retrato.versao, Acoes.dispositivo, is_instance_valid(Jogo.jogador.interagivel), Jogo.jogador.carga_visivel(), _de_longe(), _mira_presa]
	est.append(_visivel("habilidade")); est.append(_tem_alvo()); est.append(Jogo.jogador.agachado); est.append(_embalado())
	if Acoes.dispositivo != "toque":
		for b: Array in _botoes: est.append(InputMap.has_action(b[0]) and Input.is_action_pressed(b[0]))
	_folha.conferir(est)

func _tem_alvo() -> bool: return is_instance_valid(Jogo.jogador.alvo_travado) or is_instance_valid(Jogo.jogador.alvo_perto)

func _embalado() -> bool: return Jogador.v2_de(Jogo.jogador.velocity) > 4.6 or Jogo.jogador.estado == "deslizar"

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
	_dedo_gaveta = -1
	Acoes.direcao_toque = Vector2.ZERO
	Input.action_release("correr")

func _input(e: InputEvent) -> void:
	if not visible: return
	if e is InputEventScreenTouch and Acoes.dispositivo != "toque": Acoes.trocar("toque")   # o primeiro toque depois do controle já vale
	if e is InputEventScreenTouch:
		if e.pressed:
			if Jogo.ui.gaveta.aberta and _dedo_gaveta < 0 and e.position.distance_to(Jogo.ui.gaveta.centro()) < 150.0: Jogo.ui.gaveta.tocar(e.position); _dedo_nulo = e.index; return
			for b: Array in _botoes:
				if not _visivel(b[0]) or e.position.distance_to(b[1]) >= maxf(float(b[2]) * 1.15, DEDO): continue
				if b[0] == "usar_pocao":
					if _dedo_gaveta < 0: _dedo_gaveta = e.index; _de_gaveta = e.position; _t_gaveta = 0.0
					return
				if b[0] == "ferramenta":
					if _dedo_roda < 0: _dedo_roda = e.index; _t_roda = 0.0; _de_roda = e.position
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
				else: Jogo.jogador.trocar_arma()
			if e.index == _dedo_gaveta: _dedo_gaveta = -1; Jogo.ui.gaveta.largar(e.position)
			if _dedos.has(e.index):
				if _dedos[e.index] == "aparar" and _de_longe() and _t_aparar < 0.28: _mira_presa = true
				else: Input.action_release(_dedos[e.index])
				_dedos.erase(e.index)
			if e.index == _dedo_andar:
				_dedo_andar = -1
				Acoes.direcao_toque = Vector2.ZERO
				Input.action_release("correr")
			if e.index == _dedo_cam: _dedo_cam = -1
			if e.index == _dedo_nulo: _dedo_nulo = -1
	elif e is InputEventScreenDrag:
		if e.index == _dedo_roda:
			if not Jogo.ui.roda.aberta and e.position.distance_to(_de_roda) > 22.0: Jogo.ui.roda.abrir(_de_roda)
			Jogo.ui.roda.apontar(e.position - _de_roda)
		elif e.index == _dedo_gaveta:
			if not Jogo.ui.gaveta.aberta and e.position.distance_to(_de_gaveta) > 20.0: Jogo.ui.gaveta.abrir()
			Jogo.ui.gaveta.apontar(e.position)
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
		Arte.em(f, "r_andar", o, 190, Color(1, 1, 1, 1.0 if _dedo_andar >= 0 else 0.72))
		Arte.em(f, "r_seixo", o + ((_ponta - _origem).limit_length(RAIO_ANALOG * 0.8) if _dedo_andar >= 0 else Vector2.ZERO), 64)
	rama(f, _botoes, _k)
	for b: Array in _botoes:
		var c: Vector2 = b[1]; var r: float = b[2]; var acao: String = b[0]
		if acao in ["usar_pocao", "mapa", "ver_vida"] or not _visivel(acao): continue
		var ap: bool = _dedos.values().has(acao) if no_toque else InputMap.has_action(acao) and Input.is_action_pressed(acao)
		if acao == "ferramenta": ap = _dedo_roda >= 0 or Jogo.ui.roda.aberta
		if acao == "agachar" and j.agachado: ap = true
		var tinta := Color.WHITE
		if acao == "travar_mira" and not _tem_alvo(): tinta = Color(0.72, 0.72, 0.76, 0.72)
		disco(f, acao, c, r, ap, tinta)
		if acao == "ferramenta": medalha(f, Jogo.equipado("arma"), c, r)
		else:
			if acao == "atacar" and j.carga_visivel() > 0.0: _carga(f, c, r * 0.86, j.carga_visivel())
			var mira_: bool = acao == "aparar" and j.de_longe()
			if mira_ and _mira_presa: _anel(f, c, r * 0.90, 0, TAU, 40, Color("#ffe27a"), 3.0)
			Arte.em(f, "r_" + ("mirar" if mira_ else "deslizar" if acao == "agachar" and _embalado() else str(b[3])), c, r * tamanho(acao) * (1.10 if ap else 1.0), tinta)
		if not no_toque:
			var tecla: String = Acoes.icone({"ferramenta": "trocar_arma"}.get(acao, acao))
			Arte.escrever(f, tecla, c + Vector2(0, r + (6 if acao == "ferramenta" else 1)), 18 if r > 22.0 else 15, Color("#ffe2a0"))

## O disco de um botão. O de ataque é maior, com dois fios; os miúdos não têm nó.
static func disco(f: FolhaSolta, acao: String, c: Vector2, r: float, ap := false, tinta := Color.WHITE) -> void:
	if ap: Arte.em(f, "brilho", c, r * 3.3, Color(1.0, 0.76, 0.36, 0.62))
	Arte.em(f, "r_disco_g" if acao == "atacar" else "r_disco_p" if r < 24.0 else "r_disco", c, r * 2.12, tinta * (Color(1.35, 1.22, 1.05) if ap else Color.WHITE))

static func tamanho(acao: String) -> float: return {"atacar": 1.56, "aparar": 1.78, "desviar": 1.34, "pular": 1.36, "travar_mira": 1.46, "agachar": 1.30, "pausar": 1.3, "inventario": 1.36}.get(acao, 1.3)

## A arma na mão, com as estrelas da raridade embaixo.
static func medalha(f: FolhaSolta, a: Dictionary, c: Vector2, r: float) -> void:
	if a.is_empty(): Arte.em(f, "r_usar", c, r * 1.1, Color(1, 1, 1, 0.35)); return
	var fi := Arte.ficha(a)
	_anel(f, c, r * 0.86, 0, TAU, 48, Color(fi.cor, 0.55), 1.6)
	Arte.retrato(f, fi, c + Vector2(0, -r * 0.10), r * 1.42)
	for i in 5: Arte.em(f, "r_estrela" if float(fi.estrelas) >= i + 0.75 else "r_estrela_vazia", c + Vector2((i - 2) * r * 0.25, r * (0.70 - 0.045 * (i - 2) * (i - 2))), r * 0.29)

static func _anel(f: FolhaSolta, c: Vector2, r: float, de: float, ate: float, n: int, cor: Color, larg: float) -> void:
	var t := Tracado.new(); t.arco(c, r, de, ate, n, cor, larg); t.soltar(f)

## Rama de latão por trás dos discos: um arco para fora entre cada dois vizinhos, com uma folha no meio.
static func rama(f: FolhaSolta, botoes: Array, k: float) -> void:
	var p := []; var meio := Vector2.ZERO; var t := Tracado.new(); var folhas := []
	for n: String in RAMA: for b: Array in botoes: if b[0] == n: p.append(b); meio += b[1] / RAMA.size()
	for i in p.size():
		var a: Vector2 = p[i][1]; var b: Vector2 = p[(i + 1) % p.size()][1]
		if a.distance_to(b) > 260.0 * k: continue                     # quem mudou um botão de lugar não ganha um risco atravessado
		var fora := ((a + b) * 0.5 - meio).normalized(); var dobra := a.distance_to(b) * 0.24
		for lado: float in [1.0, 0.72]:
			var l := PackedVector2Array()
			for q in 17: l.append(a.lerp(b, q / 16.0) + fora * sin(q / 16.0 * PI) * dobra * lado)
			t.fio(l, 4.2 * maxf(k, 0.7), Color(0.05, 0.04, 0.05, 0.55 * lado))
			t.fio(l, 1.7 if lado == 1.0 else 1.1, Color(Arte.LATAO, 0.95 if lado == 1.0 else 0.5))
		folhas.append([(a + b) * 0.5 + fora * dobra, (b - a).angle() - 0.45])
	t.soltar(f)
	for q: Array in folhas:
		f.draw_set_transform(q[0], q[1])
		Arte.em(f, "r_folha", Vector2(9, -3) * k, 27 * k)
	f.draw_set_transform(Vector2.ZERO)

## O golpe forte acende o aro do botão conforme o dedo segura.
func _carga(f: FolhaSolta, c: Vector2, r: float, q: float) -> void:
	var cor := Color("#ffcf6a") if q < 1.0 else Color("#fff3c4")
	_anel(f, c, r, -PI / 2, -PI / 2 + TAU * q, 48, Color(cor, 0.35), 11.0 * _k)
	_anel(f, c, r, -PI / 2, -PI / 2 + TAU * q, 48, cor, 4.5 * _k)
