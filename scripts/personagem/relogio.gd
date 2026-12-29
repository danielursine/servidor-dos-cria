class_name RelogioDeBolso
extends Node3D
## Relógio de bolso aberto na mão do ferreiro. O ponteiro grosso é a VIDA: cada número do
## mostrador vale um coração (V = cinco). A hora do mundo fica escrita na janela de baixo.
## É montado em metros e a câmera o segura sempre inteiro na tela (ver CameraJogador).
## Mostrador, corações e textos não dependem de luz: têm que ser lidos na noite mais escura.

const RAIO := 0.070            ## do mostrador
const VERMELHO := Color("#e2262e")
const VAZIO := Color("#5d5654")

var _ponteiro: Node3D
var _marca: MeshInstance3D
var _fileira: Node3D
var _hora: Label3D
var _astro: MeshInstance3D
var _angulo := 0.0
var _alvo := 0.0
var _antes := ""

func _ready() -> void:
	var metal := Malha.new()
	metal.varia = 0.03
	_caixa(metal)
	_corrente(metal)
	_mao(metal)
	var corpo := metal.no(self)
	corpo.material_override = Malha.material_novo(0.0, {"aceso": 1.3})
	_disco("mostrador", Vector3(0, 0, 0.0172), RAIO)
	# Janela do céu, em cima; a da hora, embaixo.
	_astro = _disco("astros", Vector3(0, 0.024, 0.0176), 0.0135, Vector3(0.5, 1, 1))
	var j := Malha.new()
	for i in 14:
		var a := TAU * i / 14
		j.em(Vector3(cos(a) * 0.0143, 0.024 + sin(a) * 0.0143, 0.0180), Vector3(0, 0, rad_to_deg(a))).caixa(Vector3(0.0022, 0.0069, 0.0016), Color("#b98a34"))
	j.em(Vector3(0, -0.0265, 0.0176)).caixa(Vector3(0.0400, 0.0165, 0.0010), Color("#b98a34"))
	j.em(Vector3(0, -0.0265, 0.0181)).caixa(Vector3(0.0372, 0.0138, 0.0010), Color("#2a1b14"))
	_solido(j.pronta())
	_hora = Label3D.new()
	_hora.font = Tema.titulo()
	_hora.font_size = 96
	_hora.pixel_size = 0.000135
	_hora.outline_size = 0
	_hora.modulate = Color("#ffe3a0")
	_hora.position = Vector3(0, -0.0263, 0.0190)
	add_child(_hora)
	_ponteiro = Node3D.new()
	_ponteiro.position.z = 0.0200
	add_child(_ponteiro)
	var p := Malha.new()
	var preto := Color("#1d1512")
	p.em(Vector3(0, 0.016, 0)).caixa(Vector3(0.0034, 0.050, 0.0014), preto)
	p.em(Vector3(0, 0.041, 0), Vector3(0, 0, 45)).caixa(Vector3(0.0085, 0.0085, 0.0014), preto)
	p.em(Vector3(0, 0.049, 0)).cilindro(0.0028, 0.0, 0.010, 4, preto)
	p.em(Vector3(0, 0, -0.0005), Vector3(90, 0, 0)).cilindro(0.0062, 0.0050, 0.0030, 10, Color("#c9983c"))
	var ponta := _solido(p.pronta())
	ponta.reparent(_ponteiro, false)
	_marca = _coracao_no(self, 0.0068)
	_fileira = Node3D.new()
	add_child(_fileira)
	visible = false

## Caixa de latão com aro chanfrado, coroa, argola e a tampa aberta à esquerda.
func _caixa(m: Malha) -> void:
	var ouro := Color("#cf9c3a"); var claro := Color("#ecc46a"); var fundo := Color("#8c6424")
	m.tex("comum_metal_latao", 0.55)
	m.em(Vector3(0, 0, -0.012), Vector3(90, 0, 0)).cilindro(0.074, 0.084, 0.012, 28, fundo)
	m.em(Vector3.ZERO, Vector3(90, 0, 0)).cilindro(0.084, 0.084, 0.010, 28, ouro)
	m.em(Vector3(0, 0, 0.010), Vector3(90, 0, 0)).cilindro(0.084, 0.0705, 0.0070, 28, claro)
	m.em(Vector3(0, 0.082, 0.002)).cilindro(0.011, 0.009, 0.010, 8, ouro)
	m.em(Vector3(0, 0.092, 0.002)).cilindro(0.013, 0.012, 0.009, 10, claro)
	_argola(m, Vector3(0, 0.112, 0.002), 0.015, 0.0045, claro)
	# Tampa: a dobradiça fica no lado esquerdo e o lado de dentro olha para o ferreiro.
	m.em(Vector3(-0.086, 0, 0.008)).caixa(Vector3(0.008, 0.032, 0.009), fundo)
	m.base = Transform3D(Basis(Vector3.UP, deg_to_rad(66)), Vector3(-0.088, 0, 0.010)) * Transform3D(Basis.IDENTITY, Vector3(-0.080, 0, 0))
	m.em(Vector3(0, 0, -0.008), Vector3(90, 0, 0)).cilindro(0.070, 0.080, 0.008, 28, fundo)
	m.em(Vector3.ZERO, Vector3(90, 0, 0)).cilindro(0.080, 0.074, 0.004, 28, claro)
	m.em(Vector3(0, 0, 0.004), Vector3(90, 0, 0)).cilindro(0.068, 0.066, 0.0008, 28, Color("#a87a30"))
	for q: Array in [[0.046, 0.0016, ouro], [0.030, 0.0024, fundo], [0.012, 0.0032, claro]]:
		m.em(Vector3(0, 0, 0.004), Vector3(90, 0, 0)).cilindro(q[0], q[0] * 0.95, q[1], 20, q[2])
	m.base = Transform3D.IDENTITY

