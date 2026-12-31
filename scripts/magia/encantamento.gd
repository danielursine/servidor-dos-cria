class_name Encantamento
## Camada separada da forja: runas, gemas e essências nos encaixes que a qualidade abriu.

static func pode_encaixar(mat_id: String) -> bool:
	return Dados.material(mat_id).get("encaixe", false) or ArmaViva.SIGILOS.has(mat_id)

## Tenta encaixar. Forçar além dos slots, ou em material que repele magia, pode amaldiçoar.
static func encaixar(it: Dictionary, mat_id: String) -> Dictionary:
	if not Jogo.tirar(mat_id):
		return {"texto": "Você não tem isso."}
	var m := Dados.material(mat_id)
	var alem: int = ArmaViva.ocupados(it) - int(it.slots) + 1
	var pr: Dictionary = it.partes[FabricaItem.id_principal(it.tipo)].props
	var risco := maxf(0.0, alem * 0.45) + maxf(0.0, 0.3 - float(pr.condutividade)) + float(it.instabilidade) * 0.3
	if it.maldito:
		risco += 0.2
	it.encantos.append(mat_id)
	Evolucao.praticar("magia", 6.0)
	if Jogo.rng.randf() < risco:
		if it.maldito or Jogo.rng.randf() < 0.35:
			it.encantos.pop_back()
			it.desgaste = float(it.desgaste) + float(it.atributos.durabilidade) * 0.5
			FabricaItem.recalcular(it)
			Caderno.anotar("erro", "encanto_estoura", "Forcei %s onde não cabia. Estourou na mão." % m.nome)
			return {"ruim": true, "texto": "A %s estourou. A peça não aguentou mais uma." % m.curto}
		it.maldito = true
		FabricaItem.recalcular(it)
		Caderno.anotar("erro", "maldicao", "Pedi mais do que a peça aguentava e ela ficou amaldiçoada: bate mais forte, e me morde.")
		return {"ruim": true, "texto": "Algo entrou junto. A peça agora respira."}
	FabricaItem.recalcular(it)
	Caderno.anotar("forja", "encanto_%s_%s" % [it.tipo, mat_id], "%s em %s = %s" % [m.nome, Dados.tipos[it.tipo].nome.to_lower(), it.nome])
	return {"texto": "A %s se acomodou no metal." % m.curto}
