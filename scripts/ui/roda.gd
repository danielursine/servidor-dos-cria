class_name RodaDeItens
extends Control
## Segurar o botão de item abre; arrastar o dedo, o analógico direito ou o mouse escolhe; soltar equipa ou usa.
## Com ela aberta o tempo anda devagar, mas anda: em combate continua perigoso.

const LADO := 520.0
const LENTO := 0.28
const SEGURAR := 0.18
## Oito casas, no sentido do relógio a partir do topo: [nome, ícone, tipos que cabem ou "" para consumível].
const CASAS := [
	["Espada", "espada", ["espadao", "espada", "espada_curta", "adaga", "lanca"]], ["Machado", "machado", ["machado"]], ["Picareta", "picareta", ["picareta"]],
	["Arco", "arco", ["arco", "besta", "cajado", "orbe"]], ["Frasco", "pocao", "frasco"], ["Bumerangue", "bumerangue", "bumerangue"], ["Glândula", "glandula", "glandula"], ["Martelo", "martelo", ["martelo"]]]

var aberta := false
var escolha := -1
var _dados: Array = []
var _a := 0.0
var _t := 0.0
var _rato := Vector2.ZERO
var _toque := false
var _papel: Texture2D
var _luz: Texture2D
var _folha: FolhaSolta

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	visible = false
	_folha = FolhaSolta.nova(self, _pintar)

## O que está em cada casa agora: {nome, icone, tem, qtd, cor, item | chave, quantos}.
static func casas() -> Array:
	var r: Array = []
	var na_mao := Jogo.equipado("arma")
	for c: Array in CASAS:
		var d := {"nome": c[0], "icone": c[1], "tem": false, "qtd": 0, "cor": Color(Arte.LATAO, 0.0), "quantos": 0}
		if c[2] is Array:
			var l: Array = Jogo.d.itens.filter(func(i: Dictionary) -> bool: return i.tipo in c[2])
			l.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.atributos.get("dano", 0.0)) > float(b.atributos.get("dano", 0.0)))
			if not l.is_empty():
				# Já com uma destas na mão, escolher de novo passa para a próxima.
				var i := 0
				for k in l.size(): if not na_mao.is_empty() and int(l[k].uid) == int(na_mao.uid): i = (k + 1) % l.size()
				d.merge({"tem": true, "item": l[i], "nome": l[i].nome, "icone": Arte.de_item(l[i]), "qtd": l.size(), "cor": Color(Dados.qualidade(int(l[i].qualidade)).cor), "quantos": l.size()}, true)
		else:
			var ks: Array = Jogo.d.consumiveis.keys().filter(func(k: String) -> bool: return (k.get_slice(":", 0) == c[2]) if c[2] != "frasco" else not k.get_slice(":", 0) in ["bumerangue", "glandula"])
			if not ks.is_empty():
				var k: String = Jogo.d.na_mao if Jogo.d.na_mao in ks else ks[0]
				var par := Alquimia.partir(k)
				d.merge({"tem": true, "chave": k, "nome": Alquimia.nome(par[0], par[1]), "icone": Arte.de_frasco(k), "qtd": int(Jogo.d.consumiveis[k]), "cor": Color(Dados.qualidade(clampi(1 + int(par[1]), 1, 5)).cor), "quantos": ks.size()}, true)
		r.append(d)
	return r

static func casa_de(v: Vector2) -> int: return posmod(roundi((v.angle() + PI / 2) / (TAU / 8)), 8)

func abrir(_de := Vector2.ZERO) -> void:
	if aberta or not is_instance_valid(Jogo.jogador) or Jogo.jogador.morto: return
	aberta = true
	_toque = Acoes.dispositivo == "toque"
	visible = true
	escolha = -1
	_rato = Vector2.ZERO
	_dados = casas()
	if _papel == null:
		_papel = load("res://recursos/texturas/hud/hud_roda.png")
		_luz = load("res://recursos/texturas/hud/hud_fatia.png")
	Jogo.principal.lento = LENTO
	Acoes.roda_aberta = true
	Som.tocar("roda")

func apontar(v: Vector2) -> void:
	if not aberta: return
	var n := casa_de(v) if v.length() > 26.0 else escolha
	if n != escolha:
		escolha = n
		Som.tocar("roda_passo")
		Acoes.vibrar(0.15, 0.02)
		_folha.queue_redraw()

func fechar(vale: bool) -> void:
	if not aberta: return
	aberta = false
	Jogo.principal.lento = 1.0
	Acoes.roda_aberta = false
	if not vale or escolha < 0: return
	var d: Dictionary = _dados[escolha]
	if not d.tem:
		Som.tocar("nao")
		return
	if d.has("item"): Jogo.jogador.pedir({"arma": int(d.item.uid)})
	elif CASAS[escolha][2] == "frasco": Jogo.d.na_mao = d.chave; Jogo.jogador.pedir({"usar": d.chave})
	else: Jogo.d.especial = d.chave; Jogo.jogador.pedir({"usar": d.chave})
	Som.tocar("menu", 1.2)

