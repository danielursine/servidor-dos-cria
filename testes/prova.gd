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
