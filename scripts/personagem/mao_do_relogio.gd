class_name MaoDoRelogio
extends Node3D
## Mão esquerda que segura o relógio de bolso: palma atrás da caixa, quatro dedos dobrando sobre o aro e o polegar
## preso na frente. Os dedos têm osso e mexem junto com a tampa.
## Modelo: generic-hand (webxr-input-profiles, MIT, Amazon), preparado por ferramentas/preparar_mao.py.

const DEDOS := ["indicador", "medio", "anelar", "minimo"]
# POSE: resolvida por ferramentas/pose_da_mao.py (ponta do dedo no aro, sem atravessar a caixa).
## Dobra das juntas [1, 2, 3] e abertura para o lado, em graus; do polegar, o giro das juntas 0, 1 e 3.
const FECHADA := {"indicador": [21.3, 47.0, 59.5, -16.9], "medio": [23.3, 53.9, 62.4, 14.2], "anelar": [23.3, 55.2, 55.2, 11.7], "minimo": [24.3, 53.3, 48.1, 13.7], "polegar": [Vector3(52.3, -12.6, -47.4), Vector3(-39.3, -78.2, 0.0), Vector3(-10.4, 0.0, 0.0)]}
const ABERTA := {"indicador": [20.6, 45.6, 66.7, -15.6], "medio": [23.2, 51.2, 75.6, 12.2], "anelar": [22.7, 53.3, 75.4, 14.1], "minimo": [24.6, 47.5, 75.3, 14.6], "polegar": [Vector3(55.2, -8.2, -48.9), Vector3(-35.5, -81.4, 0.0), Vector3(-10.4, 0.0, 0.0)]}
const TAM := 1.6
const GIRO := -38.0
const ONDE := Vector3(-0.018, -0.05, -0.07)
# FIM DA POSE

var _osso: Skeleton3D
var _solta := {}
var _k := -1.0

func _ready() -> void:
	transform = Transform3D(Basis(Vector3.BACK, deg_to_rad(GIRO)).scaled(Vector3.ONE * TAM), ONDE)
	var cena: Node3D = load("res://recursos/personagem/mao_relogio.glb").instantiate()
	add_child(cena)
	_osso = cena.find_children("*", "Skeleton3D", true, false)[0]
	var pele := Color(Jogo.d.aparencia.get("pele", "#d8a47c"))
	for m: MeshInstance3D in cena.find_children("*", "MeshInstance3D", true, false):
		m.material_override = RelogioDeBolso.material({"pele": 1.0, "tom": pele})
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in _osso.get_bone_count(): _solta[_osso.get_bone_name(i)] = [i, _osso.get_bone_rest(i).basis.get_rotation_quaternion()]
	por_pose(0.0)

## Braçadeira de couro, feita nas medidas da mão; esconde onde o modelo dela acaba.
func vestir(couro: Node3D) -> void: add_child(couro)

## 0 = tampa fechada, 1 = aberta.
func por_pose(k: float) -> void:
	if is_equal_approx(k, _k): return
	_k = k
	var e := smoothstep(0.0, 1.0, k)
	for d: String in DEDOS:
		var a: Array = FECHADA[d]; var b: Array = ABERTA[d]
		for i in 3:
			_vira(d + "_%d" % (i + 1), Vector3(-lerpf(a[i], b[i], e), lerpf(a[3], b[3], e) if i == 0 else 0.0, 0))
	for i in 3: _vira("polegar_%d" % [0, 1, 3][i], (FECHADA.polegar[i] as Vector3).lerp(ABERTA.polegar[i], e))

func _vira(nome: String, g: Vector3) -> void:
	var q: Array = _solta[nome]
	_osso.set_bone_pose_rotation(q[0], (q[1] as Quaternion) * Quaternion.from_euler(g * (PI / 180.0)))
