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

# ---------------------------------------------------------------- esticamento da pele
## Malha pronta para medir: posições, pesos e arestas sem repetição (costuras de textura unidas).
static func pele(b: ModeloHumano) -> Dictionary:
	for mi: MeshInstance3D in b.find_children("*", "MeshInstance3D", true, false):
		if not mi.visible or mi.skin == null or mi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY: continue
		var a := mi.mesh.surface_get_arrays(0)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var ponto := {}; var mesmo := PackedInt32Array()
		mesmo.resize(v.size())
		for i in v.size():
			var c := Vector3i((v[i] * 20000.0).round())
			if not ponto.has(c): ponto[c] = i
			mesmo[i] = ponto[c]
		var vistas := {}; var ar := PackedInt32Array(); var comp := PackedFloat32Array()
		for t in range(0, ix.size(), 3):
			for k in 3:
				var p := mesmo[ix[t + k]]; var q := mesmo[ix[t + (k + 1) % 3]]
				if p == q: continue
				var ch := Vector2i(mini(p, q), maxi(p, q))
				if vistas.has(ch): continue
				vistas[ch] = true
				ar.append(p); ar.append(q); comp.append(v[p].distance_to(v[q]))
		return {"mi": mi, "v": v, "os": a[Mesh.ARRAY_BONES], "ps": a[Mesh.ARRAY_WEIGHTS], "ar": ar, "comp": comp}
	return {}

static func _deforma(pl: Dictionary) -> PackedVector3Array:
	var mi: MeshInstance3D = pl.mi
	var esq: Skeleton3D = mi.get_node(mi.skeleton)
	var ms: Array[Transform3D] = []
	for i in mi.skin.get_bind_count():
		var o := mi.skin.get_bind_bone(i)
		if o < 0: o = esq.find_bone(mi.skin.get_bind_name(i))
		ms.append(esq.get_bone_global_pose(o) * mi.skin.get_bind_pose(i))
	var v: PackedVector3Array = pl.v; var os: PackedInt32Array = pl.os; var ps: PackedFloat32Array = pl.ps
	var r := PackedVector3Array(); r.resize(v.size())
	for i in v.size():
		var h := Vector3.ZERO
		for k in 4:
			var w := ps[i * 4 + k]
			if w > 0.0: h += (ms[os[i * 4 + k]] * v[i]) * w
		r[i] = h
	return r

## Pior aresta da pose: [quanto cresceu em metros, quantas vezes, osso, quantas passaram de 6 cm, posição de origem].
static func estica(pl: Dictionary) -> Array:
	var r := _deforma(pl)
	var ar: PackedInt32Array = pl.ar; var comp: PackedFloat32Array = pl.comp; var os: PackedInt32Array = pl.os
	var pior := 0.0; var vezes := 0.0; var onde := 0; var n := 0
	for i in comp.size():
		var d := r[ar[i * 2]].distance_to(r[ar[i * 2 + 1]])
		var c := d - comp[i]
		if c > 0.06: n += 1
		if c > pior: pior = c; onde = ar[i * 2]; vezes = d / maxf(comp[i], 0.0001)
	var esq: Skeleton3D = pl.mi.get_node(pl.mi.skeleton)
	return [pior, vezes, pl.mi.skin.get_bind_name(os[onde * 4]) if pl.mi.skin.get_bind_bone(os[onde * 4]) < 0 else esq.get_bone_name(pl.mi.skin.get_bind_bone(os[onde * 4])), n, pl.v[onde]]
