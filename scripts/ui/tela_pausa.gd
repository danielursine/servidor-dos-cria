class_name TelaPausa
extends Painel

func _init() -> void:
	titulo = "Pausa"
	largura = 760

func atualizar() -> void:
	botao(esq, "Continuar", fechar, true, Callable(), "ataque")
	if Criativo.ligado(): botao(esq, "Catálogo criativo", func() -> void: Jogo.ui.abrir(TelaCriativo.new()); queue_free(), true, Callable(), "poder")
	botao(esq, "Inventário e Diário", func() -> void: Jogo.ui.abrir(TelaInventario.new()); queue_free(), true, Callable(), "itens")
	botao(esq, "Nome e fama da forja", func() -> void: Jogo.ui.abrir(TelaFama.new()); queue_free(), true, Callable(), "forjar")
	botao(esq, "Opções", func() -> void: Jogo.ui.abrir(TelaOpcoes.new()), true, Callable(), "opcoes")
	botao(esq, "Ligar o som" if Jogo.opcoes.mudo else "Mudo", func() -> void: Som.calar(not Jogo.opcoes.mudo); refazer(), true, Callable(), "opcoes")
	botao(esq, "Salvar", func() -> void:
		if Jogo.salvar(): limpar_dir(); texto(dir, "Salvo."), true, Callable(), "salvar")
	botao(esq, "Salvar e sair para o menu", func() -> void: Jogo.salvar(); queue_free(); Jogo.principal.voltar_menu(), true, Callable(), "sair")
	cabeca(dir, Fama.nome())
	texto(dir, "Forja: %s." % str(Fama.ficha().nome).to_lower(), 22, Color(Tema.TINTA, 0.75))
	texto(dir, "%s, dia %d" % [Jogo.d.nome, int(Jogo.d.dia)], 26)
	texto(dir, "%s, %s" % [Jogo.estacao()[1], str(Jogo.clima()[1]).to_lower()], 22, Color(Tema.TINTA, 0.75))
	texto(dir, Dados.mundos[Jogo.d.mundo].nome, 22, Color(Tema.TINTA, 0.7))
	texto(dir, "%s\n%s" % ["Já é noite." if Jogo.de_noite() else "O sol ainda ajuda.", _fama()], 22, Color(Tema.TINTA, 0.7))

func _fama() -> String:
	var r := float(Jogo.d.reputacao)
	return "Ninguém conhece seu nome." if r < 2 else "Uns e outros já ouviram falar de você." if r < 7 else "Guildas perguntam por você." if r < 14 else "Seu nome anda sozinho pelas estradas."
