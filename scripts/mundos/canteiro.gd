class_name Canteiro
extends Node3D
## Planta, pedra e árvore a meia distância, do mesmo feitio, numa chamada só. Só entra o que está perto.
## O que foi mexido (golpe, colheita, rebrota) sai daqui e é desenhada sozinha até sossegar.

const PASSO := 0.35
const FOLGA := 3.0     ## quanto se corre entre duas contas: sobra um pouco para nada piscar
var _grupos := {}      ## malha -> [MultiMeshInstance3D, nós]
const LONGE := 20.0    ## daqui para lá a pedra é a simples
var _t := 0.0

func juntar(m: Mundo) -> void:
	for n: NoColeta in m.find_children("*", "NoColeta", false, false):
		var peca := n.em_grupo()
		var g: Array = _grupos.get(peca.mesh, [])
		if g.is_empty():
			g = [_novo(peca, peca.mesh), [], _novo(peca, n.simples()) if n.simples() else null]
			_grupos[peca.mesh] = g
		g[1].append(n)
	for g: Array in _grupos.values():
		g[0].multimesh.instance_count = g[1].size()
		if g[2]: g[2].multimesh.instance_count = g[1].size()
	refazer()

func _novo(peca: MeshInstance3D, malha: Mesh) -> MultiMeshInstance3D:
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = MultiMesh.new()
	mi.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	mi.multimesh.mesh = malha
	mi.material_override = peca.material_override
	mi.cast_shadow = peca.cast_shadow
	mi.custom_aabb = AABB(Vector3.ONE * -200, Vector3.ONE * 400)
	add_child(mi)
	return mi

func _process(delta: float) -> void:
	_t -= delta
	if _t <= 0.0: refazer()

func refazer() -> void:
	_t = PASSO
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	var olho := cam.global_position if cam else Vector3.ZERO
	for g: Array in _grupos.values():
		var mm: MultiMesh = g[0].multimesh
		var i := 0; var j := 0
		for n: NoColeta in g[1]:
			var junta := n.sossegada()
			if n._renasce <= 0.0: n.em_grupo().visible = not junta
			var d := olho.distance_to(n.position)
			if junta and d < n.longe + FOLGA and d > n.perto - FOLGA:
				if g[2] and d > LONGE:
					g[2].multimesh.set_instance_transform(j, n.transform * n._malha.transform)
					j += 1
				else:
					mm.set_instance_transform(i, n.transform * n._malha.transform)
					i += 1
		mm.visible_instance_count = i
		g[0].visible = i > 0
		if g[2]: g[2].multimesh.visible_instance_count = j; g[2].visible = j > 0
