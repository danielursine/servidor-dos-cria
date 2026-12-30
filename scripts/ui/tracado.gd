class_name Tracado
extends RefCounted
## Junta fio, faixa e arco numa malha só. Cada draw_polyline ou draw_polygon é uma chamada para a placa do celular;
## aqui a folha inteira vira uma. Desenha na ordem em que foi posto; `soltar` manda de uma vez.

var _p := PackedVector2Array()
var _c := PackedColorArray()
var _i := PackedInt32Array()

## Fita entre duas linhas de pontos, cada uma com a sua cor.
func fita(a: PackedVector2Array, b: PackedVector2Array, ca: Color, cb: Color) -> void:
	var n := _p.size()
	for k in a.size():
		_p.append(a[k]); _p.append(b[k]); _c.append(ca); _c.append(cb)
		if k > 0: _i.append_array([n + k * 2 - 2, n + k * 2 - 1, n + k * 2, n + k * 2 - 1, n + k * 2 + 1, n + k * 2])

## Linha com a beira macia, para não serrilhar sem pedir antisserrilhado à placa.
func fio(l: PackedVector2Array, larg: float, cor: Color, fechado := false) -> void:
	var lados: Array[PackedVector2Array] = [PackedVector2Array(), PackedVector2Array(), PackedVector2Array(), PackedVector2Array()]
	var m := larg * 0.5; var u := l.size()
	for k in u:
		var antes := l[k - 1] if k > 0 else l[u - 2] if fechado else l[0]
		var depois := l[k + 1] if k < u - 1 else l[1] if fechado else l[u - 1]
		var d := (depois - antes).normalized().orthogonal()
		lados[0].append(l[k] + d * (m + 0.7)); lados[1].append(l[k] + d * maxf(m - 0.4, 0.1)); lados[2].append(l[k] - d * maxf(m - 0.4, 0.1)); lados[3].append(l[k] - d * (m + 0.7))
	var nada := Color(cor, 0.0)
	fita(lados[0], lados[1], nada, cor); fita(lados[1], lados[2], cor, cor); fita(lados[2], lados[3], cor, nada)

func arco(c: Vector2, r: float, de: float, ate: float, passos: int, cor: Color, larg: float) -> void:
	var l := PackedVector2Array()
	for k in passos + 1: l.append(c + Vector2.from_angle(lerpf(de, ate, float(k) / passos)) * r)
	fio(l, larg, cor, is_equal_approx(ate - de, TAU))

func soltar(ci: CanvasItem) -> void:
	if not _i.is_empty(): RenderingServer.canvas_item_add_triangle_array(ci.get_canvas_item(), _i, _p, _c)
	_p.clear(); _c.clear(); _i.clear()
