class_name EfeitosTela
extends CanvasLayer
## Pulso de aberração nas pancadas e o sonho do cogumelo. Fica entre o mundo e o HUD.

var _folha: ColorRect
var _agua: ColorRect          ## o verde de quem mergulhou
var _pulso := 0.0
var _sonho := 0.0
var _resta := 0.0              ## segundos de cogumelo
var _t := 0.0
var _som_antes := 0.0
var _rosa := 0.0               ## veneno romântico
var _troca := 0.0              ## esporo: cores trocadas

func _ready() -> void:
	layer = 5
	process_mode = PROCESS_MODE_PAUSABLE
	_folha = ColorRect.new()
	_folha.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_folha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_folha.material = Ambiente._mat("tela")
	_folha.visible = false
	add_child(_folha)
	_agua = ColorRect.new(); _agua.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); _agua.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_agua.material = Ambiente._mat("submerso"); _agua.visible = false
	add_child(_agua)

func molhar(sim: bool) -> void: if _agua.visible != sim: _agua.visible = sim
func pulso(f: float) -> void: _pulso = maxf(_pulso, clampf(f, 0.0, 1.0))
func sonhar(segundos: float) -> void: _resta = maxf(_resta, segundos)
func acordar() -> void: _resta = minf(_resta, 0.8)
func sonhando() -> float: return _sonho
func conferir() -> void: if Ajustes.tela("aberracao") <= 0.0: _pulso = 0.0

func _process(d: float) -> void:
	_t += d
	_pulso = maxf(0.0, _pulso - d * 3.6)
	_resta = maxf(0.0, _resta - d)
	_sonho = move_toward(_sonho, 1.0 if _resta > 1.2 else 0.0, d * 0.7)
	var a := _pulso * _pulso * Ajustes.tela("aberracao")
	var s := smoothstep(0.0, 1.0, _sonho) * Ajustes.tela("sonho")
	if s != _som_antes: _som_antes = s; Som.sonho(s)
	var es: Estados = Jogo.jogador.estados if is_instance_valid(Jogo.jogador) else null
	var liga := Ajustes.tela("sonho")
	_rosa = move_toward(_rosa, 1.0 if es and es.tem("enamorado") else 0.0, d * 2.5)
	_troca = move_toward(_troca, 1.0 if es and es.tem("zonzo") else 0.0, d * 3.0)
	Som.trocado = _troca > 0.5
	var b := Brisa.forca() * liga
	_folha.visible = a > 0.01 or s > 0.01 or _rosa * liga > 0.01 or _troca * liga > 0.01 or b > 0.01
	if not _folha.visible: return
	_folha.material.set_shader_parameter("aberra", a)
	_folha.material.set_shader_parameter("sonho", s)
	_folha.material.set_shader_parameter("t", _t)
	_folha.material.set_shader_parameter("rosa", _rosa * liga)
	_folha.material.set_shader_parameter("troca", _troca * liga)
	_folha.material.set_shader_parameter("brisa", b)
