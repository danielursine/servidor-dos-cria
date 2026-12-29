class_name TelaInventario
extends Painel
## Bolsa, materiais, frascos, caderno do ferreiro e grimório.

const ABAS := ["Peças", "Materiais", "Frascos", "Diário", "Grimório"]
const ICONES := ["espada", "material", "pocao", "diario", "grimorio"]
var aba := 0
var _cat := ""
var _mag := {"forma": "", "efeitos": [], "mods": []}

func _init() -> void: titulo = "Peças"

func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("aparar") or e.is_action_pressed("correr"):
		_mudar(posmod(aba + (1 if e.is_action_pressed("correr") else -1), ABAS.size()))
		get_viewport().set_input_as_handled()
	else: super(e)

func _mudar(i: int) -> void:
	aba = i
	_foco = 0
	titulo = ABAS[i]
	refazer()

func atualizar() -> void:
	var f := HBoxContainer.new()
	for i in ABAS.size():
		var b := Button.new()
		b.text = ABAS[i]
		b.icon = Arte.tex("i_" + ICONES[i])
		b.expand_icon = false
		b.add_theme_constant_override("icon_max_width", 26)
		b.add_theme_constant_override("h_separation", 5)
		b.focus_mode = FOCUS_NONE
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 18)
		b.custom_minimum_size.y = 46
		if i == aba: b.add_theme_stylebox_override("normal", Arte.caixa("placa_sel", 13, 5))
		else: b.add_theme_stylebox_override("normal", Arte.caixa("placa", 13, 5))
		b.pressed.connect(_mudar.bind(i))
		f.add_child(b)
	esq.add_child(f)
	match aba:
		0: _pecas()
		1: _materiais()
		2: _frascos()
		3: _caderno()
		4: _grimorio()

func _pecas() -> void:
	for it: Dictionary in Jogo.d.itens:
		var eq := Jogo.esta_equipado(it.uid)
		botao(esq, ("◆ " if eq else "") + str(it.nome), func() -> void: Jogo.equipar(it); refazer(), true, func() -> void:
			ficha_item(it)
			texto(dir, "Em uso." if eq else "", 20, Tema.BRASA.darkened(0.3)), Arte.de_item(it))
	if not Jogo.d.partes.is_empty():
		texto(esq, "Partes soltas", 22, Color(Tema.TINTA, 0.65))
		for p: Dictionary in Jogo.d.partes: texto(esq, "%s, %s" % [FabricaItem.nome_parte(p), str(Dados.qualidade(p.qualidade).nome).to_lower()], 21)

func _materiais() -> void:
	if Jogo.d.materiais.is_empty(): texto(esq, "Nada nos bolsos.")
	for id: String in Jogo.d.materiais:
		botao(esq, "%s  ×%d" % [Dados.material(id).nome, Jogo.qtd(id)], func() -> void: pass, true, ficha_material.bind(id), icone_material(id))

func _frascos() -> void:
	if Jogo.d.consumiveis.is_empty(): texto(esq, "Nenhum frasco.")
	for k: String in Jogo.d.consumiveis:
		var par := Alquimia.partir(k)
		botao(esq, "%s%s  ×%d" % ["◆ " if k in [Jogo.d.na_mao, Jogo.d.especial] else "", Alquimia.nome(par[0], par[1]), int(Jogo.d.consumiveis[k])] if Alquimia.gasta(k) else ("◆ " if Jogo.d.especial == k else "") + Alquimia.nome(par[0], par[1]), func() -> void:
			if k.get_slice(":", 0) in Jogador.ESPECIAIS: Jogo.d.especial = k
			else: Jogo.d.na_mao = k
			refazer(), true, Callable(), Arte.de_frasco(k))
	texto(dir, "O frasco marcado fica à mão durante a caçada.", 21, Color(Tema.TINTA, 0.7))

func _caderno() -> void:
	var cats := {}
	for e: Dictionary in Jogo.d.caderno: cats[e.cat] = int(cats.get(e.cat, 0)) + 1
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
			texto(dir, "dia %d" % int(e.dia), 17, Color(Tema.TINTA, 0.5))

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
