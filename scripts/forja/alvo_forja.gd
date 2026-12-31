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
var vivo := {}                   ## {est, modo, carga, nome}: o que o golpe faria aqui, antes de a mão descer
var celulas: Array = []          ## 0..2,5 por trecho do gume, no rebolo
var foco := -1                   ## trecho encostado no rebolo
var passo := -1                  ## em que parte do trabalho a peça está
const PASSOS := ["material", "fogo", "bigorna", "têmpera", "rebolo", "montagem"]
const AZUL := Color("#7fb8f0")
var _pisca := 0.0
var _cor := VERDE
var _t := 0.0
var _aros: PackedVector4Array = []
var _tintas: PackedVector4Array = []
var _tela: ColorRect             ## um quadrado só para todas as argolas
var _mat: ShaderMaterial

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://recursos/sombreadores/alvo.gdshader")
	_tela = ColorRect.new()
	_tela.material = _mat
	_tela.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tela.show_behind_parent = true
	add_child(_tela)

func acusar(j: int) -> void:
	_pisca = 1.0
	_cor = CORES[j]

func _process(delta: float) -> void:
	_t += delta
	_pisca = maxf(0.0, _pisca - delta * 4.5)
	queue_redraw()
	_tela.visible = ligado
	if ligado: _alvo()

static func cor_de(falta: float, perfeita_: float, boa_: float) -> Color:
	var d := absf(falta)
	return VERDE if d <= perfeita_ else AMARELO if d <= boa_ else Arte.CREME

## Azul resiste, verde cede, vermelho passou.
static func cor_calor(est: float) -> Color: return AZUL if est < MetalVivo.CEDE else VERDE if est <= 1.15 else VERMELHO
static func fala_calor(est: float) -> String: return "frio: resiste" if est < MetalVivo.CEDE else "cede" if est <= 1.15 else "quente demais"

func _draw() -> void:
	if passo >= 0: _caminho()
	if not celulas.is_empty(): _gume()
	if ligado and not vivo.is_empty(): _previsao()
	elif ligado:
		for i in 4:
			var d := Vector2.from_angle(PI * 0.5 * i)
			draw_line(centro + d * (raio - 12.0), centro + d * (raio + 12.0), Color(0.06, 0.03, 0.02, 0.8), 4.0)
	if not regua.is_empty(): _regua()

## Seis nomes no alto: onde a peça está e o que ainda falta.
func _caminho() -> void:
	var x := 400.0
	for i in PASSOS.size():
		var cor := Arte.CREME if i == passo else Color(VERDE, 0.75) if i < passo else Color(Arte.CREME, 0.35)
		var larg := Arte.escrever(self, PASSOS[i], Vector2(x, 20.0), 24 if i == passo else 20, cor, false, null, 4)
		if i == passo: draw_rect(Rect2(x, 32.0, larg, 3.0), Arte.LATAO)
		x += larg + 14.0
		if i < PASSOS.size() - 1: draw_rect(Rect2(x - 2.0, 17.0, 4.0, 4.0), Color(Arte.CREME, 0.4))
		x += 14.0

func _seta_de(p: Vector2, d: Vector2, tam: float, cor: Color) -> void:
	var l := d.orthogonal() * tam * 0.5
	draw_primitive([p + d * (tam + 4.0), p + l * 1.35 - d * 2.0, p - l * 1.35 - d * 2.0], [Color(0.05, 0.03, 0.02), Color(0.05, 0.03, 0.02), Color(0.05, 0.03, 0.02)], [])
	draw_primitive([p + d * tam, p + l, p - l], [cor, cor, cor], [])

## Setas para os lados: estica. Setas para cima e para baixo: engrossa. Uma só, torta: entorta.
func _previsao() -> void:
	var cor := cor_calor(vivo.est)
	var modo := str(vivo.modo)
	var r := raio + 13.0 + 3.0 * sin(_t * 7.0)
	match modo:
		"alonga": for d: Vector2 in [Vector2.LEFT, Vector2.RIGHT]: _seta_de(centro + d * r, d, 20.0, cor)
		"engrossa": for d: Vector2 in [Vector2.UP, Vector2.DOWN]: _seta_de(centro + d * r, d, 20.0, cor)
		"curva":
			var d := Vector2(0, -signf(vivo.get("lado", 1.0)))
			for l: float in [-1.0, 1.0]: _seta_de(centro + Vector2(l * r * 0.86, d.y * 16.0), Vector2(l * 0.45, d.y).normalized(), 20.0, cor)
		"solda":
			for i in 4:
				var d := Vector2.from_angle(PI * 0.25 + PI * 0.5 * i)
				_seta_de(centro + d * (r + 20.0), -d, 15.0, Color("#ffb03a"))
	var nome := str(vivo.get("nome", ""))
	var em := centro + Vector2(0, raio + 58.0)
	if em.y > size.y - 110.0: em.y = centro.y - raio - 58.0
	if nome != "": Arte.escrever(self, nome, em, 26, Color("#ffb03a") if modo == "solda" else cor.lightened(0.25), true, null, 6)