func _argola(m: Malha, c: Vector3, r: float, g: float, cor: Color, lados := 10, eixo := Vector3.ZERO) -> void:
	var b := Basis.from_euler(eixo)
	for i in lados:
		var a := TAU * (i + 0.5) / lados
		m.t = Transform3D(b * Basis(Vector3.BACK, a), c + b * Vector3(cos(a) * r, sin(a) * r, 0))
		m.caixa(Vector3(g, TAU * r / lados * 1.12, g), cor)

## Elos que saem da argola e caem para trás da mão.
func _corrente(m: Malha) -> void:
	var a := Vector3(0.010, 0.120, 0.0); var b := Vector3(0.062, 0.128, -0.010); var c := Vector3(0.120, 0.090, -0.030); var d := Vector3(0.118, 0.010, -0.045)
	for i in 15:
		var u := i / 14.0; var v := 1.0 - u
		var p := a * v * v * v + b * 3.0 * v * v * u + c * 3.0 * v * u * u + d * u * u * u
		_argola(m, p, 0.0092, 0.0028, Color("#d9ab4c") if i % 2 else Color("#a87a30"), 6, Vector3(0.0 if i % 2 else 1.2, 0.5, u * -2.2))

## Mão esquerda por trás do relógio: palma, quatro dedos abraçando a borda direita, polegar e punho dobrado.
func _mao(m: Malha) -> void:
	var pele := Color(Jogo.d.aparencia.get("pele", "#d8a47c"))
	var sombra := pele.darkened(0.16)
	m.tex()
	m.em(Vector3(0.010, -0.040, -0.040), Vector3(12, 0, 8)).prisma([[-0.075, 0.045, 0.020, 0.012], [-0.030, 0.062, 0.025, 0.014], [0.030, 0.068, 0.024, 0.014], [0.062, 0.060, 0.018, 0.010]], sombra)
	for i in 4:
		var y: float = [0.040, 0.013, -0.015, -0.042][i]
		var x: float = [0.083, 0.090, 0.089, 0.081][i]
		var g: float = [0.0118, 0.0126, 0.0122, 0.0106][i]
		var tom := pele.lightened(0.03 * (i % 2))
		_falange(m, Vector3(0.052, y - 0.004, -0.034), Vector3(x + 0.008, y, -0.016), g, tom.darkened(0.1))
		_falange(m, Vector3(x + 0.008, y, -0.018), Vector3(x + 0.007, y + 0.002, 0.012), g * 0.98, tom)
		_falange(m, Vector3(x + 0.008, y + 0.002, 0.012), Vector3(x - 0.010, y + 0.004, 0.024), g * 0.90, tom)
		m.em(Vector3(x - 0.007, y + 0.0045, 0.0325), Vector3(-14, -28, 8)).caixa(Vector3(0.0090, 0.0100, 0.0020), pele.lightened(0.28))
	_falange(m, Vector3(-0.030, -0.098, -0.030), Vector3(-0.062, -0.078, 0.004), 0.0165, pele.darkened(0.06))
	_falange(m, Vector3(-0.062, -0.078, 0.004), Vector3(-0.056, -0.052, 0.022), 0.0140, pele)
	m.em(Vector3(-0.0550, -0.0505, 0.0345), Vector3(-10, 6, -14)).caixa(Vector3(0.0120, 0.0130, 0.0020), pele.lightened(0.28))
	# Antebraço e manga dobrada, saindo pela borda de baixo da tela.
	m.em(Vector3(0.028, -0.205, -0.050), Vector3(0, 0, 9)).prisma([[0.0, 0.042, 0.032, 0.015], [0.105, 0.036, 0.024, 0.012]], sombra)
	m.em(Vector3(0.036, -0.214, -0.050), Vector3(0, 0, 9)).prisma([[0.0, 0.066, 0.052, 0.02], [0.050, 0.068, 0.054, 0.02], [0.060, 0.058, 0.046, 0.018]], Color("#c9bfa6"))

