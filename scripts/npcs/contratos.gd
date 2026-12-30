class_name Contratos
## Gente que trabalha com o ferreiro. Cada contratado guarda dias, humor e dívida no save;
## a rotina/horário já vem dos dados, pronta para NPCs mais complexos.

static func vagas() -> int:
	return 1 + int(Jogo.efeito_forja("vagas"))

static func contratar(id: String) -> String:
	var c: Dictionary = Dados.npcs.contratados[id]
	if Jogo.d.contratados.has(id): return "Já trabalho pra você."
	if Encomendas.eh_ferreiro(id):
		if not Encomendas.liberado(id): return str(c.recusa)
		if Encomendas.turma().size() >= Encomendas.bigornas(): return "Só vejo uma bigorna de ajudante aqui, e já tem dono." if Encomendas.bigornas() == 1 else "As duas bigornas já têm dono."
	elif Jogo.d.contratados.keys().filter(func(x: String) -> bool: return not Encomendas.eh_ferreiro(x)).size() >= vagas(): return "Não tem cama sobrando na sua forja."
	var custo := int(int(c.custo) * (1.0 - Loja.labia()))
	if int(Jogo.d.ouro) < custo: return "Volta quando a bolsa pesar mais."
	Jogo.ganhar_ouro(-custo)
	Jogo.d.contratados[id] = {"dias": 0, "humor": 0.6, "devendo": 0, "cansaco": 0.0}
	Caderno.anotar("gente", id, "%s veio trabalhar na forja. %s" % [c.nome, c.limite])
	Som.tocar("moeda")
	Jogo.contratados_mudaram.emit()
	return ""

static func dispensar(id: String) -> void:
	Jogo.d.contratados.erase(id)
	# Peça pronta não some com ele; pedido na fila volta para a bolsa.
	for e: Dictionary in Encomendas.fila(id): Encomendas.cancelar(e)
	for x: Dictionary in Encomendas.prontas(id): Encomendas.receber(x)
	Jogo.contratados_mudaram.emit()

## Em que mundo a pessoa mora agora: ferreiro contratado vive ao lado da forja.
static func onde(nid: String) -> String:
	var def: Dictionary = Dados.npcs.moradores[nid]
	if Par.segue(nid): return str(Jogo.d.mundo)
	return "gaia" if def.has("contrato") and Jogo.d.contratados.has(def.contrato) and Encomendas.eh_ferreiro(def.contrato) else str(def.mundo)

static func trabalha(funcao: String) -> bool:
	for id: String in Jogo.d.contratados:
		if Dados.npcs.contratados[id].funcao == funcao:
			return true
	return false

static func no_horario(id: String) -> bool:
	var h: Array = Dados.npcs.contratados[id].horario
	return Jogo.d.hora >= float(h[0]) and Jogo.d.hora < float(h[1])

static func novo_dia() -> void:
	Encomendas.novo_dia()
	for id: String in Jogo.d.contratados.keys():
		var c: Dictionary = Dados.npcs.contratados[id]
		var e: Dictionary = Jogo.d.contratados[id]
		var salario := int(c.salario)
		if int(Jogo.d.ouro) >= salario:
			Jogo.ganhar_ouro(-salario)
			e.humor = minf(1.0, float(e.humor) + 0.08)
			e.devendo = 0
		else:
			e.devendo = int(e.devendo) + 1
			e.humor = float(e.humor) - 0.35
			Jogo.avisar("%s não recebeu hoje." % c.nome, Color("#e09060"))
			if float(e.humor) <= 0.0 or int(e.devendo) >= 2:
				dispensar(id)
				Jogo.d.reputacao = maxf(0.0, float(Jogo.d.reputacao) - 1.0)
				Jogo.avisar("%s foi embora." % c.nome, Color("#e06050"))
			continue
		e.dias = int(e.dias) + 1
		var jeito := 0.75 + float(e.humor) * 0.35 + minf(float(e.dias) * 0.02, 0.2)
		var trouxe := PackedStringArray()
		for t: Array in c.traz:
			if Jogo.rng.randf() < float(t[1]) * jeito:
				var n := Jogo.rng.randi_range(int(t[2]), int(t[3]))
				if t[0] == "escoria_nova":
					Materiais.criar_escoria(Materiais.misturar([[Dados.material("minerio_ferro"), 1.0]]), 200.0, "Ferro")
					trouxe.append("uma escória")
				else:
					Jogo.dar(t[0], n, true)
					trouxe.append("%d %s" % [n, Dados.material(t[0]).curto])
		# Bem tratado, traz coisa rara e cliente melhor.
		if float(e.humor) > 0.9 and Jogo.rng.randf() < 0.2:
			Jogo.dar("cristal", 1, true)
			Jogo.d.reputacao = float(Jogo.d.reputacao) + 0.5
			trouxe.append("1 Cristal")
		if c.funcao == "loja":
			Loja.atender_ausente(3 + int(Jogo.efeito_forja("clientes")) * 2)
		if not trouxe.is_empty():
			Jogo.avisar("%s trouxe %s" % [str(c.nome).split(",")[0], ", ".join(trouxe)])
