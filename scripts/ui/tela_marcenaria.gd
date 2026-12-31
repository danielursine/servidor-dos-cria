class_name TelaMarcenaria
extends Painel
## Mesa de madeira (e "de memória" da bancada de ferro): escolhe o projeto, escolhe o material de cada
## parte e faz à mão, cortando, ou no dado, se já aprendeu.

var mesa := "madeira"
var pid := ""
var pr := {}
var mats := {}
var feita := {}
var _molde := {}          ## projeto de vestir como está nos dados (pr é a cópia com o que ele pôs na mesa)

func _init(m := "madeira") -> void: mesa = m

func atualizar() -> void:
	if pid == "": _lista()
	else: _projeto()

func _lista() -> void:
	titulo = "Mesa de madeira" if mesa == "madeira" else "De memória"
	var ps := Marcenaria.projetos()
	for k: String in ps:
		if ps[k].mesa != mesa or ps[k].has("pede") and not Jogo.d.marcas.has(ps[k].pede): continue
		botao(esq, nome_de(k, ps[k]), _abrir.bind(k, ps[k]), true, _resumo.bind(k, ps[k]), "forjar" if Marcenaria.conhece(k) else "material")
	if mesa == "madeira" and (Jogo.qtd("erva_risonha") > 0 or Jogo.d.marcas.has("receita_back")):
		botao(esq, "Enrolar um back (2 erva-risonha, 1 palha)", enrolar, TelaMarcenaria.da_back(), func() -> void: limpar_dir(); cabeca(dir, "Back de Erva-Risonha"); texto(dir, "Por um minuto o mundo fica mais bonito e mais barulhento. Não ajuda na briga. Tem %d de erva e %d de palha." % [Jogo.qtd("erva_risonha"), Jogo.qtd("palha_milho")]), "colher")
	if mesa == "ferro":
		for t: String in Jogo.d.receitas:
			if t in ["arco", "besta", "flecha", "escudo", "amuleto"]: continue
			var p := Marcenaria.da_receita(t)
			botao(esq, p.nome, _abrir.bind(t, p), true, _resumo.bind(t, p), "forjar")
		if Jogo.d.receitas.is_empty(): texto(dir, "Quem forja uma peça uma vez aprende o projeto. Depois ela volta aqui, para fazer de memória.")

static func da_back() -> bool: return Jogo.qtd("erva_risonha") >= 2 and Jogo.qtd("palha_milho") >= 1
func enrolar() -> void:
	if not TelaMarcenaria.da_back(): return
	Jogo.tirar("erva_risonha", 2); Jogo.tirar("palha_milho"); Jogo.dar_consumivel("back", 1); Jogo.d.marcas["receita_back"] = true
	Som.tocar("folhas"); Som.tocar("pegar"); Jogo.avisar("Enrolado. Está na roda de itens.", Color("#c8f0a0")); refazer()

func _resumo(k: String, p: Dictionary) -> void:
	limpar_dir()
	cabeca(dir, nome_de(k, p))
	texto(dir, p.texto)
	if p.has("guia"): _vulto(k, p); return
	for q: String in p.partes: texto(dir, "%s ×%d: %s" % [_nome_parte(p, q), int(p.partes[q][1]), _aceitos(p.partes[q])], 21, Color(Tema.TINTA, 0.8))
	texto(dir, "Projeto aprendido. Melhor à mão: %s." % str(Dados.qualidade(_teto(k, p)).nome).to_lower() if _teto(k, p) > 0 else "Ainda não sei de cor. A primeira tem que ser à mão.", 21, Color("#9cd8a8") if _teto(k, p) > 0 else Color(Tema.TINTA, 0.65))

## Molde de vestir só ganha o nome da peça depois da primeira.
static func nome_de(k: String, p: Dictionary) -> String: return str(p.guia) if p.has("guia") and not Marcenaria.conhece(k) else str(p.nome)

## A peça em silhueta: mostra o que o molde é sem dizer com quanto se faz.
func _vulto(_k: String, p: Dictionary, claro := false, m := {}) -> void:
	var com := m.duplicate()
	for q: String in p.partes: if not com.has(q) and p.partes[q].size() < 3: com[q] = "couro_javali" if q != "correias" and q != "tiras" else "fibra"
	var foto := FotoItem.new(); foto.item = Marcenaria.montar(p, com, 3).item
	if not claro: foto.modulate = Color(0.42, 0.62, 0.95)
	var mold := PanelContainer.new(); mold.add_theme_stylebox_override("panel", Arte.caixa("cova", 20, 8)); mold.add_child(foto); dir.add_child(mold)

## Quantos pedaços aquele material pede ali. Pedaço miúdo, como pena, pede o dobro.
static func pede(p: Dictionary, q: String, mat: String) -> int:
	var f: Dictionary = Dados.material(mat).forma
	return int(p.partes[q][1]) * (2 if q == FabricaItem.id_principal(p.tipo) and float(f.comp) * float(f.larg) < 400.0 else 1)

