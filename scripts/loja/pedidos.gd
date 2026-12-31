class_name Pedidos
## Encomendas: descrevem uma necessidade, nunca uma receita.

const MAX_MURAL := 4

static func garantir() -> void:
	if Jogo.d.pedidos.is_empty():
		for i in 3: _novo()

static func novo_dia() -> void:
	for p: Dictionary in Jogo.d.pedidos.duplicate():
		if p.aceito:
			p.dias = int(p.dias) - 1
			if int(p.dias) < 0:
				Jogo.d.pedidos.erase(p)
				Jogo.d.reputacao = maxf(0.0, float(Jogo.d.reputacao) - 1.0)
				FamaForja.falhou()
				Jogo.avisar("%s cansou de esperar." % p.quem, Color("#e09060"))
		elif Jogo.rng.randf() < 0.25:
			Jogo.d.pedidos.erase(p)
	for i in 2: _novo()

static func _novo() -> void:
	if Jogo.d.pedidos.size() >= MAX_MURAL + int(Jogo.efeito_forja("clientes")):
		return
	var pool: Array = Dados.pedidos.pedidos.filter(func(m: Dictionary) -> bool:
		return float(Jogo.d.reputacao) >= float(m.rep_min) and not Jogo.d.pedidos.any(func(p: Dictionary) -> bool: return p.id == m.id))
	if pool.is_empty():
		return
	var m: Dictionary = pool[Jogo.rng.randi() % pool.size()]
	Jogo.d.pedidos.append({"id": m.id, "quem": m.quem, "dias": int(m.dias), "aceito": false})

static func modelo(p: Dictionary) -> Dictionary:
	for m: Dictionary in Dados.pedidos.pedidos:
		if m.id == p.id: return m
	return {}

## Devolve "" se serve, ou o motivo da recusa na fala do cliente.
static func motivo_recusa(p: Dictionary, it: Dictionary) -> String:
	var m := modelo(p)
	var t: Dictionary = Dados.tipos[it.tipo]
	if m.has("tipos") and not m.tipos.has(it.tipo) or m.has("grupos") and not m.grupos.has(t.grupo):
		return "Não é disso que eu preciso."
	if FabricaItem.quebrado(it): return "Isso está quebrado."
	if int(it.qualidade) < int(m.qualidade): return "Esperava uma mão melhor nisso."
	if m.has("natureza"):
		var tem := false
		for e: Dictionary in it.efeitos: tem = tem or e.nat == m.natureza
		if not tem: return "Falta alguma coisa. Não é isso que eu senti quando pedi."
	if m.has("sem_material"):
		for pt: String in it.partes:
			if it.partes[pt].props.materiais.has(m.sem_material): return "Eu disse que isso não."
	if m.has("absurda") and it.efeitos.size() + it.defeitos.size() < int(m.absurda): return "Já vi mais estranho que isso."
	return ""

static func pagamento(p: Dictionary, it: Dictionary) -> int:
	var m := modelo(p)
	return int(maxf(float(m.base), FabricaItem.valor(it) * float(m.paga)) * (1.0 + Loja.labia()))

static func entregar(p: Dictionary, it: Dictionary) -> String:
	var r := motivo_recusa(p, it)
	if r != "":
		return r
	var m := modelo(p)
	var ouro := pagamento(p, it)
	Jogo.ganhar_ouro(ouro)
	Jogo.d.reputacao = float(Jogo.d.reputacao) + float(m.rep)
	FamaForja.entregou(int(it.qualidade))
	Jogo.remover_item(int(it.uid))
	Jogo.d.pedidos.erase(p)
	if m.has("premio"): Jogo.dar(m.premio[0], int(m.premio[1]))
	Conquistas.contar("pedidos")
	Caderno.anotar("gente", "pedido_" + str(m.id), "%s levou \"%s\" e pagou %d." % [m.quem, it.nome, ouro])
	Som.tocar("moeda")
	return ""