func _mira_viva() -> void:
	_aros.clear(); _tintas.clear()
	var cor := cor_calor(vivo.est)
	var carga := clampf(float(vivo.get("carga", 0.0)), 0.0, 1.0)
	_aro(raio, 17.0, Color(0.06, 0.03, 0.02, 0.72))
	_aro(raio, 9.0, cor)
	# A força enche de dentro para fora: solta-se quando o miolo chega onde se quer.
	if carga > 0.0: _aro(raio * carga * 0.92, 0.0, Color(Arte.CREME.lerp(Color("#ff8a22"), carga), 0.42), true)
	_aro(3.5, 0.0, Arte.CREME, true)
	if _pisca > 0.0: _aro(raio + (1.0 - _pisca) * 42.0, 16.0 * _pisca, Color(_cor, _pisca))

func _gume() -> void:
	var larg := 520.0; var alt := 26.0
	var o := Vector2((size.x - larg) * 0.5, size.y - 176.0)
	draw_style_box(Arte.caixa("placa"), Rect2(o - Vector2(20, 14), Vector2(larg + 40, 72)))
	var p := larg / celulas.size()
	for i in celulas.size():
		var x: float = celulas[i]
		var r := Rect2(o.x + i * p + 2.0, o.y, p - 4.0, alt)
		draw_rect(r, Color(0.05, 0.03, 0.02, 0.9))
		var cor := Color("#8a7f78").lerp(Color("#dfeaff"), clampf(x / 0.8, 0.0, 1.0)) if x < 0.8 else VERDE if x <= 1.7 else Color("#3a5ae0")
		draw_rect(Rect2(r.position, Vector2(r.size.x, r.size.y)).grow_individual(-2, -2 - (alt - 4.0) * (1.0 - clampf(x / 0.8, 0.0, 1.0)), -2, -2), cor)
		if i == foco: draw_rect(r.grow(3.0), Color(1, 1, 1, 0.6 + 0.3 * sin(_t * 9.0)), false, 3.0)
	Arte.escrever(self, "fosco não corta, azul perdeu a têmpera", Vector2(o.x + larg * 0.5, o.y + 42.0), 19, Color(Arte.CREME, 0.8), true, null, 3)

func _aro(r: float, larg: float, cor: Color, cheio := false) -> void:
	if _aros.size() >= 10: return
	_aros.append(Vector4(r, larg * 0.5, 1.0 if cheio else 0.0, 0.0))
	_tintas.append(Vector4(cor.r, cor.g, cor.b, cor.a))

func _alvo() -> void:
	if not vivo.is_empty(): _mira_viva()
	else: _notas()
	var maior := 0.0
	for v in _aros: maior = maxf(maior, v.x + v.y)
	var lado := maior * 2.0 + 4.0
	_tela.size = Vector2(lado, lado)
	_tela.position = centro - _tela.size * 0.5
	_mat.set_shader_parameter("lado", lado)
	_mat.set_shader_parameter("quantos", _aros.size())
	var n := _aros.size()
	_aros.resize(10); _tintas.resize(10)
	_mat.set_shader_parameter("aros", _aros)
	_mat.set_shader_parameter("cores", _tintas)
	_aros.resize(n)

func _notas() -> void:
	_aros.clear(); _tintas.clear()
	var falta: float = notas[0] if not notas.is_empty() else 9.0
	var c := cor_de(falta, perfeita, boa)
	var agora := absf(falta) <= boa
	# O miolo tinge só na hora: a peça continua à vista por baixo.
	_aro(raio - 4.0, 0.0, Color(c, 0.34 if agora else 0.10), true)
	_aro(raio, 19.0, Color(0.06, 0.03, 0.02, 0.72))
	_aro(raio, 12.0, c if agora else Arte.LATAO)
	_aro(raio + 3.5, 2.0, Color(1, 1, 1, 0.55))
	_aro(3.0, 0.0, Arte.CREME, true)
	for i in range(mini(notas.size(), 2) - 1, -1, -1):
		var f: float = notas[i]
		if not is_finite(f) or f < -boa or f > 1.5: continue
		var r := raio + maxf(f, 0.0) * 135.0
		var a := clampf(1.4 - f, 0.12, 1.0) * (1.0 if i == 0 else 0.45)
		_aro(r, 15.0 if i == 0 else 8.0, Color(0.06, 0.03, 0.02, 0.6 * a))
		_aro(r, 9.0 if i == 0 else 4.0, Color(cor_de(f, perfeita, boa), a))
	if _pisca > 0.0: _aro(raio + (1.0 - _pisca) * 42.0, 16.0 * _pisca, Color(_cor, _pisca))

func _seta(p: Vector2, x: float, topo: float, ponta: float, cor: Color) -> void:
	draw_primitive([p + Vector2(-x, topo), p + Vector2(x, topo), p + Vector2(0, ponta)], [cor, cor, cor], [])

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
		if z[2] != "": Arte.escrever(self, z[2], Vector2(r.get_center().x, o.y + 34.0), 19, Arte.CREME if dentro else Color(Arte.CREME, 0.6), true, null, 3)
		de = z[0]
	var p := Vector2(o.x + aqui * larg, o.y - 4.0)
	_seta(p, 13.0, -13.0, 9.0, Color(0.05, 0.03, 0.02))
	_seta(p, 9.0, -11.0, 4.0, Arte.CREME)
	draw_line(p + Vector2(0, 6), p + Vector2(0, 26), Color(0.05, 0.03, 0.02), 5.0)
	draw_line(p + Vector2(0, 5), p + Vector2(0, 25), Arte.CREME, 2.5)
