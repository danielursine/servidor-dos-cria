class_name MedirCorpo
extends RefCounted
## Medidas do corpo animado para os testes: ponto mais baixo da malha e escorregão do pé.

## Ponto mais baixo do corpo desenhado, em metros acima do chão (negativo = enterrado).
static func mais_baixo(b: ModeloHumano, so: MeshInstance3D = null) -> float:
	var y := 9.0
	for mi: MeshInstance3D in b.find_children("*", "MeshInstance3D", true, false):
		if not mi.visible or mi.mesh == null or (so and mi != so): continue
		if mi.skin:
			var esq: Skeleton3D = mi.get_node(mi.skeleton)
			var ms: Array[Transform3D] = []
			for i in mi.skin.get_bind_count():
				var o := mi.skin.get_bind_bone(i)
				if o < 0: o = esq.find_bone(mi.skin.get_bind_name(i))
				ms.append(esq.global_transform * esq.get_bone_global_pose(o) * mi.skin.get_bind_pose(i))
			for s in mi.mesh.get_surface_count():
				var a := mi.mesh.surface_get_arrays(s)
				var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
				var os: PackedInt32Array = a[Mesh.ARRAY_BONES]
				var ps: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
				for i in range(0, v.size(), 3):
					var h := 0.0
					for k in 4:
						if ps[i * 4 + k] > 0.0: h += (ms[os[i * 4 + k]] * v[i]).y * ps[i * 4 + k]
					y = minf(y, h)
		else:
			for s in mi.mesh.get_surface_count():
				var vs: PackedVector3Array = mi.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
				for p in vs: y = minf(y, (mi.global_transform * p).y)
	return y
