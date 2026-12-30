extends SceneTree
## godot --headless --script ferramentas/personagem/guardar_movimentos.gd -- /caminho/movimentos.json
func _init() -> void:
	var j: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(OS.get_cmdline_user_args()[0]))
	var velho := "res://recursos/personagem/movimentos.res"
	var m: Movimentos = load(velho) if "somar" in OS.get_cmdline_user_args() else Movimentos.new()
	m.ossos = PackedStringArray(j.ossos); m.fps = j.fps
	for nome: String in j.clipes:
		var c: Dictionary = j.clipes[nome]
		var q := PackedVector4Array(); var p := PackedVector3Array()
		for i in range(0, c.q.size(), 4): q.append(Vector4(c.q[i], c.q[i + 1], c.q[i + 2], c.q[i + 3]))
		for i in range(0, c.quad.size(), 3): p.append(Vector3(c.quad[i], c.quad[i + 1], c.quad[i + 2]))
		m.clipes[nome] = {"dur": c.dur, "n": int(c.n), "laco": c.laco, "raiz": PackedFloat32Array(c.raiz), "quad": p, "q": q}
	print(ResourceSaver.save(m, "res://recursos/personagem/movimentos.res", ResourceSaver.FLAG_COMPRESS), " ", m.clipes.size(), " clipes")
	quit()
