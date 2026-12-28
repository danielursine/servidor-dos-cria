extends Node3D
## Bancada do personagem: cada pose de frente, de lado e de costas, com o chão marcado.
##   godot --fixed-fps 60 res://testes/boneco.tscn -- saida=/tmp/fotos
## Grava boneco_*.png. Serve para conferir simetria, pés no chão e articulações.

const AP := {"cabelo": 0, "cor_cabelo": "#1a1620", "roupa": "#4b423e", "faixa": "#223566", "pele": "#d8a47c"}
var saida := "user://"
var cam: Camera3D
var itens: Array = []

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("saida="): saida = a.substr(6)
	RenderingServer.render_loop_enabled = false   # só desenha na foto; exige --fixed-fps
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("#aebcc4")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("#d8dcf0")
	env.environment.ambient_light_energy = 0.35
	add_child(env)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-42, 205, 0)
	sol.light_energy = 0.8
	add_child(sol)
	var chao := MeshInstance3D.new()
	var pl := BoxMesh.new()
	pl.size = Vector3(40, 0.02, 1.6)
	chao.mesh = pl
	chao.position.y = -0.01
	chao.material_override = Malha.brilhante(Color("#6d7f86"))
	add_child(chao)
	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	add_child(cam)
	var mart := FabricaItem.inicial("martelo_hefesto", Dados.forja.inicial.martelo_hefesto)
	# nome: [estado, velocidade, progresso, golpe, quadros antes da foto]
	await folha("parado", [["parado", 0.0, 0.0, "", 90]], mart)
	var passos: Array = []
	for i in 6: passos.append(["andar", 1.7, 0.0, "", 90 + i * 8])
	await folha("andar", passos, mart, [90.0])
	passos = []
	for i in 6: passos.append(["andar", 3.6, 0.0, "", 90 + i * 5])
	await folha("trotar", passos, mart, [90.0])
	passos = []
	for i in 6: passos.append(["andar", 6.6, 0.0, "", 90 + i * 4])
	await folha("correr", passos, mart, [90.0])
	passos = []
	for i in 6: passos.append(["rolar", 6.0, i / 5.0, "", 0])
	await folha("rolar", passos, mart, [90.0])
	for g: String in ["corte_d", "corte_e", "vertical", "estocada", "giro"]:
		passos = []
		for i in 6: passos.append(["golpe", 0.0, i / 5.0, g, 0])
		await folha("golpe_" + g, passos, mart, [150.0])
	await folha("outros", [["aparar", 0.0, 0.5, "", 40], ["ar", 0.0, 0.0, "", 40], ["voar", 0.0, 0.0, "", 40], ["coletar", 0.0, 0.3, "", 20], ["coletar", 0.0, 0.7, "", 20], ["pegar", 0.0, 0.5, "", 40]], mart, [150.0])
	get_tree().quit()

## giros: 180 = de frente, 90 = de lado, 0 = de costas
func folha(nome: String, poses: Array, arma: Dictionary, giros := [180.0, 90.0, 0.0]) -> void:
	var bs: Array = []
	var n := poses.size() * giros.size()
	var k := 0
	for q: Array in poses:
		for g: float in giros:
			var b := ModeloHumano.new()
			add_child(b)
			b.montar(AP)
			b.position.x = (k - (n - 1) * 0.5) * 1.35
			b.rotation_degrees.y = g
			var mi := MeshInstance3D.new()
			mi.mesh = ModeloArma.malha(arma)
			b.mao_d.add_child(mi)
			b.animador.empunha = "martelo"
			b.animador.tempo = 3.0
			if q[4] == 0:   # percorre a ação desde o começo, como no jogo
				for i in 30: b.animar("parado", 0.0, 1 / 60.0)
				for i in int(q[2] * 28.0) + 1: b.animar(q[0], q[1], 1 / 60.0, i / 28.0, q[3])
			else:
				for i in int(q[4]): b.animar(q[0], q[1], 1 / 60.0, q[2], q[3])
			bs.append(b)
			k += 1
	cam.size = 2.6
	cam.position = Vector3(0, 1.0, 8)
	var larg := maxi(n, 3) * 1.35
	get_window().size = Vector2i(int(larg * 260), 676)
	RenderingServer.render_loop_enabled = true
	for i in 4: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/boneco_%s.png" % [saida, nome])
	RenderingServer.render_loop_enabled = false
	for b: Node in bs: b.queue_free()
	await get_tree().process_frame
