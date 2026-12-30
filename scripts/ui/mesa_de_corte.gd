class_name MesaDeCorte
extends Control
## Corte à mão: a lâmina segue o dedo (ou o direcional) ao longo do risco. O desvio vira forma de verdade
## na peça e decide a qualidade. Uma parte por vez; o que se corta em cima espelha embaixo.

signal pronta(moldes: Dictionary, precisao: float, defeitos: Array)
signal desistiu

const N := 65
const AREA := Vector2(980, 300)
const VEL := 440.0           ## a lâmina não corre mais que isto, por mais que o dedo puxe

var tipo := ""
var fila: Array = []          ## [[parte, material]]
var _i := 0
var _ideal := PackedFloat32Array()
var _corte := PackedFloat32Array()
var _x := 0.0                 ## 0 a 1 ao longo da peça
var _y := 0.0
var _dedo := Vector2.INF
var _esc := 1.0
var _moldes := {}
var _notas: Array = []
var _defeitos: Array = []
var _fim := -1.0
var _lascas: Array = []       ## [pos, vel, vida, giro]
var _cor := Color.WHITE
var _comp := 1.0
var _r := RandomNumberGenerator.new()
var _som := 0.0
var _msg := ""

func _init(t: String, f: Array) -> void: tipo = t; fila = f

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	process_mode = PROCESS_MODE_ALWAYS
	focus_mode = FOCUS_ALL
	grab_focus()
	_comecar()

func _comecar() -> void:
	var md := FabricaItem.molde_ideal(tipo, fila[_i][0])
	var maior := 0.01
	for w: float in md.w: maior = maxf(maior, w)
	_comp = float(md.comp)
	_esc = minf(118.0 / maior, AREA.x / _comp * 6.0)
	_ideal.resize(N); _corte.resize(N); _corte.fill(-1.0)
	for i in N:
		var f: float = i / float(N - 1) * (md.w.size() - 1); var k := mini(int(f), int(md.w.size()) - 2)
		_ideal[i] = maxf(lerpf(md.w[k], md.w[k + 1], f - k) * _esc, 10.0)
	_x = 0.0; _y = _ideal[0]; _dedo = Vector2.INF; _fim = -1.0
	_cor = Color(Dados.material(fila[_i][1]).cor)
	_msg = "Siga o risco sem pressa"

func _o() -> Vector2: return Vector2((size.x - AREA.x) * 0.5, size.y * 0.52)

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT: _dedo = e.position if e.pressed else Vector2.INF
	elif e is InputEventMouseMotion and _dedo != Vector2.INF: _dedo = e.position
	elif e.is_action_pressed("ui_cancel"): accept_event(); desistiu.emit(); queue_free()

func _process(delta: float) -> void:
	queue_redraw()
	for l: Array in _lascas: l[0] += l[1] * delta; l[1].y += 900.0 * delta; l[2] -= delta
	_lascas = _lascas.filter(func(l: Array) -> bool: return l[2] > 0.0)
	if _fim >= 0.0:
		_fim += delta
		if _fim > 1.25: _proxima()
		return
	var alvo := Vector2.INF
	if _dedo != Vector2.INF: alvo = Vector2((_dedo.x - _o().x) / AREA.x, _o().y - _dedo.y)
	elif Input.is_action_pressed("ui_accept"):
		alvo = Vector2(_x + 0.2, _y - Input.get_axis("ui_up", "ui_down") * 60.0 - Input.get_joy_axis(0, JOY_AXIS_LEFT_Y) * 60.0)
	if alvo == Vector2.INF: _som = 0.0; return
	cortar_ate(alvo, delta)

