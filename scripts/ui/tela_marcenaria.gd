class_name TelaMarcenaria
extends Painel
## Mesa de madeira (e "de memória" da bancada de ferro): escolhe o projeto, escolhe o material de cada
## parte e faz à mão, cortando, ou no dado, se já aprendeu.

var mesa := "madeira"
var pid := ""
var pr := {}
var mats := {}
var feita := {}

func _init(m := "madeira") -> void: mesa = m

func atualizar() -> void:
	if pid == "": _lista()
	else: _projeto()

func _lista() -> void:
	titulo = "Mesa de madeira" if mesa == "madeira" else "De memória"
	var ps := Marcenaria.projetos()
	for k: String in ps:
		if ps[k].mesa != mesa or ps[k].has("pede") and not Jogo.d.marcas.has(ps[k].pede): continue
		botao(esq, ps[k].nome, _abrir.bind(k, ps[k]), true, _resumo.bind(k, ps[k]), "forjar" if Marcenaria.conhece(k) else "material")
	if mesa == "ferro":
		for t: String in Jogo.d.receitas:
			if t in ["arco", "besta", "flecha", "escudo", "amuleto"]: continue
			var p := Marcenaria.da_receita(t)
			botao(esq, p.nome, _abrir.bind(t, p), true, _resumo.bind(t, p), "forjar")
		if Jogo.d.receitas.is_empty(): texto(dir, "Quem forja uma peça uma vez aprende o projeto. Depois ela volta aqui, para fazer de memória.")

func _resumo(k: String, p: Dictionary) -> void:
	limpar_dir()
	cabeca(dir, p.nome)
	texto(dir, p.texto)
	for q: String in p.partes: texto(dir, "%s ×%d: %s" % [_nome_parte(p, q), int(p.partes[q][1]), _aceitos(p.partes[q])], 21, Color(Tema.TINTA, 0.8))
	texto(dir, "Projeto aprendido. Melhor à mão: %s." % str(Dados.qualidade(_teto(k, p)).nome).to_lower() if _teto(k, p) > 0 else "Ainda não sei de cor. A primeira tem que ser à mão.", 21, Color("#9cd8a8") if _teto(k, p) > 0 else Color(Tema.TINTA, 0.65))

func _teto(k: String, p: Dictionary) -> int: return int(p.teto) if p.has("teto") else Marcenaria.melhor(k)
func _nome_parte(p: Dictionary, q: String) -> String: return str(Dados.parte(p.tipo, q).nome) if p.has("tipo") else q.capitalize()

func _aceitos(l: Array) -> String:
	var n := PackedStringArray()
	for a: String in l[0]: n.append(str(Dados.material(a).nome).to_lower() if Dados.materiais.has(a) else a)
	return ", ".join(n) + (" (se quiser)" if l.size() > 2 else "")

func _abrir(k: String, p: Dictionary) -> void:
	pid = k; pr = p; feita = {}; mats = {}; _foco = 0
	var antes: Dictionary = Jogo.d.get("projetos", {}).get(k, {}).get("mats", {})
	for q: String in p.partes:
		var s := Marcenaria.servem(p.partes[q])
		if antes.get(q, "") in s: mats[q] = antes[q]
		elif not s.is_empty() and p.partes[q].size() < 3: mats[q] = s[0]
	refazer()

func _projeto() -> void:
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
