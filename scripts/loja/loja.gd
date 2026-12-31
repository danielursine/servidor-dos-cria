class_name Loja
## Vitrine do ferreiro, estilo Moonlighter: o jogador põe preço e o cliente reage.
## Aqui fica a decisão; quem anda e fala é cliente.gd.

static func lugares() -> int:
	return 3 + int(Jogo.efeito_forja("vitrine"))

## Desconto/ágio nas negociações com NPCs (Cetro de Hermes, acessórios, conquista).
static func labia() -> float:
	var s := Conquistas.bonus("preco")
	for e: String in Jogo.d.equipado:
		var it := Jogo.equipado(e)
		if FabricaItem.efeito(it, "caduceu") > 0: s += 0.18
		elif FabricaItem.efeito(it, "negociar") > 0: s += 0.10
	return s

static func preco_compra(mat_id: String) -> int:
	return maxi(1, int(ceil(float(Dados.material(mat_id).valor) * 1.6 * (1.0 - labia()))))

static func preco_venda_material(mat_id: String) -> int:
	return maxi(1, int(float(Dados.material(mat_id).valor) * 0.55 * (1.0 + labia())))

static func preco_venda_item(it: Dictionary) -> int:
	return maxi(1, int(FabricaItem.valor(it) * 0.55 * (1.0 + labia())))

## O que está exposto: {item: uid} ou {material: id, qtd} ou {consumivel: chave}
static func valor_exposto(e: Dictionary) -> int:
	if e.has("item"):
		return FabricaItem.valor(Jogo.item(e.item))
	if e.has("material"):
		return int(Dados.material(e.material).valor)
	var par := Alquimia.partir(e.consumivel)
	return int(float(Dados.alquimia.resultados[par[0]].valor) * (0.5 + 0.5 * float(par[1])))

static func nome_exposto(e: Dictionary) -> String:
	if e.has("item"): return Jogo.item(e.item).get("nome", "?")
	if e.has("material"): return Dados.material(e.material).nome
	var par := Alquimia.partir(e.consumivel)
	return Alquimia.nome(par[0], par[1])

static func sortear_cliente() -> Dictionary:
	var rep := int(Jogo.d.reputacao) + int(Jogo.efeito_forja("clientes")) * 3 + FamaForja.chama()
	var pool: Array = []
	var total := 0.0
	for c: Dictionary in Dados.pedidos.clientes:
		if rep >= int(c.rep_min):
			pool.append(c)
			total += float(c.peso)
	var r := Jogo.rng.randf() * total
	for c: Dictionary in pool:
		r -= float(c.peso)
		if r <= 0.0:
			return c
	return pool[0]

## Cliente avalia uma peça. Devolve {compra, reacao, texto}
static func avaliar(cl: Dictionary, e: Dictionary) -> Dictionary:
	var vale := maxf(valor_exposto(e), 1.0)
	var preco := float(e.preco)
	var razao := preco / vale
	var limite := float(cl.tolerancia) * (1.0 + labia()) * Jogo.rng.randf_range(0.9, 1.12)
	if e.has("item"):
		var it := Jogo.item(e.item)
		if not cl.aceita_defeito and not it.defeitos.is_empty():
			return _reacao(false, "defeito")
		if int(it.qualidade) < int(cl.qualidade):
			return _reacao(false, "caro")
	var escoria: bool = e.has("material") and Dados.material(e.material).tipo == "escoria"
	if cl.get("escoria", false) and escoria:
		limite *= 1.5
	elif escoria:
		return _reacao(false, "defeito")
	if preco > float(cl.bolsa) and razao <= limite:
		return _reacao(false, "pobre")
	if razao > limite * 1.6: return _reacao(false, "absurdo")
	if razao > limite: return _reacao(false, "caro")
	return _reacao(true, "barato" if razao < 0.7 else "justo")

static func _reacao(compra: bool, r: String) -> Dictionary:
	var l: Array = Dados.pedidos.reacoes[r]
	return {"compra": compra, "reacao": r, "texto": l[Jogo.rng.randi() % l.size()]}

static func vender_exposto(e: Dictionary) -> void:
	Jogo.ganhar_ouro(int(e.preco))
	if e.has("item"):
		FamaForja.vendeu(int(Jogo.item(e.item).get("qualidade", 1)), float(e.preco) <= valor_exposto_salvo(e) * 1.05)
		Jogo.remover_item(int(e.item))
	Jogo.d.vitrine.erase(e)
	Conquistas.contar("vendas")
	if float(e.preco) <= valor_exposto_salvo(e) * 1.05:
		Jogo.d.reputacao = float(Jogo.d.reputacao) + 0.2
	Jogo.vitrine_mudou.emit()

static func valor_exposto_salvo(e: Dictionary) -> float:
	return float(e.get("valor", e.preco))

## Vendedora contratada atende enquanto o jogador está fora: vendas simuladas.
static func atender_ausente(clientes: int) -> void:
	var ganho := 0
	for i in clientes:
		if Jogo.d.vitrine.is_empty():
			break
		var e: Dictionary = Jogo.d.vitrine[Jogo.rng.randi() % Jogo.d.vitrine.size()]
		if avaliar(sortear_cliente(), e).compra:
			ganho += int(e.preco)
			vender_exposto(e)
	if ganho > 0:
		Jogo.avisar("Lena vendeu por você: +%d de ouro" % ganho, Color("#ffd04a"))
