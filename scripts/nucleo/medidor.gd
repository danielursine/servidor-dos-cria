class_name Medidor
extends Node
## O "Automático": mede quanto cada quadro demora de verdade e troca de degrau.
## Desce depois de duas janelas ruins seguidas; sobe só depois de muito tempo folgado e, se a subida
## não segurar, espera cada vez mais antes de tentar de novo. Assim nunca fica piscando entre dois níveis.

const JANELA := 1.5            ## segundos de cada medida
const FOLGA := 1.13            ## quadro 13% mais longo que o alvo conta como lento
const DESCANSO := 1.2          ## depois de trocar, espera a poeira baixar

var fps := 0.0
var _antes := 0
var _soma := 0.0
var _n := 0
var _ruins := 0
var _bom := 0.0
var _espera := 45.0
var _parado := 2.0
var _subiu := 999.0

func _ready() -> void: process_mode = PROCESS_MODE_ALWAYS

func _process(_d: float) -> void:
	var agora := Time.get_ticks_usec()
	var s := (agora - _antes) / 1000000.0
	_antes = agora
	# Carregamento, troca de tela ou volta do segundo plano não é o ritmo do jogo.
	if s <= 0.0 or s > 0.25: return
	var medindo := is_instance_valid(Jogo.jogador) and not get_tree().paused
	var novo := passo(s, float(Jogo.opcoes.fps), int(Jogo.opcoes.degrau), medindo and int(Jogo.opcoes.qualidade) == Ajustes.AUTOMATICO)
	if novo != int(Jogo.opcoes.degrau):
		Jogo.opcoes.degrau = novo
		Jogo.gravar_opcoes()

## Um quadro de s segundos. Devolve o degrau que deve valer agora.
func passo(s: float, alvo: float, degrau: int, manda: bool) -> int:
	_soma += s; _n += 1
	if _soma < JANELA: return degrau
	var medio := _soma / _n
	var durou := _soma
	fps = 1.0 / medio
	_soma = 0.0; _n = 0
	if not manda:
		_ruins = 0; _bom = 0.0
		return degrau
	if _parado > 0.0:
		_parado -= durou
		return degrau
	_subiu += durou
	if medio > FOLGA / alvo:
		_bom = 0.0
		_ruins += 1
		if _ruins < 2 or degrau >= Ajustes.DEGRAUS.size() - 1: return degrau
		_ruins = 0
		_parado = DESCANSO
		if _subiu < 25.0: _espera = minf(_espera * 2.0, 900.0)     # a subida não segurou
		_subiu = 999.0
		return degrau + 1
	_ruins = 0
	_bom += durou
	if degrau > 0 and _bom >= _espera:
		_bom = 0.0; _subiu = 0.0; _parado = DESCANSO
		return degrau - 1
	return degrau
