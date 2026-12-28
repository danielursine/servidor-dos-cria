class_name TelaPausa
extends Painel

func _init() -> void:
	titulo = "Pausa"
	largura = 760

func atualizar() -> void:
	botao(esq, "Continuar", fechar)
	botao(esq, "Inventário e caderno", func() -> void: Jogo.ui.abrir(TelaInventario.new()); queue_free())
	botao(esq, "Opções", func() -> void: Jogo.ui.abrir(TelaOpcoes.new()))
	botao(esq, "Salvar", func() -> void:
		if Jogo.salvar(): limpar_dir(); texto(dir, "Salvo."))
	botao(esq, "Salvar e sair para o menu", func() -> void: Jogo.salvar(); queue_free(); Jogo.principal.voltar_menu())
	texto(dir, "%s, dia %d" % [Jogo.d.nome, int(Jogo.d.dia)], 26)
	texto(dir, Dados.mundos[Jogo.d.mundo].nome, 22, Color(Tema.TINTA, 0.7))
	texto(dir, "%s\n%s" % ["Já é noite." if Jogo.de_noite() else "O sol ainda ajuda.", _fama()], 22, Color(Tema.TINTA, 0.7))

func _fama() -> String:
	var r := float(Jogo.d.reputacao)
	return "Ninguém conhece seu nome." if r < 2 else "Uns e outros já ouviram falar de você." if r < 7 else "Guildas perguntam por você." if r < 14 else "Seu nome anda sozinho pelas estradas."
