extends Node3D
## Banca do relógio: só ele, no enquadramento do jogo, de dia e de noite, sem carregar o mundo.
## godot --resolution 1280x720 res://testes/prova_relogio.tscn -- saida=/pasta/nome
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
	for q: Array in [["fechado", 0.0, 1.0, 46.0], ["meio", 0.45, 1.0, 46.0], ["aberto", 1.0, 1.0, 46.0], ["perto", 1.0, 1.0, 26.0], ["noite", 1.0, 0.0, 46.0], ["lado", 1.0, 1.0, 40.0]]:
		RenderingServer.global_shader_parameter_set("g_dia", q[2])
		amb.background_color = Color("#5d7a4c") if q[2] > 0.5 else Color("#241b3a")
		cam.fov = q[3]
		r._aberta = q[1]; r.mostrar(1.0, true, 0.0)
		if q[0] == "lado": r.transform = r.transform * Transform3D(Basis(Vector3.UP, 1.1), Vector3.ZERO)
		for i in 3: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s_%s.png" % [sai, q[0]])
	get_tree().quit()
