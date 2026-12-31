class_name FabricaItem
## Monta partes em itens e calcula o que eles fazem a partir das propriedades.
## Regras por PAPEL da parte (principal, ligação, contato, núcleo), nunca por par de materiais.

static func nova_parte(tipo: String, parte: String, q: int, props: Dictionary, defeitos: Array, molde: Dictionary) -> Dictionary:
	return {"uid": Jogo.novo_uid(), "tipo": tipo, "parte": parte, "qualidade": q, "props": props, "defeitos": defeitos, "molde": molde}

## Prender material cru direto na peça: funciona, mas é improviso.
static func parte_crua(tipo: String, parte: String, mat_id: String) -> Dictionary:
	var m := Dados.material(mat_id)
	var def := Dados.parte(tipo, parte)
	var props := Materiais.misturar([[m, 1.0]])
	# Pedra, gema e essência já nascem prontas; o resto perde por não ter sido trabalhado.
	var pronto: bool = m.tipo in ["gema", "runa", "essencia", "cristal"]
	if not pronto:
		for n: String in props.natureza:
			props.natureza[n] = float(props.natureza[n]) * 0.8
	props.merge({"materiais": {mat_id: 1.0}, "principal": mat_id, "volume": Materiais.volume(m), "espessura": float(m.forma.esp), "fio": float(m.forma.ponta) * 0.6})
	var molde := {"w": [], "c": [], "comp": float(def.comp)}
	for i in 9:
		var t := i / 8.0
		var p: Array = def.perfil
		molde.w.append(minf(float(p[int(t * (p.size() - 1))]) * 1.1, maxf(Materiais.meia_largura(m, t), 0.3)))
		molde.c.append(0.0)
	return nova_parte(tipo, parte, 2 if pronto else 1, props, [], molde)

static func novo_item(tipo: String, partes: Dictionary) -> Dictionary:
	var it := {"uid": Jogo.novo_uid(), "tipo": tipo, "partes": partes, "encantos": [], "maldito": false, "desgaste": 0.0}
	if Dados.tipos[tipo].has("unidades"):
		it.municao = int(Dados.tipos[tipo].unidades)
	recalcular(it)
	return it

static func inicial(id: String, cfg: Dictionary) -> Dictionary:
	var partes := {}
	for p: String in cfg.materiais:
		var pt := parte_crua(cfg.tipo, p, cfg.materiais[p])
		pt.qualidade = int(cfg.qualidade)
		pt.molde = molde_ideal(cfg.tipo, p)
		partes[p] = pt
	var it := novo_item(cfg.tipo, partes)
	it.origem = id
	recalcular(it)
	return it

static func molde_ideal(tipo: String, parte: String) -> Dictionary:
	var def := Dados.parte(tipo, parte)
	var w := []
	var c := []
	for i in 17:
		var f: float = i / 16.0 * (def.perfil.size() - 1)
		var k := mini(int(f), def.perfil.size() - 2)
		w.append(lerpf(def.perfil[k], def.perfil[k + 1], f - k))
		c.append((sin(PI * i / 16.0) - 0.6) * float(def.curva) * float(def.comp))
	return {"w": w, "c": c, "comp": float(def.comp)}

static func id_principal(tipo: String) -> String:
	return Dados.tipos[tipo].partes[0].id

static func partes_liberadas() -> int:
	return 4 if Jogo.efeito_forja("quarta_parte") > 0 else 3

