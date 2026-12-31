class_name TelaFama
extends Painel
## O nome entalhado na placa e a fama da forja: quanto já correu, o que muda no próximo nível e quem ajudou.

var _campo: LineEdit
var _escrito := ""

func _init() -> void:
	titulo = "Nome e fama"
	_escrito = Fama.nome()

func atualizar() -> void:
	texto(esq, "O que vai na placa", 24, Color(Tema.TINTA, 0.75))
	_campo = LineEdit.new()
	_campo.text = _escrito; _campo.max_length = Fama.LETRAS; _campo.custom_minimum_size.y = 56
	_campo.text_changed.connect(func(t: String) -> void: _escrito = t)
	_campo.text_submitted.connect(func(_t: String) -> void: _entalhar())
	esq.add_child(_campo)
	botao(esq, "Entalhar na placa", _entalhar, true, Callable(), "forjar")
	texto(esq, "Ideias", 22, Color(Tema.TINTA, 0.65))
	var g := GridContainer.new(); g.columns = 2; g.add_theme_constant_override("h_separation", 8); g.add_theme_constant_override("v_separation", 7); esq.add_child(g)
	for s: String in Dados.fama.sugestoes:
		var n := Fama.limpar(s % Jogo.d.nome if "%s" in s else s)
		var b := botao(g, n, func() -> void: _escrito = n; _campo.text = n; _entalhar())
		b.size_flags_horizontal = SIZE_EXPAND_FILL
	resumo(self, dir)

func _entalhar() -> void:
	if not Fama.batizar(_escrito):
		Som.tocar("nao"); Jogo.avisar("A placa precisa de pelo menos uma letra."); return
	_escrito = Fama.nome()
	Som.tocar("ok")
	refazer()

## A página da fama; o diário mostra a mesma.
static func resumo(p: Painel, onde: Container) -> void:
	var n := Fama.nivel(); var l: Array = Dados.fama.niveis
	p.cabeca(onde, Fama.nome())
	p.texto(onde, str(l[n].nome), 28, Tema.BRASA.darkened(0.2))
	p.texto(onde, str(l[n].texto), 22)
	var b := ProgressBar.new()
	b.min_value = 0.0; b.max_value = 1.0; b.step = 0.001; b.value = Fama.parte(); b.show_percentage = false; b.custom_minimum_size.y = 20
	var tr := StyleBoxFlat.new(); tr.bg_color = Color("#2a1b14"); tr.set_corner_radius_all(9); tr.set_border_width_all(2); tr.border_color = Color("#8c6424")
	var ch: StyleBoxFlat = tr.duplicate(); ch.bg_color = Color("#e0a030")
	b.add_theme_stylebox_override("background", tr); b.add_theme_stylebox_override("fill", ch)
	onde.add_child(b)
	if n + 1 < l.size(): p.texto(onde, "Próximo: %s. %s" % [str(l[n + 1].nome).to_lower(), l[n + 1].ganha], 21, Color(Tema.TINTA, 0.75))
	p.texto(onde, "Peças: %d   Vendas: %d   Pedidos: %d" % [Fama.quantos("pecas"), Fama.quantos("vendas"), Fama.quantos("pedidos")], 22)
	var o: Dictionary = Fama.atual().obra
	if not o.is_empty(): p.texto(onde, "Melhor peça: %s, %s." % [o.nome, str(Dados.qualidade(o.qualidade).nome).to_lower()], 22)
	p.texto(onde, "Peça boa, preço justo e pedido no prazo espalham o nome. Pedido esquecido e ajudante sem salário estragam.", 20, Color(Tema.TINTA, 0.65))
