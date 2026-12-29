class_name TelaQueda
extends Painel
## Aparece quando a partida passada fechou sozinha. Também abre pelas Opções.

var _copiou := false

func _init() -> void:
	titulo = "O jogo fechou sozinho" if Vigia.caiu else "Relatório de falhas"
	largura = 980

func atualizar() -> void:
	botao(esq, "Copiado" if _copiou else "Copiar relatório", _copiar, true, Callable(), "diario")
	botao(esq, "Forja em modo leve: %s" % ("sim" if Jogo.opcoes.forja_leve else "não"), func() -> void:
		Jogo.opcoes.forja_leve = not Jogo.opcoes.forja_leve
		Jogo.gravar_opcoes()
		refazer(), true, Callable(), "forjar")
	botao(esq, "Continuar", fechar, true, Callable(), "ataque")
	if Vigia.caiu:
		cabeca(dir, "Onde parou")
		texto(dir, Vigia.onde if Vigia.onde != "" else "Logo ao abrir.")
	cabeca(dir, "O que mandar")
	texto(dir, "Está copiado. Cole tudo no chat e diga o que você tocou por último." if _copiou else "1. Toque em Copiar relatório.\n2. Cole tudo no chat.\n3. Diga o que você tocou por último.")
	texto(dir, "Vai só o modelo do aparelho, os últimos passos e o registro da queda. Nada é enviado sozinho.", 19, Color(Tema.TINTA, 0.7))

func _copiar() -> void:
	DisplayServer.clipboard_set(Vigia.relatorio())
	_copiou = true
	refazer()

func fechar() -> void:
	Vigia.esquecer()
	super()
