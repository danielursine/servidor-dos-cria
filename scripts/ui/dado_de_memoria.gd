class_name DadoDeMemoria
extends Control
## O dado de 20 lados que decide a peça feita de memória. Gira, para, soma a prática e mostra o que saiu.

signal pronto

const GIRO := 1.35
var r := {}
var soma: Array = []
var _t := 0.0
var _n := 20
var _troca := 0.0
var _fim := false

func _init(resultado: Dictionary, bonus: Array) -> void: r = resultado; soma = bonus

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	process_mode = PROCESS_MODE_ALWAYS
	mouse_filter = MOUSE_FILTER_STOP
	focus_mode = FOCUS_ALL
	grab_focus()

func _gui_input(e: InputEvent) -> void:
	if (e is InputEventMouseButton and e.pressed or e.is_action_pressed("ui_accept") or e.is_action_pressed("ui_cancel")):
		accept_event()
		if _t < GIRO: _t = GIRO
		elif _t > GIRO + 0.5 and not _fim: _fim = true; pronto.emit(); queue_free()

func _process(delta: float) -> void:
	var antes := _t
	_t += delta; _troca -= delta
	if _t < GIRO and _troca <= 0.0:
		_troca = lerpf(0.04, 0.22, pow(_t / GIRO, 2.0)); _n = randi_range(1, 20)
		Som.tocar("tecla", 1.2 + randf() * 0.4, 0.6)
	if antes < GIRO and _t >= GIRO:
		_n = int(r.dado)
		Som.tocar("conquista" if int(r.q) >= 3 else "metal" if int(r.q) == 2 else "racha", 1.0)
		Acoes.vibrar(0.5, 0.08)
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.03, 0.07, 0.86))
	var c := Vector2(size.x * 0.5, size.y * 0.40)
	var parou := _t >= GIRO
	var k := clampf((_t - GIRO) / 0.25, 0.0, 1.0)
	var raio := 128.0 * (1.0 + 0.22 * sin(PI * k)) if parou else 128.0
	var a := 0.0 if parou else (GIRO - _t) * (GIRO - _t) * 11.0
	var pulo := 0.0 if parou else absf(sin(_t * 9.0)) * 46.0 * (1.0 - _t / GIRO)
	c.y -= pulo
	var cor := Raridade.cor(int(r.q)) if parou else Color("#3c4a78")
	if parou: for i in 14: draw_line(c + Vector2.from_angle(i * TAU / 14 + _t * 0.25) * (raio + 14), c + Vector2.from_angle(i * TAU / 14 + _t * 0.25) * (raio + 30 + 20 * k), Color(cor.lightened(0.3), 0.7 * k), 6.0)
	# Icosaedro visto de frente: hexágono, triângulo do meio e as faces em volta, cada uma num tom.
	var h: Array = []; var tr: Array = []
	for i in 6: h.append(c + Vector2.from_angle(a - PI / 2 + i * TAU / 6) * raio)
	for i in 3: tr.append(c + Vector2.from_angle(a - PI / 2 + i * TAU / 3) * raio * 0.60)
	draw_colored_polygon(PackedVector2Array(h.map(func(p: Vector2) -> Vector2: return c + (p - c) * 1.07)), Color("#1a1420"))
	draw_colored_polygon(PackedVector2Array(h.map(func(p: Vector2) -> Vector2: return c + (p - c) * 1.035)), Color("#d8b068"))
	for i in 3:
		var t0: Vector2 = tr[i]; var t1: Vector2 = tr[(i + 1) % 3]
		var h0: Vector2 = h[i * 2]; var h1: Vector2 = h[i * 2 + 1]; var h2: Vector2 = h[(i * 2 + 2) % 6]
		draw_colored_polygon(PackedVector2Array([t0, h1, t1]), cor.darkened(0.12 + 0.10 * i))
		draw_colored_polygon(PackedVector2Array([t0, h0, h1]), cor.darkened(0.30 + 0.08 * i))
		draw_colored_polygon(PackedVector2Array([t1, h1, h2]), cor.darkened(0.38 - 0.08 * i))
	draw_colored_polygon(PackedVector2Array(tr), cor.lightened(0.12))
	for i in 3:
		for q: Array in [[tr[i], tr[(i + 1) % 3]], [tr[i], h[i * 2]], [tr[i], h[i * 2 + 1]], [tr[i], h[(i * 2 + 5) % 6]]]: draw_line(q[0], q[1], Color(0.08, 0.05, 0.1, 0.75), 4.0)
	Arte.escrever(self, str(_n), c + Vector2(0, 4), 76, Color("#fff6da"), true, Tema.negrito(), 12)
	if not parou:
		Arte.escrever(self, "De memória...", Vector2(size.x * 0.5, size.y * 0.76), 34, Color("#ffe2a0"), true, Tema.titulo())
		return
	var conta := str(int(r.dado))
	for b: Array in soma: conta += "   +%d %s" % [int(b[1]), b[0]]
	if not soma.is_empty(): Arte.escrever(self, conta + "   =   " + str(int(r.total)), Vector2(size.x * 0.5, size.y * 0.67), 28, Color(Arte.CREME, k))
	Arte.escrever(self, "%s  ·  %s" % [Raridade.letra(int(r.q)), Dados.qualidade(int(r.q)).nome], Vector2(size.x * 0.5, size.y * 0.76), 48, Color(cor.lightened(0.3), k), true, Tema.titulo(), 8)
	var extra := "" 
	if r.traco != "": extra = "Característica: %s. %s" % [Marcenaria.tracos()[r.traco].nome, Marcenaria.tracos()[r.traco].texto]
	elif r.defeito != "": extra = "Defeito: %s" % Dados.forja.defeitos[r.defeito].texto
	Arte.escrever(self, extra, Vector2(size.x * 0.5, size.y * 0.85), 27, Color("#9cf0b0") if r.traco != "" else Color("#ffb59a"))
	if _t > GIRO + 0.8: Arte.escrever(self, "Toque para pegar", Vector2(size.x * 0.5, size.y * 0.94), 24, Color(Arte.CREME, 0.5 + 0.3 * sin(_t * 4.0)))
