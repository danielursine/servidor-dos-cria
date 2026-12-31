class_name GavetaDeFrascos
extends Control
## O botão único de consumível. Toque curto usa o que está à mão; segurar ou arrastar abre a meia-lua, e nela só se
## troca o que vai para o botão. Nada se gasta por engano. Com ela aberta o tempo anda devagar, como na roda de armas.

const SEGURAR := 0.20
const CASAS := [Vector2(-50, -84), Vector2(-83, -54), Vector2(-100, -13), Vector2(-98, 32), Vector2(-73, 71), Vector2(-31, 95)]
const ORDEM := ["cura", "mana", "oleo_ardente", "explosivo", "veneno", "bumerangue", "glandula", "mel", "fada"]
const RAIO := 36.0

var aberta := false
var escolha := -1
var _a := 0.0
var _t := 0.0
var _passo := 0.0
var _solta := 0.0          ## aberta sem dedo: espera um toque numa casa e depois fecha sozinha
var _rato := 0.0
var _bate := 0.0           ## o botão pula quando se usa
var _folha: FolhaSolta

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	_folha = FolhaSolta.nova(self, _pintar)

func redesenhar() -> void: _folha.queue_redraw()

func centro() -> Vector2:
	var b := Arte.seguro(self)
	return Vector2(size.x - 62.0 - b.z, 318.0 + b.y)
func casa(i: int) -> Vector2: return centro() + CASAS[i]

## Até seis coisas de usar, sempre na mesma ordem. O que está à mão nunca fica de fora.
static func lista() -> Array:
	var l: Array = Jogo.d.consumiveis.keys().filter(func(k: String) -> bool: return int(Jogo.d.consumiveis[k]) > 0)
	var peso := func(k: String) -> int: var i := ORDEM.find(k.get_slice(":", 0)); return i if i >= 0 else 5
	l.sort_custom(func(a: String, b: String) -> bool: return peso.call(a) < peso.call(b) or peso.call(a) == peso.call(b) and a < b)
	if l.size() > 6 and l.find(Jogo.d.na_mao) > 5: l[5] = Jogo.d.na_mao
	return l.slice(0, 6)

func usar() -> void:
	var k: String = Jogo.jogador.frasco()
	if k == "": Som.tocar("nao", 1.0, 0.5); Jogo.avisar("Nenhum frasco à mão."); return
	Jogo.jogador.pedir({"usar": k})
	_bate = 1.0
	Acoes.vibrar(0.15, 0.02)

func por_na_mao(k: String) -> void:
	Jogo.d.na_mao = k
	_bate = 1.0
	Som.tocar("menu", 1.2)

func abrir() -> void:
	if aberta or not is_instance_valid(Jogo.jogador) or Jogo.jogador.morto: return
	if lista().is_empty(): Som.tocar("nao", 1.0, 0.5); return
	aberta = true
	escolha = lista().find(Jogo.jogador.frasco())
	_solta = 0.0; _rato = 0.0
	Jogo.principal.lento = RodaDeItens.LENTO
	Acoes.roda_aberta = true
	Som.tocar("roda")

## O dedo passeia pela meia-lua; vale a casa mais perto dele.
func apontar(p: Vector2) -> void:
	if not aberta or p.distance_to(centro()) < 44.0: return
	var melhor := -1; var d := 62.0
	for i in lista().size(): if p.distance_to(casa(i)) < d: d = p.distance_to(casa(i)); melhor = i
	if melhor >= 0: _escolher(melhor)

func _escolher(i: int) -> void:
	if i == escolha: return
	escolha = i
	Som.tocar("roda_passo")
	Acoes.vibrar(0.15, 0.02)

func fechar(vale: bool) -> void:
	if not aberta: return
	aberta = false
	Jogo.principal.lento = 1.0
	Acoes.roda_aberta = false
	var l := lista()
	if vale and escolha >= 0 and escolha < l.size(): por_na_mao(l[escolha])

## O dedo saiu do vidro: se arrastou até uma casa, vale; se só segurou, a meia-lua fica à espera de um toque.
func largar(p: Vector2) -> void:
	if not aberta: usar()
	elif p.distance_to(centro()) > 44.0: fechar(true)
	else: _solta = 3.0

func tocar(p: Vector2) -> void:
	for i in lista().size(): if p.distance_to(casa(i)) < 34.0: escolha = i; fechar(true); return
	fechar(false)

