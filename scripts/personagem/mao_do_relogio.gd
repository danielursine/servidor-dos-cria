class_name MaoDoRelogio
extends Node3D
## Mão esquerda que segura o relógio de bolso: palma atrás da caixa, quatro dedos dobrando sobre o aro e o polegar
## preso na frente. Os dedos têm osso e mexem junto com a tampa.
## Modelo: generic-hand (webxr-input-profiles, MIT, Amazon), preparado por ferramentas/preparar_mao.py.

const DEDOS := ["indicador", "medio", "anelar", "minimo"]
## Dobra de cada junta em graus, [1, 2, 3], e abertura para o lado: com a tampa fechada e com ela aberta.
const FECHADA := {"indicador": [14, 52, 40, 0], "medio": [16, 54, 42, 0], "anelar": [18, 56, 42, 0], "minimo": [20, 54, 40, 0]}
const ABERTA := {"indicador": [8, 56, 48, 0], "medio": [10, 58, 50, 0], "anelar": [12, 60, 50, 0], "minimo": [14, 58, 46, 0]}
## Polegar: quanto cada junta [0, 1, 3] vira nos três eixos do osso.
const POLEGAR_FECHADO := [Vector3(0, 0, 0), Vector3(0, 22, 0), Vector3(12, 0, 0)]
const POLEGAR_ABERTO := [Vector3(0, 0, 0), Vector3(0, 12, 0), Vector3(-26, 0, 0)]
const TAM := 1.5

var _osso: Skeleton3D
var _solta := {}
var _k := -1.0
var _luz: OmniLight3D

func _ready() -> void:
	transform = Transform3D(Basis(Vector3.BACK, deg_to_rad(-40.0)).scaled(Vector3.ONE * TAM), Vector3.ZERO)
	position = transform.basis * Vector3(0.006, -0.036, -0.030)
	var cena: Node3D = load("res://recursos/personagem/mao_relogio.glb").instantiate()
	add_child(cena)
	_osso = cena.find_children("*", "Skeleton3D", true, false)[0]
	var pele := Color(Jogo.d.aparencia.get("pele", "#d8a47c"))
	for m: MeshInstance3D in cena.find_children("*", "MeshInstance3D", true, false):
		m.material_override = Malha.material_novo(0.0, {"aceso": 0.7, "tom": pele})
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in _osso.get_bone_count(): _solta[_osso.get_bone_name(i)] = [i, _osso.get_bone_rest(i).basis.get_rotation_quaternion()]
	for d: String in DEDOS + ["polegar"]: _unha(d, pele)
	_bracadeira(pele)
	# De noite o latão e a mão pegam um calor de brasa, senão tudo vira silhueta roxa.
	_luz = OmniLight3D.new(); _luz.light_color = Color("#ffb070"); _luz.omni_range = 0.55; _luz.light_energy = 0.0
	_luz.shadow_enabled = false; _luz.position = Vector3(-0.02, 0.03, 0.17); add_child(_luz)
	por_pose(0.0)

## Unha: uma lâmina arredondada presa no último osso, do lado das costas do dedo.
func _unha(dedo: String, pele: Color) -> void:
	var pr := BoneAttachment3D.new(); pr.bone_name = dedo + "_4"; _osso.add_child(pr)
	var gr := 1.25 if dedo == "polegar" else 0.82 if dedo == "minimo" else 1.0
	var m := Malha.new(); m.tex()
	m.em(Vector3(0, 0.0052 * gr, 0.0045 * gr), Vector3(-12, 0, 0), Vector3(0.0050, 0.0019, 0.0068) * gr).bola(1.0, 10, 6, pele.lerp(Color("#ffe6d4"), 0.55))
	m.no(pr).material_override = Malha.material_novo(0.0, {"aceso": 0.7})

## Braçadeira de couro do aprendiz, com debrum, tiras e fivela; esconde onde o modelo da mão acaba.
func _bracadeira(pele: Color) -> void:
	var m := Malha.new(); m.varia = 0.03
	var couro := Color("#6b4128"); var claro := Color("#8a5a36")
	m.tex()
	m.em(Vector3(0, -0.085, 0.0), Vector3.ZERO, Vector3(1, 1, 0.78)).cilindro(0.030, 0.029, 0.05, 14, pele)
	m.em(Vector3(0, -0.155, 0.0), Vector3.ZERO, Vector3(1, 1, 0.80)).cilindro(0.044, 0.035, 0.15, 14, couro)
	m.em(Vector3(0, -0.082, 0.0), Vector3.ZERO, Vector3(1, 1, 0.80)).cilindro(0.037, 0.037, 0.008, 14, claro)
	for y: float in [-0.102, -0.128]: m.em(Vector3(0, y, 0.0), Vector3.ZERO, Vector3(1, 1, 0.80)).cilindro(0.040, 0.0395, 0.009, 14, claro.darkened(0.25))
	for y: float in [-0.158, -0.200]:
		m.em(Vector3(0, y, 0.0), Vector3.ZERO, Vector3(1, 1, 0.80)).cilindro(0.0445, 0.0435, 0.010, 14, claro.darkened(0.25))
		m.em(Vector3(0.004, y + 0.005, 0.036), Vector3.ZERO).caixa(Vector3(0.016, 0.015, 0.004), Color("#c9983c"))
		m.em(Vector3(0.004, y + 0.005, 0.0375), Vector3.ZERO).caixa(Vector3(0.010, 0.009, 0.004), couro.darkened(0.3))
	m.no(self).material_override = Malha.material_novo(0.0, {"aceso": 0.7})

func _process(_d: float) -> void:
	_luz.visible = Jogo.de_noite()
	_luz.light_energy = 0.15

## 0 = tampa fechada, 1 = aberta.
func por_pose(k: float) -> void:
	if is_equal_approx(k, _k): return
	_k = k
	var e := smoothstep(0.0, 1.0, k)
	for d: String in DEDOS:
		var a: Array = FECHADA[d]; var b: Array = ABERTA[d]
		for i in 3:
			_vira(d + "_%d" % (i + 1), Vector3(-lerpf(a[i], b[i], e), lerpf(a[3], b[3], e) if i == 0 else 0.0, 0))
	for i in 3: _vira("polegar_%d" % [0, 1, 3][i], (POLEGAR_FECHADO[i] as Vector3).lerp(POLEGAR_ABERTO[i], e))

func _vira(nome: String, g: Vector3) -> void:
	var q: Array = _solta[nome]
	_osso.set_bone_pose_rotation(q[0], (q[1] as Quaternion) * Quaternion.from_euler(g * (PI / 180.0)))
