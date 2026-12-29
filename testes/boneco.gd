extends Node3D
## Bancada do personagem: cada pose de frente, de lado e de costas, com o chão marcado.
##   godot --fixed-fps 60 res://testes/boneco.tscn -- saida=/tmp/fotos
## Grava boneco_*.png. Serve para conferir simetria, pés no chão e articulações.

const AP := {"cabelo": 0, "cor_cabelo": "#1a1620", "roupa": "#4b423e", "faixa": "#33496f", "pele": "#d8a47c"}
var saida := "user://"
var so := ""        ## so=correr,rolar: só essas folhas
var cam: Camera3D
var itens: Array = []

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("saida="): saida = a.substr(6)
		if a.begins_with("so="): so = a.substr(3)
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
	if "rosto" in OS.get_cmdline_user_args():
		await _rosto()
		get_tree().quit()
		return
	if "gente" in OS.get_cmdline_user_args():
		await _gente()
		get_tree().quit()
		return
	if "mao" in OS.get_cmdline_user_args():
		await _mao()
		get_tree().quit()
		return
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
	for g: String in ["corte_d", "corte_e", "vertical", "estocada", "giro", "ascendente", "investida", "contra", "aereo", "mergulho"]:
		passos = []
		for i in 6: passos.append(["golpe", 0.0, i / 5.0, g, 0])
		await folha("golpe_" + g, passos, mart, [150.0])
	await folha("outros", [["aparar", 0.0, 0.5, "", 40], ["ar", 0.0, 0.0, "", 40], ["freio", 0.0, 0.3, "", 10], ["coletar", 0.0, 0.3, "", 20], ["coletar", 0.0, 0.7, "", 20], ["pegar", 0.0, 0.5, "", 40]], mart, [150.0])
	get_tree().quit()

## Cabeça de perto, de quatro lados, com o corpo inteiro ao fundo do corte.
func _rosto() -> void:
	for i in 4:
		var b := ModeloHumano.new()
		add_child(b)
		b.montar(AP if i < 3 else AP.merged({"cabelo": 1}, true))
		b.position.x = (i - 1.5) * 0.62
		b.rotation_degrees.y = [180.0, 130.0, 0.0, 160.0][i]
		b.animador.tempo = 0.0
	for i in 30: await get_tree().process_frame
	cam.size = 0.62
	cam.keep_aspect = Camera3D.KEEP_HEIGHT
	cam.position = Vector3(0, 1.50, 5)
	RenderingServer.render_loop_enabled = true
	for i in 4: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(saida + "/boneco_rosto.png")