func _process(delta: float) -> void:
	var real := delta / maxf(Engine.time_scale, 0.01)
	var j: Jogador = Jogo.jogador if is_instance_valid(Jogo.jogador) else null
	var pode: bool = j != null and not j.congelado and not j.morto and not get_tree().paused
	visible = j != null and Jogo.ui.hud.visible and not j.congelado and j.estado != "relogio"
	if not pode:
		fechar(false)
		_t = 0.0
		return
	if _solta > 0.0:
		_solta -= real
		if _solta <= 0.0: fechar(false)
	if Acoes.dispositivo != "toque":
		if Input.is_action_pressed("usar_pocao") and not Jogo.ui.roda.aberta:
			_t += real
			if _t > SEGURAR and not aberta: abrir()
		elif _t > 0.0:
			if aberta: fechar(true)
			elif _t <= SEGURAR: usar()
			_t = 0.0
		if aberta: _passear(real)
	_bate = move_toward(_bate, 0.0, real * 4.0)
	_a = move_toward(_a, 1.0 if aberta else 0.0, real * 9.0)
	_folha.conferir([snappedf(_a, 0.02), escolha, snappedf(_bate, 0.05), j.frasco(), lista(), Jogo.d.consumiveis.values(), Acoes.dispositivo, Retrato.versao])

## Analógico direito (ou mouse) para cima e para baixo anda de casa em casa.
func _passear(real: float) -> void:
	_passo -= real
	var v := Input.get_axis("camera_cima", "camera_baixo")
	_rato += Acoes.arrasto_camera.y * 260.0
	Acoes.arrasto_camera = Vector2.ZERO
	var anda := 0
	if absf(v) < 0.4: _passo = minf(_passo, 0.0)
	elif _passo <= 0.0: anda = int(signf(v)); _passo = 0.22
	if absf(_rato) > 34.0: anda = int(signf(_rato)); _rato = 0.0
	if anda != 0: _escolher(posmod(maxi(escolha, 0) + anda, lista().size()))

func _pintar(f: FolhaSolta) -> void:
	if not is_instance_valid(Jogo.jogador): return
	var c := centro(); var l := lista()
	if _a > 0.0:
		var q := ease(_a, 0.4)
		Arte.peca(f, "r_lua", Rect2(c - Vector2(205, 240) * 0.63 * q, Vector2(230, 480) * 0.63 * q), Color(1, 1, 1, _a))
		for i in 6:
			var p := c + (CASAS[i] as Vector2) * q
			var k: String = l[i] if i < l.size() else ""
			var viva := i == escolha and k != ""
			if viva: Arte.em(f, "brilho", p, 104, Color(1.0, 0.80, 0.40, 0.8 * _a))
			Arte.em(f, "r_casa_sel" if viva else "r_casa", p, 62 if viva else 54, Color(1, 1, 1, (1.0 if k != "" else 0.5) * _a))
			if k != "": _coisa(f, k, p, 38 if viva else 32, _a, Vector2(17, 13))
		if escolha >= 0 and escolha < l.size():
			var fi := Arte.ficha_frasco(l[escolha])
			Arte.escrever(f, "%s  %s" % [fi.nome, fi.letra], c + Vector2(-150, -128), 22, Color((fi.cor as Color).lightened(0.35), _a), true)
	# O botão.
	var r := RAIO * (1.0 + 0.16 * _bate)
	var a := Jogo.jogador.frasco() as String
	if _bate > 0.0: Arte.em(f, "brilho", c, r * 3.4, Color(1.0, 0.80, 0.42, 0.7 * _bate))
	Arte.em(f, "r_disco", c, r * 2.12)
	if a == "": Arte.em(f, "s_pocao", c, r * 1.1, Color(0.4, 0.4, 0.5, 0.4))
	else:
		var fi := Arte.ficha_frasco(a)
		var t := Tracado.new(); t.arco(c, r * 0.84, 0, TAU, 40, Color((fi.cor as Color).lightened(0.15), 0.95), 2.6); t.soltar(f)
		_coisa(f, a, c, r * 1.24, 1.0, Vector2(r * 0.62, r * 0.56))
		Arte.em(f, "losango_p", c + Vector2(-r * 0.70, -r * 0.62), 27, (fi.cor as Color).lightened(0.35))
		Arte.escrever(f, fi.letra, c + Vector2(-r * 0.70, -r * 0.62), 17 if str(fi.letra).length() < 3 else 13, (fi.cor as Color).lightened(0.35))
	if Acoes.dispositivo != "toque": Arte.escrever(f, Acoes.icone("usar_pocao"), c + Vector2(0, r + 10), 18, Color("#ffe2a0"))

func _coisa(f: FolhaSolta, k: String, p: Vector2, lado: float, a: float, conta: Vector2) -> void:
	Arte.em(f, "s_" + Arte.de_frasco(k), p + Vector2(0, -1), lado, Color(1, 1, 1, a))
	if Alquimia.gasta(k): Arte.escrever(f, str(int(Jogo.d.consumiveis[k])), p + conta, 20 if lado > 40 else 18, Color(Arte.CREME, a))
