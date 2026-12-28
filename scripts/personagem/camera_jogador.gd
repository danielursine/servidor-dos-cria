class_name CameraJogador
extends Node3D
## Câmera em terceira pessoa com desvio de parede, trava de mira, tremor
## e o zoom quase em primeira pessoa do relógio de bolso.

var dono: Jogador
var guinada := 0.0
var inclina := -0.30
var no_relogio := false
var cam: Camera3D
var _braco: SpringArm3D
var _k := 0.0
var _tremor := 0.0

func _ready() -> void:
	top_level = true
	guinada = dono.rotation.y
	_braco = SpringArm3D.new()
	_braco.spring_length = 5.2
	_braco.margin = 0.25
	_braco.collision_mask = 1
	var s := SphereShape3D.new()
	s.radius = 0.2
	_braco.shape = s
	_braco.add_excluded_object(dono.get_rid())
	add_child(_braco)
	cam = Camera3D.new()
	cam.top_level = true
	cam.fov = 62
	cam.near = 0.04
	cam.far = 260
	add_child(cam)
	cam.make_current()
	global_position = dono.global_position + Vector3.UP * 1.5

func frente() -> Vector3:
	return Vector3.FORWARD.rotated(Vector3.UP, guinada)

func tremer(f: float) -> void:
	_tremor = maxf(_tremor, f)

func _process(delta: float) -> void:
	if not dono.congelado:
		var g := Acoes.camera(delta)
		guinada -= g.x
		inclina = clampf(inclina - g.y * (-1.0 if Jogo.opcoes.inverter_y else 1.0), -1.25, 0.45)
	if is_instance_valid(dono.alvo_travado):
		var d := dono.alvo_travado.global_position - dono.global_position
		guinada = lerp_angle(guinada, atan2(-d.x, -d.z), 1.0 - exp(-6.0 * delta))
	global_position = global_position.lerp(dono.global_position + Vector3.UP * 1.5, 1.0 - exp(-14.0 * delta))
	_braco.rotation = Vector3(inclina, guinada, 0)
	var len := _braco.get_hit_length()
	var terceira := Transform3D(_braco.global_basis, _braco.global_position + _braco.global_basis.z * len)
	terceira.origin.y = maxf(terceira.origin.y, Jogo.mundo.altura(terceira.origin.x, terceira.origin.z) + 0.3)
	_k = move_toward(_k, 1.0 if no_relogio else 0.0, delta * 3.4)
	var t := terceira
	if _k > 0.0:
		var k := smoothstep(0.0, 1.0, _k)
		var olho := dono.global_position + Vector3.UP * 1.72 - dono.global_basis.z * 0.12
		var mao := dono.modelo.mao_e.global_position
		dono.relogio.global_position = mao + (olho - mao).normalized() * 0.1 + dono.global_basis.y * 0.07
		var alvo := dono.relogio.global_position + Vector3.UP * 0.05
		var perto := Transform3D(Basis.looking_at(alvo - olho, Vector3.UP), olho)
		t = terceira.interpolate_with(perto, k)
		# O relógio encara quem olha para ele.
		dono.relogio.global_basis = Basis.looking_at(alvo - olho, Vector3.UP)
		cam.fov = lerpf(62, 44, k)
	else: cam.fov = 62
	dono.modelo.j.cabeca.visible = _k < 0.55 and len > 0.9
	if _tremor > 0.0:
		_tremor = maxf(0.0, _tremor - delta * 1.6)
		t.origin += Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * _tremor * _tremor * 0.7
	cam.global_transform = t