## A mão de perto, com cada arma de verdade: frente, lado e cima. Colunas: martelo, espada, adaga, machado, picareta, arco.
func _mao() -> void:
	cam.projection = Camera3D.PROJECTION_PERSPECTIVE
	cam.fov = 14.0
	cam.near = 0.02
	for n in get_children(): if n is MeshInstance3D: n.visible = false
	var b := ModeloHumano.new()
	add_child(b)
	b.montar(AP)
	var luz := DirectionalLight3D.new()
	luz.light_color = Color("#9fb4e8"); luz.light_energy = 0.35
	add_child(luz)
	var mi := MeshInstance3D.new()
	b.mao_d.add_child(mi)
	var armas := ["martelo", "espada", "adaga", "machado", "picareta", "arco"]
	get_window().size = Vector2i(340, 340)
	var o := Image.create(340 * armas.size(), 340 * 3, false, Image.FORMAT_RGB8)
	for x in armas.size():
		var ps := {}
		for pa: Dictionary in Dados.tipos[armas[x]].partes.slice(0, 3): ps[pa.id] = FabricaItem.parte_crua(armas[x], pa.id, "minerio_ferro" if pa.id != "cabo" else "madeira_carvalho")
		var it := FabricaItem.novo_item(armas[x], ps) if x > 0 else FabricaItem.inicial("martelo_hefesto", Dados.forja.inicial.martelo_hefesto)
		mi.mesh = ModeloArma.malha(it)
		mi.transform = ModeloArma.assento(it)
		b.animador.assento = mi.basis
		if b.martelo_cinto: b.martelo_cinto.visible = x > 0
		b.animador.empunha = Jogador._empunhadura(it)
		b.animador.comp = mi.mesh.get_aabb().end.y
		for i in 40: b.animar("golpe", 0.0, 1 / 60.0, 0.40, "corte_e" if x < 5 else "disparo")
		var c := b.mao_d.global_position
		var q := b.mao_d.global_basis.orthonormalized()
		# frente = os nós dos dedos; lado = as pontas dos dedos fechando; cima = ao longo do cabo
		for y in 3:
			var de: Vector3 = [q * Vector3(0.75, 0.25, 0.5), q * Vector3(0.1, 0.2, -1.0), q * Vector3(-0.15, 1.0, -0.35)][y]
			cam.look_at_from_position(c + de.normalized() * 1.7, c, Vector3.UP if absf(de.normalized().y) < 0.95 else Vector3.FORWARD)
			luz.look_at_from_position(cam.position, c + Vector3(0.2, -0.3, 0))
			RenderingServer.render_loop_enabled = true
			for i in 3: await RenderingServer.frame_post_draw
			var im := get_viewport().get_texture().get_image(); im.convert(Image.FORMAT_RGB8)
			o.blit_rect(im, Rect2i(0, 0, 340, 340), Vector2i(x * 340, y * 340))
			RenderingServer.render_loop_enabled = false
	o.save_png(saida + "/boneco_mao.png")

## Gestos dos moradores: quem faz, o quê, e quatro instantes de cada.
func _gente() -> void:
	var l := {"oficios": [["tales", "martelar", 0.29], ["marta", "varrer", 0.62], ["baltar", "garimpar", 0.48]], "conversa": [["dona_cora", "conversar", 0.75], ["bran", "cruzados", 0.5], ["nilo", "cocar", 0.5], ["lena", "acenar", 0.18]],
		"carga": [["otto", "andar", 0.2], ["salvia", "andar", 0.2], ["cleon", "andar", 0.2]], "resto": [["salvia", "colher", 1.05], ["tico", "brincar", 0.15], ["zoe", "andar", 0.12], ["iris", "cintura", 0.5]]}
	for nome: String in l:
		var bs: Array = []
		var k := 0
		var n: int = l[nome].size() * 4
		for q: Array in l[nome]:
			for i in 4:
				var b := ModeloHumano.new()
				add_child(b)
				var v: Dictionary = Dados.npcs.moradores[q[0]].visual
				b.montar(v)
				Npc.preparar(b, v)
				b.position.x = (k - (n - 1) * 0.5) * 1.3
				b.rotation_degrees.y = 130.0
				b.animador.tempo = 0.0
				b.falando = q[1] == "conversar"
				for f in 90 + int(i * float(q[2]) * 60.0): b.animar(q[1], 1.5 if q[1] == "andar" else 0.0, 1 / 60.0)
				bs.append(b)
				k += 1
		cam.size = 2.7
		cam.position = Vector3(0, 1.12, 8)
		get_window().size = Vector2i(n * 170, int(n * 170 * 2.7 / (n * 1.3)))
		RenderingServer.render_loop_enabled = true
		for i in 4: await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/gestos_%s.png" % [saida, nome])
		RenderingServer.render_loop_enabled = false
		for b: Node in bs: b.queue_free()
		await get_tree().process_frame

## giros: 180 = de frente, 90 = de lado, 0 = de costas
func folha(nome: String, poses: Array, arma: Dictionary, giros := [180.0, 90.0, 0.0]) -> void:
	if so != "" and not nome in so.split(","): return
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
			b.animador.empunha = "martelo"; b.animador.comp = 0.62; b.animador.folga = 0.09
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