# ------------------------------------------------------------------ cálculo
static func recalcular(it: Dictionary) -> void:
	var t: Dictionary = Dados.tipos[it.tipo]
	var pr: Dictionary = it.partes[id_principal(it.tipo)]
	var porc := {}     # classe -> parte
	for d: Dictionary in t.partes:
		if it.partes.has(d.id):
			porc[d.classe] = it.partes[d.id]
	var q := int(pr.qualidade)
	# As outras partes puxam a qualidade um pouco para baixo ou para cima.
	var soma := 0.0
	var n := 0
	for c: String in porc:
		if c != "principal":
			soma += int(porc[c].qualidade) - q
			n += 1
	if n > 0:
		q = clampi(q + int(round(soma / n * 0.34)), 1, 5)
		if int(pr.qualidade) == 5 and pr.has("tempera"): q = 5      # lâmina lendária não vira épica por causa do cabo
	it.qualidade = q
	var ql := Dados.qualidade(q)
	var mult: float = ql.mult
	var p: Dictionary = pr.props
	var defs: Array = []
	for id: String in it.partes:
		for x: String in it.partes[id].defeitos:
			if not defs.has(x):
				defs.append(x)
	# Natureza total e atrito entre partes
	var total := {}
	for id: String in it.partes:
		Materiais.somar_natureza(total, it.partes[id].props.natureza)
	for e: String in it.encantos:
		Materiais.somar_natureza(total, Dados.material(e).natureza, 0.8)
	var tensao := Materiais.tensao(total)
	var instab := tensao * 0.7
	for id: String in it.partes:
		instab += float(it.partes[id].props.instabilidade) / it.partes.size()
	if instab > 0.34 and not defs.has("instavel"):
		defs.append("instavel")
	it.defeitos = defs
	it.instabilidade = instab
	it.tensao = tensao
	var s := {}
	var contato: Dictionary = porc.get("contato", {})
	var ligacao: Dictionary = porc.get("ligacao", {})
	var peso := 0.0
	for id: String in it.partes:
		var d := Dados.parte(it.tipo, id)
		var ideal := float(d.comp) * _media(d.perfil) * 2.0 * float(d.esp)
		peso += float(it.partes[id].props.peso) * clampf(float(it.partes[id].props.volume) / maxf(ideal, 1.0), 0.5, 1.8) * (1.0 if d.classe == "principal" else 0.35)
	s.peso = snappedf(peso, 0.01)
	# Conforto: a parte de contato decide. Sem ela, segurar o metal cru atrapalha.
	var conforto := 0.62
	if not contato.is_empty():
		var cp: Dictionary = contato.props
		conforto = clampf(0.62 + float(cp.flex) * 0.28 + float(cp.resistencia) * 0.22 + int(contato.qualidade) * 0.05 - float(cp.peso) * 0.12, 0.5, 1.3)
	s.conforto = conforto
	var dano_def := 1.0
	var dur_def := 1.0
	var desvio := 0.0
	var revide := 0.0
	for x: String in defs:
		var df: Dictionary = Dados.forja.defeitos[x]
		dano_def *= float(df.get("dano", 1.0))
		dur_def *= float(df.get("dur", 1.0))
		desvio += float(df.get("desvio", 0.0))
		revide += float(df.get("revide", 0.0))
	if t.has("dano"):
		var corta: bool = t.grupo in ["lamina", "haste", "municao"]
		var forca := float(p.dureza) * 0.75 + float(p.fio) * 0.45 if corta else float(p.dureza) * 0.45 + float(p.peso) * 0.7
		if t.grupo == "distancia":
			forca = float(p.flex) * 0.7 + float(p.resistencia) * 0.6
		elif t.grupo == "magica":
			forca = 0.3 + float(p.dureza) * 0.5
		s.dano = snappedf(float(t.dano) * (0.45 + forca) * mult * dano_def, 0.1)
		if it.get("origem", "") == "martelo_hefesto":
			s.dano = float(Dados.forja.inicial.martelo_hefesto.dano)
		elif Dados.forja.inicial.get(it.get("origem", ""), {}).has("dano"):
			s.dano = float(Dados.forja.inicial[it.origem].dano)
		s.vel = snappedf(float(t.vel) * clampf(0.72 + conforto * 0.36 - (peso - 0.7) * 0.22, 0.6, 1.5), 0.01)
	# Têmpera: banho rápido endurece e morde mais; devagar fica flexível, ligeira e boa de segurar.
	var tp := float(pr.get("tempera", 0.0))
	if tp != 0.0 and s.has("dano"):
		s.dano = snappedf(float(s.dano) * (1.0 + maxf(tp, 0.0) * 0.14 - maxf(-tp, 0.0) * 0.07), 0.1)
		s.vel = snappedf(float(s.vel) * (1.0 + maxf(-tp, 0.0) * 0.10 - maxf(tp, 0.0) * 0.03), 0.01)
		s.conforto = clampf(float(s.conforto) + maxf(-tp, 0.0) * 0.10, 0.5, 1.4)
	var ft: Dictionary = Dados.forja.feitios.get(str(pr.get("feitio", "")), {})
	if not ft.is_empty() and s.has("dano"):
		s.dano = snappedf(float(s.dano) * float(ft.dano), 0.1)
		s.vel = snappedf(float(s.vel) * float(ft.vel), 0.01)
	if t.has("defesa"):
		var cobre := float(p.dureza) * 0.6 + float(p.resistencia) * 0.7
		if it.partes.has("reforco"):          # metal na ponta e na canela da bota
			var rp: Dictionary = it.partes.reforco.props
			cobre += (float(rp.dureza) * 0.6 + float(rp.resistencia) * 0.7) * 0.7 * float(Dados.qualidade(int(it.partes.reforco.qualidade)).mult)
		s.defesa = snappedf(float(t.defesa) * (0.35 + cobre) * mult * dano_def, 0.1)
	if not contato.is_empty() and t.grupo in ["armadura", "calcado"]:
		s.agilidade = snappedf(clampf(1.12 - peso * 0.22 + (conforto - 0.9) * 0.2, 0.7, 1.15), 0.01)
	var lig := 0.55
	if not ligacao.is_empty():
		lig = 0.6 + float(ligacao.props.resistencia) * 0.8 + int(ligacao.qualidade) * 0.08
	s.durabilidade = roundf(120.0 * (0.4 + float(p.resistencia)) * lig * mult * dur_def)
	s.conducao = snappedf(float(p.condutividade) * mult, 0.01)
	s.desvio = desvio
	s.revide = revide + (0.10 if it.maldito else 0.0)
	var tr: Dictionary = Dados.marcenaria.tracos.get(it.get("traco", ""), {})
	for c: String in {"dano": "dano", "vel": "vel", "defesa": "defesa", "dur": "durabilidade"}:
		var campo: String = {"dur": "durabilidade"}.get(c, c)
		if tr.has(c) and s.has(campo): s[campo] = snappedf(float(s[campo]) * float(tr[c]), 0.01)
	it.atributos = s
	it.efeitos = _efeitos(it, t, porc, total)
	it.slots = int(ql.slots)
	_forja_bonus(it, t, q)
	it.nome = _nome(it, t, pr, total)
	it.cor = p.cor
	if it.has("lenda"): Lendas.vestir(it)
	ArmaViva.aplicar(it)

