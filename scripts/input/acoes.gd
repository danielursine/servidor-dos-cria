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
	"atacar": {"pad": [JOY_BUTTON_X], "mouse": [MOUSE_BUTTON_LEFT], "tecla": [KEY_J], "nome": ["X", "Clique", "Ataque"]},
	"interagir": {"pad": [JOY_BUTTON_Y], "tecla": [KEY_E], "nome": ["Y", "E", "Usar"]},
	"correr": {"pad": [JOY_BUTTON_RIGHT_SHOULDER], "tecla": [KEY_SHIFT], "nome": ["RB", "Shift", "Correr"]},
	"aparar": {"pad": [JOY_BUTTON_LEFT_SHOULDER], "tecla": [KEY_Q], "nome": ["LB", "Q", "Aparar"]},
	"atacar_forte": {"eixo": [[JOY_AXIS_TRIGGER_RIGHT, 1.0]], "mouse": [MOUSE_BUTTON_RIGHT], "tecla": [KEY_K], "nome": ["RT", "Clique dir.", "Forte"]},
	"habilidade": {"eixo": [[JOY_AXIS_TRIGGER_LEFT, 1.0]], "tecla": [KEY_F], "nome": ["LT", "F", "Poder"]},
	"ver_vida": {"pad": [JOY_BUTTON_DPAD_UP], "tecla": [KEY_R], "nome": ["↑", "R", "Relógio"]},
	"trocar_arma": {"pad": [JOY_BUTTON_DPAD_LEFT], "tecla": [KEY_1], "nome": ["←", "1", "Itens (segure)"]},
	"trocar_magia": {"pad": [JOY_BUTTON_DPAD_RIGHT], "tecla": [KEY_2], "nome": ["→", "2", "Especial"]},
	"usar_pocao": {"pad": [JOY_BUTTON_DPAD_DOWN], "tecla": [KEY_3], "nome": ["↓", "3", "Poção"]},
	"travar_mira": {"pad": [JOY_BUTTON_RIGHT_STICK], "mouse": [MOUSE_BUTTON_MIDDLE], "tecla": [KEY_T], "nome": ["R3", "T", "Mirar"]},
	"inventario": {"pad": [JOY_BUTTON_BACK], "tecla": [KEY_TAB, KEY_I], "nome": ["Select", "Tab", "Diário"]},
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

func _init() -> void:
	for acao: String in MAPA:
		_registrar(acao, MAPA[acao])
	for acao: String in MENU:
		_registrar(acao, MENU[acao])

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	if DisplayServer.is_touchscreen_available():
		dispositivo = "toque"
	if not Input.get_connected_joypads().is_empty():
		dispositivo = "controle"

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
	var n: Array = MAPA[acao].get("nome", [acao, acao, acao])
	return n[{"controle": 0, "teclado": 1, "toque": 2}[dispositivo]]

func vibrar(forca: float, tempo: float) -> void:
	if not Jogo.opcoes.vibrar:
		return
	if dispositivo == "controle":
		Input.start_joy_vibration(0, forca * 0.6, forca, tempo)
	elif dispositivo == "toque":
		Input.vibrate_handheld(int(tempo * 1000.0 * clampf(forca, 0.2, 1.0)))