func _falange(m: Malha, a: Vector3, b: Vector3, r: float, cor: Color) -> void:
	var d := b - a
	m.t = Transform3D(Basis(Quaternion(Vector3.UP, d.normalized())), a)
	var c := d.length()
	m.prisma([[-r * 0.55, r * 0.62, r * 0.62, r * 0.25], [0.0, r, r, r * 0.45], [c, r * 0.96, r * 0.96, r * 0.45], [c + r * 0.6, r * 0.58, r * 0.58, r * 0.25]], cor)

func _disco(nome: String, pos: Vector3, r: float, escala := Vector3.ONE) -> MeshInstance3D:
	var lados := 32
	var v := PackedVector3Array(); var uv := PackedVector2Array()
	for i in lados:
		for a: float in [-1.0, TAU * (i + 1) / lados, TAU * i / lados]:
			var p := Vector2.ZERO if a < 0.0 else Vector2(cos(a), sin(a))
			v.append(Vector3(p.x, p.y, 0) * r)
			uv.append(Vector2(p.x, -p.y) * 0.5 + Vector2(0.5, 0.5))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_TEX_UV] = uv
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_texture = load("res://recursos/texturas/comum/comum_relogio_%s_01.png" % nome)
	mat.uv1_scale = escala
	mat.disable_fog = true
	var mi := _solido(m)
	mi.material_override = mat
	mi.position = pos
	return mi

## Peça que não depende de luz, com a cor do vértice.
func _solido(malha: Mesh) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = malha
	mi.material_override = Malha.guardado("relogio_solido", func() -> Material:
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.vertex_color_use_as_albedo = true
		mat.vertex_color_is_srgb = true
		mat.disable_fog = true
		return mat)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi

func _coracao_no(pai: Node3D, tam: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = _coracao()
	mi.scale = Vector3(tam, tam, 0.0045)
	mi.material_override = Malha.brilhante(VERMELHO)
	pai.add_child(mi)
	return mi

## Ângulo do ponteiro: XII é zero, cada número é um coração. Acima de doze, o mostrador inteiro vira a vida toda.
static func angulo_da_vida(vida: float, maxima: float) -> float:
	return -TAU * clampf(vida / maxf(120.0, maxima), 0.0, 1.0)

static func hora_escrita(h: float) -> String:
	var m := int(fposmod(h, 24.0) * 60.0)
	return "%02d:%02d" % [m / 60, m % 60]

func abrir() -> void:
	_angulo = 0.0      # o ponteiro sai do XII e corre até a vida
	_antes = ""
	atualizar(0.0)

func atualizar(delta := 0.016) -> void:
	var vida := float(Jogo.d.vida); var total := Evolucao.vida_max()
	_alvo = angulo_da_vida(vida, total)
	_angulo = lerpf(_angulo, _alvo, 1.0 - exp(-7.0 * delta))
	_ponteiro.rotation.z = _angulo
	_marca.position = Vector3(-sin(_alvo) * 0.0405, cos(_alvo) * 0.0405, 0.0225)
	var pulsa := 1.0 + 0.12 * maxf(0.0, sin(Time.get_ticks_msec() * (0.011 if vida < total * 0.3 else 0.005)))
	_marca.scale = Vector3(0.0068 * pulsa, 0.0068 * pulsa, 0.0045)
	_hora.text = hora_escrita(float(Jogo.d.hora))
	_astro.material_override.uv1_offset.x = 0.5 if Jogo.de_noite() else 0.0
	var agora := "%d/%d" % [int(vida), int(total)]
	if agora == _antes: return
	_antes = agora
	for f in _fileira.get_children(): f.queue_free()
	var n := int(total / 10.0)
	var passo := minf(0.030, 0.30 / n)
	for i in n:
		var cheio := clampf((vida - i * 10.0) / 10.0, 0.0, 1.0)
		var x := (i - (n - 1) * 0.5) * passo
		var y := 0.146 - x * x * 0.55
		var tras := _coracao_no(_fileira, passo * 0.44)
		tras.position = Vector3(x, y, 0.010)
		tras.material_override = Malha.brilhante(Color("#1c1414"))
		var co := _coracao_no(_fileira, passo * 0.36)
		co.position = Vector3(x, y, 0.014)
		co.material_override = Malha.brilhante(VAZIO.lerp(VERMELHO, 0.0 if cheio <= 0.0 else 0.4 + 0.6 * cheio))

static func _coracao() -> Mesh:
	return Malha.guardada("coracao", func() -> Mesh:
		var m := Malha.new()
		var pts := PackedVector2Array()
		for i in 18:
			var t := TAU * i / 18
			pts.append(Vector2(pow(sin(t), 3.0), -(13 * cos(t) - 5 * cos(2 * t) - 2 * cos(3 * t) - cos(4 * t)) / 16.0))
		m.t = Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3.ZERO)
		m.chapa(pts, 0.25, Color.WHITE)
		return m.pronta())
