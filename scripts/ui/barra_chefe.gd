class_name BarraDeChefe
extends Control
## Vida do chefe, grande, no alto e no meio. Aparece quando a briga começa e some quando acaba.
## Quem é chefe entra no grupo "chefe" e responde `placa()`:
##   {nome, titulo, nivel, fase, fases: [frações onde muda], trechos: [[vida, vida_max], ...]}, ou {} fora de briga.
## O pedaço arrancado fica branco um instante e escorre atrás do vermelho.

const LARG := 680.0
var _a := 0.0
var _d := {}               ## última placa vista, para sumir desenhada
var _fica: Array = []      ## por trecho: até onde vai o branco
var _espera := 0.0
var _tremor := 0.0
var _vira := 0.0           ## clarão de fase nova
var _folha: FolhaSolta

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	_folha = FolhaSolta.nova(self, _pintar)

static func em_briga() -> Dictionary:
	for c: Node in Jogo.get_tree().get_nodes_in_group("chefe"):
		var p: Dictionary = c.placa()
		if not p.is_empty(): return p
	return {}

func _process(delta: float) -> void:
	var p := em_briga() if is_instance_valid(Jogo.jogador) and not Jogo.jogador.morto else {}
	if not p.is_empty():
		if _d.is_empty() or _d.nome != p.nome or _a <= 0.0: _fica = (p.trechos as Array).map(func(t: Array) -> float: return float(t[0]) / float(t[1]))
		else:
			for i in p.trechos.size(): if float(p.trechos[i][0]) < float(_d.trechos[i][0]) - 0.01: _espera = 0.38; _tremor = 1.0
			if int(p.fase) > int(_d.fase): _vira = 1.0; Som.tocar("carga_cheia", 0.6)
		_d = p
	_a = move_toward(_a, 0.0 if p.is_empty() else 1.0, delta * (1.6 if p.is_empty() else 3.0))
	visible = _a > 0.0 and Jogo.ui.hud.visible
	if _a <= 0.0: _d = {}; return
	_espera -= delta
	_tremor = maxf(0.0, _tremor - delta * 5.0); _vira = maxf(0.0, _vira - delta * 0.9)
	for i in _fica.size():
		var q := clampf(float(_d.trechos[i][0]) / float(_d.trechos[i][1]), 0.0, 1.0)
		_fica[i] = maxf(q, float(_fica[i]) - (delta * 0.45 if _espera <= 0.0 else 0.0))
	modulate.a = _a
	_folha.conferir([_d.trechos, _fica.duplicate(), snappedf(_tremor, 0.1), snappedf(_vira, 0.05), int(_d.fase), size.x])

func _pintar(f: FolhaSolta) -> void:
	if _d.is_empty(): return
	var c := Vector2(size.x * 0.5, 66.0 + Arte.seguro(self).y) + Vector2(sin(_tremor * 22.0) * 5.0 * _tremor, 0)
	# Estreita quando a tela é curta: nunca encosta no mapa nem no relógio.
	var k := minf(1.0, (size.x - 620.0) / LARG)
	Arte.escrever(f, _d.nome, c + Vector2(0, -31), 31, Color("#ffe2b0"), true, Tema.titulo(), 7)
	if _vira > 0.0: Arte.em(f, "brilho", c, 420.0 * k, Color(1.0, 0.30, 0.22, 0.8 * _vira))
	var meio := (LARG * 0.5 - 62.0) * k; var h := 10.0
	var t := Tracado.new()
	var faixa := func(a: float, b: float, cima: Color, baixo: Color, y0: float, y1: float) -> void:
		if b > a: t.fita(PackedVector2Array([c + Vector2(a, y0), c + Vector2(b, y0)]), PackedVector2Array([c + Vector2(a, y1), c + Vector2(b, y1)]), cima, baixo)
	faixa.call(-meio, meio, Color("#1c1218"), Color("#0c080c"), -h, h)
	var n: int = _d.trechos.size(); var larg := 2.0 * meio / n
	for i in n:
		var q := clampf(float(_d.trechos[i][0]) / float(_d.trechos[i][1]), 0.0, 1.0)
		var x := -meio + larg * i + (2.0 if i > 0 else 0.0); var l := larg - (2.0 if i > 0 else 0.0)
		# Duas cabeças: cada metade se esvazia para fora, a partir do meio.
		var de := func(u: float) -> float: return x + l * (1.0 - u) if n == 2 and i == 1 else x + l * u
		var a: float = de.call(0.0); var b: float = de.call(q); var g: float = de.call(float(_fica[i]))
		faixa.call(minf(b, g), maxf(b, g), Color("#ffffff"), Color("#ffd8c8"), -h, h)
		faixa.call(minf(a, b), maxf(a, b), Color("#f0483a").lerp(Color.WHITE, _tremor * 0.35), Color("#b01c26"), -h, 0.0)
		faixa.call(minf(a, b), maxf(a, b), Color("#b01c26"), Color("#5e0c18"), 0.0, h)
		faixa.call(minf(a, b), maxf(a, b), Color(1, 1, 1, 0.30), Color(1, 1, 1, 0.04), -h + 1.5, -h + 5.5)
		for m: float in _d.fases:
			var y: float = de.call(m)
			t.fio(PackedVector2Array([c + Vector2(y, -h), c + Vector2(y, h)]), 5.0, Color(0.05, 0.03, 0.05, 0.9)); t.fio(PackedVector2Array([c + Vector2(y, -h), c + Vector2(y, h)]), 2.0, Color("#ffd98a"))
	if n > 1: t.fio(PackedVector2Array([c + Vector2(0, -h), c + Vector2(0, h)]), 5.0, Arte.LATAO)
	t.soltar(f)
	Arte.peca(f, "r_chefe", Rect2(c - Vector2(LARG * 0.5 * k, 42), Vector2(LARG * k, 84)))
	# Embaixo: título à esquerda, nível à direita, uma gema por fase no meio.
	Arte.escrever(f, "Nv. %d" % int(_d.nivel), c + Vector2(meio - 34, 27), 20, Color("#ffcf5a"))
	Arte.escrever(f, _d.titulo, c + Vector2(-meio + 4, 27), 19, Color(Arte.CREME, 0.88), false)
	var u: int = _d.total
	for i in u:
		var viva := i + 1 == int(_d.fase)
		Arte.em(f, "r_gema_r" if i + 1 <= int(_d.fase) else "r_gema", c + Vector2((i - (u - 1) * 0.5) * 30.0, 32), 34 + 8 * _vira * int(viva) if viva else 25, Color.WHITE if viva else Color(0.55, 0.5, 0.55, 0.9) if i + 1 < int(_d.fase) else Color(0.25, 0.25, 0.32, 0.9))
