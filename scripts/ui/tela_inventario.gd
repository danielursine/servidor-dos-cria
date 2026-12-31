class_name TelaInventario
extends Painel
## A bolsa: grade de casas com o sprite de cada peça, o aprendiz vestindo o que está escolhido e a ficha embaixo.
## Diário e Grimório usam a mesma moldura, com lista e página.

const ABAS := ["Armas", "Armaduras", "Materiais", "Frascos", "Diário", "Grimório"]
const ICONES := ["espada", "armadura", "material", "pocao", "diario", "grimorio"]
const ORDENS := ["Raridade", "Força", "Nome"]
var nomes: Array = ABAS              ## o modo criativo troca as páginas
var figuras: Array = ICONES
var aba := 0
var _cat := ""
var _mag := {"forma": "", "efeitos": [], "mods": []}
var _abas: HBoxContainer
var _grade: GridContainer
var _conta: Label
var _ordem_b: Button
var _ordem := 0
var _palco: PalcoAprendiz
var _pagina: PanelContainer        ## moldura da direita para texto (Diário, Grimório, detalhes)
var _cartao: PanelContainer
var _cx: HBoxContainer
var _sel := {}                     ## ficha escolhida agora
var _detalhe := false

func _init() -> void: titulo = "Inventário"

var _folha_toda: Control
## O celular virou de lado: o furo da câmera mudou de beirada.
func recuar() -> void:
	var b := Arte.seguro(self)
	_folha_toda.offset_left = 24 + b.x; _folha_toda.offset_right = -24 - b.z