static func _media(a: Array) -> float:
	var s := 0.0
	for x: float in a: s += x
	return s / a.size()

static func _forja_bonus(it: Dictionary, t: Dictionary, q: int) -> void:
	it.erase("forja_chance")
	if it.get("origem", "") == "martelo_hefesto":
		it.forja_chance = float(Dados.forja.inicial.martelo_hefesto.forja_chance)
		it.forja_estrelas = int(Dados.forja.inicial.martelo_hefesto.forja_estrelas)
	elif t.get("forja", false):
		it.forja_chance = 0.05 * q + float(it.atributos.conforto) * 0.05
		it.forja_estrelas = 1

## O que cada papel faz com a natureza que carrega. [{id, forca, texto}]
static func _efeitos(it: Dictionary, t: Dictionary, porc: Dictionary, total: Dictionary) -> Array:
	var r: Array = []
	var arma: bool = t.espaco in ["arma", "municao"]
	var dom := ""
	for c: String in porc:
		var pr: Dictionary = porc[c].props
		if str(pr.get("dom", "")) != "":
			dom = pr.dom
		for n: String in pr.natureza:
			# Materiais afins em outras partes amplificam.
			var forca := float(pr.natureza[n]) * (1.0 + maxf(0.0, float(total[n]) - float(pr.natureza[n])) * 0.35)
			if forca < 0.15:
				continue
			var nn: String = Dados.naturezas[n].nome
			match c:
				"principal":
					if arma: _por(r, "golpe", n, forca, "O golpe %s." % _verbo_golpe(n))
					elif t.grupo == "calcado" and n == "vento": pass
					else:
						_por(r, "resiste", n, forca, "Protege contra %s." % nn)
				"ligacao":
					if arma: _por(r, "revida", n, forca, "Revida %s em quem acerta o bloqueio." % nn)
					elif t.grupo == "acessorio": _por(r, "aura", n, forca, "Deixa um rastro de %s nos seus golpes." % nn)
					else: _por(r, "revida", n, forca, "Revida %s em quem encosta." % nn)
				"nucleo":
					if arma: _por(r, "acumula", n, forca, "Guarda %s: cada acerto acumula mais." % nn)
					else: _por(r, "aura", n, forca, "Deixa um rastro de %s nos seus golpes." % nn)
				"contato":
					if n in ["fogo", "gelo", "veneno", "demoniaco"] and forca > 0.3:
						_por(r, "fere_dono", n, forca, "O contato com %s machuca quem usa." % nn)
					else: _por(r, "resiste", n, forca, "Acostuma o corpo a %s." % nn)
	for e: String in it.encantos:
		var m := Dados.material(e)
		if m.has("dom"): dom = m.dom
		for n: String in m.natureza:
			_por(r, "golpe" if arma else "resiste", n, float(m.natureza[n]), "%s: %s." % [m.nome, Dados.naturezas[n].verbo])
	var vento := float(total.get("vento", 0.0))
	if t.grupo == "calcado" and vento >= 0.35:
		_por(r, "voar", "vento", clampf(vento, 0.35, 1.6), "Os pés esquecem o chão: segure o pulo no ar.")
	if it.tipo in ["adaga", "lanca"] and vento >= 0.3:
		_por(r, "arremesso", "vento", vento, "Arremessada, volta sozinha para a mão.")
	var pp: Dictionary = porc.principal.props
	if t.grupo in ["armadura", "defesa"] and float(pp.fio) > 0.32 and float(pp.dureza) > 0.5:
		_por(r, "espinhos", "", float(pp.fio), "Espinhos: quem encosta se corta.")
	if dom == "hermes" and t.get("magico", false) and it.tipo == "cajado":
		_por(r, "caduceu", "sono", 1.0, "Duas serpentes enroladas olham para o mesmo lado.")
	elif dom == "hermes":
		_por(r, "negociar", "", 1.0, "As palavras saem mais doces na hora do preço.")
	# Dente de morcego em lâmina, ponta ou núcleo: a peça bebe. O texto só explica depois de provado.
	if arma and it.tipo in SEDENTAS:
		var sede := 0.6 if it.encantos.has("dente_morcego") else 0.0
		for c: String in porc:
			sede += float(porc[c].props.get("materiais", {}).get("dente_morcego", 0.0)) * float({"principal": 1.0, "nucleo": 0.8, "ligacao": 0.6}.get(c, 0.3))
		if sede > 0.12: _por(r, "vampiro", "", minf(1.2, sede * (0.7 + 0.1 * int(it.qualidade))), "Parece que tem sede. De quê, só batendo para saber.")
	if dom == "venus":
		if arma: _por(r, "amizade", "", 1.0, "Bicho de Vênus tocado por ela vira amigo por um tempo. Nos de Ares, dói mais.")
		else: _por(r, "coracao", "", 1.0, "Quando um bicho ataca, bate feito coração e cura um pouco.")
	if dom == "sorte" and t.grupo == "acessorio": _por(r, "sorte", "", 1.0, "Sorte: +20% de desvio, +20% de acerto, mais quedas e mão melhor na forja.")
	# Colar com presa e sangue de morcego juntos: a peça usa quem a usa.
	if t.grupo == "acessorio" and dom == "vampiro":
		var tem := {}
		for c: String in porc: tem.merge(porc[c].props.get("materiais", {}))
		if tem.has("dente_morcego") and tem.has("sangue_morcego"): _por(r, "vampirico", "", 1.0, "Transforma quem usa. De noite: mais veloz, mais forte, vira morcego. De dia: o Sol queima. Não sai mais do pescoço.")
	if t.grupo == "acessorio":
		var fio := {}
		for c: String in porc: fio.merge(porc[c].props.get("materiais", {}))
		if fio.has("presa_aranha") and fio.has("seda_aranha"):
			_por(r, "resiste", "veneno", 1.8, "Veneno não pega."); _por(r, "resiste", "teia", 1.8, "Teia escorrega sem grudar.")
	if t.grupo == "municao" and str(pp.principal) == "gosma": _por(r, "gruda", "", 1.0, "Onde bate, gruda: quem pisa anda devagar.")
	if it.maldito:
		_por(r, "maldicao", "", 1.0, "Amaldiçoado: bate mais forte, mas cobra em sangue.")
	return r

