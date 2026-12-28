class_name Magia
## Magia montada em três camadas: FORMA + EFEITOS + MODIFICADORES.
## {forma, efeitos:[...], mods:[...], nome}. A execução no mundo fica em lancador.gd.

static func conhece(camada: String, id: String) -> bool:
	return int(Jogo.d.runas.get(camada + "/" + id, 0)) >= 2 and Dados.magia[camada][id].pronta

## Uma inscrição mostra meia runa. Duas metades formam a palavra inteira.
static func achar_metade(chave: String, marca: String) -> String:
	if Jogo.d.marcas.has(marca):
		return "A inscrição já não diz mais nada de novo."
	Jogo.d.marcas[marca] = true
	return aprender(chave, 1)

static func aprender(chave: String, metades: int) -> String:
	var antes := int(Jogo.d.runas.get(chave, 0))
	Jogo.d.runas[chave] = mini(2, antes + metades)
	var par := chave.split("/")
	var nome: String = Dados.magia[par[0]][par[1]].nome
	if Jogo.d.runas[chave] >= 2 and antes < 2:
		Caderno.anotar("grimorio", chave, "Runa inteira: %s." % nome)
		Som.tocar("magia")
		return "As duas metades se juntam na sua cabeça: %s." % nome
	Caderno.anotar("grimorio", chave + "_meia", "Meia runa rabiscada: \"%s…\"" % nome.left(ceili(nome.length() / 2.0)))
	return "Metade de uma palavra. O resto deve estar em outra pedra."

static func custo(m: Dictionary) -> float:
	var ef := 0.0
	for e: String in m.efeitos:
		ef += float(Dados.magia.efeitos[e].custo) * (1.0 - afinidade(e) * 0.35)
	var k: float = float(Dados.magia.formas[m.forma].custo) * maxf(ef, 0.4)
	for x: String in m.mods:
		k *= float(Dados.magia.modificadores[x].custo)
	return k

static func instabilidade(m: Dictionary) -> float:
	var s: float = 0.02 * m.efeitos.size()
	for x: String in m.mods:
		s += float(Dados.magia.modificadores[x].instabilidade)
	for e: String in m.efeitos:
		if m.efeitos.has(Dados.magia.efeitos[e].oposto):
			s += 0.18
	return s

## Uso repetido cria afinidade com o elemento e enfraquece o oposto.
static func afinidade(ef: String) -> float:
	var meu := float(Jogo.d.afinidade.get(ef, 0.0))
	var op := float(Jogo.d.afinidade.get(Dados.magia.efeitos[ef].oposto, 0.0))
	return clampf((meu - op) / 80.0, -0.6, 1.0)

static func praticar(m: Dictionary) -> void:
	for e: String in m.efeitos:
		Jogo.d.afinidade[e] = float(Jogo.d.afinidade.get(e, 0.0)) + 1.0
	Evolucao.praticar("magia", 2.0)

static func potencia(m: Dictionary, cajado: Dictionary) -> float:
	var k := 0.6 + float(cajado.atributos.conducao) * 0.7 + Evolucao.nivel("magia") * 0.5
	if m.mods.has("barata"): k *= 0.75
	return k

## O cajado aguenta? >1 significa ambição demais para o núcleo.
static func ambicao(m: Dictionary, cajado: Dictionary) -> float:
	var aguenta := 12.0 + float(cajado.atributos.conducao) * 34.0
	return custo(m) / aguenta

static func nome_magia(m: Dictionary) -> String:
	var ef := PackedStringArray()
	for e: String in m.efeitos: ef.append(Dados.magia.efeitos[e].nome)
	var md := PackedStringArray()
	for x: String in m.mods: md.append(str(Dados.magia.modificadores[x].nome).to_lower())
	return "%s de %s%s" % [Dados.magia.formas[m.forma].nome, " e ".join(ef), " que " + " e ".join(md) if not md.is_empty() else ""]

static func atual() -> Dictionary:
	if Jogo.d.magias.is_empty():
		return {}
	return Jogo.d.magias[int(Jogo.d.magia_atual) % Jogo.d.magias.size()]
