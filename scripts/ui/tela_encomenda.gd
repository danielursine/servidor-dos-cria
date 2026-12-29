class_name TelaEncomenda
extends Painel
## Balcão do ferreiro contratado: fila à esquerda; pedido novo em cinco escolhas.

var quem := ""
var passo := ""          ## "" fila, tipo, modelo, mat, cabo, jeito
var ped := {}

func _init() -> void: largura = 1100

func atualizar() -> void:
	titulo = Encomendas.apelido(quem)
	match passo:
		"": _fila()
		"tipo": _tipo()
		"modelo": _modelo()
		"mat": _mat()
		"cabo": _cabo()
		"jeito": _jeito()

func _para(p: String) -> void:
	passo = p
	get_viewport().gui_release_focus()
	_foco = 0 if p == "" else 1
	refazer()

func _fila() -> void:
	var f := Encomendas.fila(quem)
	botao(esq, "Encomendar uma peça", func() -> void: ped = {"modelo": {}, "cabo": "", "jeito": Encomendas.NORMAL}; _para("tipo"), f.size() < Encomendas.FILA_MAX, _quem, "forjar")
	for t: String in Encomendas.turma():
		if t != quem: botao(esq, "Falar com %s" % Encomendas.apelido(t), func() -> void: quem = t; _para(""))
	if not Encomendas.prontas(quem).is_empty(): botao(esq, "Pegar a peça pronta", func() -> void:
		var x: Dictionary = Encomendas.prontas(quem)[0]
		fechar()
		Jogo.ui.abrir_entrega(x))
	texto(esq, "Na fila (%d de %d)" % [f.size(), Encomendas.FILA_MAX], 22, Color(Tema.TINTA, 0.65))
	if f.is_empty(): texto(esq, "Nada. A bigorna está parada.", 21)
	var at := Encomendas.atual(quem)
	for e: Dictionary in f:
		var est := "batendo, %d%%" % int(float(e.feitas) / float(e.horas) * 100) if e == at and e.pago else "é a próxima" if e == at else "falta matéria" if Encomendas.falta(e) != "" else "esperando"
		botao(esq, "%s de %s: %s" % [Dados.tipos[e.tipo].nome, Dados.material(e.mat).curto, est], func() -> void: pass, true, _ler.bind(e))
	_quem()

func _quem() -> void:
	limpar_dir()
	cabeca(dir, "“%s”" % Encomendas.fala(quem))
	texto(dir, "%s %s" % [Encomendas.ficha(quem).oficio, Encomendas.animo(quem)], 22)
	texto(dir, "Trabalha das 6 às 19, com uma hora de almoço. Recebe %d de ouro por dia." % int(Encomendas.ficha(quem).salario), 20, Color(Tema.TINTA, 0.7))
	botao(dir, "Dar folga hoje", func() -> void:
		Encomendas.dar_folga(quem)
		Som.tocar("ok")
		refazer(), not Encomendas.de_folga(quem))

func _ler(e: Dictionary) -> void:
	limpar_dir()
	cabeca(dir, "%s de %s" % [Dados.tipos[e.tipo].nome, Dados.material(e.mat).nome])
	texto(dir, "Modelo: %s. %s." % [e.modelo.get("nome", "do jeito da casa"), Encomendas.JEITOS[int(e.jeito)]], 22)
	var f := Encomendas.falta(e)
	texto(dir, "Falta: %s." % f if f != "" else "Faltam umas %s de serviço." % _h(maxf(0.1, float(e.horas) - float(e.feitas)) / Encomendas.pique(quem)), 22)
	botao(dir, "Passar na frente", func() -> void: Encomendas.passar_na_frente(e); refazer())
	botao(dir, "Desistir desta" + (" (volta metade da matéria)" if e.pago else ""), func() -> void: Encomendas.cancelar(e); refazer())

func _h(h: float) -> String: return "%d horas" % ceili(h) if ceili(h) != 1 else "uma hora"

