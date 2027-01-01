extends "res://testes/roteiro.gd"
## Filmes de prova com som. Rodar por testes/filmar.sh CENARIO SAIDA.mp4

## Só o que está entre abre e fecha entra no vídeo; fora disso nada é desenhado, para não gastar tempo.
func abre(t: String) -> void:
	_dizer(t); _placa.position = Vector2(300, 610); _placa.size = Vector2(680, 60); _placa.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _placa.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; _placa.add_theme_font_size_override("font_size", 30); RenderingServer.render_loop_enabled = true
	await get_tree().process_frame; await get_tree().process_frame
	print("CORTE abre ", _f)
func fecha() -> void: print("CORTE fecha ", _f); RenderingServer.render_loop_enabled = false
var _f := 0
func _process(_d: float) -> void: _f += 1

func anda(a: String, t: float) -> void: Input.action_press(a); await seg(t); Input.action_release(a)
func ouve(t: float) -> void:
	print("INFO música '%s' contexto '%s' carga %s" % [Som.trilha.agora, Trilha.contexto(), Som.trilha.carga()]); await seg(t)

## Etapa 1: vila, taverna, forja, Mercúrio e boss, cada um com a sua música, o seu fundo e os seus sons.
func c_som() -> void:
	await comecar("gaia", 10.0); _limpar_bichos()
	await levar(20, -12, -1.1); await seg(3.0)
	await abre("Estrada de Gaia: exploração, passos na grama"); await anda("mover_frente", 3.0); await fecha()
	await levar(33, -12, -1.2); await seg(4.0)
	await abre("Vila"); await anda("mover_frente", 2.0); await ouve(4.0); await fecha()
	Jogo.d.hora = 20.6
	var t := PortaCasa.de("taverna_gaia"); await levar(t.fora().x, t.fora().z); await seg(1.0); t.entrar(); await seg(6.0)
	await abre("Taverna: conversa, copos e bardo. A rua fica abafada"); await ouve(7.0); await fecha()
	Jogo.mundo.sala.sair(); await seg(1.5)
	var f := await _forja_filme()
	for k in 3: f._pegar("minerio_ferro")
	await abre("Forja: fole, metal quente e macio"); await evento("interagir"); await seg(0.4)
	await tocar(f, func() -> bool: return f.s.estado_calor() > 0.6); await evento("interagir"); await seg(0.5)
	await tocar(f, func() -> bool: return f.s.estado_calor() < 0.05 or f.s.golpes >= 9); await fecha()
	for i in SessaoForja.N: f.mv.calor[i] = 0.05
	await abre("O mesmo ferro, frio e duro"); for k in 3: f._cursor = Vector2(0, 0); apertar("atacar", true); await seg(0.3); apertar("atacar", false); await seg(0.5)
	await fecha()
	for k in 30:
		for i in SessaoForja.N: f.mv.calor[i] = f.s.faixa.x + f.mv.largura_faixa() * 0.6 if f.s.v[i] > 0.0 else 0.05
		f._cursor = mira_lamina(f).call(k); f._queda = 1.0; f._bater(0.6)
	for l: Array in [["agua", "Têmpera na água: vapor forte"], ["oleo", "Têmpera no óleo: abafada"]]:
		f._ir(TelaForja.F.TEMPERA); await seg(0.4); await abre(l[1]); f._liq = l[0]; f._t = 1.0; f._entrar(); await seg(2.6); await fecha(); f._mergulho = -1.0
	for q: Array in [["res_comum", "Resultado comum"], ["res_epico", "Resultado épico"], ["res_lendario", "Resultado lendário"]]: await abre(q[1]); Som.tocar(q[0]); await seg(1.8); await fecha()
	p._fechar_forja(); await seg(2.0)
	Jogo.d.contadores["pecas_forjadas"] = 1; Jogo.d.hora = 11.0; p.trocar_mundo("mercurio"); await seg(2.0); _limpar_bichos(); await levar(0, 40, 0.0); await seg(5.0)
	await abre("Mercúrio: estranho e metálico, vento oco"); await anda("mover_frente", 2.5); await ouve(4.0); await fecha()
	var j: Jogador = Jogo.jogador
	var arco := item("arco", "madeira_carvalho"); Jogo.d.itens.append(arco); Jogo.equipar(arco)
	var fl := Criativo.monta("flecha", {"ponta": "minerio_ferro"}, 3); fl.municao = 40; Jogo.d.itens.append(fl); Jogo.d.equipado["municao"] = fl.uid; Jogo.equipamento_mudou.emit()
	var d: Mob = Jogo.mundo.nascer("dodo", j.global_position - j.global_basis.z * 9.0); d.vida = 60.0
	await abre("Arco: saída, voo e flecha na carne")
	for i in 3: _mirar_em(d); await acao("atacar", 0.5); await seg(0.7)
	await fecha()
	for q: Array in [["adaga", "Adaga: rápida e leve"], ["espadao", "Montante: corte pesado"], ["lanca", "Lança"]]:
		var a := item(q[0], "minerio_ferro"); Jogo.d.itens.append(a); Jogo.equipar(a); await seg(0.3); await abre(q[1])
		for i in 3: await evento("atacar"); await seg(0.35 if q[0] == "adaga" else 0.6)
		await fecha()
	_limpar_bichos(); await levar(54, 26, 3.6); await seg(1.0)
	var s := Jogo.get_tree().get_nodes_in_group("chefe")
	print("INFO chefes ", s.size())
	await abre("Anfisbena: a música do chefe só entra quando a luta começa")
	for i in 120: Jogo.d.vida = 60.0; await get_tree().process_frame; if i % 40 == 0: print("INFO ", Trilha.contexto(), " ", Som.trilha.agora)
	for i in 5: Jogo.d.vida = 60.0; await evento("desviar"); await seg(0.9)
	await ouve(1.0); await fecha()