func _process(delta: float) -> void:
	var real := delta / maxf(Engine.time_scale, 0.01)
	var j: Jogador = Jogo.jogador if is_instance_valid(Jogo.jogador) else null
	var pode: bool = j != null and not j.congelado and not j.morto and not get_tree().paused
	if not pode:
		if aberta: fechar(false)
		_t = 0.0
	elif Acoes.dispositivo != "toque":
		if Input.is_action_pressed("trocar_arma"):
			_t += real
			if _t > SEGURAR and not aberta: abrir()
		elif _t > 0.0:
			if aberta: fechar(true)
			elif _t <= SEGURAR: j.trocar_arma()
			_t = 0.0
		if aberta:
			var v := Input.get_vector("camera_esquerda", "camera_direita", "camera_cima", "camera_baixo", 0.4)
			if v != Vector2.ZERO: apontar(v * 100.0)
			_rato = (_rato + Acoes.arrasto_camera * 260.0).limit_length(90.0)
			Acoes.arrasto_camera = Vector2.ZERO
			if _rato.length() > 40.0 and v == Vector2.ZERO: apontar(_rato)
	_a = move_toward(_a, 1.0 if aberta else 0.0, real * 9.0)
	if _a <= 0.0 and not aberta: visible = false
	if visible: _folha.conferir([_a, escolha])

func _pintar(f: FolhaSolta) -> void:
	var c := size * 0.5
	var k := (0.88 + 0.12 * ease(_a, 0.35)) * LADO / 720.0
	f.draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.02, 0.04, 0.38 * _a))
	var cor := Color(1, 1, 1, _a)
	if _papel == null: return
	f.draw_set_transform(c, 0.0, Vector2.ONE * k)
	f.draw_texture_rect(_papel, Rect2(-360, -360, 720, 720), false, cor)
	for i in 8:
		var d: Dictionary = _dados[i]
		var a := i * TAU / 8
		if d.tem:      # raridade: arco da cor da peça na borda da casa
			f.draw_arc(Vector2.ZERO, 322, a - PI / 2 - 0.30, a - PI / 2 + 0.30, 18, Color(0.10, 0.06, 0.04, 0.85 * _a), 13, true)
			f.draw_arc(Vector2.ZERO, 322, a - PI / 2 - 0.29, a - PI / 2 + 0.29, 18, Color(d.cor, _a), 8, true)
	if escolha >= 0:
		f.draw_set_transform(c, escolha * TAU / 8, Vector2.ONE * k)
		f.draw_texture_rect(_luz, Rect2(-150, -360, 300, 260), false, Color(1.2, 1.1, 0.9, _a))
	f.draw_set_transform(c, 0.0, Vector2.ONE * k)
	for i in 8:
		var d: Dictionary = _dados[i]
		var p := Vector2.from_angle(i * TAU / 8 - PI / 2) * 226.0
		var viva := i == escolha
		if viva and d.tem: Arte.em(f, "brilho", p, 210, Color(1.0, 0.86, 0.45, 0.75 * _a))
		Arte.icone(f, d.icone, p + Vector2(0, -12), 122 if viva else 100, Color(1, 1, 1, _a) if d.tem else Color(0.25, 0.17, 0.11, 0.42 * _a))
		Arte.escrever(f, CASAS[i][0] if not (d.tem and d.has("item") and CASAS[i][0] in ["Espada", "Arco"]) else str(Dados.tipos[d.item.tipo].nome), p + Vector2(0, 52), 22 if CASAS[i][0].length() > 8 else 25, Color(Tema.TINTA, _a * (1.0 if d.tem else 0.5)), true, null, 0)
		if d.tem and (d.has("chave") and Alquimia.gasta(d.chave) or d.quantos > 1):
			var q := p + Vector2(46, 14)
			Arte.em(f, "botao_p", q, 42, cor)
			Arte.escrever(f, str(d.qtd), q, 22, Color(Arte.CREME, _a), true, null, 0)
	# Miolo: o nome inteiro do que vai para a mão.
	var t := "Escolha"
	var sub := "solte para fechar"
	if escolha >= 0:
		var d: Dictionary = _dados[escolha]
		t = d.nome if d.tem else CASAS[escolha][0]
		sub = "solte para pegar" if d.has("item") else "solte para usar" if d.tem else "você ainda não tem"
	var pal := t.split(" ")
	var linhas: Array[String] = [""]
	for w in pal:
		if linhas[-1] != "" and (linhas[-1] + " " + w).length() > 13: linhas.append(w)
		else: linhas[-1] = (linhas[-1] + " " + w).strip_edges()
	for i in linhas.size(): Arte.escrever(f, linhas[i], Vector2(0, -14 + (i - (linhas.size() - 1) * 0.5) * 32), 30, Color(Arte.CREME, _a), true, null, 0)
	Arte.escrever(f, sub, Vector2(0, 68), 20, Color(Arte.LATAO, _a), true, null, 0)
	f.draw_set_transform(Vector2.ZERO)