const SEDENTAS := ["adaga", "espada_curta", "espada", "espadao", "lanca", "cajado", "orbe", "flecha"]

static func _por(r: Array, id: String, nat: String, forca: float, texto: String) -> void:
	for e: Dictionary in r:
		if e.id == id and e.nat == nat:
			e.forca = float(e.forca) + forca * 0.6
			return
	r.append({"id": id, "nat": nat, "forca": snappedf(forca, 0.01), "texto": texto})

static func _verbo_golpe(n: String) -> String:
	return {"fogo": "queima", "gelo": "congela", "veneno": "envenena", "sagrado": "purifica", "demoniaco": "bebe sangue",
		"eletrico": "atordoa", "vento": "arremessa longe", "peso": "esmaga", "sono": "adormece"}.get(n, "marca")

const FOLEGO_SEDE := 1.4      ## segundos entre dois goles
## O máximo que a peça bebe de uma vez.
static func gole(it: Dictionary) -> float: return 2.0 + 5.0 * efeito(it, "vampiro")

static func efeito(it: Dictionary, id: String, nat := "") -> float:
	var s := 0.0
	for e: Dictionary in it.get("efeitos", []):
		if e.id == id and (nat == "" or e.nat == nat):
			s += float(e.forca)
	return s

## Naturezas que o golpe aplica.
static func naturezas_golpe(it: Dictionary) -> Dictionary:
	var r := {}
	for e: Dictionary in it.get("efeitos", []):
		if e.id == "golpe":
			r[e.nat] = float(r.get(e.nat, 0.0)) + float(e.forca)
	return r