## Etapa 2: a Sombra Romântica, do lago às três fases, com o coração no chão e a queda.
func c_romantica() -> void:
	await comecar("venus", 19.0); _limpar_bichos(); await seg(0.3)
	var it := item("espada", "minerio_mercurio", 4); Jogo.d.itens.append(it); Jogo.equipar(it)
	var r: Romantico = null
	for n in Jogo.mundo.get_children(): if n is Romantico and not n.is_queued_for_deletion(): r = n
	if r == null: r = Jogo.mundo.nascer("romantico", Jogo.mundo.no_chao(Vector2(55, -63)))
	await levar(41, -55, -1.0); await seg(3.0)
	await abre("Arena: árvores de coração, doces e cidade grega do outro lado do lago"); await _correr_ate([Vector2(46, -58)], 4.0); await seg(1.0); await fecha()
	await levar(47, -58, -1.0)
	await abre("Fase 1: dança com cortes finos"); await _lutar(r, 9.0); await fecha()
	r.vida = float(r.def.vida) * 0.625; r._ferir(5.0); await seg(2.0)
	await abre("Fase 2: ilusões, espinhos e pétalas teleguiadas"); await _lutar(r, 10.0, false); await fecha()
	r._g = {}; r._fila = [{"tipo": "perfume", "anim": "giro", "dur": 0.9}]; r._pausa = 0.0; Jogo.jogador._folga_tonto = 0; Jogo.jogador.estados.ativos.clear()
	await abre("Veneno romântico: passo pesado e torto, sem dano"); print("INFO modo ", r.modo)
	for i in 110:
		Jogo.d.vida = 60.0; await get_tree().process_frame
		if i % 24 == 0: print("INFO estados ", Jogo.jogador.estados.ativos)
	await fecha()
	r._chipre = false; r.vida = float(r.def.vida) * 0.285; r._ferir(8.0); await seg(3.6)
	await abre("Fase 3: o coração petrificado, enraizado, é o ponto fraco"); await _lutar(r, 2.0, false)
	print("INFO coração ", is_instance_valid(r.coracao), " vida ", r.vida)
	var j: Jogador = Jogo.jogador
	for i in 170:
		if not is_instance_valid(r.coracao) or not is_instance_valid(r): break
		Jogo.d.vida = 60.0; j.folego = 100.0; j._iframes = 0.3; var d: Vector3 = r.coracao.global_position - j.global_position; d.y = 0.0
		_mirar_em(r.coracao, 0.15)
		if d.length() > 1.9: Input.action_press("mover_frente")
		else:
			Input.action_release("mover_frente")
			if i % 9 == 0: evento("atacar")
		await get_tree().process_frame
	Input.action_release("mover_frente"); print("INFO coração depois ", is_instance_valid(r.coracao), " vida ", r.vida if is_instance_valid(r) else -1.0, " estado ", r.estado if is_instance_valid(r) else -1)
	await _lutar(r, 1.5) ; await fecha()
	if is_instance_valid(r) and r.vivo(): r.vida = 4.0
	if is_instance_valid(r) and is_instance_valid(r.coracao): r.coracao.queue_free()
	await abre("Queda: Coração Petrificado, Faca Pétala e a receita da Floreio"); await _lutar(r, 5.0); await fecha()
	print("INFO itens ", Jogo.d.itens.map(func(x: Dictionary) -> String: return str(x.nome)), " receita ", Jogo.d.marcas.has("receita_floreio"))

