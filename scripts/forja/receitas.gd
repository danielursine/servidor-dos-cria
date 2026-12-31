class_name Receitas
## Memória do que o jogador já conseguiu fazer. Nunca uma lista entregue pronta:
## a página nasce no dia em que a peça nasce, com os números que ELE usou.

## Devolve true se é a primeira vez que essa criação sai da bigorna.
static func lembrar(it: Dictionary, onde: Dictionary = Jogo.d) -> bool:
	var pr: Dictionary = it.partes[FabricaItem.id_principal(it.tipo)].props
	var nova: bool = not onde.receitas.has(it.tipo)
	var r: Dictionary = onde.receitas.get(it.tipo, {"vezes": 0, "dia": int(onde.dia), "melhor": 0, "nome": "", "materiais": {}, "materia": 0.0})
	r.vezes = int(r.vezes) + 1
	if int(it.qualidade) > int(r.melhor):
		r.melhor = int(it.qualidade)
		r.nome = it.nome
		r.materiais = pr.materiais.duplicate()
		r.materia = float(pr.volume)
	onde.receitas[it.tipo] = r
	# A primeira feita à mão ensina o projeto: depois dá para repetir de memória, no dado.
	if nova and onde == Jogo.d and not it.tipo in ["arco", "besta", "flecha", "escudo", "amuleto"]: Caderno.anotar("projeto", it.tipo, "Projeto aprendido: %s. Na bancada de ferro dá para repetir de memória." % Dados.tipos[it.tipo].nome)
	if nova and onde == Jogo.d and Dados.tipos[it.tipo].grupo in ["armadura", "calcado"]: dar_pista()
	return nova

## Fez uma peça de vestir: o diário aponta para a próxima, sem dizer a conta.
static func dar_pista() -> void:
	for m: Dictionary in Dados.forja.moldes:
		if m.parte == "reforco" and Jogo.d.itens.any(func(x: Dictionary) -> bool: return Equipo.blindada(x)): continue
		if m.parte != "reforco" and Jogo.d.receitas.has(m.tipo): continue
		Caderno.anotar("projeto", "pista_" + str(m.tipo), str(m.pista)); return
	if not Jogo.d.receitas.has("sandalias"): Caderno.anotar("projeto", "pista_sandalias", str(Dados.forja.pista_sandalias))

static func quanto(vol: float) -> String:
	return "um punhado" if vol < 260.0 else "pouca matéria" if vol < 640.0 else "matéria média" if vol < 1150.0 else "bastante matéria" if vol < 1950.0 else "matéria demais para um braço só"

static func pagina(tipo: String) -> String:
	var r: Dictionary = Jogo.d.receitas[tipo]
	var m := PackedStringArray()
	for id: String in r.materiais: m.append(str(Dados.material(id).nome).to_lower())
	return "%s\nMelhor até hoje: %s (%s).\nSaiu de %s, com %s.\nFeita %d %s. Primeira no dia %d." % [Dados.tipos[tipo].nome, r.nome, str(Dados.qualidade(int(r.melhor)).nome).to_lower(), quanto(float(r.materia)), " e ".join(m), int(r.vezes), "vez" if int(r.vezes) == 1 else "vezes", int(r.dia)]
