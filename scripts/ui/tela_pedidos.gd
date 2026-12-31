class_name TelaPedidos
extends Painel
## Mural: encomendas escritas à mão por quem precisa.

func _init() -> void: titulo = "Pedidos para %s" % Fama.com_nome("a %s")

func atualizar() -> void:
	Pedidos.garantir()
	texto(dir, "%s. %s" % [Fama.ficha().nome, Fama.ficha().texto], 22, Color(Tema.TINTA, 0.75))
	for p: Dictionary in Jogo.d.pedidos:
		botao(esq, ("◆ " if p.aceito else "") + str(p.quem), func() -> void: pass, true, _ler.bind(p))

func _ler(p: Dictionary) -> void:
	limpar_dir()
	var m := Pedidos.modelo(p)
	cabeca(dir, "“%s”" % m.texto)
	texto(dir, "%s. Prazo: %d dias. Paga pelo menos %d de ouro%s." % [m.quem, int(p.dias), int(m.base), ", e algo mais" if m.has("premio") else ""], 22)
	if not p.aceito:
		botao(dir, "Aceitar", func() -> void: p.aceito = true; Som.tocar("ok"); refazer())
		return
	texto(dir, "O que você entrega?", 22, Color(Tema.TINTA, 0.7))
	for it: Dictionary in Jogo.d.itens:
		if it.get("origem", "") == "martelo_hefesto": continue
		botao(dir, it.nome, func() -> void:
			var r := Pedidos.entregar(p, it)
			if r == "": refazer()
			else:
				Som.tocar("nao")
				Jogo.avisar("“%s”" % r)
				_resp(r))

func _resp(r: String) -> void:
	texto(dir, "“%s”" % r, 24, Tema.BRASA.darkened(0.2))
	dir.move_child(dir.get_child(-1), 2)
