class_name Marcenaria
## Regras da mesa de madeira e do atalho de quem já aprendeu um projeto.
## À mão: a precisão do corte manda na qualidade e pode chegar à lendária.
## De memória: um dado de 20 lados decide, com teto na melhor peça que a mão já fez (e nunca lendária).

static func projetos() -> Dictionary: return Dados.marcenaria.projetos
static func tracos() -> Dictionary: return Dados.marcenaria.tracos

static func aceita(l: Array, mat: String) -> bool: return mat in l or str(Dados.material(mat).tipo) in l and not mat in ["corrente", "pe_coelho", "gosma"]

## Materiais da bolsa que servem numa parte e dão para a quantidade pedida.
static func servem(parte: Array) -> Array:
	var r: Array = []
	for m: String in Jogo.d.materiais: if aceita(parte[0], m) and Jogo.qtd(m) >= int(parte[1]): r.append(m)
	return r

static func chave(pr: Dictionary) -> String: return str(pr.get("feitio", pr.get("solta", "") + pr.get("tipo", "")))
static func conhece(pid: String) -> bool: return Jogo.d.get("projetos", {}).has(pid)

## O melhor que a mão já tirou deste projeto: é o teto do dado.
static func melhor(pid: String) -> int: return int(Jogo.d.get("projetos", {}).get(pid, {}).get("melhor", 0))

static func aprender(pid: String, nome: String, q: int, mats: Dictionary) -> void:
	if not Jogo.d.has("projetos"): Jogo.d.projetos = {}
	var velho: Dictionary = Jogo.d.projetos.get(pid, {})
	var novo := velho.is_empty()
	Jogo.d.projetos[pid] = {"melhor": maxi(q, int(velho.get("melhor", 0))), "mats": mats.duplicate(), "dia": int(velho.get("dia", Jogo.d.dia)), "nome": nome}
	if novo:
		Caderno.anotar("projeto", pid, "Projeto aprendido: %s. Da próxima vez dá para fazer de memória, no dado. À mão ainda sai melhor." % nome)
		Jogo.avisar("Projeto aprendido: %s" % nome, Color("#ffd98a"))

## Projeto montado a partir de uma receita da forja de ferro (espada, martelo, armadura...).
static func da_receita(tipo: String) -> Dictionary:
	var r: Dictionary = Jogo.d.receitas[tipo]
	var t: Dictionary = Dados.tipos[tipo]
	var tipos: Array = []
	for m: String in r.materiais:
		var tm := str(Dados.material(m).tipo)
		if not tipos.has(tm): tipos.append(tm)
	var vol := 0.0
	for m: String in r.materiais: vol = maxf(vol, Materiais.volume(Dados.material(m)))
	var partes := {FabricaItem.id_principal(tipo): [tipos, clampi(ceili(float(r.materia) / maxf(vol, 1.0)), 1, 8)]}
	for i in mini(3, t.partes.size()):
		var p: Dictionary = t.partes[i]
		if not partes.has(p.id): partes[p.id] = [["madeira", "couro", "pele", "fibra", "osso", "metal", "gema", "runa", "cristal"], 1, "opcional"]
	return {"nome": t.nome, "mesa": "ferro", "tipo": tipo, "partes": partes, "corte": [], "teto": int(r.melhor), "texto": Receitas.pagina(tipo)}

# ---------------------------------------------------------------- fazer
static func parte(tipo: String, pid: String, mat: String, qtd: int, q: int, molde := {}, defeitos: Array = [], feitio := "") -> Dictionary:
	var m := Dados.material(mat)
	var props := Materiais.misturar([[m, 1.0]])
	var trabalho := 0.85 + 0.07 * q
	for n: String in props.natureza: props.natureza[n] = float(props.natureza[n]) * trabalho
	props.merge({"materiais": {mat: float(qtd)}, "principal": mat, "volume": Materiais.volume(m) * qtd, "espessura": float(m.forma.esp), "fio": clampf(float(m.forma.ponta) * 0.6 + 0.08 * q, 0.0, 1.0)})
	var p := FabricaItem.nova_parte(tipo, pid, q, props, defeitos, molde if not molde.is_empty() else FabricaItem.molde_ideal(tipo, pid))
	if feitio != "": p.feitio = feitio
	return p

