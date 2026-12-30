class_name Minimapa
extends Control
## Pergaminho com o pedaço do mundo em volta do jogador. O norte fica sempre para cima.
## O que nunca foi andado continua papel: a máscara de cada mundo mora no save (d.explorado).

const LADO := 212.0
const FURO := Rect2(30, 30, 152, 152)      ## miolo da moldura, em pontos da tela
const N := 64                              ## máscara de N x N casas sobre o mundo inteiro
const ALCANCE := 74.0                      ## metros que cabem no pergaminho
const VISTA := 24.0                        ## até onde andar revela
const CASAS := {"forja": "forjar", "casa_prata": "casa", "casa": "casa", "torre_prata": "arco_pedra", "mural": "placa", "fonte_hermes": "estrela", "ruina": "arco_pedra", "banca": "moeda", "templo": "arco_pedra", "stoa": "casa", "terraco": "casa", "fonte_afrodite": "estrela", "arvore_gigante": "arvore"}

var _mapa: ColorRect
var _sinais: FolhaSolta
var _masc: ImageTexture
var _casa := Vector2i(-1, -1)
var _mundo: Mundo
var _copas := PackedVector2Array()

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2.ONE * LADO
	size = custom_minimum_size
	_mapa = ColorRect.new()
	_mapa.position = FURO.position - Vector2.ONE * 3; _mapa.size = FURO.size + Vector2.ONE * 6
	_mapa.mouse_filter = MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = load("res://recursos/sombreadores/minimapa.gdshader")
	m.set_shader_parameter("ruido", load("res://recursos/texturas/comum/ruido.png"))
	_mapa.material = m
	add_child(_mapa)
	_sinais = FolhaSolta.nova(self, _pintar)

static func mascara(id: String) -> PackedByteArray:
	var m: Variant = Jogo.d.explorado.get(id)
	if not m is PackedByteArray or m.size() != N * N:
		m = PackedByteArray()
		m.resize(N * N)
		Jogo.d.explorado[id] = m
	return m

## Abre a máscara em volta de p. Devolve verdadeiro se algo novo apareceu.
static func revelar(id: String, p: Vector2, tam: float) -> bool:
	var m := mascara(id)
	var passo := tam / N
	var c := (p + Vector2.ONE * tam * 0.5) / passo
	var r := int(ceilf(VISTA / passo))
	var novo := false
	for y in range(maxi(0, int(c.y) - r), mini(N, int(c.y) + r + 1)):
		for x in range(maxi(0, int(c.x) - r), mini(N, int(c.x) + r + 1)):
			var d := (Vector2(x + 0.5, y + 0.5) - c).length() * passo
			var v := int(255.0 * (1.0 - smoothstep(VISTA - 8.0, VISTA, d)))
			if v > m[y * N + x]: m[y * N + x] = v; novo = true
	if novo: Jogo.d.explorado[id] = m
	return novo

static func conhecido(id: String, p: Vector2, tam: float) -> bool:
	var c := Vector2i(((p + Vector2.ONE * tam * 0.5) / tam * N).floor())
	return c.x >= 0 and c.y >= 0 and c.x < N and c.y < N and mascara(id)[c.y * N + c.x] > 110

func _abrir(m: Mundo) -> void:
	_mundo = m
	_casa = Vector2i(-1, -1)
	var mt: ShaderMaterial = _mapa.material
	mt.set_shader_parameter("mapa", m.chao.material.get_shader_parameter("mapa"))
	mt.set_shader_parameter("janela", ALCANCE / m.tam)
	var cor: Array = m.def.get("minimapa", [])
	for i in cor.size(): mt.set_shader_parameter(["mato", "mata", "trilha", "agua"][i], Color(cor[i]))
	_masc = null
	_copas = copas(m)

func _process(_d: float) -> void:
	var j: Jogador = Jogo.jogador if is_instance_valid(Jogo.jogador) else null
	if j == null or not is_instance_valid(Jogo.mundo) or Jogo.mundo.chao == null: return
	if _mundo != Jogo.mundo: _abrir(Jogo.mundo)
	var p := Vector2(j.global_position.x, j.global_position.z)
	var casa := Vector2i((p / 2.5).floor())
	if casa != _casa:
		_casa = casa
		if revelar(_mundo.id, p, _mundo.tam) or _masc == null:
			var im := Image.create_from_data(N, N, false, Image.FORMAT_R8, mascara(_mundo.id))
			if _masc == null:
				_masc = ImageTexture.create_from_image(im)
				_mapa.material.set_shader_parameter("explorado", _masc)
			else: _masc.update(im)
	_mapa.material.set_shader_parameter("centro", p / _mundo.tam + Vector2.ONE * 0.5)
	_sinais.conferir([Vector2i((p * 2.0).round()), int(j.rotation.y * 24.0), _casa])

