class_name AlvoForja
extends Control
## O alvo da forja, desenhado por cima da cena: argola grossa que fecha no ponto certo,
## verde quando é para bater, e a régua que diz quente, no ponto ou frio.

const VERDE := Color("#7be05a")
const AMARELO := Color("#ffd24a")
const VERMELHO := Color("#ff5638")
const RAIO := 50.0
const CORES := [VERMELHO, AMARELO, VERDE]

var centro := Vector2.ZERO
var ligado := false
var notas: Array = []            ## quanto falta para cada nota, em segundos
var perfeita := 0.08
var boa := 0.18
var raio := RAIO
var regua := {}                  ## {titulo, pos 0-1, zonas: [[até, cor, nome]]}
var _pisca := 0.0
var _cor := VERDE
var _t := 0.0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func acusar(j: int) -> void:
	_pisca = 1.0
	_cor = CORES[j]

func _process(delta: float) -> void:
	_t += delta
	_pisca = maxf(0.0, _pisca - delta * 4.5)
	if ligado or not regua.is_empty() or _pisca > 0.0: queue_redraw()
	visible = ligado or not regua.is_empty()

static func cor_de(falta: float, perfeita_: float, boa_: float) -> Color:
	var d := absf(falta)
	return VERDE if d <= perfeita_ else AMARELO if d <= boa_ else Arte.CREME

func _draw() -> void:
	if ligado: _alvo()
	if not regua.is_empty(): _regua()

func _aro(r: float, larg: float, cor: Color) -> void: draw_arc(centro, r, 0.0, TAU, 56, cor, larg, true)

func _alvo() -> void:
	var falta: float = notas[0] if not notas.is_empty() else 9.0
	var c := cor_de(falta, perfeita, boa)
	var agora := absf(falta) <= boa
	# O miolo tinge só na hora: a peça continua à vista por baixo.
	draw_circle(centro, raio - 4.0, Color(c, 0.34 if agora else 0.10))
	_aro(raio, 19.0, Color(0.06, 0.03, 0.02, 0.72))
	_aro(raio, 12.0, c if agora else Arte.LATAO)
	_aro(raio + 3.5, 2.0, Color(1, 1, 1, 0.55))
	for i in 4:
		var d := Vector2.from_angle(PI * 0.5 * i)
		draw_line(centro + d * (raio - 12.0), centro + d * (raio + 12.0), Color(0.06, 0.03, 0.02, 0.8), 4.0)
	draw_circle(centro, 4.5, Color(0.06, 0.03, 0.02, 0.8))
	draw_circle(centro, 3.0, Arte.CREME)
	for i in range(notas.size() - 1, -1, -1):
		var f: float = notas[i]
		if f < -boa or f > 1.5: continue
		var r := raio + maxf(f, 0.0) * 135.0
		var a := clampf(1.4 - f, 0.12, 1.0) * (1.0 if i == 0 else 0.45)
		_aro(r, 15.0 if i == 0 else 8.0, Color(0.06, 0.03, 0.02, 0.6 * a))
		_aro(r, 9.0 if i == 0 else 4.0, Color(cor_de(f, perfeita, boa), a))
	if _pisca > 0.0:
		_aro(raio + (1.0 - _pisca) * 42.0, 16.0 * _pisca, Color(_cor, _pisca))
		draw_circle(centro, raio, Color(_cor, _pisca * 0.42))

func _regua() -> void:
	var larg := 430.0; var alt := 20.0
	var o := Vector2((size.x - larg) * 0.5 + float(regua.get("desvio", 0.0)), float(regua.get("y", 104.0)))
	draw_style_box(Arte.caixa("placa"), Rect2(o - Vector2(20, 14), Vector2(larg + 40, 66)))
	var de := 0.0
	var aqui := clampf(float(regua.pos), 0.0, 1.0)
	for z: Array in regua.zonas:
		var dentro: bool = aqui >= de and aqui <= z[0]
		var r := Rect2(o.x + de * larg, o.y, (z[0] - de) * larg - 3.0, alt)
		draw_rect(r, Color(z[1], 1.0) if dentro else Color(z[1], 0.42).darkened(0.25))
		if dentro: draw_rect(r.grow(2.0), Color(1, 1, 1, 0.35 + 0.25 * sin(_t * 9.0)), false, 2.0)
		Arte.escrever(self, z[2], Vector2(r.get_center().x, o.y + 34.0), 19, Arte.CREME if dentro else Color(Arte.CREME, 0.6), true, null, 3)
		de = z[0]
	var p := Vector2(o.x + aqui * larg, o.y - 4.0)
	draw_colored_polygon(PackedVector2Array([p + Vector2(-13, -13), p + Vector2(13, -13), p + Vector2(0, 9)]), Color(0.05, 0.03, 0.02))
	draw_colored_polygon(PackedVector2Array([p + Vector2(-9, -11), p + Vector2(9, -11), p + Vector2(0, 4)]), Arte.CREME)
	draw_line(p + Vector2(0, 6), p + Vector2(0, 26), Color(0.05, 0.03, 0.02), 5.0)
	draw_line(p + Vector2(0, 5), p + Vector2(0, 25), Arte.CREME, 2.5)