func c_foto_campo() -> void:
	await comecar("gaia", 15.0); var j: Jogador = Jogo.jogador; var c := CampoCogumelo.centro(Jogo.mundo)
	await levar(c.x + 24, c.y - 26, 0.0); j.camera.guinada = atan2(24.0, -26.0); await seg(2.0); await foto("a_longe")
	await levar(c.x + 13, c.y - 10, 0.0); j.camera.guinada = atan2(13.0, -10.0); await seg(3.0); await foto("b_dentro"); print("INFO campo ", Ambiente.campo, " música ", Som.trilha.agora, " duendes ", get_tree().root.find_children("*", "Duende", true, false).size(), " cogumelos ", get_tree().get_nodes_in_group("alvo").filter(func(m: Node) -> bool: return m is CogumeloVivo).size())
	Jogo.ui.visible = false
	var cam := _camera(36.0)
	for n: Npc in Jogo.mundo.find_children("*", "Npc", true, false): if n.id == "jambo": var q := n.global_position + Vector3.UP * 0.6; cam.global_position = q - n.global_basis.z * 3.2 + Vector3.UP * 0.5; cam.look_at(q); await foto("c_jambo")
	var ds := get_tree().root.find_children("*", "Duende", true, false)
	if not ds.is_empty(): var q: Vector3 = ds[0].global_position + Vector3.UP * 0.45; ds[0].set_process(false); cam.global_position = q - ds[0].global_basis.z * 2.2 + Vector3.UP * 0.3; cam.look_at(q); await foto("d_duende")
	var m: Mob = Jogo.mundo.nascer("cogumelo_vivo", Jogo.mundo.no_chao(c + Vector2(1, 3))); m.set_physics_process(false); m.modelo._mover("parado", 0, 0.1); m.modelo._posar(); m.rotation.y = 0.0
	var q2 := m.global_position + Vector3.UP * 0.5; cam.global_position = q2 + Vector3(-1.0, 0.5, -2.4); cam.look_at(q2); await foto("e_mob")
	for i in 30: m.modelo.animar("aviso", 0.0, 0.016)
	await foto("f_mob_incha")
	Jogo.d.marcas["duende_forja"] = 2; GarrafaDeDuende.erguer(); var g := GarrafaDeDuende.fora; await levar(-3, 9, 0.0); await seg(1.0); var q3 := g.global_position + Vector3.UP * 0.7
	cam.global_position = q3 + Vector3(1.6, 0.7, 3.0); cam.look_at(q3); await foto("g_garrafa")
	Jogo.d.hora = 23.0; await levar(c.x + 13, c.y - 10, 0.0); j.camera.guinada = atan2(13.0, -10.0); j.camera.cam.make_current(); Jogo.ui.visible = true; await seg(2.0); await foto("h_noite")

