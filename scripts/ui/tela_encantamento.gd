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
	if ArmaViva.pode_por_duende(item): algum = true; botao(esq, "Garrafa com %s" % Duende.TODOS[Duende.na_bolsa()].nome, func() -> void: ArmaViva.por_duende(item); _msg = "Ele bateu no vidro duas vezes e se ajeitou no cabo."; _guardar())
	if ArmaViva.duende(item) >= 0: algum = true; botao(esq, "Tirar a garrafa do cabo", func() -> void: ArmaViva.tirar_duende(item); _msg = "A garrafa voltou para a bolsa."; _guardar())
	if not algum: texto(esq, "Nada aqui quer morar em metal.")
	ficha_item(item)
	if _msg != "":
		texto(dir, _msg, 25, Tema.BRASA.darkened(0.2))
		dir.move_child(dir.get_child(-1), 0)
	if ArmaViva.ocupados(item) >= int(item.slots): texto(dir, "Não há mais encaixe. Dá para forçar.", 22, Color("#8a2a1a"))

func _guardar() -> void:
	Som.tocar("garrafa"); Som.tocar("duende_ri", 1.1, 0.7); Jogo.equipamento_mudou.emit(); Jogo.salvar(); refazer()
