extends Node
## Camada de AÇÕES. O jogo inteiro pergunta "o jogador quer atacar?",
## nunca "o botão X foi apertado?". Para remapear ou levar para o PC,
## só este arquivo muda.

signal dispositivo_mudou(nome: String)

const ZONA_MORTA := 0.22

## acao: {pad: [botões], eixo: [[eixo, sinal]], tecla: [teclas], mouse: [botões], icone: {...}}
const MAPA := {
	"mover_frente": {"eixo": [[JOY_AXIS_LEFT_Y, -1.0]], "tecla": [KEY_W]},
	"mover_tras": {"eixo": [[JOY_AXIS_LEFT_Y, 1.0]], "tecla": [KEY_S]},
	"mover_esquerda": {"eixo": [[JOY_AXIS_LEFT_X, -1.0]], "tecla": [KEY_A]},
	"mover_direita": {"eixo": [[JOY_AXIS_LEFT_X, 1.0]], "tecla": [KEY_D]},
	"camera_cima": {"eixo": [[JOY_AXIS_RIGHT_Y, -1.0]], "tecla": [KEY_UP]},
	"camera_baixo": {"eixo": [[JOY_AXIS_RIGHT_Y, 1.0]], "tecla": [KEY_DOWN]},
	"camera_esquerda": {"eixo": [[JOY_AXIS_RIGHT_X, -1.0]], "tecla": [KEY_LEFT]},
	"camera_direita": {"eixo": [[JOY_AXIS_RIGHT_X, 1.0]], "tecla": [KEY_RIGHT]},
	"pular": {"pad": [JOY_BUTTON_A], "tecla": [KEY_SPACE], "nome": ["A", "Espaço", "Pular"]},
	"desviar": {"pad": [JOY_BUTTON_B], "tecla": [KEY_CTRL, KEY_C], "nome": ["B", "C", "Rolar"]},
	"atacar": {"eixo": [[JOY_AXIS_TRIGGER_RIGHT, 1.0]], "mouse": [MOUSE_BUTTON_LEFT], "tecla": [KEY_J], "nome": ["RT", "Clique", "Ataque"]},
	"atacar_forte": {"pad": [JOY_BUTTON_X], "mouse": [MOUSE_BUTTON_RIGHT], "tecla": [KEY_K], "nome": ["X", "Clique dir.", "Forte"]},
	"interagir": {"pad": [JOY_BUTTON_Y], "tecla": [KEY_E], "nome": ["Y", "E", "Usar"]},
	"aparar": {"eixo": [[JOY_AXIS_TRIGGER_LEFT, 1.0]], "tecla": [KEY_Q], "nome": ["LT", "Q", "Mirar ou aparar"]},
	"habilidade": {"pad": [JOY_BUTTON_LEFT_SHOULDER], "tecla": [KEY_F], "nome": ["LB", "F", "Poder (segure: trocar)"]},
	"correr": {"pad": [JOY_BUTTON_LEFT_STICK], "tecla": [KEY_SHIFT], "nome": ["L3", "Shift", "Correr"]},
	"agachar": {"pad": [JOY_BUTTON_RIGHT_STICK], "tecla": [KEY_Z], "nome": ["R3", "Z", "Agachar (correndo: deslizar)"]},
	"ver_vida": {"pad": [JOY_BUTTON_DPAD_UP], "tecla": [KEY_R], "nome": ["↑", "R", "Relógio da vida"]},
	"trocar_arma": {"pad": [JOY_BUTTON_DPAD_DOWN], "tecla": [KEY_1], "nome": ["↓", "1", "Armas (segure: roda)"]},
	"usar_pocao": {"pad": [JOY_BUTTON_DPAD_RIGHT], "tecla": [KEY_2], "nome": ["→", "2", "Consumível (segure: trocar)"]},
	"inventario": {"pad": [JOY_BUTTON_DPAD_LEFT], "tecla": [KEY_TAB, KEY_I], "nome": ["←", "Tab", "Bolsa"]},
	"travar_mira": {"pad": [JOY_BUTTON_RIGHT_SHOULDER], "mouse": [MOUSE_BUTTON_MIDDLE], "tecla": [KEY_T], "nome": ["RB", "T", "Mirar"]},
	"mapa": {"pad": [JOY_BUTTON_BACK], "tecla": [KEY_M], "nome": ["Select", "M", "Mapa"]},
	"pausar": {"pad": [JOY_BUTTON_START], "tecla": [KEY_ESCAPE], "nome": ["Start", "Esc", "Pausa"]},
}

