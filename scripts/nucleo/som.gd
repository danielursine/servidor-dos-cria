extends Node
## Efeitos sonoros. Quem tem gravação em recursos/sons/sfx toca a gravação, sorteando entre as variações; o resto é
## sintetizado na hora. Para trocar um som, troque o arquivo NOME_1.ogg (e _2, _3...) de mesmo nome.

const HZ := 22050
## Amostras além do fim. O motor lê a amostra seguinte para suavizar, inclusive na última: sem esta
## folga ele lê fora do bloco. No Android, som com mais de 64 KB fica encostado em memória proibida
## e essa leitura fecha o jogo (era o que derrubava a forja no laço do fogo).
const FOLGA := 32
var _banco := {}
var _vozes: Array[AudioStreamPlayer] = []
var _i := 0
var _lacos := {}
var trilha: Trilha
var _vozes3d: Array[AudioStreamPlayer3D] = []
var _i3 := 0
var _quantas := {}            ## nome -> quantas variações gravadas (0 = sintetizado)
var _ultima := {}             ## nome -> variação que acabou de tocar, para não repetir
var _quando := {}             ## nome -> instante, para o mesmo som não empilhar no mesmo quadro
const JUNTO := 28             ## ms
var trocado := false          ## cabeça de esporo: metade dos sons sai errada
const TROCA := ["garrafa", "duende_ri", "gota", "copo", "rolha", "moeda", "passaro"]

## Nome antigo do jogo -> gravação que o substitui.
const GRAVADO := {"passo": "passo_grama", "vento": "corte_leve", "vento_forte": "corte_pesado", "metal": "bloqueio", "metal_frio": "martelo_duro",
	"metal_mole": "martelo_macio", "corda": "arco", "racha": "trinca", "chiado": "fumaca"}

## nome: [duração, freq inicial, freq final, ruído 0-1, decaimento, harmônicos, volume]
const RECEITAS := {
	"passo": [0.09, 120, 60, 0.8, 9.0, 1, 0.18], "pulo": [0.16, 220, 420, 0.25, 6.0, 1, 0.25],
	"rolar": [0.28, 160, 80, 0.85, 5.0, 1, 0.3], "vento": [0.20, 700, 260, 0.9, 6.0, 1, 0.3],
	"vento_forte": [0.34, 500, 140, 0.9, 5.0, 1, 0.45], "acerto": [0.18, 210, 70, 0.55, 9.0, 2, 0.6],
	"acerto_forte": [0.32, 150, 45, 0.6, 7.0, 2, 0.8], "metal": [0.7, 1250, 1210, 0.06, 5.5, 4, 0.5],
	"metal_frio": [0.35, 2100, 2050, 0.12, 9.0, 4, 0.45], "metal_mole": [0.25, 420, 330, 0.2, 9.0, 3, 0.5],
	"aparar": [0.8, 1900, 1880, 0.05, 4.5, 4, 0.6], "dano": [0.28, 240, 90, 0.4, 7.0, 2, 0.6],
	"madeira": [0.16, 320, 180, 0.45, 12.0, 2, 0.5], "pedra": [0.2, 900, 500, 0.5, 11.0, 3, 0.45],
	"arvore_cai": [0.9, 180, 40, 0.8, 3.0, 2, 0.6], "pegar": [0.16, 620, 940, 0.0, 9.0, 2, 0.25],
	"menu": [0.06, 700, 640, 0.0, 20.0, 1, 0.15], "ok": [0.14, 560, 840, 0.0, 10.0, 2, 0.22],
	"nao": [0.2, 260, 180, 0.05, 8.0, 2, 0.25], "conquista": [1.3, 523, 1046, 0.0, 2.6, 3, 0.45],
	"revelar": [1.6, 392, 784, 0.02, 2.0, 4, 0.45], "racha": [0.4, 1600, 200, 0.75, 8.0, 3, 0.7],
	"chiado": [1.5, 3000, 900, 1.0, 2.2, 1, 0.5], "explode": [0.9, 110, 30, 0.85, 4.0, 2, 0.9],
	"aviso": [0.45, 340, 760, 0.1, 3.5, 3, 0.55], "dodo": [0.35, 520, 300, 0.1, 5.0, 3, 0.4],
	"javali": [0.35, 130, 90, 0.5, 5.0, 3, 0.5], "silvo": [0.8, 4200, 2600, 1.0, 2.5, 1, 0.4],
	"rugido": [1.4, 120, 55, 0.5, 2.0, 4, 0.9], "magia": [0.5, 440, 1320, 0.1, 5.0, 3, 0.35],
	"cura": [0.8, 523, 784, 0.0, 3.5, 3, 0.3], "moeda": [0.35, 1760, 2093, 0.0, 8.0, 3, 0.3],
	"relogio": [0.05, 2400, 1800, 0.3, 40.0, 2, 0.35], "sono": [1.0, 600, 300, 0.0, 3.0, 2, 0.3],
	"corda": [0.3, 220, 200, 0.1, 9.0, 4, 0.45], "machado": [0.22, 170, 70, 0.35, 10.0, 3, 0.75], "picareta": [0.30, 1500, 1320, 0.22, 11.0, 4, 0.5],
	"tronco_chao": [0.7, 90, 28, 0.75, 5.0, 2, 0.95], "folhas": [0.45, 2600, 1200, 1.0, 5.0, 1, 0.22], "errado": [0.18, 700, 640, 0.15, 14.0, 3, 0.35],
	"carga": [0.75, 150, 620, 0.12, 0.6, 3, 0.26], "carga_cheia": [0.45, 1180, 1190, 0.0, 6.0, 4, 0.34], "corte": [0.16, 1800, 420, 0.7, 12.0, 2, 0.4],
	"respingo": [0.24, 300, 620, 0.55, 9.0, 1, 0.45], "roda": [0.18, 240, 420, 0.35, 8.0, 2, 0.25], "roda_passo": [0.04, 1300, 1150, 0.2, 30.0, 2, 0.16],
	"estrondo": [0.6, 105, 30, 0.7, 6.0, 2, 1.0], "trovao": [0.6, 1500, 70, 0.88, 7.0, 3, 0.65], "visgo": [0.42, 280, 85, 0.4, 7.0, 2, 0.55], "sino": [1.3, 1046, 1044, 0.0, 3.0, 4, 0.34],
	"guincho": [0.75, 4200, 2300, 0.22, 3.4, 4, 0.42], "asa": [0.17, 210, 90, 0.92, 9.0, 1, 0.30], "succao": [0.42, 260, 1050, 0.45, 5.0, 2, 0.22],
	"serra": [0.13, 320, 260, 0.75, 9.0, 2, 0.4],
	"grito": [0.34, 430, 300, 0.10, 4.5, 5, 0.34], "grito_crianca": [0.55, 920, 760, 0.06, 2.6, 4, 0.34],
	"tecla": [0.03, 900, 900, 0.2, 40.0, 1, 0.1],
}

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	_canais()
	for i in 16:
		var v := AudioStreamPlayer.new()
		v.bus = "Efeitos"
		add_child(v)
		_vozes.append(v)
	for i in 10:
		var v := AudioStreamPlayer3D.new()
		# O volume já vem da distância em em(): aqui só interessa de que lado o som está.
		v.bus = "Efeitos"; v.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED; v.panning_strength = 0.7
		add_child(v)
		_vozes3d.append(v)
	trilha = Trilha.new()
	add_child(trilha)