func _ready() -> void:
	theme = Tema.pegar()
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	process_mode = PROCESS_MODE_ALWAYS
	var fundo := ColorRect.new()
	fundo.color = Color(0.045, 0.045, 0.075, 0.93)
	fundo.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(fundo)
	var v := VBoxContainer.new()
	_folha_toda = v
	v.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	v.offset_top = 12; v.offset_bottom = -12
	recuar()
	v.add_theme_constant_override("separation", 8)
	add_child(v)
	topo = HBoxContainer.new()
	topo.add_theme_constant_override("separation", 10)
	v.add_child(topo)
	_tit = Tema.rotulo(titulo, 38, Color("#ffe2a0"), Tema.titulo())
	topo.add_child(_tit)
	_abas = HBoxContainer.new()
	_abas.size_flags_horizontal = SIZE_EXPAND_FILL
	_abas.alignment = BoxContainer.ALIGNMENT_CENTER
	_abas.add_theme_constant_override("separation", 5)
	topo.add_child(_abas)
	for i in nomes.size():
		var bt := Button.new()
		bt.text = nomes[i]
		bt.icon = Arte.tex("i_" + figuras[i])
		bt.focus_mode = FOCUS_NONE
		bt.add_theme_constant_override("icon_max_width", 28)
		bt.add_theme_constant_override("h_separation", 5)
		bt.add_theme_font_size_override("font_size", 23)
		bt.custom_minimum_size.y = 50
		bt.pressed.connect(func() -> void: Som.tocar("menu"); _mudar(i))
		_abas.add_child(bt)
	_moeda = TextureRect.new()
	_moeda.texture = Arte.tex("i_moeda")
	_moeda.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_moeda.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_moeda.custom_minimum_size = Vector2(32, 32)
	topo.add_child(_moeda)
	_ouro = Tema.rotulo("", 28, Color("#ffd98a"), Tema.negrito())
	topo.add_child(_ouro)
	var x := Button.new()
	x.text = "Voltar"
	x.icon = Arte.tex("i_sair")
	x.focus_mode = FOCUS_NONE
	x.pressed.connect(fechar)
	topo.add_child(x)
	var h := HBoxContainer.new()
	h.size_flags_vertical = SIZE_EXPAND_FILL
	h.add_theme_constant_override("separation", 10)
	v.add_child(h)
	# Esquerda: cabeçalho, grade que rola e legenda.
	var pe := PanelContainer.new()
	pe.add_theme_stylebox_override("panel", Arte.caixa("painel", 40, 30))
	pe.size_flags_horizontal = SIZE_EXPAND_FILL
	pe.size_flags_stretch_ratio = 1.12
	h.add_child(pe)
	var ve := VBoxContainer.new()
	ve.add_theme_constant_override("separation", 6)
	pe.add_child(ve)
	var cab := HBoxContainer.new()
	ve.add_child(cab)
	_conta = Tema.rotulo("", 25, Color(Arte.CREME, 0.9), Tema.negrito())
	_conta.size_flags_horizontal = SIZE_EXPAND_FILL
	cab.add_child(_conta)
	_ordem_b = Button.new()
	_ordem_b.focus_mode = FOCUS_NONE
	_ordem_b.custom_minimum_size.x = 212
	_ordem_b.icon = Arte.tex("i_trocar")
	_ordem_b.add_theme_constant_override("icon_max_width", 24)
	_ordem_b.add_theme_font_size_override("font_size", 21)
	_ordem_b.pressed.connect(func() -> void: _ordem = (_ordem + 1) % ORDENS.size(); Som.tocar("menu"); refazer())
	cab.add_child(_ordem_b)
	rolagem = ScrollContainer.new()
	rolagem.size_flags_vertical = SIZE_EXPAND_FILL
	rolagem.follow_focus = true
	rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	ve.add_child(rolagem)
	esq = VBoxContainer.new()
	esq.size_flags_horizontal = SIZE_EXPAND_FILL
	esq.add_theme_constant_override("separation", 7)
	rolagem.add_child(esq)
	# Direita: o aprendiz na pedra, ou uma página para ler.
	var pd := Control.new()
	pd.size_flags_horizontal = SIZE_EXPAND_FILL
	pd.clip_contents = true
	h.add_child(pd)
	pd.draw.connect(func() -> void:       # sombra azul e brasa por trás do corpo
		Arte.em(pd, "brilho", pd.size * Vector2(0.5, 0.5), pd.size.y * 1.7, Color(0.34, 0.36, 0.60, 0.50))
		Arte.em(pd, "brilho", pd.size * Vector2(0.86, 0.66), pd.size.y * 0.9, Color(1.0, 0.45, 0.14, 0.42)))
	_palco = PalcoAprendiz.new()
	pd.add_child(_palco)
	_palco.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_pagina = PanelContainer.new()
	_pagina.add_theme_stylebox_override("panel", Arte.caixa("painel", 40, 34))
	pd.add_child(_pagina)
	_pagina.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var rd := ScrollContainer.new()
	rd.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rd.follow_focus = true
	_pagina.add_child(rd)
	dir = VBoxContainer.new()
	dir.size_flags_horizontal = SIZE_EXPAND_FILL
	dir.add_theme_constant_override("separation", 9)
	rd.add_child(dir)
	_cartao = PanelContainer.new()
	_cartao.add_theme_stylebox_override("panel", Arte.caixa("painel", 40, 28))
	_cartao.custom_minimum_size.y = 184
	v.add_child(_cartao)
	_cx = HBoxContainer.new()
	_cx.add_theme_constant_override("separation", 18)
	_cartao.add_child(_cx)
	refazer()

func _unhandled_input(e: InputEvent) -> void:
	if Acoes.pagina(e) != 0:
		_mudar(posmod(aba + Acoes.pagina(e), nomes.size()))
		get_viewport().set_input_as_handled()
	elif e.is_action_pressed("atacar_forte") and _sel.has("item") and not e is InputEventMouse:
		_detalhar()
		get_viewport().set_input_as_handled()
	else: super(e)

func _mudar(i: int) -> void:
	aba = i
	_foco = 0
	_sel = {}
	_detalhe = false
	rolagem.scroll_vertical = 0
	refazer()

func atualizar() -> void:
	for i in _abas.get_child_count(): Painel.acender(_abas.get_child(i), i == aba)
	var ler := aba >= 4
	_pagina.visible = ler or _detalhe
	_palco.visible = not _pagina.visible
	_cartao.visible = not ler
	_ordem_b.visible = aba < 2
	_ordem_b.text = "Ordem: " + ORDENS[_ordem]
	_grade = null
	_conta.text = ABAS[aba]
	match aba:
		0: _pecas(func(it: Dictionary) -> bool: return Dados.tipos[it.tipo].espaco == "arma" or it.tipo == "flecha")
		1: _pecas(func(it: Dictionary) -> bool: return Dados.tipos[it.tipo].espaco != "arma" and it.tipo != "flecha")
		2: _materiais()
		3: _frascos()
		4: _caderno()
		5: _grimorio()
	if not ler and _sel.is_empty(): _mostrar({})