## Tira da bolsa e devolve se deu.
static func pagar(pr: Dictionary, mats: Dictionary) -> bool:
	var conta := {}
	for pid: String in mats: conta[mats[pid]] = int(conta.get(mats[pid], 0)) + int(pr.partes[pid][1])
	for m: String in conta: if Jogo.qtd(m) < conta[m]: return false
	for m: String in conta: Jogo.tirar(m, conta[m])
	return true

static func da_para(pr: Dictionary, mats: Dictionary) -> bool:
	var conta := {}
	for pid: String in pr.partes:
		if not mats.has(pid):
			if pr.partes[pid].size() < 3: return false
			continue
		conta[mats[pid]] = int(conta.get(mats[pid], 0)) + int(pr.partes[pid][1])
	for m: String in conta: if Jogo.qtd(m) < conta[m]: return false
	return true

## moldes: {parte: molde cortado}. Devolve item, parte solta ou {} (quando sai material).
static func montar(pr: Dictionary, mats: Dictionary, q: int, moldes := {}, defeitos: Array = [], traco := "") -> Dictionary:
	if pr.has("solta"):
		var solta := parte(pr.tipo, pr.solta, mats[pr.solta], int(pr.partes[pr.solta][1]), q, moldes.get(pr.solta, {}), defeitos)
		return {"parte": solta}
	var partes := {}
	var pp := FabricaItem.id_principal(pr.tipo)
	for pid: String in mats:
		var e_pp := pid == pp
		partes[pid] = parte(pr.tipo, pid, mats[pid], int(pr.partes[pid][1]), q if e_pp else clampi(q, 1, 4), moldes.get(pid, {}), defeitos if e_pp else [], str(pr.get("feitio", "")) if e_pp else "")
	var it := FabricaItem.novo_item(pr.tipo, partes)
	if traco != "":
		it.traco = traco
		FabricaItem.recalcular(it)
	return {"item": it}

static func guardar(r: Dictionary) -> void:
	if r.has("item"): Jogo.d.itens.append(r.item); TelaForja.registrar(r.item); Jogo.equipamento_mudou.emit()
	elif r.has("parte"): Jogo.d.partes.append(r.parte)

static func sorte() -> float: return FabricaItem.efeito(Jogo.equipado("anel"), "sorte")

## Precisão do corte (0 a 1) vira qualidade.
static func qualidade_da_mao(precisao: float) -> int:
	return clampi(int(precisao * 4.2 + Evolucao.nivel("forja") * 0.8 + 0.35 + sorte() * 0.25), 1, 5)

# ---------------------------------------------------------------- dado
static func bonus(mats: Dictionary) -> Array:
	var r: Array = [["prática", int(round(Evolucao.nivel("forja") * 5.0))]]
	var v := 0.0
	for p: String in mats: v = maxf(v, float(Dados.material(mats[p]).valor))
	r.append(["material", 0 if v < 10.0 else 1 if v < 30.0 else 2 if v < 60.0 else 3])
	if Jogo.d.contratados.has("dora") or Jogo.d.contratados.has("tales") or Jogo.d.contratados.has("ismene"): r.append(["ajuda do ferreiro", 2])
	if sorte() > 0.0: r.append(["sorte", 2])
	return r.filter(func(x: Array) -> bool: return x[1] != 0)

## {dado, total, q, defeito, traco}
static func rolar(teto: int, mats: Dictionary, dado := 0) -> Dictionary:
	if dado == 0: dado = Jogo.rng.randi_range(1, 20)
	var soma := dado
	for b: Array in bonus(mats): soma += int(b[1])
	var q := 1 if soma <= 5 else 2 if soma <= 12 else 3 if soma <= 19 else 4
	q = clampi(q, 1, clampi(teto, 2, 4))
	var r := {"dado": dado, "total": soma, "q": q, "defeito": "", "traco": ""}
	if dado == 1: r.q = 1
	if dado <= 3: r.defeito = ["torta", "ponto_fraco", "vazada"].pick_random()
	elif dado >= 17 or dado >= 14 and sorte() > 0.0: r.traco = tracos().keys().pick_random()
	if dado == 20: r.q = clampi(teto, 2, 4)
	return r
