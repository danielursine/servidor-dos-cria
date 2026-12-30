class_name RodaDeItens
extends Control
## Segurar o botão de item abre; arrastar o dedo, o analógico direito ou o mouse escolhe; soltar equipa ou usa.
## Com ela aberta o tempo anda devagar, mas anda: em combate continua perigoso.

const LADO := 560.0
const LENTO := 0.28
const SEGURAR := 0.18
## Oito casas, no sentido do relógio, a primeira logo à esquerda do alto: [nome, ícone, tipos que cabem ou "" para consumível].
const CASAS := [
	["Espada", "espada", ["espadao", "espada", "espada_curta", "adaga", "lanca"]], ["Machado", "machado", ["machado"]], ["Picareta", "picareta", ["picareta"]],
	["Arco", "arco", ["bumerangue", "arco", "besta", "cajado", "orbe"]], ["Frasco", "pocao", "frasco"], ["Bumerangue", "bumerangue", "bumerangue"], ["Glândula", "glandula", "glandula"], ["Martelo", "martelo", ["martelo"]]]

var aberta := false
var escolha := -1
var _dados: Array = []
var _a := 0.0
var _t := 0.0
var _rato := Vector2.ZERO
var _toque := false
var _folha: FolhaSolta
var _barra: StyleBoxTexture

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	visible = false
	_folha = FolhaSolta.nova(self, _pintar)
	_barra = Arte.caixa("r_placa", 20, 8)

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
				d.merge({"tem": true, "item": l[i], "nome": l[i].nome, "icone": Arte.de_item(l[i]), "qtd": l.size(), "cor": Raridade.cor(int(l[i].qualidade)), "ficha": Arte.ficha(l[i]), "quantos": l.size()}, true)
		else:
			var ks: Array = Jogo.d.consumiveis.keys().filter(func(k: String) -> bool: return (k.get_slice(":", 0) == c[2]) if c[2] != "frasco" else not k.get_slice(":", 0) in ["bumerangue", "glandula"])
			if not ks.is_empty():
				var k: String = Jogo.d.na_mao if Jogo.d.na_mao in ks else ks[0]
				var par := Alquimia.partir(k)
				d.merge({"tem": true, "chave": k, "nome": Alquimia.nome(par[0], par[1]), "icone": Arte.de_frasco(k), "qtd": int(Jogo.d.consumiveis[k]), "cor": Raridade.cor(clampi(1 + int(par[1]), 1, 5)), "ficha": Arte.ficha_frasco(k), "quantos": ks.size()}, true)
		r.append(d)
	return r

static func casa_de(v: Vector2) -> int: return posmod(floori((v.angle() + PI / 2) / (TAU / 8)) + 1, 8)

func abrir(_de := Vector2.ZERO) -> void:
	if aberta or not is_instance_valid(Jogo.jogador) or Jogo.jogador.morto: return
	aberta = true
	_toque = Acoes.dispositivo == "toque"
	visible = true
	escolha = -1
	_rato = Vector2.ZERO
	_dados = casas()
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
	if visible: _folha.conferir([_a, escolha, Retrato.versao])

