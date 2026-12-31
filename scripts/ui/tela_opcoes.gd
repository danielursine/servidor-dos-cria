class_name TelaOpcoes
extends Painel
## Configurações em cinco páginas. LB e RB trocam de página; tudo vale na hora e fica gravado.

const ABAS := ["Controles", "Toque", "Imagem", "Tela", "Som e jogo"]
const ICONES := ["trocar", "usar", "opcoes", "poder", "forjar"]
const EXPLICA := [
	"Celular quente ou travando: menos nitidez, sem sombra, pouca grama.",
	"O equilíbrio: sombra leve e metade da grama.",
	"Tudo ligado, na nitidez cheia da tela.",
	"O jogo mede cada quadro. Se ficar lento duas medidas seguidas, desce um degrau; só tenta subir depois de muito tempo folgado.",
	"Você escolheu cada ajuste."]
var aba := 0
var disp := "controle"          ## qual aparelho se está remapeando
var _abas: HBoxContainer
var _recado := ""

func _init() -> void:
	titulo = "Configurações"
	largura = 1120

func _ready() -> void:
	disp = "teclado" if Acoes.dispositivo == "teclado" else "controle"
	super()
	_abas = HBoxContainer.new()
	var v: Control = topo.get_parent()
	v.add_child(_abas)
	v.move_child(_abas, 2)
	for i in ABAS.size():
		var b := Button.new()
		b.text = ABAS[i]
		b.focus_mode = FOCUS_NONE
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		b.custom_minimum_size.y = 50
		b.icon = Arte.tex("i_" + ICONES[i])
		b.add_theme_font_size_override("font_size", 25)
		b.pressed.connect(_mudar.bind(i))
		_abas.add_child(b)
	_acender()

func _acender() -> void:
	for i in _abas.get_child_count(): Painel.acender(_abas.get_child(i), i == aba)

func _mudar(i: int) -> void:
	aba = i
	_foco = 0
	_recado = ""
	Som.tocar("menu")
	_acender()
	rolagem.scroll_vertical = 0
	refazer()

func _unhandled_input(e: InputEvent) -> void:
	if is_visible_in_tree() and get_parent().get_child(-1) == self and Acoes.pagina(e) != 0:
		_mudar(posmod(aba + Acoes.pagina(e), ABAS.size()))
		get_viewport().set_input_as_handled()
	else: super(e)

func atualizar() -> void:
	match aba:
		0: _controles()
		1: _toque()
		2: _imagem()
		3: _tela()
		4: _som()

# ---------------------------------------------------------------- páginas
func _controles() -> void:
	botao(esq, "Mudando os botões do %s" % ("controle" if disp == "controle" else "teclado e mouse"), func() -> void:
		disp = "teclado" if disp == "controle" else "controle"
		_recado = ""
		refazer(), true, Callable(), "opcoes")
	for a: String in Acoes.MAPA:
		if a.begins_with("camera_") or (a.begins_with("mover_") and disp == "controle"): continue
		var b := botao(esq, Acoes.nome_em(a, "toque"), _capturar.bind(a))
		var l := Tema.rotulo(" ou ".join(Acoes.nomes_de(a, disp)) if not Acoes.nomes_de(a, disp).is_empty() else "sem botão", 26, Color("#ffd98a"), Tema.negrito())
		l.set_anchors_and_offsets_preset(PRESET_RIGHT_WIDE)
		l.grow_horizontal = GROW_DIRECTION_BEGIN
		l.offset_right = -18
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		b.add_child(l)
	cabeca(dir, "Câmera e vibração")
	_barra("Sensibilidade da câmera", "sensibilidade", 0.3, 2.5, 0.05, _vezes)
	_liga("Inverter para cima e para baixo", "inverter_y")
	_liga("Inverter para os lados", "inverter_x")
	_barra("Vibração", "vibracao", 0.0, 1.0, 0.1, _porcento, func() -> void: Acoes.vibrar(0.8, 0.12))
	texto(dir, _recado if _recado != "" else "Toque numa ação e aperte o botão novo. Se ele já for de outra, as duas trocam.", 21, Color(Tema.TINTA, 0.8))
	_padrao(Ajustes.DE_CONTROLES, func() -> void: Acoes.aplicar_mapa(Jogo.opcoes.mapa))

func _capturar(a: String) -> void:
	var c := CapturaBotao.new()
	c.acao = a
	c.disp = disp
	c.veio.connect(func(tipo: String, valor: Variant) -> void:
		var outro := Acoes.mapear(a, tipo, valor)
		var eu := Acoes.nome_em(a, "toque")
		if outro.begins_with("!"): _recado = "%s ficaria sem botão. Troque essa primeiro." % Acoes.nome_em(outro.substr(1), "toque")
		else:
			_recado = "%s: %s." % [eu, " ou ".join(Acoes.nomes_de(a, disp))]
			if outro != "": _recado += " %s ficou com %s." % [Acoes.nome_em(outro, "toque"), " ou ".join(Acoes.nomes_de(outro, disp))]
		Jogo.opcoes.mapa = Acoes.trocas
		Jogo.gravar_opcoes()
		Som.tocar("nao" if outro.begins_with("!") else "ok")
		refazer())
	get_parent().add_child(c)

