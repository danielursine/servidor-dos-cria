class_name Alquimia
## Mesmo princípio da forja: ingredientes têm propriedades, a mistura decide.

const MAX := 5

static func serve(mat_id: String) -> bool:
	return not Dados.material(mat_id).get("alquimia", {}).is_empty()

static func analisar(ids: Array) -> Dictionary:
	var eixos := {}
	for id: String in ids:
		var a: Dictionary = Dados.material(id).get("alquimia", {})
		for k: String in a:
			eixos[k] = float(eixos.get(k, 0.0)) + float(a[k])
	# Opostos se anulam, e a briga deixa a mistura volátil.
	for par: Array in Dados.alquimia.opostos:
		var x := float(eixos.get(par[0], 0.0))
		var y := float(eixos.get(par[1], 0.0))
		var briga := minf(x, y)
		if briga > 0.0:
			eixos[par[0]] = x - briga
			eixos[par[1]] = y - briga
			eixos["volatil"] = float(eixos.get("volatil", 0.0)) + briga * 0.6
	var soma := 0.0
	var melhor := ""
	var pico := 0.0
	for k: String in eixos:
		soma += eixos[k]
		if eixos[k] > pico:
			pico = eixos[k]
			melhor = k
	var pureza := pico / maxf(soma, 0.01)
	var res := "lodo"
	if pico >= 0.45 and pureza >= 0.42:
		for r: String in Dados.alquimia.resultados:
			if Dados.alquimia.resultados[r].eixo == melhor:
				res = r
	var pot := clampi(int(pico * pureza * 1.15 + 0.35), 1, 3)
	return {"resultado": res, "potencia": pot, "pureza": pureza, "eixos": eixos}

static func misturar(ids: Array) -> Dictionary:
	var a := analisar(ids)
	for id: String in ids:
		Jogo.tirar(id)
	var r: Dictionary = Dados.alquimia.resultados[a.resultado]
	var n := 2 if ids.size() >= 4 else 1
	Jogo.dar_consumivel(a.resultado, a.potencia, n)
	Evolucao.praticar("magia", 2.0)
	var nomes := {}
	for id: String in ids:
		nomes[Dados.material(id).curto] = int(nomes.get(Dados.material(id).curto, 0)) + 1
	var lista := PackedStringArray()
	for k: String in nomes: lista.append("%d %s" % [nomes[k], k])
	lista.sort()
	Caderno.anotar("alquimia", ",".join(lista), "%s = %s" % [" + ".join(lista), nome(a.resultado, a.potencia)])
	a.nome = r.nome
	a.quantidade = n
	return a

## O bumerangue volta para a mão; o resto se gasta.
static func gasta(chave: String) -> bool: return not Dados.alquimia.resultados[partir(chave)[0]].get("volta", false)

static func nome(id: String, pot: int) -> String:
	if Dados.alquimia.resultados[id].get("unico", false): return Dados.alquimia.resultados[id].nome
	return str(Dados.alquimia.resultados[id].nome) + ["", " I", " II", " III"][pot]

static func partir(chave: String) -> Array:
	var p := chave.split(":")
	return [p[0], int(p[1])]
