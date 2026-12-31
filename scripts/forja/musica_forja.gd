class_name MusicaForja
extends Node
## A música que nasce do trabalho: o laço base respira com o fole, e cada camada só entra
## quando o combo a merece. O andamento segue o Compasso, e o Compasso segue o som.

## camada: [combo para entrar, volume]
const CAMADAS := {"pulso": [0, 0.55], "fole": [0, 0.5], "ferro": [5, 0.24], "lira": [12, 0.36], "coro": [22, 0.36]}
const BPM := 92.0
## Nota de cada meia batida, em semitons: a melodia que o martelo toca.
const MELODIA := [0, 0, 3, 5, 7, 5, 3, 3, 5, 7, 10, 7, 12, 10, 7, 5]
const SUBIDA := [0, 3, 5, 7, 10, 12, 15, 17]

static var surdo := false         ## no roteiro de teste o relógio da tela manda, não o do som

var c: Compasso
var tom := 0                      ## o martelo de mercúrio canta deslocado
var _p: AudioStreamPlayer
var _s: AudioStreamSynchronized
var _vol := {}
var _calada := false
var leve := false                 ## modo leve: uma camada só, sem mistura sincronizada

func _ready() -> void:
	_s = AudioStreamSynchronized.new()
	_s.stream_count = CAMADAS.size()
	_p = AudioStreamPlayer.new()
	_p.bus = "Musica"
	add_child(_p)
	if leve:
		var u: AudioStreamWAV = load("res://recursos/sons/forja_pulso.wav").duplicate()
		u.loop_mode = AudioStreamWAV.LOOP_FORWARD
		u.loop_end = roundi(u.get_length() * u.mix_rate)
		_p.stream = u
		_p.volume_linear = CAMADAS.pulso[1]
		return
	for i in CAMADAS.size():
		var nome: String = CAMADAS.keys()[i]
		var w: AudioStreamWAV = load("res://recursos/sons/forja_%s.wav" % nome).duplicate()
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = roundi(w.get_length() * w.mix_rate)
		_s.set_sync_stream(i, w)
		_s.set_sync_stream_volume(i, -60.0)
		_vol[nome] = 0.0
	_p.stream = _s

func comecar(k: Compasso) -> void:
	c = k
	_calada = false
	_p.play(fposmod(c.batida, 8.0) * 60.0 / BPM)

func calar() -> void: _calada = true

func _process(delta: float) -> void:
	if c == null or not _p.playing: return
	_p.pitch_scale = c.bpm / BPM
	var soma := 0.0
	if leve:
		if _calada: _p.stop()
		return
	for i in CAMADAS.size():
		var nome: String = CAMADAS.keys()[i]
		var alvo: float = CAMADAS[nome][1] if c.combo >= int(CAMADAS[nome][0]) and not _calada else 0.0
		_vol[nome] = move_toward(_vol[nome], alvo, delta * (1.4 if _calada or alvo == 0.0 else 0.5))
		soma += _vol[nome]
		_s.set_sync_stream_volume(i, linear_to_db(maxf(_vol[nome], 0.001)))
	if _calada and soma < 0.01: _p.stop(); return
	if surdo or _calada: return
	# O ouvido manda: puxa o relógio devagar para onde o som realmente está.
	var ouvido := _p.get_playback_position() + AudioServer.get_time_since_last_mix() * _p.pitch_scale - AudioServer.get_output_latency()
	var dif := wrapf(ouvido * BPM / 60.0 - c.batida, -4.0, 4.0)
	c.batida += dif if absf(dif) > 0.5 else dif * minf(1.0, delta * 9.0)

## Golpe no tempo canta a melodia; fora, sai torto.
func golpe(r: Dictionary, forca: float) -> void:
	var k := pow(2.0, tom / 12.0) * (c.bpm / BPM)
	if r.j == Compasso.ERRO: Som.nota("forja_fora", randf_range(0.92, 1.06), 0.7)
	else: Som.nota("forja_perfeito" if r.j == Compasso.PERFEITO else "forja_bom", k * pow(2.0, MELODIA[r.nota] / 12.0), 0.62 if r.j == Compasso.PERFEITO else 0.55)
	Som.nota("forja_malho", lerpf(1.25, 0.85, forca), 0.25 + forca * 0.5)
