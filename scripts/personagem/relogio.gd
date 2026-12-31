class_name RelogioDeBolso
extends Node3D
## Relógio de bolso aberto na mão do ferreiro. O ponteiro é a VIDA: o mostrador vai de I a XX e cada
## número vale um coração (V = cinco). A janela de baixo diz a vida exata. Não marca hora: isso é do sol da HUD.
## A mão é uma base riggada pronta (ferramentas/mao), já posada, com duas formas para abrir e fechar os dedos.
## É montado em metros e a câmera o segura sempre inteiro na tela (ver CameraJogador).
## Mostrador, corações e textos não dependem de luz: têm que ser lidos na noite mais escura.

const RAIO := 0.070            ## do mostrador
const VERMELHO := Color("#e2262e")
const VAZIO := Color("#5d5654")

var _ponteiro: Node3D
var _marca: MeshInstance3D
var _fileira: Node3D
var _conta: Label3D
var _tampa: Node3D
var _mao: MeshInstance3D
var _fecho := 0.0             ## 0 = mão aberta e tampa fechada; 1 = mão segurando e tampa aberta
var aberto := false
var _angulo := 0.0
var _alvo := 0.0
var _antes := ""

func _ready() -> void:
	var metal := Malha.new()
	metal.varia = 0.03
	_caixa(metal)
	_corrente(metal)
	var corpo := metal.no(self)
	corpo.material_override = Malha.material_novo(0.0, {"aceso": 1.3})
	_por_tampa()
	_por_mao()
	_disco("mostrador", Vector3(0, 0, 0.0172), RAIO)
	var j := Malha.new()      # janela da vida exata
	j.em(Vector3(0, -0.0265, 0.0176)).caixa(Vector3(0.0400, 0.0165, 0.0010), Color("#b98a34"))
	j.em(Vector3(0, -0.0265, 0.0181)).caixa(Vector3(0.0372, 0.0138, 0.0010), Color("#2a1b14"))
	_solido(j.pronta())
	_conta = Label3D.new()
	_conta.font = Tema.titulo()
	_conta.font_size = 96
	_conta.pixel_size = 0.000135
	_conta.outline_size = 0
	_conta.modulate = Color("#ffe3a0")
	_conta.position = Vector3(0, -0.0263, 0.0190)
	add_child(_conta)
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
	m.em(Vector3(-0.086, 0, 0.008)).caixa(Vector3(0.008, 0.032, 0.009), fundo)      # dobradiça

## A dobradiça fica no lado esquerdo e o lado de dentro olha para o ferreiro.
func _por_tampa() -> void:
	var ouro := Color("#cf9c3a"); var claro := Color("#ecc46a"); var fundo := Color("#8c6424")
	var m := Malha.new(); m.varia = 0.03
	m.tex("comum_metal_latao", 0.55)
	m.base = Transform3D(Basis.IDENTITY, Vector3(-0.080, 0, 0))
	m.em(Vector3(0, 0, -0.008), Vector3(90, 0, 0)).cilindro(0.070, 0.080, 0.008, 28, fundo)
	m.em(Vector3.ZERO, Vector3(90, 0, 0)).cilindro(0.080, 0.074, 0.004, 28, claro)
	m.em(Vector3(0, 0, 0.004), Vector3(90, 0, 0)).cilindro(0.068, 0.066, 0.0008, 28, Color("#a87a30"))
	for q: Array in [[0.046, 0.0016, ouro], [0.030, 0.0024, fundo], [0.012, 0.0032, claro]]:
		m.em(Vector3(0, 0, 0.004), Vector3(90, 0, 0)).cilindro(q[0], q[0] * 0.95, q[1], 20, q[2])
	_tampa = Node3D.new(); _tampa.position = Vector3(-0.088, 0, 0.010); add_child(_tampa)
	m.no(_tampa).material_override = Malha.material_novo(0.0, {"aceso": 1.3})

## Mão pronta, com a pele do aprendiz, unha clara e braçadeira de couro com fio de latão.
func _por_mao() -> void:
	var base: ArrayMesh = load("res://recursos/personagem/mao_relogio.res")
	var pele := Color(Jogo.d.aparencia.get("pele", "#d8a47c"))
	var tons := [pele, pele.lerp(Color("#ffe6da"), 0.55), Color("#5a3622"), Color("#c9983c")]
	var a := base.surface_get_arrays(0); var cor: PackedColorArray = a[Mesh.ARRAY_COLOR]
	for i in cor.size(): cor[i] = tons[roundi(cor[i].r * 4.0)]
	a[Mesh.ARRAY_COLOR] = cor
	var uv := PackedVector2Array(); uv.resize(cor.size()); a[Mesh.ARRAY_TEX_UV] = uv
	var formas := []
	for f: Array in base.surface_get_blend_shape_arrays(0): var b := []; b.resize(3); b[0] = f[0]; b[1] = f[1]; formas.append(b)
	var m := ArrayMesh.new(); m.blend_shape_mode = base.blend_shape_mode
	for n in ["meio", "aberta"]: m.add_blend_shape(n)
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, formas)
	_mao = MeshInstance3D.new(); _mao.mesh = m
	_mao.material_override = Malha.material_novo(0.0, {"aceso": 1.3})
	_mao.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_mao)

func _process(delta: float) -> void:
	if not visible: return
	_fecho = move_toward(_fecho, 1.0 if aberto else 0.0, delta * 3.2)
	_mexer()

## Primeiro os dedos fecham na borda, depois a tampa salta.
func _mexer() -> void:
	var solta := 1.0 - smoothstep(0.0, 0.7, _fecho)
	_mao.set_blend_shape_value(0, 1.0 - absf(solta * 2.0 - 1.0))
	_mao.set_blend_shape_value(1, maxf(0.0, solta * 2.0 - 1.0))
	var k := clampf((_fecho - 0.25) / 0.75, 0.0, 1.0)
	_marca.visible = k > 0.3; _ponteiro.visible = _marca.visible      # não vazam pela tampa fechada
	_tampa.rotation.y = deg_to_rad(lerpf(178.0, 66.0, 1.0 - pow(1.0 - k, 3.0)) - 7.0 * sin(k * PI) * k)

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

## Ângulo do ponteiro: XX fica no alto, cada número é um coração. Acima de vinte, o mostrador inteiro vira a vida toda.
static func angulo_da_vida(vida: float, maxima: float) -> float:
	return -TAU * clampf(vida / maxf(200.0, maxima), 0.0, 1.0)

static func hora_escrita(h: float) -> String:
	var m := int(fposmod(h, 24.0) * 60.0)
	return "%02d:%02d" % [m / 60, m % 60]

func abrir() -> void:
	aberto = true; _fecho = 0.0; _mexer()
	_angulo = 0.0      # o ponteiro sai do alto e corre até a vida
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
	_conta.text = "%d/%d" % [ceili(vida), int(total)]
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
