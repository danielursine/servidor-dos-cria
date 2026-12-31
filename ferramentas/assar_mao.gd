extends SceneTree
## Junta as três poses de ferramentas/mao/mao.json numa malha com duas formas (meio, aberta).
func _initialize() -> void:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://ferramentas/mao/mao.json"))
	var pose := func(n: String) -> Array:
		var r := []
		for q: Array in d.poses[n]:
			var v := PackedVector3Array()
			for i in q.size() / 3: v.append(Vector3(q[i * 3], q[i * 3 + 1], q[i * 3 + 2]))
			r.append(v)
		return r
	var cor := PackedColorArray(); var tri := PackedInt32Array()
	for p: float in d.papel: cor.append(Color(p / 4.0, 1, 1, 1))
	for i: float in d.tri: tri.append(int(i))
	var a := []; a.resize(Mesh.ARRAY_MAX); var f: Array = pose.call("fechada")
	a[Mesh.ARRAY_VERTEX] = f[0]; a[Mesh.ARRAY_NORMAL] = f[1]; a[Mesh.ARRAY_COLOR] = cor; a[Mesh.ARRAY_INDEX] = tri
	var m := ArrayMesh.new(); m.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_NORMALIZED; var formas := []
	for n: String in ["meio", "aberta"]:
		m.add_blend_shape(n)
		var b := []; b.resize(3); var q: Array = pose.call(n); b[0] = q[0]; b[1] = q[1]; formas.append(b)
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, formas)
	print("salvo ", ResourceSaver.save(m, "res://recursos/personagem/mao_relogio.res", ResourceSaver.FLAG_COMPRESS), " ", f[0].size()); quit()