## Música, Ambiente (a rua, que a parede abafa), Dentro (o que soa na sala) e Efeitos. No fim, um limite que não deixa estourar.
func _canais() -> void:
	for n: String in ["Musica", "Ambiente", "Dentro", "Efeitos"]:
		if AudioServer.get_bus_index(n) >= 0: continue
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, n)
		AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
	var l := AudioEffectHardLimiter.new()
	l.ceiling_db = -0.8
	AudioServer.add_bus_effect(0, l)

## Volumes das opções. Chamado quando o jogador mexe numa barra.
func regular(o: Dictionary) -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(float(o.volume), 0.0001)))
	AudioServer.set_bus_mute(0, bool(o.mudo))
	for q: Array in [["Musica", "vol_musica", 0.75], ["Ambiente", "vol_ambiente", 1.0], ["Dentro", "vol_ambiente", 1.0], ["Efeitos", "vol_efeitos", 1.0]]:
		AudioServer.set_bus_volume_db(AudioServer.get_bus_index(q[0]), linear_to_db(maxf(float(o[q[1]]) * float(q[2]), 0.0001)))

func calar(sim: bool) -> void:
	Jogo.opcoes.mudo = sim
	Jogo.gravar_opcoes()

## No teclado, N cala e devolve o som na hora.
func _unhandled_key_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_N and Jogo.slot >= 0: calar(not Jogo.opcoes.mudo)

## A gravação de um nome, sem repetir a última. Sem gravação, a síntese; sem nada, null.
func _fonte(nome: String) -> AudioStream:
	if trocado and not nome in ["menu", "ok", "voltar", "nao", "coracao"] and randf() < 0.55: nome = TROCA.pick_random()
	var g: String = nome if _variacoes(nome) > 0 else GRAVADO.get(nome, nome)
	var n := _variacoes(g)
	if n > 0:
		var k := randi() % n
		if n > 1 and k == int(_ultima.get(g, -1)): k = (k + 1) % n
		_ultima[g] = k
		var c := "%s_%d" % [g, k + 1]
		if not _banco.has(c): _banco[c] = load(GRAVACAO % [g, k + 1])
		return _banco[c]
	if not RECEITAS.has(nome): return null
	if not _banco.has(nome): _banco[nome] = _sintetizar(RECEITAS[nome], false)
	return _banco[nome]

const GRAVACAO := "res://recursos/sons/sfx/%s_%d.ogg"
func _variacoes(g: String) -> int:
	if not _quantas.has(g):
		var n := 0
		while ResourceLoader.exists(GRAVACAO % [g, n + 1]): n += 1
		_quantas[g] = n
	return _quantas[g]

func _pode(nome: String) -> bool:
	var t := Time.get_ticks_msec()
	if t - int(_quando.get(nome, -1000)) < JUNTO: return false
	_quando[nome] = t
	return true