## Leva a lâmina na direção de `alvo` (x de 0 a 1, y em pixels acima do meio). O teste usa isto direto.
func cortar_ate(alvo: Vector2, delta: float) -> void:
	var antes := Vector2(_x * AREA.x, _y)
	var quer := Vector2(clampf(alvo.x, _x, 1.0) * AREA.x, clampf(alvo.y, 2.0, AREA.y * 0.5))
	var passo := (quer - antes).limit_length(VEL * delta)
	if passo.x < 0.05 and alvo.x < 1.0:
		_y += passo.y * 0.4
		return
	var ate := antes + passo
	for i in range(ceili(antes.x / AREA.x * (N - 1)), mini(floori(ate.x / AREA.x * (N - 1)), N - 1) + 1):
		var k := inverse_lerp(antes.x, ate.x, i / float(N - 1) * AREA.x) if ate.x > antes.x else 1.0
		_corte[i] = lerpf(antes.y, ate.y, clampf(k, 0.0, 1.0))
	_x = ate.x / AREA.x; _y = ate.y
	_som -= delta
	if _som <= 0.0:
		_som = 0.11
		Som.tocar("serra", _r.randf_range(0.9, 1.1), 0.5)
		for i in 3: _lascas.append([_o() + Vector2(ate.x, -ate.y), Vector2(_r.randf_range(-160, 40), _r.randf_range(-260, -90)), 0.6, _r.randf() * TAU])
	if _x >= 0.9995: _terminar()

func erro() -> float:
	var s := 0.0
	for i in N: s += absf(_corte[i] - _ideal[i]) if _corte[i] >= 0.0 else 60.0
	return s / N

static func nota(err: float) -> float: return clampf(1.05 - err / 70.0, 0.0, 1.0)

func _terminar() -> void:
	for i in N: if _corte[i] < 0.0: _corte[i] = _corte[maxi(i - 1, 0)] if i > 0 and _corte[i - 1] >= 0.0 else _ideal[i]
	var e := erro()
	var nt := nota(e)
	_notas.append(nt)
	if e > 34.0 and not _defeitos.has("torta"): _defeitos.append("torta")
	for i in N: if _corte[i] < _ideal[i] * 0.42 and not _defeitos.has("ponto_fraco"): _defeitos.append("ponto_fraco")
	var w := []; var c := []
	for i in 17: w.append(_corte[i * 4] / _esc); c.append(0.0)
	_moldes[fila[_i][0]] = {"w": w, "c": c, "comp": _comp}
	_msg = "Corte de mestre" if nt > 0.96 else "Firme" if nt > 0.86 else "Dá para usar" if nt > 0.6 else "Saiu torto"
	Som.tocar("racha", 1.7, 0.6)
	if nt > 0.86: Som.tocar("conquista", 1.4, 0.5)
	Acoes.vibrar(0.4, 0.07)
	_fim = 0.0

func _proxima() -> void:
	_i += 1
	if _i < fila.size(): _comecar(); return
	var s := 0.0
	for n: float in _notas: s += n
	pronta.emit(_moldes, s / _notas.size(), _defeitos)
	queue_free()

