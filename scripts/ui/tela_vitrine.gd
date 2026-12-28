class_name TelaVitrine
extends Painel
## Expor peças e pôr o preço. O jogo não diz o preço certo: quem diz é a cara do cliente.

var _preco := {}

func _init() -> void: titulo = "Vitrine"

func atualizar() -> void:
	botao(esq, "Fechar a loja" if Jogo.d.loja_aberta else "Abrir a loja", func() -> void:
		Jogo.d.loja_aberta = not Jogo.d.loja_aberta
		Som.tocar("ok")
		refazer())
	texto(esq, "À mostra (%d de %d)" % [Jogo.d.vitrine.size(), Loja.lugares()], 22, Color(Tema.TINTA, 0.65))
	for e: Dictionary in Jogo.d.vitrine.duplicate():
		botao(esq, "%s   %d" % [Loja.nome_exposto(e), int(e.preco)], func() -> void:
			_recolher(e)
			refazer(), true, _etiqueta.bind(e))
	texto(esq, "Guardado", 22, Color(Tema.TINTA, 0.65))
	var cabe: bool = Jogo.d.vitrine.size() < Loja.lugares()
	for it: Dictionary in Jogo.d.itens:
		if Jogo.esta_equipado(it.uid) or it.get("origem", "") == "martelo_hefesto" or Jogo.d.vitrine.any(func(e: Dictionary) -> bool: return e.has("item") and int(e.item) == int(it.uid)): continue
		botao(esq, it.nome, _expor.bind({"item": it.uid}), cabe, ficha_item.bind(it))
	for k: String in Jogo.d.consumiveis:
		var par := Alquimia.partir(k)
		botao(esq, "%s ×%d" % [Alquimia.nome(par[0], par[1]), int(Jogo.d.consumiveis[k])], func() -> void:
			TelaLoja._tirar_frasco(k)
			_expor({"consumivel": k}), cabe)
	for id: String in Jogo.d.materiais:
		if Dados.material(id).tipo == "escoria": botao(esq, Dados.material(id).nome, func() -> void: Jogo.tirar(id); _expor({"material": id}), cabe, ficha_material.bind(id))

func _expor(e: Dictionary) -> void:
	e.valor = Loja.valor_exposto(e)
	e.preco = 10   # começa num chute redondo: descobrir quanto vale é parte do ofício
	Jogo.d.vitrine.append(e)
	Jogo.vitrine_mudou.emit()
	refazer()

func _recolher(e: Dictionary) -> void:
	Jogo.d.vitrine.erase(e)
	if e.has("consumivel"):
		var p := Alquimia.partir(e.consumivel)
		Jogo.dar_consumivel(p[0], p[1])
	elif e.has("material"): Jogo.dar(e.material, 1, true)
	Jogo.vitrine_mudou.emit()

func _etiqueta(e: Dictionary) -> void:
	limpar_dir()
	cabeca(dir, Loja.nome_exposto(e))
	var l := texto(dir, "", 34, Tema.BRASA.darkened(0.15))
	var mostra := func() -> void: l.text = "%d de ouro" % int(e.preco)
	mostra.call()
	var g := GridContainer.new()
	g.columns = 4
	dir.add_child(g)
	for q: int in [-50, -10, -5, -1, 1, 5, 10, 50]:
		botao(g, "%+d" % q, func() -> void:
			e.preco = maxi(1, int(e.preco) + q)
			mostra.call()).alignment = HORIZONTAL_ALIGNMENT_CENTER
	texto(dir, "Escolher a peça na lista recolhe da vitrine.", 19, Color(Tema.TINTA, 0.6))