## Copas conhecidas, para o papel não ser só mancha.
static func copas(m: Mundo) -> PackedVector2Array:
	var r := PackedVector2Array()
	for n in m.get_children():
		if n is NoColeta and (str(n.id).begins_with("arvore") or str(n.id) in ["carvalho", "murta"]) and n.visible: r.append(Vector2(n.position.x, n.position.z))
	return r

## Onde estão os goblins que levaram coisa do jogador neste mundo.
static func furtos(id: String) -> Array:
	return Jogo.d.furtos.filter(func(x: Dictionary) -> bool: return x.mundo == id).map(func(x: Dictionary) -> Vector2: return Dados.v2(x.pos))

## Carinha verde de orelhas compridas: o ladrão. Vale mesmo onde ninguém andou.
static func marca_de_furto(f: CanvasItem, c: Vector2, t: float) -> void:
	var u := t / 26.0
	var tinta := Color("#16120f"); var pele := Color("#8fc24a")
	for q: Array in [[2.5, tinta], [0.0, pele]]:
		var g: float = q[0]
		f.draw_colored_polygon(PackedVector2Array([c + Vector2(-17 - g * 1.4, -5 - g) * u, c + Vector2(-5, -7 - g) * u, c + Vector2(-5, 3 + g) * u]), q[1])
		f.draw_colored_polygon(PackedVector2Array([c + Vector2(17 + g * 1.4, -5 - g) * u, c + Vector2(5, -7 - g) * u, c + Vector2(5, 3 + g) * u]), q[1])
		f.draw_colored_polygon(PackedVector2Array([c + Vector2(-9 - g, -8 - g) * u, c + Vector2(9 + g, -8 - g) * u, c + Vector2(9 + g, 3) * u, c + Vector2(3 + g, 10 + g) * u, c + Vector2(-3 - g, 10 + g) * u, c + Vector2(-9 - g, 3) * u]), q[1])
	for s: float in [-1.0, 1.0]: f.draw_rect(Rect2(c + Vector2(4.5 * s - 2.0, -3) * u, Vector2(4, 4) * u), Color("#ffe04a"))
	f.draw_rect(Rect2(c + Vector2(-4, 5) * u, Vector2(8, 2) * u), tinta)

func _onde(p: Vector2, eu: Vector2) -> Vector2: return FURO.get_center() + (p - eu) / ALCANCE * FURO.size.x

func _pintar(f: FolhaSolta) -> void:
	Arte.peca(f, "mapa", Rect2(Vector2.ZERO, Vector2.ONE * LADO))
	var j: Jogador = Jogo.jogador if is_instance_valid(Jogo.jogador) else null
	if j and _mundo:
		var eu := Vector2(j.global_position.x, j.global_position.z)
		var dentro := FURO.grow(-9)
		for p in _copas:
			var q := _onde(p, eu)
			if dentro.has_point(q) and conhecido(_mundo.id, p, _mundo.tam): Arte.icone(f, "arvore", q, 15)
		for e: Dictionary in _mundo.def.estruturas:
			var p := Dados.v2(e.pos)
			var q := _onde(p, eu)
			if CASAS.has(e.tipo) and dentro.has_point(q) and conhecido(_mundo.id, p, _mundo.tam): Arte.icone(f, CASAS[e.tipo], q, 25 if e.tipo == "forja" else 21)
		for e: Dictionary in _mundo.def.passagens:
			var p := Dados.v2(e.pos)
			if dentro.has_point(_onde(p, eu)) and conhecido(_mundo.id, p, _mundo.tam): Arte.icone(f, "arco_pedra", _onde(p, eu), 21)
		# A estrela aponta o próximo arco que ainda não se atravessou: fora do papel, fica na beirada.
		for e: Dictionary in _mundo.def.passagens:
			if Jogo.d.mundos_livres.has(e.destino): continue
			var q := _onde(Dados.v2(e.pos), eu)
			Arte.icone(f, "estrela", q.clamp(dentro.position, dentro.end), 20)
			break
		for p in furtos(_mundo.id): marca_de_furto(f, _onde(p, eu).clamp(dentro.position, dentro.end), 26)
		f.draw_set_transform(FURO.get_center(), -j.rotation.y)
		Arte.em(f, "seta", Vector2.ZERO, 25)
		f.draw_set_transform(Vector2.ZERO)
	Arte.em(f, "norte", Vector2(LADO - 34, 17), 44)
	Arte.escrever(f, "N", Vector2(LADO - 34, 17), 21, Arte.CREME, true, null, 0)