# ---------------------------------------------------------------- grade
func _nova_grade() -> void:
	_grade = GridContainer.new()
	_grade.columns = 5
	_grade.add_theme_constant_override("h_separation", 6)
	_grade.add_theme_constant_override("v_separation", 6)
	_grade.size_flags_horizontal = SIZE_SHRINK_CENTER
	esq.add_child(_grade)

func _casa(d: Dictionary, f: Callable) -> void:
	var c := CasaItem.new()
	c.ficha = d
	c.mouse_filter = MOUSE_FILTER_PASS
	c.focus_entered.connect(func() -> void: _mostrar(d))
	c.pressed.connect(func() -> void:
		# No toque, o primeiro toque escolhe e o segundo usa; controle e teclado usam direto.
		if Acoes.dispositivo == "toque" and _toque_em != d.hash():
			_toque_em = d.hash()
			Som.tocar("menu")
			return
		_foco = _botoes.find(c)
		f.call())
	_grade.add_child(c)
	_botoes.append(c)
var _toque_em := 0

func _vazias(minimo := 15) -> void:
	for i in maxi(minimo - _grade.get_child_count(), (5 - _grade.get_child_count() % 5) % 5):
		var c := CasaItem.new()
		c.disabled = true
		c.focus_mode = FOCUS_NONE
		c.mouse_filter = MOUSE_FILTER_PASS
		_grade.add_child(c)

func _pecas(serve: Callable) -> void:
	var l: Array = Jogo.d.itens.filter(serve)
	match _ordem:
		0: l.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.qualidade) * 100 + Raridade.nivel(a) > int(b.qualidade) * 100 + Raridade.nivel(b))
		1: l.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return Raridade.nivel(a) > Raridade.nivel(b))
		2: l.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return str(a.nome).naturalnocasecmp_to(str(b.nome)) < 0)
	_conta.text = "%s   %d" % [ABAS[aba], l.size()]
	_nova_grade()
	for it: Dictionary in l: _casa(Arte.ficha(it), _equipar.bind(it))
	_vazias()

func _equipar(it: Dictionary) -> void:
	if it.tipo == "flecha": return
	Jogo.equipar(it)
	Som.tocar("menu", 1.2)
	refazer()

func _na_esquerda(it: Dictionary) -> void:
	if Duplas.por(it): Som.tocar("menu", 1.2); refazer()

func _materiais() -> void:
	_conta.text = "Materiais   %d" % Jogo.d.materiais.size()
	_nova_grade()
	for id: String in Jogo.d.materiais: _casa(Arte.ficha_material(id), func() -> void: pass)
	for p: Dictionary in Jogo.d.partes:
		var q := int(p.qualidade)
		_casa({"parte": p, "icone": "forjar", "nome": FabricaItem.nome_parte(p), "cor": Raridade.cor(q), "letra": Raridade.letra(q)}, func() -> void: pass)
	_vazias()

func _frascos() -> void:
	_conta.text = "Frascos   %d" % Jogo.d.consumiveis.size()
	_nova_grade()
	for k: String in Jogo.d.consumiveis: _casa(Arte.ficha_frasco(k), _a_mao.bind(k))
	_vazias()

func _a_mao(k: String) -> void:
	Jogo.d.na_mao = k
	Som.tocar("menu", 1.2)
	refazer()

