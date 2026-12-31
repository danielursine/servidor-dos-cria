class_name Revelacao
extends Control
## A peça pronta: a tela escurece, a peça surge parada e grande no centro com a luz atrás dela, e só depois vem a ficha.
## A raridade manda no tamanho da festa; efeito especial forte tinge a luz. Nada gira.

signal pronta                    ## hora de mostrar a ficha

const SURGE := [0.5, 0.7, 1.5]           ## segundos até a peça sair da sombra: simples, rara, lendária
const FICHA := [1.2, 1.9, 3.6]           ## segundos até a ficha entrar
const COR_EFEITO := {"fogo": "#ff8a2a", "veneno": "#6ae04a", "sono": "#a070ff", "vento": "#eafff6", "mercurio": "#dfe8f4", "eletrico": "#ffe45a", "gelo": "#6ac8ff", "sagrado": "#fff0b0", "demoniaco": "#d0204a", "peso": "#c8a070", "gosma": "#9aff5a"}
const FORTE := 0.45

var item := {}
var q := 1                       ## 0 escória .. 5 lendária
var cor := Color.WHITE
var cor2 := Color.WHITE
var _foto: FotoItem
var _t := 0.0
var _surgiu := false
var _abriu := false
var _faiscas: Array = []         ## [pos, vel, vida, tamanho, cor]
var _halo: Texture2D

static func degrau(q_: int) -> int: return 2 if q_ >= 5 else 1 if q_ >= 3 else 0

## O efeito que tinge a luz, ou "" quando nenhum é forte. Mercúrio fala pelo material.
static func efeito(it: Dictionary) -> String:
	var nat := FabricaItem.naturezas_golpe(it); var melhor := ""; var pico := FORTE
	for n: String in nat: if COR_EFEITO.has(n) and float(nat[n]) >= pico: pico = float(nat[n]); melhor = n
	if melhor == "" and it.has("partes") and it.partes.has(FabricaItem.id_principal(it.tipo)) and "mercurio" in str(it.partes[FabricaItem.id_principal(it.tipo)].props.principal): return "mercurio"
	return melhor

## A luz de trás: a cor da raridade, ou a do efeito quando ele é forte. Nesse caso a raridade fica nos outros raios:
## misturar as duas no mesmo raio dava cinza.
static func luz(it: Dictionary, q_: int) -> Color:
	var e := efeito(it)
	return Raridade.cor(q_) if e == "" else Color(COR_EFEITO[e])

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_STOP
	cor = luz(item, q); var e := efeito(item); cor2 = Raridade.cor(q) if e != "" and q < 5 else Color("#6ab0ff") if e == "eletrico" else Color("#ffd870") if q >= 5 else cor.lightened(0.45)
	var g := Gradient.new(); g.set_color(0, Color.WHITE); g.set_color(1, Color(1, 1, 1, 0)); g.add_point(0.35, Color(1, 1, 1, 0.42))
	var gt := GradientTexture2D.new(); gt.gradient = g; gt.width = 128; gt.height = 128; gt.fill = GradientTexture2D.FILL_RADIAL; gt.fill_from = Vector2(0.5, 0.5); gt.fill_to = Vector2(1.0, 0.5); _halo = gt
	_foto = FotoItem.new(); _foto.item = item; _foto.parada = true; _foto.contraluz = cor; _foto.tamanho = Vector2i(900, 430); add_child(_foto); _foto.custom_minimum_size = Vector2.ZERO
	_foto.modulate = Color(0.0, 0.0, 0.0, 0.0); _por_foto(0.0)
	Som.tocar("montagem", 1.0, 0.7)

## k = 0 no centro, grande; 1 à esquerda, dando lugar à ficha. Só desliza, não gira.
func _por_foto(k: float) -> void:
	var tela := get_viewport_rect().size; var larg := lerpf(minf(tela.x * 0.74, 980.0), tela.x * 0.46, k); var alto := larg * 430.0 / 900.0
	_foto.size = Vector2(larg, alto); _foto.position = Vector2(lerpf(tela.x * 0.5, tela.x * 0.25, k), tela.y * 0.48) - _foto.size * 0.5

func meio() -> Vector2: return _foto.position + _foto.size * 0.5

func pular() -> void:
	if not _abriu: _t = maxf(_t, float(FICHA[degrau(q)]))

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed: pular(); accept_event()

func _unhandled_input(e: InputEvent) -> void:
	if not _abriu and (e.is_action_pressed("interagir") or e.is_action_pressed("ui_accept")): get_viewport().set_input_as_handled(); pular()

