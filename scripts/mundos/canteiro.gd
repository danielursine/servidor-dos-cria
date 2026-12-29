class_name Canteiro
extends Node3D
## Planta, pedra e árvore a meia distância, do mesmo feitio, numa chamada só. Só entra o que está perto.
## O que foi mexido (golpe, colheita, rebrota) sai daqui e é desenhada sozinha até sossegar.

const PASSO := 0.35
const FOLGA := 3.0     ## quanto se corre entre duas contas: sobra um pouco para nada piscar
var _grupos := {}      ## malha -> [MultiMeshInstance3D, nós]
var _t := 0.0

func juntar(m: Mundo) -> void:
	for n: NoColeta in m.find_children("*", "NoColeta", false, false):
		var peca := n.em_grupo()
		var g: Array = _grupos.get(peca.mesh, [])
		if g.is_empty():
			var mi := MultiMeshInstance3D.new()
			mi.multimesh = MultiMesh.new()
			mi.multimesh.transform_format = MultiMesh.TRANSFORM_3D
			mi.multimesh.mesh = peca.mesh
			mi.material_override = peca.material_override
			mi.cast_shadow = peca.cast_shadow
			mi.custom_aabb = AABB(Vector3.ONE * -200, Vector3.ONE * 400)
			add_child(mi)
			g = [mi, []]
			_grupos[peca.mesh] = g
		g[1].append(n)
	for g: Array in _grupos.values(): g[0].multimesh.instance_count = g[1].size()
	refazer()

func _process(delta: float) -> void:
	_t -= delta
	if _t <= 0.0: refazer()

func refazer() -> void:
	_t = PASSO
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	var olho := cam.global_position if cam else Vector3.ZERO
	for g: Array in _grupos.values():
		var mm: MultiMesh = g[0].multimesh
		var i := 0
		for n: NoColeta in g[1]:
			var junta := n.sossegada()
			if n._renasce <= 0.0: n.em_grupo().visible = not junta
			var d := olho.distance_to(n.position)
			if junta and d < n.longe + FOLGA and d > n.perto - FOLGA:
				mm.set_instance_transform(i, n.transform * n._malha.transform)
				i += 1
		mm.visible_instance_count = i
		g[0].visible = i > 0
