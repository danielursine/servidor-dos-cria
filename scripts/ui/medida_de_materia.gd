class_name MedidaDeMateria
extends Control
## Régua de quanta matéria a peça já tem: pouco, na medida, demais. Diz com cor, com lugar e com palavra,
## e nunca com número: a conta exata quem descobre é a mão.

const NOMES := ["pouco", "na medida", "demais"]
const CORES := [Color("#e8674a"), Color("#7fd18a"), Color("#f0b84a")]
const FIM := 2.6
var valor := 0.0:
	set(v): valor = v; queue_redraw()
var rotulo := "":
	set(t): rotulo = t; queue_redraw()

func _init(larg := 420.0, r := "") -> void:
	rotulo = r
	custom_minimum_size = Vector2(larg, 56)
	mouse_filter = MOUSE_FILTER_IGNORE

## A mesa de madeira conta em pedaços: põe na mesma régua da bigorna.
static func de_pedacos(tem: int, pede: int) -> float:
	if tem < pede: return 0.72 * tem / pede
	return 1.15 if tem <= maxi(pede, int(pede * 1.5)) else minf(1.9 + 0.2 * (tem - pede), FIM)

func _draw() -> void:
	var g := SessaoForja.medida(valor)
	var y := 34.0; var h := 13.0
	draw_rect(Rect2(-3, y - 3, size.x + 6, h + 6), Color(0.05, 0.045, 0.07, 0.92))
	for q: Array in [[0.0, 0.75, 0], [0.75, 1.75, 1], [1.75, FIM, 2]]:
		var a: float = q[0] / FIM * size.x; var b: float = q[1] / FIM * size.x
		draw_rect(Rect2(a + 1, y, b - a - 2, h), Color(CORES[q[2]], 0.95 if q[2] == g else 0.28))
	var x := clampf(valor / FIM, 0.0, 1.0) * size.x
	draw_colored_polygon(PackedVector2Array([Vector2(x - 9, y - 11), Vector2(x + 9, y - 11), Vector2(x, y + 4)]), Color("#1a1210"))
	draw_colored_polygon(PackedVector2Array([Vector2(x - 6, y - 9), Vector2(x + 6, y - 9), Vector2(x, y + 1)]), Color("#fff1cf"))
	var f := Tema.negrito()
	for o: Vector2 in [Vector2(1, 1), Vector2.ZERO]:
		draw_string(f, Vector2(0, 19) + o, rotulo, HORIZONTAL_ALIGNMENT_LEFT, size.x * 0.68, 21, Color("#120c0a") if o != Vector2.ZERO else Tema.CLARO)
		draw_string(f, Vector2(0, 19) + o, NOMES[g] if valor > 0.0 else "vazio", HORIZONTAL_ALIGNMENT_RIGHT, size.x, 21, Color("#120c0a") if o != Vector2.ZERO else CORES[g])