func _toque() -> void:
	_barra("Tamanho dos botões", "tamanho_toque", 0.7, 1.4, 0.05, _porcento, Callable(), esq)
	_barra("Opacidade", "opacidade_toque", 0.2, 1.0, 0.05, _porcento, Callable(), esq)
	botao(esq, "Mudar os botões de lugar", func() -> void:
		var e := EditorToque.new()
		e.saiu.connect(func() -> void: refazer.call_deferred())
		get_parent().add_child(e), true, Callable(), "usar")
	_padrao(Ajustes.DE_TOQUE, Callable(), esq)
	cabeca(dir, "Dedos na tela")
	texto(dir, "Analógico: arraste para andar; puxe além da borda para correr.\nSegurar Ataque carrega o golpe forte.\nSegurar Itens ou a arma abre a roda.\nArrastar no espaço livre gira a câmera.", 21)
	texto(dir, "%s" % ("Nenhum botão fora do lugar de fábrica." if Jogo.opcoes.toque_pos.is_empty() else "%d botões no lugar que você escolheu." % Jogo.opcoes.toque_pos.size()), 20, Color(Tema.TINTA, 0.7))

func _imagem() -> void:
	var q := int(Jogo.opcoes.qualidade)
	_escolha("Qualidade", "qualidade", Ajustes.NOMES if q == Ajustes.PERSONALIZADO else Ajustes.NOMES.slice(0, 4), esq)
	botao(esq, "Quadros por segundo: %d" % int(Jogo.opcoes.fps), func() -> void:
		Jogo.opcoes.fps = 30 if int(Jogo.opcoes.fps) == 60 else 60
		Jogo.gravar_opcoes()
		refazer())
	_liga("Mostrar FPS", "ver_fps", esq)
	texto(esq, EXPLICA[q], 21, Color(Tema.TINTA, 0.8))
	if q == Ajustes.AUTOMATICO: texto(esq, "Degrau agora: %d de %d." % [Ajustes.DEGRAUS.size() - int(Jogo.opcoes.degrau), Ajustes.DEGRAUS.size()], 21)
	_padrao(Ajustes.DE_GRAFICO, Callable(), esq)
	cabeca(dir, "Ajuste fino")
	_barra("Nitidez do mundo", "escala_3d", 0.5, 1.0, 0.05, _porcento)
	for l: Array in [["Sombras", "sombras", ["desligadas", "leves", "bonitas"]], ["Grama", "grama", ["pouca", "média", "cheia"]], ["Distância de visão", "visao", ["curta", "média", "longa"]],
		["Faíscas e estouros", "particulas", ["poucos", "médios", "todos"]], ["Fumaça e poeira", "fumaca", ["nenhuma", "leve", "cheia"]],
		["Textura", "texturas", ["lisa", "média", "detalhada"]], ["Luzes, relevo e ar", "efeitos", ["poucas", "médias", "todas"]]]: _escolha(l[0], l[1], l[2])

func _tela() -> void:
	cabeca(esq, "Lado do celular")
	var lado := int(Jogo.opcoes.orientacao)
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 8)
	esq.add_child(fila)
	for i in Ajustes.ORIENTACOES.size():
		var b := botao(fila, ["Normal", "Invertida", "Automática"][i], func() -> void:
			Jogo.opcoes.orientacao = i
			Jogo.gravar_opcoes()
			refazer())
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		b.alignment = HORIZONTAL_ALIGNMENT_CENTER
		Painel.acender(b, lado == i)
	texto(esq, ["Paisagem normal: fica sempre deste lado.", "Paisagem invertida: dê meia-volta no celular. Fica sempre desse outro lado.", "Automática: segue o lado em que você segura o celular."][lado], 20, Color(Tema.TINTA, 0.8))
	_liga("Efeitos de tela", "efeitos_tela", esq)
	for l: Array in [["Tremida", "tremida"], ["Micro pausa na pancada", "hitstop"], ["Clarão de dano", "flash"], ["Aberração na pancada", "aberracao"]]: _barra(l[0], l[1], 0.0, 1.0, 0.1, _porcento, _provar.bind(l[1]), esq)
	_escolha("TV antiga (CRT)", "crt", Crt.NOMES)
	if int(Jogo.opcoes.crt) > 0: _liga("Curvar a tela de leve", "crt_curva")
	_barra("Vinheta", "vinheta", 0.0, 1.0, 0.1, _porcento)
	_barra("Brilho em volta das luzes", "brilho", 0.0, 1.5, 0.1, _porcento)
	_barra("Névoa e cor do bioma", "nevoa", 0.0, 1.0, 0.1, _porcento)
	_barra("Visão do cogumelo", "sonho", 0.0, 1.0, 0.1, _porcento)
	texto(dir, "Nada disto mexe no HUD nem entorta o meio da tela. Enjoou? Baixe a tremida e a visão do cogumelo.", 20, Color(Tema.TINTA, 0.8))
	_padrao(Ajustes.DE_TELA, Callable(), esq)

