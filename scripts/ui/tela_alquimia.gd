class_name TelaAlquimia
extends Painel
## Caldeirão sem receita: joga, cheira, mexe.

var pote: Array = []
var _msg := ""

func _init() -> void: titulo = "Caldeirão"

func fechar() -> void:
	super()

func atualizar() -> void:
	for id: String in Jogo.d.materiais:
		if not Alquimia.serve(id): continue
		var sobra := Jogo.qtd(id) - pote.count(id)
		botao(esq, "%s ×%d" % [Dados.material(id).nome, sobra], func() -> void:
			if pote.size() < Alquimia.MAX and Jogo.qtd(id) > pote.count(id):
				pote.append(id)
				_msg = ""
				Som.tocar("chiado", 1.6, 0.3)
			refazer(), sobra > 0 and pote.size() < Alquimia.MAX)
	if esq.get_child_count() == 0: texto(esq, "Nada que se dissolva.")
	cabeca(dir, "No fogo")
	if pote.is_empty(): texto(dir, "Água fervendo." if _msg == "" else _msg, 24)
	else:
		for id: String in pote: texto(dir, "• " + str(Dados.material(id).curto), 22)
		var a := Alquimia.analisar(pote)
		var p := PackedStringArray()
		for k: String in a.eixos:
			if float(a.eixos[k]) > 0.35 and Dados.alquimia.palavras.has(k): p.append(Dados.alquimia.palavras[k])
		if not p.is_empty(): texto(dir, "O vapor: " + ", ".join(p) + ".", 22, Color(Tema.TINTA, 0.75))
		botao(dir, "Mexer e engarrafar", func() -> void:
			var r := Alquimia.misturar(pote)
			pote = []
			_msg = "%s. %d no frasco." % [Alquimia.nome(r.resultado, r.potencia), r.quantidade]
			Som.tocar("explode" if r.resultado == "explosivo" else "nao" if r.resultado == "lodo" else "cura", 1.3, 0.6)
			Jogo.salvar()
			refazer())
		botao(dir, "Esvaziar", func() -> void: pote = []; refazer())