func _process(delta: float) -> void:
	_t += delta; var d := degrau(q); var s: float = SURGE[d]
	var claro := smoothstep(s, s + 0.45, _t); _foto.modulate = Color(claro, claro, claro, smoothstep(s * 0.25, s * 0.8, _t))      # primeiro a sombra dela contra a luz
	if not _surgiu and _t >= s:
		_surgiu = true
		match d:
			0: Som.tocar("res_comum", 1.0, 0.7)
			1: Som.tocar("res_epico"); Som.tocar("martelo_duro", 1.3, 0.5); Acoes.vibrar(0.4, 0.15)
			2: Som.tocar("sino", 0.5, 1.0); Som.tocar("res_lendario"); Som.nota("forja_perfeito", 0.75, 0.8); Acoes.vibrar(0.9, 0.4)
		_soltar([0, 26, 70][d])
	if d == 2 and _surgiu and _t < 6.0 and randf() < delta * 26.0: _soltar(1)
	for f: Array in _faiscas: f[0] += f[1] * delta; f[1] = f[1] * (1.0 - 1.4 * delta) + Vector2(0, 46.0 * delta); f[2] -= delta
	_faiscas = _faiscas.filter(func(f: Array) -> bool: return f[2] > 0.0)
	if not _abriu and _t >= float(FICHA[d]):
		_abriu = true; pronta.emit(); var tw := create_tween(); tw.tween_method(_por_foto, 0.0, 1.0, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	queue_redraw()

func _soltar(n: int) -> void:
	var c := meio()
	for i in n:
		var a := randf() * TAU; var v := Vector2.from_angle(a) * randf_range(60, 340 if q >= 5 else 230); _faiscas.append([c + Vector2(cos(a) * _foto.size.x * 0.28, sin(a) * _foto.size.y * 0.16), v, randf_range(0.7, 2.0), randf_range(2.0, 5.0), cor.lerp(cor2, randf()).lightened(0.2)])

func _brilho(c: Vector2, r: Vector2, k: Color) -> void: draw_texture_rect(_halo, Rect2(c - r, r * 2.0), false, k)

func _draw() -> void:
	var d := degrau(q); var s: float = SURGE[d]; var c := meio(); var tela := size
	draw_rect(Rect2(Vector2.ZERO, tela), Color(0.02, 0.01, 0.05, [0.62, 0.74, 0.86][d] * smoothstep(0.0, 0.4, _t)))
	var abre := smoothstep(s * 0.2, s + 0.35, _t); var resp := 1.0 + 0.04 * sin(_t * 1.7); var larg := _foto.size.x
	if d == 2 and _t < s:                                  # a lendária se junta num fio antes de abrir
		var a := _t / s; var w := lerpf(70.0, 3.0, a); draw_rect(Rect2(c.x - w, 0, w * 2.0, tela.y), Color(cor2, a * 0.30)); draw_rect(Rect2(c.x - w * 0.3, 0, w * 0.6, tela.y), Color(1, 1, 1, a * 0.35))
	_brilho(c, Vector2(larg * 0.62, larg * 0.36) * abre * resp, Color(cor, [0.62, 0.60, 0.80][d]))
	if d == 0: return
	_brilho(c, Vector2(larg * 0.34, larg * 0.20) * abre, Color(cor2, [0.0, 0.35, 0.65][d]))
	# Raios parados, que só respiram no comprimento.
	var n: int = [0, 12, 20][d]; var longe: float = tela.length() * [0.0, 0.42, 0.62][d] * smoothstep(s, s + 0.5, _t)
	if longe > 1.0:
		for i in n:
			var g := TAU * (i + 0.5) / n; var l := TAU / n * (0.16 + 0.10 * (i % 3) * 0.5); var L: float = longe * (0.72 + 0.28 * (i % 2)) * (1.0 + 0.05 * sin(_t * 1.3 + i * 2.1)); var k := Color(cor if i % 2 else cor2, [0.0, 0.20, 0.34][d])
			draw_primitive([c, c + Vector2.from_angle(g - l) * L, c + Vector2.from_angle(g + l) * L], [k, Color(k, 0.0), Color(k, 0.0)], [])
	if d == 2 and _t > s:
		for i in 2:                                          # anel de luz que corre para fora, e um que fica
			var u := clampf((_t - s - i * 0.25) / 0.9, 0.0, 1.0); if u > 0.0 and u < 1.0: draw_arc(c, larg * (0.15 + 0.85 * u), 0, TAU, 72, Color(cor2, (1.0 - u) * 0.8), 10.0 * (1.0 - u) + 1.0, true)
		draw_arc(c, larg * 0.40 * resp, 0, TAU, 72, Color(cor2, 0.30 * smoothstep(s + 0.4, s + 1.0, _t)), 3.0, true)
	for f: Array in _faiscas: var k := Color(f[4], clampf(f[2], 0.0, 1.0)); var t: float = f[3]; draw_colored_polygon([f[0] + Vector2(0, -t), f[0] + Vector2(t * 0.7, 0), f[0] + Vector2(0, t), f[0] + Vector2(-t * 0.7, 0)], k)
	if d == 2 and _t > s: draw_rect(Rect2(Vector2.ZERO, tela), Color(cor2.lightened(0.6), clampf(1.0 - (_t - s) * 1.9, 0.0, 1.0) * 0.85))