## Etapa 3: o campo de cogumelos, a fumaça que confunde, os duendes, a garrafa, o Jambo, a mesa e o back.
func c_campo() -> void:
	await comecar("gaia", 17.0); var j: Jogador = Jogo.jogador; var c := CampoCogumelo.centro(Jogo.mundo)
	for m: Node in get_tree().get_nodes_in_group("alvo"): if m is Mob: m.queue_free()
	await levar(c.x + 22, c.y - 25, 0.0); j.camera.guinada = atan2(22.0, -25.0); await seg(4.0)
	await abre("Campo dos Chapéus: o céu puxa para o roxo a qualquer hora"); await _correr_ate([c + Vector2(6, -8)], 4.5); await seg(0.8); await fecha()
	await levar(c.x + 1, c.y - 1, 0.0); await seg(1.0)
	var m: Mob = Jogo.mundo.nascer("cogumelo_vivo", j.global_position - j.global_basis.z * 6.0); m._acordar_bravo(20.0); j.camera.guinada = 0.0
	await abre("Chapéu Andante: incha, estoura e a fumaça confunde por uns 3 segundos")
	for i in 130:
		await get_tree().process_frame; _mirar_em(m, 0.2)
		if j.estados.tem("zonzo"): break
	print("INFO estados ", j.estados.ativos, " trocado ", Som.trocado); Input.action_press("mover_frente"); await seg(1.6); Input.action_release("mover_frente"); print("INFO estados ", j.estados.ativos, " trocado ", Som.trocado); await seg(1.2); await fecha()
	for i in 5: if is_instance_valid(m) and m.vivo(): m.levar_golpe({"dano": 30.0, "autor": j, "origem": j.global_position, "critico": true})
	j.estados.ativos.clear(); await seg(1.5)
	var ds: Array = get_tree().root.find_children("*", "Duende", true, false); var d: Duende = ds[1]; d._anda = false; d._t = 30.0
	await levar(d.global_position.x + 1.3, d.global_position.z + 1.3, 0.0); _mirar_em(d); j.rotation.y = j.camera.guinada; await seg(0.6)
	await abre("Conversar com um duende"); d._usar(); await seg(2.8); await fecha()
	Jogo.dar("frasco_vazio", 1, true); j.agachado = true; d._t = 30.0; d._anda = false; await seg(0.3)
	await abre("Agachado, com frasco vazio: ele topa entrar na garrafa"); print("INFO rótulo ", d._rotulo()); await seg(0.8); d._usar(); await seg(2.4); print("INFO bolsa ", Jogo.d.consumiveis, " ativo ", Duende.ativo()); await fecha()
	var jb: Npc = null
	for n: Npc in Jogo.mundo.find_children("*", "Npc", true, false): if n.id == "jambo": jb = n
	Jogo.d.ouro = 200; var f := jb.global_position - jb.global_basis.z * 2.0; await levar(f.x, f.z, 0.0); _mirar_em(jb); j.rotation.y = j.camera.guinada; await seg(0.5)
	await abre("Jambo vende cogumelo e tempero jamaicano"); await seg(1.5); Jogo.ui.abrir_loja("jambo"); await seg(2.6); await fechar(); await fecha()
	Jogo.dar("erva_risonha", 2, true); Jogo.dar("palha_milho", 1, true); Jogo.ui.abrir_marcenaria(); await seg(0.6)
	var t: TelaMarcenaria = null
	for x in Jogo.ui.telas.get_children(): if x is TelaMarcenaria: t = x
	await abre("Mesa de madeira: enrolar o back"); await seg(1.5); t.enrolar(); await seg(1.6); await fechar(); await fecha()
	await levar(c.x + 4, c.y - 5, 0.0); j.camera.guinada = 2.4; j.camera.inclina = -0.12; await seg(0.8)
	await abre("O back: cor mais viva, bicho mais alto, detalhe no mato. Nada de vantagem em briga"); await seg(1.2); j.usar_consumivel("back:1"); await seg(4.0); j.camera.guinada = 2.9; await anda("mover_frente", 2.5); print("INFO brisa ", Brisa.forca()); await fecha()
	Brisa.apagar(); await levar(-3.0, 9.6, 0.4); await seg(0.5); j.usar_consumivel("duende:2"); await seg(1.0); _mirar_em(GarrafaDeDuende.fora); j.rotation.y = j.camera.guinada
	await abre("Na porta da forja, a sorte vale para quem trabalha ali"); await seg(3.0); print("INFO forja ", Duende.na_forja(), " ativo ", Duende.ativo()); await fecha()

