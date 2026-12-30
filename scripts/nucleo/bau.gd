class_name Bau
## O que está guardado em casa. Cada baú tem suas casas; material e frasco iguais empilham numa casa só.
## Fica em Jogo.d.baus, vai no save e nenhum goblin alcança.

const CASAS := 24
const GRUPOS := [["", "Tudo", "itens"], ["arma", "Armas", "espada"], ["corpo", "Armaduras", "armadura"], ["mat", "Materiais", "material"], ["frasco", "Frascos", "pocao"]]
const ORDENS := ["Tipo", "Raridade", "Nome"]

static func de(i: int) -> Dictionary:
	while Jogo.d.baus.size() <= i: Jogo.d.baus.append({"itens": [], "mat": {}, "frascos": {}, "partes": []})
	return Jogo.d.baus[i]

static func usadas(i: int) -> int:
	var b := de(i)
	return b.itens.size() + b.mat.size() + b.frascos.size() + b.partes.size()

static func grupo(f: Dictionary) -> String:
	if f.has("item"): return "arma" if Dados.tipos[f.item.tipo].espaco == "arma" or f.item.tipo == "flecha" else "corpo"
	return "frasco" if f.has("chave") else "mat"

static func _ficha_parte(p: Dictionary) -> Dictionary:
	var q := int(p.qualidade)
	return {"parte": p, "icone": "forjar", "nome": FabricaItem.nome_parte(p), "cor": Raridade.cor(q), "letra": Raridade.letra(q)}

## Fichas da bolsa (i < 0) ou de um baú, já filtradas, procuradas e em ordem.
static func fichas(i: int, g := "", busca := "", ordem := 0) -> Array:
	var b: Dictionary = de(i) if i >= 0 else {"itens": Jogo.d.itens, "mat": Jogo.d.materiais, "frascos": Jogo.d.consumiveis, "partes": Jogo.d.partes}
	var l: Array = b.itens.map(func(it: Dictionary) -> Dictionary: return Arte.ficha(it))
	for id: String in b.mat: l.append(Arte.ficha_material(id).merged({"qtd": int(b.mat[id])}, true))
	for k: String in b.frascos: l.append(Arte.ficha_frasco(k).merged({"qtd": int(b.frascos[k])} if i < 0 or Alquimia.gasta(k) else {"qtd": 1}, true))
	for p: Dictionary in b.partes: l.append(_ficha_parte(p))
	if i >= 0: for f: Dictionary in l: f["uso"] = false
	var q := _liso(busca)
	l = l.filter(func(f: Dictionary) -> bool: return (g == "" or grupo(f) == g) and (q == "" or _liso(f.nome).contains(q)))
	var peso := func(f: Dictionary) -> int: return ["arma", "corpo", "mat", "frasco"].find(grupo(f))
	var raro := func(f: Dictionary) -> int: return int(f.item.qualidade) * 100 + Raridade.nivel(f.item) if f.has("item") else int(f.parte.qualidade) * 100 if f.has("parte") else 0
	l.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		if ordem == 0 and peso.call(x) != peso.call(y): return peso.call(x) < peso.call(y)
		if ordem <= 1 and raro.call(x) != raro.call(y): return raro.call(x) > raro.call(y)
		if x.nome != y.nome: return str(x.nome).naturalnocasecmp_to(str(y.nome)) < 0
		return int(x.get("item", {}).get("uid", 0)) < int(y.get("item", {}).get("uid", 0)))
	return l

## Sem acento e em minúscula, para a busca achar "pocao" em "Poção".
static func _liso(t: String) -> String:
	t = t.strip_edges().to_lower()
	for q: Array in [["áàâã", "a"], ["éê", "e"], ["í", "i"], ["óôõ", "o"], ["ú", "u"], ["ç", "c"]]:
		for c: String in q[0]: t = t.replace(c, q[1])
	return t

static func cabe(i: int, f: Dictionary) -> bool:
	var b := de(i)
	if f.has("mat") and b.mat.has(f.mat) or f.has("chave") and b.frascos.has(f.chave): return true
	return usadas(i) < CASAS

## Põe n no baú. Devolve "" quando deu certo, ou o motivo.
static func guardar(i: int, f: Dictionary, n := 1) -> String:
	var b := de(i)
	if f.has("item"):
		var it := Jogo.item(f.item.uid)
		if it.is_empty(): return "Essa peça não está mais na bolsa."
		if it.get("origem", "") == "martelo_hefesto": return "O martelo de Hefesto dá um pulo para fora do baú. Ele não gosta de escuro."
		if Jogo.d.vitrine.any(func(e: Dictionary) -> bool: return int(e.get("item", -1)) == int(it.uid)): return "Essa está na vitrine. Tire de lá primeiro."
		if Vampiro.ativo() and Jogo.d.criativo.is_empty() and Jogo.equipado("anel") == it: return "O colar não abre. A corrente nem tem mais fecho."
	if not cabe(i, f): return "Não cabe mais nada. O baú arrotou."
	if f.has("item"):
		var it := Jogo.item(f.item.uid)
		b.itens.append(it)
		Jogo.remover_item(int(it.uid))
	elif f.has("parte"):
		var p := _achar(Jogo.d.partes, f.parte)
		if p < 0: return "Essa parte não está mais na bolsa."
		b.partes.append(Jogo.d.partes.pop_at(p))
	elif f.has("mat"):
		n = clampi(n, 0, Jogo.qtd(f.mat))
		if n < 1: return "Acabou."
		Jogo.tirar(f.mat, n)
		b.mat[f.mat] = int(b.mat.get(f.mat, 0)) + n
	else:
		n = clampi(n, 0, int(Jogo.d.consumiveis.get(f.chave, 0)))
		if n < 1: return "Acabou."
		_mexer(Jogo.d.consumiveis, f.chave, -n)
		_mexer(b.frascos, f.chave, n)
		if not Jogo.d.consumiveis.has(f.chave):
			for q: String in ["na_mao", "especial"]: if Jogo.d[q] == f.chave: Jogo.d[q] = ""
	return ""

static func retirar(i: int, f: Dictionary, n := 1) -> String:
	var b := de(i)
	if f.has("item"):
		for k in b.itens.size():
			if int(b.itens[k].uid) == int(f.item.uid):
				Jogo.d.itens.append(b.itens.pop_at(k))
				return ""
		return "Essa peça não está mais aqui."
	if f.has("parte"):
		var p := _achar(b.partes, f.parte)
		if p < 0: return "Essa parte não está mais aqui."
		Jogo.d.partes.append(b.partes.pop_at(p))
		return ""
	var de_onde: Dictionary = b.mat if f.has("mat") else b.frascos
	var c: String = f.mat if f.has("mat") else f.chave
	n = clampi(n, 0, int(de_onde.get(c, 0)))
	if n < 1: return "Acabou."
	_mexer(de_onde, c, -n)
	_mexer(Jogo.d.materiais if f.has("mat") else Jogo.d.consumiveis, c, n)
	return ""

## Guarda tudo que é material de uma vez. Devolve quantos entraram.
static func guardar_materiais(i: int) -> int:
	var t := 0
	for id: String in Jogo.d.materiais.keys():
		var n := Jogo.qtd(id)
		if guardar(i, {"mat": id}, n) == "": t += n
	return t

static func _achar(l: Array, p: Dictionary) -> int:
	for k in l.size(): if is_same(l[k], p): return k
	return l.find(p)

static func _mexer(d: Dictionary, k: String, n: int) -> void:
	d[k] = int(d.get(k, 0)) + n
	if d[k] <= 0: d.erase(k)
