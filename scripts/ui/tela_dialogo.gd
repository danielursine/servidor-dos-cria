class_name TelaDialogo
extends Painel
## Conversa curta. As opções nascem do papel do NPC nos dados.

var npc: Npc
var fala := ""

func _init() -> void: largura = 860

func atualizar() -> void:
	titulo = npc.def.nome
	cabeca(dir, "“%s”" % fala)
	texto(dir, Gente.sentimento(npc.id), 22, Tema.BRASA.darkened(0.25) if Gente.relacao(npc.id) < -5.0 else Color(Tema.TINTA, 0.75))
	if Gente.relacao(npc.id) < -5.0:
		var custo := Gente.preco_desculpa(npc.id)
		botao(esq, "Pedir desculpa   %d" % custo, func() -> void:
			if Gente.pedir_desculpa(npc.id): fala = Gente.perfil(npc.id).perdoa; npc.dizer("...", "alegre"); Som.tocar("moeda")
			refazer(), int(Jogo.d.ouro) >= custo)
	var mimo := Gente.presente(npc.id)
	if mimo != "" and Gente.relacao(npc.id) > -60.0:
		botao(esq, "Dar presente: " + str(Dados.material(mimo).nome), func() -> void:
			Gente.dar_presente(npc.id, mimo)
			fala = "Pra mim? Você lembrou!" if mimo == Gente.perfil(npc.id).desejo[0] else "Vai ser útil. Fico te devendo."
			npc.dizer("♥", "alegre", Color("#ff9ab0")); Som.tocar("conquista"); refazer())
	if npc.def.has("flor"): _amor()
	if Vampiro.pode_beber(npc): botao(esq, "Beber do pescoço", func() -> void: Jogo.jogador.vampiro.beber_de(npc); queue_free(), true, Callable(), "pocao")
	if npc.def.has("loja") and Gente.fechada(npc.id): texto(dir, "A loja está fechada para você até amanhã.", 22, Tema.BRASA.darkened(0.25))
	elif npc.def.has("loja"): botao(esq, "Negociar", func() -> void: Jogo.ui.abrir_loja(npc.id); queue_free())
	if npc.def.has("contrato"):
		var c: Dictionary = Dados.npcs.contratados[npc.def.contrato]
		if Jogo.d.contratados.has(npc.def.contrato):
			if Encomendas.eh_ferreiro(npc.def.contrato):
				botao(esq, "Encomendas", func() -> void: Jogo.ui.abrir_encomendas(npc.def.contrato); queue_free(), true, Callable(), "forjar")
				if Encomendas.fila(npc.def.contrato).is_empty(): texto(dir, "A fila dele está vazia." if npc.def.visual.sexo == "m" else "A fila dela está vazia.", 20, Color(Tema.TINTA, 0.6))
			botao(esq, "Dispensar do serviço", func() -> void:
				Contratos.dispensar(npc.def.contrato)
				fala = "Tá certo. A gente se vê por aí."
				refazer())
			texto(dir, Encomendas.animo(npc.def.contrato) if Encomendas.eh_ferreiro(npc.def.contrato) else _humor(), 22, Color(Tema.TINTA, 0.7))
		else:
			botao(esq, "Chamar para trabalhar", func() -> void:
				var r := Contratos.contratar(npc.def.contrato)
				fala = r if r != "" else "Fechado. Tô indo pra lá agora." if Encomendas.eh_ferreiro(npc.def.contrato) else "Fechado. Amanhã cedo eu tô lá."
				refazer())
			if c.has("nivel"): texto(dir, "Ferreiro de nível %d de 4." % int(c.nivel) if npc.def.visual.sexo == "m" else "Ferreira de nível %d de 4." % int(c.nivel), 22)
			if c.has("oficio"): texto(dir, c.oficio, 22)
			if Encomendas.eh_ferreiro(npc.def.contrato) and not Encomendas.liberado(npc.def.contrato): texto(dir, "A fama da sua forja ainda não chegou até aqui. Encomendas do mural espalham o nome.", 21, Tema.BRASA.darkened(0.25))
			texto(dir, "%d de ouro agora, %d por dia. %s" % [int(int(c.custo) * (1.0 - Loja.labia())), int(c.salario), c.limite], 21, Color(Tema.TINTA, 0.75))
	botao(esq, "Perguntar outra coisa", func() -> void:
		var f: Array = npc.def.falas
		var e := Npc.estado(npc.id)
		fala = f[int(e.falas) % f.size()]
		e.falas = int(e.falas) + 1
		refazer())
	botao(esq, "Até logo", fechar)

func _humor() -> String:
	var h := float(Jogo.d.contratados[npc.def.contrato].humor)
	return "Parece contente." if h > 0.75 else "Trabalha calado." if h > 0.4 else "Olha para a porta mais do que devia."

## Flor na mão, convite para andar junto e o mimo do dia.
func _amor() -> void:
	var nid := npc.id
	if Gente.relacao(nid) > -25.0:
		for f: String in Par.FLORES:
			if Jogo.qtd(f) <= 0: continue
			botao(esq, "Dar flor: " + str(Dados.material(f).nome), func() -> void:
				var era := Par.eh(nid)
				fala = Par.dar_flor(nid, f)
				npc.dizer("♥" if Par.eh(nid) else "...", "alegre", Color("#ff9ab0"))
				if Par.eh(nid): Efeitos.coracoes(npc.global_position + Vector3.UP * 1.7, 14 if not era else 6)
				Som.tocar("conquista" if Par.eh(nid) and not era else "menu"); refazer())
	if not Par.eh(nid): return
	texto(dir, "Anda junto: %s." % Par.AJUDA[npc.def.ajuda][1], 21, Color("#ff9ab8"))
	if Par.segue(nid): botao(esq, "Pode ficar por aqui", func() -> void: Par.ficar(nid); fala = "Tá bem. Você sabe onde me achar."; refazer())
	else: botao(esq, "Vem comigo", func() -> void: fala = Par.chamar(nid); refazer())
	if int(Gente.estado(nid).get("mimo_dia", 0)) != int(Jogo.d.dia):
		botao(esq, "Tem alguma coisa pra mim?", func() -> void: fala = "Guardei isto pra você: %s." % str(Dados.material(Par.mimo(nid)).nome); refazer())