# ------------------------------------------------------------------ nome
static func _nome(it: Dictionary, t: Dictionary, pr: Dictionary, total: Dictionary) -> String:
	it.identidade = ""
	if it.has("origem") and Dados.forja.inicial[it.origem].has("nome"):
		return Dados.forja.inicial[it.origem].nome
	var fem: bool = str(t.g).begins_with("f")
	var plural: bool = str(t.g).ends_with("p")
	var base: String = t.nome
	var ft := str(pr.get("feitio", ""))
	if ft != "":
		base = Dados.forja.feitios[ft].nome
		fem = Dados.forja.feitios[ft].g == "f"
	for ident: Dictionary in Dados.forja.identidades:
		if _combina(it, ident, total):
			base = ident.nome
			it.identidade = ident.id
			break
	var nome := base
	if not pr.defeitos.is_empty() and it.identidade != "cetro_hermes":
		var adj: String = Dados.forja.defeitos[pr.defeitos[0]].nome[1 if fem else 0]
		nome += " " + (_no_plural(adj) if plural or it.identidade == "adagas_voadoras" else adj)
	if it.identidade in ["sandalias_aladas", "cetro_hermes"]:
		return nome + ("" if int(it.qualidade) < 5 else ", a Lenda" if fem else ", o Lendário")
	var m := Dados.material(pr.props.principal)
	nome += " de " + str(m.curto)
	if it.partes.has("reforco"): nome += " e " + str(Dados.material(it.partes.reforco.props.principal).curto)
	var dom := Materiais.dominante(pr.props.natureza, 0.22)
	if dom != "":
		var nd: Dictionary = Dados.naturezas[dom]
		nome += " " + str(nd.adj[1 if m.g == "f" else 0])
		if t.espaco == "arma":
			nome += " " + str(nd.verbo)
	if pr.get("estranha", false): nome += " Sem Igual"
	if it.maldito:
		nome += ", Maldita" if fem else ", Maldito"
	return nome

static func _no_plural(a: String) -> String:
	return a.left(-2) + "eis" if a.ends_with("il") or a.ends_with("el") else a + "s"

static func _combina(it: Dictionary, ident: Dictionary, total: Dictionary) -> bool:
	if ident.tipo != it.tipo:
		return false
	for n: String in ident.get("natureza", {}):
		if float(total.get(n, 0.0)) < float(ident.natureza[n]):
			return false
	for p: String in ident.get("material", {}):
		if not it.partes.has(p) or it.partes[p].props.principal != ident.material[p]:
			return false
	if ident.has("dom_ou_material"):
		var achou := false
		for p: String in it.partes:
			achou = achou or it.partes[p].props.materiais.has(ident.dom_ou_material)
		if not achou: return false
	if ident.has("dom"):
		for p: String in it.partes:
			if it.partes[p].props.get("dom", "") == ident.dom:
				return true
		return it.encantos.any(func(e: String) -> bool: return Dados.material(e).get("dom", "") == ident.dom)
	return true

