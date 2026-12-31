class_name RelogioDeBolso
extends Node3D
## Relógio de bolso na mão do ferreiro. Só mostra VIDA: os romanos vão de I a XX e cada número vale um coração
## de dez. O ponteiro grande aponta o coração em que a vida está, no trilho de dentro; o pequeno, o número romano.
## É montado em metros e a câmera o segura sempre inteiro na tela (ver CameraJogador).
## Mostrador, corações e ponteiros não dependem de luz: têm que ser lidos na noite mais escura.

const RAIO := 0.0705           ## do mostrador
const VERMELHO := Color("#e2262e")
const VAZIO := Color("#5d5654")

const CASAS := 20
const DOBRA := -30.0           ## em que ponto do aro fica a dobradiça da tampa, em graus

var _grande: Node3D
var _pequeno: Node3D
var _tampa: Node3D
var _mao: MaoDoRelogio
var _trilho: Node3D
var _angulos := Vector2.ZERO   ## grande, pequeno
var _alvo := Vector2.ZERO
var _antes := ""
var _aberta := 0.0

func _ready() -> void:
	var metal := Malha.new()
	metal.varia = 0.03
	_caixa(metal)
	_corrente(metal)
	metal.no(self).material_override = Malha.material_novo(0.0, {"aceso": 0.7})
	_tampa = Node3D.new(); _tampa.transform = Transform3D(Basis(Vector3.BACK, deg_to_rad(DOBRA)), Vector3.ZERO); add_child(_tampa)
	var giro := Node3D.new(); giro.position = Vector3(0.087, 0, 0.0145); _tampa.add_child(giro); _tampa = giro
	var tp := Malha.new(); tp.varia = 0.03
	_fazer_tampa(tp)
	tp.no(giro).material_override = Malha.material_novo(0.0, {"aceso": 0.7})
	_mao = MaoDoRelogio.new(); add_child(_mao)
	_disco("mostrador", Vector3(0, 0, 0.0172), RAIO)
	_trilho = Node3D.new()
	add_child(_trilho)
	_pequeno = _fazer_ponteiro(0.0225, 0.027, 0.0036, Color("#2f6fc0"))
	# Seta que corre pela beira dos romanos, para o número ser achado de relance.
	var seta := Malha.new()
	seta.em(Vector3(0, 0.0475, -0.003)).cilindro(0.0046, 0.0, 0.0062, 3, Color("#2f6fc0"))
	_solido(seta.pronta()).reparent(_pequeno, false)
	_grande = _fazer_ponteiro(0.0245, 0.030, 0.0052, Color("#1d1512"))
	var p := Malha.new()
	p.em(Vector3(0, 0, 0.0255), Vector3(90, 0, 0)).cilindro(0.0062, 0.0046, 0.0030, 12, Color("#c9983c"))
	_solido(p.pronta())
	visible = false

## Ponteiro de lança: haste que engrossa, ponta e rabicho atrás do pino.
func _fazer_ponteiro(z: float, comp: float, larg: float, cor: Color) -> Node3D:
	var no := Node3D.new(); no.position.z = z; add_child(no)
	var p := Malha.new()
	p.em(Vector3(0, comp * 0.36, 0)).caixa(Vector3(larg * 0.62, comp * 0.98, 0.0012), cor)
	p.em(Vector3(0, comp * 0.72, 0), Vector3(0, 0, 45)).caixa(Vector3(larg * 1.5, larg * 1.5, 0.0014), cor)
	p.em(Vector3(0, comp * 0.80, 0)).cilindro(larg * 0.72, 0.0, comp * 0.28, 4, cor)
	p.em(Vector3(0, -comp * 0.24, 0), Vector3(90, 0, 0)).cilindro(larg * 0.8, larg * 0.8, 0.0012, 10, cor)
	_solido(p.pronta()).reparent(no, false)
	return no

