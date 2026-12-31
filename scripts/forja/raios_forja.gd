class_name RaiosForja
extends Control
## O clarão da revelação: raios girando atrás do papel na cor da raridade. Quanto mais rara, mais forte;
## a lendária segura o fôlego, estoura em branco e só então abre.

var q := 0                       ## 0 escória .. 5 lendária
var _t := 0.0
var _estourou := false

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE

func espera() -> float: return 0.9 if q >= 5 else 0.0

func _process(delta: float) -> void:
	_t += delta
	if not _estourou and _t >= espera():
		_estourou = true
		if q >= 4: Som.nota("forja_perfeito", 0.75, 0.8)
		if q >= 5: Som.tocar("revelar", 1.5, 0.9); Acoes.vibrar(0.9, 0.4)
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.02, 0.05, 0.55 if q < 5 else 0.72))
	if q < 3: return
	var c := size * 0.5
	var cor := Raridade.cor(q)
	var abre := smoothstep(espera(), espera() + 0.6, _t)
	if q >= 5 and _t < espera():           # antes: um fio de luz que se junta no meio
		var a := _t / espera()
		draw_rect(Rect2(c.x - 3.0 - 30.0 * (1.0 - a), 0, 6.0 + 60.0 * (1.0 - a), size.y), Color(cor.lightened(0.5), a * 0.5))
		return
	var n: int = [0, 0, 0, 10, 14, 22][q]
	var longe := size.length() * 0.62 * abre
	for i in n:
		var g := TAU * i / n + _t * (0.10 + 0.05 * q)
		var l := TAU / n * (0.22 + 0.08 * sin(_t * 2.0 + i * 1.7))
		var k := Color(cor if i % 2 == 0 or q < 5 else Color("#ffe27a"), [0, 0, 0, 0.16, 0.30, 0.46][q])
		draw_primitive([c, c + Vector2.from_angle(g - l) * longe, c + Vector2.from_angle(g + l) * longe], [k, Color(k, 0.0), Color(k, 0.0)], [])
	if q >= 5:
		draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, 1, clampf(1.0 - (_t - espera()) * 1.8, 0.0, 1.0) * 0.85))
