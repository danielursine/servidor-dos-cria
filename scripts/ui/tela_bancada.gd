class_name TelaBancada
extends Painel
## Montagem: trocar partes, juntar partes soltas, desmontar, e melhorar a forja.

var modo := ""
var item := {}

func atualizar() -> void:
	match modo:
		"":
			titulo = "Bancada"
			botao(esq, "Mexer numa peça", func() -> void: _ir("pecas"))
			botao(esq, "Montar com partes soltas", func() -> void: _ir("montar"), Jogo.d.partes.any(_eh_principal))
			botao(esq, "Corrente e projetos de memória", func() -> void: Jogo.ui.abrir(TelaMarcenaria.new("ferro")))
			if Jogo.d.marcas.has("couro_cifrado") and not Jogo.d.marcas.has("lanca_teias"): botao(esq, "Decifrar o couro da toca (3 sedas)", _decifrar, Jogo.qtd("seda_aranha") >= 3)
			if Jogo.d.marcas.has("receita_floreio"): botao(esq, "Forjar Floreio (3 ferrões, 2 Chipre, 1 rosa)", _floreio, _tem_floreio())
			botao(esq, "Melhorar a forja", func() -> void: _ir("upgrades"))
			botao(esq, "Nome, placa e fama", func() -> void: Jogo.ui.abrir(TelaFama.new()))
			texto(dir, "Partes soltas: %d" % Jogo.d.partes.size(), 22)
			for p: Dictionary in Jogo.d.partes: texto(dir, "%s, %s" % [FabricaItem.nome_parte(p), str(Dados.qualidade(p.qualidade).nome).to_lower()], 20)
		"pecas":
			titulo = "Qual peça?"
			botao(esq, "Voltar à bancada", func() -> void: _ir(""))
			for it: Dictionary in Jogo.d.itens:
				botao(esq, it.nome, func() -> void: item = it; _ir("partes"), true, ficha_item.bind(it))
		"partes":
			titulo = item.nome
			botao(esq, "Outra peça", func() -> void: _ir("pecas"))
			if ArmaViva.mexe(item):
				var cr := ArmaViva.custo_refino(item); var cm := ArmaViva.custo_remendo(item)
				if ArmaViva.refino(item) < ArmaViva.REFINO_MAX or not ArmaViva._teto(item): botao(esq, "%s, %d%% (%s, %d ouro)" % ["Refinar para +%d" % (ArmaViva.refino(item) + 1) if ArmaViva.refino(item) < ArmaViva.REFINO_MAX else "Subir a qualidade", roundi(ArmaViva.chance(item) * 100.0), ArmaViva.escrever(cr), ArmaViva.ouro_refino(item)], _cuidar.bind("refinar"), ArmaViva.pode_refinar(item))
				botao(esq, "Amolar (1 pedra)", _cuidar.bind("amolar"), ArmaViva.pode_amolar(item))
				botao(esq, "Remendar (%s)" % ArmaViva.escrever(cm), _cuidar.bind("remendar"), ArmaViva.pode_remendar(item))
			var ps: Array = Dados.tipos[item.tipo].partes
			for i in ps.size():
				if i >= FabricaItem.partes_liberadas() and not item.partes.has(ps[i].id): continue
				var tem: String = Dados.material(item.partes[ps[i].id].props.principal).curto if item.partes.has(ps[i].id) else "—"
				botao(esq, "%s: %s" % [ps[i].nome, tem], func() -> void: _opcoes(ps[i].id))
			if item.get("origem", "") != "martelo_hefesto":
				botao(esq, "Desmontar tudo", func() -> void:
					for p: String in item.partes: Jogo.d.partes.append(item.partes[p])
					ArmaViva.tirar_duende(item); Jogo.remover_item(item.uid)
					Som.tocar("racha", 1.5, 0.5)
					_ir(""))
			ficha_item(item)
		"montar":
			titulo = "Juntar partes"
			botao(esq, "Voltar à bancada", func() -> void: _ir(""))
			for p: Dictionary in Jogo.d.partes:
				if _eh_principal(p): botao(esq, FabricaItem.nome_parte(p), func() -> void:
					Jogo.d.partes.erase(p)
					item = FabricaItem.novo_item(p.tipo, {p.parte: p})
					Jogo.d.itens.append(item)
					TelaForja.registrar(item)
					_ir("partes"))
		"upgrades":
			titulo = "Melhorar a forja"
			botao(esq, "Voltar à bancada", func() -> void: _ir(""))
			for u: String in Dados.upgrades:
				var d: Dictionary = Dados.upgrades[u]
				botao(esq, ("✓ " if Jogo.tem_upgrade(u) else "") + str(d.nome), _comprar.bind(u), true, _ficha_up.bind(u))

## O couro da toca guarda dois segredos: o lança-teias (poder na mão) e o colar (projeto da mesa de madeira).
func _decifrar() -> void:
	if not Jogo.tirar("seda_aranha", 3): return
	Jogo.d.marcas["lanca_teias"] = true; Jogo.d.marcas["colar_aranha"] = true
	Som.tocar("conquista"); Jogo.avisar("Lança-teias pronto: use no botão de poder.", Color("#efeaff")); Jogo.avisar("Projeto na mesa de madeira: Colar da Aranha", Color("#ffe27a"))
	Caderno.anotar("projeto", "lanca_teias", "Lança-teias: seda enrolada no pulso. Prende quem está longe. Grandes poderes, grandes responsabilidades.")
	Jogo.salvar(); refazer()

