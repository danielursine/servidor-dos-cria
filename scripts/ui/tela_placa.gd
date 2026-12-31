class_name TelaPlaca
extends Painel
## A placa da forja: dar nome e ver a fama da casa.

var _campo: LineEdit

func _init() -> void:
	titulo = "Placa da forja"
	largura = 980

func atualizar() -> void:
	texto(esq, "Nome entalhado na madeira", 22, Color(Tema.TINTA, 0.75))
	_campo = LineEdit.new()
	_campo.text = str(FamaForja.dados().nome)
	_campo.placeholder_text = FamaForja.nome()
	_campo.add_theme_color_override("font_placeholder_color", Color(Tema.NANQUIM, 0.55))
	_campo.max_length = FamaForja.LIMITE
	_campo.custom_minimum_size.y = 54
	_campo.text_submitted.connect(func(_t: String) -> void: _entalhar(_campo.text))
	esq.add_child(_campo)
	botao(esq, "Entalhar", func() -> void: _entalhar(_campo.text), true, Callable(), "martelo")
	texto(esq, "Ou escolha um pronto", 22, Color(Tema.TINTA, 0.75))
	for n: String in FamaForja.IDEIAS: botao(esq, n, _entalhar.bind(n))
	cabeca(dir, FamaForja.nome())
	texto(dir, FamaForja.titulo(), 26)
	var b := ProgressBar.new()
	b.max_value = 1.0; b.step = 0.0; b.value = FamaForja.caminho(); b.show_percentage = false
	b.custom_minimum_size.y = 18
	b.add_theme_stylebox_override("background", Tema.caixa(Color("#0c0c12"), Color("#8a642f"), 2, 0, 6))
	b.add_theme_stylebox_override("fill", Tema.caixa(Color("#d08a2e"), Color("#8a642f"), 2, 0, 6))
	dir.add_child(b)
	var n := FamaForja.nivel()
	texto(dir, "Próximo passo: %s." % str(FamaForja.NIVEIS[n + 1][1]).to_lower() if n + 1 < FamaForja.NIVEIS.size() else "Não há forja mais falada que esta.", 22, Color(Tema.TINTA, 0.75))
	texto(dir, "A fama da casa cresce com peça bem feita, pedido entregue e venda justa. Pedido esquecido derruba. É separada do seu nome de ferreiro.", 22)
	texto(dir, "Quanto mais fama, mais enfeite na placa e freguês de bolso maior.", 22, Color(Tema.TINTA, 0.75))

func _entalhar(t: String) -> void:
	if FamaForja.batizar(t):
		Som.tocar("ok")
		Jogo.avisar("A placa agora diz: %s" % FamaForja.nome(), Color("#ffd98a"))
	refazer()
