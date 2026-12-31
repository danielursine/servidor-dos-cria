class_name Vulto
extends Node3D
## Vila vista de longe: as construções de um mesmo canto viram uma malha só, igual às de verdade. De perto
## voltam as peças soltas, que a câmera pode recortar.

const JUNTO := 46.0            ## até onde uma construção entra no mesmo canto
const FOLGA := 40.0            ## além da beira do canto, troca
var _cantos: Array = []        ## {meio, raio, pecas: [MeshInstance3D], mi}
var _t := 0.0

## Uma etapa por canto.
func etapas(m: Mundo) -> Array[Callable]:
	for n in m.get_children():
		if not n.has_meta("construcao"): continue
		var pecas := _pecas(n)
		if pecas.is_empty(): continue
		var p := Vector2(n.position.x, n.position.z); var meu := {}
		for c: Dictionary in _cantos: if p.distance_to(c.meio) < JUNTO: meu = c; break
		if meu.is_empty(): meu = {"meio": p, "raio": 0.0, "pecas": [], "mi": null, "longe": false}; _cantos.append(meu)
		meu.raio = maxf(meu.raio, p.distance_to(meu.meio)); meu.pecas.append_array(pecas)
	_cantos = _cantos.filter(func(c: Dictionary) -> bool: return c.pecas.size() > 2)
	var r: Array[Callable] = []
	for c: Dictionary in _cantos: r.append(_fundir.bind(c))
	return r

func _pecas(n: Node) -> Array:
	return n.find_children("*", "MeshInstance3D", true, false).filter(func(mi: MeshInstance3D) -> bool:
		return mi.visible and mi.get_script() == null and mi.mesh is ArrayMesh and mi.mesh.get_surface_count() == 1 and mi.material_override == null and mi.mesh.surface_get_material(0) == Malha.material() \
			and mi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY and mi.visibility_range_begin == 0.0 and (mi.visibility_range_end == 0.0 or mi.visibility_range_end > JUNTO + FOLGA))

func _fundir(c: Dictionary) -> void:
	var f := Fundir.new(); var aqui := global_transform.affine_inverse()
	for mi: MeshInstance3D in c.pecas: f.somar(mi.mesh, 0, aqui * mi.global_transform)
	if f.vazia(): return
	var g := MeshInstance3D.new(); g.mesh = f.pronta(); g.material_override = Malha.material(); g.visible = false
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(g); c.mi = g
	_trocar(c, _longe(c))

func _longe(c: Dictionary) -> bool:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam == null: return false
	var p := cam.global_position - global_position
	return Vector2(p.x, p.z).distance_to(c.meio) > float(c.raio) + FOLGA + (-3.0 if c.longe else 0.0)

func _trocar(c: Dictionary, longe: bool) -> void:
	if c.longe == longe: return
	c.longe = longe; c.mi.visible = longe
	for mi: Variant in c.pecas: if is_instance_valid(mi): mi.visible = not longe

func _process(delta: float) -> void:
	_t -= delta
	if _t > 0.0: return
	_t = 0.25
	for c: Dictionary in _cantos: if c.mi: _trocar(c, _longe(c))