func _tipo() -> void:
	botao(esq, "Voltar à fila", _para.bind(""))
	for t: String in Encomendas.sabe(quem):
		botao(esq, str(Dados.tipos[t].nome) + ("  ◆" if Dados.tipos[t].grupo in Encomendas.ficha(quem).especial else ""), func() -> void:
			ped.tipo = t
			ped.modelo = {}
			_para("modelo" if Encomendas.modelos(t).size() > 1 else "mat"), true, func() -> void:
				limpar_dir()
				cabeca(dir, "O que vai ser?")
				texto(dir, "%s. %s" % [Dados.tipos[t].nome, "É a especialidade." if Dados.tipos[t].grupo in Encomendas.ficha(quem).especial else "Sabe fazer."])
				texto(dir, Encomendas.promessa(quem, t, Encomendas.NORMAL), 22)
				texto(dir, "Leva umas %s." % _h(Encomendas.horas(quem, t, Encomendas.NORMAL)), 22))

func _modelo() -> void:
	botao(esq, "Voltar", _para.bind("tipo"))
	for mo: Dictionary in Encomendas.modelos(ped.tipo):
		botao(esq, "Do jeito da casa" if mo.is_empty() else "Igual a: " + str(mo.nome), func() -> void: ped.modelo = mo; _para("mat"))
	cabeca(dir, "Que modelo?")
	texto(dir, "Uma peça sua serve de molde. O acerto da mão, esse não se copia.")

func _mat() -> void:
	botao(esq, "Voltar", _para.bind("tipo"))
	cabeca(dir, "De que matéria?")
	var l := Encomendas.servem(quem, ped.tipo)
	if l.is_empty(): texto(dir, "“Você não tem nada que sirva pra isso. Volta com matéria.”")
	else: texto(dir, "Sai do seu estoque quando o serviço começar.")
	for m: String in l:
		var n := Encomendas.quantos(ped.tipo, m)
		var ok := Encomendas.aguenta(quem, m)
		botao(esq, "%s: usa %d (tem %d)" % [Dados.material(m).nome, n, Jogo.qtd(m)], func() -> void: ped.mat = m; _para("cabo" if _contato() else "jeito"), ok, func() -> void:
			limpar_dir()
			cabeca(dir, Dados.material(m).nome)
			texto(dir, Materiais.sentir(Dados.material(m)))
			if Jogo.qtd(m) < n: texto(dir, "Não tem o bastante agora. O pedido espera você trazer.", 22, Tema.BRASA.darkened(0.2)), icone_material(m))
		if not ok: texto(esq, "Duro demais para essa mão.", 19, Color(Tema.TINTA, 0.6))

func _contato() -> bool: return Dados.tipos[ped.tipo].partes.any(func(p: Dictionary) -> bool: return p.classe == "contato")

func _cabo() -> void:
	botao(esq, "Voltar", _para.bind("mat"))
	cabeca(dir, "E onde a mão segura?")
	texto(dir, "Um punho de madeira ou couro cansa menos. Gasta uma unidade.")
	botao(esq, "Sem capricho no punho", func() -> void: ped.cabo = ""; _para("jeito"))
	for m: String in Jogo.d.materiais:
		if Dados.material(m).tipo in ["madeira", "couro", "fibra"]: botao(esq, "%s (tem %d)" % [Dados.material(m).nome, Jogo.qtd(m)], func() -> void: ped.cabo = m; _para("jeito"), true, Callable(), icone_material(m))

func _jeito() -> void:
	botao(esq, "Voltar", _para.bind("mat"))
	for i in 3:
		botao(esq, Encomendas.JEITOS[i], func() -> void:
			var r := Encomendas.pedir(quem, ped.tipo, ped.mat, ped.cabo, ped.modelo, i)
			if r != "": Som.tocar("nao"); limpar_dir(); cabeca(dir, "“%s”" % r); return
			Som.tocar("ok")
			_para(""), true, func() -> void:
				limpar_dir()
				cabeca(dir, "%s de %s" % [Dados.tipos[ped.tipo].nome, Dados.material(ped.mat).nome])
				texto(dir, ["Mais tempo, mão mais certa.", "Nem corrido nem mimado.", "Sai logo. Cansa, irrita e erra mais."][i])
				texto(dir, Encomendas.promessa(quem, ped.tipo, i), 22)
				texto(dir, "Leva umas %s de serviço." % _h(Encomendas.horas(quem, ped.tipo, i) / Encomendas.pique(quem)), 22)
				texto(dir, "Gasta %d de %s%s." % [Encomendas.quantos(ped.tipo, ped.mat), Dados.material(ped.mat).nome, "" if ped.cabo == "" else " e 1 de " + str(Dados.material(ped.cabo).nome)], 22))
