class_name TelaLoja
extends Painel
## Balcão dos mercadores: comprar material, vender material, peça e frasco.

var nid := ""
var vender := false

func atualizar() -> void:
	titulo = "Balcão de " + str(Dados.npcs.moradores[nid].nome)
	botao(esq, "Quero comprar" if vender else "Quero vender", func() -> void: vender = not vender; _foco = 0; refazer())
	if not vender:
		for id: String in Dados.npcs.moradores[nid].loja:
			var p := maxi(1, int(ceil(Loja.preco_compra(id) * (1.0 - Gente.desconto(nid)))))
			botao(esq, "%s   %d" % [Dados.material(id).nome, p], func() -> void:
				if int(Jogo.d.ouro) < p: return
				Jogo.ganhar_ouro(-p)
				Jogo.dar(id, 1, true)
				Gente.lembrar(nid, "negocio")
				Som.tocar("moeda")
				refazer(), int(Jogo.d.ouro) >= p, ficha_material.bind(id))
		for k: String in Dados.npcs.moradores[nid].get("pocoes", []):
			var par := Alquimia.partir(k)
			var p := maxi(1, int(ceil(Loja.valor_exposto({"consumivel": k}) * 1.5 * (1.0 - Loja.labia()) * (1.0 - Gente.desconto(nid)))))
			botao(esq, "%s   %d" % [Alquimia.nome(par[0], par[1]), p], func() -> void:
				if int(Jogo.d.ouro) < p: return
				Jogo.ganhar_ouro(-p); Jogo.dar_consumivel(par[0], par[1]); Gente.lembrar(nid, "negocio"); Som.tocar("moeda")
				refazer(), int(Jogo.d.ouro) >= p, Callable(), Arte.de_frasco(k))
		if Dados.npcs.moradores[nid].get("lanterna", false) and not LuzDeMao.tem():
			botao(esq, "Lanterna de cinto   45", func() -> void:
				if int(Jogo.d.ouro) < 45: return
				Jogo.ganhar_ouro(-45); Jogo.d.marcas["lanterna"] = true; Gente.lembrar(nid, "negocio"); Som.tocar("moeda"); Jogo.avisar("Acende sozinha onde é escuro.", Color("#ffcf8a"))
				refazer(), int(Jogo.d.ouro) >= 45)
		for pid: String in Dados.npcs.moradores[nid].get("pecas", []):
			var it: Dictionary = _peca_pronta(pid)
			var p := maxi(1, int(ceil(FabricaItem.valor(it) * 1.8 * (1.0 - Gente.desconto(nid)))))
			botao(esq, "%s   %d" % [it.nome, p], func() -> void:
				if int(Jogo.d.ouro) < p: return
				Jogo.ganhar_ouro(-p); Criativo.pegar(it); Gente.lembrar(nid, "negocio"); Som.tocar("moeda")
				refazer(), int(Jogo.d.ouro) >= p, ficha_item.bind(it))
		return
	for it: Dictionary in Jogo.d.itens.duplicate():
		if Jogo.esta_equipado(it.uid) or it.get("origem", "") == "martelo_hefesto": continue
		var p := Loja.preco_venda_item(it)
		botao(esq, "%s   %d" % [it.nome, p], func() -> void:
			Jogo.ganhar_ouro(p); Jogo.remover_item(it.uid); Conquistas.contar("vendas"); Som.tocar("moeda"); refazer(), true, ficha_item.bind(it))
	for id: String in Jogo.d.materiais:
		var p := Loja.preco_venda_material(id)
		botao(esq, "%s ×%d   %d" % [Dados.material(id).nome, Jogo.qtd(id), p], func() -> void:
			if Jogo.tirar(id): Jogo.ganhar_ouro(p); Som.tocar("moeda")
			refazer(), true, ficha_material.bind(id))
	for k: String in Jogo.d.consumiveis:
		var par := Alquimia.partir(k)
		var p := int(Loja.valor_exposto({"consumivel": k}) * 0.6)
		botao(esq, "%s ×%d   %d" % [Alquimia.nome(par[0], par[1]), int(Jogo.d.consumiveis[k]), p], func() -> void:
			_tirar_frasco(k); Jogo.ganhar_ouro(p); Som.tocar("moeda"); refazer())

## Peça simples de prateleira, feita do projeto de mesmo nome com couro comum.
static func _peca_pronta(pid: String) -> Dictionary:
	return Criativo.monta(Dados.marcenaria.projetos[pid].tipo, {"casco": "couro_javali", "correias": "fibra"}, 2)

static func _tirar_frasco(k: String) -> void:
	Jogo.d.consumiveis[k] = int(Jogo.d.consumiveis[k]) - 1
	if int(Jogo.d.consumiveis[k]) <= 0: Jogo.d.consumiveis.erase(k)