# ---------------------------------------------------------------- ficha de baixo
func _mostrar(d: Dictionary) -> void:
	_sel = d
	for f in _cx.get_children(): f.queue_free()
	if _detalhe and d.has("item"): ficha_item(d.item)
	if d.is_empty():
		var l := Tema.rotulo("Escolha uma casa para ver o que ela guarda.", 23, Color(Tema.TINTA, 0.6))
		l.size_flags_vertical = SIZE_SHRINK_CENTER
		_cx.add_child(l)
		_palco.segurar({})
		return
	var foto := CasaItem.new()
	foto.ficha = d.merged({"qtd": 1, "uso": false}, true)
	foto.lado = 132
	foto.focus_mode = FOCUS_NONE
	foto.mouse_filter = MOUSE_FILTER_IGNORE
	_cx.add_child(foto)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = SIZE_EXPAND_FILL
	v.size_flags_stretch_ratio = 1.5
	v.add_theme_constant_override("separation", 1)
	_cx.add_child(v)
	_linha(v, d.nome, 29, Color("#ffe2a0"), Tema.titulo())
	var it: Dictionary = d.get("item", {})
	if not it.is_empty():
		var q := Dados.qualidade(int(it.qualidade))
		_linha(v, "%s %s  •  %s  •  Nv. %d" % [d.letra, q.nome, Dados.tipos[it.tipo].nome, d.nivel], 23, Color(d.cor).lightened(0.3), Tema.negrito())
		var es: Array = it.efeitos.map(func(e: Dictionary) -> String: return str(e.texto))
		_linha(v, " ".join(es) if not es.is_empty() else "Sem efeito especial.", 21, Color(Tema.TINTA, 0.92))
		if not it.defeitos.is_empty(): _linha(v, "Defeito: " + ", ".join(it.defeitos.map(func(x: String) -> String: return str(Dados.forja.defeitos[x].texto))), 21, Color("#ff8a74"))
		_barras(it)
		_palco.segurar(it)
	elif d.has("mat"):
		_linha(v, Materiais.sentir(Dados.material(d.mat)), 22, Tema.TINTA, null, 4)
		_palco.segurar({})
	elif d.has("chave"):
		var par := Alquimia.partir(d.chave)
		_linha(v, "%s  •  %s" % [d.letra, "à mão" if d.uso else "guardado"], 23, Color(d.cor).lightened(0.3), Tema.negrito())
		_linha(v, "O que está à mão sai da bolsa no meio da caçada.", 22, Tema.TINTA, null, 3)
		_palco.segurar({})
	else: _corpo(v, d)
	var bs := VBoxContainer.new()
	bs.alignment = BoxContainer.ALIGNMENT_CENTER
	bs.add_theme_constant_override("separation", 8)
	bs.custom_minimum_size.x = 196
	_cx.add_child(bs)
	_botoes_ficha(bs, d)

func _corpo(v: Container, _d: Dictionary) -> void: _linha(v, "Parte solta, à espera de montagem.", 22)

func _botoes_ficha(bs: Container, d: Dictionary) -> void:
	var it: Dictionary = d.get("item", {})
	if not it.is_empty():
		if it.tipo != "flecha": _acao(bs, "Guardar" if d.uso else "Equipar", "forjar", true, _equipar.bind(it))
		if Duplas.TAMANHO.has(it.tipo) and not Jogo.esta_equipado(int(it.uid)): _acao(bs, "Mão esquerda", "espada", Duplas.motivo(Jogo.equipado("arma"), it) == "", _na_esquerda.bind(it))
		_acao(bs, "Detalhes" if not _detalhe else "Ver no corpo", "diario", false, _detalhar)
	elif d.has("chave"): _acao(bs, "Está à mão" if d.uso else "Pôr à mão", "usar", not d.uso, _a_mao.bind(d.chave))
	elif d.has("mat") and Dados.material(d.mat).has("comer") and is_instance_valid(Jogo.jogador):
		_acao(bs, "Comer", "usar", true, func() -> void: fechar(); Jogo.jogador.comer(d.mat))

func ficha_material(id: String) -> void: _mostrar(Arte.ficha_material(id))

func _detalhar() -> void:
	_detalhe = not _detalhe
	Som.tocar("menu")
	_pagina.visible = _detalhe
	_palco.visible = not _detalhe
	_mostrar(_sel)

func _acao(p: Container, t: String, ic: String, viva: bool, f: Callable) -> void:
	var b := Button.new()
	b.text = t
	b.icon = Arte.tex("i_" + ic)
	b.focus_mode = FOCUS_NONE
	b.custom_minimum_size.y = 56
	Painel.acender(b, viva)
	b.pressed.connect(f)
	p.add_child(b)

func _linha(p: Container, t: String, tam := 22, cor := Tema.TINTA, fonte: Font = null, linhas := 2) -> void:
	var l := Tema.rotulo(t, tam, cor, fonte)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.max_lines_visible = linhas
	l.add_theme_constant_override("line_spacing", -3)
	p.add_child(l)

