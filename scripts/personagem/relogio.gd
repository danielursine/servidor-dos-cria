class_name RelogioDeBolso
extends Node3D
## Relógio de bolso na mão do ferreiro. Só mostra VIDA: os romanos vão de I a XX e cada número vale um coração
## de dez. O ponteiro grande aponta o coração em que a vida está, no trilho de dentro; o pequeno, o número romano.
## É montado em metros e a câmera o segura sempre inteiro na tela (ver CameraJogador).
## Mostrador, corações e ponteiros não dependem de luz: têm que ser lidos na noite mais escura.

const RAIO := 0.0712           ## do mostrador
const PECAS := "res://recursos/personagem/relogio_bolso.glb"      ## feito por ferramentas/relogio_blender.py
const ABRE := 81.0            ## graus que a tampa cai para a frente: fica quase de perfil e não tapa o mundo
const VERMELHO := Color("#e2262e")
const VAZIO := Color("#5d5654")

const CASAS := 20

var _grande: Node3D
var _pequeno: Node3D
var _tampa: Node3D
var _mao: MaoDoRelogio
var _trilho: Node3D
var _louca: StandardMaterial3D     ## o mostrador: de noite baixa um pouco, para não parecer lâmpada
var _angulos := Vector2.ZERO   ## grande, pequeno
var _alvo := Vector2.ZERO
var _antes := ""
var _aberta := 0.0

func _ready() -> void:
	var cena: Node3D = load(PECAS).instantiate()
	var peca := {}
	for n: String in ["Caixa", "Corrente", "Tampa", "Numero", "Coracao", "Pino"]:
		var m := cena.find_child(n, true, false) as MeshInstance3D
		m.get_parent().remove_child(m); m.owner = null
		m.material_override = material()
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		peca[n] = m
	var ferro := (cena.find_child("Bracadeira", true, false) as MeshInstance3D).mesh
	cena.free()
	for n: String in ["Caixa", "Corrente", "Tampa", "Numero", "Coracao", "Pino"]: add_child(peca[n])
	_tampa = peca.Tampa; _pequeno = peca.Numero; _grande = peca.Coracao
	_pequeno.position.z = 0.0118; _grande.position.z = 0.0134; (peca.Pino as Node3D).position.z = 0.0140
	_mao = MaoDoRelogio.new(); _mao.bracadeira = ferro; add_child(_mao)
	_louca = _disco("mostrador", Vector3(0, 0, 0.0090), RAIO).material_override
	_trilho = Node3D.new()
	add_child(_trilho)
	visible = false

## Ouro, couro e pele do relógio: a luz é do próprio material, para a noite roxa não pintar tudo de rosa.
static func material(params := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://recursos/sombreadores/relogio.gdshader")
	for k: String in params: m.set_shader_parameter(k, params[k])
	return m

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

func aberta() -> float: return _aberta

## Levou pancada: a câmera volta na hora, sem esperar a tampa.
func largar() -> void: _aberta = 0.0

## Braço nu, ou com a braçadeira do peitoral vestido.
func vestir(peito: Dictionary) -> void: _mao.vestir(peito)

## A câmera diz quanto do caminho até o rosto já andou; a tampa e os dedos seguem com um pouco de atraso.
func mostrar(k: float, quer: bool, delta: float) -> void:
	_aberta = move_toward(_aberta, 1.0 if quer and k > 0.7 else 0.0, delta * (2.0 if quer else 3.6))
	var a := clampf((_aberta - MaoDoRelogio.LIVRE) / (1.0 - MaoDoRelogio.LIVRE), 0.0, 1.0)      # os dedos soltam antes de ela sair
	var e := 1.0 + 1.35 * pow(a - 1.0, 3.0) + 0.35 * pow(a - 1.0, 2.0)      # passa um pouco e volta, como mola
	_tampa.rotation.x = deg_to_rad(ABRE * (e if a > 0.0 else 0.0))
	_mao.por_pose(_aberta)

func atualizar(delta := 0.016) -> void:
	var vida := float(Jogo.d.vida); var n := maxi(1, int(Evolucao.vida_max() / 10.0))
	_alvo = Vector2(angulo_do_coracao(mini(coracao_atual(vida), n - 1), n), angulo_da_vida(vida))
	_angulos = _angulos.lerp(_alvo, 1.0 - exp(-7.0 * delta))
	_louca.albedo_color = Color("#d9cdbd") if Jogo.de_noite() else Color.WHITE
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
			co.position = Vector3(-sin(a), cos(a), 0) * RAIO * 0.54 + Vector3(0, 0, 0.0096)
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