## Som de cogumelo: tudo abafa e ondula. Os efeitos ficam desligados o resto do tempo.
var _onda: AudioEffectChorus
var _abafa: AudioEffectLowPassFilter
func sonho(k: float) -> void:
	if _abafa == null:
		if k <= 0.0: return
		_onda = AudioEffectChorus.new()
		_onda.voice_count = 2
		_abafa = AudioEffectLowPassFilter.new()
		AudioServer.add_bus_effect(0, _onda, 0); AudioServer.add_bus_effect(0, _abafa, 1)      # antes do limite, que é sempre o último
	for i in 2: AudioServer.set_bus_effect_enabled(0, i, k > 0.01)
	_onda.wet = 0.55 * k
	for i in 2:
		_onda.set_voice_depth_ms(i, 3.0 + 9.0 * k)
		_onda.set_voice_rate_hz(i, 0.6 + 0.5 * i)
	_abafa.cutoff_hz = lerpf(18000.0, 1500.0, k)

func tocar(nome: String, tom := 1.0, volume := 1.0) -> void:
	if not _pode(nome): return
	var st := _fonte(nome)
	if st == null: return
	var v := _vozes[_i]
	_i = (_i + 1) % _vozes.size()
	v.stream = st
	v.pitch_scale = clampf(tom * randf_range(0.95, 1.05), 0.2, 4.0)
	v.volume_db = linear_to_db(clampf(volume * randf_range(0.88, 1.0), 0.001, 2.0))
	v.play()

## Som gravado em recursos/sons, na afinação exata pedida (tocar() desafina de propósito).
func nota(nome: String, tom := 1.0, volume := 1.0) -> void:
	if not _banco.has(nome): _banco[nome] = load("res://recursos/sons/%s.wav" % nome)
	var v := _vozes[_i]
	_i = (_i + 1) % _vozes.size()
	v.stream = _banco[nome]
	v.pitch_scale = clampf(tom, 0.2, 4.0)
	v.volume_db = linear_to_db(clampf(volume, 0.001, 2.0))
	v.play()

## Toca num ponto do mundo: o volume cai com a distância e o lado vem de onde ele está.
func em(nome: String, pos: Vector3, tom := 1.0) -> void:
	if is_instance_valid(Jogo.jogador):
		var dist := Jogo.jogador.global_position.distance_to(pos)
		if dist < 34.0:
			if not _pode(nome): return
			var st := _fonte(nome)
			if st == null: return
			var v := _vozes3d[_i3]
			_i3 = (_i3 + 1) % _vozes3d.size()
			v.stream = st; v.global_position = pos
			v.pitch_scale = clampf(tom * randf_range(0.95, 1.05), 0.2, 4.0)
			v.volume_db = linear_to_db(clampf((1.0 - dist / 34.0) * randf_range(0.88, 1.0), 0.001, 1.0))
			v.play()

## Som contínuo (fogo, fole). volume 0 desliga.
func laco(nome: String, volume: float, tom := 1.0) -> void:
	if not _lacos.has(nome):
		if volume <= 0.0:
			return
		var p := AudioStreamPlayer.new()
		p.stream = trilha._laco("fogueira") if nome == "fogo" else null
		if p.stream == null: p.stream = _sintetizar([1.6, 90, 90, 0.97, 0.0, 1, 0.5], true)
		p.bus = "Efeitos"
		add_child(p)
		_lacos[nome] = p
	var v: AudioStreamPlayer = _lacos[nome]
	if volume <= 0.0:
		v.stop()
		return
	v.volume_db = linear_to_db(volume)
	v.pitch_scale = clampf(tom, 0.2, 4.0)
	if not v.playing:
		v.play()

func _sintetizar(r: Array, em_laco: bool) -> AudioStreamWAV:
	var n := int(float(r[0]) * HZ)
	var bytes := PackedByteArray()
	bytes.resize((n + FOLGA) * 2)
	var fase := 0.0
	var grave := 0.0
	for i in n:
		var t := float(i) / n
		fase += TAU * lerpf(r[1], r[2], t) / HZ
		var s := 0.0
		for h in int(r[5]):
			s += sin(fase * (1.0 + h * 1.51)) / (1.0 + h * 1.4)
		grave = lerpf(grave, randf_range(-1, 1), 0.35)
		s = lerpf(s * 0.7, grave * 1.6, r[3])
		var env := exp(-float(r[4]) * t * float(r[0]) * 1.6) * minf(1.0, i / 60.0) * minf(1.0, (n - i) / 200.0)
		if em_laco:
			env = minf(1.0, minf(i / 800.0, (n - i) / 800.0))
		bytes.encode_s16(i * 2, int(clampf(s * env * float(r[6]), -1, 1) * 32000))
	# No laço a folga repete o começo, para a emenda não estalar; fora dele é silêncio.
	for i in FOLGA: bytes.encode_s16((n + i) * 2, bytes.decode_s16(i * 2) if em_laco else 0)
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = HZ
	w.data = bytes
	if em_laco:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_end = n
	return w