## Caixa de latão com aro chanfrado, coroa, argola e a dobradiça.
func _caixa(m: Malha) -> void:
	var ouro := Color("#cf9c3a"); var claro := Color("#ecc46a"); var fundo := Color("#8c6424")
	m.tex("comum_metal_latao", 0.55)
	m.em(Vector3(0, 0, -0.012), Vector3(90, 0, 0)).cilindro(0.074, 0.084, 0.012, 28, fundo)
	m.em(Vector3.ZERO, Vector3(90, 0, 0)).cilindro(0.084, 0.084, 0.010, 28, ouro)
	m.em(Vector3(0, 0, 0.010), Vector3(90, 0, 0)).cilindro(0.084, 0.0705, 0.0070, 28, claro)
	m.em(Vector3(0, 0.082, 0.002)).cilindro(0.011, 0.009, 0.010, 8, ouro)
	m.em(Vector3(0, 0.092, 0.002)).cilindro(0.013, 0.012, 0.009, 10, claro)
	_argola(m, Vector3(0, 0.112, 0.002), 0.015, 0.0045, claro)
	var g := Basis(Vector3.BACK, deg_to_rad(DOBRA))
	m.em(g * Vector3(0.085, 0, 0.008), Vector3(0, 0, DOBRA)).caixa(Vector3(0.008, 0.034, 0.012), fundo)

## A tampa, montada fechada sobre o mostrador; o giro na dobradiça a abre. De fora ela traz a bigorna em relevo.
func _fazer_tampa(m: Malha) -> void:
	var ouro := Color("#cf9c3a"); var claro := Color("#ecc46a"); var fundo := Color("#8c6424")
	m.tex("comum_metal_latao", 0.55)
	m.base = Transform3D(Basis.IDENTITY, Vector3(-0.087, 0, 0))
	m.em(Vector3(0, 0, 0.0045), Vector3(90, 0, 0)).cilindro(0.083, 0.074, 0.007, 28, ouro)
	m.em(Vector3(0, 0, 0.0095), Vector3(90, 0, 0)).cilindro(0.074, 0.050, 0.004, 28, claro)
	m.em(Vector3(0, 0, 0.0005), Vector3(90, 0, 0)).cilindro(0.076, 0.083, 0.003, 28, fundo)      # lado de dentro
	m.em(Vector3(0, 0, -0.0012), Vector3(90, 0, 0)).cilindro(0.058, 0.062, 0.001, 28, Color("#b98a3a"))
	m.em(Vector3(0, 0, -0.0020), Vector3(90, 0, 0)).cilindro(0.030, 0.034, 0.001, 20, Color("#96692a"))
	m.base = Transform3D(Basis(Vector3.BACK, deg_to_rad(-DOBRA)), Vector3(-0.087, 0, 0))
	for q: Array in [[Vector3(0, 0.012, 0), Vector3(0.050, 0.013, 0.004)], [Vector3(0, -0.002, 0), Vector3(0.020, 0.018, 0.004)], [Vector3(0, -0.014, 0), Vector3(0.036, 0.009, 0.004)]]:
		m.em((q[0] as Vector3) + Vector3(0, 0, 0.0122)).caixa(q[1], fundo)
	m.em(Vector3(-0.024, 0.0125, 0.0122), Vector3(0, 0, 90)).cilindro(0.0062, 0.0, 0.016, 6, fundo)
	m.base = Transform3D.IDENTITY

func _argola(m: Malha, c: Vector3, r: float, g: float, cor: Color, lados := 10, eixo := Vector3.ZERO) -> void:
	var b := Basis.from_euler(eixo)
	for i in lados:
		var a := TAU * (i + 0.5) / lados
		m.t = Transform3D(b * Basis(Vector3.BACK, a), c + b * Vector3(cos(a) * r, sin(a) * r, 0))
		m.caixa(Vector3(g, TAU * r / lados * 1.12, g), cor)

