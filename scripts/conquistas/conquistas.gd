class_name Conquistas
## Marcos escondidos. Cada conquista concede um efeito real, lido por bonus().

static func contar(contador: String, quanto := 1.0) -> void:
	Jogo.d.contadores[contador] = float(Jogo.d.contadores.get(contador, 0.0)) + quanto
	for id: String in Dados.conquistas:
		var c: Dictionary = Dados.conquistas[id]
		if c.contador == contador and not Jogo.d.conquistas.has(id) and Jogo.d.contadores[contador] >= float(c.meta):
			Jogo.d.conquistas.append(id)
			Caderno.anotar("conquista", id, "%s. %s %s" % [c.nome, c.texto, descrever(c.efeito)])
			Jogo.conquista.emit(c)

static func bonus(chave: String) -> float:
	var s := 0.0
	for id: String in Jogo.d.get("conquistas", []):
		s += float(Dados.conquistas.get(id, {}).get("efeito", {}).get(chave, 0.0))
	return s

static func descrever(e: Dictionary) -> String:
	var t := PackedStringArray()
	for k: String in e:
		var pct := int(round(float(e[k]) * 100))
		match k:
			"dano_contra_dodo": t.append("+%d%% de dano contra dodôs." % pct)
			"dano_contra_aranha": t.append("+%d%% de dano contra aranhas." % pct)
			"resistencia": t.append("Todo golpe dói %d%% menos." % pct)
			"faixa_calor": t.append("O material perdoa mais no fogo.")
			"escoria_guarda": t.append("A escória guarda mais do que era.")
			"madeira_extra": t.append("Cada árvore dá uma madeira a mais.")
			"minerio_extra": t.append("Cada veio dá uma peça a mais.")
			"janela_aparar": t.append("Aparar ficou mais fácil.")
			"folego": t.append("+%d%% de fôlego." % pct)
			"preco": t.append("Clientes aceitam pagar %d%% a mais." % pct)
			"contra_auto": t.append("Aparar no instante certo já devolve o golpe sozinho.")
			"investida": t.append("Atacar saindo do desvio corta %d%% mais fundo." % pct)
			"pulo": t.append("O salto ficou mais alto.")
			"correr": t.append("Você corre %d%% mais rápido." % pct)
			"dano": t.append("+%d%% de dano." % pct)
	return " ".join(t)
