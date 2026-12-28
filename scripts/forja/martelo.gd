class_name Martelo
## O que cada martelo muda na forja. Sai do que ele é: peso, cabo e material da cabeça.

static func perfil(it: Dictionary) -> Dictionary:
	var r := {"nome": "Martelo emprestado", "ritmo": 1.0, "deforma": 0.9, "janela": 1.0, "precisao": 0.0, "tom": 0, "quica": false, "natureza": {}, "chance": 0.0}
	if it.is_empty(): return r
	r.nome = it.nome
	r.chance = float(it.get("forja_chance", 0.0))
	if it.get("origem", "") == "martelo_hefesto":
		r.deforma = 1.0; r.janela = 1.1; r.precisao = 0.25
		return r
	var a: Dictionary = it.atributos
	var cab: Dictionary = it.partes[FabricaItem.id_principal(it.tipo)].props
	var peso := float(a.peso)
	r.deforma = clampf(0.62 + peso * 0.5, 0.6, 1.6)
	r.ritmo = clampf(1.16 - (peso - 0.5) * 0.28, 0.8, 1.25)
	r.janela = clampf(0.82 + float(a.conforto) * 0.16 + float(cab.flex) * 0.45, 0.85, 1.5)
	r.precisao = clampf((1.1 - peso) * 0.35 + (float(a.conforto) - 0.6) * 0.4, 0.0, 0.6)
	r.quica = float(cab.flex) > 0.6
	# Cabeça de mercúrio canta em outro tom.
	if cab.materiais.has("minerio_mercurio"): r.tom = 2
	for n: String in cab.natureza:
		if float(cab.natureza[n]) >= 0.2: r.natureza[n] = float(cab.natureza[n]) * 0.3
	return r

## Em palavras, como tudo que o ferreiro sente na mão.
static func sentir(p: Dictionary) -> String:
	var l := PackedStringArray()
	if p.ritmo < 0.93: l.append("pesado, canta devagar")
	elif p.ritmo > 1.07: l.append("ligeiro")
	if p.deforma > 1.15: l.append("amassa muito")
	elif p.deforma < 0.85: l.append("amassa pouco")
	if p.janela > 1.15: l.append("perdoa a mão")
	if p.precisao > 0.3: l.append("cai onde se mira")
	if p.quica: l.append("quica")
	if p.tom != 0: l.append("muda a nota das batidas")
	for n: String in p.natureza: l.append("deixa %s na peça" % str(Dados.naturezas[n].nome).to_lower())
	return ", ".join(l)

static func disponiveis() -> Array:
	return Jogo.d.itens.filter(func(i: Dictionary) -> bool: return i.tipo == "martelo" and not FabricaItem.quebrado(i))

## O que está na mão; se não for martelo, o melhor da bolsa.
static func na_mao() -> Dictionary:
	var e := Jogo.equipado("arma")
	if not e.is_empty() and e.tipo == "martelo" and not FabricaItem.quebrado(e): return e
	var m := {}
	for it: Dictionary in disponiveis():
		if m.is_empty() or float(it.get("forja_chance", 0.0)) * int(it.get("forja_estrelas", 1)) > float(m.get("forja_chance", 0.0)) * int(m.get("forja_estrelas", 1)): m = it
	return m