func _tem_floreio() -> bool: return Jogo.qtd("ferrao") >= 3 and Jogo.qtd("chipre") >= 2 and Jogo.qtd("rosa_carmim") >= 1
func _floreio() -> void:
	if not _tem_floreio(): return
	Jogo.tirar("ferrao", 3); Jogo.tirar("chipre", 2); Jogo.tirar("rosa_carmim")
	Romantico._dar("floreio"); Evolucao.praticar("ferreiro", 20.0); Jogo.salvar(); refazer()

func _ir(m: String) -> void:
	modo = m
	_foco = 0
	refazer()

## Refinar, amolar e remendar: a conta está em ArmaViva, aqui só se ouve e se lê o que deu.
func _cuidar(o_que: String) -> void:
	var t := ""; var ruim := false
	match o_que:
		"refinar": var r := ArmaViva.refinar(item); t = r.texto; ruim = r.get("ruim", false)
		"amolar": ruim = not ArmaViva.amolar(item); t = "O fio voltou."
		"remendar": ruim = not ArmaViva.remendar(item); t = "Remendo no lugar. Cada um deixa a peça com menos vida."
	Som.tocar("racha" if ruim else "metal", 1.0 if ruim else 1.3); Jogo.avisar(t, Color("#ff9a70") if ruim else Color("#ffe08a"))
	Jogo.equipamento_mudou.emit(); Jogo.salvar(); refazer()

func _eh_principal(p: Dictionary) -> bool: return FabricaItem.id_principal(p.tipo) == p.parte

func _opcoes(pid: String) -> void:
	if item.get("origem", "") == "martelo_hefesto":
		Jogo.avisar("O martelo de Hefesto não se abre para mãos como as suas.")
		limpar_dir()
		texto(dir, "O martelo de Hefesto não se abre para mãos como as suas.")
		return
	limpar_dir()
	cabeca(dir, "%s: trocar por" % Dados.parte(item.tipo, pid).nome)
	for p: Dictionary in Jogo.d.partes:
		if p.tipo == item.tipo and p.parte == pid:
			botao(dir, "%s (%s)" % [Dados.material(p.props.principal).curto, Dados.qualidade(p.qualidade).nome], func() -> void:
				Jogo.d.partes.erase(p)
				_trocar(p))
	if pid != FabricaItem.id_principal(item.tipo):
		for id: String in Jogo.d.materiais:
			if Dados.material(id).tipo in ["liquido", "carne"]: continue
			botao(dir, "%s cru ×%d" % [Dados.material(id).nome, Jogo.qtd(id)], func() -> void:
				Jogo.tirar(id)
				_trocar(FabricaItem.parte_crua(item.tipo, pid, id)))
	elif dir.get_child_count() == 1: texto(dir, "Essa parte só nasce na bigorna.", 22)

func _trocar(p: Dictionary) -> void:
	var velha := FabricaItem.trocar_parte(item, p)
	if not velha.is_empty(): Jogo.d.partes.append(velha)
	Som.tocar("metal", 1.2, 0.5)
	TelaForja.registrar(item)
	Jogo.equipamento_mudou.emit()
	refazer()

func _ficha_up(u: String) -> void:
	limpar_dir()
	var d: Dictionary = Dados.upgrades[u]
	cabeca(dir, d.nome)
	texto(dir, d.texto)
	if Jogo.tem_upgrade(u): return
	if d.has("requer") and not Jogo.tem_upgrade(d.requer): texto(dir, "Antes: %s." % Dados.upgrades[d.requer].nome, 22, Color("#ff8a74"))
	var l := PackedStringArray(["%d de ouro" % int(d.ouro)])
	for m: String in d.materiais: l.append("%d %s (tem %d)" % [int(d.materiais[m]), Dados.material(m).nome, Jogo.qtd(m)])
	texto(dir, "\n".join(l), 22)

func _comprar(u: String) -> void:
	if Jogo.tem_upgrade(u): return
	var d: Dictionary = Dados.upgrades[u]
	var pode := int(Jogo.d.ouro) >= int(d.ouro) and (not d.has("requer") or Jogo.tem_upgrade(d.requer))
	for m: String in d.materiais: pode = pode and Jogo.qtd(m) >= int(d.materiais[m])
	if not pode:
		Som.tocar("nao")
		return
	Jogo.ganhar_ouro(-int(d.ouro))
	for m: String in d.materiais: Jogo.tirar(m, int(d.materiais[m]))
	Jogo.d.upgrades.append(u)
	Som.tocar("conquista", 0.9)
	Jogo.upgrades_mudaram.emit()
	Jogo.avisar("%s pronta." % d.nome if str(d.nome).ends_with("a") else "%s." % d.nome, Color("#ffd98a"))
	Jogo.salvar()
	refazer()