## Molde de vestir: escolhe o material, põe e tira pedaço, e a régua diz se é pouco, na medida ou demais.
func _guia() -> void:
	titulo = nome_de(pid, pr)
	botao(esq, "Outro projeto", func() -> void: pid = ""; _foco = 0; refazer())
	var pronto := true; var sobra := false; var falta := ""
	for q: String in _molde.partes:
		var m: String = mats.get(q, "")
		botao(esq, "%s:  %s" % [_nome_parte(pr, q), Dados.material(m).curto + "  (tem %d)" % Jogo.qtd(m) if m != "" else "nada" if _molde.partes[q].size() > 2 else "toque para escolher"], _trocar.bind(q), true, Callable(), icone_material(m) if m != "" else "")
		if m == "":
			if _molde.partes[q].size() < 3: pronto = false; falta = _nome_parte(pr, q)
			continue
		var n := int(pr.partes[q][1]); var r := MedidaDeMateria.de_pedacos(n, pede(_molde, q, m))
		var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 14); esq.add_child(h)
		var menos := botao(h, "−", _quanto.bind(q, -1), n > 1); var mais := botao(h, "+", _quanto.bind(q, 1), n < Jogo.qtd(m) and n < 12)
		for b: Button in [menos, mais]: b.size_flags_horizontal = SIZE_SHRINK_BEGIN; b.custom_minimum_size = Vector2(66, 52); b.alignment = HORIZONTAL_ALIGNMENT_CENTER
		var md := MedidaDeMateria.new(240.0); md.size_flags_horizontal = SIZE_EXPAND_FILL; md.rotulo = "%d na mesa" % n; md.valor = r; h.add_child(md)
		if SessaoForja.medida(r) == 0: pronto = false; falta = _nome_parte(pr, q)
		sobra = sobra or SessaoForja.medida(r) == 2
	var da := pronto and Marcenaria.da_para(pr, mats)
	botao(esq, "Cortar e montar", _a_mao, da, Callable(), "cortar" if Arte.tem("i_cortar") else "forjar")
	if _teto(pid, pr) > 0: botao(esq, "Fazer de memória (dado)", _de_memoria, da, Callable(), "forjar")
	if feita.has("item"):
		var it: Dictionary = feita.item
		if not Jogo.esta_equipado(int(it.uid)): botao(esq, "Vestir agora", func() -> void: Jogo.equipar(it); refazer(), true, Callable(), "itens")
		ficha_item(it)
		if it.tipo == "botas": texto(dir, "Um reforço de metal na canela se bate na bigorna, no molde de canela, e se prende aqui.", 21, Color("#ffd98a"))
		return
	cabeca(dir, nome_de(pid, pr))
	_vulto(pid, pr, pronto, mats.duplicate())
	texto(dir, "Está pronto para cortar." + (" Vai sobrar material e pesar." if sobra else "") if pronto else "Falta em: %s." % falta, 24, Color("#9cd8a8") if pronto else Color("#ff9a7a"))
	texto(dir, pr.texto, 21)

func _quanto(q: String, d: int) -> void:
	pr.partes[q][1] = clampi(int(pr.partes[q][1]) + d, 1, maxi(1, Jogo.qtd(mats[q])))
	feita = {}
	refazer()

func _teto(k: String, p: Dictionary) -> int: return int(p.teto) if p.has("teto") else Marcenaria.melhor(k)
func _nome_parte(p: Dictionary, q: String) -> String: return str(Dados.parte(p.tipo, q).nome) if p.has("tipo") else q.capitalize()

func _aceitos(l: Array) -> String:
	var n := PackedStringArray()
	for a: String in l[0]: n.append(str(Dados.material(a).nome).to_lower() if Dados.materiais.has(a) else a)
	return ", ".join(n) + (" (se quiser)" if l.size() > 2 else "")

func _abrir(k: String, p: Dictionary) -> void:
	pid = k; pr = p; feita = {}; mats = {}; _foco = 0; _molde = {}
	if p.has("guia"):              # começa com um pedaço de cada: quem acha a medida é o jogador
		_molde = p
		pr = p.duplicate(true)
		for q: String in pr.partes: pr.partes[q][1] = 1
		p = pr
	var antes: Dictionary = Jogo.d.get("projetos", {}).get(k, {}).get("mats", {})
	for q: String in p.partes:
		var s := Marcenaria.servem(p.partes[q])
		if antes.get(q, "") in s: mats[q] = antes[q]
		elif not s.is_empty() and p.partes[q].size() < 3: mats[q] = s[0]
	refazer()

