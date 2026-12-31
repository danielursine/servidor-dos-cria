extends Node
## Joga sozinho e tira fotos: serve para ver se nada quebrou na tela.
##   godot --fixed-fps 60 res://testes/roteiro.tscn -- cenario=menu saida=/tmp/fotos
## Cenários: menu, gaia, forja, forja_ruim, forja_toque, paineis, mercurio, luta, serpente, poderes, toque, dedos, roda, recurso, forte, controle, laminas, loja, camera, camera_casas, camera_casas1, camera_casas2, camera_prata, casas, casas_mercurio, gente, desempenho, peso, cena_gaia, cena_mercurio, cena_noite, claro_dia, claro_noite, opcoes, oclusao, vila_gaia, vila_mercurio

var saida := "user://"
var cenario := "menu"
var so := PackedStringArray()     ## so=vila,rua: só essas fotos (cenários cena_*)
var p: Node
var _filme := false               ## grava 20 quadros por segundo em vez de fotos soltas
var _quadro := 0
const SLOT := 2

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("saida="): saida = a.substr(6)
		if a.begins_with("so="): so = a.substr(3).split(",")
		if a.begins_with("cenario="): cenario = a.substr(8)
		if a == "filme": _filme = true
	process_mode = PROCESS_MODE_ALWAYS
	RenderingServer.render_loop_enabled = cenario == "desempenho"
	# Aqui não há placa de vídeo: o Automático veria lentidão e estragaria as fotos.
	Jogo.opcoes = Ajustes.PADRAO.duplicate(true)
	Jogo.opcoes.qualidade = Ajustes.ALTO
	Jogo.aplicar_opcoes()
	p = load("res://cenas/principal.tscn").instantiate()
	add_child(p)
	await seg(1.2)
	if _filme: _filmar()
	await call("c_" + cenario)
	print("FIM ", cenario)
	get_tree().quit()

func seg(t: float) -> void: await get_tree().create_timer(t, true, false, true).timeout

var _grava := false
var _pausa := false       ## troca de cenário entre dois trechos do filme
var _salto := 2                ## 1 foto a cada tantos quadros de jogo
func _corta() -> void: _quadro = 0; _grava = true
func _filmar() -> void:
	# Os pedaços c_v1 a c_v6 só gravam depois do _corta(): a montagem do palco não entra.
	while cenario.length() == 2 and not _grava: await get_tree().process_frame
	while true:
		for i in _salto: await get_tree().process_frame
		while _pausa: await get_tree().process_frame
		RenderingServer.render_loop_enabled = true
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/%05d.jpg" % [saida, _quadro], 0.9)
		_quadro += 1
		RenderingServer.render_loop_enabled = false

func foto(nome: String) -> void:
	if _filme: return
	# Só desenha os quadros da foto: sem placa de vídeo, desenhar tudo levaria minutos.
	# Precisa de --fixed-fps 60; tirar se um dia houver partículas de GPU.
	RenderingServer.render_loop_enabled = true
	for i in 2: await RenderingServer.frame_post_draw
	while Retrato.ocupado(): await RenderingServer.frame_post_draw
	for i in 4: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/%s_%s.jpg" % [saida, cenario, nome], 0.85)
	RenderingServer.render_loop_enabled = cenario == "desempenho"

func acao(a: String, t := 0.08) -> void:
	Input.action_press(a)
	await seg(t)
	Input.action_release(a)
	await seg(0.05)

func apertar(a: String, ap: bool) -> void:
	var e := InputEventAction.new()
	e.action = a
	e.pressed = ap
	Input.parse_input_event(e)

func evento(a: String) -> void:
	for ap: bool in [true, false]:
		var e := InputEventAction.new()
		e.action = a
		e.pressed = ap
		Input.parse_input_event(e)
		await seg(0.12)

func comecar(m := "gaia", hora := 10.0) -> void:
	p.comecar(SLOT, "Teste", {})
	await seg(1.4)
	Jogo.d.hora = hora
	if m != "gaia":
		Jogo.d.contadores["pecas_forjadas"] = 1
		p.trocar_mundo(m)
		await seg(1.6)

func levar(x: float, z: float, gui := 0.0) -> void:
	Jogo.jogador.global_position = Jogo.mundo.no_chao(Vector2(x, z), 0.2)
	Jogo.jogador.rotation.y = gui
	Jogo.jogador.camera.guinada = gui
	await seg(0.8)

func item(tipo: String, mat: String, q := 3) -> Dictionary:
	var ps := {}
	for pa: Dictionary in Dados.tipos[tipo].partes.slice(0, 3):
		ps[pa.id] = FabricaItem.parte_crua(tipo, pa.id, mat)
		ps[pa.id].qualidade = q
		ps[pa.id].molde = FabricaItem.molde_ideal(tipo, pa.id)
	var it := FabricaItem.novo_item(tipo, ps)
	Jogo.d.itens.append(it)
	return it

func quer(n: String) -> bool:
	var l := Array(so).filter(func(x: String) -> bool: return x != "estreita")
	return l.is_empty() or n in l

func fechar() -> void:
	for t in Jogo.ui.telas.get_children(): t.queue_free()
	await seg(0.3)

func c_menu() -> void:
	await foto("1")
	p._menu.slots(true)
	await seg(0.4)
	await foto("2")
	p._menu._slot = SLOT   # não toca nos outros saves
	p._menu.criar()
	await seg(1.6)
	await foto("3")
	await evento("ui_accept")
	await seg(2.0)
	await foto("4")

func c_gaia() -> void:
	await comecar()
	await foto("nascer")
	await acao("mover_frente", 1.2)
	await foto("andar")
	await levar(0, 14, 0.0)
	await foto("forja_fora")
	await levar(20, 20, 2.0)
	await foto("campo")
	Jogo.d.vida = 37.0
	Input.action_press("ver_vida")
	await seg(1.2)
	await foto("relogio")
	Input.action_release("ver_vida")
	await seg(0.6)
	Jogo.d.hora = 18.0
	await seg(1.0)
	await foto("tarde")
	Jogo.d.hora = 23.0
	await seg(1.0)
	await foto("noite")

func c_mercurio() -> void:
	await comecar("mercurio", 11.0)
	await foto("chegada")
	Jogo.jogador.camera.guinada += PI
	await seg(0.6)
	await foto("chegada2")
	for e: Dictionary in Jogo.mundo.def.estruturas:
		var v := Dados.v2(e.pos)
		await levar(v.x, v.y + 13, 0.0)
		await foto("%s_%d_%d" % [e.tipo, v.x, v.y])
	var g: Dictionary = Jogo.mundo.def.mobs[0]
	await levar(g.centro[0], g.centro[1] + 8, 0.0)
	await foto("bichos")

## Ferreiro de verdade. Fogo e rebolo: segura o botão e passeia com a peça. Bigorna: ergue, mira e solta.
## mira(golpe) -> cm na bigorna; aperta(bool) troca o botão; erra: a cada quantas pancadas a mão cai fora.
func tocar(f: TelaForja, ate: Callable, mira := Callable(), aperta := Callable(), erra := 0) -> int:
	MusicaForja.surdo = true
	var fase := f.fase
	var feitas := 0
	var mao := func(ap: bool, forte := false) -> void:
		if aperta.is_valid(): aperta.call(ap)
		else: apertar("atacar_forte" if forte else "atacar", ap)
	if fase != TelaForja.F.BIGORNA:
		mao.call(true)
		for q in 60 * 40:
			if f.fase != fase or ate.call(): break
			f._foco = sin(q / 60.0 * 1.3) * 0.8
			await get_tree().process_frame
		mao.call(false)
		await get_tree().process_frame
		return 0
	for q in 400:
		if f.fase != fase or ate.call(): break
		var onde: Vector2 = mira.call(feitas) if mira.is_valid() else mira_lamina(f).call(feitas)
		if erra > 0 and feitas % erra == erra - 1: onde.y += 9.0
		f._cursor = onde
		feitas += 1
		var forte := feitas % 9 == 8 and not aperta.is_valid()
		mao.call(true, forte)
		for k in 16:
			await get_tree().process_frame
			if f.fase == fase: f._cursor = onde
		mao.call(false, forte)
		for k in 9: await get_tree().process_frame
	return feitas

## Bate onde a peça mais foge do giz: insiste para afinar, muda de lugar para engrossar.
var _onde_bate := -9
var _falta_bater := 0
func mira_lamina(f: TelaForja) -> Callable:
	return func(_g: int) -> Vector2:
		var s := f.mv
		var e := Leitura.extremos(s)
		if s.molde: return f.sugestao()
		if _falta_bater > 0 and s.estado(clampi(_onde_bate, e.x, e.y)) > 0.0: _falta_bater -= 1
		else:
			var r := s.risco_giz(); var pior := -1.0; var onde := (e.x + e.y) / 2
			for i in range(e.x, e.y + 1):
				var d := s.w[i] - r[i] if r[i] > 0.0 else 0.1
				if d < 0.0 and absi(_onde_bate - i) < 4 or s.estado(i) < 0.0: continue
				var peso := absf(d) * (2.2 if mini(i - e.x, e.y - i) < 3 and d > 0.0 else 1.0) - s.cansaco[i] * 0.05      # a ponta primeiro
				if peso > pior: pior = peso; onde = i
			_falta_bater = 3 if r[onde] <= 0.0 or s.w[onde] > r[onde] else 0
			_onde_bate = onde
		var i := clampi(_onde_bate, e.x, e.y)
		return Vector2(s.x_de(i), s.c[i])

## Segura no banho até a faixa dourada (ou até onde se pedir).
func no_banho(f: TelaForja, ate := MetalVivo.IDEAL) -> void:
	while f._mergulho >= 0.0 and f._mergulho < ate: await get_tree().process_frame

func lixar(f: TelaForja, aperta := Callable()) -> void:
	if f.fase != TelaForja.F.REFINO: return
	if aperta.is_valid(): aperta.call(true)
	else: apertar("atacar", true)
	for i in MetalVivo.CELULAS:
		f._foco = (i + 0.5) / MetalVivo.CELULAS * 2.0 - 1.0
		for q in 200:
			if f.fase != TelaForja.F.REFINO or f.mv.lixa[i] >= 1.1: break
			await get_tree().process_frame
	if aperta.is_valid(): aperta.call(false)
	else: apertar("atacar", false)
	await seg(0.1)

func mergulhar(f: TelaForja, l: String) -> void:
	f._escolher_liquido(l)
	await seg(0.4)
	apertar("atacar", true)
	await seg(0.05)
	await no_banho(f, 0.3)
	await foto("8vapor")
	await no_banho(f)
	apertar("atacar", false)

func forjar_tocando(f: TelaForja, materiais: Array, golpes: int, liquido: String, fotos := true, erra := 0) -> void:
	for m: String in materiais:
		f._pegar(m)
		await seg(0.05)
	if fotos: await foto("1montar")
	await evento("interagir")
	await seg(0.6)
	var voltas := 0
	while f.s.golpes < golpes and f.fase in [TelaForja.F.FOGO, TelaForja.F.BIGORNA]:
		voltas += 1
		var alvo := 0.45 if voltas == 1 else 0.85
		await tocar(f, func() -> bool: return f.s.estado_calor() > alvo, Callable(), Callable(), erra)
		if fotos and voltas == 1:
			await foto("2fole")
			await tocar(f, func() -> bool: return f.s.estado_calor() > 0.8)
			await foto("3quente")
		await evento("interagir")
		await seg(0.4)
		var meta := mini(golpes, 6 if fotos and voltas == 1 else golpes)
		await tocar(f, func() -> bool: return f.s.golpes >= meta or f.s.estado_calor() < 0.05, mira_lamina(f), Callable(), erra)
		if fotos and voltas == 1:
			await foto("4bateu")
			await tocar(f, func() -> bool: return f.s.estado_calor() < 0.05 or f.s.golpes >= golpes, mira_lamina(f), Callable(), erra)
			await foto("5frase")
		print("  volta %d: golpes %d, seguidas %d, forma %.2f, giz %s, calor %.2f, sustento %.2f, trinca %.2f, %s" % [voltas, f.s.golpes, f._seguidas, f.mv.forma(), f.mv.alvo_tipo(), f.s.estado_calor(), Leitura.sustento(f.s).valor, f.s.trinca, Leitura.ler(f.s).tipo])
		if f.s.golpes < golpes: await evento("aparar")
		await seg(0.3)
	if fotos: await foto("6pronta")
	if f.fase == TelaForja.F.FOGO: f._ir(TelaForja.F.BIGORNA)
	f._ir(TelaForja.F.TEMPERA)
	await seg(0.8)
	if fotos: await foto("7tempera")
	await mergulhar(f, liquido)
	await seg(0.3)
	if fotos: await foto("9prato")
	await seg(1.8)
	if fotos: await foto("9rebolo")
	await lixar(f)
	if fotos: await foto("9rebolo_b")
	await evento("interagir")
	await seg(0.4)

func c_forja() -> void:
	await comecar()
	for m: String in ["minerio_ferro", "madeira_carvalho", "couro_javali", "pena_dodo", "garra_dodo", "chifre_demonio"]: Jogo.dar(m, 9, true)
	p.abrir_forja()
	await seg(1.2)
	var f: TelaForja = p._forja
	await foto("0entrada")
	await forjar_tocando(f, ["minerio_ferro", "minerio_ferro"], 30, "oleo")
	print("notas ", f.mv.notas, " porque ", f.mv.porque(), " resultado ", f._resultado.get("tipo", ""), " ", f._resultado.get("nota", 0), " ", f._resultado.get("causa", ""))
	await foto("a_acabar")
	f._opcoes_encaixe("cabo")
	await seg(0.2)
	f._encaixe["cabo"] = FabricaItem.parte_crua(f.tipo, "cabo", "madeira_carvalho")
	f._montar_final()
	await seg(1.2)
	await foto("b_revelar")
	print("receitas ", Jogo.d.receitas.keys())
	f._nova_peca()
	await seg(0.6)
	await evento("usar_pocao")
	await seg(0.4)
	await foto("c_lembrar")
	f.sair()
	await seg(1.0)
	await foto("d_volta")

## A mesma forja só com o dedo: toque vira mouse, como no celular.
func c_forja_toque() -> void:
	await comecar()
	Acoes.dispositivo = "toque"
	Acoes.dispositivo_mudou.emit("toque")
	for m: String in ["minerio_ferro", "pena_dodo"]: Jogo.dar(m, 9, true)
	p.abrir_forja()
	await seg(1.2)
	var f: TelaForja = p._forja
	var escala := get_viewport().get_visible_rect().size / f._raiz.size
	var toca := func(pos: Vector2) -> void:
		dedo(0, pos, true)
		await seg(0.05)
		dedo(0, pos, false)
		await seg(0.2)
	var aperta := func(txt: String) -> void:
		for b: Control in f._barra.get_children() + f._lista.get_children():
			if b is Button and b.text.begins_with(txt):
				await toca.call(b.get_global_rect().get_center() * escala)
				return
	await aperta.call("Minério")
	await aperta.call("Minério")
	print("colocados ", f.s.colocados.size())
	# Arrasta o segundo pedaço com o dedo.
	var pos0: Vector2 = f.s.colocados[1].pos
	var na := func(cm: Vector2) -> Vector2: return f._cam.unproject_position(f.global_position + Vector3(cm.x * f.esc, 0.03, cm.y * f.esc))
	dedo(0, na.call(pos0), true)
	await seg(0.05)
	arrasto(0, na.call(pos0 + Vector2(-3, 1)), Vector2(-20, 6))
	await seg(0.1)
	dedo(0, na.call(pos0 + Vector2(-3, 1)), false)
	await seg(0.2)
	print("arrastou ", f.s.colocados[1].pos.distance_to(pos0) > 1.5)
	await aperta.call("Levar")
	await seg(0.6)
	print("fogo ", f.fase == TelaForja.F.FOGO)
	var alvo := [Vector2.ZERO]
	var bate := func(ap: bool) -> void: dedo(0, alvo[0], ap)
	alvo[0] = f._barra.get_child(0).get_global_rect().get_center() * escala
	await tocar(f, func() -> bool: return f.s.estado_calor() > 0.8, Callable(), bate)
	print("fole pelo botão ", f.s.estado_calor() > 0.5)
	await aperta.call("À bigorna")
	await seg(0.6)
	await foto("1bigorna")
	var g0: int = f.s.golpes
	var mira := mira_lamina(f)
	await tocar(f, func() -> bool: return f.s.golpes >= g0 + 12, func(g: int) -> Vector2:
		var cm: Vector2 = mira.call(g)
		alvo[0] = na.call(cm)
		return cm, bate)
	await foto("2golpes")
	print("golpes ", f.s.golpes, " seguidas ", f._seguidas)
	await aperta.call("Têmpera")
	await seg(0.6)
	await aperta.call("Óleo")
	await seg(0.3)
	alvo[0] = f._barra.get_child(0).get_global_rect().get_center() * escala
	dedo(0, alvo[0], true)
	await seg(0.05)
	await no_banho(f)
	await foto("3vapor")
	dedo(0, alvo[0], false)
	await seg(2.2)
	print("rebolo ", f.fase == TelaForja.F.REFINO)
	alvo[0] = f._barra.get_child(0).get_global_rect().get_center() * escala
	await lixar(f, bate)
	print("lixou ", f.mv.lixa)
	await foto("4rebolo")
	await aperta.call("Montar")
	await seg(0.5)
	print("acabar ", f.fase == TelaForja.F.ACABAR, " ", f._resultado.get("tipo", f._resultado.get("causa", "")))
	if not _filme: return
	# Só no vídeo: revela, sai, entra e sai de novo pelo voltar do Android.
	f._montar_final()
	await seg(2.0)
	f.sair()
	await seg(1.4)
	p.abrir_forja()
	await seg(1.6)
	await voltar_android()
	await seg(1.2)
	print("vivo ", not is_instance_valid(p._forja))

## Os defeitos à vista: peça que geme, golpe fora do tempo, escória.
func c_forja_ruim() -> void:
	await comecar()
	for m: String in ["minerio_ferro", "garra_dodo"]: Jogo.dar(m, 20, true)
	p.abrir_forja()
	await seg(1.2)
	var f: TelaForja = p._forja
	for i in 2: f._pegar("minerio_ferro")
	await evento("interagir")
	await seg(0.5)
	await tocar(f, func() -> bool: return f.s.estado_calor() > 0.8)
	await evento("interagir")
	await seg(0.4)
	# Bate sempre no mesmo lugar, metade fora do tempo.
	await tocar(f, func() -> bool: return f.s.golpes >= 13, func(g: int) -> Vector2: return Vector2(-2 + g % 2 * 2, 0), Callable(), 2)
	# Emagrece o meio de propósito: quer-se ver o aviso, não esperar por ele.
	for i in range(17, 22): f.s.v[i] *= 0.22
	f._desenhar_peca()
	f._contorno()
	await foto("1geme")
	print("notas ", f.mv.notas, " sustento ", Leitura.sustento(f.s).valor, " ", Leitura.sustento(f.s).motivo, " trinca ", f.s.trinca)
	await tocar(f, func() -> bool: return f.s.golpes >= 40, func(g: int) -> Vector2: return Vector2(-2 + g % 2 * 2, 0), Callable(), 2)
	if f.fase != TelaForja.F.REVELAR: f._concluir()
	await seg(1.0)
	await foto("2fim")
	print("causa ", f._resultado.get("causa", "nenhuma"), " qualidade ", f._resultado.get("parte", {}).get("qualidade", "-"))

func c_paineis() -> void:
	await comecar()
	for m: String in ["minerio_ferro", "madeira_carvalho", "couro_javali", "pena_dodo", "garra_dodo", "chifre_demonio", "carne_dodo", "erva_cura", "pele_dodo"]:
		if Dados.materiais.has(m): Jogo.dar(m, 9, true)
	Jogo.d.ouro = 900
	item("espada", "minerio_ferro", 4)
	Jogo.equipar(item("sandalias", "pena_dodo", 4))
	Jogo.equipar(item("peitoral", "couro_javali", 3))
	item("adaga", "pena_dodo", 3)
	for t: Array in [["pausa", TelaPausa], ["opcoes", TelaOpcoes], ["inventario", TelaInventario], ["pedidos", TelaPedidos], ["bancada", TelaBancada], ["vitrine", TelaVitrine], ["secador", TelaSecador], ["encantar", TelaEncantamento], ["alquimia", TelaAlquimia]]:
		var tela: Control = Jogo.ui.abrir(t[1].new())
		await seg(0.6)
		await foto(t[0])
		if t[0] == "inventario":
			for i in 5:
				await evento("correr")
				await seg(0.4)
				await foto("inventario%d" % (i + 2))
		await fechar()
	for n in get_tree().get_nodes_in_group("npc"):
		Jogo.ui.abrir_dialogo(n, "E então, aprendiz? O ferro não se bate sozinho.")
		await seg(0.4)
		await foto("dialogo")
		await fechar()
		break
	for nid: String in Dados.npcs.moradores:
		if Dados.npcs.moradores[nid].has("vende"):
			Jogo.ui.abrir_loja(nid)
			await seg(0.4)
			await foto("loja")
			await fechar()
			break

func c_luta() -> void:
	await comecar("mercurio", 12.0)
	var g: Dictionary = Jogo.mundo.def.mobs[0]
	await levar(g.centro[0], g.centro[1], 0.0)
	Jogo.d.vida = 60.0
	var n := 0
	for k in 60:
		var a: Node3D = Combate.mais_perto(Jogo.jogador.global_position, Jogo.jogador.camera.frente(), 30.0, 360.0)
		if a == null: await seg(0.2); continue
		var d := a.global_position - Jogo.jogador.global_position
		Jogo.jogador.camera.guinada = atan2(-d.x, -d.z)
		if d.length() > 1.9:
			Input.action_press("mover_frente"); Input.action_press("correr")
			await seg(0.12)
		else:
			Input.action_release("mover_frente"); Input.action_release("correr")
			await acao("atacar" if k % 4 else "atacar_forte", 0.06)
			await seg(0.1)
			n += 1
			if n in [1, 2, 3, 5, 8]: await foto("golpe%d" % n)
			await seg(0.2)
		if Jogo.d.vida < 20: Jogo.d.vida = 60.0
	for a: String in ["mover_frente", "correr"]: Input.action_release(a)
	print("golpes ", n, " materiais ", Jogo.d.materiais, " contadores ", Jogo.d.contadores, " vida ", Jogo.d.vida)
	await foto("depois")
	await acao("mover_direita", 0.05)
	await acao("desviar")
	await seg(0.12)
	await foto("rolar")
	await seg(0.6)
	Input.action_press("aparar")
	await seg(0.25)
	await foto("aparar")
	Input.action_release("aparar")

func c_serpente() -> void:
	await comecar("mercurio", 12.0)
	var b: Dictionary = Jogo.mundo.def.boss
	await levar(b.pos[0], b.pos[1] + 13.0, 0.0)
	await foto("antes")
	for i in 7:
		Jogo.d.vida = 60.0
		await seg(1.2)
		await foto("luta%d" % i)
	for v in 60:
		Jogo.d.vida = 60.0
		for c in get_tree().get_nodes_in_group("alvo"):
			if c is CabecaSerpente: c.levar_golpe({"dano": 14.0, "naturezas": {}, "origem": Jogo.jogador.global_position, "autor": Jogo.jogador, "empurra": 1.0})
		await seg(0.3)
		if Jogo.d.bosses.size() > 0: break
	await seg(1.0)
	print("bosses ", Jogo.d.bosses, " mats ", Jogo.d.materiais, " magias ", Jogo.d.runas)
	await foto("morta")

func c_poderes() -> void:
	await comecar("mercurio", 12.0)
	await levar(0, 30, 0.0)
	Jogo.equipar(item("sandalias", "pena_dodo", 4))
	await seg(0.4)
	Input.action_press("pular"); Input.action_press("mover_frente")
	await seg(0.12)
	Input.action_release("pular")
	await seg(0.1)
	Input.action_press("pular")
	for i in 3:
		await seg(0.5)
		await foto("voar%d" % i)
	print("altura ", Jogo.jogador.global_position.y - Jogo.mundo.altura(Jogo.jogador.global_position.x, Jogo.jogador.global_position.z))
	Input.action_release("pular"); Input.action_release("mover_frente")
	await seg(2.0)
	for t: Array in [["adaga", "pena_dodo"], ["cajado", "cristal"], ["arco", "madeira_prateada"], ["lanca", "minerio_ferro"], ["machado", "minerio_ferro"], ["espada", "minerio_ferro"]]:
		Jogo.equipar(item(t[0], t[1], 4))
		await seg(0.4)
		await foto(t[0] + "_mao")
		await acao("atacar")
		await seg(0.12)
		await foto(t[0] + "_golpe")
		await seg(0.7)
		await acao("habilidade", 0.3)
		await foto(t[0] + "_poder")
		await seg(0.6)
		Jogo.d.mana = 30.0

func c_toque() -> void:
	await comecar()
	Acoes.dispositivo = "toque"
	Acoes.dispositivo_mudou.emit("toque")
	await seg(0.5)
	await foto("jogo")
	Jogo.ui.abrir(TelaInventario.new())
	await seg(0.4)
	await foto("inventario")
	await fechar()
	get_window().size = Vector2i(720, 1280)
	await seg(0.5)
	await foto("em_pe")

func botao(b: JoyButton) -> void:
	for ap: bool in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = b
		e.pressed = ap
		Input.parse_input_event(e)
		await seg(0.15)

## A forja inteira só com o controle, do botão Y ao item pronto.
func c_controle() -> void:
	await comecar()
	Jogo.dar("minerio_ferro", 4, true)
	Jogo.dar("madeira_carvalho", 2, true)
	await levar(-0.6, 0.6, 0.0)
	for q in 40:
		var i: Variant = Jogo.jogador.interagivel
		if is_instance_valid(i) and i.rotulo() == "Forjar": break
		var a: Vector3 = Vector3.ZERO
		for x in get_tree().get_nodes_in_group("interagivel"):
			if x.rotulo() == "Forjar": a = x.global_position
		Jogo.jogador.global_position = Vector3(a.x, Jogo.jogador.global_position.y, a.z + 1.0)
		await seg(0.2)
	await botao(JOY_BUTTON_Y)
	await seg(1.2)
	var f: TelaForja = p._forja
	print("forja aberta ", is_instance_valid(f), " dispositivo ", Acoes.dispositivo)
	print("fase montar ", f.fase == TelaForja.F.MONTAR, " livre ", f.s.livre)
	for i in 2:
		await botao(JOY_BUTTON_A)  # pega o minério
		await botao(JOY_BUTTON_A)  # solta
	print("colocados ", f.s.colocados.size())
	await foto("montar")
	await botao(JOY_BUTTON_Y)
	print("fase fogo ", f.fase == TelaForja.F.FOGO)
	var xis := func(ap: bool) -> void:            # atacar mora no RT
		var ev := InputEventJoypadMotion.new()
		ev.axis = JOY_AXIS_TRIGGER_RIGHT
		ev.axis_value = 1.0 if ap else 0.0
		Input.parse_input_event(ev)
	await tocar(f, func() -> bool: return f.s.estado_calor() > 0.8, Callable(), xis)
	await botao(JOY_BUTTON_Y)
	await seg(0.4)
	# O analógico leva o martelo; X bate leve.
	var x0 := f._cursor.x
	Input.action_press("mover_direita")
	await seg(0.25)
	Input.action_release("mover_direita")
	print("analógico moveu a mira ", f._cursor.x > x0 + 1.0)
	await tocar(f, func() -> bool: return f.s.golpes >= 10, mira_lamina(f), xis)
	# O gatilho manda vários eventos enquanto desce: tem de valer um golpe só.
	var antes := f.s.golpes
	await seg(0.3)
	for v: float in [0.55, 0.7, 0.85, 1.0, 0.9, 0.7, 0.0]:
		var ev := InputEventJoypadMotion.new()
		ev.axis = JOY_AXIS_TRIGGER_RIGHT
		ev.axis_value = v
		Input.parse_input_event(ev)
		await seg(0.05)
	print("gatilho vale um golpe ", f.s.golpes - antes)
	print("golpes ", f.s.golpes, " seguidas ", f._seguidas)
	await foto("martelo")
	await botao(JOY_BUTTON_Y)
	await seg(0.4)
	await botao(JOY_BUTTON_A)      # Água
	await seg(0.4)
	xis.call(true)
	await seg(0.05)
	await no_banho(f)
	xis.call(false)
	await seg(2.4)
	print("fase rebolo ", f.fase == TelaForja.F.REFINO)
	await lixar(f, xis)
	await foto("rebolo")
	await botao(JOY_BUTTON_Y)
	await seg(0.5)
	print("fase acabar ", f.fase == TelaForja.F.ACABAR)
	await foto("acabar")
	for i in 2: await botao(JOY_BUTTON_DPAD_DOWN)
	await botao(JOY_BUTTON_A)      # Revelar
	await seg(0.6)
	print("itens ", Jogo.d.itens.map(func(x: Dictionary) -> String: return x.nome))
	await foto("revelar")
	await botao(JOY_BUTTON_A)      # Vestir agora
	await seg(1.2)
	print("arma ", Jogo.equipado("arma").nome, " | forja fechada ", not is_instance_valid(p._forja))
	await foto("volta")
	await botao(JOY_BUTTON_BACK)
	print("caderno aberto ", Jogo.ui.tem_tela())
	await botao(JOY_BUTTON_B)
	await botao(JOY_BUTTON_START)
	print("pausa aberta ", Jogo.ui.tem_tela(), " jogo parado ", get_tree().paused)
	await botao(JOY_BUTTON_B)
	print("voltou ", not Jogo.ui.tem_tela())
	var ouro := 77
	Jogo.d.ouro = ouro
	var onde: Vector3 = Jogo.jogador.global_position
	Jogo.salvar()
	p.voltar_menu()
	await seg(0.8)
	p.continuar(SLOT)
	await seg(1.4)
	print("continuou: ouro ", Jogo.d.ouro == ouro, " lugar ", Jogo.jogador.global_position.distance_to(onde) < 1.0, " arma ", Jogo.equipado("arma").nome)

func apertar_pad(b: JoyButton, ap: bool) -> void:
	var e := InputEventJoypadButton.new()
	e.button_index = b
	e.pressed = ap
	Input.parse_input_event(e)

func dedo(i: int, pos: Vector2, ap: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = i
	e.position = pos
	e.pressed = ap
	Input.parse_input_event(e)

func arrasto(i: int, pos: Vector2, rel: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = i
	e.position = pos
	e.relative = rel
	Input.parse_input_event(e)

## Dois dedos ao mesmo tempo: andar e bater, depois girar a câmera.
func c_dedos() -> void:
	await comecar()
	await levar(20, 20, 0.0)
	dedo(0, Vector2(150, 560), true)
	await seg(0.3)
	var ini: Vector3 = Jogo.jogador.global_position
	arrasto(0, Vector2(150, 430), Vector2(0, -130))
	await seg(1.0)
	print("andou ", Jogo.jogador.global_position.distance_to(ini), " correndo ", Input.is_action_pressed("correr"))
	var b: Array = Jogo.ui.toque._botoes[0]
	dedo(1, b[1], true)
	await seg(0.15)
	print("golpe ", Jogo.jogador.estado)
	await foto("andar_bater")
	dedo(1, b[1], false)
	dedo(0, Vector2(150, 430), false)
	var g: float = Jogo.jogador.camera.guinada
	dedo(2, Vector2(800, 200), true)
	arrasto(2, Vector2(900, 200), Vector2(100, 0))
	await seg(0.2)
	print("camera girou ", absf(Jogo.jogador.camera.guinada - g) > 0.2)
	dedo(2, Vector2(900, 200), false)

## A roda: aberta com o dedo, escolhendo machado, picareta e frasco; o tempo tem de voltar ao normal.
func c_roda() -> void:
	await comecar()
	Acoes.trocar("toque")
	for q: Array in [["espada", "minerio_ferro", 4], ["machado", "minerio_ferro", 2], ["picareta", "minerio_ferro", 3], ["arco", "madeira_carvalho", 2]]: item(q[0], q[1], q[2])
	Jogo.dar_consumivel("cura", 1, 3)
	Jogo.dar_consumivel("bumerangue", 1)
	Jogo.dar_consumivel("glandula", 1, 2)
	Jogo.d.vida = 34.0
	Jogo.d.hora = 17.4
	await levar(20, 16, 0.6)
	await foto("antes")
	var b: Array = Jogo.ui.toque._botoes.filter(func(x: Array) -> bool: return x[0] == "itens")[0]
	for q: Array in [["machado", 1], ["picareta", 2], ["frasco", 4], ["bumerangue", 5]]:
		dedo(0, b[1], true)
		await seg(0.45)
		print("aberta ", Jogo.ui.roda.aberta, " tempo ", Engine.time_scale)
		var v := Vector2.from_angle((int(q[1]) - 0.5) * TAU / 8 - PI / 2) * 90.0
		arrasto(0, b[1] + v, v)
		await seg(0.3)
		await foto(q[0])
		dedo(0, b[1] + v, false)
		await seg(0.25)
		if q[1] == 5: await foto("voando")
		await seg(0.5)
		print(q[0], ": mao ", Jogo.equipado("arma").tipo, " vida ", Jogo.d.vida, " tempo ", Engine.time_scale)
	await foto("depois")
	# Agora no controle: segurar a seta esquerda e o analógico direito.
	Acoes.trocar("controle")
	await seg(0.3)
	await foto("controle")
	Input.action_press("trocar_arma")
	await seg(0.4)
	Input.action_press("camera_cima")
	await seg(0.3)
	await foto("controle_roda")
	Input.action_release("camera_cima")
	Input.action_release("trocar_arma")
	await seg(0.5)
	print("espada: mao ", Jogo.equipado("arma").tipo, " tempo ", Engine.time_scale)

## Mirar, cortar e minerar até o fim, com foto de cada fase.
func c_recurso() -> void:
	await comecar()
	Acoes.trocar("toque")
	for q: String in ["espada", "machado", "picareta"]: item(q, "minerio_ferro", 3)
	for q: Array in [["carvalho", "arvore"], ["veio_ferro", "minerio"]]:
		var melhor: NoColeta = null
		for n: NoColeta in get_tree().get_nodes_in_group("coleta"):
			if n.def.nome == Dados.coleta[q[0]].nome and (melhor == null or n.global_position.length() < melhor.global_position.length()): melhor = n
		var o := melhor.global_position
		var d := Vector2(-o.x, -o.z).normalized().rotated(0.5)
		var longe := melhor.raio + 1.0
		await levar(o.x + d.x * longe, o.z + d.y * longe, atan2(d.x, d.y))
		Jogo.jogador.camera.guinada += 0.55
		await seg(0.5)
		await foto(q[1] + "_mira")
		print(q[0], " mira ", Jogo.jogador.recurso == melhor, " placa ", Jogo.ui.hud.placa_em)
		var antes: Dictionary = Jogo.d.materiais.duplicate()
		var golpes := 0
		while melhor.vivo() and golpes < 25:
			golpes += 1
			await acao("interagir" if golpes % 2 else "atacar", 0.05)
			await seg(0.28)
			if golpes in [1, 3]: await foto("%s_golpe%d" % [q[1], golpes])
			await seg(0.35)
		print(q[0], " golpes ", golpes)
		await foto(q[1] + "_cai0")
		if q[1] == "arvore":
			await seg(0.45); await foto("arvore_cai1")
			await seg(0.45); await foto("arvore_cai2")
		await seg(0.6)
		await foto(q[1] + "_queda")
		for i in 6:
			Input.action_press("mover_frente"); await seg(0.3)
		Input.action_release("mover_frente")
		await seg(1.5)
		await foto(q[1] + "_fim")
		print("ganhou ", Jogo.d.materiais, " antes ", antes)

## Segurar o ataque, soltar, e o rastro de cada matéria.
func c_forte() -> void:
	await comecar()
	Acoes.trocar("toque")
	var g: Dictionary = Jogo.mundo.def.mobs.filter(func(m: Dictionary) -> bool: return m.id == "slime")[0]
	await levar(24, 14, PI)
	Jogo.equipar(item("espada", "minerio_ferro", 4))
	for q: Array in [["ferro", {}], ["veneno", {"nat": "veneno", "forca": 0.7, "golpes": 40}], ["slime", {"nat": "", "forca": 0.0, "golpes": 40, "slime": true}], ["fogo", {"nat": "fogo", "forca": 0.7, "golpes": 40}]]:
		Jogo.jogador.untado = q[1]
		Jogo.jogador.folego = 100.0
		Input.action_press("atacar")
		await seg(0.05)
		while Jogo.jogador.estado == "golpe" and not Jogo.jogador.estado == "carregar": await seg(0.02)
		await seg(0.45)
		if q[0] == "ferro": await foto("carga_meia")
		await seg(0.5)
		if q[0] == "ferro": await foto("carga_cheia")
		print("carga ", Jogo.jogador.estado, " ", Jogo.jogador.carga_visivel())
		Input.action_release("atacar")
		for i in 60:
			if Jogo.jogador.estado == "golpe": break
			await seg(0.01)
		if Jogo.jogador.estado != "golpe": continue
		while Jogo.jogador._t * Jogo.jogador._vel_ataque() < float(Jogo.jogador._golpe.ativo[0]) + 0.07: await seg(0.01)
		await foto("rastro_" + q[0])
		await seg(1.0)
	Jogo.jogador.untado = {}
	Jogo.jogador.folego = 100.0
	Input.action_press("atacar"); await seg(0.03); Input.action_release("atacar")
	while Jogo.jogador._t * Jogo.jogador._vel_ataque() < float(Jogo.jogador._golpe.ativo[1]) - 0.03: await seg(0.01)
	await foto("leve")
	await seg(0.8)
	var a: Node3D = Combate.mais_perto(Jogo.jogador.global_position, Vector3.FORWARD, 40.0, 360.0)
	a.global_position = Jogo.mundo.no_chao(Vector2(26, 20))
	print("perto: ", a.id, " vida ", a.vida)
	a.vida = 200.0
	a.set_physics_process(false)
	for forte: bool in [false, true]:
		var o := a.global_position + Vector3(0, 0, -1.6)
		Jogo.jogador.global_position = Jogo.mundo.no_chao(Vector2(o.x, o.z), 0.1)
		Jogo.jogador.rotation.y = PI
		Jogo.jogador.camera.guinada = PI - 0.5
		Jogo.jogador.folego = 100.0
		var v: float = a.vida
		# Segurar solta o golpe leve e emenda na carga: mede só o que vem depois de soltar.
		Input.action_press("atacar"); await seg(1.5 if forte else 0.03)
		if forte: v = a.vida
		Input.action_release("atacar")
		var k := 0
		while a.vida == v and k < 90: k += 1; await seg(0.01)
		await seg(0.04)
		await foto("acerto_forte" if forte else "acerto_leve")
		print("dano ", "forte " if forte else "leve ", v - a.vida, " tempo ", Engine.time_scale)
		await seg(0.9)
	print("tempo no fim ", Engine.time_scale)
	for m: Mob in get_tree().get_nodes_in_group("alvo").filter(func(x: Node) -> bool: return x is Mob):
		if m.id in ["slime", "javali"] and not has_meta(m.id):
			set_meta(m.id, true)
			var q := m.global_position + Vector3(1.9, 0, 1.6)
			Jogo.jogador.congelado = true
			await levar(q.x, q.z, 0.86)
			m.look_at(Jogo.jogador.global_position)
			await foto(m.id)
			Jogo.jogador.congelado = false

func c_loja() -> void:
	await comecar()
	for i in 3:
		var it := item(["espada", "adaga", "machado"][i], "minerio_ferro", 3)
		Jogo.d.vitrine.append({"item": it.uid, "preco": [40, 25, 900][i]})
	Jogo.d.loja_aberta = true
	Jogo.vitrine_mudou.emit()
	await levar(6, 6, -0.6)
	for i in 8:
		await seg(4.0)
		await foto("t%d" % i)
	print("ouro ", Jogo.d.ouro, " vitrine ", Jogo.d.vitrine.size(), " clientes ", get_tree().get_nodes_in_group("cliente").size())

## Gira a câmera em volta do jogador em cantos apertados: nunca pode atravessar nada, e parada
## tem de mostrar o corpo inteiro.
func c_camera() -> void: await _girar("forja", [Vector2(0, 0.6), Vector2(-3.6, -0.4), Vector2(2.2, -1.8), Vector2(0.2, -2.9), Vector2(-6, 0.5)], 1)
const ENCOSTADO := [Vector2(1.6, 2.9), Vector2(0.4, 3.4), Vector2(4.1, 0), Vector2(3.6, 0.6)]
func c_camera_casas() -> void: await _girar("casa", ENCOSTADO, 1, 0)
func c_camera_casas1() -> void: await _girar("casa", ENCOSTADO, 1, 1)
func c_camera_casas2() -> void: await _girar("casa", ENCOSTADO, 1, 2)
func c_camera_prata() -> void: await _girar("casa_prata", ENCOSTADO, 1, 0, "mercurio")

func _girar(tipo: String, pontos: Array, quantas: int, pular := 0, mundo := "gaia") -> void:
	await comecar(mundo)
	Jogo.jogador.set_physics_process(false)
	var cj: CameraJogador = Jogo.jogador.camera
	var total := 0; var ruins := 0; var salto := 0.0; var paradas := 0; var cortadas := 0; var n := 0
	for e: Dictionary in Jogo.mundo.def.estruturas:
		if e.tipo != tipo or quantas == 0: continue
		if pular > 0:
			pular -= 1
			continue
		quantas -= 1
		var validos := 0 if tipo != "forja" else -9
		for q: Vector2 in pontos:
			var pt := Vector2(e.pos[0], e.pos[1]) + q.rotated(-deg_to_rad(float(e.get("rot", 0))))
			await levar(pt.x, pt.y)
			await seg(0.1)
			# Só vale onde o jogador cabe de verdade.
			var corpo := PhysicsShapeQueryParameters3D.new()
			var cap := CapsuleShape3D.new()
			cap.radius = 0.32; cap.height = 1.5
			corpo.shape = cap
			corpo.transform.origin = Jogo.jogador.global_position + Vector3.UP * 1.1
			corpo.collision_mask = 1
			corpo.exclude = [Jogo.jogador.get_rid()]
			if not Jogo.jogador.get_world_3d().direct_space_state.intersect_shape(corpo, 1).is_empty():
				print("  ocupado ", q)
				continue
			if validos == 2: break
			validos += 1
			for inc: float in [-0.7, -0.25, 0.3]:
				cj.inclina = inc
				var ant := cj._dist
				for i in 40:
					cj.guinada = TAU * i / 40.0
					await seg(0.6 if i % 5 == 0 else 0.05)
					var cab := Jogo.jogador.global_position + Vector3.UP * 1.5
					var olho := cj.cam.global_position
					var r := PhysicsRayQueryParameters3D.create(cab, olho, 1 | 8, [Jogo.jogador.get_rid()])
					var ch: float = olho.y - Jogo.mundo.altura(olho.x, olho.z)
					total += 1
					if not cj.get_world_3d().direct_space_state.intersect_ray(r).is_empty() or ch < 0.1:
						ruins += 1
						if ruins < 6: print("  RUIM ", q, " inc ", inc, " giro ", i, " chão ", ch, " dist ", cj._dist)
					if i % 5 == 0:
						paradas += 1
						if cj._dist < 2.1:
							cortadas += 1
							print("  curta ", q, " inc ", inc, " giro ", i, " dist ", snappedf(cj._dist, 0.01), " fuga ", cj._fuga)
						if inc == -0.25 and i in [5, 25]: await foto("%02d_%d" % [n, i])
					else: salto = maxf(salto, cj._dist - ant)
					ant = cj._dist
			n += 1
	print("camera %s: %d posições, %d atravessando, maior recuo em 0,05 s %.2f m; parada: %d de %d cortam o corpo" % [tipo, total, ruins, salto, cortadas, paradas])

## Retrato de cada construção, sempre do mesmo ângulo: serve para comparar antes e depois.
func c_casas() -> void:
	await comecar("gaia", 10.0)
	await _retratar(["forja", "casa", "banca", "poco", "mural"], [["vila", Vector3(28, 7, -8), Vector3(43, 1.5, -24)], ["forja_dentro", Vector3(1.6, 2.2, 3.4), Vector3(-1.6, 1.0, -2.6)], ["forja_lado", Vector3(-9, 3.4, 6), Vector3(0, 1.4, -1)]])

func c_casas_mercurio() -> void:
	await comecar("mercurio", 10.0)
	await _retratar(["casa_prata", "banca", "torre_prata"], [["rua", Vector3(1.5, 3.2, -8), Vector3(0, 2.6, -34)], ["feira", Vector3(1.5, 2.4, -20), Vector3(-9, 1.6, -29)]])

func _retratar(tipos: Array, vistas: Array) -> void:
	Jogo.jogador.set_physics_process(false)
	Jogo.ui.visible = false
	await levar(0, 14)
	Jogo.jogador.visible = false
	var c := Camera3D.new()
	add_child(c)
	c.fov = 50
	c.far = 260
	c.make_current()
	for v: Array in vistas:
		if so.size() > 0 and not v[0] in so: continue
		var base := Vector3(0, Jogo.mundo.altura(v[2].x, v[2].z), 0)
		c.look_at_from_position(v[1] + base, v[2] + base)
		await seg(0.4)
		await foto(v[0])
	var n := 0
	for e: Dictionary in Jogo.mundo.def.estruturas:
		if not e.tipo in tipos: continue
		var o: Vector3 = Jogo.mundo.no_chao(Vector2(e.pos[0], e.pos[1]))
		var tam: float = {"forja": 13.0, "banca": 5.5, "poco": 5.5, "mural": 5.0, "torre_prata": 24.0}.get(e.tipo, 11.5)
		var d := Vector3(0.55, 0.0, 1.0).normalized().rotated(Vector3.UP, deg_to_rad(float(e.get("rot", 0)))) * tam
		c.look_at_from_position(o + d + Vector3.UP * tam * 0.28, o + Vector3.UP * tam * 0.17)
		await seg(0.3)
		await foto("%02d_%s" % [n, e.tipo])
		n += 1

## Todos os moradores e tipos de freguês em fila, de frente, e o rosto de cada um.
func c_gente() -> void:
	await comecar("gaia", 10.0)
	Jogo.jogador.set_physics_process(false)
	Jogo.ui.visible = false
	await levar(0, 7)
	Jogo.jogador.visible = false
	var o: Vector3 = Jogo.mundo.no_chao(Vector2(0, 7))
	var c := Camera3D.new()
	add_child(c)
	c.make_current()
	c.fov = 30
	var lista: Array = []
	for id: String in Dados.npcs.moradores: lista.append([id, Dados.npcs.moradores[id].visual])
	for t: Dictionary in Dados.pedidos.clientes: lista.append([t.nome, Cliente.visual_de(t, 11 + lista.size() * 37)])
	if quer("grupo"):
		# O player no meio, para comparar.
		var j := ModeloHumano.new(); add_child(j); j.montar(Jogo.d.aparencia); j.position = o; j.rotation.y = PI
		for q in 40: j.animar("parado", 0.0, 1 / 60.0)
		var ks: Array = [["dona_cora", -2.4], ["baltar", -1.6], ["marta", -0.85], ["dora", 0.9], ["petra", 1.7], ["tico", 2.4]]
		for k: Array in ks:
			var b := _boneco(Dados.npcs.moradores[k[0]].visual, o + Vector3(k[1], 0, 0), PI); b.name = str(k[0])
		await seg(0.2)
		c.look_at_from_position(o + Vector3(0, 1.25, 6.4), o + Vector3(0, 0.95, 0)); await seg(0.1); await foto("grupo")
		c.look_at_from_position(o + Vector3(-0.8, 1.55, 3.0), o + Vector3(-0.8, 1.3, 0)); await seg(0.1); await foto("grupo_e")
		c.look_at_from_position(o + Vector3(1.3, 1.55, 3.0), o + Vector3(1.3, 1.25, 0)); await seg(0.1); await foto("grupo_d")
		c.look_at_from_position(o + Vector3(0, 1.25, -6.4), o + Vector3(0, 0.95, 0)); await seg(0.1); await foto("grupo_costas")
		for k: Array in ks:
			c.look_at_from_position(o + Vector3(float(k[1]) + 0.35, 1.55, 1.55), o + Vector3(k[1], 1.25 if k[0] != "tico" else 0.9, 0)); await seg(0.05); await foto("perto_" + str(k[0]))
		for b: Node in find_children("*", "", false, false): if b is ModeloHumano: b.queue_free()
	var i := 0
	while i < lista.size() and quer("filas"):
		var bs: Array = []
		for k in mini(5, lista.size() - i):
			var b := ModeloHumano.new()
			add_child(b)
			b.montar(lista[i + k][1])
			Npc.preparar(b, lista[i + k][1])
			b.position = o + Vector3((k - 2) * 1.25, 0, 0)
			b.rotation.y = PI
			b.animador.tempo = 2.0 + k
			for q in 40: b.animar("parado", 0.0, 1 / 60.0)
			bs.append(b)
		c.look_at_from_position(o + Vector3(0, 1.25, 7.4), o + Vector3(0, 0.98, 0))
		await seg(0.2)
		await foto("fila%d" % (i / 5))
		c.look_at_from_position(o + Vector3(0, 1.62, 3.4), o + Vector3(0, 1.45, 0))
		await seg(0.1)
		await foto("rosto%d" % (i / 5))
		for b: Node in bs: b.queue_free()
		i += 5

func c_desempenho() -> void:
	for m: String in ["gaia", "mercurio"]:
		await comecar(m, 11.0)
		for i in 4:
			Jogo.jogador.camera.guinada = i * PI / 2
			await seg(0.5)
			medir("%s dir %d" % [m, i])
	Jogo.principal.trocar_mundo("gaia")
	await seg(1.6)
	Jogo.principal.abrir_forja()
	await seg(1.0)
	medir("tela da forja")
	Jogo.dar("minerio_ferro", 2, true)
	var f: TelaForja = Jogo.principal._forja
	f._mao = Jogo.d.materiais.duplicate()
	for i in 2: f._pegar("minerio_ferro")
	f._soltar_material()
	f._ao_fogo()
	await seg(0.8)
	medir("forja, fole")
	f._ir(TelaForja.F.BIGORNA)
	await seg(0.8)
	f._bater(0.95)
	await seg(0.05)
	medir("forja, martelo")
	f._ir(TelaForja.F.TEMPERA)
	await seg(0.5)
	f._vapor(26, 2.2)
	await seg(0.1)
	medir("forja, têmpera")

## O pior lugar para o celular: no meio da vila, olhando para os quatro lados.
func c_vila_gaia() -> void: await _vila("gaia", 40, -17)
func c_vila_mercurio() -> void: await _vila("mercurio", 0, -29)
func c_vila_venus() -> void: await _vila("venus", 0, -8)
func c_vila_venus2() -> void: await _vila("venus", 34, -8)

func _vila(m: String, x: float, z: float) -> void:
	await comecar(m, 11.0)
	await levar(x, z)
	for i in 4:
		Jogo.jogador.camera.guinada = i * PI / 2
		await seg(0.5)
		await foto("dir%d" % i)
		medir("vila %s dir %d" % [m, i])

## As opções de qualidade mudam mesmo o que é desenhado? E os limites (luzes, partículas, fregueses) seguram?
func c_opcoes() -> void:
	var guarda: Dictionary = Jogo.opcoes.duplicate()
	await comecar("mercurio", 22.0)
	await levar(0, -29)
	var a: Ambiente = Jogo.mundo.ambiente
	for q in 3:
		Jogo.opcoes.qualidade = q
		Jogo.aplicar_opcoes()
		await seg(3.0)
		await foto("q%d" % q)
		medir("qualidade %d (escala %.1f, sombra %s, luzes %d de %d)" % [q, get_viewport().scaling_3d_scale, a.sol.shadow_enabled, a.lampadas_acesas(), Ambiente.LUZES[q]])
		if a.lampadas_acesas() > Ambiente.LUZES[q]: print("ERROR: luzes acima do limite")
	var antes := Jogo.mundo.get_child_count()
	for i in 200:
		Efeitos.estouro(Vector3(i % 9, 1, 0), Color.ORANGE)
		if i % 10 == 0: await seg(0.05)
	var novos := Jogo.mundo.get_child_count() - antes
	print("200 estouros criaram %d nós" % novos)
	if novos > Efeitos.MAX_ESTOUROS + 6: print("ERROR: partículas sem pool")
	Jogo.opcoes = guarda
	Jogo.aplicar_opcoes()

## Vale a pena a engine descartar o que está atrás das casas? Mede com e sem oclusores.
func c_oclusao() -> void:
	for m: Array in [["gaia", 40, -17], ["mercurio", 0, -29]]:
		await comecar(m[0], 11.0)
		await levar(m[1], m[2])
		for e: Node3D in Jogo.mundo.get_children().filter(func(x: Node) -> bool: return x is Node3D):
			for mi in e.get_children():
				if not (mi is MeshInstance3D and mi.mesh is ArrayMesh): continue
				var cx: AABB = mi.mesh.get_aabb()
				if cx.size.x < 4.0 or cx.size.z < 4.0 or cx.size.y < 3.0 or cx.size.x > 14.0: continue
				var oc := OccluderInstance3D.new(); var b := BoxOccluder3D.new()
				b.size = Vector3(cx.size.x - 1.6, cx.size.y * 0.55, cx.size.z - 1.6)
				oc.occluder = b
				oc.position = Vector3(cx.get_center().x, b.size.y * 0.5, cx.get_center().z)
				e.add_child(oc)
				break
		for i in 4:
			Jogo.jogador.camera.guinada = i * PI / 2
			for liga: bool in [false, true]:
				get_viewport().use_occlusion_culling = liga
				await seg(0.3)
				RenderingServer.render_loop_enabled = true
				for q in 4: await RenderingServer.frame_post_draw
				RenderingServer.render_loop_enabled = false
				medir("%s dir %d oclusão %s" % [m[0], i, liga])

## Quem pesa mais no mundo aberto: triângulos por construção, árvore, bicho e pessoa.
func c_peso() -> void:
	for m: String in ["gaia", "mercurio"]:
		await comecar(m, 11.0)
		var l: Array = []
		for n: Node in Jogo.mundo.get_children().filter(func(x: Node) -> bool: return x is Node3D):
			var t := 0
			var q := 0
			var todos := n.find_children("*", "GeometryInstance3D", true, false)
			if n is GeometryInstance3D: todos.append(n)
			for g: GeometryInstance3D in todos:
				var malha: Mesh = g.mesh if g is MeshInstance3D else g.multimesh.mesh if g is MultiMeshInstance3D and g.multimesh else null
				if malha == null: continue
				q += 1
				t += malha.get_faces().size() / 3 * (g.multimesh.instance_count if g is MultiMeshInstance3D else 1)
			l.append([t, q, n.name, n.position.snappedf(1), n.get_class(), str(n.def.get("nome", "")) if "def" in n else ""])
		l.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
		var soma := {}
		for a: Array in l:
			var k: String = a[5] if a[5] != "" else a[4]
			soma[k] = soma.get(k, 0) + a[1]
		print(m, " malhas por tipo: ", soma)
		for i in 26: print("%s %s" % [m, l[i]])

## Etapa 3: câmeras fixas para comparar luz, chão e natureza antes e depois.
func c_cena_gaia() -> void:
	await comecar("gaia", 10.0)
	await _vistas([["vila", Vector3(28, 7, -8), Vector3(43, 1.5, -24)], ["chao_vila", Vector3(37.5, 2.6, -15.2), Vector3(42, 0.2, -24)], ["caminho", Vector3(12, 2.4, 2.4), Vector3(26, 0.4, -9)],
		["forja_dentro", Vector3(1.6, 2.2, 3.4), Vector3(-1.6, 1.0, -2.6)], ["forja_fora", Vector3(7, 4.5, 14), Vector3(0, 1.2, 0)], ["serra", Vector3(-6, 3.0, 20), Vector3(-40, 6, 60)]])
	await _natureza({"arvore": "carvalho", "pedra": "pedregulho", "minerio": "veio_ferro", "cristal": "quartzo"})

func c_cena_mercurio() -> void:
	await comecar("mercurio", 10.0)
	await _vistas([["rua", Vector3(1.5, 3.2, -8), Vector3(0, 2.6, -34)], ["chao_rua", Vector3(2.8, 2.4, -20), Vector3(-1, 0.0, -30)], ["feira", Vector3(1.5, 2.4, -20), Vector3(-9, 1.6, -29)],
		["fonte", Vector3(5.5, 3.6, -27.5), Vector3(0, 1.9, -36)], ["hermes", Vector3(3.6, 3.4, -29.6), Vector3(0, 3.6, -36)], ["hermes_lado", Vector3(-6.5, 4.6, -33.5), Vector3(0, 3.2, -36)], ["poca", Vector3(-20, 3.6, 15), Vector3(-31, 0, 23)], ["serra", Vector3(0, 3.2, 58), Vector3(-60, 8, 20)]])
	await _natureza({"arvore": "arvore_prateada", "pedra": "rocha_laranja", "minerio": "veio_mercurio"})

## Tudo que já apareceu preto no celular, sempre dos mesmos ângulos.
func c_claro_dia() -> void: await _claro("dia", 10.0)
func c_claro_noite() -> void: await _claro("noite", 22.0)

func _claro(h: String, hora: float) -> void:
	await comecar("gaia", hora)
	await _vistas([["bigorna_" + h, Vector3(0.6, 1.9, 1.2), Vector3(-0.8, 0.7, -1.0)], ["bancada_" + h, Vector3(2.4, 2.0, 0.2), Vector3(3.0, 1.3, -3.2)], ["cama_" + h, Vector3(1.6, 2.0, 0.6), Vector3(3.6, 0.4, 2.0)], ["barril_" + h, Vector3(1.8, 1.7, 0.6), Vector3(1.0, 0.6, -1.5)]])
	var n: Node3D = null
	for x in Jogo.mundo.find_children("*", "Npc", true, false):
		if n == null or x.global_position.length() < n.global_position.length(): n = x
	if n:
		var o := n.global_position - n.global_basis.z * 2.6 + n.global_basis.x * 0.9
		await levar(o.x, o.z)
		var c := Camera3D.new()
		add_child(c)
		c.fov = 45
		c.make_current()
		c.look_at_from_position(n.global_position - n.global_basis.z * 2.6 + n.global_basis.x * 0.9 + Vector3.UP * 1.6, n.global_position + Vector3.UP * 1.1)
		await seg(0.3)
		await foto("npc_" + h)
		c.queue_free()
	Jogo.jogador.set_physics_process(true)
	Jogo.jogador.visible = true
	Jogo.ui.visible = true
	await levar(20, 20, 2.0)
	Jogo.d.vida = 37.0
	Input.action_press("ver_vida")
	await seg(1.2)
	await foto("relogio_" + h)
	Input.action_release("ver_vida")
	await seg(0.9)
	await foto("jogo_" + h)
	var de_perto := Camera3D.new()
	add_child(de_perto)
	de_perto.fov = 40
	de_perto.make_current()
	var jg := Jogo.jogador
	de_perto.look_at_from_position(jg.global_position + jg.global_basis.z * 1.9 + jg.global_basis.x * 0.4 + Vector3.UP * 1.3, jg.global_position + Vector3.UP * 0.95)
	Jogo.d.vida = 60.0
	await seg(0.2)
	await foto("cinto_" + h)
	Jogo.d.vida = 12.0
	Jogo.jogador.relogio_cinto.apanhou()
	await seg(0.1)
	await foto("cinto_dano_" + h)

func c_cena_noite() -> void:
	await comecar("gaia", 20.5)
	await _vistas([["vila", Vector3(28, 7, -8), Vector3(43, 1.5, -24)], ["forja", Vector3(7, 4.5, 14), Vector3(0, 1.2, 0)]])
	await comecar("mercurio", 20.5)
	await _vistas([["rua", Vector3(1.5, 3.2, -8), Vector3(0, 2.6, -34)], ["feira", Vector3(1.5, 2.4, -20), Vector3(-9, 1.6, -29)]])

func _vistas(vistas: Array) -> void:
	Jogo.jogador.set_physics_process(false)
	Jogo.ui.visible = false
	Jogo.jogador.visible = false
	var c := Camera3D.new()
	add_child(c)
	c.fov = 55
	c.far = 260
	for v: Array in vistas:
		if so.size() > 0 and not v[0] in so: continue
		await levar(v[1].x, v[1].z)
		c.make_current()
		var base := Vector3(0, Jogo.mundo.altura(v[2].x, v[2].z), 0)
		c.look_at_from_position(v[1] + base, v[2] + base)
		await seg(1.2)
		await foto(v[0])
	c.queue_free()

func _natureza(quais: Dictionary) -> void:
	var c := Camera3D.new()
	add_child(c)
	c.fov = 45
	for nome: String in quais:
		if so.size() > 0 and not nome in so: continue
		var melhor: Node3D = null
		for n: Node3D in get_tree().get_nodes_in_group("coleta"):
			if n.id == quais[nome] and (melhor == null or n.position.length() < melhor.position.length()): melhor = n
		var d := Vector3(0.5, 0.42, 1).normalized() * (9.0 if nome == "arvore" else 4.6)
		await levar(melhor.position.x + d.x, melhor.position.z + d.z)
		c.make_current()
		c.look_at_from_position(melhor.position + d, melhor.position + Vector3.UP * (2.2 if nome == "arvore" else 0.6))
		await seg(0.6)
		await foto(nome)
	c.queue_free()

func medir(nome: String) -> void:
	var v := func(q: int) -> float: return Performance.get_monitor(q)
	print("%s: chamadas %d  triângulos %d  textura %.1f MB  vídeo %.1f MB  nós %d" % [nome, v.call(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), v.call(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), v.call(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0, v.call(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, v.call(Performance.OBJECT_NODE_COUNT)])

## As formas que saem da bigorna, lado a lado, e a mesma espada na mão.
func c_laminas() -> void:
	await comecar()
	var faz := func(tipo: String, mat: String, comp: float, larg: float, curva: float, q: int, defs := [], nat := {}, partes := true) -> Dictionary:
		var w := []; var c := []
		for i in SessaoForja.N:
			var u := float(i - 5) / 29.0
			var dentro := u >= 0.0 and u <= 1.0
			w.append(larg * (1.0 + (0.22 * sin(PI * minf(u * 1.1, 1.0)) if larg > 3.0 else 0.0)) if dentro else 0.0)
			c.append((sin(PI * u * 0.5 + PI * 0.5) * -curva * comp * 2.4 + (sin(u * 16.0) * 1.0 if "torta" in defs else 0.0)) if dentro else 0.0)
		var m := Leitura.afiar(w, c, "torta" in defs)
		var pr: Dictionary = FabricaItem.parte_crua(tipo, "lamina", mat).props.duplicate(true)
		pr.natureza.merge(nat, true)
		pr.espessura = 0.9
		var pt := FabricaItem.nova_parte(tipo, "lamina", q, pr, defs, {"w": m[0], "c": m[1], "comp": comp * 40.0 / 30.0})
		var f := Leitura.feitio(tipo, m[0], m[1], pt.molde.comp)
		if f != "": pt.feitio = f
		var ps := {"lamina": pt}
		if partes: ps.merge({"guarda": FabricaItem.parte_crua(tipo, "guarda", "minerio_ferro"), "cabo": FabricaItem.parte_crua(tipo, "cabo", "couro_javali")})
		return FabricaItem.novo_item(tipo, ps)
	var l := [faz.call("adaga", "garra_dodo", 25.0, 2.2, 0.0, 3), faz.call("espada_curta", "minerio_ferro", 48.0, 2.7, 0.0, 3), faz.call("espada", "minerio_ferro", 74.0, 2.4, 0.09, 4),
		faz.call("espada_curta", "minerio_ferro", 50.0, 3.6, 0.13, 3), faz.call("espada", "minerio_ferro", 62.0, 6.5, 0.0, 4), faz.call("espadao", "minerio_ferro", 96.0, 4.2, 0.0, 3),
		faz.call("espada", "minerio_ferro", 74.0, 2.8, 0.0, 1, ["torta", "trincada"], {}, false), faz.call("espada", "minerio_ferro", 74.0, 2.8, 0.0, 4, [], {"fogo": 0.7}), faz.call("espada", "minerio_mercurio", 74.0, 2.4, 0.09, 5, [], {"veneno": 0.6})]
	var camada := CanvasLayer.new()
	camada.layer = 50
	add_child(camada)
	var fundo := ColorRect.new()
	fundo.color = Color("#d8c393")
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	camada.add_child(fundo)
	var g := GridContainer.new()
	g.columns = 3
	camada.add_child(g)
	for it: Dictionary in l:
		var v := VBoxContainer.new()
		g.add_child(v)
		var f := FotoItem.new()
		f.item = it
		f.tamanho = Vector2i(420, 190)
		v.add_child(f)
		f.set_process(false)
		f._no.rotation.x = 0.5
		v.add_child(Tema.rotulo(it.nome, 21))
	await seg(0.3)
	await foto("todas")
	camada.queue_free()
	for q: Array in [[2, "katana"], [7, "fogo"]]:
		Jogo.d.itens.append(l[q[0]])
		Jogo.equipar(l[q[0]])
		Jogo.jogador.camera.guinada = Jogo.jogador.rotation.y + 2.6
		await seg(0.8)
		await foto("mao_" + q[1])

## O ferreiro dentro do jogo: quatro lados, martelo na cintura, relógio atrás, corrida, cambalhota, pulo e golpe.
func c_ferreiro() -> void:
	await comecar()
	Jogo.ui.visible = false
	var j: Jogador = Jogo.jogador
	await levar(34, 24, PI)
	Jogo.equipar(item("espada", "minerio_ferro", 4))
	j.camera.distancia_foto = 2.7
	for q: Array in [["costas", 0.0], ["frente", PI], ["lado", PI / 2], ["lado_d", -PI / 2]]:
		j.camera.guinada = j.rotation.y + float(q[1])
		await seg(0.5)
		await foto("a_" + q[0])
	for v: Array in [["cheia", 1.0], ["baixa", 0.12]]:
		Jogo.d.vida = Evolucao.vida_max() * float(v[1])
		j.camera.guinada = j.rotation.y + 0.25
		await seg(0.4)
		await foto("b_vida_" + v[0])
	j.relogio_cinto.apanhou()
	await seg(0.06)
	await foto("b_vida_clarao")
	Jogo.d.vida = Evolucao.vida_max()
	j.camera.distancia_foto = 3.4
	j.camera.guinada = j.rotation.y
	Input.action_press("mover_frente", 1.0)
	Input.action_press("correr") if InputMap.has_action("correr") else null
	await seg(0.9)
	for i in 2:
		await foto("c_corre%d" % i)
		await seg(0.13)
	j.camera.guinada = j.rotation.y + PI / 2
	await acao("desviar", 0.05)
	for i in 4:
		await seg(0.07)
		await foto("d_rola%d" % i)
	Input.action_release("mover_frente")
	await seg(0.8)
	j.camera.guinada = j.rotation.y + PI * 0.75
	await acao("pular", 0.05)
	await seg(0.2)
	await foto("e_pula")
	await seg(0.9)
	Input.action_press("atacar"); await seg(1.4)
	await foto("f_carrega")
	Input.action_release("atacar")
	for i in 60:
		if j.estado == "golpe": break
		await seg(0.01)
	while j.estado == "golpe" and j._t * j._vel_ataque() < float(j._golpe.ativo[0]) + 0.07: await seg(0.01)
	await foto("f_solta")
	await seg(0.9)
	Input.action_press("aparar"); await seg(0.2)
	await foto("g_apara")
	Input.action_release("aparar")
	for t: Array in [["peitoral", "couro_javali"], ["sandalias", "pena_dodo"], ["escudo", "minerio_ferro"]]: Jogo.equipar(item(t[0], t[1], 4))
	j.camera.distancia_foto = 2.4
	await seg(0.6)
	for q: Array in [["frente", PI * 0.85], ["costas", 0.2]]:
		j.camera.guinada = j.rotation.y + float(q[1])
		await seg(0.4)
		await foto("h_veste_" + q[0])


## Abre, põe matéria, esquenta, bate, tempera e sai, muitas vezes, contando o que sobra na memória.
func c_forja_estresse() -> void:
	await comecar()
	seed(5)
	var mats: Array = Dados.materiais.keys().filter(func(m: String) -> bool: return Dados.material(m).tipo != "liquido")
	for m: String in mats: Jogo.dar(m, 60, true)
	for l: String in Dados.forja.liquidos:
		if Dados.forja.liquidos[l].material != "": Jogo.dar(Dados.forja.liquidos[l].material, 30, true)
	var bichos: Array = Dados.forja.liquidos.keys()
	for v in 14:
		p.abrir_forja()
		await seg(0.7)
		var f: TelaForja = p._forja
		if not is_instance_valid(f):
			print("não abriu ", v)
			continue
		for vez in 1 + v % 2:
			for k in 1 + randi() % 4: f._pegar(mats[randi() % mats.size()])
			f._soltar_material()
			await seg(0.05)
			f._ao_fogo()
			if f.fase != TelaForja.F.FOGO:
				print("recusou o fogo: ", f._dica.text, " ", f.s.colocados.map(func(c: Dictionary) -> String: return c.mat))
				break
			if v % 5 == 4: break
			for k in 14:
				f._foco = randf_range(-1, 1)
				f._soprar()
				await seg(0.03)
			f._ir(TelaForja.F.BIGORNA)
			for k in 30 + randi() % 40:
				if f.fase != TelaForja.F.BIGORNA: break
				f._cursor = f._dentro(Vector2(randf_range(-60, 60), randf_range(-30, 30)) if k % 5 == 0 else f.sugestao())
				f._bater(TelaForja.PESADA if k % 3 == 0 else TelaForja.LEVE)
				for a in f.s.w.size():
					if not is_finite(f.s.w[a]) or not is_finite(f.s.c[a]) or not is_finite(f.s.v[a]): print("NUMERO INVALIDO coluna ", a)
				await seg(0.03)
			if f.fase == TelaForja.F.BIGORNA:
				f._ir(TelaForja.F.TEMPERA)
				await seg(0.3)
				if f.s.compasso:
					f._escolher_liquido(bichos[randi() % bichos.size()])
					f._entrar()
					await seg(randf_range(0.2, 3.0))
					f._sair_do_liquido()
					if v % 4 != 3: await seg(1.8)
			if f.fase == TelaForja.F.REFINO:
				f._lixando = true
				for k in 20: f._foco = randf_range(-1, 1); await seg(0.05)
				f._concluir()
				await seg(0.1)
			if f.fase == TelaForja.F.ACABAR:
				f._opcoes_encaixe(str(Dados.tipos[f.tipo].partes[mini(1, Dados.tipos[f.tipo].partes.size() - 1)].id))
				await seg(0.1)
				f._montar_final()
				await seg(0.6)
			if vez == 0 and v % 2 == 1: f._nova_peca()
		f.sair()
		await seg(1.0)
		print("volta %d fechou %s nos %d orfaos %d objetos %d recursos %d mem %.1f video %.1f" % [v, not is_instance_valid(f), Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_COUNT), Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT), Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0])

func voltar_android() -> void:
	get_tree().root.propagate_notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	get_tree().root.emit_signal("go_back_requested")
	await seg(0.9)

## O voltar do Android em cada tela: nunca fecha o jogo.
func c_voltar() -> void:
	await comecar()
	Jogo.dar("minerio_ferro", 9, true)
	await voltar_android()
	print("pausa aberta ", p._ui.tem_tela())
	await voltar_android()
	print("pausa fechada ", not p._ui.tem_tela())
	p.abrir_forja()
	await seg(1.2)
	var f: TelaForja = p._forja
	f._pegar("minerio_ferro"); f._soltar_material()
	f._ao_fogo()
	await voltar_android()
	print("no fogo fica ", f.fase == TelaForja.F.FOGO)
	f._ir(TelaForja.F.BIGORNA)
	await voltar_android()
	print("bigorna volta ao fogo ", f.fase == TelaForja.F.FOGO)
	f._ir(TelaForja.F.TEMPERA)
	await voltar_android()
	print("têmpera volta à bigorna ", f.fase == TelaForja.F.BIGORNA)
	f._nova_peca()
	await voltar_android()
	await seg(0.6)
	print("forja fechou, jogo vivo ", not is_instance_valid(p._forja), " mundo visível ", p._mundo.visible)

## O mesmo abuso com a forja em modo leve.
func c_forja_leve() -> void:
	Jogo.opcoes.forja_leve = true
	await c_forja_estresse()

## Cai de propósito na bigorna; rodar "queda_volta" depois, na mesma pasta de dados.
func c_queda() -> void:
	await comecar()
	Jogo.dar("minerio_ferro", 9, true)
	p.abrir_forja()
	await seg(1.2)
	p._forja._pegar("minerio_ferro"); p._forja._soltar_material(); p._forja._ao_fogo(); p._forja._ir(TelaForja.F.BIGORNA)
	await seg(0.5)
	OS.kill(OS.get_process_id())
	await seg(5.0)

func c_queda_volta() -> void:
	print("caiu ", Vigia.caiu, " onde: ", Vigia.onde)
	await seg(0.5)
	await foto("1aviso")
	var t: TelaQueda = p._avulsas.get_child(-1)
	t._copiar()
	await foto("2copiado")
	print(DisplayServer.clipboard_get().left(1500))
	t.fechar()
	await seg(0.3)
	print("esqueceu ", not Vigia.caiu)

## Cada material sozinho, e cada par, consegue ir ao fogo?
func c_forja_materiais() -> void:
	await comecar()
	var mats: Array = Dados.materiais.keys().filter(func(m: String) -> bool: return Dados.material(m).tipo != "liquido")
	for m: String in mats: Jogo.dar(m, 900, true)
	p.abrir_forja()
	await seg(1.0)
	var f: TelaForja = p._forja
	var n := 0
	for a: String in mats:
		for lista: Array in [[a]] + mats.map(func(b: String) -> Array: return [a, b]):
			f._nova_peca()
			for m: String in lista: f._pegar(m)
			f._soltar_material()
			f._ao_fogo()
			n += 1
			if f.fase != TelaForja.F.FOGO: print("recusou ", lista, " ", f._dica.text)
	print("tentativas ", n)

## Pior número de chamadas de desenho em cada passo da forja.
func c_forja_medida() -> void:
	await comecar()
	Jogo.dar("minerio_ferro", 9, true)
	p.abrir_forja()
	await seg(1.2)
	var f: TelaForja = p._forja
	var pior := func(nome: String) -> void:
		RenderingServer.render_loop_enabled = true
		var a := 0; var b := 0
		for i in 14:
			await RenderingServer.frame_post_draw
			a = maxi(a, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
			b = maxi(b, int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)))
		RenderingServer.render_loop_enabled = false
		print("MEDIDA %s: %d chamadas, %d triângulos" % [nome, a, b])
	f._pegar("minerio_ferro"); f._pegar("minerio_ferro"); f._soltar_material()
	await pior.call("material")
	f._ao_fogo()
	await seg(0.7)
	for i in 5: f._soprar()
	await pior.call("fogo")
	f._ir(TelaForja.F.BIGORNA)
	await seg(0.7)
	for i in 3: f._queda = 1.0; f._bater(1.0)
	await pior.call("bigorna")
	f._ir(TelaForja.F.TEMPERA)
	await seg(0.7)
	f._escolher_liquido("oleo"); f._t = 1.0; f._entrar()
	await seg(0.3)
	await pior.call("têmpera")

## Todo som do jogo até o fim, em três afinações. Rodar com o alocador que imita o do Android.
func c_sons() -> void:
	var nomes: Array = Som.RECEITAS.keys()
	for f in DirAccess.get_files_at("res://recursos/sons"):
		if f.ends_with(".wav.import"): nomes.append(f.trim_suffix(".wav.import"))
	print("sons ", nomes.size())
	for tom: float in [1.0, 0.83, 1.37]:
		Som.laco("fogo", 0.3, tom)
		for i in range(0, nomes.size(), 10):
			for n: String in nomes.slice(i, i + 10):
				if Som.RECEITAS.has(n): Som.tocar(n, tom)
				else: Som.nota(n, tom)
			# O som corre em tempo de verdade, não no relógio acelerado do teste.
			OS.delay_msec(2600)
			await get_tree().process_frame
	print("todos tocados")


## Prova do corpo em movimento, com o nome de cada ação na tela. Dividida em duas para filmar em paralelo.
var _placa: Label
func _dizer(t: String) -> void:
	if _filme and cenario.length() == 2: print("LEG %d %s" % [_quadro, t]); return
	if _placa == null:
		var cl := CanvasLayer.new(); cl.layer = 90; add_child(cl)
		_placa = Label.new(); cl.add_child(_placa)
		_placa.position = Vector2(40, 30)
		_placa.add_theme_font_size_override("font_size", 40)
		_placa.add_theme_color_override("font_outline_color", Color.BLACK)
		_placa.add_theme_constant_override("outline_size", 12)
	_placa.text = t

func _palco() -> Jogador:
	await comecar()
	Jogo.ui.visible = false
	var j: Jogador = Jogo.jogador
	await levar(34, 24, PI)
	j.camera.distancia_foto = 3.6
	return j

func c_corpo1() -> void:
	var j := await _palco()
	_dizer("Parado")
	for q: float in [PI * 0.75, 0.0]:
		j.camera.guinada = j.rotation.y + q
		await seg(1.1); await foto("a_parado%d" % int(q * 10))
	j.camera.guinada = 0.0
	_dizer("Correr e parar")
	Input.action_press("mover_direita"); await seg(1.1); await foto("b_correr"); Input.action_release("mover_direita")
	await seg(0.15); await foto("b_freio"); await seg(0.5)
	_dizer("Pular")
	Input.action_press("mover_esquerda"); await seg(0.35)
	await acao("pular", 0.18); await seg(0.12); await foto("c_pular"); await seg(0.7)
	_dizer("Rolar")
	await acao("desviar", 0.05); await seg(0.1); await foto("d_rolar0"); await seg(0.15); await foto("d_rolar1"); await seg(0.5)
	Input.action_release("mover_esquerda"); await seg(0.4)
	Jogo.equipar(item("espada", "minerio_ferro", 4))
	_dizer("Costas: relógio aceso e martelo na cintura")
	j.camera.guinada = j.rotation.y; await seg(0.9); await foto("e_costas")
	j.camera.guinada = j.rotation.y - 0.8; await seg(0.6); await foto("e_costas_d")
	Input.action_press("mover_frente"); await seg(0.9); await foto("e_costas_corre"); Input.action_release("mover_frente"); await seg(0.5)

func c_corpo2() -> void:
	var j := await _palco()
	var a: Node3D = Combate.mais_perto(j.global_position, Vector3.FORWARD, 400.0, 360.0)
	a.set_physics_process(false); a.vida = 9000.0
	var perto := func(d: float) -> void:
		a.global_position = Jogo.mundo.no_chao(Vector2(34, 24)); j.global_position = Jogo.mundo.no_chao(Vector2(34 - d, 24), 0.05)
		j.rotation.y = -PI / 2; j.camera.guinada = 0.35; j.folego = 100.0
	_dizer("Combo")
	perto.call(1.7); await seg(0.5)
	for i in 3:
		await acao("atacar", 0.05); await seg(0.14); await foto("a_combo%d" % i); await seg(0.24)
	await seg(0.7)
	_dizer("Ataque forte")
	perto.call(1.7); Input.action_press("atacar"); await seg(1.2); await foto("b_carga"); Input.action_release("atacar")
	await seg(0.28); await foto("b_forte"); await seg(0.9)
	_dizer("Golpe aéreo")
	perto.call(2.6); Input.action_press("mover_direita"); await acao("pular", 0.16); await seg(0.12); await acao("atacar", 0.05); await seg(0.1); await foto("c_aereo")
	Input.action_release("mover_direita"); await seg(0.25); await foto("c_crava"); await seg(0.8)
	_dizer("Desvio + ataque")
	perto.call(3.2); await seg(0.3); Input.action_press("mover_direita"); await acao("desviar", 0.05); await acao("atacar", 0.05)
	for i in 4: await seg(0.12); await foto("d_investida%d" % i)
	Input.action_release("mover_direita"); await seg(0.8)
	_dizer("Aparar")
	perto.call(1.7); await seg(0.3); Input.action_press("aparar"); await seg(0.06)
	j.levar_golpe({"dano": 6.0, "origem": a.global_position, "autor": a, "empurra": 3.0}); await seg(0.12); await foto("e_aparar"); Input.action_release("aparar"); await seg(0.8)
	_dizer("Dano")
	perto.call(1.7); await seg(0.3); j._iframes = 0.0
	j.levar_golpe({"dano": 6.0, "origem": a.global_position, "autor": a, "empurra": 3.0}); await seg(0.14); await foto("f_dano"); await seg(0.9)
	_dizer("Cair")
	j.sofrer(9999.0); await seg(0.5); await foto("g_cair0"); await seg(0.7); await foto("g_cair1")

## Prova da etapa 1, na ordem do pedido do Daniel, em duas metades que rodam juntas.
## Espada na mão, martelo na cintura, relógio vermelho atrás.
func _clareira() -> Array:
	var j := await _palco()
	Jogo.equipar(item("espada", "minerio_ferro", 4))
	j.camera.distancia_foto = 3.4
	# Palco limpo: longe de árvore e pedra, um bicho só.
	var qual: String = Combate.mais_perto(j.global_position, Vector3.FORWARD, 400.0, 360.0).id
	for x: Node in get_tree().get_nodes_in_group("alvo"): x.queue_free()
	var a := Mob.new()
	Jogo.mundo.add_child(a); a.montar(qual, Vector3(0, -50, 0))
	a.set_physics_process(false); a.vida = 9000.0
	var c := Vector2(20, 34); var folga := 0.0
	for x in range(-52, 41, 4):
		for z in range(-52, 53, 4):
			var v := Vector2(x, z); var d := 99.0
			if absf(Jogo.mundo.no_chao(v).y - Jogo.mundo.no_chao(v + Vector2(14, 0)).y) > 0.8: continue
			# Nada sólido no caminho: casa, cerca, pedra.
			var raio := PhysicsShapeQueryParameters3D.new(); var caixa := BoxShape3D.new(); caixa.size = Vector3(20, 1.0, 8)
			raio.shape = caixa; raio.transform.origin = Jogo.mundo.no_chao(v + Vector2(6, 0), 1.6); raio.exclude = [j.get_rid()]
			if not j.get_world_3d().direct_space_state.intersect_shape(raio, 1).is_empty(): continue
			if v.distance_to(Vector2.ZERO) < 26.0: continue
			for n: Node3D in get_tree().get_nodes_in_group("coleta"):
				var o := Vector2(n.global_position.x, n.global_position.z)
				d = minf(d, Geometry2D.get_closest_point_to_segment(o, v, v + Vector2(14, 0)).distance_to(o))
			if d > folga: folga = d; c = v
	print("clareira ", c, " folga ", folga)
	await levar(c.x, c.y, PI)
	j.camera.inclina = -0.14
	return [j, a, c]

func c_prova1() -> void:
	var k := await _clareira()
	var j: Jogador = k[0]
	_quadro = 0
	_dizer("O aprendiz de sempre")
	for q: float in [PI * 0.82, PI * 0.5, 0.35]: j.camera.guinada = j.rotation.y + q; await seg(0.9)
	_dizer("Correndo")
	j.camera.guinada = -PI / 2 + 0.55
	Input.action_press("mover_frente"); Input.action_press("correr"); await seg(0.9)
	Input.action_release("mover_frente")
	j.global_position = Jogo.mundo.no_chao(Vector2(28, 52), 0.05); j.rotation.y = -PI / 2; j.camera.guinada = 0.0
	Input.action_press("mover_direita"); await seg(1.0)
	_dizer("Pulando")
	await acao("pular", 0.2); await seg(0.95)
	_dizer("Rolando")
	await acao("desviar", 0.05); await seg(0.75)
	Input.action_release("mover_direita"); Input.action_release("correr"); await seg(0.8)

func c_prova2() -> void:
	var k := await _clareira()
	var j: Jogador = k[0]; var a: Node3D = k[1]; var c: Vector2 = k[2]
	var perto := func(d: float) -> void:
		a.global_position = Jogo.mundo.no_chao(c + Vector2(8, 0)); j.global_position = Jogo.mundo.no_chao(c + Vector2(8 - d, 0), 0.05); j.velocity = Vector3.ZERO
		a.rotation.y = PI / 2
		j.rotation.y = -PI / 2; j.camera.guinada = 0.25; j.folego = 100.0
	perto.call(2.2); await seg(0.5)
	print("palco: jogador ", j.global_position, " bicho ", a.global_position, " visível ", a.is_visible_in_tree())
	_quadro = 0
	_dizer("Combo leve")
	await seg(0.4)
	for i in 3: await acao("atacar", 0.05); await seg(0.36)
	await seg(0.9)
	_dizer("Forte segurado")
	perto.call(2.2); await seg(0.3); Input.action_press("atacar"); await seg(1.3); Input.action_release("atacar"); await seg(1.4)
	_dizer("Aéreo")
	perto.call(3.0); Input.action_press("mover_direita"); await acao("pular", 0.16); await seg(0.12); await acao("atacar", 0.05); await seg(0.1)
	Input.action_release("mover_direita"); await seg(1.2)
	_dizer("Desvio + ataque")
	perto.call(4.6); await seg(0.4); Input.action_press("mover_direita"); await acao("desviar", 0.05); await acao("atacar", 0.05); await seg(0.2)
	Input.action_release("mover_direita"); await seg(1.2)
	_dizer("Aparar e contra-atacar")
	perto.call(1.9); await seg(0.4); Input.action_press("aparar"); await seg(0.06)
	j.levar_golpe({"dano": 6.0, "origem": a.global_position, "autor": a, "empurra": 3.0}); await seg(0.25); Input.action_release("aparar")
	await acao("atacar", 0.05); await seg(1.3)
	_dizer("Levando pancada")
	for f: Array in [[6.0, 4.0], [22.0, 9.0]]:
		perto.call(1.9); await seg(0.35); j._iframes = 0.0
		j.levar_golpe({"dano": f[0], "origem": a.global_position, "autor": a, "empurra": f[1]}); await seg(0.9 if f[1] < 8.0 else 2.3)

# ---------------------------------------------------------------- etapa 2 (docs/PROMPT_13_ETAPA_2.md)
## Chão antes e depois: sempre os mesmos ângulos, um mundo e uma hora por vez.
func c_chao_dia() -> void: await _chao("gaia", 10.0, [["vila", Vector3(28, 7, -8), Vector3(43, 1.5, -24)], ["rente", Vector3(37.5, 2.6, -15.2), Vector3(42, 0.2, -24)], ["lago", Vector3(4, 2.6, 25), Vector3(14, 0, 34)], ["floresta", Vector3(-28, 2.6, -26), Vector3(-44, 0.4, -41)]])
func c_chao_tarde() -> void: await _chao("gaia", 17.7, [["caminho", Vector3(12, 2.4, 2.4), Vector3(26, 0.4, -9)], ["floresta", Vector3(-28, 2.6, -26), Vector3(-44, 0.4, -41)]])
func c_chao_noite() -> void: await _chao("gaia", 21.5, [["lago", Vector3(4, 2.6, 25), Vector3(14, 0, 34)], ["floresta", Vector3(-28, 2.6, -26), Vector3(-44, 0.4, -41)], ["lua", Vector3(20, 2.0, 20), Vector3(27, 9.0, 34)]])
func c_chao_merc() -> void: await _chao("mercurio", 10.0, [["rua", Vector3(2.8, 2.4, -20), Vector3(-1, 0.0, -30)], ["poca", Vector3(-20, 3.6, 15), Vector3(-31, 0, 23)], ["campo", Vector3(-20, 2.6, -12), Vector3(-44, 0.6, -28)]])

func _chao(m: String, hora: float, vistas: Array) -> void:
	await comecar(m, hora)
	await _vistas(vistas)

## Pior lugar da forja para o celular, em separado dos mundos (rodada curta).
func c_medir_forja() -> void:
	await comecar("gaia", 11.0)
	Jogo.principal.abrir_forja()
	await seg(1.0)
	Jogo.dar("minerio_ferro", 2, true)
	var f: TelaForja = Jogo.principal._forja
	f._mao = Jogo.d.materiais.duplicate()
	for i in 2: f._pegar("minerio_ferro")
	f._soltar_material()
	f._ao_fogo()
	for q: Array in [["fole", -1], ["martelo", TelaForja.F.BIGORNA], ["têmpera", TelaForja.F.TEMPERA]]:
		if q[1] >= 0: f._ir(q[1])
		await seg(0.8)
		if q[0] == "martelo": f._bater(0.95); await seg(0.05)
		await foto(q[0])
		medir("forja, " + q[0])

## Configurações: as cinco páginas, o editor de toque e a troca de botões.
func c_config() -> void:
	await comecar("gaia", 10.0)
	await levar(28, 6, 0.6)
	var t := TelaOpcoes.new()
	Jogo.ui.abrir(t)
	for i in 5:
		t._mudar(i)
		await seg(0.2)
		await foto("aba%d" % i)
	t.disp = "controle"
	t._mudar(0)
	t._capturar("desviar")
	await seg(0.4)
	await foto("captura")
	apertar_pad(JOY_BUTTON_X, true); await seg(0.1); apertar_pad(JOY_BUTTON_X, false)
	await seg(0.2)
	await foto("trocou")
	print("rolar: ", Acoes.nomes_de("desviar", "controle"), "  ataque: ", Acoes.nomes_de("atacar", "controle"))
	t._mudar(1)
	var e := EditorToque.new()
	t.get_parent().add_child(e)
	await seg(0.2)
	await foto("editor")
	e.queue_free()
	Acoes.aplicar_mapa({})

## Os efeitos de tela, um por vez, com o HUD por cima.
func c_efeitos_tela() -> void:
	await comecar("gaia", 20.6)
	await levar(36, -10, -0.5)
	await seg(0.6)
	await foto("normal")
	Jogo.ui.tela._pulso = 1.0; Jogo.ui.tela.set_process(false)
	var m: ShaderMaterial = Jogo.ui.tela._folha.material
	Jogo.ui.tela._folha.visible = true
	m.set_shader_parameter("aberra", 0.5)
	await foto("aberracao")
	m.set_shader_parameter("aberra", 0.0); m.set_shader_parameter("sonho", 1.0); m.set_shader_parameter("t", 3.0)
	await foto("sonho")
	medir("com efeito de tela")
	Jogo.ui.tela._folha.visible = false
	medir("sem efeito de tela")
	Ajustes.restaurar(Jogo.opcoes, Ajustes.DE_TELA)
	Jogo.opcoes.efeitos_tela = false
	Jogo.aplicar_opcoes()
	await seg(0.5)
	await foto("desligado")

## Explosão do ataque aéreo, uma por material, no mesmo lugar.
func c_explosao() -> void:
	var k := await _clareira()
	var j: Jogador = k[0]; var c: Vector2 = k[2]
	(k[1] as Node3D).visible = false
	j.camera.distancia_foto = 6.2; j.camera.inclina = -0.30
	j.global_position = Jogo.mundo.no_chao(c, 0.05); j.rotation.y = -PI / 2; j.camera.guinada = 0.5
	var casos := {"terra": ["minerio_ferro", ""], "mercurio": ["minerio_mercurio", ""], "fogo": ["minerio_ferro", "fogo"], "veneno": ["minerio_ferro", "veneno"], "slime": ["minerio_ferro", "slime"], "gelo": ["minerio_ferro", "gelo"], "eletrico": ["minerio_ferro", "eletrico"], "sagrado": ["minerio_ferro", "sagrado"], "demoniaco": ["minerio_ferro", "demoniaco"]}
	for n: String in casos:
		if so.size() > 0 and not n in so: continue
		Jogo.equipar(item("espada", casos[n][0], 4))
		j.untado = {"nat": "" if casos[n][1] in ["", "slime"] else casos[n][1], "forca": 0.8, "golpes": 9 if casos[n][1] != "" else 0, "slime": n == "slime"}
		print(n, " -> ", Explosao.tipo(Jogo.equipado("arma"), j.untado))
		_dizer(n)
		j.global_position = Jogo.mundo.no_chao(c, 0.05); j.velocity = Vector3.ZERO; j.rotation.y = -PI / 2; j.folego = 100.0
		await seg(0.5)
		if _quadro == 0 and _filme: _quadro = 0
		await acao("pular", 0.2); await seg(0.12)
		Input.action_press("atacar")
		var t := 0.0
		while j.estado != "cravar" and t < 2.5: await get_tree().physics_frame; t += 1.0 / 60.0
		Input.action_release("atacar")
		if _filme: await seg(1.5)
		else:
			await seg(0.13); await foto(n + "_a"); await seg(0.22); await foto(n + "_b")
			await seg(1.0)

## Gruta, cogumelos e o que acontece com quem come um.
func c_gruta() -> void:
	await comecar("gaia" if not "merc" in so else "mercurio", 20.5)
	var g: Node3D = Jogo.mundo.grutas[0]
	var v := func(a: Vector3) -> Vector3: return g.to_global(a) - Vector3(0, Jogo.mundo.altura(g.to_global(a).x, g.to_global(a).z), 0)
	so = PackedStringArray()
	await _vistas([["fora", v.call(Vector3(5, 3.0, 19)), v.call(Vector3(0, 1.8, 0))], ["dentro", v.call(Vector3(0.6, 1.9, 5.2)), v.call(Vector3(-0.4, 1.1, -4))], ["perto", v.call(Vector3(0.6, 0.9, -1.8)), v.call(Vector3(0.0, 0.3, -4.2))]])

func c_comer() -> void:
	await comecar("gaia", 20.5)
	var g: Node3D = Jogo.mundo.grutas[0]
	var o := g.to_global(Vector3(0, 0, 12))
	await levar(o.x, o.z, g.rotation.y)
	Jogo.dar("cogumelo_sonho", 3, true)
	var t := TelaInventario.new()
	Jogo.ui.abrir(t)
	t._mudar(2); await seg(0.2)
	t.ficha_material("cogumelo_sonho"); await seg(0.2)
	await foto("bolso"); fechar(); await seg(0.2)
	Jogo.jogador.comer("cogumelo_sonho")
	await seg(2.5); await foto("sonho")
	print("diário: ", Caderno.conhece("alquimia", "cogumelo_sonho"), "  sonho: ", Jogo.ui.tela.sonhando())

## Quanto pesa cada malha do mundo: triângulos vezes quantas cópias.
func c_pesagem() -> void:
	await comecar("gaia" if not "merc" in so else "mercurio", 11.0)
	var soma := {}
	for n in Jogo.mundo.find_children("*", "GeometryInstance3D", true, false):
		var ml: Mesh = n.mesh if n is MeshInstance3D else n.multimesh.mesh if n is MultiMeshInstance3D and n.multimesh else null
		if ml == null: continue
		var t := 0
		t = ml.get_faces().size() / 3
		var pai: Node = n.get_parent()
		var c: String = "%s/%s" % [pai.get_script().get_global_name() if pai.get_script() else pai.name.left(12), n.get_script().get_global_name() if n.get_script() else n.get_class()]
		if n.get_parent() is NoColeta: c = "coleta " + str(n.get_parent().id)
		for k: String in Jogo.mundo.enfeites._nos: if Jogo.mundo.enfeites._nos[k] == n: c = "enfeite " + k
		var v: Array = soma.get(c, [0, 0])
		var q: int = n.multimesh.instance_count if n is MultiMeshInstance3D else 1
		soma[c] = [v[0] + t * q, v[1] + 1]
	var l := soma.keys()
	l.sort_custom(func(a: String, b: String) -> bool: return soma[a][0] > soma[b][0])
	for k: String in l.slice(0, 26): print("  peso %-46s %7d tri  %d nós" % [k, soma[k][0], soma[k][1]])

## Esconde um grupo de cada vez no pior ângulo da vila: quanto cada um custa em chamadas.
func c_custo() -> void:
	await comecar("gaia", 11.0)
	await levar(40, -17)
	Jogo.jogador.camera.guinada = PI / 2
	await seg(0.5)
	Jogo.principal.get_tree().paused = true
	var a: Ambiente = Jogo.mundo.ambiente
	var gr := {"nada": [], "enfeites": Jogo.mundo.enfeites._nos.values(), "bruma": [a._bruma_chao], "esporos": [a._esporos], "gruta": Jogo.mundo.grutas,
		"sonho": Jogo.mundo.find_children("*", "NoColeta", false, false).filter(func(n: NoColeta) -> bool: return n.id == "cogumelo_sonho"),
		"coleta": Jogo.mundo.find_children("*", "NoColeta", false, false), "gente": Jogo.mundo.find_children("*", "Npc", false, false), "bichos": Jogo.mundo.find_children("*", "Mob", false, false), "jogador": [Jogo.jogador], "ui": [Jogo.ui]}
	for k: String in gr:
		for n: Node in gr[k]: n.visible = false
		for i in 3: await foto("x")
		medir("sem " + k)
		for n: Node in gr[k]: n.visible = true

## Planta comum vista de perto, para conferir que o corte de peso não mudou a cara.
func c_planta() -> void:
	await comecar("gaia", 10.0)
	for t: String in ["erva", "canhamo"]:
		var n: NoColeta = Jogo.mundo.find_children("*", "NoColeta", false, false).filter(func(q: NoColeta) -> bool: return q.id == t)[2]
		var p := n.global_position
		so = PackedStringArray()
		await _vistas([[t, Vector3(p.x + 0.9, 0.9, p.z + 1.1), Vector3(p.x, 0.35, p.z)]])

## Morcego parado em cada pose, de dois ângulos. Reprovou aqui, não vai para o jogo.
func c_morcego_poses() -> void:
	await comecar("gaia", 17.0)
	await _clareira()
	var o: Vector3 = Jogo.mundo.no_chao(Vector2(-52, 8))
	var i := 0
	for p: String in ["planar", "voar", "grito", "rasante", "mergulho", "caido", "pendurado"]:
		if not so.is_empty() and not p in so: continue
		var m := ModeloMorcego.new()
		Jogo.mundo.add_child(m)
		m.montar(Dados.mobs.morcego)
		m.position = o + Vector3.UP * (0.5 if p == "caido" else 1.9)
		for k in 60: m.animar(p, 0.0, 0.03)
		var cam := Camera3D.new()
		Jogo.mundo.add_child(cam)
		cam.fov = 38
		cam.make_current()
		for l: Array in [["tres", Vector3(2.4, 0.5, -3.9)], ["frente", Vector3(0.0, -0.15, -4.6)]] + ([["barriga", Vector3(1.0, -0.1, 3.0)]] if p == "pendurado" else [["rosto", Vector3(0.7, 0.15, -1.9)]] if p == "planar" else []):
			cam.look_at_from_position(m.position + l[1], m.position)
			await foto(p + "_" + l[0])
		m.queue_free(); cam.queue_free()
		i += 1

## Morcego: gruta, despertar e uma volta completa de ataques contra um ferreiro parado.
func c_morcego() -> void:
	await comecar("gaia" if not "merc" in so else "mercurio", 21.5)
	var dentro := "dentro" in so
	var g: Node3D = Jogo.mundo.grutas[0]
	var o := g.to_global(Vector3(0, 0, 0.5 if dentro else 17.0))
	await levar(o.x, o.z, g.rotation.y)
	var ms := Jogo.mundo.find_children("*", "Morcego", false, false)
	var b: Morcego = ms[0]
	if ms.size() > 1: ms[1].queue_free()
	Jogo.jogador.camera.guinada = g.rotation.y
	b.acordar()
	var antes := -1
	var i := 0
	var q := 0
	var fora_de_lugar := 0
	var vistos := {}
	while q < 60 * 26:
		await seg(1.0 / 60.0)
		q += 1
		Jogo.d.vida = 60.0
		if not is_instance_valid(b): break
		var l := g.to_local(b.global_position)
		var r := Vector2(l.x, l.z).length()
		if r > 6.3 and r < 8.0 and l.y < 5.0 and (l.z < 4.0 or absf(l.x) > 3.4): fora_de_lugar += 1
		if b.modo != antes:
			antes = b.modo
			print("  %5.2f s  %-10s alto %.1f  dist %.1f" % [q / 60.0, Morcego.M.keys()[b.modo], b.global_position.y - Jogo.jogador.global_position.y, b.global_position.distance_to(Jogo.jogador.global_position)])
			if not vistos.has(antes) and i < 7:
				vistos[antes] = true
				await seg({Morcego.M.RASANTE: 0.28, Morcego.M.GRITO: 0.86, Morcego.M.MERGULHO: 0.12, Morcego.M.CAIDO: 0.7, Morcego.M.MIRAR: 0.4}.get(antes, 0.5))
				var cam := Camera3D.new()
				Jogo.mundo.add_child(cam); cam.fov = 60
				var jp := Jogo.jogador.global_position + Vector3.UP * 1.2
				var meio := (jp + b.global_position) * 0.5
				var lado := (b.global_position - jp).cross(Vector3.UP).normalized() * 6.0
				if dentro: lado = g.global_basis * Vector3(0, 0, 4.2) + (g.global_position - meio) * 0.5
				cam.look_at_from_position(meio + lado + Vector3.UP * 0.6, meio)
				cam.make_current()
				await foto("%d_%s" % [i, Morcego.M.keys()[antes]])
				Jogo.jogador.camera.cam.make_current()
				cam.queue_free()
				i += 1
	print("quadros dentro da parede: ", fora_de_lugar)

## Adaga com dente de morcego: três golpes num bicho, com a vida pela metade.
func c_vampiro() -> void:
	await comecar("gaia", 17.5)
	var r := await _clareira()
	var j: Jogador = r[0]; var a: Node3D = r[1]; var c: Vector2 = r[2]
	a.global_position = Jogo.mundo.no_chao(c + Vector2(8, 0)); a.rotation.y = PI / 2
	j.global_position = Jogo.mundo.no_chao(c + Vector2(6.4, 0), 0.05); j.rotation.y = -PI / 2; j.camera.guinada = 0.25
	Jogo.dar("dente_morcego", 1, true)
	var it := FabricaItem.novo_item("adaga", {"lamina": FabricaItem.parte_crua("adaga", "lamina", "dente_morcego")})
	Jogo.d.itens.append(it); Jogo.equipar(it)
	print("antes de provar: ", FabricaItem.descrever(it))
	Jogo.d.vida = 25.0
	await seg(0.8)
	for i in 8:
		await acao("atacar")
		await seg(0.12 if i != 0 else 0.30)
		await foto("g%d" % i)
		await seg(0.3)
		print("vida ", snappedf(Jogo.d.vida, 0.1))
	print("depois: ", FabricaItem.descrever(it))

## Dormindo: no teto da gruta e na árvore, contra a noite.
func c_morcego_dorme() -> void:
	await comecar("gaia", 21.5)
	Jogo.ui.visible = false
	var g: Node3D = Jogo.mundo.grutas[0]
	Jogo.jogador.global_position = Jogo.mundo.no_chao(Vector2(g.to_global(Vector3(0, 0, 14)).x, g.to_global(Vector3(0, 0, 14)).z), 0.1)
	var cam := Camera3D.new(); Jogo.mundo.add_child(cam); cam.fov = 62; cam.make_current()
	cam.look_at_from_position(g.to_global(Vector3(0.3, 1.5, 4.6)), g.to_global(Vector3(0, 2.7, -1.2)))
	await seg(0.3); await foto("teto")
	var arv: NoColeta = null
	for n: NoColeta in Jogo.mundo.find_children("*", "NoColeta", false, false):
		if n.def.forma == "arvore" and n.global_position.distance_to(Vector3(-10, 0, 40)) < 18.0: arv = n; break
	Jogo.jogador.global_position = arv.global_position + Vector3(0, 0.3, 24)
	var m := Morcego.new(); Jogo.mundo.add_child(m)
	m.empoleirar(arv.global_position + Vector3(sin(0.6) * 1.15, 1.93, cos(0.6) * 1.15) * arv.tamanho, 0.6)
	for x: Node3D in get_tree().get_nodes_in_group("alvo"): if not x is Morcego: x.queue_free()
	cam.fov = 50
	cam.look_at_from_position(arv.global_position + Vector3(4.6, 1.7, 5.0), arv.global_position + Vector3(0.4, 1.9, 0))
	await seg(0.4); await foto("arvore")
	cam.look_at_from_position(m.global_position + Vector3(0.8, -0.1, 2.6), m.global_position)
	await foto("arvore_perto")

## Regras do morcego, sem foto: fogo e aparo derrubam, luz afasta, cura tem intervalo, o sétimo dá dente.
func c_morcego_regras() -> void:
	await comecar("gaia", 22.0)
	var j: Jogador = Jogo.jogador
	await levar(-10, 40)
	var novo_m := func() -> Morcego:
		var m := Morcego.new(); Jogo.mundo.add_child(m)
		m.empoleirar(j.global_position + Vector3(4, 3, 0), 0.0)
		m.acordar()
		return m
	var dizer := func(ok: bool, t: String) -> void: print("REGRA ", "ok   " if ok else "FALHA ", t)
	var g := {"dano": 5.0, "naturezas": {}, "origem": j.global_position, "autor": j}
	var a: Morcego = novo_m.call(); a.levar_golpe(g); var v1: float = float(a.def.vida) - a.vida
	dizer.call(a.modo != Morcego.M.CAIDO, "golpe leve não derruba")
	g.naturezas = {"fogo": 0.6}
	var b: Morcego = novo_m.call(); b.levar_golpe(g)
	dizer.call(b.modo == Morcego.M.CAIDO and float(b.def.vida) - b.vida > v1 * 1.3, "fogo fere mais e derruba (%.1f contra %.1f)" % [float(b.def.vida) - b.vida, v1])
	var c: Morcego = novo_m.call(); c.aparado()
	dizer.call(c.modo == Morcego.M.CAIDO, "aparar derruba")
	var luz := -1.0; var onde := Vector3.ZERO
	for f: Array in Jogo.mundo.ambiente._fontes:
		var p: Vector3 = f[1]
		if Jogo.mundo.ambiente.claridade(p) > luz: luz = Jogo.mundo.ambiente.claridade(p); onde = p
	dizer.call(luz > 0.25 and Jogo.mundo.ambiente.claridade(j.global_position) < 0.25, "lampião clareia (%.2f), mato não" % luz)
	for m: Morcego in [a, b, c]: m.queue_free()
	await levar(onde.x + 1.0, onde.z + 1.0)
	var d: Morcego = novo_m.call()
	var atacou := false
	for i in 60 * 6:
		await seg(1.0 / 60.0)
		if d.modo in [Morcego.M.MIRAR, Morcego.M.GRITO, Morcego.M.SUBIR]: atacou = true
	dizer.call(not atacou, "perto do lampião não ataca")
	Jogo.d.contadores["mortes_morcego"] = 6
	d.vida = 1.0; d.levar_golpe(g)
	var dentes := 0
	for q: Node in Jogo.mundo.get_children(): if q is Queda and q.id == "dente_morcego": dentes += 1
	dizer.call(dentes == 1, "o sétimo solta o dente")
	await seg(3.0)
	dizer.call(not is_instance_valid(d), "o corpo some")
	Jogo.d.hora = 23.0
	await levar(-10, 40)
	for i in 60 * 40:
		await get_tree().process_frame
		if Jogo.mundo._soltos.size() >= 2: break
	var n: int = Jogo.mundo._soltos.size()
	dizer.call(n >= 1 and n <= 2, "de noite nascem %d em árvore" % n)
	Jogo.d.hora = 8.0
	await seg(22.0)
	dizer.call(Jogo.mundo._soltos.is_empty(), "com o Sol vão embora (restam %d)" % Jogo.mundo._soltos.size())

## Ferreiro contratado: chega à oficina, bate, almoça e entrega a carta. so=dora,um | so=dois
func c_oficina() -> void:
	await comecar("gaia", 9.0)
	Jogo.d.forja.fama = 30.0; Jogo.d.ouro = 3000
	if "dois" in so: Jogo.d.upgrades.append("quartos")
	for m: String in ["minerio_ferro", "madeira_carvalho", "couro_javali", "dente_morcego"]: Jogo.dar(m, 20, true)
	Contratos.contratar("dora")
	if "dois" in so: Contratos.contratar("aprendiz")
	Encomendas.andar()
	Encomendas.pedir("dora", "espada", "minerio_ferro", "madeira_carvalho", {}, Encomendas.NORMAL)
	Encomendas.pedir("dora", "adaga", "dente_morcego", "couro_javali", {}, Encomendas.CAPRICHO)
	if "dois" in so: Encomendas.pedir("aprendiz", "picareta", "minerio_ferro", "madeira_carvalho", {}, Encomendas.PRESSA)
	var c := Oficina.ponto(Vector3(0, 0, 8.0))
	await levar(c.x, c.z, deg_to_rad(Oficina.GIRO))
	var d: Npc = null
	for n: Npc in Jogo.mundo.find_children("*", "Npc", false, false): if n.id == "dora": d = n
	print("dora começa em ", d.position.snapped(Vector3.ONE * 0.1))
	d.position = Vector3(14, 0, 10)
	for i in 40:
		await seg(1.0)
		if d._vel < 0.2 and i > 3: print("chegou em %d s: " % i, d.position.snapped(Vector3.ONE * 0.1)); break
	Jogo.ui.visible = false
	var cam := Camera3D.new(); Jogo.mundo.add_child(cam); cam.fov = 48; cam.make_current()
	var olhar := func(de: Vector3, para: Vector3) -> void: cam.look_at_from_position(Oficina.ponto(de), Oficina.ponto(para))
	olhar.call(Vector3(-4.5, 2.4, 7.0), Vector3(0, 1.1, 0)); await seg(0.6); await foto("a_geral")
	olhar.call(Vector3(-3.0, 1.75, 2.9), Vector3(-1.7, 0.95, 0)); await foto("b_perto")
	await seg(0.35); await foto("b_perto2")
	olhar.call(Vector3(-2.6, 1.7, 1.6), Vector3(-1.6, 0.9, 0.2)); await seg(0.2); await foto("b_zoom")
	Jogo.d.hora = 12.4; await seg(9.0)
	olhar.call(Vector3(-5.4, 1.5, 4.6), Vector3(-3.0, 0.8, 0.5)); await foto("c_almoco")
	Jogo.d.hora = 18.7; Encomendas.andar(); await seg(8.0)
	olhar.call(Vector3(1.5, 2.1, 4.2), Vector3(0, 0.7, 0.6)); await foto("d_mesa")
	Jogo.d.hora = 20.5; await seg(5.0)
	olhar.call(Vector3(4.5, 2.2, 6.5), Vector3(0, 1.1, 0)); await foto("e_noite")
	Jogo.ui.visible = true
	print("entregas ", Jogo.d.entregas.size(), " fila ", Jogo.d.encomendas.size())
	if not Jogo.d.entregas.is_empty():
		Jogo.ui.abrir_entrega(Jogo.d.entregas[0]); await seg(0.7); await foto("f_carta"); fechar()
	Jogo.ui.abrir_encomendas("dora"); await seg(0.3); await foto("g_fila")
	var t: TelaEncomenda = Jogo.ui.telas.get_child(-1)
	t.ped = {"modelo": {}, "cabo": "", "jeito": 1, "tipo": "espada", "mat": "minerio_ferro"}
	for p: String in ["tipo", "mat", "jeito"]: t._para(p); await seg(0.2); await foto("h_" + p)

## Dicas de canto em cada fase da forja, no botão e no toque, e a página do Diário.
func c_dicas() -> void:
	await comecar("gaia", 11.0)
	for m: String in ["minerio_ferro", "madeira_carvalho", "couro_javali", "dente_morcego"]: Jogo.dar(m, 9, true)
	Jogo.d.uso.forja = 70.0
	Caderno.anotar("bicho", "morcego", "Morcego", false)
	Caderno.anotar("forja", "licao_banho", "Banho", false)
	if "toque" in so: Acoes.dispositivo = "toque"
	Jogo.principal.abrir_forja()
	await seg(3.6)
	var f: TelaForja = Jogo.principal._forja
	await foto("a_montar")
	for i in 2: f._pegar("minerio_ferro")
	f._soltar_material()
	f._ao_fogo()
	for q: Array in [["b_fogo", -1], ["c_bigorna", TelaForja.F.BIGORNA], ["d_tempera", TelaForja.F.TEMPERA]]:
		if q[1] >= 0: f._ir(q[1])
		f._canto._folga = 99.0
		var bat: float = f.s.compasso.batida
		await seg(2.6)
		await foto(q[0])
		print(q[0], " visível ", f._canto.visible, " '", f._canto._texto.text, "' caixa ", f._canto.get_global_rect(), " compasso andou ", f.s.compasso.batida - bat)
	f.sair()
	await seg(1.0)
	var t := TelaInventario.new()
	Jogo.ui.abrir(t)
	t._mudar(4)
	await seg(0.3)
	t._dicas()
	await foto("e_diario")
	fechar()

## Contratar: a ficha antes e a conversa depois.
func c_contrato() -> void:
	await comecar("gaia", 10.0)
	Jogo.d.ouro = 500
	for n: Npc in Jogo.mundo.find_children("*", "Npc", false, false):
		if n.id != "dora": continue
		Jogo.ui.abrir_dialogo(n, n.def.falas[0]); await seg(0.4); await foto("a_sem_fama"); fechar()
		Jogo.d.forja.fama = 30.0
		Jogo.ui.abrir_dialogo(n, n.def.falas[0]); await seg(0.4); await foto("b_com_fama"); fechar()
		Contratos.contratar("dora")
		Jogo.ui.abrir_dialogo(n, Encomendas.fala("dora")); await seg(0.4); await foto("c_contratada"); fechar()

# Vídeo da etapa 2, um pedaço por item (rodam juntos, só com "filme").
func c_v1() -> void:
	await comecar("gaia", 10.0)
	await levar(28, 6, 0.6)
	var t := TelaOpcoes.new(); Jogo.ui.abrir(t); await seg(0.3)
	_corta()
	_dizer("Configurações: trocar botão do controle")
	t.disp = "controle"; t._mudar(0); await seg(0.9)
	t._capturar("desviar"); await seg(1.0)
	apertar_pad(JOY_BUTTON_X, true); await seg(0.1); apertar_pad(JOY_BUTTON_X, false); await seg(1.0)
	_dizer("Arrastar os botões de toque")
	var e := EditorToque.new(); Jogo.ui.telas.add_child(e); await seg(0.7)
	var b: Array = e.pecas().filter(func(q: Array) -> bool: return q[0] == "pular")[0]
	var de: Vector2 = b[1]; var ate: Vector2 = de + Vector2(-190, -40)
	for i in 26:
		var u := clampf(i / 22.0, 0.0, 1.0)
		var m: InputEvent = InputEventMouseMotion.new()
		if i in [0, 25]: m = InputEventMouseButton.new(); m.button_index = MOUSE_BUTTON_LEFT; m.pressed = i == 0
		m.position = de.lerp(ate, u * u * (3.0 - 2.0 * u)); e._gui_input(m); await seg(0.04)
	await seg(0.7); e.queue_free()
	_dizer("Imagem, tela e som"); 
	for i: int in [2, 3, 4]: t._mudar(i); await seg(0.75)
	fechar()
	for q in 3:
		_dizer("Qualidade: " + ["Baixo", "Médio", "Alto"][q]); Jogo.opcoes.qualidade = q; Jogo.aplicar_opcoes(); await seg(1.1)
	Ajustes.restaurar(Jogo.opcoes, ["toque_pos"])

func c_v2() -> void:
	so = PackedStringArray(["terra", "fogo", "gelo", "eletrico"])
	var nomes := {"terra": "Ataque aéreo: ferro", "fogo": "Lâmina em fogo", "gelo": "Gelo", "eletrico": "Raio"}
	var k := await _clareira()
	var j: Jogador = k[0]; var a: Node3D = k[1]; var c: Vector2 = k[2]
	j.camera.distancia_foto = 6.2; j.camera.inclina = -0.30
	for i in 4:
		var n: String = nomes.keys()[i]
		a.global_position = Jogo.mundo.no_chao(c + Vector2(2.2, 0)); a.rotation.y = PI / 2; a.vida = 9000.0; a.visible = true
		Jogo.equipar(item("espada", "minerio_ferro", 4))
		j.untado = {"nat": "" if i == 0 else n, "forca": 0.8, "golpes": 0 if i == 0 else 9, "slime": false}
		j.global_position = Jogo.mundo.no_chao(c, 0.05); j.velocity = Vector3.ZERO; j.rotation.y = -PI / 2; j.camera.guinada = 0.5; j.folego = 100.0
		await seg(0.4)
		if i == 0: _corta()
		_dizer(nomes[n])
		await acao("pular", 0.2); await seg(0.12); Input.action_press("atacar")
		var t := 0.0
		while j.estado != "cravar" and t < 2.5: await get_tree().physics_frame; t += 1.0 / 60.0
		Input.action_release("atacar"); await seg(1.7)

func c_v3() -> void:
	await comecar("gaia", 10.0)
	Jogo.ui.visible = false; Jogo.jogador.set_physics_process(false); Jogo.jogador.visible = false
	var cam := Camera3D.new(); add_child(cam); cam.fov = 55; cam.far = 260; cam.make_current()
	var voo := func(hora: float, t: String, a: Vector3, b: Vector3, para: Vector3, dur: float) -> void:
		Jogo.d.hora = hora
		await levar(b.x, b.z); cam.make_current(); await seg(0.5)
		if t == "Chão de Gaia": _corta()
		_dizer(t)
		var y := func(p: Vector3) -> Vector3: return p + Vector3(0, Jogo.mundo.altura(p.x, p.z), 0)
		for i in int(dur * 60.0):
			cam.look_at_from_position(y.call(a.lerp(b, i / (dur * 60.0))), y.call(para)); await get_tree().process_frame
	await voo.call(10.0, "Chão de Gaia", Vector3(37.5, 2.6, -15.2), Vector3(38.6, 2.1, -17.2), Vector3(42, 0.2, -24), 2.2)
	await voo.call(21.5, "Chão à noite", Vector3(4, 2.6, 25), Vector3(5.6, 2.1, 26.5), Vector3(14, 0, 34), 1.8)
	await voo.call(21.5, "Lua", Vector3(20, 2.0, 20), Vector3(20.5, 2.6, 21), Vector3(27, 9.0, 34), 1.6)
	var g: Node3D = Jogo.mundo.grutas[0]
	var v := func(p: Vector3) -> Vector3: return g.to_global(p) - Vector3(0, Jogo.mundo.altura(g.to_global(p).x, g.to_global(p).z), 0)
	await voo.call(21.5, "Cogumelo-do-Sonho", v.call(Vector3(1.6, 1.8, 4.6)), v.call(Vector3(0.6, 0.9, -1.4)), v.call(Vector3(0, 0.4, -4.2)), 2.4)
	Jogo.jogador.visible = true; Jogo.jogador.set_physics_process(true); Jogo.ui.visible = true
	var o := g.to_global(Vector3(0, 0, 12)); await levar(o.x, o.z, g.rotation.y)
	Jogo.jogador.camera.cam.make_current(); Jogo.dar("cogumelo_sonho", 1, true)
	_dizer("Comido cru"); Jogo.jogador.comer("cogumelo_sonho"); await seg(3.2)

func c_v4() -> void:
	await comecar("gaia", 21.0)
	var j: Jogador = Jogo.jogador
	var it := FabricaItem.novo_item("adaga", {"lamina": FabricaItem.parte_crua("adaga", "lamina", "dente_morcego"), "cabo": FabricaItem.parte_crua("adaga", "cabo", "couro_javali")})
	Jogo.d.itens.append(it); Jogo.equipar(it)
	await levar(-10, 40)
	for x: Node in get_tree().get_nodes_in_group("alvo"): x.queue_free()
	var m := Morcego.new(); Jogo.mundo.add_child(m)
	m.empoleirar(j.global_position + Vector3(0, 3.4, -7), 0.0); m.vida = 400.0
	var cam := Camera3D.new(); Jogo.mundo.add_child(cam); cam.fov = 52; cam.make_current()
	Jogo.ui.visible = false
	var foco := j.global_position + Vector3(0, 1.6, -3.0); var dist := 9.0
	cam.look_at_from_position(foco + Vector3(dist, 0.8, 1.0), foco)
	await seg(0.3); _corta()
	_dizer("Morcego gigante"); await seg(0.5); m.acordar()
	Jogo.d.vida = 30.0
	var bebeu := 0; var t := 0.0; var gosto := 0.0
	while t < 17.0 and gosto < 1.6:
		await get_tree().physics_frame
		t += 1.0 / 60.0
		if not is_instance_valid(m): break
		var d := m.global_position - j.global_position; var alto := d.y; d.y = 0.0
		var g := atan2(-d.x, -d.z)
		# De lado, para ver os dois; chega perto quando ele cai.
		foco = foco.lerp((j.global_position + m.global_position) * 0.5 + Vector3.UP * 0.7, 0.10)
		dist = lerpf(dist, 4.4 if m.modo == Morcego.M.CAIDO else clampf(m.global_position.distance_to(j.global_position) * 1.25, 6.0, 11.0), 0.05)
		cam.look_at_from_position(foco + Vector3(dist, 0.9, dist * 0.15), foco)
		if m.modo in [Morcego.M.RASANTE, Morcego.M.MERGULHO] and d.length() < 3.4 and bebeu == 0:
			j.rotation.y = g; Input.action_press("aparar"); _dizer("Aparar derruba")
		else: Input.action_release("aparar")
		if m.modo == Morcego.M.CAIDO:
			j.rotation.y = g
			if d.length() > 1.7: j.global_position += d.normalized() * 0.075
			elif int(t * 60.0) % 26 == 0:
				_dizer("Lâmina de dente bebe vida"); Jogo.d.vida = minf(Jogo.d.vida, 40.0); Input.action_press("atacar"); bebeu += 1
			else: Input.action_release("atacar")
		if bebeu > 3: gosto += 1.0 / 60.0
		if int(t * 60.0) % 60 == 0: print("%.0f %s dist %.1f alto %.1f vida %.0f bebeu %d" % [t, Morcego.M.keys()[m.modo], d.length(), alto, Jogo.d.vida, bebeu])

func morador(nid: String) -> Npc:
	for n: Npc in Jogo.mundo.find_children("*", "Npc", false, false): if n.id == nid: return n
	return null

func por_ali(nid: String, x: float, z: float) -> Npc:
	var n := morador(nid)
	n.fixo = Vector2(x, z); n.position = Jogo.mundo.no_chao(n.fixo); n.rotation.y = PI
	return n

## Reações dos moradores: vassoura, criança, comerciante, guarda.
func c_w1() -> void:
	await comecar("gaia", 10.0)
	Jogo.d.ouro = 300
	var j: Jogador = Jogo.jogador
	Jogo.equipar(item("adaga", "minerio_ferro"))
	for x: Node in get_tree().get_nodes_in_group("alvo"): x.queue_free()
	var cam := Camera3D.new(); Jogo.mundo.add_child(cam); cam.fov = 50; cam.make_current()
	Jogo.ui.visible = false
	var o := Vector2(41, -17)
	for q: Array in [["baltar", 70, 30], ["salvia", 72, 30], ["nilo", 74, 30], ["dora", 76, 30], ["petra", 70, 34], ["tico", 72, 34], ["dona_cora", 74, 34], ["marta", 76, 34]]: por_ali(q[0], q[1], q[2])
	var cenas: Array = [["marta", "Vassoura contra ferreiro", 6.5], ["tico", "Criança não luta: grita e corre", 3.6], ["dona_cora", "Comerciante fecha a loja", 4.2], ["baltar", "Mais velho pede ajuda; quem gosta dele vem", 5.5], ["petra", "Guarda responde com a lança", 7.0]]
	for c: Array in cenas:
		for nid: String in Dados.gente: 
			if morador(nid): morador(nid).reacao._acabar(); morador(nid).reacao._medo = 0.0; morador(nid).reacao._fala = 0.0; if nid != c[0] and not (c[0] == "baltar" and nid == "petra"): por_ali(nid, 70, 34)
		if c[0] == "baltar": por_ali("petra", o.x + 9, o.y - 4)
		var n := por_ali(c[0], o.x, o.y)
		Jogo.d.vida = Evolucao.vida_max()
		await levar(o.x, o.y + 1.5, 0.0)
		n.rotation.y = PI
		var foco := (n.global_position + j.global_position) * 0.5 + Vector3.UP * 1.0
		cam.look_at_from_position(foco + Vector3(4.6, 0.9, 1.6), foco)
		if not _grava: _corta()
		_dizer(c[1]); await seg(0.7)
		if quer("fotos"): await foto(c[0] + "_antes")
		await acao("atacar")
		var t := 0.0; var fotos := 0
		while t < float(c[2]):
			await get_tree().physics_frame
			t += 1.0 / 60.0
			var d := n.global_position - j.global_position; d.y = 0
			if n.reacao.modo in ["susto", "lutar"]: j.rotation.y = lerp_angle(j.rotation.y, atan2(-d.x, -d.z), 0.1)
			foco = foco.lerp(j.global_position.lerp(n.global_position, 0.5 if d.length() < 7.0 else 0.62) + Vector3.UP, 0.08)
			var longe := clampf(d.length() * 0.8, 4.6, 6.0)
			cam.look_at_from_position(foco + Vector3(longe, 0.9 + longe * 0.08, longe * 0.35), foco)
			if fotos < 3 and t > [0.35, 1.25, 2.6][fotos] and quer("fotos"): await foto(c[0] + str(fotos)); fotos += 1
		print(c[0], " modo ", n.reacao.modo, " relação ", Gente.relacao(c[0]), " vida ", Jogo.d.vida, " lições ", n.reacao.licoes, " dist ", n.global_position.distance_to(j.global_position))

## Passarinhos pousados, revoada e borboletas.
func c_w2() -> void:
	await comecar("gaia", 9.5)
	var j: Jogador = Jogo.jogador
	await levar(24, -4)
	var bs: Bichinhos = Jogo.mundo.find_children("*", "Bichinhos", false, false)[0]
	var o: Vector3 = Jogo.mundo.no_chao(Vector2(24, -10))
	bs._bandos[0][0] = o
	for a: Dictionary in bs.aves: if a.bando == 0: a.p = Jogo.mundo.no_chao(Vector2(o.x, o.z) + Vector2.from_angle(a.fase * 30.0) * (0.5 + a.fase)); a.k = 1.0
	for i in 6: bs.borb[i].p = o + Vector3(cos(i) * 1.4, 0.7 + 0.12 * i, 1.0 + sin(i) * 1.2); bs.borb[i].alvo = bs.borb[i].p
	Jogo.ui.visible = false
	var cam := Camera3D.new(); Jogo.mundo.add_child(cam); cam.fov = 40; cam.make_current()
	cam.look_at_from_position(o + Vector3(2.6, 0.8, 2.6), o + Vector3(0, 0.35, 0.3))
	await seg(0.3); _corta(); _dizer("Passarinhos ciscam"); await seg(0.4); await foto("pousado"); await seg(2.6)
	_dizer("Chegou perto: revoada")
	Input.action_press("mover_frente", 0.8)
	var t := 0.0; var f := 0
	while t < 3.2:
		await get_tree().process_frame; t += 1.0 / 60.0
		if t > 1.1: Input.action_release("mover_frente")
		var m := Vector3.ZERO; var n := 0
		for a: Dictionary in bs.aves: if a.bando == 0: m += a.p; n += 1
		cam.look_at(cam.global_position + (-cam.global_basis.z).lerp((m / n + Vector3.UP * 0.2 - cam.global_position).normalized(), 0.12), Vector3.UP)
		if f < 3 and t > [0.75, 1.15, 1.6][f]: await foto("voo%d" % f); f += 1
	Input.action_release("mover_frente")
	_dizer("Borboletas")
	for i in 7: bs.borb[i].p = o + Vector3(cos(i) * 1.2, 0.6 + 0.12 * i, 2.4 + sin(i)); bs.borb[i].alvo = bs.borb[i].p; bs.borb[i].voa = 1.0
	j.global_position = Jogo.mundo.no_chao(Vector2(o.x + 6, o.z + 8))
	cam.look_at_from_position(o + Vector3(1.8, 1.1, 4.8), o + Vector3(0, 0.8, 2.2)); await seg(0.5); await foto("borboletas"); await seg(3.4)

## Marcenaria: mesa, tela, corte e dado.
func c_m1() -> void:
	await comecar("gaia", 10.0)
	for m: String in ["madeira_carvalho", "fibra", "couro_javali", "minerio_ferro", "runa_brasa", "pena_dodo", "corrente", "presa_javali", "gema_lua", "madeira_prateada"]: Jogo.dar(m, 12, true)
	var casa: Node3D = Jogo.mundo.find_children("*", "ForjaCasa", true, false)[0]
	var c := casa.global_transform * (ForjaCasa.mesa()[0] as Vector3)
	if quer("mesa"):
		Jogo.ui.visible = false
		var cam := Camera3D.new(); Jogo.mundo.add_child(cam); cam.fov = 50; cam.make_current()
		cam.look_at_from_position(casa.global_transform * ((ForjaCasa.mesa()[0] as Vector3) + Vector3(1.6, 1.9, 4.6)), c + Vector3(0, 0.9, 0))
		await seg(0.5); await foto("mesa")
		cam.look_at_from_position(casa.global_transform * ((ForjaCasa.mesa()[0] as Vector3) + Vector3(5.5, 4.0, 13.0)), c + Vector3(3, 1.2, 0)); await seg(0.3); await foto("mesa_longe")
		Jogo.ui.visible = true; cam.queue_free()
	if quer("tela"):
		await seg(0.4)
		var t := TelaMarcenaria.new(); Jogo.ui.abrir(t); await seg(0.3); await foto("lista")
		t._abrir("arco_recurvo", Marcenaria.projetos().arco_recurvo); await seg(0.3); await foto("projeto")
		t._a_mao(); await seg(0.3)
		var mc: MesaDeCorte = t.get_child(-1)
		var quadros := 0
		while is_instance_valid(mc) and mc._i == 0:
			if mc._fim < 0.0: mc.cortar_ate(Vector2(mc._x + 0.05, mc._ideal[mini(int(mc._x * 64) + 1, 64)] + 5.0 * sin(quadros * 0.2)), 1.0 / 60.0)
			await get_tree().process_frame
			quadros += 1
			if quadros == 90: await foto("corte")
			if mc._fim > 0.25 and mc._fim < 0.27: await foto("corte_fim")
		while is_instance_valid(mc):
			if mc._fim < 0.0: mc.cortar_ate(Vector2(mc._x + 0.05, mc._ideal[mini(int(mc._x * 64) + 1, 64)]), 1.0 / 60.0)
			await get_tree().process_frame
		await seg(0.4); await foto("pronta")
		t._de_memoria(); await seg(0.8); await foto("dado_gira"); await seg(1.6); await foto("dado")

## Arco e besta na mão: puxar, mirar, soltar, rearmar.
func c_m2() -> void:
	await comecar("gaia", 10.0)
	var j: Jogador = Jogo.jogador
	for x: Node in get_tree().get_nodes_in_group("alvo"): x.queue_free()
	for q: Array in [["madeira_carvalho", 9], ["fibra", 9], ["couro_javali", 9], ["minerio_ferro", 9], ["pena_dodo", 9]]: Jogo.dar(q[0], q[1], true)
	var pj := Marcenaria.projetos()
	var fl: Dictionary = Marcenaria.montar(pj.flecha, {"ponta": "runa_brasa", "haste": "madeira_carvalho", "pena": "pena_dodo"}, 4).item
	Jogo.d.itens.append(fl); Jogo.equipar(fl)
	await levar(24, -4, 0.0)
	var cam := Camera3D.new(); Jogo.mundo.add_child(cam); cam.fov = 42
	for a: Array in [["arco_curto", "madeira_carvalho"], ["arco_recurvo", "presa_javali"], ["arco_longo", "madeira_prateada"], ["besta", "minerio_ferro"]]:
		if not quer(a[0]): continue
		var mats := {"bracos": a[1], "corda": "fibra"}
		if a[0] == "besta": mats.coronha = "madeira_carvalho"
		else: mats.empunhadura = "couro_javali"
		var it: Dictionary = Marcenaria.montar(pj[a[0]], mats, 4).item
		Jogo.d.itens.append(it); Jogo.equipar(it)
		if not _grava: Jogo.ui.visible = false
		var p := j.global_position + Vector3.UP * 1.05
		cam.make_current(); cam.look_at_from_position(p + Vector3(2.6, 0.5, -1.9), p)
		await seg(0.5); await foto(a[0] + "_parado")
		Input.action_press("atacar"); await seg(0.12); Input.action_release("atacar"); await seg(0.10); await foto(a[0] + "_rapido"); await seg(1.2)
		await foto(a[0] + "_depois")
		Input.action_press("atacar_forte"); await seg(0.9); await foto(a[0] + "_puxa")
		cam.look_at_from_position(p + Vector3(0.2, 0.6, 3.0), p); await foto(a[0] + "_costas")
		j.camera.cam.make_current(); Jogo.ui.visible = true; await seg(0.2); await foto(a[0] + "_mira")
		Input.action_release("atacar_forte"); await seg(0.07); await foto(a[0] + "_voa"); await seg(0.3); await foto(a[0] + "_rearma"); await seg(1.0)

func c_v5() -> void:
	await comecar("gaia", 8.0)
	Jogo.d.forja.fama = 30.0; Jogo.d.ouro = 600
	for m: String in ["minerio_ferro", "madeira_carvalho"]: Jogo.dar(m, 12, true)
	var d: Npc = null
	for n: Npc in Jogo.mundo.find_children("*", "Npc", false, false): if n.id == "dora": d = n
	await levar(d.position.x, d.position.z + 2.2)
	Jogo.ui.abrir_dialogo(d, d.def.falas[0]); await seg(0.4)
	_corta()
	_dizer("Contratar"); await seg(1.4); fechar()
	Contratos.contratar("dora")
	Jogo.ui.abrir_encomendas("dora")
	var t: TelaEncomenda = Jogo.ui.telas.get_child(-1)
	_dizer("Escolher a peça"); await seg(0.7)
	t.ped = {"modelo": {}, "cabo": "madeira_carvalho", "jeito": 1, "tipo": "espada", "mat": "minerio_ferro"}
	for p: String in ["tipo", "mat", "jeito"]: t._para(p); await seg(0.75)
	Encomendas.pedir("dora", "espada", "minerio_ferro", "madeira_carvalho", {}, 1); t._para(""); await seg(0.8); fechar()
	var c := Oficina.ponto(Vector3(0.6, 0, 6.0)); await levar(c.x, c.z, deg_to_rad(Oficina.GIRO))
	d.position = Jogo.mundo.no_chao(Vector2(Oficina.ponto(Vector3(-2.6, 0, 3.4)).x, Oficina.ponto(Vector3(-2.6, 0, 3.4)).z))
	var cam := Camera3D.new(); Jogo.mundo.add_child(cam); cam.fov = 48; cam.make_current()
	Jogo.ui.visible = false; Jogo.jogador.visible = false
	_dizer("Trabalha na bigorna")
	var pa := Oficina.ponto(Vector3(-3.6, 2.1, 6.0)); var pb := Oficina.ponto(Vector3(-2.7, 1.7, 1.9)); var o := Oficina.ponto(Vector3(-1.6, 0.95, 0.1))
	for i in 60 * 6: cam.look_at_from_position(pa.lerp(pb, smoothstep(0.1, 0.9, i / 360.0)), o); await get_tree().process_frame
	Jogo.d.hora = 18.5; Encomendas.andar(); await seg(0.6)
	Jogo.ui.visible = true; _dizer("Fim da tarde: a carta")
	if not Jogo.d.entregas.is_empty(): Jogo.ui.abrir_entrega(Jogo.d.entregas[0]); await seg(2.2)
	else: print("ERROR: sem entrega")

func c_v6() -> void:
	await comecar("gaia", 11.0)
	for m: String in ["minerio_ferro", "madeira_carvalho", "dente_morcego"]: Jogo.dar(m, 9, true)
	Jogo.d.uso.forja = 70.0
	Caderno.anotar("bicho", "morcego", "Morcego", false)
	Jogo.principal.abrir_forja(); await seg(1.0)
	var f: TelaForja = Jogo.principal._forja
	_corta()
	_dizer("Dica no canto, sem parar o ritmo")
	await seg(2.0)
	for i in 2: f._pegar("minerio_ferro")
	f._soltar_material(); f._ao_fogo(); f.s.temp = f.s.faixa.y - 0.02
	f._ir(TelaForja.F.BIGORNA); f._canto._folga = 99.0
	await tocar(f, func() -> bool: return f.s.golpes >= 12, mira_lamina(f), Callable(), 0)
	f.sair(); await seg(0.9)
	var t := TelaInventario.new(); Jogo.ui.abrir(t); t._mudar(4); await seg(0.3); t._dicas()
	_dizer("Rever no Diário"); await seg(1.8)

func c_morro() -> void:
	await comecar("gaia" if not "merc" in so else "mercurio", 10.0)
	var g: Node3D = Jogo.mundo.grutas[0]
	var v := func(a: Vector3) -> Vector3: return g.to_global(a) - Vector3(0, Jogo.mundo.altura(g.to_global(a).x, g.to_global(a).z), 0)
	so = PackedStringArray()
	await _vistas([["frente", v.call(Vector3(5, 3.0, 19)), v.call(Vector3(0, 2.4, 0))], ["lado", v.call(Vector3(-19, 3.4, 4)), v.call(Vector3(0, 2.4, 0))], ["tras", v.call(Vector3(6, 4.4, -20)), v.call(Vector3(0, 2.4, 0))]])

# Começo e fim dos três voos do vídeo, em foto: confere antes de gravar.
func c_voo() -> void:
	await comecar("gaia", 10.0)
	await _vistas([["dia_a", Vector3(37.5, 2.6, -15.2), Vector3(42, 0.2, -24)], ["dia_b", Vector3(38.6, 2.1, -17.2), Vector3(42, 0.2, -24)]])
	Jogo.d.hora = 21.5
	await _vistas([["noite_a", Vector3(4, 2.6, 25), Vector3(14, 0, 34)], ["noite_b", Vector3(5.6, 2.1, 26.5), Vector3(14, 0, 34)], ["lua_a", Vector3(20, 2.0, 20), Vector3(27, 9.0, 34)], ["lua_b", Vector3(20.5, 2.6, 21), Vector3(27, 9.0, 34)]])

# ---------------------------------------------------------------- prancha de aprovação da etapa 3
## Modelos prontos no nosso estilo, ao lado do player. Precisa de ELENCO=pasta com os arquivos.
func _boneco(ap: Dictionary, pos: Vector3, gui: float) -> ModeloHumano:
	var b := ModeloHumano.new(); add_child(b); b.montar(ap)
	if not ap.has("faixa") or not ap.get("jogador", false): Npc.preparar(b, ap)
	b.position = pos; b.rotation.y = gui
	b.animador.tempo = 2.0
	for q in 40: b.animar("parado", 0.0, 1 / 60.0)
	return b

func _por(n: Node3D, pos: Vector3, gui := 0.0, tam := 1.0) -> Node3D:
	add_child(n); n.scale = Vector3.ONE * tam; n.rotation.y = gui; n.position = pos
	return n

## Caixa do que se vê, medida nos ossos quando a malha tem pele.
func _caixa(n: Node3D) -> AABB:
	var c := AABB(); var pri := true
	for s: Skeleton3D in n.find_children("*", "Skeleton3D", true, false):
		for i in s.get_bone_count():
			var o := (s.global_transform * s.get_bone_global_pose(i)).origin
			c = AABB(o, Vector3.ZERO) if pri else c.expand(o); pri = false
	if not pri: return c
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		if not m.is_visible_in_tree(): continue
		var b := m.global_transform * m.get_aabb(); c = b if pri else c.merge(b); pri = false
	return c

## A interface nova inteira na mesma luz: HUD, roda, mapa, inventário e configurações, no toque e em tela larga de celular.
func c_hud() -> void:
	if not "estreita" in so: get_window().size = Vector2i(1600, 720)
	await comecar("gaia", 17.4)
	Acoes.trocar("toque")
	for q: Array in [["espada", "minerio_mercurio", 5], ["machado", "minerio_ferro", 2], ["picareta", "minerio_ferro", 3], ["arco", "madeira_prateada", 4], ["espadao", "minerio_ferro", 4], ["adaga", "garra_dodo", 5], ["lanca", "minerio_ferro", 1], ["espada_curta", "presa_javali", 3], ["cajado", "madeira_prateada", 4], ["machado", "minerio_mercurio", 5]]: item(q[0], q[1], q[2])
	Jogo.equipar(item("sandalias", "pena_dodo", 4)); Jogo.equipar(item("peitoral", "couro_javali", 3)); item("escudo", "minerio_ferro", 4)
	for k: String in Dados.materiais: Jogo.dar(k, 1 + k.length() % 9, true)
	Jogo.dar_consumivel("cura", 1, 3); Jogo.dar_consumivel("mana", 3, 2); Jogo.dar_consumivel("oleo_ardente", 2, 4); Jogo.dar_consumivel("bumerangue", 1); Jogo.dar_consumivel("glandula", 1, 2)
	Jogo.d.ouro = 1284
	var m := Minimapa.mascara("gaia")
	for y in 64: for x in 64: if Vector2(x - 34, y - 30).length() < 21 + 5 * sin(x * 0.7): m[y * 64 + x] = 255
	await levar(20, 16, 0.6)
	await seg(0.8)
	await foto("a_jogo")
	if quer("roda"):
		var b: Array = Jogo.ui.toque._botoes.filter(func(x: Array) -> bool: return x[0] == "itens")[0]
		dedo(0, b[1], true); await seg(0.6)
		var v := Vector2.from_angle(-0.5 * TAU / 8 - PI / 2) * 90.0
		arrasto(0, b[1] + v, v); await seg(0.5)
		await foto("b_roda")
		dedo(0, b[1] + v, false); await seg(0.8)
	if quer("mapa"):
		Jogo.ui.abrir_mapa(); await seg(0.5); await foto("c_mapa")
		var t: TelaMapa = Jogo.ui.telas.get_child(0); t.aproximar(0.55); await seg(0.3); await foto("c_mapa_perto")
		await fechar()
	if quer("bolsa"):
		var t: TelaInventario = Jogo.ui.abrir(TelaInventario.new())
		await seg(1.2); await foto("d_armas")
		t._detalhar(); await seg(0.3); await foto("d_detalhe")
		for i in [1, 2, 3, 4]: t._mudar(i); await seg(0.8); await foto("d_aba%d" % i)
		await fechar()
	if quer("opcoes"):
		var t: TelaOpcoes = Jogo.ui.abrir(TelaOpcoes.new()); await seg(0.3); t._mudar(2); await seg(0.3); await foto("e_opcoes"); await fechar()
		Jogo.ui.abrir(TelaPausa.new()); await seg(0.3); await foto("e_pausa"); await fechar()

## Bichos de Vênus no estúdio.
func c_af0() -> void:
	await comecar("gaia", 11.0)
	for q: Array in [["bichos", [["fofuo", "parado", 0], ["fofuo", "parado", 1], ["fofuo", "parado", 2], ["lebre", "parado", 0], ["cordeiro", "parado", 0], ["pomba", "parado", 0], ["pomba", "voar", 0], ["lebre", "ataque", 0]], 4, 1.5], ["macaco", [["bananarangue", "parado", 0], ["bananarangue", "ataque", 0], ["bananarangue", "salto", 0], ["bananarangue", "rir", 0], ["bananarangue", "aviso", 0], ["bananarangue", "morto", 0]], 3, 4.2]]:
		var l: Array = []
		for e: Array in q[1]:
			var d: Dictionary = Dados.mobs[e[0]].merged({"variacao": e[2]}, true)
			var m: ModeloBicho = ModeloPronto.new() if ModeloPronto.serve(d.modelo) else ModeloBicho.new()
			Jogo.mundo.add_child(m); m.montar(d); for i in 24: m._mover(e[1], 0.0, 1 / 60.0)
			var f := Node3D.new(); m.reparent(f, false); m.position.y = -float(d.altura) * 0.5; l.append(f); m.process_mode = Node.PROCESS_MODE_DISABLED
		await estudio(l, q[2], q[3], q[0], Vector3(0, 180 + 32, 0))

## Jardins de Afrodite: chegada, cidade, templo, lago, árvore gigante e uma murta de perto.
func c_af1() -> void:
	await comecar("venus", 15.5)
	for q: Array in [["chegada", 0, 58, 0.0], ["praca", 0, -8, 0.0], ["templo", -5, -36, 0.35], ["lago", -26, 26, -1.45 + PI], ["gigante", 38, -11, -PI / 2], ["campo", 14, 58, -0.9]]:
		await levar(q[1], q[2], q[3])
		await seg(0.8)
		await foto(q[0])

## Regras de Vênus jogando de verdade: Fofúo ri do ferro, Chipre amiga, amigo briga, armadura cura, par ajuda, macaco cai.
func c_af2() -> void:
	await comecar("venus", 11.0)
	var j: Jogador = Jogo.jogador
	var diz := func(nome: String, certo: bool, v: Variant = "") -> void: print("  %s %s %s" % ["ok" if certo else "FALHOU:", nome, v])
	for m: Node in get_tree().get_nodes_in_group("alvo"): if m is Mob and not m is Bananarangue: m.queue_free()
	await levar(-20, 40, 0.0)
	var f: Mob = Jogo.mundo.nascer("fofuo", j.global_position + Vector3(0, 0, -1.6))
	f.vida = 10.0
	await seg(0.3)
	f.levar_golpe({"dano": 8.0, "origem": j.global_position, "autor": j, "empurra": 2.0})
	diz.call("Fofúo cura com ferro", f.vida == 14.0, f.vida)
	await seg(0.12)
	await foto("fofuo_ri")
	var faca := FabricaItem.novo_item("espada_curta", {"lamina": FabricaItem.parte_crua("espada_curta", "lamina", "chipre")})
	Jogo.d.itens.append(faca); Jogo.equipar(faca)
	var g := j.montar_golpe(faca, 1.0, false)
	diz.call("golpe leva Chipre", float(g.chipre) > 0.0, g.chipre)
	f.levar_golpe(g)
	diz.call("virou amigo", f.amigo > 20.0 and not f.is_in_group("alvo"), f.amigo)
	await seg(0.5)
	await foto("amizade")
	var jv: Mob = Jogo.mundo.nascer("javali", j.global_position + Vector3(3.0, 0, -4.0))
	await seg(0.2)
	var antes := jv.vida
	g = j.montar_golpe(faca, 1.0, false)
	jv.levar_golpe(g)
	diz.call("Ares sente mais", antes - jv.vida > float(g.dano) * 1.5, [antes - jv.vida, g.dano])
	jv.vida = 40.0
	var bateu := false
	for i in 40:
		await seg(0.15)
		if not is_instance_valid(jv) or jv.vida < 39.0: bateu = true; break
	diz.call("amigo entrou na briga", bateu)
	await foto("amigo_briga")
	if is_instance_valid(jv): jv.queue_free()
	var peito := FabricaItem.novo_item("peitoral", {Dados.tipos.peitoral.partes[0].id: FabricaItem.parte_crua("peitoral", Dados.tipos.peitoral.partes[0].id, "chipre")})
	Jogo.d.itens.append(peito); Jogo.equipar(peito)
	Jogo.d.vida = 30.0
	jv = Jogo.mundo.nascer("javali", j.global_position + Vector3(0, 0, -3.0))
	j._bater_do_coracao(jv)
	diz.call("armadura curou", float(Jogo.d.vida) > 31.0, Jogo.d.vida)
	await seg(0.25)
	await foto("armadura")
	jv.queue_free()
	Jogo.dar("rosa_carmim", 3, true)
	Par.dar_flor("helena", "rosa_carmim"); Par.chamar("helena")
	var h: Npc = Jogo.mundo.find_children("*", "Npc", true, false).filter(func(n: Npc) -> bool: return n.id == "helena")[0]
	await seg(2.5)
	diz.call("par veio junto", h.global_position.distance_to(j.global_position) < 5.5, h.global_position.distance_to(j.global_position))
	await foto("par")
	Jogo.ui.abrir_dialogo(h, Par.def("helena").aceita); await seg(0.4)
	await foto("conversa")
	fechar()
	await levar(44, -10, -PI / 2)
	var mac: Bananarangue = Jogo.mundo.find_children("*", "Bananarangue", true, false)[0]
	await seg(1.4)
	await foto("macaco")
	antes = mac.vida
	mac.levar_golpe({"dano": 30.0, "origem": j.global_position, "autor": j, "empurra": 2.0})
	diz.call("de perto não pega", mac.vida == antes)
	await seg(1.3)
	await foto("macaco_joga")
	for i in 12:
		if not mac.vivo(): break
		mac.levar_golpe({"dano": 16.0, "naturezas": {}, "origem": j.global_position, "autor": j, "longe": true})
		await seg(0.2)
	diz.call("caiu", not mac.vivo())
	await seg(2.4)
	await foto("macaco_caiu")
	diz.call("projeto liberado", Jogo.d.marcas.has("bananarangue"))

## O dono da árvore velha: galho, provocação, banana no ar, salto e queda.
func c_af3() -> void:
	await comecar("venus", 14.0)
	var j: Jogador = Jogo.jogador
	Jogo.equipar(item("arco", "madeira_carvalho", 4)); Jogo.d.equipado.municao = ""
	Jogo.d.vida = 60.0
	await levar(42, -13, -PI / 2)
	var mac: Bananarangue = Jogo.mundo.find_children("*", "Bananarangue", true, false)[0]
	mac.galho = 3; mac.global_position = mac._lugar(3)
	await seg(0.3); await foto("a_galho")
	while mac.passo != Bananarangue.B.ARMAR: await seg(0.05)
	await seg(0.3); await foto("b_arma")
	while mac._fora < 1: await seg(0.02)
	await seg(0.35); await foto("c_joga")
	mac._saltar(); await seg(0.42); await foto("d_salta")
	mac._rir(true); await seg(0.5); await foto("e_ri")
	mac._ferir(999.0); await seg(1.4); await foto("f_caiu")
	# O bumerangue na mão e no ar.
	Jogo.equipar(item("bumerangue", "bananarangue", 4))
	await levar(30, 20, 2.6)
	j.camera.guinada = j.rotation.y + 2.6
	await seg(0.6); await foto("g_mao")
	var jv: Mob = Jogo.mundo.nascer("javali", j.global_position - j.global_basis.z * 7.0)
	await seg(0.2); j.camera.guinada = atan2(-(jv.position - j.position).x, -(jv.position - j.position).z)
	acao("atacar", 0.1); await seg(0.40); await foto("h_voa")
	await seg(1.2); print("  javali ", jv.vida if is_instance_valid(jv) else "caiu", " mão ", not j._arma_no_ar)

## Estúdio no céu: peças lado a lado na luz do jogo, de frente para a câmera.
func estudio(nos: Array, colunas: int, passo: float, nome: String, giro := Vector3.ZERO) -> void:
	var cam := Camera3D.new(); Jogo.mundo.add_child(cam); cam.fov = 30; cam.make_current()
	var base := Vector3(0, 90, 0); var linhas := ceili(nos.size() / float(colunas))
	var parede := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2.ONE * passo * colunas * 3.0
	var mt := StandardMaterial3D.new(); mt.albedo_color = Color("#3a3f4c"); mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; q.material = mt
	parede.mesh = q; Jogo.mundo.add_child(parede); parede.global_position = base + Vector3(0, 0, -passo * 1.6)
	var r: Array = [parede, cam]
	for i in nos.size():
		var n: Node3D = nos[i]; Jogo.mundo.add_child(n); r.append(n)
		n.global_position = base + Vector3((i % colunas - (colunas - 1) * 0.5) * passo, ((linhas - 1) * 0.5 - i / colunas) * passo, 0)
		if giro != Vector3.ZERO: n.rotation_degrees = giro
	cam.global_position = base + Vector3(0, 0, maxf(linhas, colunas * get_window().size.y / float(get_window().size.x)) * passo * 0.5 / tan(deg_to_rad(15)) * 1.04)
	Jogo.ui.visible = false
	await foto(nome)
	for n: Node in r: n.queue_free()

func peca(it: Dictionary, corda := true) -> Node3D:
	var f := Node3D.new(); var mi := MeshInstance3D.new(); f.add_child(mi)
	mi.mesh = ModeloArma.vitrine(it) if Dados.tipos[it.tipo].espaco != "arma" else ModeloArma.malha(it, corda)
	var cx := mi.mesh.get_aabb(); mi.position = -cx.get_center()
	mi.scale = Vector3.ONE * (1.0 / maxf(cx.size.x, maxf(cx.size.y, cx.size.z))); mi.position *= mi.scale.x
	return f

func c_pecas() -> void:
	await comecar("gaia", 11.0)
	var l: Array = []
	for q: Array in [["machado", "minerio_ferro", 2], ["machado", "minerio_mercurio", 5], ["picareta", "minerio_ferro", 3], ["arco", "madeira_carvalho", 3], ["besta", "minerio_ferro", 3], ["escudo", "minerio_ferro", 3], ["escudo", "madeira_carvalho", 2], ["peitoral", "couro_javali", 3], ["peitoral", "minerio_ferro", 4], ["sandalias", "pena_dodo", 4]]:
		l.append(peca(item(q[0], q[1], q[2])))
		l[-1].rotation_degrees.y = {"arco": 70.0, "escudo": 150.0, "peitoral": 155.0, "sandalias": -60.0, "besta": 0.0}.get(q[0], 25.0)
		if q[0] == "besta": l[-1].rotation_degrees = Vector3(25, 160, 0)
	await estudio(l, 5, 1.15, "a")
	for q: Array in [["escudo", 8], ["arco", 3], ["besta", 4], ["machado", 0]]:
		var it: Dictionary = Jogo.d.itens.filter(func(x: Dictionary) -> bool: return x.tipo == q[0])[0]
		Jogo.equipar(it)
	Jogo.d.equipado["peito"] = int(Jogo.d.itens.filter(func(x: Dictionary) -> bool: return x.tipo == "peitoral")[-1].uid)
	Jogo.equipamento_mudou.emit()
	await seg(0.3)
	var corpos: Array = []
	for t: String in ["machado", "arco", "besta", "picareta"]:
		var c := ModeloHumano.new(); corpos.append(c)
	var cam := Camera3D.new(); Jogo.mundo.add_child(cam); cam.fov = 34; cam.make_current()
	for i in 4:
		var c: ModeloHumano = corpos[i]; Jogo.mundo.add_child(c); c.montar(Jogo.d.aparencia)
		c.global_position = Jogo.mundo.no_chao(Vector2(16 + i * 1.5, 17)); c.rotation.y = [PI + 0.5, PI - 0.4, PI + 0.3, 0.4][i]
		var it: Dictionary = Jogo.d.itens.filter(func(x: Dictionary) -> bool: return x.tipo == ["machado", "arco", "besta", "picareta"][i])[0]
		var a := MeshInstance3D.new(); c.mao_d.add_child(a); a.mesh = ModeloArma.malha(it); a.transform = ModeloArma.assento(it)
		c.animador.assento = a.basis; c.animador.comp = a.mesh.get_aabb().end.y; c.animador.empunha = Jogador._empunhadura(it)
		Jogador.trajar(c, Jogo.equipado("escudo") if i in [0, 3] else {}, Jogo.equipado("peito") if i != 1 else {}, {})
		for k in 30: c.animar("parado", 0.0, 0.033)
	cam.look_at_from_position(corpos[0].global_position + Vector3(2.25, 1.35, 6.2), corpos[0].global_position + Vector3(2.25, 0.85, 0))
	await foto("b")

## Bichos prontos em todas as poses, no estúdio. so=mobs | so=espadas
func c_prontos() -> void:
	await comecar("gaia", 11.0)
	if quer("mobs"):
		var l: Array = []
		for q: Array in [["goblin", 0], ["javali", 0], ["slime", 0]]:
			for e: Array in [["parado", 0.0, 0.5], ["andar", 1.0, 0.7], ["andar", 5.0, 0.8], ["aviso", 0.0, 0.35], ["ataque", 6.0, 0.16], ["morto", 0.0, 1.4]]:
				var f := Node3D.new(); f.set_meta("pose", [q, e]); l.append(f)
		for f: Node3D in l:
			f.tree_entered.connect(func() -> void:
				var q: Array = f.get_meta("pose")[0]; var e: Array = f.get_meta("pose")[1]
				var m := ModeloPronto.new(); f.add_child(m); m.position.y = -0.7
				m.montar({"modelo": q[0], "escala": 1.0, "variacao": 1 if q[0] == "goblin" and e[1] == 1.0 else q[1]})
				if q[0] == "goblin": m.empunhar(Goblin.faca())
				if e[0] == "ataque": for i in 24: m.animar("aviso", 0.0, 1 / 60.0)
				for i in int(float(e[2]) * 60.0): m.animar(e[0], e[1], 1 / 60.0))
		await estudio(l, 6, 2.0, "mobs", Vector3(0, 180 + 38, 0))
	if quer("espadas"):
		var l: Array = []
		for n: String in ["sangue", "aurora", "sol", "meteoro", "gelo", "vazio", "lava", "nautilia"]:
			var f := Node3D.new(); var mi := MeshInstance3D.new(); f.add_child(mi); mi.mesh = Modelos.pegar("espada_%s.res" % n); mi.position.y = -0.5
			var luz: Resource = Modelos.pegar("espada_%s_luz.res" % n); var par := {"pintura": Modelos.pegar("espada_%s_tinta.res" % n), "ganho": 1.7 if n == "nautilia" else 1.0}
			if luz: par.acesa = luz; par.acende = 0.7
			mi.material_override = Modelos.tinta(par)
			for k in 11:
				var r := MeshInstance3D.new(); var bx := BoxMesh.new(); bx.size = Vector3(0.12 if k % 5 else 0.3, 0.004, 0.004); r.mesh = bx; f.add_child(r); r.position = Vector3(0, -0.5 + k * 0.1, 0.2)
			l.append(f)
		await estudio(l, 8, 1.1, "espadas")

## Lendas na mão do player, uma foto cada, e os golpes pesados. so=mao | so=golpe
func c_lendas() -> void:
	await comecar("gaia", 11.0)
	Jogo.ui.visible = false
	var cam := Camera3D.new(); Jogo.mundo.add_child(cam); cam.fov = 40
	await levar(-10, 40)
	for x: Node3D in get_tree().get_nodes_in_group("alvo"): x.queue_free()
	var j: Jogador = Jogo.jogador
	cam.make_current(); cam.look_at_from_position(j.global_position + Vector3(1.5, 1.4, -2.6), j.global_position + Vector3(0.1, 0.95, 0))
	for id: String in Lendas.TODAS:
		var it := Lendas.criar(id); Jogo.d.itens.append(it); Jogo.d.equipado["arma"] = it.uid; Jogo.equipamento_mudou.emit()
		await seg(0.5)
		if quer("mao"): cam.look_at_from_position(j.global_position + Vector3(1.5, 1.4, -2.6), j.global_position + Vector3(0.1, 0.95, 0)); await foto("mao_" + id)
		if quer("golpe") and id in ["meteoro", "vazio", "lava", "nautilia", "gelo", "aurora"]:
			var m: Mob = load("res://cenas/mob.tscn").instantiate(); Jogo.mundo.add_child(m); m.montar("javali", j.global_position - j.global_basis.z * 2.4); m.vida = 900.0
			cam.look_at_from_position(j.global_position + Vector3(4.6, 2.6, 3.0), j.global_position + Vector3(0, 0.8, -1.6))
			for k in 3 if id in ["gelo", "aurora"] else 1:
				if id in ["gelo", "aurora"]: await acao("atacar", 0.08); await seg(0.42)
				else: await acao("atacar_forte", 0.75)
			await seg(0.52 if id == "meteoro" else 0.30); await foto("golpe_" + id)
			await seg(1.5); m.queue_free()

## Catálogo criativo, página por página, e bichos criados na hora.
func c_criativo() -> void:
	Jogo.opcoes.criativo = true
	if quer("menu"):
		p._menu.slots(true); await seg(0.4); await foto("menu")
	p.comecar(12, "Teste", {}, true); await seg(1.4)
	Jogo.d.hora = 10.0
	var t := TelaCriativo.new()
	Jogo.ui.abrir(t); await seg(0.3)
	for i in 6:
		if not quer(str(i)): continue
		t._mudar(i); await seg(0.3)
		if i < 5: t._botoes[-6 if i == 4 else -3].grab_focus(); await seg(0.3)
		await foto("%d" % i)
	if quer("tipos"):
		t._mudar(0); t._tipo = "machado"; t.refazer(); await seg(0.3); t._botoes[-2].grab_focus(); await seg(0.4); await foto("machado")
	await fechar()
	if quer("nasce"):
		await levar(-10, 40)
		for id: String in ["javali", "slime", "dodo", "cobrinha"]: Criativo.criar_bicho(id, 1); await seg(0.1)
		Criativo.criar_bicho("morcego", 1); Criativo.criar_gente("tico")
		Jogo.jogador.camera.guinada = PI * 0.0
		await seg(0.6); await foto("nasce")
	SaveSistema.apagar(12)

# ---------------------------------------------------------------- sorte, goblin e vampiro
func _diz(nome: String, certo: bool, v: Variant = "") -> void: print("  %s %s %s" % ["ok" if certo else "FALHOU:", nome, v])

func _veste(tipo: String, mats: Dictionary, q := 3) -> Dictionary:
	var it := Criativo.pegar(Criativo.monta(tipo, mats, q))
	Jogo.equipar(it)
	return it

func _limpar_bichos() -> void:
	for m: Node in get_tree().get_nodes_in_group("alvo"): if m is Mob: m.queue_free()

## Desvio dos dois lados, pata de coelho e colar da sorte.
func c_ag1() -> void:
	await comecar("gaia", 10.0)
	var j: Jogador = Jogo.jogador
	_limpar_bichos()
	await levar(-14, 16, 0.6)
	var frente := -j.global_basis.z
	var c: Mob = Jogo.mundo.nascer("coelho", j.global_position + frente * 2.2)
	await seg(0.2)
	await foto("coelho")
	c.def = c.def.duplicate(); c.def.desvio = 0.5
	var fugiu := 0; var levou := 0
	for i in 60:
		c._t_desvio = 0.0; c.vida = 8.0
		var g := {"dano": 1.0, "naturezas": {}, "origem": j.global_position, "autor": j, "empurra": 0.0}
		c.levar_golpe(g)
		if g.get("errou", false): fugiu += 1
		else: levou += 1
	_diz("coelho desvia cerca de metade", fugiu > 18 and fugiu < 42, fugiu)
	var g2 := {"dano": 1.0, "naturezas": {}, "origem": j.global_position, "autor": j, "empurra": 0.0}
	c._t_desvio = 1.0; c.levar_golpe(g2)
	_diz("não desvia duas vezes seguidas", not g2.has("errou"))
	c.global_position = j.global_position + frente * 2.0
	for i in 40:
		var g := {"dano": 0.1, "naturezas": {}, "origem": j.global_position, "autor": j, "empurra": 0.0}
		c._t_desvio = 0.0; c.vida = 8.0; c.levar_golpe(g)
		if g.has("errou"): break
	await seg(0.09)
	await foto("coelho_desvia")
	c.levar_golpe({"dano": 99.0, "naturezas": {}, "origem": j.global_position, "autor": j, "critico": true})
	await seg(1.2)
	await foto("pata")
	await seg(1.5)
	_diz("pegou a pata", Jogo.qtd("pe_coelho") >= 1 or not Jogo.mundo.find_children("*", "Queda", false, false).is_empty())
	_veste("amuleto", {"base": "pe_coelho", "cordao": "corrente"}, 4)
	Jogo.d.uso["desvio"] = 999999.0
	var b: Mob = Jogo.mundo.nascer("javali", j.global_position + frente * 3.0)
	var desv := 0; var cheio: float = Jogo.d.vida
	for i in 60:
		j._t_desvio = 0.0; j._iframes = 0.0; j._ir("livre"); Jogo.d.vida = cheio
		if j.levar_golpe({"dano": 2.0, "origem": b.global_position, "autor": b, "empurra": 2.0}) == "esquivou": desv += 1
	_diz("jogador com sorte desvia até 40%", desv > 12 and desv < 36, desv)
	Jogo.d.vida = cheio
	j._ir("livre"); j._iframes = 0.0
	await levar(-14, 16, 0.6)
	b.global_position = j.global_position + frente * 1.8
	for i in 60:
		j._t_desvio = 0.0; j._iframes = 0.0; j._empurra = Vector3.ZERO; j._ir("livre")
		if j.levar_golpe({"dano": 0.1, "origem": b.global_position, "autor": b, "empurra": 0.0}) == "esquivou": break
	await seg(0.10)
	await foto("jogador_desvia")
	b.queue_free()
	await seg(0.6)

func _ao_meio(h: Node3D) -> Node3D:
	var p := Node3D.new(); p.add_child(h); h.position.y = -0.95; return p

## Elmo, capuz e colares no corpo, de frente e de lado.
func c_ag2() -> void:
	await comecar("gaia", 9.0)
	_limpar_bichos()
	var sorte := Criativo.monta("amuleto", {"base": "pe_coelho", "cordao": "corrente"}, 4)
	var vamp := Criativo.monta("amuleto", {"base": "dente_morcego", "pedra": "sangue_morcego", "cordao": "corrente"}, 4)
	var peito := Criativo.monta("peitoral", {"placas": "minerio_ferro"}, 4)
	var nos: Array[Node3D] = []
	for k: Array in [[{}, sorte, {}], [{}, vamp, {}], [Criativo.monta("elmo", {"casco": "minerio_ferro"}, 4), vamp, peito], [Criativo.monta("elmo", {"casco": "couro_javali"}, 3), vamp, {}]]:
		for giro: float in [PI, PI * 0.5]:
			var h := ModeloHumano.new()
			h.montar(Jogo.d.aparencia); Jogador.trajar(h, {}, k[2], {}, k[0], k[1]); h.rotation.y = giro
			nos.append(h)
	await estudio(nos.slice(0, 4).map(_ao_meio), 4, 1.9, "vestes"); await estudio(nos.slice(4).map(_ao_meio), 4, 1.9, "elmos")

## Goblin de noite: bate, foge com o saco, fica marcado e devolve.
func c_ag3() -> void:
	await comecar("gaia", 21.5)
	var j: Jogador = Jogo.jogador
	_limpar_bichos()
	await levar(-30, 18, 0.4)
	item("adaga", "minerio_ferro", 3); item("espada", "minerio_mercurio", 4)
	Jogo.dar("cristal", 6, true)
	var antes: int = Jogo.d.itens.size() + Jogo.d.materiais.size()
	var g: Goblin = Jogo.mundo.surgir_goblin(7.0, 11.0)
	_diz("goblin surgiu de noite", g != null)
	for i in 40:
		await seg(0.1)
		if g.estado == Mob.E.AVISO: break
	await seg(0.18)
	await foto("goblin_ataca")
	Jogo.d.vida = 2.0; j._iframes = 0.0; j._ir("livre"); j._t_desvio = 9.0
	j.levar_golpe({"dano": 30.0, "origem": g.global_position, "autor": g, "empurra": 2.0})
	_diz("roubou", Jogo.d.furtos.size() == 1 and not g.furto.is_empty(), Goblin.nomes(g.furto))
	await seg(0.35)
	await foto("goblin_rouba")
	await seg(3.6)
	_diz("acordou", not j.morto and is_instance_valid(g) and g.global_position.distance_to(g.casa) < 6.0, g.global_position.distance_to(g.casa))
	await foto("mapa_marca")
	Jogo.ui.abrir_mapa() if Jogo.ui.has_method("abrir_mapa") else null
	await seg(0.4); await foto("mapa_grande"); fechar()
	var alvo: Vector3 = g.global_position
	await levar(alvo.x + 2.6, alvo.z + 2.0, 0.0)
	j.camera.olhar_para(alvo) if j.camera.has_method("olhar_para") else null
	await seg(0.3)
	await foto("goblin_saco")
	for i in 30:
		if not g.vivo(): break
		g.levar_golpe({"dano": 6.0, "naturezas": {}, "origem": j.global_position, "autor": j, "empurra": 1.0})
		await seg(0.06)
	await seg(0.4)
	_diz("devolveu tudo", Jogo.d.furtos.is_empty() and Jogo.d.itens.any(func(i: Dictionary) -> bool: return i.get("lenda", "") == "goblin"), [antes, Jogo.d.itens.size() + Jogo.d.materiais.size()])
	await foto("goblin_cai")
	var faca: Dictionary = Jogo.d.itens.filter(func(i: Dictionary) -> bool: return i.get("lenda", "") == "goblin")[0]
	Jogo.equipar(faca)
	acao("atacar", 0.05)
	await seg(0.22)
	await foto("faca")
	Jogo.d.hora = 7.0
	var outro: Goblin = Jogo.mundo.nascer("goblin", j.global_position + Vector3(4, 0, 4))
	Jogo.mundo._goblins.append(outro)
	await seg(1.0)
	_diz("de manhã vai embora", outro._some)

## Vampiro: colar, sol, elmo, sombra, parede, morcego, beber, sede.
func c_ag4() -> void:
	await comecar("gaia", 22.0)
	var j: Jogador = Jogo.jogador
	_limpar_bichos()
	await levar(41, -17, 0.0)
	_veste("espada", {"lamina": "minerio_ferro"}, 4)
	_veste("amuleto", {"base": "dente_morcego", "pedra": "sangue_morcego", "cordao": "corrente"}, 4)
	_diz("virou vampiro", Vampiro.forte())
	await seg(0.35)
	await foto("transforma")
	morador("nilo").fixo = Vector2(47, -38.5); morador("nilo").global_position = Jogo.mundo.no_chao(Vector2(47, -38.5)); await levar(44.6, -25.5, -0.1)
	await seg(1.4)
	await foto("parede")
	_diz("ouve quem está atrás da parede", j.vampiro.ouvidos() > 0, j.vampiro._luzes.map(func(l: Node3D) -> Array: return [l.visible, l.global_position, j.camera.cam.unproject_position(l.global_position), morador("nilo").global_position]))
	pass
	await levar(26, -18, 0.6); acao("atacar", 0.05); await seg(0.20); await foto("ataque"); await seg(0.8)
	await levar(41, -17, 0.0)
	Jogo.d.vida = 20.0
	var gente := Gente.por_perto(j.global_position, 40.0).filter(func(n: Npc) -> bool: return Vampiro.pode_beber(n))
	_diz("tem gente de noite", not gente.is_empty(), gente.size())
	var n: Npc = gente[0]
	n.fixo = Vector2(44, -17.5); n.global_position = Jogo.mundo.no_chao(n.fixo)
	await seg(0.2)
	Jogo.ui.abrir_dialogo(n, "Pois não?"); await seg(0.3); await foto("opcao"); fechar()
	var rel := Gente.relacao(n.id); Jogo.d.sede = 1100.0
	j.vampiro.beber_de(n)
	await seg(0.95)
	await foto("bebe")
	await seg(1.1)
	_diz("bebeu: sede some, cura, relação cai", float(Jogo.d.sede) < 3.0 and float(Jogo.d.vida) > 40.0 and Gente.relacao(n.id) < rel - 10.0, [Jogo.d.sede, Jogo.d.vida, rel, Gente.relacao(n.id)])
	await foto("bebeu")
	_diz("criança não", not Vampiro.pode_beber(Gente.por_perto(j.global_position, 99.0).filter(func(x: Npc) -> bool: return x.reacao.tipo == "crianca")[0]) if Gente.por_perto(j.global_position, 99.0).any(func(x: Npc) -> bool: return x.reacao.tipo == "crianca") else true)

func c_ag5() -> void:
	await comecar("gaia", 22.0)
	var j: Jogador = Jogo.jogador
	_limpar_bichos()
	_veste("espada", {"lamina": "minerio_ferro"}, 4)
	_veste("amuleto", {"base": "dente_morcego", "pedra": "sangue_morcego", "cordao": "corrente"}, 4)
	await levar(-20, 10, 0.5)
	acao("habilidade", 0.05)
	await seg(0.3)
	_diz("virou morcego", j.estado == "morcego" and not j.modelo.visible, j.estado)
	Input.action_press("pular"); Input.action_press("mover_frente")
	await seg(1.0)
	Input.action_release("pular")
	await seg(0.4)
	await foto("morcego")
	var alto: float = j.global_position.y - Jogo.mundo.altura(j.global_position.x, j.global_position.z)
	_diz("voa alto e rápido", alto > 3.0 and Vector2(j.velocity.x, j.velocity.z).length() > 8.0, [alto, j.velocity])
	Input.action_release("mover_frente")
	acao("habilidade", 0.05); await seg(0.2)
	_diz("voltou", j.modelo.visible and j.vampiro.voando <= 0.0, j.estado)
	await seg(1.6)
	Jogo.d.hora = 12.0; Jogo.d.dia = 1; Jogo.d.vida = 55.0
	await levar(-10, 14, 0.5)
	await seg(2.2)
	await foto("sol")
	_diz("sol queima", j.vampiro.ao_sol > 1.0 and float(Jogo.d.vida) < 54.5, [j.vampiro.ao_sol, Jogo.d.vida])
	_veste("elmo", {"casco": "minerio_ferro"}, 4)
	await seg(1.2)
	var v: float = Jogo.d.vida
	await seg(0.8)
	_diz("elmo protege", is_equal_approx(v, float(Jogo.d.vida)) and j.vampiro.ao_sol <= 0.01, j.vampiro.ao_sol)
	await foto("elmo")
	Jogo.equipar(Jogo.equipado("cabeca"))
	var arv: NoColeta = get_tree().get_nodes_in_group("coleta").filter(func(a: NoColeta) -> bool: return a.def.get("forma", "") == "arvore")[0]
	await levar(arv.global_position.x + 1.1, arv.global_position.z, 0.0)
	await seg(0.8)
	_diz("sombra de árvore protege", not j.vampiro.no_sol())
	Jogo.d.sede = 1199.0; Jogo.d.vida = 50.0; Jogo.d.hora = 22.0
	await seg(3.4)
	_diz("sede morde", float(Jogo.d.vida) < 49.0, Jogo.d.vida)
	await foto("sede")
	for m: String in ["morcego", "slime", "cobrinha"]:
		Jogo.dar("frasco_vazio", 1, true)
		var b: Mob = Jogo.mundo.nascer(m, j.global_position + Vector3(2, 0, 2))
		b._ferir(999.0)
		_diz("frasco de " + m, Jogo.qtd(str(Dados.mobs[m].fluido)) == 1 and Jogo.qtd("frasco_vazio") == 0, Dados.mobs[m].fluido)

## A barraca da Circe e a loja dela.
func c_ag6() -> void:
	await comecar("gaia", 17.2)
	_limpar_bichos()
	await levar(46.6, -15.6, -2.4)
	await seg(0.8)
	await foto("circe")
	Jogo.d.ouro = 500
	Jogo.ui.abrir_loja("circe"); await seg(0.4)
	await foto("loja")
	fechar()
	Jogo.d.hora = 21.0
	await seg(0.6)
	await foto("circe_noite")

# ---------------------------------------------------------------- filmes da etapa 3, um por sistema
func _camera(fov := 46.0) -> Camera3D:
	var c := Camera3D.new(); Jogo.mundo.add_child(c); c.fov = fov; c.make_current()
	return c

## Câmera de cinema que acompanha alguém por t segundos, com atraso leve.
func _cena(c: Camera3D, quem: Node3D, de: Vector3, t: float, alto := 1.0, outro: Node3D = null) -> void:
	var foco := quem.global_position + Vector3.UP * alto
	for i in int(t * 60.0):
		if is_instance_valid(quem):
			var f := quem.global_position
			if is_instance_valid(outro): f = f.lerp(outro.global_position, 0.45)
			foco = foco.lerp(f + Vector3.UP * alto, 0.12 if i > 0 else 1.0)
		c.look_at_from_position(foco + de, foco)
		await get_tree().process_frame

func _ataca(vezes: int, pausa := 0.34) -> void:
	for i in vezes: await acao("atacar", 0.05); await seg(pausa)

## Modo criativo: catálogo, montagem, bichos na hora.
## Espera os retratos da tela ficarem prontos sem gastar filme (no celular levam perto de um segundo).
func _retratos() -> void:
	_pausa = true
	for i in 6: await get_tree().process_frame
	for i in 600:
		if not Retrato.ocupado(): break
		RenderingServer.render_loop_enabled = true
		await get_tree().process_frame
	_pausa = false

func c_x1() -> void:
	Jogo.opcoes.criativo = true
	p.comecar(12, "Teste", {}, true); await seg(1.4)
	Jogo.d.hora = 10.0
	await levar(-10, 40)
	var t := TelaCriativo.new(); Jogo.ui.abrir(t); await seg(0.8)
	_corta()
	_dizer("Catálogo: todas as peças do jogo"); await seg(1.0)
	for tipo: String in ["machado", "nome", "elmo"]: t._tipo = tipo; t.refazer(); await seg(0.3); t._botoes[-2].grab_focus(); await _retratos(); await seg(1.0)
	for q: Array in [[1, "Montar: material, qualidade e defeito"], [2, "Materiais e frascos"], [3, "Bichos e gente"], [4, "Hora, clima e estação"]]:
		t._mudar(q[0]); _dizer(q[1]); await _retratos(); await seg(0.9)
		t._botoes[-3].grab_focus(); await _retratos(); await seg(1.4)
	await fechar()
	_dizer("Criar na hora, onde a câmera olha")
	for id: String in ["slime", "javali", "dodo", "cobrinha", "goblin", "coelho", "fofuo"]: Criativo.criar_bicho(id, 1); await seg(0.45)
	await seg(1.2)
	SaveSistema.apagar(12)

## Interface: jogo, roda, mapa, bolsa, configurações.
func c_x2() -> void:
	await comecar("gaia", 17.4)
	Acoes.trocar("toque")
	_limpar_bichos()
	for q: Array in [["espada", "minerio_mercurio", 5], ["machado", "minerio_ferro", 2], ["picareta", "minerio_ferro", 3], ["arco", "madeira_prateada", 4], ["espadao", "minerio_ferro", 4]]: item(q[0], q[1], q[2])
	Jogo.equipar(item("peitoral", "couro_javali", 3)); item("escudo", "minerio_ferro", 4)
	for id: String in ["meteoro", "gelo"]: Jogo.d.itens.append(Lendas.criar(id))
	for k: String in Dados.materiais: Jogo.dar(k, 1 + k.length() % 9, true)
	Jogo.dar_consumivel("cura", 1, 3); Jogo.d.ouro = 1284
	var m := Minimapa.mascara("gaia")
	for y in 64: for x in 64: if Vector2(x - 34, y - 30).length() < 21 + 5 * sin(x * 0.7): m[y * 64 + x] = 255
	await levar(20, 16, 0.6); await seg(1.0)
	_corta()
	_dizer("Jogo, no toque")
	Input.action_press("mover_frente"); await seg(1.6); Input.action_release("mover_frente"); await seg(0.4)
	_dizer("Roda: segurar Itens, arrastar, soltar")
	var b: Array = Jogo.ui.toque._botoes.filter(func(x: Array) -> bool: return x[0] == "itens")[0]
	dedo(0, b[1], true); await seg(0.6)
	var v := Vector2.ZERO
	for i in 5:
		v = Vector2.from_angle(i * TAU / 8 - PI / 2) * 90.0
		arrasto(0, b[1] + v, v); await seg(0.42)
	dedo(0, b[1] + v, false); await seg(0.9)
	_dizer("Mapa: some a névoa por onde andou")
	Jogo.ui.abrir_mapa(); await seg(1.0)
	var mp: TelaMapa = Jogo.ui.telas.get_child(-1)
	for i in 24: mp.aproximar(0.975); await get_tree().process_frame; await get_tree().process_frame
	await seg(1.0); await fechar()
	_dizer("Inventário")
	var t: TelaInventario = Jogo.ui.abrir(TelaInventario.new()); await seg(1.4)
	t._detalhar(); await seg(1.0)
	for i in [1, 2, 3]: t._mudar(i); await seg(0.9)
	await fechar()
	_dizer("Configurações")
	var o: TelaOpcoes = Jogo.ui.abrir(TelaOpcoes.new()); await seg(0.7)
	for i in [1, 2]: o._mudar(i); await seg(0.9)

## Lâminas elementais na mão e no golpe forte.
func c_x3() -> void:
	await comecar("gaia", 16.6)
	Jogo.ui.visible = false; _limpar_bichos()
	await levar(-10, 40)
	var j: Jogador = Jogo.jogador
	var cam := _camera(44)
	var primeira := true; var lugar := 0
	for id: String in ["lava", "gelo", "meteoro", "aurora", "vazio", "nautilia"]:
		_pausa = not primeira
		_limpar_bichos()
		await levar(24.0, -4.0, 0.3); lugar += 1; await seg(4.4 if lugar == 2 else 0.1)
		var it := Lendas.criar(id); Jogo.d.itens.append(it); Jogo.d.equipado["arma"] = it.uid; Jogo.equipamento_mudou.emit()
		var m: Mob = Jogo.mundo.nascer("javali", j.global_position - j.global_basis.z * 2.8); m.vida = 900.0; m.process_mode = Node.PROCESS_MODE_DISABLED
		cam.look_at_from_position(j.global_position + j.global_basis.x * 4.2 + Vector3.UP * 1.9 + j.global_basis.z * 1.6, j.global_position - j.global_basis.z * 1.4 + Vector3.UP * 0.9)
		await seg(0.3)
		if primeira: _corta(); primeira = false
		_pausa = false
		_dizer(str(it.nome)); await seg(0.35)
		m.process_mode = Node.PROCESS_MODE_INHERIT
		if id in ["gelo", "aurora"]: await _ataca(3)
		else: await acao("atacar_forte", 0.75)
		await seg(1.1)

## Mesa de madeira, corte, dado, arco e besta.
func c_x4() -> void:
	await comecar("gaia", 10.0)
	_limpar_bichos()
	var j: Jogador = Jogo.jogador
	for m: String in ["madeira_carvalho", "fibra", "couro_javali", "minerio_ferro", "runa_brasa", "pena_dodo", "corrente", "presa_javali", "madeira_prateada", "pe_coelho"]: Jogo.dar(m, 12, true)
	var pj := Marcenaria.projetos()
	var t := TelaMarcenaria.new(); Jogo.ui.abrir(t); await seg(0.6)
	_corta(); _dizer("Mesa de madeira: cabo, arco, flecha e acessório"); await seg(1.2)
	t._abrir("arco_recurvo", pj.arco_recurvo); await seg(1.0)
	t._a_mao(); await seg(0.2); _dizer("Cortar no risco: o traço vira a qualidade")
	var mc: MesaDeCorte = t.get_child(-1); var n := 0
	while is_instance_valid(mc):
		if mc._fim < 0.0: mc.cortar_ate(Vector2(mc._x + 0.05, mc._ideal[mini(int(mc._x * 64) + 1, 64)] + 4.0 * sin(n * 0.2)), 1.0 / 60.0)
		n += 1; await get_tree().process_frame
	await seg(1.2)
	_dizer("Peça já aprendida: um dado de 20 decide"); t._de_memoria(); await seg(2.8)
	await fechar()
	var fl: Dictionary = Marcenaria.montar(pj.flecha, {"ponta": "runa_brasa", "haste": "madeira_carvalho", "pena": "pena_dodo"}, 4).item
	fl.quantos = 40; Jogo.d.itens.append(fl); Jogo.equipar(fl)
	await levar(24, -4, 0.0)
	for a: Array in [["arco_recurvo", "presa_javali", "Arco: segurar puxa a corda"], ["besta", "minerio_ferro", "Besta: solta e rearma"]]:
		var mats := {"bracos": a[1], "corda": "fibra"}
		if a[0] == "besta": mats.coronha = "madeira_carvalho"
		else: mats.empunhadura = "couro_javali"
		var it: Dictionary = Marcenaria.montar(pj[a[0]], mats, 4).item
		Jogo.d.itens.append(it); Jogo.equipar(it)
		Jogo.ui.visible = false
		var alvo: Mob = Jogo.mundo.nascer("javali", j.global_position - j.global_basis.z * 9.0); alvo.vida = 400.0
		var cam := _camera(42); var pp := j.global_position + Vector3.UP * 1.05
		cam.look_at_from_position(pp + Vector3(2.6, 0.5, -1.9), pp)
		_dizer(a[2]); await seg(0.5)
		Input.action_press("atacar_forte"); await seg(0.9)
		cam.queue_free(); j.camera.cam.make_current(); Jogo.ui.visible = true; await seg(0.4)
		Input.action_release("atacar_forte"); await seg(1.4)
		_limpar_bichos(); await levar(24, -4, 0.0)

## Vênus: passeio, Fofúo, Chipre, par.
func c_x5() -> void:
	await comecar("venus", 16.0)
	var j: Jogador = Jogo.jogador
	for m: Node in get_tree().get_nodes_in_group("alvo"): if m is Mob and m.def.get("modelo", "") != "fofuo": m.queue_free()
	Jogo.ui.visible = false
	var cam := _camera(55); await levar(0, 40)
	var a := Vector3(0, 9, 62); var z := Vector3(-3, 6, 4)
	for i in 10: cam.look_at_from_position(a, Vector3(0, 3, 10)); await get_tree().process_frame
	_corta(); _dizer("Jardins de Afrodite")
	for i in 300: cam.look_at_from_position(a.lerp(z, smoothstep(0.0, 1.0, i / 300.0)), Vector3(-2, 3.5, -30 + 40 * (1.0 - i / 300.0))); await get_tree().process_frame
	await levar(-20, 40, 0.0)
	var f: Mob = Jogo.mundo.nascer("fofuo", j.global_position + Vector3(0, 0, -1.7)); f.vida = 10.0
	Jogo.equipar(item("espada_curta", "minerio_ferro", 3)); await seg(0.3)
	_dizer("Fofúo ri do ferro: apanhar cura"); acao("atacar", 0.05); await _cena(cam, j, Vector3(2.6, 0.8, 2.3), 2.2, 0.8, f)
	var faca := FabricaItem.novo_item("espada_curta", {"lamina": FabricaItem.parte_crua("espada_curta", "lamina", "chipre")})
	Jogo.d.itens.append(faca); Jogo.equipar(faca)
	f.global_position = j.global_position - j.global_basis.z * 1.6
	_dizer("Com cobre de Chipre, vira amigo"); acao("atacar", 0.05); await _cena(cam, j, Vector3(2.6, 0.8, 2.3), 2.2, 0.8, f)
	var jv: Mob = Jogo.mundo.nascer("javali", j.global_position + Vector3(-3.0, 0, -4.0)); jv.vida = 60.0; jv._acordar_bravo(9.0)
	_dizer("E briga do seu lado"); await _cena(cam, j, Vector3(4.6, 1.8, 2.4), 3.4, 0.8, jv)
	_limpar_bichos()
	Jogo.dar("rosa_carmim", 3, true); Par.dar_flor("helena", "rosa_carmim"); Par.chamar("helena")
	var h := morador("helena"); h.global_position = Jogo.mundo.no_chao(Vector2(-18.4, 41))
	_dizer("Quem aceita sua flor vem junto"); await _cena(cam, j, Vector3(2.4, 0.5, -3.2), 2.2, 1.1, h)
	Jogo.ui.visible = true; Jogo.ui.abrir_dialogo(h, Par.def("helena").aceita); await seg(1.8)

## Macaco da árvore gigante e o bananarangue.
func c_x6() -> void:
	await comecar("venus", 14.0)
	var j: Jogador = Jogo.jogador
	Jogo.equipar(item("arco", "madeira_carvalho", 4)); Jogo.d.equipado.municao = ""; Jogo.d.vida = 60.0
	await levar(42, -13, -PI / 2)
	var mac: Bananarangue = Jogo.mundo.find_children("*", "Bananarangue", true, false)[0]
	Jogo.ui.visible = false; var cam := _camera(42); var frente := (j.global_position - mac.global_position) * Vector3(1, 0, 1); frente = frente.normalized() * 5.6 + Vector3(0, -0.6, 0) + frente.normalized().rotated(Vector3.UP, PI / 2) * 1.8
	mac.galho = 3; mac.global_position = mac._lugar(3); await seg(0.3)
	_corta(); _dizer("O dono da árvore velha joga e ri"); var n := 0
	while mac._fora < 1 and n < 400: n += 1; await _cena(cam, mac, frente, 0.02, 0.8)
	await _cena(cam, mac, frente, 1.6, 0.8)
	mac._saltar(); _dizer("Pula de galho. Só apanha de longe"); await _cena(cam, mac, frente * 1.25, 1.4, 0.8)
	mac._rir(true); await _cena(cam, mac, frente, 1.2, 0.8)
	for i in 5:
		if not mac.vivo(): break
		mac.levar_golpe({"dano": 20.0, "naturezas": {}, "origem": j.global_position, "autor": j, "longe": true}); await _cena(cam, mac, frente * 1.2, 0.35, 0.8)
	if mac.vivo(): mac._ferir(999.0)
	_dizer("Caiu: o projeto do bananarangue é seu"); await _cena(cam, mac, frente * 0.9 + Vector3.UP * 1.6, 2.2, 0.5)
	cam.queue_free(); j.camera.cam.make_current(); Jogo.ui.visible = true
	Jogo.equipar(item("bumerangue", "bananarangue", 4))
	_limpar_bichos()
	await levar(30, 20, 2.6); j.camera.guinada = j.rotation.y
	for i in 2: var m: Mob = Jogo.mundo.nascer("javali", j.global_position - j.global_basis.z * (6.0 + i) + j.global_basis.x * (i * 2.4 - 1.2)); m.vida = 90.0
	_dizer("Bananarangue: vai, bate e volta"); await seg(0.4)
	for i in 3: await acao("atacar", 0.08); await seg(1.5)

## Desvio, coelho e pé da sorte.
func c_x7() -> void:
	await comecar("gaia", 10.0)
	var j: Jogador = Jogo.jogador
	_limpar_bichos(); await levar(-14, 16, 0.6)
	Jogo.equipar(item("adaga", "minerio_ferro", 3))
	var cam := _camera(40)
	var c: Mob = Jogo.mundo.nascer("coelho", j.global_position - j.global_basis.z * 1.5); c.vida = 60.0
	c.def = c.def.duplicate(); c.def.desvio = 0.5; c.def.vel = 0.0
	await seg(0.2); Jogo.ui.visible = false
	_corta(); _dizer("Coelho: metade dos golpes passa no vazio")
	for i in 4:
		c.global_position = j.global_position - j.global_basis.z * 1.5
		acao("atacar", 0.05); await _cena(cam, j, j.global_basis.x * 3.4 + Vector3(0, 0.9, 0), 1.0, 0.75, c)
	c.vida = 0.5; c._t_desvio = 9.0; c.global_position = j.global_position - j.global_basis.z * 1.5
	_dizer("Sempre deixa a pata"); acao("atacar", 0.05); await _cena(cam, j, j.global_basis.x * 3.4 - j.global_basis.z * 0.8 + Vector3(0, 0.9, 0), 2.0, 0.6)
	_veste("amuleto", {"base": "pe_coelho", "cordao": "corrente"}, 4)
	j.rotation.y = PI * 0.15
	_dizer("Pata + corrente: colar da sorte"); await _cena(cam, j, -j.global_basis.z * 1.5 + j.global_basis.x * 0.7 + Vector3.UP * 0.15, 2.0, 1.28)
	Jogo.d.uso["desvio"] = 999999.0
	var b: Mob = Jogo.mundo.nascer("javali", j.global_position - j.global_basis.z * 2.0)
	_dizer("Com sorte, o corpo sai do caminho sozinho")
	for k in 3:
		j._ir("livre"); await seg(0.05)
		b.global_position = j.global_position - j.global_basis.z * 2.0
		for i in 80:
			j._t_desvio = 0.0; j._iframes = 0.0
			if j.levar_golpe({"dano": 0.02, "origem": b.global_position, "autor": b, "empurra": 0.0}) == "esquivou": break
			j._ir("livre")
		Jogo.d.vida = 60.0
		await _cena(cam, j, j.global_basis.x * 5.4 + Vector3(0, 1.0, 0), 1.1, 1.15, b)

## Goblin da noite: ataque, roubo, mapa, revanche, faca.
func c_x8() -> void:
	await comecar("gaia", 21.0)
	var j: Jogador = Jogo.jogador
	_limpar_bichos(); await levar(-22, 14, 0.4)
	item("adaga", "minerio_ferro", 3); item("espada", "minerio_mercurio", 4); Jogo.dar("cristal", 6, true)
	var m := Minimapa.mascara("gaia")
	for y in 64: for x in 64: if Vector2(x - 28, y - 34).length() < 14: m[y * 64 + x] = 255
	var g: Goblin = Jogo.mundo.nascer("goblin", Jogo.mundo.no_chao(Vector2(-22, 14) + Vector2(-2.6, -5.5))); g._acordar_bravo(30.0)
	var cam := _camera(44); Jogo.ui.visible = false
	_corta(); _dizer("De noite, em qualquer lugar"); await _cena(cam, j, Vector3(3.6, 1.1, 1.6), 3.4, 0.9, g)
	Jogo.d.vida = 1.0; j._iframes = 0.0; j._t_desvio = 9.0; j._ir("livre")
	g.global_position = j.global_position + Vector3(-0.9, 0, -0.7)
	j.levar_golpe({"dano": 30.0, "origem": g.global_position, "autor": g, "empurra": 1.0})
	_dizer("Matou, roubou, correu"); await _cena(cam, g, Vector3(3.4, 1.1, 2.2), 2.4, 0.8)
	j.camera.cam.make_current(); Jogo.ui.visible = true
	await seg(1.6)
	_dizer("O ladrão fica marcado no mapa"); Jogo.ui.abrir_mapa(); await seg(2.0); await fechar()
	var al := g.global_position
	await levar(al.x + 1.4, al.z + 1.6, atan2(1.4, 1.6))
	Jogo.ui.visible = false; cam.make_current(); g._t_desvio = 9.0; g.vida = 15.0
	_dizer("Matar o mesmo goblin devolve tudo")
	acao("atacar", 0.05); await _cena(cam, j, Vector3(2.8, 1.0, 1.4), 0.8, 0.8, g)
	if g.vivo(): g._ferir(999.0)
	await _cena(cam, j, Vector3(2.8, 1.0, 1.4), 2.0, 0.8, g)
	var faca := Lendas.criar("goblin"); Jogo.d.itens.append(faca); Jogo.equipar(faca)
	var jv: Mob = Jogo.mundo.nascer("javali", j.global_position - j.global_basis.z * 2.0); jv.vida = 300.0
	_dizer("Faca do goblin: cinco cortes e o bote")
	_ataca(5, 0.17); await _cena(cam, j, Vector3(3.2, 0.9, 1.2), 1.9, 0.9)
	jv.global_position = j.global_position - j.global_basis.z * 4.0
	acao("atacar_forte", 0.6); await _cena(cam, j, Vector3(3.8, 1.1, 1.4), 2.0, 0.9)

## Colar vampírico: transformar, bater, voar, ouvir, beber, queimar.
func c_x9() -> void:
	await comecar("gaia", 22.0)
	var j: Jogador = Jogo.jogador
	_limpar_bichos()
	_veste("espada", {"lamina": "minerio_ferro"}, 4)
	await levar(26, -18, 0.6)
	var cam := _camera(42); Jogo.ui.visible = false; await seg(0.3)
	_corta(); _dizer("Colar: presa, sangue de morcego e corrente")
	await _cena(cam, j, -j.global_basis.z * 2.0 + j.global_basis.x * 0.9 + Vector3.UP * 0.2, 0.8, 1.2)
	_veste("amuleto", {"base": "dente_morcego", "pedra": "sangue_morcego", "cordao": "corrente"}, 4)
	await _cena(cam, j, -j.global_basis.z * 2.0 + j.global_basis.x * 0.9 + Vector3.UP * 0.2, 2.2, 1.2)
	var jv: Mob = Jogo.mundo.nascer("javali", j.global_position - j.global_basis.z * 2.2); jv.vida = 900.0; jv.process_mode = Node.PROCESS_MODE_DISABLED
	_dizer("De noite: mais forte, golpe de garra"); _ataca(4, 0.26); await _cena(cam, j, j.global_basis.x * 3.4 + Vector3.UP * 0.9 + j.global_basis.z * 0.6, 2.4, 0.9)
	_limpar_bichos(); j.camera.cam.make_current(); Jogo.ui.visible = true
	_dizer("Vira morcego e voa"); await acao("habilidade", 0.05)
	Input.action_press("pular"); Input.action_press("mover_frente"); await seg(1.0); Input.action_release("pular"); await seg(1.4); Input.action_release("mover_frente")
	await acao("habilidade", 0.05); await seg(0.9)
	morador("nilo").fixo = Vector2(47, -38.5); morador("nilo").global_position = Jogo.mundo.no_chao(Vector2(47, -38.5))
	await levar(44.6, -25.5, -0.1); _dizer("Ouve o coração atrás da parede"); await seg(1.6)
	var n := morador("nilo"); n.fixo = Vector2(44, -17.5); n.global_position = Jogo.mundo.no_chao(n.fixo)
	await levar(41, -17, 0.0); Jogo.d.sede = 1100.0; Jogo.d.vida = 20.0
	_dizer("Sede: só passa bebendo de gente. Quem vê, lembra"); j.vampiro.beber_de(n)
	Jogo.ui.visible = false; cam.make_current(); await _cena(cam, j, Vector3(1.4, 0.6, 3.0), 3.4, 1.1, n)
	Jogo.ui.visible = true; j.camera.cam.make_current(); Jogo.d.hora = 12.0; Jogo.d.vida = 55.0
	await levar(-10, 14, 0.5); _dizer("De dia o Sol queima"); await seg(2.0)
	_veste("elmo", {"casco": "couro_javali"}, 3); _dizer("Capuz, elmo ou sombra seguram"); await seg(1.6)

## Poças no chão: lava, veneno e sombra.
func c_ag7() -> void:
	await comecar("gaia", 18.3)
	_limpar_bichos(); await levar(24, -4, 0.3); Jogo.ui.visible = false
	var o: Vector3 = Jogo.mundo.no_chao(Vector2(22, -10))
	var cam := _camera(44); cam.look_at_from_position(o + Vector3(1.0, 3.2, 6.4), o)
	Poca.criar(o + Vector3(-1.2, 0, 0), 2.1, 5.0, 1.0, Jogo.jogador)
	var b: Vector3 = Jogo.mundo.no_chao(Vector2(25, -9.5)); Poca.criar(b, 1.2, 4.0, 1.0, Jogo.jogador, {"veneno": 0.5}, Color("#7ac83a"))
	await seg(0.9); await foto("poca"); await seg(3.4); await foto("poca_fria")

## Quem pesa: esconde um tipo de coisa por vez e vê quanto cai.
func c_quem_pesa() -> void:
	await comecar("venus", 11.0)
	await levar(0, -8)
	Jogo.jogador.camera.guinada = PI
	await seg(0.5); await foto("peso")
	var conta := func() -> Array: return [Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)]
	var base: Array = conta.call()
	print("PESO tudo ", base)
	var g := {}
	for n: Node in Jogo.mundo.find_children("*", "GeometryInstance3D", true, false):
		var v := n as GeometryInstance3D
		if not v.is_visible_in_tree(): continue
		var p: Node = v
		while p.get_parent() != Jogo.mundo and p.get_parent().get_parent() != Jogo.mundo: p = p.get_parent()
		var nome := "%s/%s%s" % [p.get_parent().name.rstrip("0123456789@_"), p.name.rstrip("0123456789@_"), p.get_script().get_global_name() if p.get_script() else p.get_class()]
		var tri := 0
		var ma: Mesh = v.mesh if v is MeshInstance3D else v.multimesh.mesh if v is MultiMeshInstance3D and v.multimesh else null
		if ma:
			for s in ma.get_surface_count():
				if ma is ArrayMesh: var k: int = ma.surface_get_array_index_len(s); tri += (k if k > 0 else ma.surface_get_array_len(s)) / 3
		if v is MultiMeshInstance3D and v.multimesh: tri *= v.multimesh.visible_instance_count if v.multimesh.visible_instance_count >= 0 else v.multimesh.instance_count
		if not g.has(nome): g[nome] = [[], 0]
		g[nome][0].append(v); g[nome][1] += tri
	var nomes := g.keys(); nomes.sort_custom(func(a, b) -> bool: return g[a][1] > g[b][1])
	for nome: String in nomes.slice(0, 22):
		for v: GeometryInstance3D in g[nome][0]: v.layers = 0
		await foto("peso")
		var c: Array = conta.call()
		for v: GeometryInstance3D in g[nome][0]: v.layers = 1
		print("PESO %-44s malhas %4d  guardados %7d  tira %7d triângulos e %3d chamadas" % [nome, g[nome][0].size(), g[nome][1], base[0] - c[0], base[1] - c[1]])

## Troca de malha por distância: a 11 m (toda) e a 14 m (leve), com lente fechada para aparecer a diferença.
func c_longe() -> void:
	await comecar("venus", 11.0); _limpar_bichos(); await levar(-20, 40, 0.0)
	var j: Jogador = Jogo.jogador; var i := 0; Jogo.ui.visible = false
	for id: String in ["fofuo", "cordeiro", "lebre", "pomba", "javali", "goblin"]:
		var m: Mob = Jogo.mundo.nascer(id, j.global_position + Vector3(-5.0 + i * 2.0, 0, -1.5)); m.rotation.y = PI - 0.5; m.process_mode = PROCESS_MODE_DISABLED; i += 1
	for d: float in [11.0, 25.0]:
		var c := _camera(rad_to_deg(2.0 * atan(3.4 / d))); var f := j.global_position + Vector3(0, 0.7, -1.5)
		c.look_at_from_position(f + Vector3(0, 1.2, d), f); await seg(0.3); await foto("d%d" % int(d))

# ------------------------------------------------------------- etapa 4 (pedido 16)
## Uma peça por vez no corpo, de frente, lado e costas, lado a lado na mesma foto: três câmeras, uma luz.
const EQUIPO := {"peito_ferro": ["peitoral", "minerio_ferro"], "peito_couro": ["peitoral", "couro_javali"], "elmo": ["elmo", "minerio_ferro"], "capuz": ["elmo", "couro_javali"], "escudo": ["escudo", "minerio_ferro"], "escudo_mad": ["escudo", "madeira_carvalho"],
	"cajado": ["cajado", "madeira_carvalho"], "arco": ["arco", "madeira_carvalho"], "besta": ["besta", "madeira_carvalho"], "bota": ["sandalias", "couro_javali"]}
func _vestir_so(chave: String) -> void:
	for e: String in Jogo.d.equipado: Jogo.d.equipado[e] = -1
	for q: String in chave.split("+", false):
		var it := {}
		if EQUIPO.has(q): it = _um(EQUIPO[q][0], EQUIPO[q][1])
		else: it = _um(q, "minerio_ferro")
		Jogo.d.equipado[Dados.tipos[it.tipo].espaco] = int(it.uid)
	Jogo.equipamento_mudou.emit()

func _um(tipo: String, mat: String) -> Dictionary: return item(tipo, mat, 3)

## Três vistas do mesmo instante, coladas numa foto só.
func _tres(nome: String, centro := Vector3(0, 0.95, 0), dist := 2.5, lados := [0.0, 90.0, 180.0]) -> void:
	var j: Jogador = Jogo.jogador; var c := _camera(42.0); var fotos: Array[Image] = []
	for g: float in lados:
		var f := j.global_position + centro
		c.look_at_from_position(f + (Basis(Vector3.UP, j.rotation.y + deg_to_rad(g)) * Vector3(0.0, 0.18, -1.0)).normalized() * dist, f)
		await get_tree().process_frame; RenderingServer.force_draw(true)
		var im := get_viewport().get_texture().get_image(); im.convert(Image.FORMAT_RGB8)
		fotos.append(im.get_region(Rect2i(im.get_width() / 2 - 213, 0, 427, 720)))
	var o := Image.create(427 * fotos.size(), 720, false, Image.FORMAT_RGB8)
	for i in fotos.size(): o.blit_rect(fotos[i], Rect2i(0, 0, 427, 720), Vector2i(427 * i, 0))
	o.save_jpg("%s/%s_%s.jpg" % [saida, cenario, nome], 0.9)
	c.queue_free(); Jogo.jogador.camera.cam.make_current()

func c_eq0() -> void:
	await comecar("gaia", 10.0); _limpar_bichos(); await levar(-14, 16, 0.6); Jogo.ui.visible = false
	item("flecha", "minerio_ferro", 3); Jogo.d.itens[-1].municao = 40
	for k: String in ["peito_ferro+elmo+escudo+espada", "peito_couro+capuz+cajado", "arco", "besta", "machado+escudo_mad", "bota+adaga"]:
		if not so.is_empty() and not so.has(k.split("+")[0]): continue
		_vestir_so(k); Jogo.d.equipado.municao = _da_municao(); Jogo.equipamento_mudou.emit(); await seg(0.8); await _tres(k.replace("+", "_"))
		if k in ["arco", "besta"]:
			Input.action_press("aparar"); await seg(0.8); await _tres(k + "_mira")
			Input.action_press("atacar"); await seg(1.3); await _tres(k + "_puxa"); await _tres(k + "_puxa_perto", Vector3(0, 1.4, -0.2), 1.2, [40.0, 90.0, -70.0])
			Input.action_release("atacar"); await seg(0.12 if k == "arco" else 0.75); await _tres(k + "_solta"); Input.action_release("aparar"); await seg(0.6)
		if "escudo" in k:
			Input.action_press("aparar"); await seg(0.5); await _tres(k.split("+")[0] + "_apara", Vector3(0, 0.95, 0), 2.5, [0.0, 90.0, -45.0]); Input.action_release("aparar"); await seg(0.4)

func _da_municao() -> int:
	for q: Dictionary in Jogo.d.itens: if q.tipo == "flecha": return int(q.uid)
	return -1

## Cajados por material da cabeça, e as peças na bolsa.
func c_caj0() -> void:
	await comecar("gaia", 10.0); _limpar_bichos(); await levar(-14, 16, 0.6); Jogo.ui.visible = false
	for k: String in ["cogumelo", "flor_roxa", "gema_sol", "minerio_ferro"]:
		if not so.is_empty() and not so.has(k): continue
		_vestir_so("")
		var ps := {}
		for q: Array in [["nucleo", k], ["haste", "madeira_carvalho"], ["foco", "cobre"]]:
			ps[q[0]] = FabricaItem.parte_crua("cajado", q[0], q[1]); ps[q[0]].qualidade = 3; ps[q[0]].molde = FabricaItem.molde_ideal("cajado", q[0])
		var it := FabricaItem.novo_item("cajado", ps); Jogo.d.itens.append(it); Jogo.equipar(it)
		await seg(0.6); await _tres(k)

## Voo: flecha em árvore, pedra e chão, adaga reta e bumerangues em curva, com a câmera do lado.
func c_voo0() -> void:
	await comecar("gaia", 10.0); _limpar_bichos(); await levar(-14, 16, 0.6); Jogo.ui.visible = false
	var j := Jogo.jogador
	var arv: NoColeta; var ped: NoColeta
	for n: NoColeta in Jogo.mundo.get_tree().get_nodes_in_group("coleta"):
		if n.def.ferramenta == "machado" and (arv == null or n.global_position.distance_to(j.global_position) < arv.global_position.distance_to(j.global_position)): arv = n
		if n.def.ferramenta == "picareta" and (ped == null or n.global_position.distance_to(j.global_position) < ped.global_position.distance_to(j.global_position)): ped = n
	item("flecha", "minerio_ferro", 3); Jogo.d.itens[-1].municao = 40
	for caso: Array in [["arv", arv], ["pedra", ped]]:
		if not so.is_empty() and not so.has(caso[0]): continue
		_vestir_so("arco"); Jogo.d.equipado.municao = _da_municao(); Jogo.equipamento_mudou.emit()
		var alvo: NoColeta = caso[1]; var d := (j.global_position - alvo.global_position) * Vector3(1, 0, 1)
		j.global_position = alvo.global_position + d.normalized() * 6.5; j.global_position.y = Jogo.mundo.altura(j.global_position.x, j.global_position.z) + 0.1
		j.rotation.y = atan2(d.x, d.z); j.camera.guinada = j.rotation.y; j.camera.inclina = -0.05; await seg(0.5)
		Input.action_press("aparar"); await seg(0.8); foto("voo_%s_mira" % caso[0]); await seg(0.1)
		var antes := FlechaCravada._todas.size(); var mun := int(Jogo.equipado("municao").municao)
		for i in 3:
			Input.action_press("atacar"); await seg(0.8); Input.action_release("atacar"); await seg(0.7)
		foto("voo_%s_cravou" % caso[0]); await seg(0.1)
		var fincadas := FlechaCravada._todas.filter(func(x: Variant) -> bool: return is_instance_valid(x))
		print("  %s: cravadas %d munição %d->%d" % [caso[0], fincadas.size() - antes, mun, int(Jogo.equipado("municao").municao)])
		for f: FlechaCravada in fincadas: print("    a %.2f m do alvo, altura %.2f" % [Vector2(f.global_position.x - alvo.global_position.x, f.global_position.z - alvo.global_position.z).length(), f.global_position.y - alvo.global_position.y])
		Input.action_release("aparar"); await seg(0.6)
	await levar(-14, 16, 0.4)
	for t: String in ["adaga", "bume"]:
		if not so.is_empty() and not so.has(t): continue
		_vestir_so("")
		if t == "adaga": Jogo.equipar(item("adaga", "minerio_mercurio", 4))
		else:
			for m: String in ["minerio_ferro", "madeira_carvalho", "presa_javali", "bananarangue", "cobre", "minerio_mercurio"]: item("bumerangue", m, 3)
			Jogo.equipar(Jogo.d.itens[-1])
		await seg(0.5)
		var cv := _camera(50.0); cv.global_position = j.global_position + j.global_basis * Vector3(6.5, 3.2, 2.5); cv.look_at(j.global_position + j.global_basis * Vector3(0, 0.8, -4.5))
		if t == "adaga": j._habilidade()
		else: j._pesado = true; j._lancar_bumerangue(Jogo.equipado("arma"), 1.0); print("  no ar ", j._bumes.size(), " na mão ", j.bumes_na_mao().size())
		var linha := ""; var maior := 0.0
		for i in 16:
			var ps := Jogo.mundo.get_children().filter(func(x: Node) -> bool: return x is Projetil)
			if ps.is_empty(): linha += " fim"; break
			var v: Vector3 = j.global_basis.inverse() * ((ps[0] as Node3D).global_position - j.global_position); maior = maxf(maior, -v.z)
			linha += " (%.1f, %.1f, %.1f)" % [v.x, v.y, -v.z]
			if i < 15: foto("voo_%s_%d" % [t, i])
			await seg(0.12)
		print("  ", t, linha, " longe %.1f mão %s" % [maior, j._arma_malha.visible])

## Conjuntos em movimento: nada pode soltar, atravessar ou esticar.
const CONJ := {"metal": [["peitoral", "minerio_ferro"], ["elmo", "minerio_ferro"], ["sandalias", "minerio_ferro"], ["escudo", "minerio_ferro"], ["espada", "minerio_ferro"]],
	"pele": [["peitoral", "pele_javali"], ["elmo", "pele_javali"], ["sandalias", "pele_javali"], ["escudo", "presa_javali"], ["machado", "minerio_ferro"]],
	"manto": [["manto", "la_cordeiro"], ["elmo", "fibra"], ["sandalias", "couro_javali"], ["cajado", "madeira_carvalho"]],
	"couro": [["peitoral", "couro_javali"], ["elmo", "couro_javali"], ["sandalias", "couro_javali"], ["adaga", "minerio_ferro"]]}
func _conj(k: String) -> void:
	_vestir_so("")
	for q: Array in CONJ[k]: var it := item(q[0], q[1], 3); Jogo.d.equipado[Dados.tipos[it.tipo].espaco] = int(it.uid)
	Jogo.equipamento_mudou.emit()

func c_mov0() -> void:
	await comecar("gaia", 10.0); _limpar_bichos(); await levar(-14, 16, 0.6); Jogo.ui.visible = false
	for k: String in CONJ:
		if not so.is_empty() and not so.has(k): continue
		_conj(k); await seg(0.8); await _tres(k + "_1parado")
		Input.action_press("mover_frente"); Input.action_press("correr"); await seg(0.9); await _tres(k + "_2corre")
		Input.action_press("pular"); await seg(0.06); Input.action_release("pular"); await seg(0.28); await _tres(k + "_3pula"); await seg(0.6)
		Input.action_press("desviar"); await seg(0.05); Input.action_release("desviar"); await seg(0.24); await _tres(k + "_4rola")
		Input.action_release("mover_frente"); Input.action_release("correr"); await seg(0.8)
		Input.action_press("atacar"); await seg(0.05); Input.action_release("atacar"); await seg(0.12); await _tres(k + "_5bate"); await seg(0.8)

# ---------------------------------------------------------------- filmes da etapa 4A (rodam juntos, só com "filme")
func _filme_corpo(ks: Array, nomes: Array) -> void:
	await comecar("gaia", 10.0); _limpar_bichos(); Jogo.ui.visible = false
	var j: Jogador = Jogo.jogador
	for i in ks.size():
		await levar(-14, 16, 0.6); _conj(ks[i]); await seg(0.5)
		if i == 0: _corta()
		var c := _camera(44.0); _dizer(nomes[i])
		for a in 150:
			var g := a / 150.0 * TAU + 0.5; var f := j.global_position + Vector3.UP * 0.95
			c.look_at_from_position(f + Vector3(sin(g), 0.22, cos(g)) * 2.7, f); await get_tree().process_frame
		var de := j.global_basis * Vector3(2.2, 0.8, -2.6)
		_dizer("Andar, correr e pular")
		Input.action_press("mover_frente"); await _cena(c, j, de, 0.7); Input.action_press("correr"); await _cena(c, j, de, 1.0)
		acao("pular", 0.1); await _cena(c, j, de, 0.9)
		_dizer("Rolar"); acao("desviar", 0.05); await _cena(c, j, de, 0.7)
		Input.action_release("correr"); Input.action_release("mover_frente"); await _cena(c, j, de, 0.5)
		if not j.bracos.escudo: pass
		else:
			_dizer("Aparar: o escudo sobe na frente"); Input.action_press("aparar"); await _cena(c, j, de, 0.8); Input.action_release("aparar"); await _cena(c, j, de, 0.3)
		_dizer("Golpear"); _ataca(3, 0.30); await _cena(c, j, de, 1.7)

func c_a1() -> void: await _filme_corpo(["metal", "pele"], ["Peitoral, elmo, bota e escudo de metal", "Conjunto de pele e escudo de presa"])
func c_a2() -> void: await _filme_corpo(["manto", "couro"], ["Manto, capuz e cajado", "Couro, capuz e adaga"])

func _tiros(arma: String, mat: String, pontas: Array) -> void:
	var j: Jogador = Jogo.jogador
	_vestir_so(""); Jogo.equipar(item(arma, mat, 4)); Jogo.d.hora = 10.0
	for p: Array in pontas:
		var fl := FabricaItem.novo_item("flecha", {"ponta": FabricaItem.parte_crua("flecha", "ponta", p[0]), "haste": FabricaItem.parte_crua("flecha", "haste", "madeira_carvalho"), "pena": FabricaItem.parte_crua("flecha", "pena", "pena_dodo")})
		for q: String in fl.partes: fl.partes[q].molde = FabricaItem.molde_ideal("flecha", q)
		fl.municao = 20; Jogo.d.itens.append(fl); Jogo.d.equipado.municao = int(fl.uid); Jogo.equipamento_mudou.emit()
		if p.size() > 2:
			_limpar_bichos(); var m: Mob = Jogo.mundo.nascer(p[2], j.global_position - Vector3(sin(j.camera.guinada), 0, cos(j.camera.guinada)) * 8.0)
			m.vida = 400.0
			await seg(0.2); var v := m.global_position - j.global_position; j.camera.guinada = atan2(-v.x, -v.z) + 0.07; j.camera.inclina = -0.06
		_dizer(p[1])
		if not Input.is_action_pressed("aparar"): Input.action_press("aparar"); await seg(0.5)
		var de_lado: bool = p[1].contains("de lado") and is_instance_valid(_alvo_filme)
		if de_lado:
			var v := (_alvo_filme.global_position - j.global_position) * Vector3(1, 0, 1); var pe := v.normalized().cross(Vector3.UP); var meio := j.global_position + v * 0.52; Jogo.ui.visible = false
			var c := _camera(44.0); c.look_at_from_position(meio + pe * (6.6 if _alvo_filme.def.ferramenta == "picareta" else -6.6) + Vector3.UP * 1.5, meio + Vector3.UP * 0.8)
		Input.action_press("atacar"); await seg(0.85); Input.action_release("atacar"); await seg(1.0 if arma == "arco" else 1.35)
		if de_lado:
			var c2 := _camera(26.0); var q := _alvo_filme.global_position + Vector3.UP * 0.6; var v2 := (q - j.global_position) * Vector3(1, 0, 1)
			c2.look_at_from_position(q - v2.normalized() * 2.4 + v2.normalized().cross(Vector3.UP) * -2.6 + Vector3.UP * 0.9, q); await seg(1.1)
			j.camera.cam.make_current(); Jogo.ui.visible = true
	Input.action_release("aparar"); await seg(0.3)

var _alvo_filme: NoColeta
func _frente_de(ferr: String, dist: float) -> void:
	var j: Jogador = Jogo.jogador; var alvo: NoColeta
	for n: NoColeta in get_tree().get_nodes_in_group("coleta"):
		if n.def.ferramenta == ferr and (alvo == null or n.global_position.distance_to(j.global_position) < alvo.global_position.distance_to(j.global_position)): alvo = n
	_alvo_filme = alvo
	var d := ((j.global_position - alvo.global_position) * Vector3(1, 0, 1)).normalized()
	j.global_position = Jogo.mundo.no_chao(Vector2(alvo.global_position.x + d.x * dist, alvo.global_position.z + d.z * dist), 0.1)
	await seg(0.3)
	# mira com a câmera do ombro: aponta o meio da tela para o alvo
	Input.action_press("aparar"); await seg(0.6)
	for i in 40:
		var v := alvo.ponto_mira() - j.camera.cam.global_position; var f := -j.camera.cam.global_basis.z
		j.camera.guinada += angle_difference(atan2(-f.x, -f.z), atan2(-v.x, -v.z)) * 0.25; j.camera.inclina += (asin(v.normalized().y) - asin(f.y)) * 0.25
		await get_tree().process_frame

## Arco: pose de perto, árvore, pedra e bicho com pontas diferentes.
func c_a3() -> void:
	await comecar("gaia", 10.0); _limpar_bichos(); await levar(-14, 16, 0.6)
	var j: Jogador = Jogo.jogador
	_vestir_so("arco"); Jogo.d.equipado.municao = int(item("flecha", "minerio_ferro", 3).uid); Jogo.d.itens[-1].municao = 20; Jogo.equipamento_mudou.emit()
	Jogo.ui.visible = false; var c := _camera(40.0); var de := j.global_basis * Vector3(-2.1, 0.5, -1.5)
	_corta(); _dizer("Arco na mão esquerda"); await _cena(c, j, de, 0.8, 1.2); Input.action_press("aparar"); await _cena(c, j, de, 0.7, 1.2)
	_dizer("A direita puxa a corda até o rosto"); Input.action_press("atacar"); await _cena(c, j, de, 1.3, 1.2); Input.action_release("atacar"); await _cena(c, j, de, 0.7, 1.2)
	Input.action_release("aparar"); j.camera.cam.make_current(); Jogo.ui.visible = true
	await _frente_de("machado", 7.0); await _tiros("arco", "madeira_carvalho", [["minerio_ferro", "Mira livre: a flecha crava na árvore"], ["minerio_ferro", "O mesmo tiro, visto de lado"]])
	await _frente_de("picareta", 7.0); await _tiros("arco", "madeira_carvalho", [["minerio_ferro", "Na pedra ela quebra, visto de lado"]])
	await levar(-14, 16, 0.6); await _tiros("arco", "madeira_carvalho", [["runa_brasa", "Ponta de fogo", "javali"], ["cogumelo_sonho", "Ponta de cogumelo do sonho", "javali"], ["gosma", "Ponta de gosma: empurra", "slime"], ["minerio_mercurio", "Ponta de mercúrio", "javali"]])

func c_a4() -> void:
	await comecar("gaia", 10.0); _limpar_bichos(); await levar(-14, 16, 0.6)
	var j: Jogador = Jogo.jogador
	_vestir_so("besta"); Jogo.d.equipado.municao = int(item("flecha", "minerio_ferro", 3).uid); Jogo.d.itens[-1].municao = 20; Jogo.equipamento_mudou.emit()
	Jogo.ui.visible = false; var c := _camera(40.0); var de := j.global_basis * Vector3(-1.9, 0.6, -1.7)
	_corta(); _dizer("Besta nas duas mãos"); await _cena(c, j, de, 0.9, 1.2); Input.action_press("aparar"); await _cena(c, j, de, 0.7, 1.2)
	_dizer("Tiro, coice e recarga"); Input.action_press("atacar"); await _cena(c, j, de, 0.6, 1.2); Input.action_release("atacar"); await _cena(c, j, de, 1.7, 1.2)
	Input.action_release("aparar"); j.camera.cam.make_current(); Jogo.ui.visible = true
	await _frente_de("machado", 9.0); await _tiros("besta", "madeira_carvalho", [["minerio_ferro", "O virote sai rápido e reto"], ["minerio_ferro", "O virote, visto de lado"]])

## Adaga e bumerangue vistos de fora.
func c_a5() -> void:
	await comecar("gaia", 10.0); _limpar_bichos(); await levar(-14, 16, 0.6)
	var j: Jogador = Jogo.jogador; var c: Camera3D
	_vestir_so(""); _limpar_bichos(); Jogo.equipar(item("adaga", "minerio_mercurio", 4)); Jogo.ui.visible = false; await seg(0.4)
	c = _camera(46.0); c.look_at_from_position(j.global_position + j.global_basis * Vector3(4.6, 2.0, 1.0), j.global_position + j.global_basis * Vector3(0, 0.9, -3.6))
	var m: Mob = Jogo.mundo.nascer("javali", j.global_position - j.global_basis.z * 8.0); m.vida = 400.0
	_corta(); _dizer("Adaga: vai de ponta, reto, e volta para a mão"); await seg(0.3)
	j._habilidade(); await seg(1.4); j._habilidade(); await seg(1.4)
	_limpar_bichos(); c.fov = 60.0; c.look_at_from_position(j.global_position + j.global_basis * Vector3(1.6, 2.6, 3.2), j.global_position + j.global_basis * Vector3(0, 0.6, -4.5))
	for mt: String in ["minerio_ferro", "madeira_carvalho", "presa_javali", "cobre", "bananarangue"]: item("bumerangue", mt, 3)
	Jogo.equipar(Jogo.d.itens[-1]); for x: float in [-2.0, 2.5]: Jogo.mundo.nascer("slime", j.global_position - j.global_basis.z * 8.0 + j.global_basis.x * x).vida = 300.0
	_dizer("Bumerangue: gira, faz a curva larga e volta"); await seg(0.4); acao("atacar", 0.05); await seg(2.2)
	_dizer("Carregado: até cinco de uma vez"); Input.action_press("atacar"); await seg(1.1); Input.action_release("atacar"); await seg(3.0)

## Mede onde cada tiro mirado para: árvore e pedra, arco e besta.
func c_tir0() -> void:
	await comecar("gaia", 10.0); _limpar_bichos()
	var j: Jogador = Jogo.jogador
	for arma: String in ["arco", "besta"]:
		_vestir_so(""); Jogo.equipar(item(arma, "madeira_carvalho", 4))
		var fl := item("flecha", "minerio_ferro", 3); fl.municao = 60; Jogo.d.equipado.municao = int(fl.uid); Jogo.equipamento_mudou.emit()
		for f: String in ["machado", "picareta"]:
			await levar(-14, 16, 0.4); await _frente_de(f, 7.0)
			for i in 4:
				for x: Node in get_tree().get_nodes_in_group("flecha_cravada"): x.queue_free()
				Input.action_press("atacar"); await seg(0.8); Input.action_release("atacar")
				var t0 := Time.get_ticks_msec(); var p: Projetil = null
				while p == null and Time.get_ticks_msec() - t0 < 3000:
					await get_tree().process_frame
					for x: Node in Jogo.mundo.get_children() + get_tree().root.get_children() + Jogo.principal.get_children(): if x is Projetil: p = x
				if p == null: print("TIRO ", arma, " ", f, " não saiu"); continue
				var de := p.global_position; var ult := de; var col := ""
				while is_instance_valid(p) and not p.is_queued_for_deletion(): ult = p.global_position; col = str(p.get_meta("bateu", "")); await get_tree().process_frame
				print("TIRO %s %s saiu %s parou %s alvo %s dist do meio %.2f bateu %s" % [arma, f, de.snappedf(0.01), ult.snappedf(0.01), _alvo_filme.ponto_mira().snappedf(0.01), Vector2(ult.x - _alvo_filme.global_position.x, ult.z - _alvo_filme.global_position.z).length(), col])
				await seg(1.4)
				if i == 3: await foto("%s_%s" % [arma, f])
			Input.action_release("aparar"); await seg(0.3)

## Bolsa com as peças da etapa 4 e o botão Mirar no toque.
func c_bol0() -> void:
	await comecar("gaia", 10.0); _limpar_bichos(); await levar(-14, 16, 0.4)
	for k: String in ["couro", "manto", "pele", "metal"]: _conj(k)
	for q: Array in [["arco", "madeira_carvalho"], ["besta", "madeira_carvalho"], ["cajado", "cogumelo"], ["escudo", "minerio_ferro"], ["bumerangue", "minerio_ferro"]]: item(q[0], q[1], 4)
	_da_municao()
	Jogo.equipamento_mudou.emit(); await seg(0.4)
	Jogo.ui.abrir(TelaInventario.new()); await seg(1.4); await foto("bolsa")
	var t := TelaInventario.new(); Jogo.ui.abrir(t); await seg(0.2)
	for tp: String in ["arco", "cajado", "elmo"]:
		var it: Dictionary = Jogo.d.itens.filter(func(x: Dictionary) -> bool: return x.tipo == tp)[-1]
		for q: PalcoAprendiz in t.find_children("*", "PalcoAprendiz", true, false): q.segurar(it); q._giro = 2.6 if tp == "arco" else 0.0
		await seg(0.5); await foto("palco_" + tp)
	for x: Node in Jogo.ui.find_children("*", "TelaInventario", true, false): x.queue_free()
	await seg(0.4)
	Jogo.equipar(item("arco", "madeira_carvalho", 4)); Acoes.trocar("toque"); await seg(0.4)
	await foto("toque")
	Input.action_press("aparar"); await seg(0.8); await foto("toque_mira"); Input.action_release("aparar")

func c_bot0() -> void:
	await comecar("gaia", 10.0); _limpar_bichos(); await levar(-14, 16, 0.4)
	item("escudo", "minerio_ferro", 4); Jogo.equipar(Jogo.d.itens[-1]); _da_municao()
	Jogo.equipar(item("arco", "madeira_carvalho", 4)); Acoes.trocar("toque"); await seg(0.4)
	await foto("a_toque")
	Input.action_press("aparar"); await seg(0.8); await foto("b_mira"); Input.action_release("aparar")

## De perto: a flecha na casca e na pedra, com arco e besta.
func c_cas0() -> void:
	await comecar("gaia", 10.0); _limpar_bichos(); Jogo.ui.visible = false
	var j: Jogador = Jogo.jogador
	for arma: String in ["arco", "besta"]:
		_vestir_so(""); Jogo.equipar(item(arma, "madeira_carvalho", 4))
		var fl := item("flecha", "minerio_ferro", 3); fl.municao = 60; Jogo.d.equipado.municao = int(fl.uid); Jogo.equipamento_mudou.emit()
		for f: String in ["machado", "picareta"]:
			await levar(-14, 16, 0.4); await _frente_de(f, 7.0)
			for i in 3: Input.action_press("atacar"); await seg(0.8); Input.action_release("atacar"); await seg(1.4)
			var q := _alvo_filme.global_position + Vector3.UP * 0.5; var v := ((q - j.global_position) * Vector3(1, 0, 1)).normalized(); var l := v.cross(Vector3.UP)
			var c := _camera(30.0); c.look_at_from_position(q - v * 1.8 - l * 2.4 + Vector3.UP * 0.8, q - v * 0.3); await seg(0.3); await foto("%s_%s" % [arma, f])
			j.camera.cam.make_current(); Input.action_release("aparar"); await seg(0.3)

## Só os tiros que cravam: árvore, pedra e virote.
func c_a7() -> void:
	await comecar("gaia", 10.0); _limpar_bichos(); await levar(-14, 16, 0.4)
	_vestir_so("arco"); await _frente_de("machado", 7.0); _corta()
	await _tiros("arco", "madeira_carvalho", [["minerio_ferro", "Mira livre: a flecha crava na árvore"], ["minerio_ferro", "O mesmo tiro, visto de lado"]])
	await _frente_de("picareta", 6.0); await _tiros("arco", "madeira_carvalho", [["minerio_ferro", "Na pedra: crava ou quebra, visto de lado"]])
	await levar(-14, 16, 0.3); await _frente_de("machado", 7.0); await _tiros("besta", "madeira_carvalho", [["minerio_ferro", "Virote, visto de lado"]])

## Quanto pesa o aprendiz equipado, no mesmo ângulo.
func _mede(n: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 3: await get_tree().process_frame
	medir(n); RenderingServer.render_loop_enabled = false

func c_peq0() -> void:
	await comecar("gaia", 10.0); _limpar_bichos(); await levar(-14, 16, 0.3)
	_vestir_so(""); await seg(0.3); await _mede("sem equipamento")
	for k: String in ["metal", "pele", "manto"]: _vestir_so(""); _conj(k); await seg(0.3); await _mede("conjunto " + k)
	_da_municao(); Jogo.equipar(item("arco", "madeira_carvalho", 4)); await seg(0.3); await _mede("manto + arco")
	for i in 14:
		var p := Projetil.criar(CordaDoArco.malha_flecha(Color.GRAY), Jogo.jogador.global_position + Vector3(i * 0.3 - 2.0, 1.0, -4), Vector3.FORWARD); p.modo = "flecha"; FlechaCravada.criar(p, Jogo.mundo, false); p.queue_free()
	await seg(0.1); await _mede("mais 14 flechas cravadas")

## Bumerangue só depois do macaco, e o macaco só cai de longe.
func c_mac0() -> void:
	await comecar("venus", 10.0); await levar(44, -10, -PI / 2)
	var tem := func() -> String: return "consumíveis %s, bumerangues na bolsa %d, projeto %s" % [Jogo.d.consumiveis, Jogo.d.itens.filter(func(x: Dictionary) -> bool: return x.tipo == "bumerangue").size(), Jogo.d.marcas.has("bananarangue")]
	print("MAC começo: ", tem.call())
	var mac: Bananarangue = Jogo.mundo.find_children("*", "Bananarangue", true, false)[0]
	await seg(1.0); var v := mac.vida
	mac.levar_golpe({"dano": 30.0, "origem": Jogo.jogador.global_position, "autor": Jogo.jogador, "empurra": 2.0}); print("MAC golpe de perto tirou ", v - mac.vida)
	for i in 14:
		if not mac.vivo(): break
		mac.levar_golpe({"dano": 16.0, "naturezas": {}, "origem": Jogo.jogador.global_position, "autor": Jogo.jogador, "longe": true}); await seg(0.2)
	await seg(2.4); print("MAC caiu ", not mac.vivo(), "; ", tem.call())

func c_a8() -> void: await _filme_corpo(["metal"], ["Peitoral, elmo, bota e escudo de metal"])
func c_a9() -> void: await _filme_corpo(["pele"], ["Conjunto de pele e escudo de presa"])
func c_b1() -> void: await _filme_corpo(["couro"], ["Couro, capuz e adaga"])

## Conjunto de ferro de perto: parado, quatro lados, e detalhe de cabeça, tronco e perna. so=nu mostra o corpo.
func c_fer0() -> void:
	await comecar("gaia", 10.0); _limpar_bichos(); await levar(-14, 16, 0.6); Jogo.ui.visible = false
	_conj("metal"); 
	if so.has("nu"): _vestir_so("")
	if so.has("nu") or so.has("semesc"): Jogo.d.equipado.escudo = 0; Jogo.equipamento_mudou.emit()
	await seg(0.8)
	var j: Jogador = Jogo.jogador; var c := _camera(30.0)
	RenderingServer.render_loop_enabled = true
	for v: Array in [["a", 0.35, 0.0, 3.6], ["b", 1.57, 0.0, 3.6], ["c", 3.14, 0.0, 3.6], ["d", -1.2, 0.0, 3.6], ["e", 0.35, 0.62, 1.25], ["f", 0.35, 0.25, 1.7], ["g", 0.35, -0.60, 1.9], ["h", 2.2, 0.35, 1.9]]:
		var f := j.global_position + Vector3.UP * (0.95 + float(v[2])); var d := j.global_basis * Vector3(sin(v[1]), 0.10, -cos(v[1]))
		c.look_at_from_position(f + d * float(v[3]), f); await get_tree().process_frame; await foto(v[0])

## Pose do arco: mirando, puxado e solto, frente, lado do arco, costas e lado da mão. so=metal veste a armadura.
func c_arc0() -> void:
	await comecar("gaia", 10.0); _limpar_bichos(); await levar(-14, 16, 0.6); Jogo.ui.visible = false
	_vestir_so(""); if so.has("metal"): _conj("metal")
	Jogo.equipar(item("arco", "madeira_carvalho", 3)); item("flecha", "minerio_ferro", 3); Jogo.d.itens[-1].municao = 40; Jogo.d.equipado.municao = int(Jogo.d.itens[-1].uid); Jogo.equipamento_mudou.emit(); await seg(0.5)
	var L := [0.0, 90.0, 180.0, -90.0]; var c := Vector3(0, 0.98, 0)
	Input.action_press("aparar"); await seg(1.0); await _tres("1mira", c, 2.7, L)
	Input.action_press("atacar"); await seg(1.4); print("alcance do braço do arco ", Jogo.jogador.bracos.alcance); await _tres("2puxa", c, 2.7, L); await _tres("3perto", Vector3(0, 1.45, 0), 1.35, [25.0, 90.0, -60.0, -90.0])
	Jogo.jogador.camera.inclina = 0.45; await seg(0.5); await _tres("4cima", c, 2.7, L)
	Input.action_release("atacar"); Input.action_release("aparar"); await seg(0.5); Jogo.jogador.camera.inclina = 0.0
	Jogo.equipar(item("besta", "madeira_carvalho", 3)); await seg(0.8); Input.action_press("aparar"); await seg(1.0); await _tres("5besta", c, 2.7, L)

## A faca de perto: na mão e solta, dos dois lados, de fio e de pomo.
func c_fac0() -> void:
	await comecar("gaia", 10.0); _limpar_bichos(); await levar(-14, 16, 0.6); Jogo.ui.visible = false; _vestir_so("")
	var l := []
	for q: Array in [["minerio_ferro", 1], ["minerio_ferro", 4], ["garra_dodo", 3], ["minerio_mercurio", 5]]: l.append(item("adaga", q[0], q[1]))
	Jogo.equipar(l[0]); await seg(0.6); await _tres("mao", Vector3(0.12, 0.92, -0.1), 1.0, [20.0, -60.0, -90.0])
	var pe := Jogo.jogador.global_position + Vector3(0, 1.3, 0); var x := 0.0
	for it: Dictionary in l:
		for g: float in [0.0, 60.0]:
			var mi := MeshInstance3D.new(); mi.mesh = ModeloArma.malha(it); add_child(mi); mi.material_override = Jogo.jogador.arma_no.material_override if Jogo.jogador.get("arma_no") else null
			mi.global_position = pe + Vector3(-0.42 + x, 0, 1.6); mi.rotation_degrees = Vector3(0, g, 0); x += 0.12
			print("faca tri ", mi.mesh.surface_get_array_len(0) / 3)
	await _tres("solta", Vector3(0, 1.45, 1.6), 1.25, [180.0])

## Filme da pose do arco: ergue, puxa e solta, de frente, do lado, de costas e do lado da mão.
func c_b2() -> void:
	await comecar("gaia", 10.0); _limpar_bichos(); await levar(-14, 16, 0.6); Jogo.ui.visible = false
	_vestir_so(""); Jogo.equipar(item("arco", "madeira_carvalho", 3)); item("flecha", "minerio_ferro", 3); Jogo.d.itens[-1].municao = 40; Jogo.d.equipado.municao = int(Jogo.d.itens[-1].uid); Jogo.equipamento_mudou.emit(); await seg(0.6)
	var c := _camera(38.0); _corta()
	for v: Array in [["Arco, de frente", 0.30], ["Arco, de lado", PI / 2], ["Arco, de costas", PI - 0.25], ["Arco, lado da mão que puxa", -PI / 2]]:
		_dizer(v[0]); var d: Vector3 = Basis(Vector3.UP, Jogo.jogador.rotation.y + float(v[1])) * Vector3(0, 0.12, -3.1)
		Input.action_press("aparar"); await _cena(c, Jogo.jogador, d, 0.8); Input.action_press("atacar"); await _cena(c, Jogo.jogador, d, 1.5); Input.action_release("atacar"); await _cena(c, Jogo.jogador, d, 0.7); Input.action_release("aparar"); await _cena(c, Jogo.jogador, d, 0.5)
	_vestir_so(""); _conj("metal"); Jogo.equipar(Jogo.d.itens.filter(func(x: Dictionary) -> bool: return x.tipo == "arco")[0]); Jogo.equipamento_mudou.emit(); await seg(0.3); _dizer("Arco com a armadura de ferro, andando na mira")
	var d2: Vector3 = Basis(Vector3.UP, Jogo.jogador.rotation.y + 0.6) * Vector3(0, 0.2, -3.4)
	Input.action_press("aparar"); await _cena(c, Jogo.jogador, d2, 0.5); Input.action_press("atacar"); Input.action_press("mover_frente"); await _cena(c, Jogo.jogador, d2, 1.8); Input.action_release("mover_frente"); await _cena(c, Jogo.jogador, d2, 0.6); Input.action_release("atacar"); await _cena(c, Jogo.jogador, d2, 0.8); Input.action_release("aparar")

## Faca nova: na mão batendo, e a voadora indo e voltando como antes.
func c_b3() -> void:
	await comecar("gaia", 10.0); _limpar_bichos(); await levar(-14, 16, 0.6); Jogo.ui.visible = false
	_vestir_so(""); Jogo.equipar(item("adaga", "minerio_ferro", 3)); await seg(0.6)
	var c := _camera(36.0); _corta(); _dizer("Faca nova, de perto")
	var j: Jogador = Jogo.jogador
	for i in 100:
		var f := j.global_position + Vector3(0, 0.85, 0) + j.global_basis * Vector3(0.30, 0, -0.42); var a := lerpf(0.5, 2.3, i / 100.0)
		c.look_at_from_position(f + j.global_basis * Vector3(sin(a), 0.45, -cos(a)) * 1.0, f); await get_tree().process_frame
	_dizer("Combo com a faca")
	var d: Vector3 = Basis(Vector3.UP, j.rotation.y - 0.9) * Vector3(0, 0.3, -3.0)
	for i in 4: Input.action_press("atacar"); await _cena(c, j, d, 0.06); Input.action_release("atacar"); await _cena(c, j, d, 0.36)
	await _cena(c, j, d, 0.6)

## Escudo no braço: frente, lado e costas, parado e aparando; e solto, de frente, de lado e por trás.
func c_esc0() -> void:
	await comecar("gaia", 10.0); _limpar_bichos(); await levar(-14, 16, 0.6); Jogo.ui.visible = false
	_vestir_so(""); _conj("metal"); await seg(0.6)
	var c := Vector3(0, 0.98, 0); var L := [0.0, 90.0, 180.0, -90.0]
	await _tres("1parado", c, 2.7, L); await _tres("2perto", Vector3(-0.25, 0.95, 0), 1.5, L)
	Input.action_press("aparar"); await seg(0.12); await _tres("3apara", c, 2.7, L); await seg(0.5); await _tres("4segura", Vector3(0, 1.2, 0), 1.9, L); Input.action_release("aparar")
	var i := 0
	for m: String in ["madeira_carvalho", "minerio_ferro", "osso_pequeno", "couro_javali"]:
		if not Dados.materiais.has(m): continue
		var it := item("escudo", m, 3); var pe := Jogo.jogador.global_position + Jogo.jogador.global_basis * Vector3(-1.2 + i * 0.8, 1.0, 2.2); i += 1
		for g: Array in [[0.0, 0.0], [90.0, -1.0], [180.0, 1.0]]:
			var mi := MeshInstance3D.new(); mi.mesh = ModeloArma.malha(it); Jogo.mundo.add_child(mi)
			mi.global_position = pe + Vector3(0, float(g[1]) * 0.0 + (0.9 if g[0] == 180.0 else -0.0 if g[0] == 0.0 else -0.0), 0) + Jogo.jogador.global_basis * Vector3(0.36 if g[0] == 90.0 else 0.0, 0, 0); mi.rotation = Jogo.jogador.rotation + Vector3(0, deg_to_rad(g[0]), 0)
			if g[0] == 0.0: print("escudo ", m, " tri ", mi.mesh.surface_get_array_len(0) / 3, " caixa ", mi.mesh.get_aabb().size)
	var cam := _camera(40.0); var f: Vector3 = Jogo.jogador.global_position + Jogo.jogador.global_basis * Vector3(-0.3, 1.45, 2.2)
	cam.look_at_from_position(f + Jogo.jogador.global_basis * Vector3(0, 0.1, 2.9), f); await foto("5solto")
	cam.look_at_from_position(f + Jogo.jogador.global_basis * Vector3(-0.2, 0.45, 1.1), f + Jogo.jogador.global_basis * Vector3(-0.3, 0.42, 0)); await foto("6avesso")

## A forja por dentro e por fora em cada tamanho. so=0,1,2 escolhe os níveis; so=noite.
func _forja_nivel(n: int) -> Node3D:
	Jogo.d.upgrades = [[], ["fornalha", "bigorna", "bancada", "laboratorio"], ["fornalha", "bigorna", "bancada", "encantamento", "laboratorio", "vitrine", "quartos"]][n].duplicate()
	if Dados.upgrades.has("oficina"): Jogo.d.upgrades.append_array([[], ["oficina"], ["oficina", "grande_forja"]][n])
	Jogo.upgrades_mudaram.emit(); await seg(0.3)
	return Jogo.mundo.find_children("*", "ForjaCasa", true, false)[0]
func c_forn0() -> void:
	await comecar("gaia", 21.5 if so.has("noite") else 10.0); _limpar_bichos(); Jogo.ui.visible = false
	await levar(0, 1.6, 0.0); var cam := _camera(60.0); cam.far = 400
	for n in 3:
		if not so.has(str(n)): continue
		var casa := await _forja_nivel(n); var zb: float = casa.fundo; var lx: float = casa.hx
		await levar(0.6, 1.2, 0.0)
		for v: Array in [["fora", Vector3(9.5, 5.2, 14.5), Vector3(0.6, 1.8, -1)], ["frente", Vector3(0.3, 2.3, 6.4), Vector3(0.3, 1.2, -2)], ["dir", Vector3(-1.6, 2.4, 1.9), Vector3(lx - 0.8, 0.5, zb + 3.0)], ["esq", Vector3(2.4, 2.4, 2.2), Vector3(-lx + 0.6, 0.6, zb + 2.6)], ["cama", Vector3(0.4, 2.3, -1.4), Vector3(lx - 0.6, 0.3, 1.5)], ["tras", Vector3(-11, 6, zb - 8), Vector3(0, 2, 0)]]:
			cam.look_at_from_position(casa.global_transform * v[1], casa.global_transform * v[2]); await seg(0.1); await foto("%d%s" % [n, v[0]])
			if v[0] in ["fora", "frente"]: medir("nivel %d %s" % [n, v[0]])

## Minérios de perto, inteiros e batidos.
func c_min0() -> void:
	await comecar("mercurio" if so.has("mercurio") else "gaia", 21.5 if so.has("noite") else 10.0); _limpar_bichos(); Jogo.ui.visible = false
	var tipos := ["veio_mercurio", "rocha_laranja"] if so.has("mercurio") else ["veio_ferro", "pedregulho", "quartzo"]
	var pe := Vector3(-14, 0, 16); await levar(pe.x, pe.z + 5.5, 0.0); var cam := _camera(42.0); var i := 0; var nos := []
	for t: String in tipos:
		for v in 2:
			var n := NoColeta.new(); Jogo.mundo.add_child(n); var x := pe.x + (i - (tipos.size() * 2 - 1) * 0.5) * 2.5
			n.position = Vector3(x, Jogo.mundo.altura(x, pe.z), pe.z); n.montar(t, 3 + v + i * 4); nos.append(n); i += 1
			print("%s %d tri %d" % [t, v, n._malha.mesh.surface_get_array_len(0) / 3])
	await seg(0.3); var o := Jogo.mundo.no_chao(Vector2(pe.x, pe.z)) as Vector3
	cam.look_at_from_position(o + Vector3(0, 3.0, 10.5 * tipos.size() / 3.0 + 2.0), o + Vector3(0, 0.5, 0)); await foto("a_fila")
	await levar(nos[0].position.x + 0.3, pe.z + 2.0, 0.0)
	var alvo: NoColeta = nos[0]; var c2 := func() -> void: cam.look_at_from_position(alvo.position + Vector3(1.7, 1.5, 3.0), alvo.position + Vector3(0, 0.55, 0))
	c2.call(); Jogo.jogador.visible = false; await foto("b0")
	for k in 3:
		if not alvo.vivo(): break
		alvo.bater("picareta", 11.0); await seg(0.12); await foto("b%dfaisca" % (k + 1)); await seg(0.9); await foto("b%d" % (k + 1))

## Vitrine de móveis: cada um ao lado do aprendiz, para ver cor, tamanho e pé no chão. so=0,1,2 escolhe a página.
func c_mvl0() -> void:
	await comecar("gaia", 10.0); _limpar_bichos(); Jogo.ui.visible = false
	await levar(-14, 16, 0.6); var cam := _camera(45.0); var o: Vector3 = Jogo.mundo.no_chao(Vector2(-14, 12)) + Vector3.UP * 0.35
	var ns := DirAccess.get_files_at("res://recursos/moveis/"); var pag := 0
	for p in ceili(ns.size() / 16.0):
		if not (so.is_empty() or so.has(str(p))): continue
		var m := Malha.new(); m.em(Vector3(0, -0.6, 0)).caixa(Vector3(16, 1.2, 5), Color("#8a8f86"))
		for i in 16:
			if p * 16 + i >= ns.size(): break
			Moveis.por(m, ns[p * 16 + i].get_basename(), Vector3(-6.6 + (i % 8) * 1.9, 0, -1.2 + (i / 8) * 2.4), 25.0)
		var no := m.no(Jogo.mundo); no.global_position = o
		Jogo.jogador.global_position = o + Vector3(7.6, 0, 0.5); await seg(0.4)
		cam.look_at_from_position(o + Vector3(0, 4.6, 11.5), o + Vector3(0, 0.3, 0)); await foto("p%d" % p); no.queue_free()

## Baú: tampa na dobradiça, tela com bolsa e baú, e a obra subindo com o jogador dentro.
func c_bau0() -> void:
	await comecar("gaia", 10.0); _limpar_bichos(); Jogo.d.marcas["bau_inicial"] = true
	for u: String in ["fornalha", "bancada", "oficina"]: Jogo.d.upgrades.append(u)
	Jogo.upgrades_mudaram.emit(); await seg(0.5)
	var casa: ForjaCasa = Jogo.mundo.find_children("*", "ForjaCasa", true, false)[0]
	for q: Array in [["madeira_carvalho", 37], ["pedra", 22], ["minerio_ferro", 14], ["couro_javali", 6], ["ambar_eletrico", 3]]: if Dados.materiais.has(q[0]): Jogo.dar(q[0], q[1], true)
	for q: Array in [["espada", "minerio_ferro"], ["adaga", "pedra"], ["machado", "minerio_ferro"], ["peitoral", "couro_javali"], ["escudo", "madeira_carvalho"]]:
		if Dados.tipos.has(q[0]): Jogo.d.itens.append(FabricaItem.inicial(q[0], {Dados.tipos[q[0]].partes[0].id: q[1]}) if false else FabricaItem.novo_item(q[0], {Dados.tipos[q[0]].partes[0].id: FabricaItem.parte_crua(q[0], Dados.tipos[q[0]].partes[0].id, q[1])}))
	Bau.guardar(0, {"mat": "pedra"}, 12); Bau.guardar(0, Bau.fichas(-1, "arma")[1])
	var b: Vector3 = casa.to_global(casa.baus()[0][0])
	Jogo.jogador.global_position = b + Vector3(-1.2, 0.1, 0); await seg(0.6)
	var cam := _camera(50.0); cam.look_at_from_position(b + Vector3(-2.4, 1.9, 1.9), b + Vector3(0, 0.4, 0)); Jogo.ui.visible = false
	await foto("fechado"); casa.mexer_tampa(0, true); await seg(0.8); await foto("aberto"); casa.mexer_tampa(0, false); await seg(0.5)
	cam.queue_free(); Jogo.ui.visible = true
	casa._bau(0); await seg(1.2); await foto("tela")
	var t: TelaBau = Jogo.ui.find_children("*", "TelaBau", true, false)[0]
	t._mostrar(Bau.fichas(-1, "mat")[0], false); await seg(0.3); await foto("pilha")
	var n := Bau.usadas(0); t._mandar(5); await seg(0.3); print("OK casas %d -> %d" % [n, Bau.usadas(0)])
	t._tudo_que_e_material(); await seg(0.3); await foto("guardado")
	t._mostrar(Bau.fichas(-1, "arma")[0], false); t._mandar(1); t._trocar(1); await seg(0.3); await foto("dois")
	t.fechar(); await seg(0.8)
	# Obra com o jogador encostado no fundo: não pode ficar preso.
	Jogo.jogador.global_position = casa.to_global(Vector3(-5.9, 0.2, -4.0)); await seg(0.3)
	Jogo.d.upgrades.append("grande_forja"); Jogo.upgrades_mudaram.emit(); await seg(0.25); await foto("obra"); await seg(1.0); await foto("depois")
	print("OK jogador em ", casa.to_local(Jogo.jogador.global_position), " tampas ", casa._tampas.size())

## Vista de cima da forja grande com a oficina ao lado, e a noite roxa. so=noite
func c_alto() -> void:
	await comecar("gaia", 22.0 if so.has("noite") else 10.0); _limpar_bichos(); Jogo.ui.visible = false
	for u: String in ["fornalha", "bancada", "laboratorio", "encantamento", "vitrine", "quartos", "oficina", "grande_forja"]: Jogo.d.upgrades.append(u)
	Jogo.upgrades_mudaram.emit(); await seg(1.0)
	var cam := _camera(55.0)
	for q: Array in [["cima", Vector3(-6, 22, 17), Vector3(-2, 0, 0)], ["lado", Vector3(-17, 4, 12), Vector3(-6, 1, 1)], ["rua", Vector3(5, 2.2, 17), Vector3(-1, 2.2, 0)], ["campo", Vector3(16, 2.6, 26), Vector3(40, 1.5, 6)]]:
		Jogo.jogador.global_position = Vector3(q[1].x, Jogo.mundo.altura(q[1].x, q[1].z), q[1].z); await seg(0.6)
		cam.look_at_from_position(q[1], q[2]); await foto(q[0])

## Pior ângulo: gira a câmera do jogador em volta de cada ponto e guarda o quadro mais pesado. so=mercurio,cheia
func c_angulo() -> void:
	var prata := so.has("mercurio")
	await comecar("mercurio" if prata else "gaia", 11.0); Jogo.ui.visible = false
	if so.has("cheia"):
		for u: String in Dados.upgrades: Jogo.d.upgrades.append(u)
		Jogo.upgrades_mudaram.emit()
	var pontos := [Vector2(-14, 16), Vector2(20, 10), Vector2(0, 14)] if prata else [Vector2(0, 14), Vector2(-14, 16), Vector2(9, 2), Vector2(26, -4)]
	for p: Vector2 in pontos:
		await levar(p.x, p.y)
		var pior := [0, 0, 0.0]
		for k in 8:
			Jogo.jogador.camera.guinada = k * TAU / 8.0; await seg(0.4)
			RenderingServer.render_loop_enabled = true
			for i in 2: await RenderingServer.frame_post_draw
			var t := int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)); var c := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
			RenderingServer.render_loop_enabled = false
			if t > pior[0]: pior = [t, c, k * 45.0]
		print("ANG %s tri %d chamadas %d giro %d video %.1f MB" % [p, pior[0], pior[1], pior[2], Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0])

## Quanto pesa cada parte da forja grande e cada tipo de pedra no mapa.
func c_pesos_b() -> void:
	await comecar("gaia", 11.0)
	for u: String in Dados.upgrades: Jogo.d.upgrades.append(u)
	Jogo.upgrades_mudaram.emit(); await seg(0.5)
	for f: Node in Jogo.mundo.find_children("*", "ForjaCasa", true, false):
		for x: Node in f.find_children("*", "MeshInstance3D", true, false):
			var t := 0
			if x.mesh is ArrayMesh: t = x.mesh.surface_get_array_len(0) / 3
			if t > 300: print("FORJA %s tri %d sombra %d" % [x.name, t, x.cast_shadow])
	var soma := {}
	for x: NoColeta in get_tree().get_nodes_in_group("coleta"):
		if x.def.ferramenta != "picareta": continue
		var s: Array = soma.get_or_add(x.id, [0, 0]); s[0] += 1; s[1] += x._malha.mesh.surface_get_array_len(0) / 3
	print("PEDRAS ", soma)

## Vídeo da etapa B. d1: a forja cresce ao vivo; d2: baú em uso; d3: minério; d4: noite roxa.
func c_d1() -> void:
	await comecar("gaia", 10.0); _limpar_bichos(); Jogo.ui.visible = false
	Jogo.d.upgrades.clear(); Jogo.d.upgrades.append_array(["fornalha", "bancada"]); Jogo.upgrades_mudaram.emit(); await seg(0.5)
	var casa: ForjaCasa = Jogo.mundo.find_children("*", "ForjaCasa", true, false)[0]; var j: Jogador = Jogo.jogador
	var cam := _camera(58.0); var fora := func() -> void: cam.look_at_from_position(casa.to_global(Vector3(8.5, 4.6, 13.5)), casa.to_global(Vector3(0.4, 1.8, -1)))
	j.global_position = casa.to_global(Vector3(0.9, 0.2, 2.0)); await seg(0.5); fora.call(); _corta()
	var nomes := ["Nível 1: o barraco, um baú", "Nível 2: a oficina, dois baús", "Nível 3: a grande forja, três baús"]
	for n in 3:
		_dizer(nomes[n])
		if n == 1: Jogo.d.upgrades.append_array(["oficina", "vitrine"]); Jogo.upgrades_mudaram.emit()
		if n == 2: Jogo.d.upgrades.append_array(["grande_forja", "laboratorio", "encantamento", "quartos"]); Jogo.upgrades_mudaram.emit()
		await seg(2.4)
		var hx: float = casa.hx; var zb: float = casa.fundo
		for i in 330:
			var a := lerpf(-0.55, 0.75, smoothstep(0.0, 1.0, i / 330.0))
			var de := Vector3(-a * hx * 0.45, 2.1, 1.7); cam.look_at_from_position(casa.to_global(de), casa.to_global(Vector3(sin(a) * hx, 0.9, lerpf(zb, zb * 0.35, absf(a)))))
			await get_tree().process_frame
		fora.call(); await seg(0.4)

func c_d2() -> void:
	await comecar("gaia", 10.0); _limpar_bichos(); Jogo.d.marcas["bau_inicial"] = true; Jogo.ui.visible = false
	Jogo.d.upgrades.append_array(["fornalha", "bancada", "oficina"]); Jogo.upgrades_mudaram.emit(); await seg(0.5)
	var casa: ForjaCasa = Jogo.mundo.find_children("*", "ForjaCasa", true, false)[0]
	for q: Array in [["madeira_carvalho", 37], ["pedra", 22], ["minerio_ferro", 14], ["couro_javali", 6]]: Jogo.dar(q[0], q[1], true)
	for q: Array in [["espada", "minerio_ferro"], ["machado", "minerio_ferro"], ["peitoral", "couro_javali"]]: item(q[0], q[1], 3)
	Bau.guardar(0, {"mat": "pedra"}, 12)
	var b := casa.to_global(casa.baus()[0][0]); Jogo.jogador.global_position = b + Vector3(-1.2, 0.1, 0); Jogo.jogador.rotation.y = -PI / 2; await seg(0.6)
	var cam := _camera(50.0); cam.look_at_from_position(b + Vector3(-2.6, 2.0, 2.0), b + Vector3(-0.2, 0.6, 0)); _corta()
	_dizer("A tampa abre na dobradiça"); await seg(0.8); casa.mexer_tampa(0, true); await seg(1.6); casa.mexer_tampa(0, false); await seg(0.6)
	cam.queue_free(); Jogo.jogador.camera.guinada = -PI / 2; Jogo.ui.visible = true; casa._bau(0); await seg(1.4)
	var t: TelaBau = Jogo.ui.find_children("*", "TelaBau", true, false)[0]
	_dizer("Guardar uma parte da pilha"); t._mostrar(Bau.fichas(-1, "mat")[0], false); await seg(1.2); t._mandar(5); await seg(1.4)
	_dizer("Guardar todos os materiais de uma vez"); t._tudo_que_e_material(); await seg(1.8)
	_dizer("Retirar do baú"); t._mostrar(Bau.fichas(0, "mat")[0], true); await seg(1.0); t._mandar(3); await seg(1.4)
	_dizer("Segundo baú: o martelo de Hefesto se recusa a entrar"); t._trocar(1); await seg(0.9); t._mostrar(Bau.fichas(-1, "arma")[-1], false); await seg(0.8); t._mandar(1); await seg(1.4)
	var antes := JSON.stringify(Jogo.d.baus); t.fechar(); await seg(0.8)
	print("OK baús guardados ", antes.length())

func c_d3() -> void:
	await comecar("mercurio" if so.has("mercurio") else "gaia", 10.0); _limpar_bichos(); Jogo.ui.visible = false
	var cam := _camera(44.0); var j: Jogador = Jogo.jogador; Jogo.equipar(item("picareta", "minerio_ferro", 3)); await levar(-14, 18, 0.0)
	var primeira := true
	for q: Array in [["veio_ferro", 4, "Veio de ferro: a rachadura cresce, o naco cai"], ["pedregulho", 6, "Pedregulho"], ["quartzo", 5, "Quartzo"]]:
		var n := NoColeta.new(); Jogo.mundo.add_child(n); n.position = Jogo.mundo.no_chao(Vector2(-14, 16)); n.montar(q[0], q[1])
		j.global_position = Jogo.mundo.no_chao(Vector2(-14, 17.75), 0.05); j.camera.guinada = 0.0; j.rotation.y = 0.0
		cam.look_at_from_position(n.position + Vector3(3.6, 2.0, 2.9), n.position + Vector3(0, 0.75, 0.7)); await seg(0.4)
		if primeira: _corta(); primeira = false
		_dizer(q[2]); await seg(0.6)
		for k in 9:
			if not n.vivo(): break
			Input.action_press("atacar"); await seg(0.1); Input.action_release("atacar"); await seg(0.85)
		print("OK %s vivo %s" % [q[0], n.vivo()]); await seg(1.2); n.queue_free(); await get_tree().process_frame

func c_d4() -> void:
	await comecar("gaia", 22.0); _limpar_bichos(); Jogo.ui.visible = false
	Jogo.d.upgrades.append_array(["fornalha", "bancada", "vitrine", "oficina", "grande_forja", "quartos"]); Jogo.upgrades_mudaram.emit()
	_vestir_so(""); _conj("metal"); await levar(-6, 15, 0.0); await seg(0.8); var cam := _camera(52.0); _corta(); _dizer("Noite: névoa roxa rente ao chão")
	for i in 270:
		var u := smoothstep(0.0, 1.0, i / 270.0); cam.look_at_from_position(Vector3(lerpf(-17, 6, u), 3.6, lerpf(12, 19, u)), Vector3(lerpf(-4, 8, u), 1.4, 0)); await get_tree().process_frame
	for i in 210:
		var u := i / 210.0; cam.look_at_from_position(Vector3(16 + u * 4, 2.6, 24 - u * 2), Vector3(40, 1.6, 6)); await get_tree().process_frame
	Jogo.d.hora = 10.0; await levar(-14, 16, 0.4); _dizer("Escudo refeito: placa fina e borda chanfrada")
	var j: Jogador = Jogo.jogador; cam.fov = 34.0
	for i in 300:
		var a := i / 300.0 * TAU; var f := j.global_position + Vector3.UP * 1.0; cam.look_at_from_position(f + Vector3(sin(a), 0.12, -cos(a)) * 3.3, f); await get_tree().process_frame

## Custo de processador por tipo de coisa: desliga um grupo por vez e vê quanto o quadro encurta. so=mundo
func _custo_quadros(n := 90) -> float:
	for i in 5: await get_tree().process_frame
	var a := Time.get_ticks_usec()
	for i in n: await get_tree().process_frame
	return (Time.get_ticks_usec() - a) / 1000.0 / n
func c_cpu() -> void:
	var m := "gaia"
	for k: String in ["mercurio", "venus"]: if so.has(k): m = k
	await comecar(m, 21.0 if so.has("noite") else 11.0)
	for u: String in Dados.upgrades: Jogo.d.upgrades.append(u)
	Jogo.upgrades_mudaram.emit(); await levar(0, 4); await seg(1.0)
	for vez in (1 if so.has("mundo") else 2):
		if vez == 1:
			Jogo.dar("minerio_ferro", 9, true); p.abrir_forja(); await seg(1.0)
			p._forja._pegar("minerio_ferro"); p._forja._soltar_material(); p._forja._ao_fogo(); p._forja._ir(TelaForja.F.BIGORNA); await seg(0.5)
		var base := (await _custo_quadros() + await _custo_quadros()) * 0.5
		var grupos := {}
		var todos: Array = [get_tree().root]
		while not todos.is_empty():
			var n: Node = todos.pop_back(); todos.append_array(n.get_children())
			if n == self or not (n.is_processing() or n.is_physics_processing()): continue
			var s: Script = n.get_script(); var nome := str(s.get_global_name()) if s and s.get_global_name() != "" else (s.resource_path.get_file() if s else n.get_class())
			if nome in ["roteiro.gd", "principal.gd"]: continue
			grupos.get_or_add(nome, []).append(n)
		print("CPU %s quadro %.2f ms" % [["mundo", "forja"][vez], base])
		var r := []
		for g: String in grupos:
			var pr: Array = grupos[g].map(func(n: Node) -> Array: return [n, n.is_processing(), n.is_physics_processing()])
			for q: Array in pr: q[0].set_process(false); q[0].set_physics_process(false)
			var t := await _custo_quadros(60)
			for q: Array in pr:
				if is_instance_valid(q[0]): q[0].set_process(q[1]); q[0].set_physics_process(q[2])
			r.append([base - t, g, pr.size()])
		r.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
		for q: Array in r.slice(0, 12): print("CPU   %-22s x%d  %.2f ms" % [q[1], q[2], q[0]])

## Entra e sai da forja vinte vezes, forjando uma peça inteira na primeira, na décima e na última.
func c_forja_vinte() -> void:
	await comecar()
	Jogo.dar("minerio_ferro", 90, true)
	for nd in Jogo.mundo.find_children("*", "Npc", true, false): nd.set_meta("p", nd.position)
	var m0 := 0.0
	for v in 20:
		var h := float(Jogo.d.hora)
		p.abrir_forja()
		await seg(0.6)
		var f: TelaForja = p._forja
		if v % 5 == 0: Jogo.opcoes.degrau = (v / 5) % 6; Jogo.aplicar_opcoes()
		if v in [0, 9, 19]:
			for k in 4: f._pegar("minerio_ferro"); f._soltar_material()
			f._ao_fogo()
			for k in 12: f._soprar(); await seg(0.05)
			f._ir(TelaForja.F.BIGORNA)
			for k in 24:
				f._cursor = f.sugestao(); f._queda = 1.0; f._bater(TelaForja.LEVE); await seg(0.04)
			f._ir(TelaForja.F.TEMPERA); await seg(0.3)
			if f.s.compasso:
				f._escolher_liquido("agua"); f._entrar(); await seg(1.2); f._sair_do_liquido(); await seg(1.8)
			if f.fase == TelaForja.F.REFINO: f._concluir(); await seg(0.2)
			if f.fase == TelaForja.F.ACABAR: f._montar_final(); await seg(0.6)
			print("peça da volta %d: fase %d, %s" % [v, f.fase, str(f._resultado.get("item", {}).get("nome", f._resultado.keys()))])
		f.sair()
		await seg(0.9)
		var m := Vigia.memoria_do_processo()
		if v == 3: m0 = m
		if v % 4 == 3 or v == 19: print("volta %d fechou %s hora andou %s nos %d orfaos %d processo %.0f MB video %.1f mundo %s jogador %s" % [v, not is_instance_valid(f), float(Jogo.d.hora) != h, Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT), m, Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, p._mundo.can_process(), Jogo.jogador.is_on_floor()])
	print("salvou ", Jogo.carregar(Jogo.slot), " cresceu desde a 4a volta: %.0f MB" % (Vigia.memoria_do_processo() - m0))
	await seg(1.0)
	var chao := Jogo.jogador.global_position.y
	await seg(1.0)
	print("não caiu no chão ", absf(Jogo.jogador.global_position.y - chao) < 0.1, " perto de ", Jogo.jogador.get("alvo_interacao"))

## Quem pesa no pior ângulo: esconde um grupo por vez. so=mercurio, so=venus
func _medir_quadro() -> Array:
	RenderingServer.render_loop_enabled = true
	for i in 2: await RenderingServer.frame_post_draw
	var r := [int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)), int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))]
	RenderingServer.render_loop_enabled = false
	return r
func c_peso_p19() -> void:
	var m := "gaia"
	for k: String in ["mercurio", "venus"]: if so.has(k): m = k
	await comecar(m, 11.0); Jogo.ui.visible = false
	for u: String in Dados.upgrades: Jogo.d.upgrades.append(u)
	Jogo.upgrades_mudaram.emit()
	if so.has("fama"):
		var it := FabricaItem.novo_item("espada", {"lamina": FabricaItem.parte_crua("espada", "lamina", "minerio_ferro")}); it.qualidade = 4; Fama.peca(it); Jogo.d.forja.fama = 60.0; Jogo.forja_mudou.emit()
	if so.has("lago"): await levar(-58, 28)
	else: await levar(0 if m == "gaia" else 20, 14 if m == "gaia" else 10)
	var pior := [0, 0]; var g := 0.0
	for k in 8:
		Jogo.jogador.camera.guinada = k * TAU / 8.0; await seg(0.4)
		var q: Array = await _medir_quadro()
		if q[0] > pior[0]: pior = q; g = k * TAU / 8.0
	Jogo.jogador.camera.guinada = g; await seg(0.5)
	for q in (3 if so.has("niveis") else 0):
		Jogo.opcoes.qualidade = q; Jogo.aplicar_opcoes(); await seg(0.3); print("PESO nível %s: %s" % [Ajustes.NOMES[q], await _medir_quadro()])
	Jogo.opcoes.qualidade = 2; Jogo.aplicar_opcoes(); await seg(0.3)
	pior = await _medir_quadro()
	print("PESO %s total %s" % [m, pior])
	Jogo.mundo.ambiente.sol.shadow_enabled = false; print("PESO sem sombra ", await _medir_quadro()); Jogo.mundo.ambiente.sol.shadow_enabled = true
	if so.has("niveis"): return
	var gr := {}
	for n: Node in Jogo.mundo.find_children("*", "GeometryInstance3D", true, false):
		var d: Node = n
		while d.get_script() == null and d.get_parent() != Jogo.mundo: d = d.get_parent()
		var sc: Script = d.get_script()
		var nome := (str(sc.get_global_name()) if sc else d.get_class())
		if n.visible: gr.get_or_add(nome, []).append(n)
	var r := []
	for k: String in gr:
		for n: Node3D in gr[k]: n.layers = 0
		var q: Array = await _medir_quadro()
		for n: Node3D in gr[k]: n.layers = 1
		r.append([pior[0] - q[0], pior[1] - q[1], k, gr[k].size()])
	r.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for q: Array in r.slice(0, 14): print("PESO   %-26s x%d  %d tri  %d chamadas" % [q[2], q[3], q[0], q[1]])

## Malhas mais pesadas do mundo, com sombra e distância.
func c_malhas_p19() -> void:
	for m: String in ["gaia", "venus"]:
		await comecar(m, 11.0)
		if m == "gaia":
			for u: String in Dados.upgrades: Jogo.d.upgrades.append(u)
			Jogo.upgrades_mudaram.emit()
		await seg(0.5)
		var l := []
		for n: Node in Jogo.mundo.find_children("*", "MeshInstance3D", true, false):
			if n.mesh == null: continue
			var t := 0
			for q in n.mesh.get_surface_count():
				var a: Array = n.mesh.surface_get_arrays(q)
				t += (a[Mesh.ARRAY_INDEX].size() if a[Mesh.ARRAY_INDEX] else a[Mesh.ARRAY_VERTEX].size()) / 3
			var mt: Material = n.material_override if n.material_override else n.mesh.surface_get_material(0)
			l.append([t, str(Jogo.mundo.get_path_to(n)).left(70), n.cast_shadow, n.visibility_range_begin, n.visibility_range_end, mt != null and mt.next_pass != null])
		l.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
		for q: Array in l.slice(0, 26): print("MALHA %s %s" % [m, q])

## HUD redonda: parado, em combate, fôlego acabando e voltando, roda aberta. so=video corre tudo numa tomada.
func c_hud19() -> void:
	if not so.has("estreita"): get_window().size = Vector2i(1600, 720)
	await comecar("gaia", 13.0); Acoes.trocar("toque")
	item("espada", "minerio_ferro", 4); item("arco", "madeira_carvalho", 3); item("machado", "minerio_ferro", 2); item("picareta", "minerio_ferro", 3)
	for q: Array in [["cura", 3], ["mana", 2], ["oleo_ardente", 2], ["veneno", 1]]: Jogo.dar_consumivel(q[0], 2, q[1])
	Jogo.dar_consumivel("bumerangue", 1); Jogo.dar_consumivel("glandula", 1, 2)
	var m := Minimapa.mascara("gaia")
	for y in 64: for x in 64: if Vector2(x - 33, y - 33).length() < 20: m[y * 64 + x] = 255
	await levar(4, 20, 0.0); var j: Jogador = Jogo.jogador
	if so.has("video"):
		_dizer("HUD parada"); await seg(1.6)
		_dizer("Fôlego: gastar até zerar"); Input.action_press("correr"); Acoes.direcao_toque = Vector2(0.4, -1).normalized()
		for i in 12:
			await seg(0.5); j.folego = maxf(0.0, j.folego - 6.5); j._folego_pausa = 0.8
			if i % 3 == 2 and j.folego > 12.0: Input.action_press("desviar"); await seg(0.05); Input.action_release("desviar")
			if j.folego <= 0.0: break
		Input.action_release("correr"); Acoes.direcao_toque = Vector2.ZERO
		_dizer("Vazio: fica vermelho e pulsa"); j.folego = 0.0; j._folego_pausa = 1.4; await seg(1.4)
		_dizer("Recuperando"); await seg(3.6)
	else:
		await seg(0.5); await foto("parado")
		_limpar_bichos()
		var b: Mob = Jogo.mundo.nascer("javali", j.global_position - j.global_basis.z * 2.6); b._notar(j, 2.0); j.folego = 46.0; await seg(0.4); j.alvo_travado = b
		var at: Array = Jogo.ui.toque._botoes[0]; dedo(0, at[1], true); await seg(0.12); j.folego = 46.0; await foto("combate"); dedo(0, at[1], false); await seg(0.5)
		for q: Array in [[14.0, "baixo"], [0.0, "vazio"], [70.0, "voltando"]]: j.folego = q[0]; j._folego_pausa = 0.6 if q[0] < 50 else 0.0; await seg(0.45); await foto(q[1])
	var bt: Array = Jogo.ui.toque._botoes.filter(func(x: Array) -> bool: return x[0] == "itens")[0]
	if so.has("video"): _dizer("Segurar a bolsa abre a roda")
	dedo(0, bt[1], true); await seg(0.6)
	for q in ([0, 1, 3] if so.has("video") else [0]):
		var v := Vector2.from_angle((q - 0.5) * TAU / 8 - PI / 2) * 90.0
		arrasto(0, bt[1] + v, v); await seg(0.7)
	if not so.has("video"): await foto("roda")
	dedo(0, bt[1], false); await seg(1.0)

## Varre o mundo atrás de coisa que se vê na altura do corpo e não barra: cada sala de 20 cm com malha entre o joelho e
## o peito é testada com uma bola do tamanho do quadril. so=gaia,1 (mundo e porte da forja).
func c_colisao19() -> void:
	var qual := "gaia"
	for k: String in ["mercurio", "venus"]: if so.has(k): qual = k
	await comecar(qual, 10.0)
	if so.has("1") or so.has("2"):
		for u: String in ["oficina", "bancada", "bigorna", "laboratorio", "encantamento", "quartos"] + (["grande_forja"] if so.has("2") else []):
			if not Jogo.tem_upgrade(u): Jogo.d.upgrades.append(u)
		Jogo.upgrades_mudaram.emit()
		await seg(1.5)
	RenderingServer.render_loop_enabled = false
	_limpar_bichos()
	for i in 4: await get_tree().physics_frame
	var mu: Mundo = Jogo.mundo
	var celas := {}
	var t0 := Time.get_ticks_msec()
	for no: Node in mu.find_children("*", "", true, false):
		if not (no is MeshInstance3D or no is MultiMeshInstance3D) or not (no as Node3D).is_visible_in_tree(): continue
		var dono: Node = no
		while dono.get_parent() != mu: dono = dono.get_parent()
		if dono is Npc or dono is Mob or dono is Jogador or dono is Ambiente: continue
		var cam: String = dono.get_script().get_global_name() if dono.get_script() else ""
		if cam in ["Bosque", "Canteiro"]: continue
		if dono is Node3D and mu.grutas.has(dono): continue        # a gruta barra pela própria malha; o oco da parede não se alcança
		if mu.get("enfeites") is Enfeites:
			for x: String in mu.enfeites._nos: if mu.enfeites._nos[x] == no: cam = "enfeite " + x
		if cam == "enfeite flor": continue
		if dono is NoColeta and (dono.def.forma == "arbusto" or str(dono.def.get("nome", "")).begins_with("Murta")): continue        # folha não barra
		if cam == "" and dono is Node3D:
			var perto := 9.0
			for w: Dictionary in mu.def.estruturas:
				var dd := Vector2(dono.position.x, dono.position.z).distance_to(Dados.v2(w.pos))
				if dd < 0.3: cam = w.tipo + " %d" % mu.def.estruturas.find(w)
		if cam == "": cam = str(dono) + " em " + str(dono.get_meta_list()) + str(dono.get_child_count())
		if dono is NoColeta: cam = "coleta " + str(dono.def.get("nome", ""))
		var ma: Mesh = no.mesh if no is MeshInstance3D else no.multimesh.mesh if no.multimesh else null
		if ma == null: continue
		var ts: Array = [no.global_transform]
		if no is MultiMeshInstance3D:
			if no.multimesh.instance_count > 400: continue       # grama
			ts = range(no.multimesh.instance_count).map(func(i: int) -> Transform3D: return no.global_transform * no.multimesh.get_instance_transform(i))
		var cx := ma.get_aabb()
		if cx.size.y < 0.3 or cx.size.x > 90.0: continue
		if no is GeometryInstance3D and no.material_override is ShaderMaterial and no.material_override.shader and no.material_override.shader.resource_path.get_file() in ["chao.gdshader", "relva.gdshader"]: continue
		var f := ma.get_faces()
		for t: Transform3D in ts:
			for i in range(0, f.size(), 3):
				var a: Vector3 = t * f[i]; var b: Vector3 = t * f[i + 1]; var c: Vector3 = t * f[i + 2]
				var g := mu.no_chao(Vector2(a.x, a.z)).y
				if maxf(a.y, maxf(b.y, c.y)) < g + 0.45 or minf(a.y, minf(b.y, c.y)) > g + 1.3: continue
				var n := clampi(ceili(maxf(a.distance_to(b), maxf(b.distance_to(c), c.distance_to(a))) / 0.2), 1, 40)
				for u in n + 1:
					for v in n + 1 - u:
						var p := a + (b - a) * (float(u) / n) + (c - a) * (float(v) / n)
						g = mu.no_chao(Vector2(p.x, p.z)).y
						if p.y < g + 0.55 or p.y > g + 1.3: continue
						var k := Vector2i(floori(p.x * 5.0), floori(p.z * 5.0))
						if not celas.has(k): celas[k] = [cam, p, dono]
	var q := PhysicsShapeQueryParameters3D.new(); var bola := SphereShape3D.new(); bola.radius = 0.25; q.shape = bola; q.collision_mask = 1
	var e := mu.get_world_3d().direct_space_state
	var furos := {}; var donos := {}
	for k: Vector2i in celas:
		var p := Vector2((k.x + 0.5) * 0.2, (k.y + 0.5) * 0.2)
		var g0 := mu.no_chao(p).y; var rq := PhysicsRayQueryParameters3D.create(Vector3(p.x, g0 + 1.0, p.y), Vector3(p.x, g0, p.y), 1); var ba := e.intersect_ray(rq)
		if not ba.is_empty() and ba.position.y > g0 + 0.12: continue       # há piso ou móvel sólido embaixo
		q.transform = Transform3D(Basis(), Vector3(p.x, g0 + 0.85, p.y))
		if e.intersect_shape(q, 1).is_empty(): furos[k] = celas[k][0]; donos[k] = celas[k][2]
	# Junta as salas vizinhas num furo só.
	var casa: Node3D = null
	for x: Node in mu.find_children("*", "ForjaCasa", true, false): casa = x
	var linhas := []
	while not furos.is_empty():
		var fila := [furos.keys()[0]]; var don: Node3D = donos[fila[0]]; var nome: String = furos[fila[0]]; furos.erase(fila[0]); var soma := Vector2.ZERO; var tot := 0; var cxa := Rect2(Vector2(fila[0]) * 0.2, Vector2.ZERO)
		while not fila.is_empty():
			var k: Vector2i = fila.pop_back(); tot += 1; soma += Vector2(k) * 0.2 + Vector2.ONE * 0.1; cxa = cxa.expand(Vector2(k) * 0.2)
			for dx in range(-1, 2): for dy in range(-1, 2):
				var w := k + Vector2i(dx, dy)
				if furos.has(w) and furos[w] == nome: furos.erase(w); fila.append(w)
		var m := soma / tot; var l := don.to_local(Vector3(m.x, don.global_position.y, m.y))
		linhas.append([tot, "%3d salas  %-34s (%.1f, %.1f) %s  %.1f x %.1f" % [tot, nome, m.x, m.y, "local(%.2f, %.2f)" % [l.x, l.z], cxa.size.x + 0.2, cxa.size.y + 0.2]])
	linhas.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	print("COLISAO %s: %d salas com corpo, %d furos, %d ms" % [str(so), celas.size(), linhas.size(), Time.get_ticks_msec() - t0])
	for l: Array in linhas.slice(0, 70): print("FURO ", l[1])

## Empurra o jogador contra cada corpo sólido da forja, de quatro lados, e confere: não entra, não prende, câmera de fora,
## e tudo que se usa continua ao alcance de quem vem da rua. so=0|1|2 é o porte da forja.
func c_empurra19() -> void:
	await comecar("gaia", 10.0)
	var n := 2 if so.has("2") else 1 if so.has("1") else 0
	for u: String in [[], ["oficina", "bancada", "bigorna", "laboratorio", "encantamento", "quartos", "vitrine"], ["oficina", "grande_forja", "bancada", "bigorna", "laboratorio", "encantamento", "quartos", "vitrine"]][n]:
		if not Jogo.tem_upgrade(u): Jogo.d.upgrades.append(u)
	Jogo.upgrades_mudaram.emit(); await seg(0.8)
	RenderingServer.render_loop_enabled = false; _limpar_bichos()
	var casa: Node3D = Jogo.mundo.find_children("*", "ForjaCasa", true, false)[0]; var j: Jogador = Jogo.jogador
	var e := casa.get_world_3d().direct_space_state
	var cap := CapsuleShape3D.new(); cap.radius = 0.33; cap.height = 1.5
	var q := PhysicsShapeQueryParameters3D.new(); q.shape = cap; q.collision_mask = 1
	var livre := func(p: Vector2) -> bool:
		q.transform = Transform3D(Basis(), Jogo.mundo.no_chao(p, 1.05)); return e.intersect_shape(q, 1).is_empty()
	# Quem vem da rua alcança o quê?
	var ido := {}; var fila: Array[Vector2i] = [Vector2i(0, 7 * 5)]; ido[fila[0]] = true
	while not fila.is_empty():
		var k: Vector2i = fila.pop_back()
		for d: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var w := k + d
			if ido.has(w) or absi(w.x) > 70 or absi(w.y) > 60: continue
			var g := casa.to_global(Vector3(w.x * 0.2, 0, w.y * 0.2))
			if livre.call(Vector2(g.x, g.z)): ido[w] = true; fila.append(w)
	for i: Node in casa.find_children("*", "Interagivel", true, false):
		var l := casa.to_local(i.global_position); var perto := 99.0
		for k: Vector2i in ido: perto = minf(perto, Vector2(k.x * 0.2 - l.x, k.y * 0.2 - l.z).length())
		print("ALCANCE%s %-24s %.2f de %.2f" % ["" if perto < i.raio * 0.8 else " RUIM", i.texto, perto, i.raio])
	var tot := 0; var ruim := 0
	for b: Node in casa.find_children("*", "StaticBody3D", true, false):
		if b.collision_layer != 1 or not (b.get_child(0).shape is BoxShape3D): continue
		var t: Vector3 = b.get_child(0).shape.size
		for lado: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
			var fora: Vector3 = b.global_basis * Vector3(lado.x * (t.x * 0.5 + 0.8), 0, lado.y * (t.z * 0.5 + 0.8)); fora.y = 0
			var ini: Vector3 = b.global_position + fora
			if not livre.call(Vector2(ini.x, ini.z)): continue
			tot += 1
			j.global_position = Jogo.mundo.no_chao(Vector2(ini.x, ini.z), 0.35); j.velocity = Vector3.ZERO; j._ir("livre")
			var dir := -fora.normalized(); j.camera.guinada = atan2(-dir.x, -dir.z)
			Acoes.trocar("toque"); Acoes.direcao_toque = Vector2(0, -1)
			for i in 40: await get_tree().physics_frame
			var l: Vector3 = b.global_basis.inverse() * (j.global_position - b.global_position)
			var dentro: bool = absf(l.x) < t.x * 0.5 and absf(l.z) < t.z * 0.5 and j.global_position.y < b.global_position.y + t.y * 0.5 - 0.1
			var em_cima: bool = absf(l.x) < t.x * 0.5 and absf(l.z) < t.z * 0.5 and not dentro
			var cam := PhysicsPointQueryParameters3D.new(); cam.position = j.camera.cam.global_position if "cam" in j.camera else j.camera.global_position; cam.collision_mask = 1
			var cega: bool = not e.intersect_point(cam, 1).is_empty()
			var p0 := j.global_position; Acoes.direcao_toque = Vector2(0, 1)
			for i in 30: await get_tree().physics_frame
			var preso: bool = p0.distance_to(j.global_position) < 0.35
			Acoes.direcao_toque = Vector2.ZERO
			if dentro or preso or cega or em_cima:
				ruim += 1; var c := casa.to_local(b.global_position); print("RUIM (%.2f, %.2f) tam %s lado %s: %s%s%s%s" % [c.x, c.z, t, lado, "entrou " if dentro else "", "preso " if preso else "", "camera dentro " if cega else "", "subiu " if em_cima else ""])
	print("EMPURRA porte %d: %d empurrões, %d ruins" % [n, tot, ruim])

## Quanto tempo leva para derrubar cada bicho: o jogador só aperta o ataque, vira para ele e, com "esquiva", rola no aviso.
## so=inicial|boa. Imprime a tabela antes/depois da regra de nível.
func c_nivel19() -> void:
	await comecar("gaia", 10.0); _limpar_bichos()
	var boa := so.has("boa"); var j: Jogador = Jogo.jogador
	if boa: item("espadao", "minerio_ferro", 5); j.empunhar(int(Jogo.d.itens.back().uid))
	await levar(-14, 16, 0.0)
	RenderingServer.render_loop_enabled = false
	var a := Jogo.equipado("arma"); var dano := float(a.atributos.dano)
	print("ARMA %s dano %.1f" % [a.tipo, dano])
	for q: Array in [["slime", 1], ["slime", 2], ["javali", 1], ["javali", 3], ["goblin", 1], ["goblin", 4], ["cobrinha", 5], ["dodo", 5], ["dodo", 7], ["cordeiro", 9], ["cordeiro", 11], ["javali", -3]]:
		if so.has("um") and int(q[1]) % 2 == 0 or so.has("dois") and int(q[1]) % 2 != 0: continue
		var ts := []; var gs := []; var ds := []
		for vez in 3:
			_limpar_bichos(); await get_tree().physics_frame
			Jogo.d.vida = 60.0; j.folego = 100.0; Jogo.d.uso.erase("lutador")
			var m: Mob = Goblin.new() if q[0] == "goblin" else load("res://cenas/mob.tscn").instantiate()
			m.nivel = absi(q[1]); m.veterano = q[1] < 0
			Jogo.mundo.add_child(m); m.montar(q[0], j.global_position - j.global_basis.z * 2.2)
			if so.has("antes"): m.nivel = 1; m.def = Dados.mobs[q[0]]; m.vida = m.def.vida; m._engoliu = -99
			var t := 0.0; var apanhou := 0.0; var golpes := 0; var v := m.vida
			while is_instance_valid(m) and m.vivo() and t < 60.0:
				var d := (m.global_position - j.global_position) * Vector3(1, 0, 1)
				j.camera.guinada = atan2(-d.x, -d.z)
				Acoes.direcao_toque = Vector2(0, -1) if d.length() > 1.7 else Vector2.ZERO
				if d.length() < 2.6 and int(t * 60.0) % 14 == 0: Input.action_press("atacar"); j._buffer = "atacar"
				elif int(t * 60.0) % 14 == 4: Input.action_release("atacar")
				var h0 := float(Jogo.d.vida)
				await get_tree().physics_frame; t += 1.0 / 60.0
				if float(Jogo.d.vida) < h0: apanhou += h0 - float(Jogo.d.vida); Jogo.d.vida = 60.0
				if is_instance_valid(m) and m.vida < v: golpes += 1; v = m.vida
			Input.action_release("atacar"); ts.append(t); gs.append(golpes); ds.append(apanhou)
			await seg(0.3)
		var base: Dictionary = Dados.mobs[q[0]]; var nv: Dictionary = Nivel.vestir(base, absi(q[1]), q[1] < 0)
		print("NIVEL %-9s nv %2d%s vida %3d -> %3d  dano %2d -> %4.1f  golpes %s  tempo %.1f s  levou %.0f" % [q[0], absi(q[1]), " vet" if q[1] < 0 else "", int(base.vida), int(nv.vida), int(base.dano), nv.dano, gs, (ts[0] + ts[1] + ts[2]) / 3.0, (ds[0] + ds[1] + ds[2]) / 3.0])

## Fenda do minério: a mesma pedra com um terço, dois terços e quase caindo. so=veio_ferro|cinabrio|quartzo|pedregulho
func c_fenda19() -> void:
	var id: String = so[0] if not so.is_empty() and so[0] != "" else "veio_ferro"
	await comecar("gaia", 10.0); _limpar_bichos()
	RenderingServer.render_loop_enabled = false
	Jogo.ui.hud.visible = false
	var j: Jogador = Jogo.jogador
	await levar(-14, 16, 0.0); await seg(0.3)
	j.visible = false
	for i in 4:
		var n := NoColeta.new(); Jogo.mundo.add_child(n); n.position = Jogo.mundo.no_chao(Vector2(-18.0 + i * 2.7, 10)); n.montar(id, 3)
		await get_tree().process_frame
		var gasto: float = [0.0, 0.3, 0.6, 0.92][i]
		if gasto > 0.0:
			n.vida = float(n.def.vida) * (1.0 - gasto)
			n._rachar(n.global_position + Vector3(0.1, 0.75, 0.9), Vector3.FORWARD)
	await seg(2.2)
	var c := Camera3D.new(); add_child(c); c.fov = 38; c.global_position = Jogo.mundo.no_chao(Vector2(-14, 18.5)) + Vector3.UP * 2.3; c.look_at(Jogo.mundo.no_chao(Vector2(-14, 10)) + Vector3.UP * 0.5); c.current = true
	RenderingServer.render_loop_enabled = true
	await foto("fenda19_" + id)

## Placa do bicho: nome, nível e fio de vida; comum, veterano e chefe.
func c_placa19() -> void:
	await comecar("gaia", 10.0); _limpar_bichos()
	RenderingServer.render_loop_enabled = false
	var j: Jogador = Jogo.jogador
	await levar(-14, 16, 0.0); await seg(0.3)
	for q: Array in [["javali", 2, false], ["slime", 1, true]]:
		_limpar_bichos()
		var m: Mob = load("res://cenas/mob.tscn").instantiate(); m.nivel = q[1]; m.veterano = q[2]
		Jogo.mundo.add_child(m); m.montar(q[0], j.global_position - j.global_basis.z * 3.6 + Vector3(0.8, 0, 0))
		m.vida *= 0.6; m.ferido_em = Time.get_ticks_msec() * 0.001 + 60.0; Mob.ultimo = m
		await seg(0.4)
		RenderingServer.render_loop_enabled = true
		await foto("placa19_" + q[0])
		RenderingServer.render_loop_enabled = false

# ---------------------------------------------------------------- filmes da entrega 0.10
func c_e1() -> void:
	so = PackedStringArray(["video"]); _corta.call_deferred()
	await c_hud19()

## Tenta atravessar cada móvel, da mesa de arquearia para dentro.
func c_e2() -> void:
	await comecar("gaia", 11.0); _limpar_bichos()
	for u: String in ["fornalha", "bancada", "bigorna", "oficina", "vitrine", "quartos", "laboratorio", "encantamento"]: if not Jogo.tem_upgrade(u): Jogo.d.upgrades.append(u)
	Jogo.upgrades_mudaram.emit(); await seg(0.8)
	Acoes.trocar("toque"); Jogo.ui.visible = false
	var casa: ForjaCasa = Jogo.mundo.find_children("*", "ForjaCasa", true, false)[0]; var j: Jogador = Jogo.jogador
	var e := casa.get_world_3d().direct_space_state
	var cap := CapsuleShape3D.new(); cap.radius = 0.36; cap.height = 1.5
	var q := PhysicsShapeQueryParameters3D.new(); q.shape = cap; q.collision_mask = 1
	var caixas: Array = casa.find_children("*", "StaticBody3D", true, false).filter(func(b: Node) -> bool: return b.collision_layer == 1 and b.get_child(0).shape is BoxShape3D and b.get_child(0).shape.size.y > 0.3 and maxf(b.get_child(0).shape.size.x, b.get_child(0).shape.size.z) < 4.2)
	# Os da arquearia primeiro: foi onde ele atravessou.
	var arco := casa.to_global(casa.arcos()) if casa.has_method("arcos") else casa.to_global(Vector3(-6, 0, 1))
	caixas.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.global_position.distance_to(arco) < b.global_position.distance_to(arco))
	_corta(); var feitos: Array[Vector3] = []; var n := 0
	for b: Node3D in caixas:
		if n >= 16: break
		if feitos.any(func(p: Vector3) -> bool: return p.distance_to(b.global_position) < 0.9): continue
		var t: Vector3 = b.get_child(0).shape.size
		for lado: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.RIGHT, Vector2.LEFT]:
			var fora: Vector3 = b.global_basis * Vector3(lado.x * (t.x * 0.5 + 0.9), 0, lado.y * (t.z * 0.5 + 0.9)); fora.y = 0
			var ini: Vector3 = b.global_position + fora
			q.transform = Transform3D(Basis(), Jogo.mundo.no_chao(Vector2(ini.x, ini.z), 1.05))
			if not e.intersect_shape(q, 1).is_empty(): continue
			var dir := -fora.normalized(); var g := atan2(-dir.x, -dir.z)
			_pausa = true
			j.global_position = Jogo.mundo.no_chao(Vector2(ini.x, ini.z), 0.2); j.velocity = Vector3.ZERO; j.rotation.y = g; j.camera.guinada = g; Acoes.direcao_toque = Vector2.ZERO
			await seg(0.4); _pausa = false
			n += 1; feitos.append(b.global_position)
			_dizer("Móvel %d: empurrando de frente e de lado" % n)
			for d: Vector2 in [Vector2(0, -1), Vector2(0.75, -0.66), Vector2(-0.75, -0.66)]: Acoes.direcao_toque = d; await seg(0.55)
			break
	Acoes.direcao_toque = Vector2.ZERO; await seg(0.3)

## Pior ângulo com os números na tela, Baixo e Alto na mesma cena; entra na forja, forja, sai.
func c_e3() -> void:
	await comecar("gaia", 16.5)
	for u: String in Dados.upgrades: Jogo.d.upgrades.append(u)
	Jogo.upgrades_mudaram.emit(); Jogo.opcoes.ver_fps = false
	var cl := CanvasLayer.new(); cl.layer = 90; add_child(cl)
	var l := Label.new(); cl.add_child(l); l.position = Vector2(300, 8); l.add_theme_font_size_override("font_size", 22); l.add_theme_color_override("font_outline_color", Color.BLACK); l.add_theme_constant_override("outline_size", 8)
	RenderingServer.frame_post_draw.connect(func() -> void: l.text = "%s   %d chamadas   %d mil triângulos   vídeo %d MB   processo %d MB" % [Ajustes.NOMES[int(Jogo.opcoes.qualidade)], int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)), int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000.0), int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0), int(Vigia.memoria_do_processo())])
	var nivel := func(q: int) -> void: Jogo.opcoes.qualidade = q; Jogo.aplicar_opcoes()
	await levar(0, 14, 0.0); nivel.call(Ajustes.ALTO); await seg(1.0); _corta()
	_dizer("Alto, volta inteira no pior ponto de Gaia")
	for i in 180: Jogo.jogador.camera.guinada = i / 180.0 * TAU; await get_tree().process_frame
	for k in 2:
		_dizer("Baixo, mesma cena"); nivel.call(Ajustes.BAIXO); await seg(1.8)
		_dizer("Alto, mesma cena"); nivel.call(Ajustes.ALTO); await seg(1.8)
	_dizer("Entrar na forja"); Jogo.dar("minerio_ferro", 40, true)
	for v in 3:
		p.abrir_forja(); await seg(0.8)
		var f: TelaForja = p._forja
		if v == 0: _dizer("Forjar uma peça inteira"); await forjar_tocando(f, ["minerio_ferro", "minerio_ferro", "minerio_ferro", "minerio_ferro"], 14, "agua", false)
		_dizer("Sair, volta %d" % (v + 1)); f.sair(); await seg(1.1)
	_dizer("Mundo de volta"); await seg(1.0)

## Minério rachando até quebrar e briga com a placa de nível: comum, longe e veterano.
func c_e4() -> void:
	await comecar("gaia", 9.0); _limpar_bichos(); var j: Jogador = Jogo.jogador
	await levar(-14, 18, 0.0); Acoes.trocar("toque")
	item("picareta", "minerio_ferro", 3); j.empunhar(int(Jogo.d.itens.back().uid))
	var n := NoColeta.new(); Jogo.mundo.add_child(n); n.position = Jogo.mundo.no_chao(Vector2(-14, 15.6)); n.montar("veio_ferro", 3)
	await seg(0.6); _corta(); _dizer("A fenda nasce onde a picareta bate e se ramifica")
	for i in 30:
		if n.vida <= 0.0: break
		j._buffer = "atacar"; Input.action_press("atacar"); await seg(0.1); Input.action_release("atacar"); await seg(0.55)
	await seg(0.8)
	var martelo: Dictionary = Jogo.d.itens.filter(func(i: Dictionary) -> bool: return i.tipo == "martelo")[0]
	j.empunhar(int(martelo.uid))
	for q: Array in [["javali", 1, false, "Nível 1 com o martelo inicial"], ["javali", 4, false, "Nível 4, mais longe da vila"], ["javali", 3, true, "Veterano: maior, nome dourado"]]:
		_pausa = true; _limpar_bichos(); await levar(-10, 22, 0.0); Jogo.d.vida = 60.0; j.folego = 100.0
		var m: Mob = load("res://cenas/mob.tscn").instantiate(); m.nivel = q[1]; m.veterano = q[2]; Jogo.mundo.add_child(m); m.montar(q[0], j.global_position + Vector3(0.6, 0, -4.0))
		await seg(0.3); _pausa = false; _dizer(q[3]); var t := 0; var rolou := 0
		while is_instance_valid(m) and m.vivo() and t < 900:
			var d := (m.global_position - j.global_position) * Vector3(1, 0, 1); j.camera.guinada = lerp_angle(j.camera.guinada, atan2(-d.x, -d.z), 0.12)
			Acoes.direcao_toque = Vector2(0, -1) if d.length() > 1.8 else Vector2.ZERO
			if m.estado == Mob.E.AVISO and m._t < 0.22 and rolou <= 0: Acoes.direcao_toque = Vector2(1, 0.1); Input.action_press("desviar"); rolou = 50
			elif rolou == 44: Input.action_release("desviar")
			elif d.length() < 2.5 and t % 16 == 0 and rolou <= 0: j._buffer = "atacar"; Input.action_press("atacar")
			elif t % 16 == 4: Input.action_release("atacar")
			if rolou > 44: Acoes.direcao_toque = Vector2(1, 0.1)
			rolou -= 1; t += 1; Jogo.d.vida = maxf(float(Jogo.d.vida), 15.0)
			await get_tree().physics_frame
		Input.action_release("atacar"); Input.action_release("desviar"); Acoes.direcao_toque = Vector2.ZERO; await seg(0.8)

## Vagalume e contorno de sol: noite e fim de tarde no mesmo lugar.
func c_luz19() -> void:
	for q: Array in [[21.5, "noite"], [17.2, "tarde"]]:
		await comecar("gaia", q[0]); _limpar_bichos()
		RenderingServer.render_loop_enabled = false
		await levar(-12, 18, 2.2); await seg(1.0)
		RenderingServer.render_loop_enabled = true; await foto("luz19_" + str(q[1])); RenderingServer.render_loop_enabled = false

## Chamadas de desenho da tela: tudo, sem interface e peça por peça.
func c_tela19() -> void:
	await comecar("gaia", 11.0); Acoes.trocar("toque"); _limpar_bichos()
	await levar(0, 14, 0.0); await seg(0.5)
	var h: Control = Jogo.ui.hud
	Jogo.ui.visible = false; var sem: Array = await _medir_quadro(); Jogo.ui.visible = true
	var tudo: Array = await _medir_quadro()
	print("TELA mundo %d, com interface %d, interface %d" % [sem[1], tudo[1], tudo[1] - sem[1]])
	for pai: Node in [Jogo.ui, h, Jogo.ui.toque]:
		for n: Node in pai.get_children():
			if not n is CanvasItem or not n.visible: continue
			n.visible = false; var q: Array = await _medir_quadro(); n.visible = true
			if tudo[1] - q[1] > 1: print("TELA   %s/%s %s: %d" % [pai.name, n.name, n.get_script().get_global_name() if n.get_script() else n.get_class(), tudo[1] - q[1]])

## Os mesmos três lugares de dia e à noite: céu, vila, água. so=antes|depois dá nome ao arquivo.
const CEU20 := [["gaia", 0, 16, PI, "campo"], ["gaia", -24, -2, PI, "agua"], ["mercurio", 0, 14, PI, "mercurio"]]
## Perto do que brilha (cogumelo, cristal) e do mercúrio líquido. so=nome do arquivo.
func c_brilho20() -> void:
	RenderingServer.render_loop_enabled = false
	var nome := so[0] if so.size() > 0 else "x"
	for id: String in ["mercurio", "gaia"]:
		await comecar(id, 11.0); _limpar_bichos()
		if id == "mercurio":
			await levar(-30.0, 31.0, 0.0)
			for h: Array in [[10.0, "dia"], [21.5, "noite"]]:
				Jogo.jogador.camera.inclina = -0.34; Jogo.d.hora = h[0]; await seg(1.0)
				await foto("lago_%s_%s" % [h[1], nome]); RenderingServer.render_loop_enabled = false
		if nome == "antes": continue
		var n := 0
		for s: Array in Jogo.mundo.solidos:
			if not (s[2] as Node).has_meta("luz_fria"): continue
			n += 1
			if n not in [1, 12]: continue
			var p: Vector2 = s[0]
			await levar(p.x + 1.6, p.y - 3.4, PI); Jogo.jogador.camera.inclina = -0.10
			for h: Array in [[10.0, "dia"], [21.5, "noite"]]:
				Jogo.d.hora = h[0]; await seg(1.0)
				await foto("%s_%d_%s_%s" % [id, n, h[1], nome]); RenderingServer.render_loop_enabled = false

## Bumerangue na mão, de perto e por todos os lados. so=nome
func c_bume20() -> void:
	await comecar("gaia", 10.0); _limpar_bichos(); await levar(-14, 16, 0.6)
	var j: Jogador = Jogo.jogador; _vestir_so(""); Jogo.ui.visible = false
	for mt: String in ["madeira_carvalho", "bananarangue"]:
		Jogo.equipar(item("bumerangue", mt, 4)); await seg(0.5)
		print("BUME origem ", j._arma_malha.transform, " caixa ", j._arma_malha.mesh.get_aabb(), " mao ", j.modelo.mao_d.global_position, " arma ", j._arma_no.global_position, " item comp ", Jogo.equipado("arma").partes.corpo.molde.comp)
		RenderingServer.render_loop_enabled = false
		for v: Array in [["frente", Vector3(0.5, 1.2, -2.6)], ["lado", Vector3(2.6, 1.1, 0.0)], ["costas", Vector3(0.6, 1.5, 2.6)], ["mao", Vector3(1.0, 1.0, -0.8)], ["mao2", Vector3(-0.3, 0.9, -1.2)], ["mao3", Vector3(1.1, 0.6, 0.4)]]:
			j.modelo.martelo_cinto.visible = v[0].left(3) != "mao"
			var c := _camera(24.0 if v[0].left(3) == "mao" else 40.0); var foco: Vector3 = j.modelo.mao_d.global_position if v[0].left(3) == "mao" else j.global_position + Vector3.UP * 0.85
			c.look_at_from_position(j.global_position + j.global_basis * v[1], foco)
			await foto("%s_%s_%s" % [mt.left(4), v[0], so[0] if so.size() > 0 else "x"])
			RenderingServer.render_loop_enabled = false

func c_ceu20() -> void:
	RenderingServer.render_loop_enabled = false
	var antes := ""
	for q: Array in CEU20:
		if antes != q[0]: await comecar(q[0], 11.0); _limpar_bichos(); antes = q[0]
		await levar(q[1], q[2], q[3])
		Jogo.jogador.camera.inclina = -0.02
		for h: Array in [[10.0, "dia"], [21.5, "noite"]]:
			Jogo.d.hora = h[0]; await seg(1.0)
			await foto("%s_%s_%s" % [q[4], h[1], so[0] if so.size() > 0 else "x"])
			RenderingServer.render_loop_enabled = false

## HUD v2: parada, meia-lua aberta, vida baixa, agachado, no controle e barra de chefe. so=toque|controle|chefe|estreita
func c_hud20() -> void:
	RenderingServer.render_loop_enabled = false
	if not so.has("estreita"): get_window().size = Vector2i(1600, 720)
	if quer("toque") or quer("controle"):
		await comecar("gaia", 13.0); _limpar_bichos()
		item("espada", "minerio_ferro", 4); item("arco", "madeira_carvalho", 3)
		for q: Array in [["cura", 3], ["mana", 2], ["oleo_ardente", 4], ["veneno", 1]]: Jogo.dar_consumivel(q[0], 2, q[1])
		Jogo.dar_consumivel("bumerangue", 1)
		await levar(4, 20, 0.0)
		var j: Jogador = Jogo.jogador; var g: GavetaDeFrascos = Jogo.ui.gaveta
		if quer("toque"):
			Acoes.trocar("toque"); await seg(0.6); await foto("a_parada")
			dedo(3, g.centro(), true); await seg(0.5); arrasto(3, g.casa(2), g.casa(2) - g.centro()); await seg(0.3); await foto("b_gaveta")
			dedo(3, g.casa(2), false); await seg(0.4); await foto("c_trocou"); print("à mão ", j.frasco())
			j.agachado = true; Jogo.d.vida = Evolucao.vida_max() * 0.18; await seg(0.7); await foto("d_fraco_agachado")
			Jogo.d.vida = Evolucao.vida_max() * 0.55; j.agachado = false
		if quer("controle"): Acoes.trocar("controle"); await seg(0.7); await foto("e_controle")
	if quer("chefe"):
		await comecar("mercurio", 21.0); Acoes.trocar("toque")
		var p: Vector2 = Dados.v2(Jogo.mundo.def.boss.pos)
		await levar(p.x, p.y + 13.0, 0.0); await seg(2.2)
		var s: Serpente = Jogo.get_tree().get_nodes_in_group("chefe")[0]
		s.cabecas[0].vida *= 0.8; await seg(0.6); await foto("f_chefe_inteiro")
		s.cabecas[1].vida = s.cabecas[1].vida_max * 0.44; await seg(0.15); await foto("g_chefe_pancada")
		await seg(0.9); await foto("h_chefe_fase2")
		await levar(0, 0, 0.0); await seg(1.4); await foto("i_fora")

## Agachar e deslizar de lado e de costas. so=parado|deslizar
func c_corpo20() -> void:
	RenderingServer.render_loop_enabled = false
	await comecar("gaia", 12.0); _limpar_bichos(); Jogo.ui.visible = false
	var j: Jogador = Jogo.jogador
	Jogo.equipar(item("espada", "minerio_ferro", 4))
	await levar(4, 20, 0.0)
	j.camera.guinada = PI / 2
	Input.action_press("agachar"); await seg(0.1); Input.action_release("agachar"); await seg(0.6); await foto("a_agachado")
	Acoes.direcao_toque = Vector2(1, 0)
	for i in 3: await seg(0.23); await foto("b_anda%d" % i)
	print("agachado ", j.agachado, " vel ", Jogador.v2_de(j.velocity), " capsula ", (j._corpo.shape as CapsuleShape3D).height)
	Input.action_press("correr"); await seg(0.9)
	var de := j.global_position
	Input.action_press("agachar"); await seg(0.05); Input.action_release("agachar")
	for i in 6: await foto("c_desliza%d" % i); await seg(0.13)
	print("deslizou ", de.distance_to(j.global_position), " estado ", j.estado)
	Input.action_release("correr"); Acoes.direcao_toque = Vector2.ZERO

## Filme da 0.11, em três partes: céu e mercúrio; HUD, corpo e bumerangue; chefe.
func c_f1() -> void: await _filme_ceu("gaia", 0.0, 16.0, "Gaia")
func c_f4() -> void: await _filme_ceu("mercurio", -30.0, 31.0, "Mercúrio")
func _filme_ceu(mundo: String, x: float, z: float, titulo: String) -> void:
	for q: Array in [[mundo, x, z, titulo]]:
		_pausa = true; await comecar(q[0], 11.0); _limpar_bichos(); Jogo.ui.visible = false; Acoes.trocar("toque")
		await levar(q[1], q[2], PI if q[0] == "gaia" else 0.0); var j: Jogador = Jogo.jogador; j.camera.inclina = -0.02
		await seg(0.8)
		_corta()
		_pausa = false; _dizer(q[3] + ": dia vira noite, mesma cena")
		for i in 420: Jogo.d.hora = lerpf(16.0, 21.6, smoothstep(0.0, 1.0, i / 420.0)); await get_tree().process_frame
		_dizer(q[3] + ": noite")
		for i in 260: j.camera.guinada += 0.009; await get_tree().process_frame

func c_f2() -> void:
	await comecar("gaia", 13.0); _limpar_bichos(); Acoes.trocar("toque")
	Jogo.equipar(item("espada", "minerio_ferro", 4))
	for q: Array in [["cura", 3], ["mana", 2], ["oleo_ardente", 4], ["veneno", 1]]: Jogo.dar_consumivel(q[0], 2, q[1])
	await levar(4, 20, 0.0); var j: Jogador = Jogo.jogador; var g: GavetaDeFrascos = Jogo.ui.gaveta
	await seg(0.8); _corta(); _dizer("HUD nova"); await seg(1.6)
	_dizer("Segurar abre, arrastar troca, soltar não gasta"); dedo(3, g.centro(), true); await seg(0.5)
	for k: int in [0, 1, 2, 3, 2]: arrasto(3, g.casa(k), Vector2.ONE); await seg(0.4)
	dedo(3, g.casa(2), false); await seg(0.8)
	dedo(3, g.centro(), true); await seg(0.4); arrasto(3, g.casa(0), Vector2.ONE); await seg(0.3); dedo(3, g.casa(0), false); await seg(0.5)
	_dizer("O coração apaga com a vida")
	for i in 150: Jogo.d.vida = lerpf(1.0, 0.14, i / 150.0) * Evolucao.vida_max(); await get_tree().process_frame
	await seg(1.6); _dizer("Toque usa o frasco"); dedo(3, g.centro(), true); await seg(0.08); dedo(3, g.centro(), false); await seg(2.2)

func c_f5() -> void:
	await comecar("gaia", 13.0); _limpar_bichos(); Acoes.trocar("toque"); Jogo.equipar(item("espada", "minerio_ferro", 4))
	await levar(4, 20, 0.0); var j: Jogador = Jogo.jogador; await seg(0.6); _corta()
	_dizer("Agachar"); j.camera.guinada = PI / 2
	Input.action_press("agachar"); await seg(0.08); Input.action_release("agachar"); await seg(0.7)
	Acoes.direcao_toque = Vector2(0.6, -0.6); await seg(1.6); Acoes.direcao_toque = Vector2.ZERO
	Input.action_press("agachar"); await seg(0.08); Input.action_release("agachar"); await seg(0.5)
	_dizer("Correr e deslizar"); j.folego = 100.0
	for k in 2:
		Acoes.direcao_toque = Vector2(1, 0) if k == 0 else Vector2(-1, 0); Input.action_press("correr"); await seg(0.9)
		Input.action_press("agachar"); await seg(0.08); Input.action_release("agachar"); await seg(1.2)
	Input.action_release("correr"); Acoes.direcao_toque = Vector2.ZERO; await seg(0.4)

func c_f6() -> void:
	await comecar("gaia", 13.0); _limpar_bichos(); Acoes.trocar("toque"); await levar(4, 20, 0.0)
	var j: Jogador = Jogo.jogador; j.modelo.martelo_cinto.visible = false; await seg(0.6); _corta()
	for mt: String in ["madeira_carvalho", "bananarangue"]:
		Jogo.equipar(item("bumerangue", mt, 4)); await seg(0.4); _dizer("Bumerangue na mão, correndo e lançado" if mt[0] == "m" else "Bananarangue na mão")
		j.camera.guinada = PI / 2
		Acoes.direcao_toque = Vector2(1, 0) if mt[0] == "m" else Vector2(-1, 0); await seg(1.0); Acoes.direcao_toque = Vector2.ZERO; await seg(0.4)
		for k in 2: Input.action_press("atacar"); await seg(0.12); Input.action_release("atacar"); await seg(1.5)

func c_f3() -> void:
	await comecar("mercurio", 21.0); Acoes.trocar("toque"); var j: Jogador = Jogo.jogador
	var pos: Vector2 = Dados.v2(Jogo.mundo.def.boss.pos); item("espada", "minerio_mercurio", 5); j.empunhar(int(Jogo.d.itens.back().uid))
	await levar(pos.x, pos.y + 22.0, 0.0); await seg(0.5); _corta(); _dizer("A barra nasce com a briga")
	Acoes.direcao_toque = Vector2(0, -1); await seg(2.6); Acoes.direcao_toque = Vector2.ZERO
	var s: Serpente = get_tree().get_nodes_in_group("chefe")[0]
	var alvo := func(q: float) -> void: for c: CabecaSerpente in s.cabecas: c.vida = c.vida_max * q
	_dizer("Dano: branco primeiro, vermelho depois")
	for q: Array in [[0, 0.86], [0, 0.70], [1, 0.80], [1, 0.46]]:
		Jogo.d.vida = Evolucao.vida_max(); s.cabecas[q[0]].vida = s.cabecas[q[0]].vida_max * float(q[1]); await seg(0.9)
	_dizer("Fase nova acende a gema"); alvo.call(0.4); await seg(2.0)
	Jogo.d.vida = Evolucao.vida_max(); _dizer("Longe da briga, some"); await levar(0, 0, 0.0); await seg(1.8)

## A barra com o Bananarangue: duas fases, e a placa miúda não aparece junto.
func c_bana20() -> void:
	RenderingServer.render_loop_enabled = false
	await comecar("venus", 11.0); Acoes.trocar("toque")
	var b: Node3D = get_tree().get_nodes_in_group("chefe")[0]
	await levar(b.global_position.x, b.global_position.z + 12.0, 0.0); await seg(1.6); await foto("a")
	b.vida = float(b.def.vida) * 0.4; await seg(0.25); await foto("b")

## Relógio na mão: fechado, abrindo, aberto de dia e de noite, vida cheia e baixa.
func c_mao20() -> void:
	RenderingServer.render_loop_enabled = false
	await comecar("gaia", 12.0); _limpar_bichos(); await levar(4, 20, 0.0); var j: Jogador = Jogo.jogador
	Input.action_press("ver_vida"); await _quadros(6); await foto("fechado"); await _quadros(18); await foto("abrindo"); await _quadros(60); await foto("aberto")
	RenderingServer.render_loop_enabled = true
	j.camera.set_physics_process(false); j.camera.set_process(false); j.camera.cam.fov = 25.0; await foto("perto")
	var antes := j.relogio.transform; j.camera.cam.fov = 34.0; j.relogio.global_transform = j.relogio.global_transform * Transform3D(Basis(Vector3.UP, 1.1), Vector3.ZERO); await foto("lado"); j.relogio.transform = antes; j.camera.set_physics_process(true); j.camera.set_process(true)
	Jogo.d.vida = 23.0; Jogo.d.hora = 23.0; await seg(1.5); await foto("noite")
	Input.action_release("ver_vida"); await seg(0.6); await foto("guardado")

func _quadros(n: int) -> void:
	for i in n: await get_tree().process_frame

## Placa em cada nível de fama e em cada tamanho de casa; telas do nome.
func c_placa20() -> void:
	RenderingServer.render_loop_enabled = false
	await comecar("gaia", 11.0); _limpar_bichos()
	Fama.batizar("Martelo Teimoso")
	var it := FabricaItem.novo_item("espada", {"lamina": FabricaItem.parte_crua("espada", "lamina", "chifre_demonio")}); it.qualidade = 4; Fama.peca(it)
	var j: Jogador = Jogo.jogador
	for n: int in [0, 1, 2, 3, 4, 5]:
		if so.size() and not str(n) in so: continue
		Jogo.d.forja.fama = float(Dados.fama.niveis[n].min)
		if n == 2: Jogo.d.upgrades.append("oficina"); Jogo.upgrades_mudaram.emit()
		if n == 4: Jogo.d.upgrades.append("grande_forja"); Jogo.upgrades_mudaram.emit()
		Jogo.forja_mudou.emit(); await levar(1.2, 8.5 if n < 4 else 10.0, 0.0); await _quadros(50); await foto("n%d" % n)
		if n in [3, 5]: await levar(0.6, -1.0 if n == 3 else -2.0, 0.0); await _quadros(50); await foto("dentro%d" % n)
	if so.is_empty() or "noite" in so: Jogo.d.hora = 22.5; Jogo.d.forja.fama = 8.0; Jogo.forja_mudou.emit(); await levar(1.2, 10.0, 0.0); await _quadros(60); await foto("noite")
	if so.is_empty() or "tela" in so:
		Jogo.ui.abrir(TelaFama.new()); await seg(0.4); await foto("tela"); await _quadros(2)
		for t: Node in Jogo.ui.find_children("*", "TelaFama", true, false): (t as Painel).fechar()
		await seg(0.2); Jogo.ui.abrir_pedidos(); await seg(0.4); await foto("pedidos")

## Onde o nome aparece: pausa, diário, mapa, conversa e freguês.
func c_nome20() -> void:
	RenderingServer.render_loop_enabled = false
	await comecar("gaia", 11.0); _limpar_bichos(); Fama.batizar("Martelo Teimoso"); Jogo.d.forja.fama = 9.0; Jogo.forja_mudou.emit()
	await levar(4, 9, 0.0)
	var fecha := func() -> void:
		for t: Node in Jogo.ui.find_children("*", "Control", true, false): if t is Painel: (t as Painel).fechar()
	if so.is_empty() or "a" in so:
		Jogo.ui.abrir(TelaPausa.new()); await seg(0.5); await foto("pausa"); fecha.call(); await seg(0.3)
		Jogo.ui.abrir_mapa(); await seg(0.6); await foto("mapa")
	else:
		var n: Npc = Jogo.mundo.find_children("*", "Npc", false, false).filter(func(x: Npc) -> bool: return x.id == "dona_cora")[0]
		n.estado(n.id).falas = 2; n.falar(); await seg(0.5); print("FALA ", Fama.fala_vila(1), " / ", Fama.fala_cliente()); await foto("conversa"); fecha.call(); await seg(0.3)
		var c := Cliente.pegar(); c.comecar(Vector3.ZERO); await levar(9.5, 4.5, 0.0); c.position = Vector3(8.6, 0, 1.0); Efeitos.fala(c, Fama.fala_cliente(), 2.3, 6.0); await _quadros(20); await foto("fregues")

## Quanto o relógio aberto custa, no mesmo lugar e ângulo.
func c_peso_relogio() -> void:
	await comecar("gaia", 12.0); _limpar_bichos(); await levar(4, 20, 0.0)
	Input.action_press("ver_vida"); await seg(1.5); print("PESO relógio aberto ", await _medir_quadro())
	Jogo.jogador.camera.set_process(false); Jogo.jogador.camera.set_physics_process(false)
	Jogo.jogador.relogio.visible = false; await seg(0.3); print("PESO sem ele ", await _medir_quadro())

## Relógio de vida: abre, cai a vida, fecha. g1 de dia, g3 de noite (rodam juntos).
func c_g1() -> void: await _abre_e_fecha(15.0, "De dia")
func c_g3() -> void: await _abre_e_fecha(23.0, "De noite")

func _abre_e_fecha(hora: float, quando: String) -> void:
	await comecar("gaia", hora); _limpar_bichos(); await levar(4, 20, 0.0); Acoes.trocar("controle"); await _quadros(40)
	_corta(); _dizer(quando + ": a tampa abre com o dedo"); await _quadros(12)
	Input.action_press("ver_vida"); await _quadros(100)
	_dizer("Preto: o coração. Azul: o número da vida"); Jogo.d.vida = 23.0; await _quadros(80)
	Input.action_release("ver_vida"); _dizer("Solta e fecha"); await _quadros(40)

func c_g2() -> void:
	await comecar("gaia", 11.0); _limpar_bichos(); Fama.batizar("Forja de Teste"); Jogo.ui.visible = false; await levar(1.2, 9.0, 0.0); await _quadros(60)
	_corta(); _dizer("Placa do barraco"); await _quadros(80)
	Fama.batizar("Martelo Teimoso"); _dizer("Mudou o nome, mudou a placa"); await _quadros(90)
	for n in [1, 2, 3, 4, 5]:
		if n == 2: Jogo.d.upgrades.append("oficina"); Jogo.upgrades_mudaram.emit()
		if n == 4: Jogo.d.upgrades.append("grande_forja"); Jogo.upgrades_mudaram.emit(); Jogo.jogador.position.z = 10.0
		Jogo.d.forja.fama = float(Dados.fama.niveis[n].min); Jogo.forja_mudou.emit(); _dizer("Fama: " + str(Dados.fama.niveis[n].nome).to_lower()); await _quadros(80)
	Jogo.d.hora = 22.0; _dizer("De noite"); await _quadros(100)

func c_creditos20() -> void:
	RenderingServer.render_loop_enabled = false
	await comecar("gaia", 11.0); var t := TelaOpcoes.new(); t.aba = 4; Jogo.ui.abrir(t); await seg(0.4)
	for b: Node in t.find_children("*", "Button", true, false): if (b as Button).text == "Créditos e licenças": (b as Button).pressed.emit(); break
	await seg(0.3); await foto("1")
# ---------------------------------------------------------------- 0.12
## Solta o ferreiro em cada telhado, anda, pula e desliza nos quatro rumos. Acusa quem atravessa, afunda ou prende.
func c_telhados() -> void:
	var ruins := 0; var provas := 0
	for mu: String in ["gaia", "mercurio"]:
		if so.size() and not mu in so: continue
		await comecar(mu, 10.0); _limpar_bichos()
		Acoes.trocar("toque"); Jogo.ui.visible = _filme
		var vistos := {}
		var voltas := 3 if mu == "gaia" else 1
		for volta in voltas:
			if volta > 0: Jogo.d.upgrades.append(["", "oficina", "grande_forja"][volta]); Jogo.upgrades_mudaram.emit(); await seg(0.6)
			for tl: StaticBody3D in get_tree().get_nodes_in_group("telhado"):
				if tl.is_queued_for_deletion() or not tl.is_inside_tree(): continue
				var casa: Node3D = tl.get_parent()
				var j: Jogador = Jogo.jogador; var e := j.get_world_3d().direct_space_state
				var cx := AABB(); var pri := true
				for cs: CollisionShape3D in tl.get_children(): for v: Vector3 in (cs.shape as ConvexPolygonShape3D).points:
					if pri: cx = AABB(v, Vector3.ZERO); pri = false
					else: cx = cx.expand(v)
				var chave := ("forja_n%d" % ForjaCasa.nivel() if casa is ForjaCasa else "casa") + "_%dx%dx%d" % [roundi(cx.size.x * 10), roundi(cx.size.z * 10), roundi(cx.end.y * 10)]
				if vistos.has(chave) or volta > 0 and not casa is ForjaCasa: continue
				vistos[chave] = true
				var piso := func(p: Vector3) -> float:
					var r := e.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 14.0, p + Vector3.DOWN * 14.0, 1, [j.get_rid()]))
					return r.position.y if not r.is_empty() else -99.0
				if so.has("par") and vistos.size() % 2 == 1 or so.has("impar") and vistos.size() % 2 == 0: continue
				var mal := []
				for lado: Vector2 in [Vector2(0.3, 0.3), Vector2(-0.3, -0.3), Vector2(0.0, 0.33), Vector2(0.33, 0.0)]:
					var c := casa.to_global(cx.get_center() + Vector3(cx.size.x * lado.x, 0, cx.size.z * lado.y))
					for g in 4:
						provas += 1
						j.global_position = Vector3(c.x, piso.call(c) + 0.6, c.z); j.velocity = Vector3.ZERO; j.agachado = false
						if j.estado != "livre": j._ir("livre")
						j.camera.guinada = casa.global_rotation.y + g * PI * 0.5; j.rotation.y = j.camera.guinada
						await seg(0.5)
						var ini := j.global_position; var y0: float = piso.call(ini)
						if absf(ini.y - y0) > 0.35: mal.append("caiu ao soltar %.2f" % (ini.y - y0))
						Acoes.direcao_toque = Vector2(0, -1); Input.action_press("correr")
						var fundo := 0.0; var andou := 0.0; var onde := ""
						for k in 80:
							if k == 25: j._buffer = "pular"; j._t_buffer = 0.2; Input.action_press("pular")
							if k == 29: Input.action_release("pular")
							if k == 60: Input.action_press("agachar")
							if k == 63: Input.action_release("agachar")
							await get_tree().physics_frame
							var fd := j.global_position.y - float(piso.call(j.global_position))
							if fd < -0.35:      # debaixo do beiral do vizinho, já no chão, não é atravessar
								var rr := e.intersect_ray(PhysicsRayQueryParameters3D.create(j.global_position + Vector3.UP * 14.0, j.global_position + Vector3.DOWN * 14.0, 1, [j.get_rid()]))
								if rr.collider.get_parent() != casa: fd = 0.0
								elif onde == "": onde = "k%d local %s" % [k, casa.to_local(j.global_position).snappedf(0.1)]
							fundo = minf(fundo, fd); andou = maxf(andou, Vector2(j.global_position.x - ini.x, j.global_position.z - ini.z).length())
						Acoes.direcao_toque = Vector2.ZERO; Input.action_release("correr")
						if fundo < -0.35: mal.append("afundou %.2f lado %s rumo %d %s" % [fundo, lado, g, onde])
						if andou < 0.9: mal.append("preso %.2f lado %s rumo %d" % [andou, lado, g])
				ruins += mal.size()
				print("TELHADO %s %s: %s" % [mu, chave, "ok" if mal.is_empty() else str(mal)])
				var c2 := casa.to_global(cx.get_center() + Vector3(cx.size.x * 0.2, 0, cx.size.z * 0.25))
				j.global_position = Vector3(c2.x, piso.call(c2) + 0.2, c2.z); j.velocity = Vector3.ZERO; j._empurra = Vector3.ZERO; j._ir("livre"); j._pulo = 0.0; j.camera.guinada = casa.global_rotation.y + 0.6; j.rotation.y = casa.global_rotation.y + 2.0
				await seg(0.9)
				if j.global_position.y < cx.position.y + casa.global_position.y - 0.3: ruins += 1; print("NÃO FICOU ", casa.to_local(j.global_position), " solto em ", casa.to_local(c2), " ", j.estado)
				await foto("%s_%s" % [mu, chave])
	print("TELHADOS: %d provas, %d ruins" % [provas, ruins])

## Filme curto da 0.12: HUD limpa, relógio, placa e telhado.
func c_t1() -> void:
	await comecar("gaia", 10.0); _limpar_bichos(); Acoes.trocar("toque")
	var j: Jogador = Jogo.jogador; Fama.batizar("Brasa Velha"); Fama.ganhar(7.0)
	await levar(0, 13.0, 0.0); await seg(2.5); _corta()
	_dizer("Botões soltos, sem fio, e a placa com o nome da forja")
	Acoes.direcao_toque = Vector2(0, -1); await seg(1.8); Acoes.direcao_toque = Vector2.ZERO; await seg(0.8)
	_pausa = true; await levar(20, 20, 2.0); Jogo.d.vida = 37.0; _pausa = false
	_dizer("Mão nova: fecha os dedos, abre a tampa, I a XX")
	Input.action_press("ver_vida"); await seg(2.6)
	for v: float in [58.0, 12.0]: Jogo.d.vida = v; await seg(1.1)
	Input.action_release("ver_vida"); await seg(0.7); Jogo.d.vida = 60.0
	for tl: StaticBody3D in get_tree().get_nodes_in_group("telhado"):
		var casa: Node3D = tl.get_parent()
		if not casa is ForjaCasa: continue
		_pausa = true; Jogo.d.upgrades.append("oficina"); Jogo.upgrades_mudaram.emit(); await seg(0.8)
		j.global_position = casa.to_global(Vector3(-4.6, 6.4, 1.2)); j.velocity = Vector3.ZERO; j.rotation.y = casa.global_rotation.y - PI * 0.5; j.camera.guinada = j.rotation.y + 0.9
		await seg(1.0); _pausa = false
		_dizer("Andar, pular e deslizar no telhado")
		var rumo := func(g: float) -> void: Acoes.direcao_toque = Vector2(0, -1).rotated(j.camera.guinada - g)
		rumo.call(casa.global_rotation.y - PI * 0.5); await seg(1.0)
		Input.action_press("pular"); await seg(0.12); Input.action_release("pular"); await seg(0.9)
		rumo.call(casa.global_rotation.y); await seg(0.7)
		rumo.call(casa.global_rotation.y + PI * 0.5); Input.action_press("correr"); await seg(0.6); Input.action_press("agachar"); await seg(0.1); Input.action_release("agachar"); await seg(1.0)
		rumo.call(casa.global_rotation.y + PI); await seg(1.4); Input.action_release("correr"); Acoes.direcao_toque = Vector2.ZERO; await seg(0.8)
		break

func _arma_de(tipo: String, mat: String) -> Dictionary:
	var it := Criativo.simples(tipo, mat); it.uid = int(Jogo.d.prox_uid); Jogo.d.prox_uid = it.uid + 1; Jogo.d.itens.append(it); return it

## Duas armas: parado, andando, cada golpe do combo no meio do corte, bolsa. Diz quem fere e de que mão.
func c_duplas() -> void:
	await comecar("gaia", 10.0); _limpar_bichos()
	var a := _arma_de("adaga", "minerio_ferro"); var b := _arma_de("adaga", "minerio_mercurio")
	Jogo.d.equipado = {"arma": a.uid}; Duplas.por(b)
	await levar(0, 16.0, PI); Jogo.ui.visible = false
	var j: Jogador = Jogo.jogador
	var olhar := func(g: float) -> void: j.camera.guinada = j.rotation.y + g
	olhar.call(PI - 0.5); await seg(1.2); await foto("frente")
	olhar.call(0.4); await seg(0.8); await foto("costas")
	for i in 5:
		j.folego = 100.0; olhar.call(PI - 0.6); await seg(0.05)
		j._combo = i; j._t_combo = 1.0; j.estado = "golpe"; j._atacar(false)      # como quem emenda o combo
		var g: Dictionary = j._golpe; var meio: float = (float(g.ativo[0]) + float(g.ativo[1])) * 0.5 / j._vel_ataque()
		await seg(meio); await foto("golpe%d_%s" % [i, str(g.anim).replace("~", "_esq")]); await seg(1.0)
	Acoes.direcao_toque = Vector2(0, -1); Input.action_press("correr"); await seg(0.8); await foto("correndo"); Input.action_release("correr"); Acoes.direcao_toque = Vector2.ZERO; await seg(0.6)
	var e1 := _arma_de("espada", "minerio_ferro"); var e2 := _arma_de("espada_curta", "minerio_ferro"); Jogo.equipar(e1); print("ESPADAS ", Duplas.por(e2), " ritmo ", Duplas.ritmo())
	olhar.call(PI - 0.5); await seg(0.8); await foto("espadas")
	var m1 := _arma_de("espadao", "minerio_ferro"); print("MONTANTE na esquerda: ", Duplas.motivo(Jogo.equipado("arma"), m1))
	Jogo.ui.visible = true; var inv := TelaInventario.new(); Jogo.ui.abrir(inv); await seg(0.6); inv._mostrar(Arte.ficha(a)); await seg(0.4); await foto("bolsa")
	inv._na_esquerda(a); await seg(0.4); print("BOLSA pôs a adaga na esquerda: ", int(Jogo.d.equipado.get("arma2", -1)) == int(a.uid))

## Só com botão de controle, como no GameSir: L3 corre, R3 desliza e agacha, RB trava, B rola.
func c_gamesir() -> void:
	await comecar("gaia", 10.0); _limpar_bichos(); await levar(-14.0, 12.0, PI * 0.5)
	var j: Jogador = Jogo.jogador; Acoes.trocar("controle")
	var falha := 0; var diz := func(c: bool, n: String) -> void: print(("OK " if c else "RUIM ") + n, "  estado=", j.estado, " v=%.1f" % Jogador.v2_de(j.velocity))
	var alavanca := func(v: float) -> void: var ev := InputEventJoypadMotion.new(); ev.axis = JOY_AXIS_LEFT_Y; ev.axis_value = v; Input.parse_input_event(ev)
	var toca := func(b: JoyButton) -> void: apertar_pad(b, true); await seg(0.08); apertar_pad(b, false)
	alavanca.call(-1.0); await seg(0.5); diz.call(Jogador.v2_de(j.velocity) < 4.2, "anda")
	await toca.call(JOY_BUTTON_LEFT_STICK); await seg(0.6); diz.call(Jogador.v2_de(j.velocity) > 5.5, "um clique no L3 corre")
	await toca.call(JOY_BUTTON_RIGHT_STICK); await seg(0.05); diz.call(j.estado == "deslizar", "R3 correndo desliza"); await foto("desliza")
	await seg(1.0); diz.call(Jogador.v2_de(j.velocity) > 5.5, "sai do deslize correndo")
	await toca.call(JOY_BUTTON_B); await seg(0.05); diz.call(j.estado == "rolar", "B correndo rola"); await seg(0.9)
	await toca.call(JOY_BUTTON_LEFT_STICK); await seg(0.5); diz.call(not Acoes.correndo(), "outro clique no L3 volta a andar")
	apertar_pad(JOY_BUTTON_B, true); await seg(1.3); diz.call(Jogador.v2_de(j.velocity) < 4.2, "B seguro só rola, não corre"); apertar_pad(JOY_BUTTON_B, false)
	await toca.call(JOY_BUTTON_LEFT_STICK); await seg(0.3)
	alavanca.call(0.0); await seg(0.7); diz.call(not Acoes.correndo(), "soltou o analógico, parou de correr")
	await toca.call(JOY_BUTTON_RIGHT_STICK); await seg(0.3); diz.call(j.agachado, "R3 parado agacha")
	await toca.call(JOY_BUTTON_RIGHT_STICK); await seg(0.3); diz.call(not j.agachado, "R3 de novo levanta")
	Criativo.criar_bicho("javali"); await seg(0.6)
	await toca.call(JOY_BUTTON_RIGHT_SHOULDER); await seg(0.2); diz.call(is_instance_valid(j.alvo_travado), "RB trava a mira"); await foto("mira")
	await toca.call(JOY_BUTTON_RIGHT_SHOULDER); await seg(0.2); diz.call(not is_instance_valid(j.alvo_travado), "RB de novo solta")
	await seg(0.4); await toca.call(JOY_BUTTON_A); await seg(0.12); diz.call(not j.is_on_floor(), "A pula"); await seg(1.0)
	for q: Array in [[JOY_AXIS_TRIGGER_LEFT, "aparar", "LT apara"], [JOY_AXIS_TRIGGER_RIGHT, "golpe", "RT ataca"]]:
		var ev := InputEventJoypadMotion.new(); ev.axis = q[0]; ev.axis_value = 1.0; Input.parse_input_event(ev); await seg(0.12)
		var foi: bool = j.estado == q[1]; ev = InputEventJoypadMotion.new(); ev.axis = q[0]; ev.axis_value = 0.0; Input.parse_input_event(ev); await seg(0.1); diz.call(foi or j.estado == q[1], q[2]); await seg(0.9)

## Tela virada: o furo da câmera finge estar na esquerda (normal) e na direita (invertida), com tela aberta durante a virada.
func c_lado() -> void:
	await comecar("gaia", 10.0); await levar(28, 6, 0.6)
	Acoes.dispositivo = "toque"; Acoes.dispositivo_mudou.emit("toque")
	var furo := Panel.new(); var sb := StyleBoxFlat.new(); sb.bg_color = Color.BLACK; sb.set_corner_radius_all(14); furo.add_theme_stylebox_override("panel", sb); furo.size = Vector2(28, 28)
	var cl := CanvasLayer.new(); cl.layer = 60; add_child(cl); cl.add_child(furo)
	for q: Array in [["normal", Vector4(46, 0, 0, 0), 8.0], ["invertida", Vector4(0, 0, 46, 0), get_viewport().get_visible_rect().size.x - 36.0]]:
		Arte.provar_recuo = q[1]; furo.position = Vector2(q[2], 346)
		await seg(0.6); await foto("hud_" + q[0])
	var t := TelaOpcoes.new(); t.aba = 3; Jogo.ui.abrir(t); await seg(0.4)
	t._mudar(3); Jogo.opcoes.orientacao = Ajustes.INVERTIDA; t._foco = 6; t.refazer(); await seg(0.3); t.rolagem.scroll_vertical = 0; await seg(0.1); await foto("opcao")
	await fechar()
	Jogo.ui.abrir(TelaInventario.new()); await seg(0.4)
	Arte.provar_recuo = Vector4(46, 0, 0, 0); furo.position.x = 8; await seg(0.5); await foto("bolsa_virou")
	Arte.provar_recuo = Vector4.ZERO; Jogo.opcoes.orientacao = Ajustes.VIRA_SOZINHA

# ---------------------------------------------------------------- 0.13: armadura pelos moldes
func _no_molde(f: TelaForja, i: int, n: int, golpes: int) -> void:
	await evento("usar_pocao"); await seg(1.0); await foto("%d_moldes" % i)
	f._usar_molde(Dados.forja.moldes[i]); await seg(1.0); await foto("%d_vazio" % i)
	for k in n:
		f._pegar("minerio_ferro"); f._soltar_material()
		if k == 0: await seg(1.0); await foto("%d_pouco" % i)
		await seg(0.25)
	await seg(1.0); await foto("%d_certo" % i)
	await evento("interagir"); await seg(0.5)
	while f.s.golpes < golpes and f.fase in [TelaForja.F.FOGO, TelaForja.F.BIGORNA]:
		await tocar(f, func() -> bool: return f.s.estado_calor() > 0.8)
		await evento("interagir"); await seg(0.3)
		if f.s.golpes == 0: await foto("%d_bigorna" % i)
		await tocar(f, func() -> bool: return f.s.golpes >= golpes or f.s.estado_calor() < 0.05, func(_g: int) -> Vector2: return f.sugestao())
		if f.s.golpes < golpes: await evento("aparar")
		await seg(0.2)
	await foto("%d_batido" % i)
	f._ir(TelaForja.F.TEMPERA); await seg(0.5); await mergulhar(f, "oleo"); await seg(2.0); await lixar(f); f._concluir(); await seg(0.3)

func _cortar_tudo(t: TelaMarcenaria) -> void:
	t._a_mao(); await seg(0.2)
	var mc: MesaDeCorte = t.get_child(-1); var n := 0
	while is_instance_valid(mc):
		if mc._fim < 0.0: mc.cortar_ate(Vector2(mc._x + 0.05, mc._ideal[mini(int(mc._x * 64) + 1, 64)] + 3.0 * sin(n * 0.2)), 1.0 / 60.0)
		n += 1
		if n == 60: await foto("corte_" + t.pid)
		await get_tree().process_frame

func _volta(cam: Camera3D, s: float) -> void:
	var j: Jogador = Jogo.jogador
	for a in int(s * 60.0):
		var g := j.rotation.y + PI + a / (s * 60.0) * TAU; var f := j.global_position + Vector3.UP * 0.95
		cam.look_at_from_position(f + Vector3(sin(g), 0.18, cos(g)) * 2.6, f); await get_tree().process_frame

func c_k1() -> void:
	await comecar("gaia", 10.0); _limpar_bichos()
	Jogo.dar("minerio_ferro", 12, true); Jogo.dar("couro_javali", 6, true)
	p.abrir_forja(); await seg(1.0)
	var f: TelaForja = p._forja
	_corta(); _dizer("Capacete: molde de cabeça na bigorna")
	await _no_molde(f, 0, 2, 16)
	await foto("a_acabar"); print("elmo ", f.tipo, " ", f._resultado.get("nota", 0), " ", f._resultado.get("causa", ""))
	_dizer("Forro de couro e pronto"); f._encaixe["forro"] = FabricaItem.parte_crua("elmo", "forro", "couro_javali"); f._montar_final(); await seg(1.6); await foto("b_elmo")
	Jogo.equipar(f._resultado.item); f.sair(); await seg(0.8); Jogo.ui.visible = false
	await levar(-14, 16, 0.6); var cam := _camera(40.0); await _volta(cam, 3.0); _fim_cena()

func c_k2() -> void:
	await comecar("gaia", 10.0); _limpar_bichos()
	for m: String in ["couro_javali", "fibra", "pena_dodo", "minerio_ferro"]: Jogo.dar(m, 12, true)
	var pj := Marcenaria.projetos(); var t := TelaMarcenaria.new(); Jogo.ui.abrir(t); await seg(0.5)
	t._abrir("sandalias", pj.sandalias); _corta(); _dizer("Sandália: o par se faz na mesa de madeira"); await seg(1.0); await foto("sand_pouco")
	t.mats = {"sola": "couro_javali", "tiras": "fibra", "asas": "pena_dodo"}; t._quanto("sola", 1); await seg(0.5); t._quanto("tiras", 1); await seg(0.5); t._quanto("asas", 1); await seg(0.9); await foto("sand_certo")
	await _cortar_tudo(t); await seg(1.4); await foto("sand_pronta")
	t._abrir("botas", pj.botas); _dizer("Bota: couro na mesa, um par"); await seg(0.7)
	t.mats = {"cano": "couro_javali", "correias": "fibra"}
	for q: String in ["cano", "cano", "correias"]: t._quanto(q, 1); await seg(0.5)
	await _cortar_tudo(t); await seg(1.4); await foto("bota_pronta")
	Jogo.equipar(t.feita.item); await fechar()
	p.abrir_forja(); await seg(1.0)
	var f: TelaForja = p._forja; _dizer("Metal da canela e da ponta: molde na bigorna")
	await _no_molde(f, 2, 2, 12); await foto("ref_solto")
	f._prender_reforco(f._bota_esperando()); _dizer("Preso na bota: um item só"); await seg(1.8); await foto("ref_preso")
	f.sair(); await seg(0.8); Jogo.ui.visible = false
	await levar(-14, 16, 0.6); var cam := _camera(40.0); await _volta(cam, 3.0); _fim_cena()
func _fim_cena() -> void: _grava = false

func c_k3() -> void:
	await comecar("gaia", 10.0); _limpar_bichos(); await levar(-14, 16, 0.6); Jogo.ui.visible = false
	var i := 0
	for q: Array in TelaCriativo.CONJUNTOS:
		_vestir_so("")
		for x: Array in q[1]: var it := Criativo.monta(x[0], x[1], 4); it.uid = Jogo.novo_uid(); Jogo.d.itens.append(it); Jogo.equipar(it); print("  ", it.nome, " ", it.atributos)
		await seg(0.6); await _tres("set%d" % i)
		Input.action_press("mover_frente"); Input.action_press("correr"); await seg(0.7); await _tres("set%d_corre" % i); Input.action_release("mover_frente"); Input.action_release("correr"); await seg(0.5)
		i += 1

# ---------------------------------------------------------------- 0.14: mundo aberto
## Pior ângulo de vários lugares do mundo, no Alto, e quem pesa nele. so=<mundo> escolhe; so=quem detalha.
func c_pior() -> void:
	var m := "gaia"
	for k: String in ["mercurio", "venus"]: if so.has(k): m = k
	await comecar(m, 11.0); Jogo.ui.visible = false
	for u: String in Dados.upgrades: Jogo.d.upgrades.append(u)
	Jogo.upgrades_mudaram.emit()
	Jogo.opcoes.qualidade = 2; Jogo.aplicar_opcoes(); await seg(0.3)
	var pior := [0, 0]; var g := 0.0; var onde := Vector2.ZERO
	var lugares: Array = {"gaia": [Vector2(0, 14), Vector2(24, -6), Vector2(41, -4), Vector2(-20, 10)], "mercurio": [Vector2(0, -12), Vector2(20, 10), Vector2(0, 40)], "venus": [Vector2(20, 10), Vector2(0, 10)]}[m]
	for l: Vector2 in lugares.slice(0, 1 if so.has("quem") else 9):
		await levar(l.x, l.y); var aqui := [0, 0]
		for k in 8:
			Jogo.jogador.camera.guinada = k * TAU / 8.0; await seg(0.4)
			var q: Array = await _medir_quadro()
			if q[0] > aqui[0]: aqui = q
			if q[0] > pior[0]: pior = q; g = k * TAU / 8.0; onde = l
		print("PIOR ", m, " ", l, " ", aqui)
	print("PIOR ", m, " TOTAL ", pior, " em ", onde)
	await levar(onde.x, onde.y); Jogo.jogador.camera.guinada = g; await seg(0.5); await foto(m)
	if not so.has("quem"): return
	pior = await _medir_quadro()
	Jogo.mundo.ambiente.sol.shadow_enabled = false; print("PIOR sem sombra ", await _medir_quadro()); 
	Jogo.mundo.ambiente.sol.shadow_enabled = true
	var gr := {}; var olho: Vector3 = Jogo.jogador.camera.cam.global_position; var planos: Array = Jogo.jogador.camera.cam.get_frustum()
	for n: Node in get_tree().root.find_children("*", "GeometryInstance3D", true, false):
		if not n.is_visible_in_tree(): continue
		var ml: Mesh = n.multimesh.mesh if n is MultiMeshInstance3D else n.mesh if n is MeshInstance3D else null
		if ml == null: continue
		var d := olho.distance_to(n.global_transform * n.get_aabb().get_center())
		if (n.visibility_range_begin > 0.0 and d < n.visibility_range_begin) or (n.visibility_range_end > 0.0 and d > n.visibility_range_end): continue
		var cx: AABB = n.global_transform * n.get_aabb()
		var dentro: bool = planos.all(func(pl: Plane) -> bool: return pl.distance_to(cx.get_support(-pl.normal)) < 0.0)
		var t := ml.get_faces().size() / 3
		if n is MultiMeshInstance3D: t *= n.multimesh.visible_instance_count if n.multimesh.visible_instance_count >= 0 else n.multimesh.instance_count
		var mt: Material = n.material_override if n.material_override else ml.surface_get_material(0)
		var vis := 0 if n.cast_shadow == 3 or not dentro else t * (2 if mt and mt.next_pass else 1)
		var som := 0 if n.cast_shadow == 0 or d > 48.0 else t
		if vis + som < 700: continue
		var k: Node = n
		while k != Jogo.mundo and k.get_parent() and k.get_script() == null: k = k.get_parent()
		gr["%s/%s@%d%s" % [str(k.get_script().get_global_name()) if k.get_script() else "?", n.name, n.get_instance_id() % 997, " x%d" % n.multimesh.visible_instance_count if n is MultiMeshInstance3D else ""]] = [vis + som, vis, som, int(d)]
	var ks := gr.keys(); ks.sort_custom(func(a: String, b: String) -> bool: return gr[a][0] > gr[b][0])
	for k: String in ks.slice(0, 45): print("QUEM ", k, " ", gr[k])


## Terra aberta: atravessa de Gaia a Mercúrio a pé e diz quanto custou cada etapa.
func _ao_longo(t: float, lado := 0.0) -> Vector2:
	var pa: Passo = Jogo.terra.passo
	return Vector2(pa.position.x + pa.eixo(t) + lado, pa.position.z - t * pa.comp)

func c_terra() -> void:
	await comecar("mercurio" if so.has("venus") else "gaia")
	if so.has("venus"): Jogo.d.bosses.append("serpente_dupla"); await levar(0, -100, 0.0); await seg(0.3)
	var te: Terra = Jogo.terra; var j: Jogador = Jogo.jogador; var pa := te.passo
	var volta := so.has("volta")
	print("TERRA fechada ", not te.aberto(), " limite ", te.limitar(Vector2(0, -90), 0.475))
	for g: float in [0.0]:
		if not so.has("venus"): await levar(0, -60, 0.0); await foto("terra_portao_fechado")
	Jogo.d.contadores["pecas_forjadas"] = 1
	te.pior_passo = 0.0
	await seg(1.0)
	var lista := [-0.30, -0.12, 0.05, 0.16, 0.27, 0.38, 0.47, 0.55, 0.66, 0.78, 0.9, 1.05, 1.2]
	var fatia := 0
	for x: String in so: if x.is_valid_int(): fatia = int(x)
	for i in range(fatia, lista.size(), 3) if fatia < 3 else []:
		var t: float = lista[i]; var p := _ao_longo(t); var q := _ao_longo(t + 0.06)
		var g := atan2(-(q.x - p.x), -(q.y - p.y))
		var meu: Mundo = Jogo.mundo
		j.global_position = Vector3(p.x, meu.altura(p.x, p.y) + 0.3, p.y); j.velocity = Vector3.ZERO
		j.rotation.y = g; j.camera.guinada = g; j.camera.global_position = j.global_position + Vector3.UP * 1.5
		await seg(1.0)
		var m := await _medir_quadro()
		print("TERRA t=%.2f mundo %s y %.2f (chão %.2f) vizinho %s falta %s pior %.1f ms quadro %s" % [t, Jogo.mundo.id, j.global_position.y, Jogo.mundo.altura(j.global_position.x, j.global_position.z), str(te.vizinho.id) if is_instance_valid(te.vizinho) else "-", te.vizinho.falta() if is_instance_valid(te.vizinho) else false, te.pior_passo, m])
		te.pior_passo = 0.0
		await foto("terra_%02d" % i)
	print("ETAPAS ", Jogo.mundo.id, " ", Jogo.mundo._marcos)
	await levar(0, 0); await seg(3.0)
	print("TERRA longe: vizinho ", te.vizinho, " lixo ", te._lixo.size(), " lembra ", te.lembra.keys())

## Quem desenha o quê no desfiladeiro: esconde um grupo por vez e diz quantas chamadas somem.
func c_passo_custo() -> void:
	await comecar(); Jogo.d.contadores["pecas_forjadas"] = 1; Jogo.d.bosses.append("serpente_dupla")
	var j: Jogador = Jogo.jogador; await seg(0.5)
	for t: float in [0.35, 0.47, 0.60, 0.66]:
		var p := _ao_longo(t); var q := _ao_longo(t + 0.06); var g := atan2(-(q.x - p.x), -(q.y - p.y))
		j.global_position = Vector3(p.x, Jogo.mundo.altura(p.x, p.y) + 0.3, p.y); j.rotation.y = g; j.camera.guinada = g; j.camera.global_position = j.global_position + Vector3.UP * 1.5
		await seg(1.2)
		var te: Terra = Jogo.terra; var tudo_: Array = await _medir_quadro(); var gr := {}
		print("PASSO t=%.2f %s total %s visíveis %s %s" % [t, Jogo.mundo.id, tudo_, te.ativo.visible, te.vizinho.visible if te.vizinho else "-"])
		for n: Node in te.find_children("*", "GeometryInstance3D", true, false) + Jogo.ui.find_children("*", "CanvasItem", false, false):
			if not n.is_visible_in_tree(): continue
			var c: Node = n; while c.get_parent() != te and not c.get_parent() is Mundo and not c.get_parent() is Passo and c != Jogo.ui and c.get_parent() != Jogo.ui: c = c.get_parent()
			var pai: String = "ui" if c.get_parent() == Jogo.ui else "passo" if c.get_parent() is Passo else c.get_parent().id if c.get_parent() is Mundo else "terra"
			var nome: String = pai + "/" + (str(c.get_script().get_global_name()) if c.get_script() else str(c.name).rstrip("0123456789@_"))
			if c is Passo: nome = "passo/raiz"
			if n is NoColeta or n.get_parent() is NoColeta: nome = pai + "/NoColeta"
			if not gr.has(nome): gr[nome] = []
			gr[nome].append(n)
		get_tree().paused = true
		var l: Array = []
		for k: String in gr:
			for n: Node in gr[k]: n.visible = false
			var m: Array = await _medir_quadro(); l.append([tudo_[1] - m[1], tudo_[0] - m[0], k, gr[k].size()])
			for n: Node in gr[k]: n.visible = true
		get_tree().paused = false
		l.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
		for x: Array in l.slice(0, 16): print("   ", x)

## Corre pelo desfiladeiro com as teclas de verdade até a fração `ate`; desliza nos pontos de `escorrega`.
var _escuro_visto := 0
var _pior_quadro := 0.0
func _correr_passo(ate: float, escorrega: Array = []) -> float:
	var te: Terra = Jogo.terra; var j: Jogador = Jogo.jogador; var ini := te.caminho(Vector2(j.global_position.x, j.global_position.z)); var s := signf(ate - ini)
	Input.action_press("mover_frente"); Input.action_press("correr")
	var t := ini; var parado := 0; var antes := Engine.get_process_frames()
	while (ate - t) * s > 0.0 and Engine.get_process_frames() - antes < 3600:
		var pa := te.passo; var q := t + 0.05 * s
		var alvo := Vector2(pa.position.x + pa.eixo(q), pa.position.z - q * pa.comp); var d := alvo - Vector2(j.global_position.x, j.global_position.z)
		j.camera.guinada = lerp_angle(j.camera.guinada, atan2(-d.x, -d.y), 0.07)
		if p._ocupado: _escuro_visto += 1
		if not escorrega.is_empty() and (t - float(escorrega[0])) * s > 0.0: escorrega.pop_front(); acao("agachar", 0.1)
		await get_tree().process_frame
		var n := te.caminho(Vector2(j.global_position.x, j.global_position.z)); parado = parado + 1 if absf(n - t) < 0.0002 else 0; t = n
		if parado == 90: print("PRESO em ", t, " ", j.global_position, " ", j.estado)
	for a: String in ["mover_frente", "correr"]: Input.action_release(a)
	return (Engine.get_process_frames() - antes) / 60.0

func c_anda() -> void:
	await comecar(); _limpar_bichos()
	Jogo.d.contadores["pecas_forjadas"] = 1
	var te: Terra = Jogo.terra
	await levar(0, -56, 0.0)
	print("ida ", await _correr_passo(0.4, [0.1]), " s; mundo ", Jogo.mundo.id, " pior ", te.pior_passo)
	Jogo.salvar(); var guardado: Vector3 = Jogo.jogador.global_position
	p.voltar_menu(); await seg(1.5); p.continuar(SLOT); await seg(1.5)
	te = Jogo.terra
	print("VOLTOU no meio: ", Jogo.mundo.id, " ", guardado, " -> ", Jogo.jogador.global_position, " t ", te.caminho(Vector2(Jogo.jogador.global_position.x, Jogo.jogador.global_position.z)))
	_escuro_visto = 0; te.pior_passo = 0.0
	print("ida2 ", await _correr_passo(1.25), " s; mundo ", Jogo.mundo.id, " d.mundo ", Jogo.d.mundo, " livres ", Jogo.d.mundos_livres, " pior ", te.pior_passo, " pos ", Jogo.jogador.global_position)
	await levar(0, 20, 0.0); await seg(1.0); print("longe da boca, vizinho ", te.vizinho)
	await levar(0, 74, PI); te.pior_passo = 0.0
	print("volta ", await _correr_passo(-0.2, [0.8]), " s; mundo ", Jogo.mundo.id, " d.mundo ", Jogo.d.mundo, " pior ", te.pior_passo, " pos ", Jogo.jogador.global_position)
	for w: Mundo in [Jogo.mundo, te.vizinho]:
		if not is_instance_valid(w): continue
		var ms: Array = w._marcos.keys(); ms.sort_custom(func(x: String, y: String) -> bool: return w._marcos[x] > w._marcos[y])
		print("etapas de ", w.id, ": ", ms.slice(0, 9).map(func(k: String) -> String: return "%s %.0f" % [k, w._marcos[k]]))
	print("tela preta em quadros: ", _escuro_visto, " bichos ", Jogo.mundo.get_children().filter(func(n: Node) -> bool: return n is Mob).size())

## Mercúrio -> Vênus -> Mercúrio -> perto de Gaia -> longe -> perto: nada de tela preta, e a forja volta sem ser refeita.
func c_anda2() -> void:
	await comecar("mercurio", 10.0); _limpar_bichos()
	Jogo.d.bosses.append("serpente_dupla"); var te: Terra = Jogo.terra
	await levar(0, -96, 0.0); await seg(0.3); te.pior_passo = 0.0
	print("ida ", await _correr_passo(1.25, [0.1]), " s; mundo ", Jogo.mundo.id, " d.mundo ", Jogo.d.mundo, " livres ", Jogo.d.mundos_livres, " pior ", te.pior_passo, " pos ", Jogo.jogador.global_position)
	te.pior_passo = 0.0
	print("volta ", await _correr_passo(-0.3, [0.8]), " s; mundo ", Jogo.mundo.id, " pior ", te.pior_passo)
	for k in 2:
		te.pior_passo = 0.0; await levar(0, 100, PI); await seg(4.0)
		print("perto de Gaia: vizinho ", te.vizinho.id if te.vizinho else "-", " falta ", te.vizinho.falta() if te.vizinho else "-", " pior ", te.pior_passo, " forja guardada ", te.guardados.keys())
		if te.vizinho:
			var w := te.vizinho; var ms: Array = w._marcos.keys(); ms.sort_custom(func(x: String, y: String) -> bool: return w._marcos[x] > w._marcos[y])
			print("  etapas: ", ms.slice(0, 7).map(func(q: String) -> String: return "%s %.0f" % [q, w._marcos[q]]))
		te.pior_passo = 0.0; await levar(0, -60, 0.0); await seg(2.0)
		print("longe: vizinho ", te.vizinho.id if te.vizinho else "-", " pior ", te.pior_passo, " guardados ", te.guardados.keys())
	print("tela preta em quadros: ", _escuro_visto)

## Corre por pontos do mundo de agora, com as teclas de verdade.
func _correr_ate(pts: Array, limite := 40.0) -> bool:
	var j: Jogador = Jogo.jogador; var fim := Engine.get_process_frames() + int(limite * 60.0)
	Input.action_press("mover_frente"); Input.action_press("correr")
	for q: Vector2 in pts:
		while Vector2(j.global_position.x, j.global_position.z).distance_to(q) > 1.6 and Engine.get_process_frames() < fim:
			var d := q - Vector2(j.global_position.x, j.global_position.z)
			j.camera.guinada = lerp_angle(j.camera.guinada, atan2(-d.x, -d.y), 0.07)
			if p._ocupado: _escuro_visto += 1
			await get_tree().process_frame
	for a: String in ["mover_frente", "correr"]: Input.action_release(a)
	return Engine.get_process_frames() < fim

## Sai da água por todos os lados: do meio do lago e do rio, sempre em linha reta, sem prender nem furar o chão com a lente.
func c_nado() -> void:
	await comecar("gaia", 10.0); _limpar_bichos()
	var j: Jogador = Jogo.jogador; var qual := int(so[0]) if not so.is_empty() else 0; var mau := 0; var lente := 9.0
	for i in range(qual, 18, 2):
		var de: Vector2 = [Vector2(-88, 37), Vector2(-70, -2), Vector2(-99, -40)][i / 6]; var ang := TAU * (i % 6) / 6.0 + 0.3
		j.global_position = Vector3(de.x, -1.2, de.y); j.folego = 100.0; await seg(0.7)
		var boia := j.estado; Input.action_press("desviar"); var fundo := 9.0
		var ate := de + Vector2.from_angle(ang) * (38.0 if i < 6 else 17.0); var n := 0
		var molhado: bool = Jogo.mundo.alaga(Vector3(ate.x, 0, ate.y)); var seco := 0      # rio acima: o ponto de chegada também é água
		while n < 1500 and seco < 30 and Vector2(j.global_position.x, j.global_position.z).distance_to(ate) > 1.8:
			seco = seco + 1 if j.estado == "livre" and j.imerso <= 0.0 else 0
			if n == 60: Input.action_release("desviar")
			var d := ate - Vector2(j.global_position.x, j.global_position.z); j.camera.guinada = lerp_angle(j.camera.guinada, atan2(-d.x, -d.y), 0.1)
			Input.action_press("mover_frente"); await get_tree().process_frame; n += 1
			var c := j.camera.cam.global_position; lente = minf(lente, c.y - Jogo.mundo.altura(c.x, c.z)); fundo = minf(fundo, j.global_position.y)
		Input.action_release("mover_frente"); Input.action_release("desviar"); await seg(0.3)
		var bom: bool = boia == "nadar" and n < 1500 and j.estado == ("nadar" if molhado else "livre"); mau += 0 if bom else 1
		print("NADO %s %d de %s boia=%s fundo=%.1f em %.1f s fim=%s %s" % ["OK" if bom else "FALHA", i, de, boia, fundo, n / 60.0, j.estado, j.global_position])
	print("NADO saídas ruins ", mau, " lente acima do chão no pior ", lente)

## Filme da 0.17: trapiche, salto, nado, mergulho no quartzo, volta e saída; depois o mercúrio, que não é água.
func c_kb() -> void:
	await comecar("gaia", 10.0); _limpar_bichos(); _salto = 3
	var j: Jogador = Jogo.jogador; await levar(-52, 30, -80.0); j.camera.guinada = PI * 0.5; j.camera.inclina = -0.28; await seg(0.6); _corta()
	_dizer("Lago fundo em Gaia: corro no trapiche e salto"); await _correr_ate([Vector2(-61, 33.4), Vector2(-71.5, 34.3)], 6.0)
	Input.action_press("mover_frente"); Input.action_press("pular"); await seg(0.3); Input.action_release("pular"); await seg(1.0)
	_dizer("Boiar e nadar: em cima o fôlego volta"); await seg(1.2); Input.action_release("mover_frente"); await seg(1.0); await _correr_ate([Vector2(-84, 40)], 6.0)
	_dizer("Mergulho: segurar Rolar"); Input.action_press("desviar"); await seg(1.2); await _correr_ate([Vector2(-85, 43.8)], 5.0); await seg(0.8)
	Input.action_release("desviar"); _dizer("Soltou, sobe sozinho; Pulo sobe mais rápido"); Input.action_press("pular"); await seg(1.6); Input.action_release("pular"); await seg(1.0)
	_dizer("Saída pela margem"); await _correr_ate([Vector2(-84, 68)], 12.0); await seg(0.6); _pausa = true
	await levar(-58, -4, 0.0); j.camera.guinada = PI * 0.5; await seg(0.6); _pausa = false
	_dizer("O rio que sai do lago também tem fundo"); await _correr_ate([Vector2(-82, -5)], 12.0); await seg(0.5); _fim_cena()

func c_kc() -> void:
	await comecar("mercurio", 10.0); _limpar_bichos(); _salto = 3
	var j: Jogador = Jogo.jogador; await levar(-18, 20, 0.0); j.camera.guinada = PI * 0.5; await seg(0.6); _corta()
	_dizer("Mercúrio líquido não é água: não boia, queima e envenena"); await _correr_ate([Vector2(-30, 22)], 5.0); await seg(1.2); await _correr_ate([Vector2(-18, 20)], 5.0); _fim_cena()
	print("KC estado ", j.estado, " coração ", Jogo.d.coracoes if Jogo.d.has("coracoes") else "")

func _d2(p: Vector3) -> Vector2: return Vector2(p.x, p.z)

## 0.18: tudo o que tem de valer nas casas, rodando de verdade.
func c_furto() -> void:
	await comecar("gaia", 20.5); _limpar_bichos()
	var j: Jogador = Jogo.jogador; var ruins := 0
	for h: Array in [["taverna_gaia", 20.6], ["casa_marta", 23.5], ["casa_cora", 12.0], ["casa_baltar", 23.5]]:
		Jogo.d.hora = h[1]; var p := PortaCasa.de(h[0]); await levar(p.fora(1.2).x, p.fora(1.2).z); await seg(2.0)
		var antes := j.global_position; p.entrar(); await seg(1.0)
		var s: Sala = Jogo.mundo.sala
		if s == null: ruins += 1; print("CASA FALHA não abriu ", h); continue
		Jogo.salvar(); var guardou: Vector3 = Jogo.d.pos
		await seg(9.0); print("CASA ", h, " gente ", s.gente().map(func(n: Npc) -> String: return "%s:%s" % [n.id, n._posto.get("gesto", "anda")]))
		var salas := Jogo.terra.get_children().filter(func(x: Node) -> bool: return x is Sala).size()
		# Correr contra as quatro paredes e os móveis nunca sai da sala.
		for a in 6: j.camera.guinada = a * TAU / 6.0; Input.action_press("mover_frente"); await seg(0.9); Input.action_release("mover_frente")
		var q: Vector3 = s._casca.to_local(j.global_position); var bom := absf(q.x) < s.meia.x and absf(q.z) < s.meia.y and absf(q.y) < 1.2 and guardou.y > -5.0 and salas <= 4
		if h[0] == "taverna_gaia":
			var ouro := int(Jogo.d.ouro); var rel := Gente.relacao("zefa")
			_por_perto(s.ponto(Vector3(-2.7, 0.05, 1.2))); await seg(0.4)
			var v := s.olheiros().map(func(n: Npc) -> String: return n.id); print("CASA rótulo ", s._rotulo_furto(0)); s.roubar(0); await seg(0.6)
			print("CASA furto visto por ", v, " ouro ", int(Jogo.d.ouro) - ouro, " relação ", rel, " -> ", Gente.relacao("zefa"), " modos ", s.gente().map(func(n: Npc) -> String: return n.id + ":" + n.reacao.modo), " alarme ", s.alarme)
			bom = bom and int(Jogo.d.ouro) - ouro == 18 and Gente.relacao("zefa") < rel and s.alarme and s._rotulo_furto(0) == ""
			await seg(6.0); print("CASA depois ", s.gente().map(func(n: Npc) -> String: return n.id + ":" + n.reacao.modo))
		s.sair(); await seg(1.0)
		if h[0] == "taverna_gaia":
			var g: Array = Jogo.mundo.get_children().filter(func(n: Node) -> bool: return n is Npc and n.reacao.modo == "lutar"); print("CASA guarda na rua ", g.map(func(n: Npc) -> String: return n.id)); bom = bom and not g.is_empty()
			for n: Npc in g: n.reacao._acabar()
		bom = bom and Jogo.mundo.sala == null and Jogo.mundo.ambiente.visible and absf(j.global_position.y) < 2.0 and j.global_position.distance_to(antes) < 5.0
		print("CASA ", "OK " if bom else "FALHA ", h, " lugar na sala ", q, " salvo ", guardou, " salas ", salas); ruins += 0 if bom else 1
	# Bater em alguém lá dentro: quem apanha reage, quem vê também.
	for n in Jogo.mundo.get_children(): if n is Npc: n._ausente = 0.0; if n.reacao.ativa(): n.reacao._acabar()
	Jogo.d.hora = 20.6; var t := PortaCasa.de("taverna_gaia"); await levar(t.fora().x, t.fora().z); await seg(1.0); t.entrar(); await seg(8.0)
	var sala: Sala = Jogo.mundo.sala; var lino: Npc = sala.gente().filter(func(n: Npc) -> bool: return n.id == "lino")[0]
	print("CASA lino toca ", lino._musica != null and lino._musica.volume_db > -30.0)
	lino.levar_golpe({"dano": 6.0, "origem": j.global_position}); await seg(1.2)
	print("CASA briga ", sala.gente().map(func(n: Npc) -> String: return n.id + ":" + n.reacao.modo), " música ", lino._musica.volume_db)
	# Desmaiar lá dentro volta para a rua.
	Jogo.d.vida = 0.5; j.levar_golpe({"dano": 99.0, "origem": j.global_position + Vector3(1, 0, 0), "empurra": 1.0}); await seg(9.0)
	var ok: bool = Jogo.mundo.sala == null and Jogo.mundo.ambiente.visible and j.global_position.y > -5.0; print("CASA desmaio ", "OK " if ok else "FALHA ", j.global_position); ruins += 0 if ok else 1
	print("CASA ruins ", ruins)

func _por_perto(p: Vector3) -> void: Jogo.jogador.global_position = p

func c_kd() -> void:
	await comecar("gaia", 20.6); _limpar_bichos(); _salto = 3; Jogo.d.ouro = 60; Jogo.d.vida = 40.0
	var j: Jogador = Jogo.jogador; var p := PortaCasa.de("taverna_gaia"); var g := p.global_transform.basis.get_euler().y
	await levar(p.fora(9.0).x, p.fora(9.0).z, g); j.camera.inclina = -0.2; await seg(1.0); _corta()
	_dizer("Taverna do Javali Manco: entro pela porta"); await _correr_ate([_d2(p.fora(1.3))], 5.0); p.entrar(); await seg(0.8)
	var s: Sala = Jogo.mundo.sala; var c := s._casca.rotation.y
	_dizer("Por dentro: gente sentada, lareira e bardo no palco"); await _correr_ate([_d2(s.ponto(Vector3(-2.2, 0, 1.0))), _d2(s.ponto(Vector3(0.9, 0, 0.6)))], 5.0)
	j.camera.guinada = c - 0.55; await seg(2.5); await _correr_ate([_d2(s.ponto(Vector3(2.6, 0, -1.6)))], 4.0); j.camera.guinada = c - 0.8; _dizer("Lino toca alaúde à noite aqui dentro; à tarde, na praça"); await seg(3.0)
	_dizer("Comer no balcão cura"); await _correr_ate([_d2(s.ponto(Vector3(-2.6, 0, -0.9)))], 5.0); j.camera.guinada = c + 1.0; await seg(0.6); s._comer(); await seg(1.4)
	_dizer("Roubo a gaveta com gente olhando"); await _correr_ate([_d2(s.ponto(Vector3(-2.6, 0, 1.2)))], 4.0); j.camera.guinada = c + 0.6; await seg(1.2); s.roubar(0); await seg(1.0)
	_dizer("Quem viu reage: uns lutam, outros fogem"); j.camera.guinada = c - 0.4; await seg(3.5)
	s.sair(); await seg(0.6); _dizer("E o guarda me espera na rua"); await seg(3.0); _pausa = true
	for n in Jogo.mundo.get_children(): if n is Npc and n.reacao.ativa(): n.reacao._acabar()
	Jogo.d.hora = 23.6; var m := PortaCasa.de("casa_marta"); await levar(m.fora(5.0).x, m.fora(5.0).z, m.global_transform.basis.get_euler().y); await seg(2.0); _pausa = false
	_dizer("Casa de Marta tarde da noite"); await _correr_ate([_d2(m.fora(1.3))], 4.0); m.entrar(); await seg(1.0); s = Jogo.mundo.sala; c = s._casca.rotation.y
	_dizer("Ela e o filho dormem: aqui ninguém vê"); await _correr_ate([_d2(s.ponto(Vector3(1.4, 0, 0.4)))], 4.0); j.camera.guinada = c - 0.35; await seg(2.5); await _correr_ate([_d2(s.ponto(Vector3(2.6, 0, 1.6)))], 4.0); s.roubar(1); await seg(1.6)
	s.sair(); await seg(1.6); _fim_cena()

## 0.18: casas e taverna por dentro. so=<sala>,<hora>
func c_casa() -> void:
	var sid: String = so[0] if not so.is_empty() else "taverna_gaia"; var h := float(so[1]) if so.size() > 1 else 20.5
	await comecar("mercurio" if Dados.npcs.moradores[Dados.casas[sid].dono].mundo == "mercurio" else "gaia", h); _limpar_bichos()
	var j: Jogador = Jogo.jogador; var p := PortaCasa.de(sid); var f := p.fora(6.0); Jogo.d.ouro = 80
	await levar(f.x, f.z, p.global_transform.basis.get_euler().y); await seg(1.0); await foto(sid + "_a_fora")
	await levar(p.fora(1.0).x, p.fora(1.0).z, p.global_transform.basis.get_euler().y); await seg(0.5)
	print("CASA pronta antes de abrir ", is_instance_valid(p.sala) and not p.sala.falta(), " rótulo ", j.interagivel.rotulo() if j.interagivel else "nada")
	var t0 := Time.get_ticks_msec(); p.entrar(); while Jogo.mundo.sala == null: await get_tree().process_frame
	print("CASA abriu em ms ", Time.get_ticks_msec() - t0); await seg(1.2)
	var s: Sala = Jogo.mundo.sala; print("CASA gente ", s.gente().map(func(n: Npc) -> String: return n.id), " peso ", await _medir_quadro())
	await foto(sid + "_b_entrada")
	for q: Array in [["c", Vector3(0.8, 0, 0.6), 0.0], ["d", Vector3(0.6, 0, -0.6), 0.9], ["e", Vector3(1.0, 0, 1.2), -1.0], ["f", Vector3(0, 0, -0.8), PI]]:
		j.global_position = s.ponto(q[1] + Vector3.UP * 0.05); j.camera.guinada = s._casca.rotation.y + float(q[2]); j.rotation.y = j.camera.guinada; await seg(1.0); await foto(sid + "_" + str(q[0]))
	s.sair(); await seg(1.0); print("CASA saiu ", j.global_position, " porta ", p.fora(), " sala ", Jogo.mundo.sala, " mundo visível ", Jogo.mundo.visible); await foto(sid + "_z_rua")

## 0.17: água funda. Fotos do lago, do rio, do nado e do mergulho.
func c_agua() -> void:
	await comecar("gaia", 10.0); _limpar_bichos()
	var j: Jogador = Jogo.jogador
	await levar(-50, 24, -80.0); j.camera.inclina = -0.22; await seg(0.8); await foto("a_margem")
	await levar(-52, 2, -80.0); j.camera.inclina = -0.40; await seg(0.5); await foto("b_rio")
	await levar(-57, 33, -90.0); j.camera.inclina = -0.25; await seg(0.5); await _correr_ate([Vector2(-62, 33.5), Vector2(-71, 34.2)], 6.0); await foto("c_trapiche")
	await _correr_ate([Vector2(-79, 36)], 4.0); await seg(0.2); print("NADO estado ", j.estado, " y ", j.global_position.y); await foto("d_boia")
	Input.action_press("mover_frente"); await seg(1.2); await foto("e_nada"); 
	j.camera.guinada += 1.5; await seg(0.6); await foto("f_lado"); Input.action_release("mover_frente")
	Input.action_press("desviar"); await seg(0.5); await foto("g_desce"); Input.action_press("mover_frente"); await seg(1.0); await foto("h_fundo")
	Input.action_release("mover_frente"); await seg(1.0); print("NADO fundo y ", j.global_position.y, " chao ", Jogo.mundo.altura(j.global_position.x, j.global_position.z), " folego ", j.folego, " cam ", j.camera.cam.global_position.y); await foto("i_leito")
	Input.action_release("desviar"); await seg(4.0); print("NADO boia y ", j.global_position.y, " ", j.estado)
	print("NADO margem ", await _correr_ate([Vector2(-84, 66)], 15.0), " ", j.estado, " ", j.global_position); await foto("j_sai")

## 0.16: Gaia -> Mercúrio -> Vênus numa tomada só.
func c_ka() -> void:
	await comecar("gaia", 10.0); _limpar_bichos(); _salto = 6
	Jogo.d.contadores["pecas_forjadas"] = 1; Jogo.d.bosses.append("serpente_dupla")
	await levar(0, -70, 0.0); await seg(0.6)
	Jogo.terra.pior_passo = 0.0; _corta(); await _correr_passo(1.12)
	print("mercúrio ", await _correr_ate([Vector2(0, 84), Vector2(0, -14), Vector2(3.4, -24), Vector2(5.2, -36), Vector2(9, -54), Vector2(9, -64), Vector2(-6, -92), Vector2(0, -122)], 70.0))
	await _correr_passo(1.2); await _correr_ate([Vector2(6, 100), Vector2(0, 80), Vector2(0, 54)]); _fim_cena()
	print("KA fim em ", Jogo.mundo.id, " ", Jogo.jogador.global_position, " preto ", _escuro_visto, " pior ", Jogo.terra.pior_passo)

func c_k4() -> void:
	await comecar("gaia", 10.0); _limpar_bichos()
	Jogo.d.contadores["pecas_forjadas"] = 1
	await levar(0, -62, 0.0); await seg(0.6)
	_corta(); await _correr_passo(0.52, [0.08, 0.36]); _fim_cena()

func c_k5() -> void:
	await comecar("gaia", 10.0); _limpar_bichos()
	Jogo.d.contadores["pecas_forjadas"] = 1
	var pa := Jogo.terra.passo; var v := _ao_longo(0.44)
	Jogo.jogador.global_position = Vector3(v.x, Jogo.mundo.altura(v.x, v.y) + 0.2, v.y); var q := _ao_longo(0.5); Jogo.jogador.camera.guinada = atan2(-(q.x - v.x), -(q.y - v.y))
	for i in 400: await get_tree().process_frame
	_corta(); await _correr_passo(1.14, [0.7, 1.0]); _fim_cena()

func c_k6() -> void:
	await comecar("mercurio", 10.0); _limpar_bichos()
	await levar(0, 74, 0.0)
	var b: Array = []
	for i in 2: b.append(Jogo.mundo.nascer("dodo", Vector3(-1.6 + 3.2 * i, 0, 65)))
	await seg(0.5); _corta()
	for k in 26:
		var a: Node3D = Combate.mais_perto(Jogo.jogador.global_position, Jogo.jogador.camera.frente(), 30.0, 360.0)
		if a == null: break
		var d := a.global_position - Jogo.jogador.global_position
		Jogo.jogador.camera.guinada = lerp_angle(Jogo.jogador.camera.guinada, atan2(-d.x, -d.z), 0.6)
		if d.length() > 2.1: Input.action_press("mover_frente"); Input.action_press("correr"); await seg(0.12); continue
		for q: String in ["mover_frente", "correr"]: Input.action_release(q)
		await acao("desviar" if k % 9 == 8 else "atacar", 0.06); await seg(0.24)
	for q: String in ["mover_frente", "correr"]: Input.action_release(q)
	Input.action_press("ver_vida"); await seg(2.2); Input.action_release("ver_vida"); await seg(0.6); _fim_cena()

## O mesmo passeio antes e depois: de longe, de lado e no chão de cada mundo.
const PASSEIO := {"gaia": [[0, 14, 0.0], [0, -30, 0.0], [-34, -52, -1.2], [36, -54, 1.0], [-50, 10, 1.6], [10, 40, 3.14], [0, -104, 0.0], [70, -80, -0.6], [96, 20, -1.57]], "mercurio": [[0, 70, 3.14], [30, 40, 0.6], [0, 20, 0.0], [-40, 20, 1.6], [0, 60, 0.0], [40, 72, 2.4], [0, 118, 3.14], [-90, 60, 1.0], [100, -40, -1.2]], "venus": [[0, 40, 0.0], [20, 10, 1.5], [-40, 0, 1.6], [0, 100, 3.14], [90, 20, 0.5], [-80, -60, 2.0]]}
func c_belo() -> void:
	for m: String in PASSEIO:
		if not so.has(m): continue
		await comecar(m, 10.0 if not so.has("noite") else 22.0); _limpar_bichos()
		for i in PASSEIO[m].size():
			var q: Array = PASSEIO[m][i]
			await levar(q[0], q[1], q[2]); await seg(0.7)
			print("BELO ", m, " ", i, " ", await _medir_quadro())
			await foto("%s_%d%s" % [m, i, "n" if so.has("noite") else ""])

## Duas adagas: efeito, dano e desgaste de cada mão; e as duas voando. k7 é o filme, "maos" só confere.
func _par_de_adagas() -> Jogador:
	var a := _arma_de("adaga", "minerio_ferro"); var b := _arma_de("adaga", "minerio_mercurio")
	Jogo.d.equipado = {"arma": a.uid}; Duplas.por(b)
	var j: Jogador = Jogo.jogador; j.untado = {}; j.untado_e = {}
	j.untar({"nat": "fogo", "forca": 0.8, "golpes": 60}); j.untar({"nat": "veneno", "forca": 0.8, "golpes": 60})
	return j
func c_maos() -> void:
	await comecar("gaia", 10.0); _limpar_bichos(); await levar(0, 16.0, PI)
	var j := _par_de_adagas(); var a := Jogo.equipado("arma"); var b := Duplas.esquerda()
	print("OLEO direita ", j.untado.nat, " esquerda ", j.untado_e.nat)
	var m: Mob = Jogo.mundo.nascer("javali", Jogo.mundo.no_chao(Vector2(0, 17.4))); m.vida = 900.0; await seg(0.2)
	for i in 5:
		j.folego = 100.0; m.vida = 900.0; m.estados.limpar() if m.estados.has_method("limpar") else null
		m.global_position = Jogo.mundo.no_chao(Vector2(0, 17.4)); j.global_position = Jogo.mundo.no_chao(Vector2(0, 16.0)); j.rotation.y = PI
		var ga := FabricaItem.desgaste(a); var gb := FabricaItem.desgaste(b); var oa := int(j.untado.golpes); var ob := int(j.untado_e.golpes)
		j._combo = i; j._t_combo = 1.0; j.estado = "golpe"; j._atacar(false)
		await seg(0.75)
		print("GOLPE %d %s tirou %.1f | gastou direita %s esquerda %s | óleo direita -%d esquerda -%d | no alvo %s" % [i, j._golpe.anim, 900.0 - m.vida, FabricaItem.desgaste(a) > ga, FabricaItem.desgaste(b) > gb, oa - int(j.untado.golpes), ob - int(j.untado_e.golpes), m.estados.ativos if "ativos" in m.estados else ""])
	m.vida = 900.0; m.global_position = Jogo.mundo.no_chao(Vector2(0, 24.0)); j.global_position = Jogo.mundo.no_chao(Vector2(0, 16.0)); j.rotation.y = PI; j.camera.guinada = PI; j.folego = 100.0; j._ir("livre"); await seg(0.3)
	var oa := int(j.untado.golpes); var ob := int(j.untado_e.golpes)
	j._hab = 0; j._habilidade(); var saiu := j._adagas_fora; var viu := []; var volta := {}
	for i in 240:
		await get_tree().physics_frame
		for p in Jogo.mundo.get_children():
			if p is Projetil and p.modo == "adaga": viu.append([p.mao_esquerda, p._voltando]); volta[p.mao_esquerda] = p.global_position.distance_to(p.mao_de(j))
		if i == 9: await foto("voo")
		if j._adagas_fora == 0: break
	print("ARREMESSO saíram ", saiu, " voltaram ", saiu - j._adagas_fora, " última distância da mão certa ", volta, " tirou %.1f" % (900.0 - m.vida), " óleo -", oa - int(j.untado.golpes), " -", ob - int(j.untado_e.golpes), " visíveis ", j._arma_malha.visible, " ", j._malha_e.visible)

func c_k7() -> void:
	await comecar("gaia", 10.0); _limpar_bichos(); await levar(0, 16.0, PI); Jogo.ui.visible = false
	var j := _par_de_adagas(); var cam := _camera(50.0)
	var m: Mob = Jogo.mundo.nascer("javali", Jogo.mundo.no_chao(Vector2(0, 17.6))); m.vida = 900.0; await seg(0.3)
	cam.global_position = Jogo.mundo.no_chao(Vector2(3.6, 15.2), 1.9); cam.look_at(Jogo.mundo.no_chao(Vector2(0, 16.9), 0.9))
	_corta()
	for i in 5:
		m.vida = 900.0; j.folego = 100.0; m.global_position = Jogo.mundo.no_chao(Vector2(0, 17.5)); j.rotation.y = PI
		j._combo = i; j._t_combo = 1.0; j.estado = "golpe"; j._atacar(false); await seg(0.62)
	m.global_position = Jogo.mundo.no_chao(Vector2(0, 25.0)); j.global_position = Jogo.mundo.no_chao(Vector2(0, 16.0)); j.rotation.y = PI; j.camera.guinada = PI; j._ir("livre")
	cam.global_position = Jogo.mundo.no_chao(Vector2(0.9, 12.4), 2.5); cam.look_at(Jogo.mundo.no_chao(Vector2(0, 21.0), 0.9))
	await seg(0.4)
	for k in 2:
		m.vida = 900.0; m.global_position = Jogo.mundo.no_chao(Vector2(0, 25.0)); j.rotation.y = PI; j.folego = 100.0; j._hab = 0; j._habilidade(); await seg(1.6)

## 0.15: a travessia nos mundos maiores, em duas metades filmadas ao mesmo tempo.
func c_k8() -> void:
	await comecar("gaia", 10.0); _limpar_bichos(); Jogo.d.contadores["pecas_forjadas"] = 1
	await levar(0, -112, 0.0); await seg(0.6)
	_corta(); await _correr_passo(0.5); _fim_cena()

func c_k9() -> void:
	await comecar("gaia", 10.0); _limpar_bichos(); Jogo.d.contadores["pecas_forjadas"] = 1
	var v := _ao_longo(0.42); var q := _ao_longo(0.48)
	Jogo.jogador.global_position = Vector3(v.x, Jogo.mundo.altura(v.x, v.y) + 0.2, v.y); Jogo.jogador.camera.guinada = atan2(-(q.x - v.x), -(q.y - v.y))
	await seg(2.5)
	_corta(); await _correr_passo(1.3); _fim_cena()

## A emenda do chão nas duas bocas do desfiladeiro, de perto.
func c_emenda() -> void:
	await comecar("mercurio" if so.has("mercurio") else "gaia", 10.0); _limpar_bichos(); Jogo.d.contadores["pecas_forjadas"] = 1; Jogo.d.mundos_livres = ["gaia", "mercurio"]
	var s := 1.0 if so.has("mercurio") else -1.0
	await levar(1.0, s * (Jogo.mundo.tam * 0.5 - 6.0), PI if s > 0 else 0.0); await seg(1.5); await foto("mercurio" if s > 0 else "gaia")

## A toca inteira de cima a baixo: fotos por salão, medida e os encontros.
func c_toca() -> void:
	await comecar("mercurio", 14.0); _limpar_bichos()
	Jogo.d.bosses.append("serpente_dupla")
	for n in Jogo.mundo.get_children(): if n is Serpente: n.queue_free()
	if not so.has("breu"): Jogo.d.marcas["lanterna"] = true
	var b: BocaCaverna = get_tree().get_first_node_in_group("boca_caverna"); var f := b.fora()
	await levar(f.x, f.z); await seg(1.5)
	var t := Time.get_ticks_msec(); b.entrar(); await seg(1.0); print("TOCA abriu em ", Time.get_ticks_msec() - t)
	var c: Caverna = Jogo.mundo.sala; var j: Jogador = Jogo.jogador; j.set_physics_process(false)
	for m in c.get_children(): if m is Mob: m.set_physics_process(so.has("vivos"))
	for q: Array in [["boca", 0.0, 0.3, 1.6], ["goblins", -13.0, -4.5, 1.9], ["ninho", -35.5, -1.5, 1.7], ["salao", -49.0, -24.0, 0.35], ["tesouro", -69.5, -55.0, 0.75]]:
		j.global_position = c.aqui(q[1], q[2]); j.rotation.y = q[3]; j.camera.guinada = q[3]; j.camera.inclina = 0.02 if q[0] == "salao" else -0.15; await seg(1.0); await foto(q[0])
		print("TOCA ", q[0], " triângulos ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " chamadas ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))

## Aranha, filhote e Rainha: frente, lado, costas e as poses de luta.
func c_aranhas() -> void:
	await comecar("mercurio", 14.0); _limpar_bichos(); Jogo.ui.hud.visible = false
	var j: Jogador = Jogo.jogador; await levar(0.0, 40.0); j.visible = false; await seg(1.0)
	var cam := Camera3D.new(); add_child(cam); cam.fov = 40.0; cam.make_current()
	for q: Array in [["aranha", 1.0, 3.6], ["rainha", 2.9, 9.5], ["abelha", 1.0, 2.6]]:
		var fig := ModeloPronto.new(); Jogo.mundo.add_child(fig); var p: Vector3 = Jogo.mundo.no_chao(Vector2(0, 32)); fig.position = p + (Vector3.UP * 0.8 if q[0] == "abelha" else Vector3.ZERO)
		var d: Dictionary = {"modelo": q[0], "escala": q[1], "cores": ["#ffffff", "#ffffff", "#ffffff"], "altura": 1.0}; fig.montar(d); fig.scale = Vector3.ONE * float(q[1])
		for v: Array in [["frente", 0.45, "parado", 0.0], ["lado", 1.57, "andar", 3.0], ["costas", 2.7, "parado", 0.0], ["aviso", 0.6, "aviso", 0.0], ["ataque", 0.9, "ataque", 0.0], ["morto", 0.6, "morto", 0.0]]:
			var a: float = v[1]; cam.position = p + Vector3(-sin(a), 0.42, -cos(a)) * float(q[2]); cam.look_at(p + Vector3.UP * 0.4 * float(q[1]))
			for i in 50: fig.animar(v[2], v[3], 1.0 / 60.0); await get_tree().process_frame
			await foto("%s_%s" % [q[0], v[0]])
		fig.queue_free()

## A luta com a Rainha por dentro: parede, teto, chuva de teia, queda, presa na própria teia, morte e tesouro.
func c_rainha() -> void:
	await comecar("mercurio", 14.0); _limpar_bichos()
	Jogo.d.bosses.append("serpente_dupla"); Jogo.d.marcas["lanterna"] = true
	for n in Jogo.mundo.get_children(): if n is Serpente: n.queue_free()
	var b: BocaCaverna = get_tree().get_first_node_in_group("boca_caverna"); var f := b.fora()
	await levar(f.x, f.z); await seg(1.0); b.entrar(); await seg(1.0)
	var c: Caverna = Jogo.mundo.sala; var j: Jogador = Jogo.jogador; var r := c.rainha
	j.global_position = c.aqui(-49.5, -25.0) + Vector3.UP * 0.2; j.camera.guinada = 0.35; Jogo.d.vida = 60.0
	var antes := ""; var tiro := 0.0; var viu := {}
	for i in 60 * 45:
		await get_tree().physics_frame
		if i % 30 == 0: Jogo.d.vida = 60.0; j.camera.guinada = atan2(-(r.global_position.x - j.global_position.x), -(r.global_position.z - j.global_position.z)); j.camera.inclina = 0.25 if r.modo in ["teto", "subir"] else -0.12
		var e := "%s/%d" % [r.modo, r.estado]
		if e != antes:
			print("RAINHA ", i / 60.0, " ", e, " y ", r.global_position.y - c.chao(r.global_position.x, r.global_position.z), " vida ", r.vida, " ovos ", c.ovos_dela()); antes = e
		var tipo := r.modo + ("_caida" if r.estado == Mob.E.CAIDO else "")
		if not viu.has(tipo): viu[tipo] = i + (50 if r.modo != "cair" else 3)
		elif viu[tipo] == i: await foto(tipo)
		if i == 60 * 24: r.vida = float(r.def.vida) * 0.49
		if i == 60 * 32: r.levar_golpe({"dano": 5.0, "naturezas": {"teia": 1.0}, "autor": j, "origem": j.global_position, "longe": true}); print("REFLETIDA modo ", r.modo)
		if i == 60 * 33: await foto("presa")
	r.levar_golpe({"dano": 9999.0, "autor": j, "origem": j.global_position}); await seg(0.8); await foto("morta"); await seg(4.5)
	print("MORTE bosses ", Jogo.d.bosses, " cortina ", is_instance_valid(c._cortina), " filhotes vivos ", c._ninho.filter(func(f2: Filhote) -> bool: return f2.vivo()).size())
	j.global_position = c.aqui(-71.0, -57.0) + Vector3.UP * 0.2; j.camera.guinada = 0.7; j.camera.inclina = -0.2; await seg(1.0); await foto("tesouro")
	c.sair(); await seg(1.5); print("FORA dentro=", is_instance_valid(Jogo.mundo.sala) and Jogo.mundo.sala.aberta, " y ", j.global_position.y, " breu ", Ambiente.na_caverna); await foto("fora")

func _na_toca(luz := true) -> Caverna:
	await comecar("mercurio", 14.0); _limpar_bichos()
	Jogo.d.bosses.append("serpente_dupla")
	if luz: Jogo.d.marcas["lanterna"] = true
	for n in Jogo.mundo.get_children(): if n is Serpente: n.queue_free()
	var b: BocaCaverna = get_tree().get_first_node_in_group("boca_caverna"); var f := b.fora()
	await levar(f.x, f.z); await seg(1.0); b.entrar(); await seg(1.0)
	return Jogo.mundo.sala

func _mirar_em(n: Node3D, k := 1.0) -> void:
	var j: Jogador = Jogo.jogador; var d := n.global_position - j.global_position
	j.camera.guinada = lerp_angle(j.camera.guinada, atan2(-d.x, -d.z), k)

## Teia aparada de verdade no botão: volta e prende a Rainha. Depois desmaia lá dentro e confere onde acorda.
func c_teiavolta() -> void:
	var c: Caverna = await _na_toca(); var j: Jogador = Jogo.jogador; var r := c.rainha
	j.global_position = c.aqui(-50.0, -27.0) + Vector3.UP * 0.2; await seg(2.6)
	r.set_physics_process(false); r.global_position = c.aqui(-55.0, -38.0); r.modo = "chao"; r._girar(j.global_position - r.global_position, Vector3.UP)
	for f in c._ninho: f.guardar()
	for o in c.get_children(): if o is Ovo: o.queue_free()
	j.estados.ativos.clear(); await seg(0.3)
	# Sem aparar: prende.
	Teia.cuspir(r, j.global_position + Vector3.UP * 0.8, 13.0, 1.0, 0.9); await seg(1.2)
	print("PRESO teia=", j.estados.tem("teia")); await foto("preso")
	var t0: String = str(j.estados.ativos.get("teia", {})); for i in 3: evento("atacar"); await seg(0.12)
	print("DEBATE ", t0, " -> ", j.estados.ativos.get("teia", {})); await seg(3.0); j.estados.ativos.clear(); Jogo.d.vida = 60.0
	var p := Teia.cuspir(r, j.global_position + Vector3.UP * 0.8, 13.0, 1.0, 0.9); _mirar_em(r); j.rotation.y = j.camera.guinada
	while is_instance_valid(p) and p.global_position.distance_to(j.global_position + Vector3.UP * 0.8) > 2.2: await get_tree().physics_frame
	Input.action_press("aparar"); await seg(0.15); Input.action_release("aparar"); r.set_physics_process(true); await seg(1.0)
	print("REFLETIU rede=", is_instance_valid(r._rede), " estado ", r.estado, " preso ", j.estados.tem("teia")); await foto("refletida")
	Jogo.d.vida = 1.0; j.sofrer(50.0); await seg(4.5)
	print("DESMAIO sala=", is_instance_valid(Jogo.mundo.sala), " y ", j.global_position.y, " breu ", Ambiente.na_caverna); await foto("desmaio")
	print("SAVE ", Jogo.d.get("toca"))

func c_l1() -> void:
	var c: Caverna = await _na_toca(false); var j: Jogador = Jogo.jogador; j.camera.guinada = 1.6; await seg(0.5)
	_corta(); _dizer("Sem luz é um breu"); await seg(1.6)
	_dizer("Lanterna de cinto: comprada com Dolon"); Jogo.d.marcas["lanterna"] = true; await seg(1.2)
	Jogo.d.vida = 60.0; await _correr_ate([Vector2(c._casca.position.x - 9, c._casca.position.z - 1), Vector2(c._casca.position.x - 14, c._casca.position.z - 5)], 6.0)
	_dizer("Salão dos goblins")
	for i in 7: evento("atacar"); await seg(0.45)
	_grava = false
	j.global_position = c.aqui(-37.0, -2.0) + Vector3.UP * 0.2; j.camera.guinada = 1.2; await seg(0.4); _grava = true
	_dizer("Aranhas descem do teto e cospem teia"); await seg(3.4)
	_dizer("Preso: aperte os botões para se soltar"); for i in 10: evento("atacar"); await seg(0.3)
	_dizer("Ovo não quebrado choca filhotes que grudam"); Jogo.d.vida = 60.0
	for i in 12: evento("atacar"); await seg(0.35)
	_fim_cena()

func c_l2() -> void:
	var c: Caverna = await _na_toca(); var j: Jogador = Jogo.jogador; var r := c.rainha
	j.global_position = c.aqui(-49.5, -25.5) + Vector3.UP * 0.2; j.camera.guinada = 0.35; j.camera.inclina = 0.2
	_corta(); _dizer("Aranha Rainha")
	var prox := 0.0; var fala := ""; var ap := 0
	for i in 60 * 31:
		await get_tree().physics_frame
		Jogo.d.vida = maxf(Jogo.d.vida, 40.0); _mirar_em(r, 0.12); j.camera.inclina = lerpf(j.camera.inclina, 0.3 if r.modo in ["teto", "subir"] else -0.1, 0.05)
		if i == 60 * 5: r._tm = 0.0
		var f := {"subir": "Sobe a parede", "teto": "No teto: chove teia e bota ovo", "mira": "Marca o chão e despenca"}.get(r.modo, "") as String
		if is_instance_valid(r._rede): f = "Teia aparada volta e prende ela"
		if f != "" and f != fala: fala = f; _dizer(f)
		if r.modo == "chao" and i > 60 * 18 and ap == 0 and r.estado == Mob.E.PERSEGUIR and j.global_position.distance_to(r.global_position) > 3.0:
			ap = 1; j.estados.ativos.clear(); j.rotation.y = j.camera.guinada; Teia.cuspir(r, j.global_position + Vector3.UP * 0.8, 13.0, 1.0, 0.9)
		for p in get_tree().get_nodes_in_group("projetil") if get_tree().has_group("projetil") else []: pass
		if ap == 1:
			for p in Jogo.mundo.get_children(): if p is Projetil and p.contra_jogador and p.global_position.distance_to(j.global_position + Vector3.UP * 0.8) < 2.4: Input.action_press("aparar"); ap = 2
		elif ap == 2: ap = 3; prox = i + 12
		elif ap == 3 and i > prox: Input.action_release("aparar"); ap = 4
		elif r.modo == "chao" and i % 28 == 0 and ap != 1 and r.global_position.distance_to(j.global_position) < 4.0: evento("atacar")
	_fim_cena()

func c_l3() -> void:
	var c: Caverna = await _na_toca(); var j: Jogador = Jogo.jogador; c.rainha.levar_golpe({"dano": 9999.0, "autor": j, "origem": j.global_position}); await seg(5.0)
	j.global_position = c.aqui(-69.0, -54.0) + Vector3.UP * 0.2; j.camera.guinada = 0.7; j.camera.inclina = -0.15; Jogo.d.vida = 60.0; await seg(0.6)
	_corta(); _dizer("Atrás da teia: Chipre e dois baús"); await seg(1.4)
	await _correr_ate([Vector2(c._casca.position.x - 72.6, c._casca.position.z - 60.4)], 4.0); evento("interagir"); await seg(1.8)
	_dizer("Couro cifrado: decifra na bancada e vira lança-teias"); await seg(2.0); _fim_cena()

func c_l4() -> void:
	var c: Caverna = await _na_toca(); var j: Jogador = Jogo.jogador; var r := c.rainha
	j.global_position = c.aqui(-50.0, -27.0) + Vector3.UP * 0.2; await seg(2.6)
	r.set_physics_process(false); r.global_position = c.aqui(-54.5, -36.0); r.modo = "chao"; r._girar(j.global_position - r.global_position, Vector3.UP)
	for f in c._ninho: f.guardar()
	for o in c.get_children(): if o is Ovo: o.queue_free()
	j.estados.ativos.clear(); _mirar_em(r); j.rotation.y = j.camera.guinada; Jogo.d.vida = 60.0; await seg(0.5)
	_corta(); _dizer("Teia aparada no tempo certo"); await seg(0.6)
	var p := Teia.cuspir(r, j.global_position + Vector3.UP * 0.8, 11.0, 1.0, 0.9)
	while is_instance_valid(p) and p.global_position.distance_to(j.global_position + Vector3.UP * 0.8) > 2.0: await get_tree().physics_frame
	Input.action_press("aparar"); await seg(0.15); Input.action_release("aparar"); r.set_physics_process(true); await seg(0.7)
	_dizer("Volta e prende a Rainha"); await _correr_ate([Vector2(r.global_position.x + 1.6, r.global_position.z + 2.6)], 2.0); _mirar_em(r); j.rotation.y = j.camera.guinada
	for i in 6: evento("atacar"); await seg(0.4)
	_fim_cena()

# ---------------------------------------------------------------- etapa 5: Vênus vivo
func _narciso() -> Romantico:
	for n in Jogo.mundo.get_children(): if n is Romantico: return n
	return null

## Romântico parado, de perto: frente, três quartos, lado, costas, rosto; as duas formas. E a abelha.
func c_narciso() -> void:
	await comecar("venus", 10.0); _limpar_bichos(); await seg(0.3)
	var r: Romantico = Jogo.mundo.nascer("romantico", Jogo.mundo.no_chao(Vector2(50, -58))); r.set_physics_process(false); await levar(50, -46); await seg(1.0)
	Jogo.ui.visible = false; var cam := _camera(34.0); r.rotation.y = 0.0; r._mo().armas(true)
	for raiz: bool in [false, true]:
		r._mo().trocar(raiz)
		for i in 40: r._mo().gesto("parado", 0.0, 0.016); await get_tree().process_frame
		cam.fov = 30.0; r._mo()._agora.rotation.y = 0.0
		for q: Array in [["frente", 0.0, 4.2, 1.05], ["quarto", 0.7, 4.2, 1.05], ["lado", PI / 2, 4.2, 1.05], ["costas", PI, 4.2, 1.05], ["rosto", -0.35, 1.7, 1.66]]:
			var c := r.global_position + Vector3.UP * float(q[3]); cam.global_position = c + Vector3(-sin(q[1]), 0.08, -cos(q[1])) * float(q[2]); cam.look_at(c); await foto(("raiz_" if raiz else "") + str(q[0]))
	r._mo().trocar(false); cam.global_position = r.global_position + Vector3(-2.2, 1.5, -3.6); cam.look_at(r.global_position + Vector3.UP * 0.9)
	for q: Array in [["implorar", 0.0, ""], ["golpe", 0.5, "estocada"], ["golpe", 0.5, "giro"], ["andar", 0.0, ""]]:
		for i in 50: r._mo().gesto(q[0], 2.4, 0.016, float(q[1]) * minf(1.0, i / 25.0), q[2])
		await foto("pose_%s%s" % [q[0], q[2]])
	r.visible = false
	var bs := Abelha.chamar(r.global_position + Vector3.UP * 0.2, 1, false); bs[0].set_physics_process(false); bs[0].rotation.y = 0.0
	for q: Array in [["frente", 0.0], ["lado", PI / 2], ["costas", PI]]:
		var c := bs[0].global_position + Vector3.UP * 0.2; cam.global_position = c + Vector3(-sin(q[1]), 0.25, -cos(q[1])) * 1.8; cam.look_at(c)
		for i in 5: bs[0].modelo.animar("andar", 3.0, 0.03)
		await foto("abelha_" + str(q[0]))

## A luta com o jogador apanhando sem morrer: mede cada ato, as três fases e os dois fins (so=chipre).
func c_romantico() -> void:
	await comecar("venus", 11.0); _limpar_bichos()
	var r: Romantico = null
	for n in Jogo.mundo.get_children(): if n is Romantico: r = n
	if r == null or r.is_queued_for_deletion(): r = Jogo.mundo.nascer("romantico", Jogo.mundo.no_chao(Vector2(55, -63)))
	await seg(0.2); r = Jogo.mundo.nascer("romantico", Jogo.mundo.no_chao(Vector2(55, -63))) if not is_instance_valid(r) else r
	var j: Jogador = Jogo.jogador; await levar(38, -53, -0.9); await foto("chegada"); medir("LAGO chegada"); await levar(46, -58, -0.9)
	var viu := {}; var fases := {}; var antes := ""
	for i in 60 * 60:
		await get_tree().physics_frame
		if not is_instance_valid(r): print("SAIU ", i / 60.0); break
		if i % 20 == 0: Jogo.d.vida = 60.0; j.camera.guinada = lerp_angle(j.camera.guinada, atan2(-(r.global_position.x - j.global_position.x), -(r.global_position.z - j.global_position.z)), 0.6); j.camera.inclina = -0.16
		var e := "%s f%d %s" % [r.modo, r.fase, str(r._g.get("tipo", "")) + str(r._g.get("anim", ""))]
		if e != antes: antes = e; if not viu.has(e): viu[e] = i + int(60 * float(r._g.get("dur", 1.0)) * 0.55); print("ATO ", i / 60.0, " ", e, " vida ", r.vida)
		for k: String in viu: if viu[k] == i: await foto(k.replace(" ", "_"))
		if i in ([60 * 10, 60 * 24, 60 * 46] if not so.has("chipre") else [60, 60 * 4]) and r.vivo():
			for v in 20: if r.vivo() and r.modo == "luta": r.levar_golpe({"dano": 45.0, "chipre": 1.0 if so.has("chipre") else 0.0, "autor": j, "origem": j.global_position, "empurra": 1.0})
	print("FIM_LUTA itens ", Jogo.d.itens.map(func(x: Dictionary) -> String: return x.nome), " receita ", Jogo.d.marcas.has("receita_floreio"), " volta ", Romantico.de_volta()); await foto("fim")

## Noite nos três mundos, fadas, jarro na cintura e fada solta.
func c_noite5() -> void:
	var m := "venus" if so.has("venus") else "mercurio" if so.has("mercurio") else "gaia"
	await comecar(m, 23.5); _limpar_bichos(); var j: Jogador = Jogo.jogador
	var p: Array = {"gaia": [0, 26, 0.0], "mercurio": [0, 20, 0.0], "venus": [30, -46, -0.9]}[m]; await levar(p[0], p[1], p[2]); await seg(3.0); await foto("noite"); medir("NOITE " + m)
	var ff: Fadas = get_tree().root.find_children("*", "Fadas", true, false).filter(func(x: Node) -> bool: return x.is_visible_in_tree())[0]
	for i in ff.bando.size(): ff.bando[i].p = j.global_position - j.global_basis.z * (2.2 + i * 0.9) + j.global_basis.x * sin(i * 2.0) * 2.0 + Vector3.UP * 1.3; ff.bando[i].alvo = ff.bando[i].p
	await seg(0.4); await foto("fadas"); print("ROTULO ", ff._rotulo())
	Jogo.dar_consumivel("mel", 1, 1); await seg(0.2); print("ROTULO ", ff._rotulo()); ff.prender(); await seg(1.0); print("JARRO ", Jogo.d.consumiveis, " tem luz ", LuzDeMao.tem()); await foto("jarro")
	for k: String in Jogo.d.consumiveis: if k.begins_with("fada:"): Jogo.d.na_mao = k
	j.usar_consumivel(Jogo.d.na_mao); await seg(1.5); print("SOLTA ", is_instance_valid(FadaSolta.fora)); await foto("solta")
	await levar(p[0] + 8, p[1] + 8, 2.5); await seg(0.6); await foto("longe_da_fada")

## Colmeia: engarrafar, bater, enxame bravo; depois a Floreio chama as abelhas aliadas num javali.
func c_colmeia() -> void:
	await comecar("venus", 11.0); _limpar_bichos(); var j: Jogador = Jogo.jogador; Jogo.dar("frasco_vazio", 3)
	var c: Colmeia = get_tree().get_nodes_in_group("colmeia")[0]; print("COLMEIA ", c.global_position, " prontas ", Abelha.enxame.size())
	var f := c._bola.global_position + c.global_basis.z * -2.0; await levar(f.x, f.z, 0.0); _mirar_em(c); j.rotation.y = j.camera.guinada; await seg(0.6); await foto("colmeia"); medir("COLMEIA")
	print("ROTULO ", c._rotulo()); c._colher(); await seg(0.8); await foto("colheu"); print("MEL ", Jogo.d.consumiveis, " bravas ", Abelha.enxame.filter(func(b: Abelha) -> bool: return b.vivo()).size())
	for i in 6: c.levar_golpe({"dano": 9.0, "autor": j, "origem": j.global_position}); await seg(0.3)
	await seg(1.0); await foto("enxame"); print("FAVO ", Jogo.qtd("favo_mel"), " vivo ", c.vivo())
	for b in Abelha.enxame: if b.vivo(): b.levar_golpe({"dano": 99.0, "autor": j, "origem": j.global_position})
	await seg(3.5); print("FERRAO ", Jogo.qtd("ferrao"), " livres ", Abelha.enxame.filter(func(b: Abelha) -> bool: return not b.visible).size())
	var it := Lendas.criar("floreio"); Jogo.d.itens.append(it); Jogo.equipar(it); Jogo.dar("ferrao", 1); await levar(-20, 60, 0.0)
	var m: Mob = Jogo.mundo.nascer("javali", j.global_position - j.global_basis.z * 5.0); m._bravo = 20.0
	var t0 := Time.get_ticks_usec(); Lendas.ao_descer(j, it); Lendas.ao_descer(j, it); print("CHAMAR 4 ms ", (Time.get_ticks_usec() - t0) / 1000.0, " vida ", m.vida)
	await seg(1.6); await foto("aliadas"); await seg(3.0); print("DEPOIS vida ", m.vida if is_instance_valid(m) else 0.0, " enxame ", Abelha.enxame.size()); await seg(7.0); print("SUMIRAM ", Abelha.enxame.filter(func(b: Abelha) -> bool: return not b.visible).size(), "/", Abelha.enxame.size())

## Filme: o jogador luta sozinho, com os botões de verdade.
func _lutar(r: Romantico, tempo: float, bate := true) -> void:
	var j: Jogador = Jogo.jogador
	for i in int(tempo * 60.0):
		await get_tree().physics_frame
		if not is_instance_valid(r): break
		Jogo.d.vida = 60.0; j.folego = 100.0
		var d := (r.global_position - j.global_position) * Vector3(1, 0, 1)
		j.camera.guinada = lerp_angle(j.camera.guinada, atan2(-d.x, -d.z) + 0.55, 0.06); j.camera.inclina = -0.2
		if bate and d.length() < 2.6 and i % 16 == 0 and r._g.get("tipo", "") != "salto": evento("atacar")
		var gui := j.camera.guinada; var l := d.normalized().rotated(Vector3.UP, -gui)
		for q: Array in [["mover_frente", -l.z], ["mover_tras", l.z], ["mover_direita", l.x], ["mover_esquerda", -l.x]]:
			if d.length() > 2.3 and float(q[1]) > 0.25: Input.action_press(q[0], float(q[1]))
			else: Input.action_release(q[0])
		if i % 95 == 50 and not r._g.is_empty(): evento("desviar")
	for q: String in ["mover_frente", "mover_tras", "mover_direita", "mover_esquerda"]: Input.action_release(q)

func _palco_narciso() -> Romantico:
	await comecar("venus", 11.0); _limpar_bichos(); await seg(0.2)
	var it := item("espada", "chipre" if cenario == "q3" else "minerio_mercurio", 4); Jogo.d.itens.append(it); Jogo.equipar(it)
	return Jogo.mundo.nascer("romantico", Jogo.mundo.no_chao(Vector2(55, -63)))

func c_q1() -> void:
	var r: Romantico = await _palco_narciso()
	await levar(38, -53, -1.0); _corta(); _dizer("Narciso vela o próprio reflexo no lago")
	await _correr_ate([Vector2(46, -57)], 5.0); await _lutar(r, 13.0); _fim_cena()

func c_q2() -> void:
	var r: Romantico = await _palco_narciso(); await levar(47, -58, -1.0); await _lutar(r, 1.0, false); r._para_fase(2); await _lutar(r, 2.5, false)
	r.vida = float(r.def.vida) * 0.29; _corta(); _dizer("Na força bruta, a roseira toma o corpo: fase 3"); r._chipre = false; r._ferir(20.0); await _lutar(r, 15.0)
	_fim_cena()

func c_q3() -> void:
	var r: Romantico = await _palco_narciso(); await levar(47, -58, -1.0); await _lutar(r, 1.0, false); r._para_fase(2); await _lutar(r, 2.2, false)
	r.vida = float(r.def.vida) * 0.285; _corta(); _dizer("Com minério de Vênus na lâmina, ele se rende na fase 2"); await _lutar(r, 1.0)
	if is_instance_valid(r) and r.modo == "luta": r.levar_golpe({"dano": 60.0, "chipre": 1.0, "autor": Jogo.jogador, "origem": Jogo.jogador.global_position})
	await _lutar(r, 11.5, false); _fim_cena()

func c_q5() -> void:
	var r: Romantico = await _palco_narciso(); await levar(47, -58, -1.0); await _lutar(r, 1.0, false)
	r.vida = float(r.def.vida) * 0.63; _corta(); _dizer("Fase 2: rosas teleguiadas e roseira que prende"); r._ferir(20.0); await _lutar(r, 11.0); _fim_cena()

func c_q6() -> void:
	var r: Romantico = await _palco_narciso(); await levar(47, -58, -1.0); await _lutar(r, 1.0, false); r._para_fase(3); await _lutar(r, 3.0, false)
	r.vida = 3.0; _corta(); _dizer("Cai o Coração Petrificado e a Faca Pétala"); await _lutar(r, 6.0); _fim_cena()

func c_q7() -> void:
	await comecar("venus", 11.0); _limpar_bichos(); await seg(0.2); var j: Jogador = Jogo.jogador
	var fl := Lendas.criar("floreio"); fl.uid = Jogo.novo_uid(); Jogo.d.itens.append(fl); Jogo.equipar(fl); await levar(44, -57, -1.0)
	var f := -j.global_basis.z
	for i in 3: var b: Mob = Jogo.mundo.nascer("goblin", Jogo.mundo.no_chao(Vector2(j.global_position.x + f.x * 3.4 + i * 1.6 - 1.6, j.global_position.z + f.z * 3.4))); b._bravo = 20.0; b.vida = 14.0 if i == 0 else 60.0
	await seg(0.3); _corta(); _dizer("Floreio: quem cai por ela vira abelha aliada")
	for i in 60 * 9:
		await get_tree().physics_frame; Jogo.d.vida = 60.0
		var a := Combate.mais_perto(j.global_position, -j.global_basis.z, 12.0, 360.0)
		if a: _mirar_em(a, 0.1); if i % 18 == 0: j.rotation.y = atan2(-(a.global_position.x - j.global_position.x), -(a.global_position.z - j.global_position.z)); evento("atacar")
	_fim_cena()

func c_q4() -> void:
	await comecar("venus", 11.0); _limpar_bichos(); var j: Jogador = Jogo.jogador; Jogo.dar("frasco_vazio", 3)
	var c: Colmeia = get_tree().get_nodes_in_group("colmeia")[0]; var f := c._bola.global_position + c.global_basis.z * -2.2; await levar(f.x, f.z, 0.0); _mirar_em(c); j.camera.guinada += 0.4; await seg(0.5)
	_corta(); _dizer("Engarrafar mel acorda a colmeia"); await seg(1.0); c._colher(); await seg(2.0)
	for i in 60 * 5:
		await get_tree().physics_frame; Jogo.d.vida = 60.0; var a := Combate.mais_perto(j.global_position, -j.global_basis.z, 9.0, 360.0)
		if a and i % 20 == 0: _mirar_em(a, 0.5); j.rotation.y = atan2(-(a.global_position.x - j.global_position.x), -(a.global_position.z - j.global_position.z)); evento("atacar")
	_grava = false; _pausa = true; Jogo.d.hora = 23.0; await levar(30, -46, -0.9); await seg(2.0); _pausa = false; _grava = true
	_dizer("Noite mais escura: fada, cogumelo e cristal acendem"); Input.action_press("mover_frente", 0.5); await seg(3.5); Input.action_release("mover_frente")
	var ff: Fadas = get_tree().root.find_children("*", "Fadas", true, false).filter(func(x: Node) -> bool: return x.is_visible_in_tree())[0]
	ff.bando[0].p = j.global_position - j.global_basis.z * 2.0 + Vector3.UP * 1.4; ff.bando[0].alvo = ff.bando[0].p; await seg(0.8); _dizer("Fada no jarro de mel vira lanterna"); ff.prender(); await seg(2.5)
	Input.action_press("mover_frente"); await seg(2.5); Input.action_release("mover_frente"); _dizer("Solta, ela fica iluminando o lugar")
	for k: String in Jogo.d.consumiveis: if k.begins_with("fada:"): j.usar_consumivel(k)
	await seg(3.5); _fim_cena()

# ---------------------------------------------------------------- 0.21: forja nova
func _forja_filme() -> TelaForja:
	await comecar(); _salto = 3
	for m: String in ["minerio_ferro", "madeira_carvalho", "couro_javali"]: Jogo.dar(m, 9, true)
	p.abrir_forja(); await seg(1.4)
	return p._forja

## Uma espada curta do lingote à mão.
func c_r1() -> void:
	var f := await _forja_filme()
	_corta(); _dizer("Material: põe na bigorna o que quiser")
	await seg(0.6); for k in 2: f._pegar("minerio_ferro"); await seg(0.5)
	await evento("interagir"); await seg(0.5)
	_dizer("Fogo: só esquenta o pedaço que está na brasa")
	await tocar(f, func() -> bool: return f.s.estado_calor() > 0.6)
	await evento("interagir"); await seg(0.5)
	_dizer("Bigorna: segura e solta. Insistir estica, espalhar engrossa")
	await tocar(f, func() -> bool: return f.s.estado_calor() < 0.05 or f.s.golpes >= 16)
	_pausa = true
	for volta in 2:
		await evento("aparar"); await seg(0.3); await tocar(f, func() -> bool: return f.s.estado_calor() > 0.6); await evento("interagir"); await seg(0.5)
		if volta == 1: _pausa = false; _dizer("O giz fica verde onde a forma chegou")
		await tocar(f, func() -> bool: return f.s.estado_calor() < 0.05 or f.s.golpes >= (26 if volta == 0 else 34))
	print("forma ", f.mv.forma())
	await evento("interagir"); await seg(0.6)
	_dizer("Têmpera: rápido dá dano e risco, devagar dá leveza"); await seg(2.0)
	f._escolher_liquido("oleo"); await seg(0.6); apertar("atacar", true); await seg(0.1); await no_banho(f); apertar("atacar", false); await seg(2.0)
	_dizer("Rebolo: brilhou, muda de lugar"); await lixar(f); await seg(0.5)
	await evento("interagir"); await seg(1.0)
	_dizer("Montagem: guarda e cabo entram na arma"); await seg(1.0)
	f._encaixe["guarda"] = FabricaItem.parte_crua(f.tipo, "guarda", "minerio_ferro"); f._ir(TelaForja.F.ACABAR); await seg(1.2)
	f._encaixe["cabo"] = FabricaItem.parte_crua(f.tipo, "cabo", "madeira_carvalho"); f._ir(TelaForja.F.ACABAR); await seg(1.4)
	f._montar_final(); _dizer("Resultado: raridade, nível, dano, peso, efeitos e etapas"); await seg(3.5); await foto("fim"); _fim_cena()

## Martelar frio: a trinca aparece antes de partir, e fecha quente e de leve.
func c_r2() -> void:
	var f := await _forja_filme()
	for k in 2: f._pegar("minerio_ferro")
	await evento("interagir"); await seg(0.4); await evento("interagir"); await seg(0.6)
	var e := Leitura.extremos(f.s); var alvo := Vector2(f.s.x_de(e.x + 7), 0)
	_corta(); _dizer("Metal frio resiste. A trinca aparece antes de partir"); await seg(0.5)
	for k in 6:
		if f.mv.trinca > 0.55: break
		f._cursor = alvo; await tocar(f, func() -> bool: return false if f.s.golpes < k + 1 else true, func(_g: int) -> Vector2: return alvo); await seg(0.2)
	print("trinca ", f.mv.trinca); await seg(0.8); await foto("trinca")
	await evento("aparar"); await seg(0.4); _dizer("Volta ao fogo com a trinca na brasa")
	apertar("atacar", true)
	for q in 900:
		f._foco = -0.5; await get_tree().process_frame
		if f.mv.estado(e.x + 7) > 0.75: break
	apertar("atacar", false); await evento("interagir"); await seg(0.5); _dizer("Quente e de leve, a trinca solda")
	for k in 7:
		if f.mv.trinca < 0.03 or f.fase != TelaForja.F.BIGORNA: break
		f._cursor = Vector2(f.s.x_de(e.x + 7), 0)
		apertar("atacar", true); await seg(0.12); apertar("atacar", false); await seg(0.35)
	print("trinca ", f.mv.trinca); await seg(0.8); await foto("soldou"); _fim_cena()

## O evento da lendária, com a sorte forçada para o vídeo.
func c_r3() -> void:
	var f := await _forja_filme()
	for k in 3: f._pegar("minerio_ferro")
	f._soltar_material(); f._ao_fogo()
	f._ir(TelaForja.F.BIGORNA)
	for k in 44:
		for i in SessaoForja.N: f.mv.calor[i] = f.s.faixa.x + f.mv.largura_faixa() * 0.6 if f.s.v[i] > 0.0 else 0.05
		f._cursor = mira_lamina(f).call(k); f._queda = 1.0; f._bater(0.6)
	f._ir(TelaForja.F.TEMPERA); f.mv.banhar("agua", MetalVivo.IDEAL); f.mv.lixa.fill(1.2); f.fase = TelaForja.F.REFINO
	for sorte in 400:
		Jogo.rng.seed = sorte
		if f.mv._qualidade(0.0, {}, f._com, Leitura.ler(f.s)).q == 5: Jogo.rng.seed = sorte; break
	f._concluir(); print("notas ", f.mv.notas, " q ", f._resultado.parte.qualidade); await seg(0.5)
	f._encaixe["cabo"] = FabricaItem.parte_crua(f.tipo, "cabo", "madeira_carvalho"); f._ir(TelaForja.F.ACABAR); await seg(1.0)
	_corta(); _dizer("Lendária (sorte forçada só para o vídeo)"); await seg(1.0); f._montar_final(); await seg(4.5); await foto("lendaria"); _fim_cena()
