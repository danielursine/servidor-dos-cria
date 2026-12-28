class_name TelaEncantamento
extends Painel

var item := {}
var _msg := ""

func _init() -> void: titulo = "Mesa de encantamento"

func atualizar() -> void:
	if item.is_empty():
		texto(esq, "O que vai no círculo?", 22, Color(Tema.TINTA, 0.65))
		for it: Dictionary in Jogo.d.itens:
			if it.get("origem", "") != "martelo_hefesto": botao(esq, it.nome, func() -> void: item = it; _foco = 0; refazer(), true, ficha_item.bind(it))
		return
	botao(esq, "Outra peça", func() -> void: item = {}; _msg = ""; refazer())
	var algum := false
	for id: String in Jogo.d.materiais:
		if Encantamento.pode_encaixar(id):
			algum = true
			botao(esq, "%s ×%d" % [Dados.material(id).nome, Jogo.qtd(id)], func() -> void:
				var r := Encantamento.encaixar(item, id)
				_msg = r.texto
				Som.tocar("racha" if r.get("ruim", false) else "magia")
				Jogo.equipamento_mudou.emit()
				Jogo.salvar()
				refazer())
	if not algum: texto(esq, "Nada aqui quer morar em metal.")
	ficha_item(item)
	if _msg != "":
		texto(dir, _msg, 25, Tema.BRASA.darkened(0.2))
		dir.move_child(dir.get_child(-1), 0)
	if item.encantos.size() >= int(item.slots): texto(dir, "Não há mais encaixe. Dá para forçar.", 22, Color("#8a2a1a"))