## Atributos em barra, com a diferença para o que está em uso.
func _barras(it: Dictionary) -> void:
	var g := GridContainer.new()
	g.columns = 3
	g.size_flags_vertical = SIZE_SHRINK_CENTER
	g.add_theme_constant_override("h_separation", 10)
	g.add_theme_constant_override("v_separation", 7)
	_cx.add_child(g)
	var uso := Jogo.equipado(str(Dados.tipos[it.tipo].espaco))
	if not uso.is_empty() and int(uso.uid) == int(it.uid): uso = {}
	for q: Array in [["dano", "Dano", 40.0, 1], ["vel", "Ritmo", 1.8, 1], ["equilibrio", "Balanço", 100.0, 1], ["alcance", "Alcance", 3.6, 1], ["defesa", "Defesa", 20.0, 1], ["conforto", "Conforto", 2.0, 1], ["peso", "Peso", 3.0, -1]]:
		if not it.atributos.has(q[0]) or g.get_child_count() >= 12: continue
		var x := float(it.atributos[q[0]])
		if q[0] in ["alcance", "conforto"] and x <= 0.0: continue
		g.add_child(Tema.rotulo(q[1], 22, Color(Arte.CREME, 0.9), Tema.negrito()))
		var b := BarraFicha.new()
		b.cheio = clampf(x / q[2], 0.02, 1.0)
		b.outro = clampf(float(uso.atributos.get(q[0], 0.0)) / q[2], 0.0, 1.0) if not uso.is_empty() else -1.0
		g.add_child(b)
		var t := str(snappedf(x, 0.1)).replace(".", ",")
		var l := Tema.rotulo(t, 22, Color("#ffe2a0"), Tema.negrito())
		l.custom_minimum_size.x = 96
		if not uso.is_empty():
			var dif := snappedf(x - float(uso.atributos.get(q[0], 0.0)), 0.1)
			if absf(dif) >= 0.1:
				l.text += "  %s%s" % ["+" if dif > 0 else "-", str(absf(dif)).replace(".", ",")]
				l.add_theme_color_override("font_color", Color("#8fe08a") if dif * q[3] > 0 else Color("#ff8a74"))
		g.add_child(l)

# ---------------------------------------------------------------- Diário e Grimório
func _caderno() -> void:
	var cats := {}
	for e: Dictionary in Jogo.d.caderno: cats[e.cat] = int(cats.get(e.cat, 0)) + 1
	botao(esq, Fama.nome(), func() -> void: pass, true, func() -> void: limpar_dir(); TelaFama.resumo(self, dir), "forjar")
	if not Jogo.d.receitas.is_empty(): botao(esq, "O que já sei fazer  (%d)" % Jogo.d.receitas.size(), func() -> void: pass, true, _receitas, "forjar")
	var ouvidas := DicasForja.ouvidas()
	if not ouvidas.is_empty(): botao(esq, "Rever dicas da forja  (%d)" % ouvidas.size(), func() -> void: pass, true, _dicas, "forjar")
	if cats.is_empty():
		if Jogo.d.receitas.is_empty() and ouvidas.is_empty(): texto(esq, "Páginas em branco.")
		return
	for c: String in Caderno.CATEGORIAS:
		if cats.has(c): botao(esq, "%s  (%d)" % [Caderno.CATEGORIAS[c], cats[c]], func() -> void: pass, true, _paginas.bind(c), "diario")

## Cada criação guarda como ELA saiu. O que falta descobrir não aparece, só se diz que existe.
func _receitas() -> void:
	limpar_dir()
	cabeca(dir, "O que já sei fazer")
	for t: String in Jogo.d.receitas: texto(dir, Receitas.pagina(t), 22)
	if Jogo.d.receitas.size() < Dados.tipos.size(): texto(dir, "Sobram páginas. Quantidade, forma e matéria: mudando uma, muda a peça.", 20, Color(Tema.TINTA, 0.6))

func _dicas() -> void:
	limpar_dir()
	cabeca(dir, "Dicas da forja")
	var l := DicasForja.ouvidas()
	l.reverse()
	for id: String in l: texto(dir, Dados.dicas[id].texto, 22)
	if l.size() < Dados.dicas.size(): texto(dir, "Quem bate mais ferro ouve mais.", 20, Color(Tema.TINTA, 0.6))
	if not Jogo.opcoes.dicas: texto(dir, "Elas estão desligadas nas configurações.", 20, Color(Tema.TINTA, 0.6))