var dispositivo := "teclado"          ## "controle", "toque" ou "teclado"
var arrasto_camera := Vector2.ZERO    ## acumulado por mouse/toque, consumido pela câmera
var direcao_toque := Vector2.ZERO     ## analógico virtual
var roda_aberta := false              ## com a roda aberta o analógico direito escolhe, não gira a câmera

## Navegação nos menus. O Godot não traz o controle ligado nestas ações em toda versão.
const MENU := {
	"ui_accept": {"pad": [JOY_BUTTON_A]},
	"ui_cancel": {"pad": [JOY_BUTTON_B]},
	"ui_up": {"pad": [JOY_BUTTON_DPAD_UP], "eixo": [[JOY_AXIS_LEFT_Y, -1.0]]},
	"ui_down": {"pad": [JOY_BUTTON_DPAD_DOWN], "eixo": [[JOY_AXIS_LEFT_Y, 1.0]]},
	"ui_left": {"pad": [JOY_BUTTON_DPAD_LEFT], "eixo": [[JOY_AXIS_LEFT_X, -1.0]]},
	"ui_right": {"pad": [JOY_BUTTON_DPAD_RIGHT], "eixo": [[JOY_AXIS_LEFT_X, 1.0]]},
}

## O que o jogador trocou: {ação: {"pad": [], "eixo": [], "tecla": [], "mouse": []}}. Só o que mudou.
var trocas := {}
var _gatilho := {}      ## o gatilho manda um evento a cada tremida: aqui fica de que lado ele estava
var _evento := 0
var _borda := 0         ## 1 desceu neste evento, -1 soltou, 0 só tremeu

const NOME_PAD := {JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y", JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB",
	JOY_BUTTON_LEFT_STICK: "L3", JOY_BUTTON_RIGHT_STICK: "R3", JOY_BUTTON_BACK: "Select", JOY_BUTTON_START: "Start", JOY_BUTTON_GUIDE: "Home",
	JOY_BUTTON_DPAD_UP: "↑", JOY_BUTTON_DPAD_DOWN: "↓", JOY_BUTTON_DPAD_LEFT: "←", JOY_BUTTON_DPAD_RIGHT: "→"}
const NOME_TECLA := {KEY_SPACE: "Espaço", KEY_ESCAPE: "Esc", KEY_ENTER: "Enter", KEY_SHIFT: "Shift", KEY_CTRL: "Ctrl", KEY_ALT: "Alt", KEY_TAB: "Tab", KEY_UP: "↑", KEY_DOWN: "↓", KEY_LEFT: "←", KEY_RIGHT: "→", KEY_BACKSPACE: "Apagar"}
const NOME_MOUSE := {MOUSE_BUTTON_LEFT: "Clique", MOUSE_BUTTON_RIGHT: "Clique dir.", MOUSE_BUTTON_MIDDLE: "Clique meio", MOUSE_BUTTON_WHEEL_UP: "Roda ↑", MOUSE_BUTTON_WHEEL_DOWN: "Roda ↓"}
const NOME_ANDAR := {"mover_frente": "Andar para a frente", "mover_tras": "Andar para trás", "mover_esquerda": "Andar para a esquerda", "mover_direita": "Andar para a direita"}

func _init() -> void: aplicar_mapa({})

## Correr no clique do analógico: um toque liga e fica ligado enquanto ele anda. Nos outros botões, é segurar.
var _corrida := false
func correndo() -> bool: return Input.is_action_pressed("correr") if dispositivo != "controle" or not _no_analogico() else _corrida
func parar_corrida() -> void: _corrida = false
func _no_analogico() -> bool: return entradas("correr").pad.any(func(b: int) -> bool: return b in [JOY_BUTTON_LEFT_STICK, JOY_BUTTON_RIGHT_STICK])

## Na 0.12 L3, R3 e RB trocaram de serviço. Troca antiga que mexia neles volta ao padrão novo; o resto fica.
static func migrar_mapa(t: Dictionary) -> Dictionary:
	var r := t.duplicate(true)
	for a: String in t:
		var pads: Array = t[a].get("pad", [])
		if a in ["correr", "agachar", "travar_mira"] or pads.any(func(b: int) -> bool: return b in [JOY_BUTTON_LEFT_STICK, JOY_BUTTON_RIGHT_STICK, JOY_BUTTON_RIGHT_SHOULDER]):
			r[a].erase("pad"); r[a].erase("eixo")
			if r[a].is_empty(): r.erase(a)
	# Sobrou botão repetido? Então o controle inteiro volta ao padrão, e o teclado fica como estava.
	var vistos := []
	for a: String in MAPA:
		for k: String in ["pad", "eixo"]:
			for x: Variant in (r[a][k] if r.has(a) and r[a].has(k) else MAPA[a].get(k, [])):
				if [k, x] in vistos:
					for b: String in r.keys(): r[b].erase("pad"); r[b].erase("eixo")
					return r
				vistos.append([k, x])
	return r