func _pintar(f: FolhaSolta) -> void:
	var c := size * 0.5 - Vector2(0, 26)
	var k := (0.90 + 0.10 * ease(_a, 0.35)) * LADO / 736.0
	f.draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.02, 0.05, 0.46 * _a))
	for i in 8:
		var d: Dictionary = _dados[i]
		var viva := i == escolha
		var lado := posmod(i - 1, 8)          # 0 = logo à direita do alto
		var giro := lado / 2 * PI / 2
		# A peça pintada vai do alto até 45 graus; as pares são ela mesma, as ímpares o espelho pela diagonal.
		var m := Transform2D(giro, c)
		if lado % 2 == 1: m = m * Transform2D(Vector2(0, -1), Vector2(-1, 0), Vector2.ZERO)
		if viva: m = Transform2D(0, Vector2.from_angle((lado + 0.5) * TAU / 8 - PI / 2) * 9.0 * k) * m
		f.draw_set_transform_matrix(m * Transform2D(0, Vector2.ONE * k, 0, Vector2.ZERO))
		var tom: Color = d.cor if d.tem else Color("#4a464e")
		var r := Rect2(-4, -368, 276, 276)
		Arte.peca(f, "fatia", r, Color(1, 1, 1, _a).lerp(Color(tom.lightened(0.25), _a), 0.42 if d.tem else 0.0) * (Color(1.5, 1.45, 1.4) if viva else Color.WHITE))
		if viva: Arte.peca(f, "fatia_aro", r.grow(5), Color(1.0, 0.86, 0.5, 0.75 * _a))
		Arte.peca(f, "fatia_aro", r, Color(tom.lightened(0.35 if viva else 0.0), _a))
	f.draw_set_transform_matrix(Transform2D.IDENTITY)
	for i in 8:
		var d: Dictionary = _dados[i]
		var viva := i == escolha
		var dir := Vector2.from_angle((i - 0.5) * TAU / 8 - PI / 2)
		var p := c + dir * (262.0 + (10.0 if viva else 0.0)) * k
		if viva and d.tem: Arte.em(f, "brilho", p, 210 * k, Color(1.0, 0.86, 0.45, 0.6 * _a))
		var lado := (138.0 if viva else 118.0) * k
		if d.tem: Arte.retrato(f, d.ficha, p + Vector2(0, -16 * k), lado, Color(1, 1, 1, _a))
		else: Arte.icone(f, d.icone, p + Vector2(0, -16 * k), lado * 0.86, Color(0.10, 0.10, 0.14, 0.9 * _a))
		var nome: String = CASAS[i][0]
		if d.tem and d.has("item") and nome in ["Espada", "Arco"]: nome = str(Dados.tipos[d.item.tipo].nome)
		Arte.escrever(f, nome, p + Vector2(0, 56 * k), 22, Color(Arte.CREME, _a * (1.0 if d.tem else 0.38)))
		if not d.tem: continue
		var letra: String = d.ficha.letra
		var fora := c + dir * 322.0 * k + dir.orthogonal() * (70.0 * k if dir.x * dir.y > 0 else -70.0 * k)
		Arte.escrever(f, letra, fora, 27 if letra.length() < 3 else 24, Color(d.cor.lightened(0.25), _a))
		if d.has("chave") and Alquimia.gasta(d.chave) or d.quantos > 1:
			Arte.escrever(f, "×%d" % d.qtd, p + Vector2(58, 18) * k, 23, Color(Arte.CREME, _a))
	# Miolo: nome inteiro, letra, estrelas e nível do que vai para a mão.
	Arte.em(f, "r_miolo", c, 312 * k, Color(1, 1, 1, _a))
	var d: Dictionary = _dados[escolha] if escolha >= 0 else {}
	var t: String = "Escolha" if d.is_empty() else d.nome if d.tem else CASAS[escolha][0]
	var linhas: Array[String] = [""]
	for w in t.split(" "):
		if linhas[-1] != "" and (linhas[-1] + " " + w).length() > 16: linhas.append(w)
		else: linhas[-1] = (linhas[-1] + " " + w).strip_edges()
	var tem: bool = not d.is_empty() and d.tem
	var y := -58.0 if tem else -8.0
	for i in linhas.size(): Arte.escrever(f, linhas[i], c + Vector2(0, y * k + (i - (linhas.size() - 1) * 0.5) * 24), 26, Color("#ffe2a0", _a))
	if not tem: Arte.escrever(f, "Ainda não tem" if not d.is_empty() else "Deslize até a peça", c + Vector2(0, 34 * k), 20, Color(Arte.CREME, 0.7 * _a))
	else:
		var letra: String = d.ficha.letra
		Arte.em(f, "losango_p", c + Vector2(0, 6 * k), 78 * k, Color(d.cor.lightened(0.5), _a))
		Arte.escrever(f, letra, c + Vector2(0, 7 * k), 30 if letra.length() < 3 else 23, Color(d.cor.lightened(0.3), _a))
		Arte.estrelas(f, d.ficha.estrelas, c + Vector2(0, 62 * k), 21, Color(1, 1, 1, _a))
		if d.ficha.has("nivel"): Arte.escrever(f, "Nv. %d" % d.ficha.nivel, c + Vector2(0, 92 * k), 22, Color(Arte.LATAO.lightened(0.2), _a))
	# Legenda das letras.
	var b := Rect2(size.x * 0.5 - 260, size.y - 74, 520, 46)
	_barra.modulate_color = Color(1, 1, 1, _a)
	_barra.draw(f.get_canvas_item(), b)
	Arte.escrever(f, "Raridade", b.position + Vector2(24, 23), 23, Color(Arte.CREME, _a), false)
	for i in Raridade.ORDEM.size():
		var l: String = Raridade.ORDEM[i]
		Arte.escrever(f, l, b.position + Vector2(150 + i * 44 + (8 if l == "SSR" else 0), 23), 27, Color(Raridade.CORES[l].lightened(0.15), _a))
	f.draw_rect(Rect2(b.position + Vector2(372, 12), Vector2(2, 22)), Color(Arte.LATAO, 0.5 * _a))
	Arte.escrever(f, "Solte: equipar", b.position + Vector2(388, 23), 21, Color(Arte.CREME, 0.85 * _a), false)
