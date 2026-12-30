class_name FitaDeVoo extends MeshInstance3D
## Fita que fica no ar por onde o bumerangue passou: é ela que mostra a curva.

const PONTOS := 16
var _pts: PackedVector3Array = []
var _t := 0.0

static func nova(c: Color) -> FitaDeVoo:
	var f := FitaDeVoo.new(); f.mesh = ImmediateMesh.new(); f.top_level = true
	var mt := StandardMaterial3D.new(); mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mt.cull_mode = BaseMaterial3D.CULL_DISABLED; mt.vertex_color_use_as_albedo = true; mt.albedo_color = c.lightened(0.45)
	f.material_override = mt; f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; f.extra_cull_margin = 20.0
	return f

func _process(delta: float) -> void:
	global_transform = Transform3D.IDENTITY
	_t += delta
	var p: Vector3 = (get_parent() as Node3D).global_position
	if _pts.is_empty() or _t > 0.022: _t = 0.0; _pts.append(p)
	if _pts.size() > PONTOS: _pts.remove_at(0)
	var im := mesh as ImmediateMesh; im.clear_surfaces()
	if _pts.size() < 3: return
	var cam := get_viewport().get_camera_3d()
	if cam == null: return
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in _pts.size():
		var k := i / float(_pts.size() - 1); var q := _pts[i]
		var rumo := _pts[mini(i + 1, _pts.size() - 1)] - _pts[maxi(i - 1, 0)]
		var l := rumo.cross(cam.global_position - q).normalized() * 0.10 * k
		im.surface_set_color(Color(1, 1, 1, 0.6 * k * k)); im.surface_add_vertex(q + l)
		im.surface_set_color(Color(1, 1, 1, 0.6 * k * k)); im.surface_add_vertex(q - l)
	im.surface_end()