## Refaz as ações do jogo com as trocas do jogador por cima do padrão.
func aplicar_mapa(t: Dictionary) -> void:
	trocas = t
	for acao: String in MAPA:
		if InputMap.has_action(acao): InputMap.action_erase_events(acao)
		_registrar(acao, entradas(acao))
	for acao: String in MENU:
		_registrar(acao, MENU[acao])

## Tudo que aperta esta ação agora, com as quatro listas sempre presentes.
func entradas(acao: String) -> Dictionary:
	var r := {}
	for k: String in ["pad", "eixo", "tecla", "mouse"]:
		r[k] = (trocas[acao][k] if trocas.has(acao) and trocas[acao].has(k) else MAPA[acao].get(k, [])).duplicate(true)
	return r

## Põe um botão novo numa ação. Se outra ação já usava esse botão, ela fica com o antigo desta:
## nada fica repetido nem sem botão. Devolve a ação que trocou, "" se ninguém usava, ou "!ação" se não deu.
func mapear(acao: String, tipo: String, valor: Variant) -> String:
	var eu := entradas(acao)
	if valor in eu[tipo] and eu[tipo].size() == 1: return ""
	var grupo: Array = ["pad", "eixo"] if tipo in ["pad", "eixo"] else [tipo]
	var par: Array = ["pad", "eixo"] if tipo in ["pad", "eixo"] else ["tecla", "mouse"]
	var outro := ""
	for a: String in MAPA:
		if a == acao or not valor in entradas(a)[tipo]: continue
		outro = a
		var e := entradas(a)
		e[tipo].erase(valor)
		if e[par[0]].is_empty() and e[par[1]].is_empty():
			for g: String in grupo: e[g] = eu[g].filter(func(x: Variant) -> bool: return not (g == tipo and x == valor))
			if e[par[0]].is_empty() and e[par[1]].is_empty(): return "!" + a
		trocas[a] = e
	for g: String in grupo: eu[g] = [valor] if g == tipo else []
	trocas[acao] = eu
	aplicar_mapa(trocas)
	return outro

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	if DisplayServer.is_touchscreen_available():
		dispositivo = "toque"
	if not Input.get_connected_joypads().is_empty():
		dispositivo = "controle"

## Apertou agora? Botão, tecla e mouse valem uma vez; gatilho só na descida.
func apertou(e: InputEvent, acao: String) -> bool: return not e.is_echo() and e.is_action_pressed(acao) and (not e is InputEventJoypadMotion or _tremida(e) == 1)
func soltou(e: InputEvent, acao: String) -> bool: return e.is_action_released(acao) and (not e is InputEventJoypadMotion or _tremida(e) == -1)

func _tremida(e: InputEventJoypadMotion) -> int:
	if e.get_instance_id() != _evento:
		_evento = e.get_instance_id()
		var antes: bool = _gatilho.get(e.axis, false)
		var agora := absf(e.axis_value) > (0.25 if antes else 0.40)
		_gatilho[e.axis] = agora
		_borda = int(agora) - int(antes)
	return _borda

## Trocar de página nos menus: LB e RB, ou Q e Shift. -1, 0 ou 1.
func pagina(e: InputEvent) -> int:
	if e is InputEventJoypadButton: return 0 if not e.pressed else -1 if e.button_index == JOY_BUTTON_LEFT_SHOULDER else 1 if e.button_index == JOY_BUTTON_RIGHT_SHOULDER else 0
	return 0 if not e is InputEventKey or e.is_echo() else -1 if e.is_action_pressed("aparar") else 1 if e.is_action_pressed("correr") else 0
func nome_pagina(lado: int) -> String: return (["LB", "RB"] if dispositivo == "controle" else [icone("aparar"), icone("correr")])[0 if lado < 0 else 1]

## Fecha um menu. O direcional anda nos menus, então a bolsa no direcional não os fecha.
func fecha(e: InputEvent) -> bool: return e.is_action_pressed("ui_cancel") or e.is_action_pressed("pausar") or e.is_action_pressed("inventario") and not e is InputEventJoypadButton