## Elos que saem da argola e caem para trás da mão.
func _corrente(m: Malha) -> void:
	var a := Vector3(-0.010, 0.120, 0.0); var b := Vector3(-0.050, 0.150, -0.020); var c := Vector3(-0.150, 0.120, -0.045); var d := Vector3(-0.150, -0.010, -0.060)
	for i in 15:
		var u := i / 14.0; var v := 1.0 - u
		var p := a * v * v * v + b * 3.0 * v * v * u + c * 3.0 * v * u * u + d * u * u * u
		_argola(m, p, 0.0092, 0.0028, Color("#d9ab4c") if i % 2 else Color("#a87a30"), 6, Vector3(0.0 if i % 2 else 1.2, 0.5, u * -2.2))

func _disco(nome: String, pos: Vector3, r: float) -> MeshInstance3D:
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

## Ponteiro pequeno: XX fica em cima e cada casa é um coração de dez.
static func angulo_da_vida(vida: float) -> float: return -TAU * clampf(vida / (CASAS * 10.0), 0.0, 1.0)

## Em qual coração a vida está: 47 de vida está no quinto. Com vida zero, no primeiro.
static func coracao_atual(vida: float) -> int: return maxi(0, ceili(vida / 10.0) - 1)

## Os corações ficam num arco que se abre a partir do alto, para os dois lados, e nunca fecha a volta.
static func angulo_do_coracao(i: int, n: int) -> float:
	var passo := minf(deg_to_rad(30.0), deg_to_rad(330.0) / maxi(1, n))
	return -(i - (n - 1) * 0.5) * passo

static func hora_escrita(h: float) -> String:
	var m := int(fposmod(h, 24.0) * 60.0)
	return "%02d:%02d" % [m / 60, m % 60]

func abrir() -> void:
	_angulos = Vector2(angulo_do_coracao(0, 6), 0.0)      # os ponteiros saem do começo e correm até a vida
	_antes = ""
	atualizar(0.0)

## A câmera diz quanto do caminho até o rosto já andou; a tampa e os dedos seguem com um pouco de atraso.
func mostrar(k: float, quer: bool, delta: float) -> void:
	_aberta = move_toward(_aberta, 1.0 if quer and k > 0.7 else 0.0, delta * (2.6 if quer else 5.0))
	var a := _aberta
	var e := 1.0 + 1.35 * pow(a - 1.0, 3.0) + 0.35 * pow(a - 1.0, 2.0)      # passa um pouco e volta, como mola
	_tampa.rotation.y = deg_to_rad(152.0 * (e if a > 0.0 else 0.0))
	_mao.por_pose(a)

func atualizar(delta := 0.016) -> void:
	var vida := float(Jogo.d.vida); var n := maxi(1, int(Evolucao.vida_max() / 10.0))
	_alvo = Vector2(angulo_do_coracao(mini(coracao_atual(vida), n - 1), n), angulo_da_vida(vida))
	_angulos = _angulos.lerp(_alvo, 1.0 - exp(-7.0 * delta))
	_grande.rotation.z = _angulos.x
	_pequeno.rotation.z = _angulos.y
	var agora := "%d/%d" % [int(vida), n]
	if agora != _antes:
		_antes = agora
		for f in _trilho.get_children(): f.free()
		for i in n:
			var cheio := clampf((vida - i * 10.0) / 10.0, 0.0, 1.0); var a := angulo_do_coracao(i, n)
			var tam := minf(0.0074, 0.12 / n)
			var co := _coracao_no(_trilho, tam)
			co.position = Vector3(-sin(a), cos(a), 0) * RAIO * 0.54 + Vector3(0, 0, 0.0185)
			co.rotation.z = a
			co.material_override = Malha.brilhante(VAZIO.lerp(VERMELHO, 0.0 if cheio <= 0.0 else 0.4 + 0.6 * cheio))
	var atual := _trilho.get_child(mini(coracao_atual(vida), n - 1)) as Node3D
	var pulsa := 1.0 + 0.16 * maxf(0.0, sin(Time.get_ticks_msec() * (0.011 if vida < n * 3.0 else 0.005)))
	var t := minf(0.0074, 0.12 / n) * 1.12 * pulsa
	atual.scale = Vector3(t, t, 0.0045)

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