## Custo do visual: chamadas, triângulos e tempo de quadro. O computador daqui não tem placa de vídeo: só a comparação entre linhas vale.
func c_custo() -> void:
	await comecar("gaia", 21.5); _limpar_bichos(); var pior := 0.0; var ang := 0.0
	await levar(33.0, -14.0, 0.0); RenderingServer.render_loop_enabled = true
	for k in 12:
		Jogo.jogador.camera.guinada = k * TAU / 12.0; await quadros(6); var pr := float(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
		if pr > pior: pior = pr; ang = k * TAU / 12.0
	Jogo.jogador.camera.guinada = ang; await quadros(30)
	for n in 4:
		Jogo.opcoes.crt = n; await quadros(8); var t0 := Time.get_ticks_usec()
		for k in 24: await get_tree().process_frame
		print("CUSTO crt=%d ms=%.1f chamadas=%d tri=%d" % [n, (Time.get_ticks_usec() - t0) / 24000.0, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
	Jogo.opcoes.crt = 2; await foto("vila")
	Jogo.jogador.camera.guinada = atan2(-3.0, -60.0) ; Jogo.jogador.camera.inclina = 0.1; await levar(24, 10, 0.0); await seg(1.5); await foto("lua")
	var c := CampoCogumelo.centro(Jogo.mundo); await levar(c.x + 3, c.y + 1, 0.0); await seg(2.0); await foto("campo")

func quadros(n: int) -> void:
	RenderingServer.render_loop_enabled = true
	for k in n: await get_tree().process_frame

func c_modelos() -> void:
	await comecar("gaia", 20.2); _limpar_bichos(); var c := CampoCogumelo.centro(Jogo.mundo)
	var olhar := func(n: Node3D, d: float, alto: float) -> void:
		var cam := Camera3D.new(); Jogo.mundo.add_child(cam); cam.fov = 40.0; cam.global_position = n.global_position + (-n.global_transform.basis.z).rotated(Vector3.UP, 0.5) * d + Vector3.UP * alto; cam.look_at(n.global_position + Vector3.UP * alto * 0.62); cam.current = true
	await levar(c.x - 1.0, c.y + 5.5, 0.0); await seg(1.5); await foto("a_jogo")
	for q: Node in Jogo.mundo.get_children(): if q is Jambo: olhar.call(q.modelo, 3.0, 1.0); await seg(0.6); await foto("b_jambo"); break
	for q: Node in Jogo.mundo.get_children(): if q is Duende: q.set_process(false); q.modelo.animar("parado", 0.0, 0.2); olhar.call(q, 2.6, 0.9); await seg(0.2); await foto("c_duende"); break
	var b: Mob = Jogo.mundo.nascer("cogumelo_vivo", Jogo.mundo.no_chao(c + Vector2(3, 4))) if Jogo.mundo.has_method("nascer") else null
	if b: olhar.call(b, 2.8, 1.0); await seg(0.4); await foto("d_cogumelo")
	Jogo.jogador.camera.make_current() if Jogo.jogador.camera is Camera3D else null
	await levar(3.0, 13.0, 0.0); await seg(1.0)
	for q: Node in Jogo.mundo.get_children(): if q is GatoDaForja: q.set_process(false); q.modelo.animar("parado", 0.0, 0.2); olhar.call(q, 1.7, 0.55); await seg(0.2); await foto("e_gato"); break


## Uma espada já usada, com sigilo de fogo e olho, para as provas da arma viva.
func espada_viva(nv: int, rf: int, enc: Array) -> Dictionary:
	var ps := {}
	for d: Dictionary in Dados.tipos.espada_curta.partes: ps[d.id] = FabricaItem.parte_crua("espada_curta", d.id, "couro_javali" if d.classe == "contato" else "minerio_ferro"); ps[d.id].qualidade = 3; ps[d.id].props.volume = float(d.comp) * FabricaItem._media(d.perfil) * 2.0 * float(d.esp); ps[d.id].molde = FabricaItem.molde_ideal("espada_curta", d.id)
	var it := FabricaItem.novo_item("espada_curta", ps); it.nivel_uso = nv; it.refino = rf; it.encantos = enc; FabricaItem.recalcular(it); it.uso = 30.0; it.desgaste = float(it.atributos.durabilidade) * 0.55
	Jogo.d.itens.append(it); Jogo.d.equipado.arma = it.uid; Jogo.equipamento_mudou.emit(); return it

func c_ficha() -> void:
	await comecar("gaia", 21.0); _limpar_bichos(); var it := espada_viva(7, 3, ["runa_brasa", "olho_hipnotico"]); Jogo.d.ouro = 500
	for k: String in ["carvao", "pedra", "minerio_ferro", "gosma", "pena_dodo"]: Jogo.dar(k, 12, true)
	Jogo.dar_consumivel("duende", 1); await seg(1.0)
	var b := TelaBancada.new(); b.modo = "partes"; b.item = it; Jogo.ui.abrir(b); await seg(0.6); await foto("a_bancada"); b.fechar(); await seg(0.3)
	var m := TelaEncantamento.new(); m.item = it; Jogo.ui.abrir(m); await seg(0.6); await foto("b_mesa"); m.fechar(); await seg(0.3)
	var v := TelaInventario.new(); Jogo.ui.abrir(v); await seg(0.8); await foto("c_bolsa"); v._detalhar(); await seg(0.5); await foto("d_detalhe"); v.fechar(); await seg(0.3)
	var o := TelaOpcoes.new(); Jogo.ui.abrir(o); await seg(0.5); await foto("e_opcoes")

func vira(de: Vector2, para: Vector2, inc := -0.12) -> void:
	await levar(de.x, de.y, 0.0); var a := atan2(-(para.x - de.x), -(para.y - de.y)); Jogo.jogador.rotation.y = a; Jogo.jogador.camera.guinada = a; Jogo.jogador.camera.inclina = inc

## O passeio da noite: vila, taverna, forja, campo dos cogumelos, Vênus e a Sombra Romântica.
func c_noite() -> void:
	await comecar("gaia", 21.5); _limpar_bichos(); Jogo.opcoes.crt = 1
	await vira(Vector2(26, -8), Vector2(46, -26)); await seg(5.0)
	await abre("Vila à noite: calçada, tochas e a torre torta"); await anda("mover_frente", 3.5); await ouve(1.5); await fecha()
	for q: Array in [[0, "CRT desligada"], [2, "CRT média"], [3, "CRT forte"], [1, "CRT leve, a que vem ligada"]]: Jogo.opcoes.crt = q[0]; await seg(0.2); await abre(q[1]); await seg(1.6); await fecha()
	await vira(Vector2(24, 10), Vector2(28, 60), 0.10); await seg(1.0)
	await abre("A lua pisca e olha em volta"); await seg(5.0); await fecha()
	Jogo.d.hora = 20.6; var t := PortaCasa.de("taverna_gaia"); await levar(t.fora().x, t.fora().z); await seg(1.0); t.entrar(); await seg(6.0)
	await abre("Taverna: o alaúde do bardo"); await ouve(6.5); await fecha(); Jogo.mundo.sala.sair(); await seg(1.5)
	Jogo.d.hora = 21.5; var g: GatoDaForja = null
	for n in Jogo.mundo.get_children(): if n is GatoDaForja: g = n
	var gp := Vector2(g.position.x, g.position.z); await vira(gp + Vector2(1.6, 2.6), gp, -0.24); await seg(4.5)
	await abre("O gato da forja"); await seg(1.0); g._usar(); await ouve(3.5); await fecha()
	var f := await _forja_filme(); for k in 3: f._pegar("minerio_ferro")
	await abre("Forja: aqui a música é o martelo"); await evento("interagir"); await seg(0.4); await tocar(f, func() -> bool: return f.s.estado_calor() > 0.6); await evento("interagir"); await seg(0.5)
	await tocar(f, func() -> bool: return f.s.estado_calor() < 0.05 or f.s.golpes >= 6); await fecha(); p._fechar_forja(); await seg(1.5)
	var it := espada_viva(8, 4, ["runa_brasa", "olho_hipnotico"]); await seg(0.3)
	var b := TelaBancada.new(); b.modo = "partes"; b.item = it; for k: String in ["carvao", "pedra", "minerio_ferro"]: Jogo.dar(k, 12, true)
	Jogo.d.ouro = 500; Jogo.ui.abrir(b); await seg(0.5); await abre("Arma viva: nível, refino, balanço, efeito em graus"); await seg(1.5); b._cuidar("amolar"); await seg(2.5); await fecha(); b.fechar()
	var c := CampoCogumelo.centro(Jogo.mundo); await vira(c + Vector2(4, 9), c + Vector2(-3.4, 2.6)); await seg(5.0)
	await abre("Campo dos Chapéus: Jambo no caldeirão"); await anda("mover_frente", 2.6); await ouve(2.5); await fecha()
	await vira(c + Vector2(2, 6), c + Vector2(14, 3)); await seg(0.5); var bs: Array = []
	for k in 3: bs.append(Jogo.mundo.nascer("cogumelo_vivo", Jogo.mundo.no_chao(c + Vector2(6.0 + k * 0.9, 4.6 + k * 1.1))))
	for m: Mob in bs: m.vida = 60.0
	await abre("Fogo III: queima quem apanha e passa para os vizinhos")
	for i in 14:
		Jogo.d.vida = 60.0; Jogo.jogador.folego = 100.0; var vivos: Array = bs.filter(func(m: Variant) -> bool: return is_instance_valid(m) and m.vivo())
		if vivos.is_empty(): break
		_mirar_em(vivos[0], 0.3)
		if Jogo.jogador.global_position.distance_to(vivos[0].global_position) > 2.0: await anda("mover_frente", 0.3)
		await evento("atacar"); await seg(0.3)
	await fecha()
	Jogo.d.contadores["pecas_forjadas"] = 1; p.trocar_mundo("venus"); await seg(2.0); _limpar_bichos(); Jogo.d.hora = 21.5
	await vira(Vector2(20, 50), Vector2(26, 110), 0.06); await seg(5.0)
	await abre("Vênus: harpa, e a lua apaixonada"); await ouve(6.0); await fecha()
	var r: Romantico = null
	for n in Jogo.mundo.get_children(): if n is Romantico and not n.is_queued_for_deletion(): r = n
	if r == null: r = Jogo.mundo.nascer("romantico", Jogo.mundo.no_chao(Vector2(55, -63)))
	await levar(47, -58, -1.0); await seg(1.0)
	await abre("Sombra Romântica: valsa triste"); await _lutar(r, 11.0); await fecha(); print("FIM noite")

## Uma peça da qualidade e do efeito pedidos, com as partes que a forja entregaria.
func peca_pronta(tipo: String, q: int, mat: String, enc := [], nv := 1) -> Dictionary:
	var ps := {}
	for d: Dictionary in Dados.tipos[tipo].partes:
		var x := FabricaItem.parte_crua(tipo, d.id, "couro_javali" if d.classe == "contato" else mat); x.qualidade = q; x.props.volume = float(d.comp) * FabricaItem._media(d.perfil) * 2.0 * float(d.esp); x.molde = FabricaItem.molde_ideal(tipo, d.id); ps[d.id] = x
	var it := FabricaItem.novo_item(tipo, ps); it.encantos = enc; it.nivel_uso = nv; FabricaItem.recalcular(it); return it

func revelar(f: TelaForja, it: Dictionary, notas: Array) -> void:
	var pid := FabricaItem.id_principal(it.tipo); f.tipo = it.tipo; f.parte = pid; f._encaixe = it.partes
	var i := 0
	for k: String in MetalVivo.ETAPAS: f.mv.notas[k] = notas[i]; i += 1
	Jogo.d.itens.append(it); f._resultado = {"ok": true, "parte": it.partes[pid], "item": it, "sorte": int(it.qualidade) >= 5, "nova": false}; f._ir(TelaForja.F.REVELAR)

func c_revela() -> void:
	var f := await _forja_filme(); f._pegar("minerio_ferro"); await evento("interagir"); await seg(0.4)
	for q: Array in [["a_comum", peca_pronta("adaga", 2, "minerio_ferro"), [0.6, 0.5, 0.7, 0.4, 0.6], 0.9, 2.2], ["b_epica", peca_pronta("machado", 4, "minerio_ferro", ["runa_geada"]), [0.9, 0.9, 0.8, 0.9, 0.7], 1.3, 3.0], ["c_lendaria", peca_pronta("espada", 5, "minerio_ferro", ["runa_brasa", "olho_hipnotico"], 5), [1.0, 1.0, 1.0, 0.95, 1.0], 2.6, 4.6]]:
		revelar(f, q[1], q[2])
		if q[0] == "c_lendaria": await seg(1.0); await foto(q[0] + "_0"); await seg(float(q[3]) - 1.0)
		else: await seg(q[3])
		await foto(q[0] + "_1"); await seg(float(q[4]) - float(q[3])); await foto(q[0] + "_2")

func c_sol() -> void:
	await comecar("gaia", 9.5); _limpar_bichos(); await levar(24, 10, 0.0); await seg(1.0)
	for h: Array in [[9.5, "gaia"], [16.8, "tarde"]]:
		Jogo.d.hora = h[0]; await seg(1.0); var d: Vector3 = Jogo.mundo.ambiente._ceu.get_shader_parameter("lua_dir"); Jogo.jogador.camera.guinada = atan2(-d.x, -d.z); Jogo.jogador.camera.inclina = clampf(asin(d.y) - 0.25, -0.2, 0.5); await seg(1.0); await foto(h[1])

func c_estreia() -> void:
	var f := await _forja_filme(); f._pegar("minerio_ferro"); await evento("interagir"); await seg(0.4)
	for q: Array in [["Comum: brilho leve", peca_pronta("adaga", 2, "minerio_ferro"), [0.6, 0.5, 0.7, 0.4, 0.6], 3.2], ["Obra-prima com gelo", peca_pronta("machado", 4, "minerio_ferro", ["runa_geada"]), [0.9, 0.9, 0.8, 0.9, 0.7], 4.4], ["Lendária com fogo", peca_pronta("espada", 5, "minerio_ferro", ["runa_brasa"], 7), [1.0, 1.0, 1.0, 0.95, 1.0], 7.0]]:
		await abre(q[0]); revelar(f, q[1], q[2]); await seg(q[3]); await fecha()
	p._fechar_forja(); await seg(1.0); Jogo.d.hora = 16.8; _limpar_bichos(); await levar(24, 10, 0.0); await seg(1.0)
	var d: Vector3 = Jogo.mundo.ambiente._ceu.get_shader_parameter("lua_dir"); Jogo.jogador.camera.guinada = atan2(-d.x, -d.z); Jogo.jogador.camera.inclina = clampf(asin(d.y) - 0.25, -0.2, 0.5); await seg(4.0)
	await abre("Sol novo"); await seg(6.0); await fecha(); print("FIM estreia")
