extends Node
## Fotografa as árvores sem luz, só a cor pintada, para a versão de longe (Bosque).
##   xvfb-run godot --rendering-method gl_compatibility res://ferramentas/assar_arvores.tscn
## Rode de novo sempre que mudar Natureza.arvore().
func _ready() -> void:
	const L := 256
	for b: Array in [["gaia", "carvalho"], ["mercurio", "arvore_prateada"], ["venus", "murta"]]:
		var tira := Image.create(L * 4, L, false, Image.FORMAT_RGBA8)
		for v in 4:
			var sv := SubViewport.new()
			sv.size = Vector2i(L, L)
			sv.transparent_bg = true
			sv.own_world_3d = true
			sv.msaa_3d = Viewport.MSAA_4X
			sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
			add_child(sv)
			var tx: Array = Dados.coleta[b[1]].pinturas
			var mi := MeshInstance3D.new()
			mi.mesh = Natureza.arvore_coracao(v) if b[0] == "venus" else Natureza.arvore(v, b[0] == "mercurio", tx[0], tx[1])
			var mt := ShaderMaterial.new()
			mt.shader = Shader.new()
			mt.shader.code = "shader_type spatial; render_mode unshaded; uniform sampler2DArray t : source_color, filter_linear_mipmap, repeat_enable; varying flat float k; void vertex() { k = floor(COLOR.a * 255.0 + 0.5); } void fragment() { vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz); ALBEDO = COLOR.rgb * mix(vec3(1.0), texture(t, vec3(UV, min(k, 30.0))).rgb * 2.0, step(k, 99.0)) * (0.80 + 0.28 * n.y); }"
			mt.set_shader_parameter("t", load(Malha.CAMADAS))
			mi.material_override = mt
			sv.add_child(mi)
			var c := Camera3D.new()
			c.projection = Camera3D.PROJECTION_ORTHOGONAL
			c.size = 6.4
			sv.add_child(c)
			c.look_at_from_position(Vector3(0, 3.0, 12), Vector3(0, 3.0, 0))
			for i in 4: await RenderingServer.frame_post_draw
			tira.blit_rect(sv.get_texture().get_image(), Rect2i(0, 0, L, L), Vector2i(v * L, 0))
			sv.queue_free()
		tira.fix_alpha_edges()
		tira.save_png("res://recursos/texturas/%s/%s_arvores_longe.png" % [b[0], b[0]])
	get_tree().quit()
