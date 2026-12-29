class_name TelaDialogo
extends Painel
## Conversa curta. As opções nascem do papel do NPC nos dados.

var npc: Npc
var fala := ""

func _init() -> void: largura = 860

func atualizar() -> void:
	titulo = npc.def.nome
	cabeca(dir, "“%s”" % fala)
	if npc.def.has("loja"): botao(esq, "Negociar", func() -> void: Jogo.ui.abrir_loja(npc.id); queue_free())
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
			if Encomendas.eh_ferreiro(npc.def.contrato) and not Encomendas.liberado(npc.def.contrato): texto(dir, "Seu nome ainda não chegou até aqui. Encomendas do mural fazem fama.", 21, Tema.BRASA.darkened(0.25))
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
