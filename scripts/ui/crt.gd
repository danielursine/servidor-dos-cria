class_name Crt
extends CanvasLayer
## A TV antiga: linha de varredura, cor cheia, brilho quente, grão, cor que escapa na beirada, pixel e pontilhado de PS1.
## Fica entre o mundo e tudo que se lê: HUD, bolsa, ficha e menu nunca passam por ela. Desligada, o nó some e não custa nada.

const NOMES := ["desligada", "leve", "média", "forte"]
## linha, grão, escape de cor (em pixels), saturação, brilho quente, vinheta, pixel (linhas da imagem; 0 = nítida), pontilhado
const NIVEL := [{}, {"linha": 0.10, "grao": 0.012, "escapa": 0.0, "satura": 1.10, "quente": 0.0, "canto": 0.14, "linhas": 0.0, "ponto": 0.35},
	{"linha": 0.18, "grao": 0.022, "escapa": 0.9, "satura": 1.18, "quente": 0.30, "canto": 0.24, "linhas": 540.0, "ponto": 0.75},
	{"linha": 0.28, "grao": 0.035, "escapa": 1.7, "satura": 1.26, "quente": 0.48, "canto": 0.34, "linhas": 360.0, "ponto": 1.0}]
var _folha: ColorRect
var _agora := -1

func _ready() -> void:
	layer = 4
	_folha = ColorRect.new(); _folha.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); _folha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_folha.material = Ambiente._mat("crt"); add_child(_folha)

## O nível que vale: o Automático desliga a TV quando o aparelho está sofrendo.
static func nivel() -> int:
	if not Jogo.opcoes.efeitos_tela: return 0
	if int(Jogo.opcoes.qualidade) == Ajustes.AUTOMATICO and int(Jogo.opcoes.degrau) >= 3: return 0
	return clampi(int(Jogo.opcoes.crt), 0, 3)

func _process(_delta: float) -> void:
	var n := Crt.nivel(); var chave := n * 2 + int(bool(Jogo.opcoes.crt_curva))
	if chave == _agora: return
	_agora = chave; visible = n > 0
	if n == 0: return
	for k: String in NIVEL[n]: _folha.material.set_shader_parameter(k, NIVEL[n][k])
	_folha.material.set_shader_parameter("curva", 0.022 if Jogo.opcoes.crt_curva else 0.0)