func _projeto() -> void:
	if not _molde.is_empty(): _guia(); return
	titulo = pr.nome
	botao(esq, "Outro projeto", func() -> void: pid = ""; _foco = 0; refazer())
	for q: String in pr.partes:
		var m: String = mats.get(q, "")
		var n := int(pr.partes[q][1])
		botao(esq, "%s:  %s" % [_nome_parte(pr, q), "%s  ×%d  (tem %d)" % [Dados.material(m).curto, n, Jogo.qtd(m)] if m != "" else "nada" if pr.partes[q].size() > 2 else "falta material"], _trocar.bind(q), true, Callable(), icone_material(m) if m != "" else "")
	var da := Marcenaria.da_para(pr, mats)
	if pr.has("da"): botao(esq, "Fazer", _material, da, Callable(), "forjar")
	else:
		if mesa == "madeira": botao(esq, "Fazer à mão" if not pr.corte.is_empty() else "Montar", _a_mao, da, Callable(), "cortar" if Arte.tem("i_cortar") else "forjar")
		if not pr.corte.is_empty() or pr.has("teto"): botao(esq, "Fazer de memória (dado)", _de_memoria, da and _teto(pid, pr) > 0, Callable(), "forjar")
	if feita.has("item"): ficha_item(feita.item); return
	if feita.has("parte"): cabeca(dir, FabricaItem.nome_parte(feita.parte)); texto(dir, "%s. Está com as partes soltas: use na bancada de ferro." % Dados.qualidade(int(feita.parte.qualidade)).nome); return
	if not pr.has("da") and not pr.has("solta") and mats.has(FabricaItem.id_principal(pr.tipo)):
		var it: Dictionary = Marcenaria.montar(pr, mats, 3).item
		cabeca(dir, it.nome)
		var foto := FotoItem.new(); foto.item = it
		var mold := PanelContainer.new(); mold.add_theme_stylebox_override("panel", Arte.caixa("cova", 20, 8)); mold.add_child(foto); dir.add_child(mold)
		for e: Dictionary in it.efeitos: if e.id != "vampiro" or Caderno.conhece("forja", "vampirismo"): texto(dir, "• " + str(e.texto), 21)
	else: cabeca(dir, pr.nome)
	texto(dir, pr.texto, 21)
	if _teto(pid, pr) > 0 and not pr.has("da"): texto(dir, "De memória, o dado decide. O teto é a melhor que você fez à mão: %s." % str(Dados.qualidade(clampi(_teto(pid, pr), 2, 4)).nome).to_lower(), 20, Color(Tema.TINTA, 0.7))

## Passa para o próximo material da bolsa que serve naquela parte.
func _trocar(q: String) -> void:
	feita = {}
	var s := Marcenaria.servem(pr.partes[q])
	if pr.partes[q].size() > 2: s.push_front("")
	if s.is_empty(): Som.tocar("nao"); Jogo.avisar("Serve aqui: %s." % _aceitos(pr.partes[q])); return
	var i := (s.find(mats.get(q, "")) + 1) % s.size()
	if s[i] == "": mats.erase(q)
	else: mats[q] = s[i]
	if not _molde.is_empty(): pr.partes[q][1] = mini(int(pr.partes[q][1]), maxi(1, Jogo.qtd(mats[q]))) if mats.has(q) else 1
	refazer()

func _material() -> void:
	if not Marcenaria.pagar(pr, mats): return
	Jogo.dar(pr.da[0], int(pr.da[1]))
	Som.tocar("metal", 1.4)
	Evolucao.praticar("forja", 0.5)
	refazer()

func _a_mao() -> void:
	if pr.corte.is_empty(): _acabar(4, {}, []); return
	var fila: Array = []
	for q: String in pr.corte: if mats.has(q): fila.append([q, mats[q]])
	var m := MesaDeCorte.new(pr.tipo, fila)
	add_child(m)
	m.pronta.connect(func(moldes: Dictionary, prec: float, defs: Array) -> void: _acabar(Marcenaria.qualidade_da_mao(prec), moldes, defs))
	m.desistiu.connect(func() -> void: _focar())

func _acabar(q: int, moldes: Dictionary, defs: Array) -> void:
	if not Marcenaria.pagar(pr, mats): refazer(); return
	feita = Marcenaria.montar(pr, mats, q, moldes, defs)
	Marcenaria.guardar(feita)
	if not pr.corte.is_empty(): Marcenaria.aprender(pid, pr.nome, q, mats)
	if feita.has("item"): Receitas.lembrar(feita.item)
	Evolucao.praticar("forja", 1.5)
	Som.tocar("conquista")
	Jogo.salvar()
	refazer()

func _de_memoria() -> void:
	if not Marcenaria.pagar(pr, mats): return
	var r := Marcenaria.rolar(_teto(pid, pr), mats)
	var moldes := {}
	feita = Marcenaria.montar(pr, mats, int(r.q), moldes, [r.defeito] if r.defeito != "" else [], r.traco)
	Marcenaria.guardar(feita)
	Evolucao.praticar("forja", 0.4)
	Jogo.salvar()
	var d := DadoDeMemoria.new(r, Marcenaria.bonus(mats))
	add_child(d)
	d.pronto.connect(refazer)
