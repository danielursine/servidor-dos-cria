class_name RelogioDeCinto
extends Node3D
## O relógio fechado, pendurado atrás no cinto: a luz vermelha é a vida vista de fora.
## Cheia: forte e parada. Baixa: fraca e pulsando. Ao apanhar: clarão, tique e balanço.

const COR := Color(1.0, 0.16, 0.13)

var _luz: StandardMaterial3D
var _aura: StandardMaterial3D
var _clarao := 0.0
var _giro := Vector2.ZERO      ## balanço (para a frente, para o lado)
var _vgiro := Vector2.ZERO
var _antes := Vector3.INF

func _ready() -> void:
	var m := Malha.new()
	m.varia = 0.03
	m.tex("comum_metal_latao", 0.5)
	var ouro := Color("#d6a540")
	for i in 3: m.em(Vector3(0, -0.012 - i * 0.017, 0), Vector3(0, 90 * (i % 2), 0)).caixa(Vector3(0.012, 0.019, 0.005), ouro)
	m.em(Vector3(0, -0.070, 0)).cilindro(0.010, 0.012, 0.014, 6, ouro)
	m.em(Vector3(0, -0.118, -0.006), Vector3(90, 0, 0)).cilindro(0.050, 0.056, 0.012, 14, ouro.darkened(0.2))
	m.em(Vector3(0, -0.118, 0.006), Vector3(90, 0, 0)).cilindro(0.056, 0.046, 0.009, 14, ouro.lightened(0.15))
	var corpo := m.no(self)
	corpo.material_override = Malha.material_novo(0.0, {"aceso": 1.2})
	corpo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_luz = _brilho(0.043, 0.0165, 1.0)
	scale = Vector3.ONE * 1.3
	_aura = _brilho(0.21, 0.020, 0.0)

func _brilho(r: float, z: float, miolo: float) -> StandardMaterial3D:
	var q := QuadMesh.new()
	q.size = Vector2.ONE * r * 2.0
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.30, 0.96, 1.0] if miolo > 0.0 else [0.0, 0.3, 0.6, 1.0])
	g.colors = PackedColorArray([Color(1, 0.86, 0.78), COR, COR.darkened(0.45), Color(COR, 0)] if miolo > 0.0 else [Color(COR, 0.85), Color(COR, 0.42), Color(COR, 0.12), Color(COR, 0)])
	var t := GradientTexture2D.new()
	t.width = 64; t.height = 64
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5); t.fill_to = Vector2(1.0, 0.5)
	t.gradient = g
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_texture = t
	mat.disable_fog = true
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.material_override = mat
	mi.position = Vector3(0, -0.118, z)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mat

func apanhou() -> void:
	_clarao = 1.0
	_vgiro += Vector2(randf_range(4.0, 7.0), randf_range(-6.0, 6.0))
	Som.tocar("relogio", 1.5, 0.9)

## Força da luz de 0 a 1 para uma fração de vida, num instante t (segundos).
static func forca(fracao: float, t: float) -> float:
	var f := lerpf(0.34, 1.0, clampf(fracao, 0.0, 1.0))
	if fracao < 0.35: f *= 0.55 + 0.45 * sin(t * lerpf(11.0, 5.0, fracao / 0.35))
	return clampf(f, 0.08, 1.0)

func deslocar(d: Vector3) -> void: if _antes != Vector3.INF: _antes += d

func _process(delta: float) -> void:
	_clarao = move_toward(_clarao, 0.0, delta * 2.2)
	var f := forca(float(Jogo.d.vida) / Evolucao.vida_max(), Time.get_ticks_msec() * 0.001)
	_luz.albedo_color = Color(1, 1, 1).lerp(Color(0.25, 0.12, 0.12), 1.0 - f) if _clarao <= 0.0 else Color(1, 1, 1)
	_aura.albedo_color = Color(1, 1, 1, clampf(f * 0.85 + _clarao * 0.9, 0.0, 1.0))
	# Pêndulo: puxado pelo movimento do dono, volta sozinho.
	if _antes != Vector3.INF and delta > 0.0:
		var v := (global_position - _antes) / delta
		var b := (get_parent() as Node3D).global_basis
		var puxa := Vector2(clampf(-v.dot(b.z), -7, 7), clampf(v.dot(b.x), -7, 7)) * 0.03
		_vgiro += ((puxa - _giro) * 90.0 - _vgiro * 7.0) * minf(delta, 0.033)
		_giro = (_giro + _vgiro * minf(delta, 0.033)).clamp(Vector2(-0.12, -0.6), Vector2(0.7, 0.6))
	_antes = global_position
	rotation = Vector3(-_giro.x, 0, _giro.y)
