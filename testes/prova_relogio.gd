extends Node3D
## Banca do relógio: só ele, no enquadramento do jogo, de dia e de noite, sem carregar o mundo.
## godot --resolution 1280x720 res://testes/prova_relogio.tscn -- saida=/pasta/nome [filme] [mao=/pasta/outra_mao.glb]   (outra mão no lugar, para comparar)
func _ready() -> void:
	var sai := ""
	for a in OS.get_cmdline_user_args(): if a.begins_with("saida="): sai = a.substr(6)
	Jogo.estado_novo()
	Jogo.d.vida = 47.0
	var cam := Camera3D.new(); cam.fov = 46.0; add_child(cam)
	var amb := Environment.new(); amb.background_mode = Environment.BG_COLOR; amb.background_color = Color("#5d7a4c")
	var we := WorldEnvironment.new(); we.environment = amb; add_child(we)
	var r := RelogioDeBolso.new(); cam.add_child(r)
	r.transform = CameraJogador.NO_OLHO
	r.visible = true
	r.atualizar(9.0)
	for a in OS.get_cmdline_user_args():
		if not a.begins_with("mao="): continue
		var doc := GLTFDocument.new(); var est := GLTFState.new(); doc.append_from_file(a.substr(4), est)
		var outra := doc.generate_scene(est); r._mao.visible = false; r.add_child(outra)
		for m: MeshInstance3D in outra.find_children("*", "MeshInstance3D", true, false):
			var tinta: Texture2D = (m.mesh.surface_get_material(0) as BaseMaterial3D).albedo_texture
			m.material_override = RelogioDeBolso.material({"pele": 1.0, "tom": Color(Jogo.d.aparencia.get("pele", "#d8a47c")), "pintura": tinta})
	if OS.get_cmdline_user_args().has("filme"):      # abre devagar, mostra de lado e fecha, de perto
		cam.fov = 30.0; var n := 0; var base := r.transform; r._aberta = 0.0
		for q in 176:
			var gira := smoothstep(60.0, 85.0, q) * (1.0 - smoothstep(100.0, 122.0, q))
			r._aberta = clampf((q - 8) / 40.0, 0.0, 1.0) if q < 125 else clampf(1.0 - (q - 126) / 36.0, 0.0, 1.0)
			r.mostrar(1.0, true, 0.0); r.transform = base * Transform3D(Basis(Vector3.UP, 1.1 * gira), Vector3.ZERO)
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("%s_%05d.jpg" % [sai, n], 0.92); n += 1
		get_tree().quit(); return
	for q: Array in [["fechado", 0.0, 1.0, 46.0], ["meio", 0.45, 1.0, 46.0], ["aberto", 1.0, 1.0, 46.0], ["perto", 1.0, 1.0, 26.0], ["noite", 1.0, 0.0, 46.0], ["frente", 1.0, 1.0, 24.0], ["lado", 1.0, 1.0, 30.0], ["ferro", 1.0, 1.0, 46.0]]:
		RenderingServer.global_shader_parameter_set("g_dia", q[2])
		amb.background_color = Color("#5d7a4c") if q[2] > 0.5 else Color("#241b3a")
		cam.fov = q[3]
		r._aberta = q[1]; r.mostrar(1.0, true, 0.0)
		if q[0] == "lado": r.transform = r.transform * Transform3D(Basis(Vector3.UP, 1.1), Vector3.ZERO)
		if q[0] == "frente": r.position += Vector3(0.0, -0.005, 0.0)
		if q[0] == "ferro": r.transform = CameraJogador.NO_OLHO; r.vestir(Criativo.monta("peitoral", {"placas": "minerio_ferro"}, 4))      # só com a peça vestida
		for i in 3: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s_%s.png" % [sai, q[0]])
	get_tree().quit()