func _por(acao: String, e: InputEvent) -> void:
	if not InputMap.action_has_event(acao, e):
		InputMap.action_add_event(acao, e)

func _registrar(acao: String, m: Dictionary) -> void:
	if not InputMap.has_action(acao):
		InputMap.add_action(acao, ZONA_MORTA)
	for b: int in m.get("pad", []):
		var e := InputEventJoypadButton.new()
		e.button_index = b as JoyButton
		e.device = -1
		_por(acao, e)
	for par: Array in m.get("eixo", []):
		var e := InputEventJoypadMotion.new()
		e.axis = int(par[0]) as JoyAxis
		e.axis_value = par[1]
		e.device = -1
		_por(acao, e)
	for t: int in m.get("tecla", []):
		var e := InputEventKey.new()
		e.physical_keycode = t as Key
		_por(acao, e)
	for b: int in m.get("mouse", []):
		var e := InputEventMouseButton.new()
		e.button_index = b as MouseButton
		_por(acao, e)

func _input(e: InputEvent) -> void:
	if e is InputEventJoypadMotion: _tremida(e)
	if e is InputEventJoypadButton and e.pressed and e.is_action("correr"): _corrida = not _corrida
	var novo := dispositivo
	if e is InputEventJoypadButton or (e is InputEventJoypadMotion and absf(e.axis_value) > 0.4):
		novo = "controle"
	elif e is InputEventScreenTouch or e is InputEventScreenDrag:
		novo = "toque"
	elif e is InputEventKey:
		novo = "teclado"
	elif (e is InputEventMouseButton or e is InputEventMouseMotion) and e.device != InputEvent.DEVICE_ID_EMULATION:
		if dispositivo != "controle" or e is InputEventMouseButton:
			novo = "teclado"
		if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			arrasto_camera += e.relative * 0.0032
	trocar(novo)

func trocar(novo: String) -> void:
	if novo == dispositivo: return
	dispositivo = novo
	dispositivo_mudou.emit(novo)

## Direção de andar, já com zona morta radial. x = direita, y = trás.
func direcao() -> Vector2:
	if direcao_toque != Vector2.ZERO:
		return direcao_toque
	return Input.get_vector("mover_esquerda", "mover_direita", "mover_frente", "mover_tras", ZONA_MORTA)

## Quanto girar a câmera neste quadro (radianos).
func camera(delta: float) -> Vector2:
	if roda_aberta: return Vector2.ZERO
	var v := Input.get_vector("camera_esquerda", "camera_direita", "camera_cima", "camera_baixo", 0.15)
	var r := v * v.length() * 3.4 * delta + arrasto_camera
	arrasto_camera = Vector2.ZERO
	return r * float(Jogo.opcoes.sensibilidade)

## Nome do botão no dispositivo que está na mão do jogador agora.
func icone(acao: String) -> String:
	return nome_em(acao, dispositivo)

func nome_em(acao: String, disp: String) -> String:
	var n: Array = MAPA[acao].get("nome", [NOME_ANDAR.get(acao, acao), "", NOME_ANDAR.get(acao, acao)])
	if disp == "toque": return n[2]
	if not trocas.has(acao) and n[1] != "": return n[0 if disp == "controle" else 1]
	var l := nomes_de(acao, disp)
	return l[0] if not l.is_empty() else "?"

## Todos os botões da ação naquele aparelho, por extenso.
func nomes_de(acao: String, disp: String) -> PackedStringArray:
	var e := entradas(acao); var l := PackedStringArray()
	if disp == "controle":
		for b: int in e.pad: l.append(NOME_PAD.get(b, "Botão %d" % b))
		for x: Array in e.eixo: l.append({JOY_AXIS_TRIGGER_RIGHT: "RT", JOY_AXIS_TRIGGER_LEFT: "LT"}.get(int(x[0]), "Analógico"))
	else:
		for b: int in e.mouse: l.append(NOME_MOUSE.get(b, "Mouse %d" % b))
		for t: int in e.tecla: l.append(NOME_TECLA.get(t, OS.get_keycode_string(t)))
	return l

func vibrar(forca: float, tempo: float) -> void:
	forca *= float(Jogo.opcoes.vibracao)
	if forca <= 0.01: return
	if dispositivo == "controle":
		Input.start_joy_vibration(0, forca * 0.6, forca, tempo)
	elif dispositivo == "toque":
		Input.vibrate_handheld(int(tempo * 1000.0 * clampf(forca, 0.15, 1.0)))