func _som() -> void:
	botao(esq, "Som: %s" % ("mudo" if Jogo.opcoes.mudo else "ligado"), func() -> void: Som.calar(not Jogo.opcoes.mudo); refazer(), true, Callable(), "opcoes")
	_barra("Volume geral", "volume", 0.0, 1.0, 0.05, _porcento, func() -> void: Som.tocar("bloqueio", 1.0, 0.6), esq)
	_barra("Música", "vol_musica", 0.0, 1.0, 0.05, _porcento, Callable(), esq)
	_barra("Ambiente", "vol_ambiente", 0.0, 1.0, 0.05, _porcento, Callable(), esq)
	_barra("Efeitos", "vol_efeitos", 0.0, 1.0, 0.05, _porcento, func() -> void: Som.tocar("corte_leve"), esq)
	_padrao(Ajustes.DE_SOM, Callable(), esq)
	_liga("Dicas durante a forja", "dicas", esq)
	_liga("Forja em modo leve", "forja_leve", esq)
	_liga("Modo criativo em jogo novo", "criativo", esq)
	texto(esq, "Ligue antes de criar o jogo. Ele abre o catálogo de tudo e fica num save CRIATIVO, separado.", 20, Color(Tema.TINTA, 0.75))
	cabeca(dir, "Se algo falhar")
	botao(dir, "Relatório de falhas", func() -> void: get_parent().add_child(TelaQueda.new()), true, Callable(), "diario")
	botao(dir, "Créditos e licenças", func() -> void:
		var c: Dictionary = Dados.ler("creditos")
		limpar_dir()
		cabeca(dir, "Créditos e licenças")
		for l: String in c.creditos: texto(dir, l, 20), true, Callable(), "diario")

# ---------------------------------------------------------------- peças
static func _porcento(v: float) -> String: return "desligado" if v < 0.005 else "%d%%" % roundi(v * 100.0)
static func _vezes(v: float) -> String: return "%.2f×" % v

## Mostra na hora o que a barra faz, quando há mundo atrás.
func _provar(chave: String) -> void:
	if not is_instance_valid(Jogo.ui) or not is_instance_valid(Jogo.jogador): return
	if chave == "flash": Jogo.ui.hud.piscar()
	elif chave == "tremida": Acoes.vibrar(0.3, 0.05)

func _barra(t: String, chave: String, a: float, b: float, passo: float, dizer: Callable, depois := Callable(), pai: Container = null) -> void:
	var p: Container = pai if pai else dir
	var fino := chave in Ajustes.FINOS
	var h := HBoxContainer.new()
	p.add_child(h)
	var nome := Tema.rotulo(t, 22)
	nome.size_flags_horizontal = SIZE_EXPAND_FILL
	nome.clip_text = true
	h.add_child(nome)
	var valor := Tema.rotulo("", 26, Color("#ffd98a"), Tema.negrito())
	h.add_child(valor)
	var s := HSlider.new()
	s.min_value = a; s.max_value = b; s.step = passo
	s.value = float(Jogo.grafico[chave] if fino else Jogo.opcoes[chave])
	s.custom_minimum_size.y = 40
	valor.text = dizer.call(s.value)
	s.value_changed.connect(func(v: float) -> void:
		if fino: Ajustes.fino(Jogo.opcoes, chave, v)
		else: Jogo.opcoes[chave] = v
		valor.text = dizer.call(v)
		Jogo.gravar_opcoes()
		if depois.is_valid(): depois.call())
	p.add_child(s)

func _liga(t: String, chave: String, pai: Container = null) -> void:
	botao(pai if pai else dir, "%s: %s" % [t, "sim" if Jogo.opcoes[chave] else "não"], func() -> void:
		Jogo.opcoes[chave] = not Jogo.opcoes[chave]
		Jogo.gravar_opcoes()
		refazer())

func _escolha(t: String, chave: String, nomes: Array, pai: Container = null) -> void:
	var fino := chave in Ajustes.FINOS
	var v := int(Jogo.grafico[chave] if fino else Jogo.opcoes[chave])
	botao(pai if pai else dir, "%s: %s" % [t, nomes[v]], func() -> void:
		var n := (v + 1) % nomes.size()
		if fino: Ajustes.fino(Jogo.opcoes, chave, n)
		else: Jogo.opcoes[chave] = n
		if chave == "qualidade": Jogo.opcoes.degrau = 0
		Jogo.gravar_opcoes()
		refazer())

func _padrao(chaves: Array, depois := Callable(), pai: Container = null) -> void:
	botao(pai if pai else dir, "Restaurar padrão desta página", func() -> void:
		Ajustes.restaurar(Jogo.opcoes, chaves)
		if depois.is_valid(): depois.call()
		Jogo.gravar_opcoes()
		_recado = "Tudo como veio de fábrica."
		refazer(), true, Callable(), "sair")