# ------------------------------------------------------------------ valor, uso
static func valor(it: Dictionary) -> int:
	var v := 8.0
	for id: String in it.partes:
		var mats: Dictionary = it.partes[id].props.materiais
		var peca := 0.0
		for m: String in mats:
			peca += float(Dados.material(m).valor) * float(mats[m])
		v += peca * (2.4 if id == id_principal(it.tipo) else 0.8)
	v += float(it.atributos.get("dano", 0.0)) * 1.4 + float(it.atributos.get("defesa", 0.0)) * 1.6
	v *= float(Dados.qualidade(it.qualidade).preco)
	for e: Dictionary in it.efeitos:
		v *= 0.9 if e.id in ["fere_dono", "maldicao"] else 1.0 + 0.14 * minf(e.forca, 1.5)
	v *= pow(0.8, it.defeitos.size())
	v *= float(Dados.marcenaria.tracos.get(it.get("traco", ""), {}).get("valor", 1.0))
	v *= 1.0 - 0.5 * desgaste(it)
	return maxi(1, int(v))

static func desgaste(it: Dictionary) -> float:
	return clampf(float(it.desgaste) / maxf(float(it.atributos.durabilidade), 1.0), 0.0, 1.0)

## Usar gasta. Devolve true no momento em que quebra.
static func gastar(it: Dictionary, quanto: float) -> bool:
	if it.is_empty() or it.has("origem"):
		return false
	var antes := desgaste(it)
	it.desgaste = float(it.desgaste) + quanto
	return antes < 1.0 and desgaste(it) >= 1.0

static func quebrado(it: Dictionary) -> bool:
	return not it.is_empty() and not it.has("origem") and desgaste(it) >= 1.0

## Troca uma parte. Devolve a antiga (ou {}).
static func trocar_parte(it: Dictionary, parte: Dictionary) -> Dictionary:
	var velha: Dictionary = it.partes.get(parte.parte, {})
	it.partes[parte.parte] = parte
	it.desgaste = float(it.desgaste) * 0.35; it.erase("remendos")
	it.erase("origem")
	recalcular(it)
	return velha

static func nome_parte(p: Dictionary) -> String:
	return "%s de %s (%s)" % [Dados.parte(p.tipo, p.parte).nome, Dados.material(p.props.principal).curto, Dados.tipos[p.tipo].nome]

static func descrever(it: Dictionary) -> String:
	var l := PackedStringArray()
	var a: Dictionary = it.atributos
	l.append(str(Dados.qualidade(it.qualidade).nome))
	var n := PackedStringArray()
	if a.has("dano"): n.append("Dano %s" % ArmaViva._n(a.dano))
	if a.has("vel"): n.append("Ritmo %s" % ("ligeiro" if a.vel > 1.15 else "firme" if a.vel > 0.8 else "arrastado"))
	if a.has("defesa"): n.append("Defesa %s" % ArmaViva._n(a.defesa))
	n.append("peso %s, %s" % [str(snappedf(a.peso, 0.01)).replace(".", ","), "pesa muito" if a.peso > 1.1 else "leve" if a.peso < 0.45 else "justo"])
	if it.has("municao"): n.append("%d flechas" % int(it.municao))
	l.append(", ".join(n))
	l.append_array(ArmaViva.linhas(it))
	var tp := float(it.partes[id_principal(it.tipo)].get("tempera", 0.0))
	if absf(tp) > 0.15 and a.has("dano"): l.append("• Têmpera rápida: dura, morde mais." if tp > 0.0 else "• Têmpera devagar: flexível, ligeira e boa de segurar.")
	for e: Dictionary in it.efeitos:
		if e.id == "vampiro" and Caderno.conhece("forja", "vampirismo"): l.append("• Vampirismo: um golpe devolve até %d de vida, uma vez a cada %s s." % [roundi(gole(it)), str(FOLEGO_SEDE).replace(".", ",")])
		elif e.id == "golpe" and ArmaViva.GRAUS.has(e.nat): l.append("• " + ArmaViva.linha_efeito(it, e))
		else: l.append("• " + str(e.texto))
	if it.has("traco"): l.append("★ %s: %s" % [Dados.marcenaria.tracos[it.traco].nome, Dados.marcenaria.tracos[it.traco].texto])
	for d: String in it.defeitos: l.append("✕ " + str(Dados.forja.defeitos[d].texto))
	if ArmaViva.estado(it) != "": l.append(ArmaViva.estado(it))
	if quebrado(it): l.append("✕ Quebrado. Remende na bancada ou troque a parte.")
	elif desgaste(it) > 0.6: l.append("Está gasto.")
	l.append_array(ArmaViva.linhas_encaixe(it))
	return "\n".join(l)