# ---------------------------------------------------------------- desenho
func _draw() -> void:
	if _i >= fila.size(): return
	var o := _o(); var f := Tema.titulo()
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.035, 0.03, 0.93))
	# Tampo da mesa, em tábuas.
	var topo := o.y - AREA.y * 0.5 - 70.0
	for i in 6:
		var y := topo + i * 74.0
		draw_rect(Rect2(0, y, size.x, 72), Color("#5a3b26").darkened(0.10 + 0.07 * ((i * 7) % 3)))
		for k in 9: draw_rect(Rect2(fposmod(k * 211.0 + i * 97.0, size.x), y + 10 + (k * 23) % 50, 70 + (k * 31) % 90, 3), Color(0.2, 0.11, 0.06, 0.35))
	# A peça bruta, com veio; o que sobra do corte cai no fim.
	var meia := AREA.y * 0.5
	var cai := maxf(0.0, _fim) * maxf(0.0, _fim) * 620.0
	var claro := _cor.lightened(0.16)
	draw_rect(Rect2(o - Vector2(8, meia - 6), Vector2(AREA.x + 16, AREA.y)), Color(0, 0, 0, 0.35))
	for lado: float in [-1.0, 1.0]:
		var fora := PackedVector2Array(); var dentro := PackedVector2Array()
		for i in N:
			var x := i / float(N - 1)
			var w := _corte[i] if _corte[i] >= 0.0 else meia
			fora.append(o + Vector2(x * AREA.x, lado * w)); dentro.append(o + Vector2(x * AREA.x, 0))
		var ate := clampi(ceili(_x * (N - 1)), 0, N - 1)
		# parte útil
		for i in N - 1: draw_colored_polygon(PackedVector2Array([dentro[i], dentro[i + 1], fora[i + 1] if i < ate else fora[i + 1], fora[i]]) if absf(fora[i].y - dentro[i].y) > 1.0 and absf(fora[i + 1].y - dentro[i + 1].y) > 1.0 else PackedVector2Array([dentro[i], dentro[i + 1], fora[i] + Vector2(1, lado * 2)]), claro.darkened(0.05 if lado > 0 else 0.0))
		# retalho
		for i in ate:
			var a := fora[i]; var b := fora[i + 1]; var ya := o.y + lado * meia
			if absf(ya - a.y) < 1.0 or absf(ya - b.y) < 1.0: continue
			var d := Vector2(0, cai * (1.0 if lado > 0.0 else -0.35))
			draw_colored_polygon(PackedVector2Array([a + d, b + d, Vector2(b.x, ya) + d, Vector2(a.x, ya) + d]), Color(_cor.darkened(0.32), clampf(1.0 - _fim, 0.0, 1.0) if _fim >= 0.0 else 1.0))
		if ate > 1:
			draw_polyline(fora.slice(0, ate + 1), Color("#2b1a10"), 5.0)
			draw_polyline(fora.slice(0, ate + 1), Color("#ffe6b0"), 2.0)
	for k in 14: draw_rect(Rect2(o + Vector2(fposmod(k * 173.0, AREA.x - 130), -40 + (k * 37) % 80), Vector2(60 + (k * 41) % 70, 2)), Color(_cor.darkened(0.35), 0.35))
	# O risco a seguir: tracejado grosso de giz.
	if _fim < 0.0:
		for lado: float in [-1.0, 1.0]:
			for i in range(0, N - 1, 2):
				var a := o + Vector2(i / float(N - 1) * AREA.x, lado * _ideal[i]); var b := o + Vector2((i + 1.2) / float(N - 1) * AREA.x, lado * lerpf(_ideal[i], _ideal[mini(i + 1, N - 1)], 1.0))
				draw_line(a, b, Color(0.1, 0.05, 0.03, 0.8), 8.0); draw_line(a, b, Color("#fff4d0") if lado < 0 else Color(1, 0.96, 0.82, 0.35), 4.0)
		# Lâmina: cabo de madeira, folha de aço apontada para o corte.
		var p := o + Vector2(_x * AREA.x, -_y)
		var pulsa := 1.0 + 0.12 * sin(Time.get_ticks_msec() * 0.007) if _dedo == Vector2.INF else 1.0
		draw_circle(p, 22.0 * pulsa, Color(1, 0.85, 0.5, 0.22)); draw_arc(p, 22.0 * pulsa, 0, TAU, 24, Color("#ffd98a"), 3.0)
		draw_colored_polygon(PackedVector2Array([p, p + Vector2(-10, -64), p + Vector2(16, -70)]), Color("#2a2c34")); draw_colored_polygon(PackedVector2Array([p + Vector2(0, -6), p + Vector2(-6, -62), p + Vector2(12, -66)]), Color("#dfe5ee"))
		draw_colored_polygon(PackedVector2Array([p + Vector2(-13, -62), p + Vector2(19, -70), p + Vector2(28, -138), p + Vector2(4, -140)]), Color("#3a2416")); draw_colored_polygon(PackedVector2Array([p + Vector2(-8, -66), p + Vector2(15, -72), p + Vector2(23, -134), p + Vector2(8, -136)]), Color("#a8683a"))
	for l: Array in _lascas: draw_set_transform(l[0], l[3] + l[2] * 9.0); draw_rect(Rect2(-7, -2, 14, 5), claro); draw_set_transform(Vector2.ZERO)
	var nome := "%s, %s" % [Dados.parte(tipo, fila[_i][0]).nome, str(Dados.material(fila[_i][1]).nome).to_lower()]
	Arte.escrever(self, nome, Vector2(size.x * 0.5, 62), 42, Color("#ffe2a0"), true, f)
	Arte.escrever(self, _msg, Vector2(size.x * 0.5, 112), 30, Color("#9cf0b0") if _fim >= 0.0 and _notas[-1] > 0.86 else Color("#ffb59a") if _fim >= 0.0 and _notas[-1] <= 0.6 else Arte.CREME)
	if fila.size() > 1: Arte.escrever(self, "Corte %d de %d" % [_i + 1, fila.size()], Vector2(size.x * 0.5, size.y - 40), 26, Color(Arte.CREME, 0.8))