func _paginas(c: String) -> void:
	limpar_dir()
	cabeca(dir, Caderno.CATEGORIAS[c])
	for i in range(Jogo.d.caderno.size() - 1, -1, -1):
		var e: Dictionary = Jogo.d.caderno[i]
		if e.cat == c:
			texto(dir, str(e.texto), 22)
			texto(dir, "dia %d" % int(e.dia), 17, Color(Tema.TINTA, 0.55))

## Montagem da magia em três camadas. Só aparecem palavras que o jogador já juntou no mundo.
func _grimorio() -> void:
	var lim: Dictionary = Dados.magia.limites
	for q: Array in [["formas", "Forma", "forma"], ["efeitos", "Efeito", "efeitos"], ["modificadores", "Jeito", "mods"]]:
		texto(esq, q[1], 22, Color(Tema.TINTA, 0.65))
		var g := GridContainer.new()
		g.columns = 2
		esq.add_child(g)
		for id: String in Dados.magia[q[0]]:
			if not Magia.conhece(q[0], id): continue
			var marcado: bool = _mag.forma == id if q[2] == "forma" else _mag[q[2]].has(id)
			botao(g, ("◆ " if marcado else "") + str(Dados.magia[q[0]][id].nome), func() -> void:
				if q[2] == "forma": _mag.forma = id
				elif marcado: _mag[q[2]].erase(id)
				elif _mag[q[2]].size() < int(lim[q[0]]): _mag[q[2]].append(id)
				refazer())
	if _mag.forma != "" and not _mag.efeitos.is_empty():
		cabeca(dir, Magia.nome_magia(_mag))
		var it := Jogo.equipado("arma")
		if not it.is_empty() and Dados.tipos[it.tipo].get("magico", false):
			var amb := Magia.ambicao(_mag, it)
			texto(dir, "O núcleo mal nota." if amb < 0.5 else "O núcleo zumbe." if amb < 1.0 else "O núcleo range só de pensar." if amb < 1.5 else "O núcleo não vai aguentar isso.", 22)
		if Magia.instabilidade(_mag) > 0.2: texto(dir, "As palavras se empurram.", 22)
		botao(dir, "Escrever no grimório", func() -> void:
			if Jogo.d.magias.size() < 8: Jogo.d.magias.append(_mag.duplicate(true))
			_mag = {"forma": "", "efeitos": [], "mods": []}
			Som.tocar("magia")
			refazer())
	else: texto(dir, "Uma forma, um efeito, e o jeito de sair.", 22, Color(Tema.TINTA, 0.7))
	if not Jogo.d.magias.is_empty(): cabeca(dir, "Escritas")
	for m: Dictionary in Jogo.d.magias:
		botao(dir, "Riscar: " + Magia.nome_magia(m), func() -> void: Jogo.d.magias.erase(m); refazer())
	if not Jogo.d.magias.is_empty() and (Jogo.equipado("arma").is_empty() or not Dados.tipos[Jogo.equipado("arma").tipo].get("magico", false)):
		texto(dir, "Sem cajado ou orbe na mão, são só palavras.", 21, Color(Tema.TINTA, 0.7))

## Barra fina de atributo; o risco claro mostra a peça que está em uso.
class BarraFicha extends Control:
	var cheio := 0.0
	var outro := -1.0
	func _init() -> void: custom_minimum_size = Vector2(150, 16); size_flags_vertical = SIZE_SHRINK_CENTER; mouse_filter = MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var r := Rect2(Vector2(0, size.y * 0.5 - 6), Vector2(size.x, 12))
		draw_rect(r, Color("#8a642f")); draw_rect(r.grow(-2), Color("#0c0c12"))
		draw_rect(Rect2(r.position + Vector2(2, 2), Vector2((r.size.x - 4) * cheio, 4)), Color("#f6c25c")); draw_rect(Rect2(r.position + Vector2(2, 6), Vector2((r.size.x - 4) * cheio, 4)), Color("#d08a2e"))
		if outro >= 0.0: draw_rect(Rect2(r.position + Vector2((r.size.x - 4) * outro, -2), Vector2(3, 16)), Arte.CREME)
