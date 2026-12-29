class_name Encomendas
## Trabalho do ferreiro contratado: fila, tempo, matéria, sorte e entrega.
## Ele nunca faz peça lendária: isso continua sendo da bigorna do jogador.

enum {CAPRICHO, NORMAL, PRESSA}
const JEITOS := ["Com capricho", "No ritmo da casa", "Com pressa"]
const FILA_MAX := 4                ## por ferreiro
const TETO := 4                    ## melhor qualidade que um contratado alcança
const TURNO := [[6.0, 12.0], [13.0, 19.0]]
const CHANCE := [[], [0, 45, 45, 10, 0], [0, 18, 52, 28, 2], [0, 6, 36, 46, 12], [0, 0, 20, 50, 30]]
const DEFEITO := [0.0, 0.32, 0.20, 0.10, 0.05]
const RITMO := [0.0, 0.8, 1.0, 1.2, 1.45]
const SERVE := {
	"lamina": ["metal", "osso", "pedra", "cristal", "madeira"], "haste": ["metal", "osso", "pedra", "cristal", "madeira"],
	"municao": ["metal", "osso", "pedra", "madeira"], "impacto": ["metal", "pedra", "osso", "madeira"], "distancia": ["madeira", "osso", "metal"],
	"magica": ["gema", "cristal", "runa", "essencia", "osso", "madeira"], "defesa": ["madeira", "metal", "osso", "couro"],
	"armadura": ["couro", "metal", "osso", "fibra"], "calcado": ["couro", "fibra", "pena"], "acessorio": ["metal", "osso", "gema", "cristal"]}

# ---------------------------------------------------------------- quem
static func ficha(id: String) -> Dictionary: return Dados.npcs.contratados[id]

static func eh_ferreiro(id: String) -> bool: return Dados.npcs.contratados.has(id) and ficha(id).funcao == "ferreiro"

static func turma() -> Array[String]:
	var r: Array[String] = []
	for id: String in Jogo.d.contratados: if eh_ferreiro(id): r.append(id)
	return r

static func bigornas() -> int: return 2 if Jogo.tem_upgrade("quartos") else 1

static func liberado(id: String) -> bool: return float(Jogo.d.reputacao) >= float(ficha(id).get("fama", 0))

static func trabalhando(hora: float) -> bool:
	for t: Array in TURNO: if hora >= t[0] and hora < t[1]: return true
	return false

static func de_folga(id: String) -> bool: return int(Jogo.d.contratados[id].get("folga", 0)) == int(Jogo.d.dia)

static func dar_folga(id: String) -> void:
	var e: Dictionary = Jogo.d.contratados[id]
	if de_folga(id): return
	e.folga = int(Jogo.d.dia)
	e.humor = minf(1.0, float(e.humor) + 0.15)
	e.cansaco = maxf(0.0, float(e.get("cansaco", 0.0)) - 0.6)

# ---------------------------------------------------------------- o que cabe na mão dele
static func sabe(id: String) -> Array:
	var r: Array = ficha(id).sabe.duplicate()
	# Mestre aprende olhando: quem é nível 3 ou mais repete o que o jogador já fez.
	if int(ficha(id).nivel) >= 3:
		for t: String in Jogo.d.receitas: if not t in r: r.append(t)
	return r

static func servem(id: String, tipo: String) -> Array:
	var r := []
	for m: String in Jogo.d.materiais:
		if Dados.material(m).tipo in SERVE.get(Dados.tipos[tipo].grupo, []): r.append(m)
	return r

static func aguenta(id: String, mat: String) -> bool:
	return float(Dados.material(mat).dureza) <= 0.48 + 0.15 * int(ficha(id).nivel)

static func quantos(tipo: String, mat: String) -> int:
	var p: Dictionary = Dados.tipos[tipo].partes[0]
	var s := 0.0
	for w: float in p.perfil: s += w
	var precisa: float = s / p.perfil.size() * 2.0 * float(p.comp) * float(p.esp) * 1.3
	return clampi(ceili(precisa / Materiais.volume(Dados.material(mat))), 1, 12)

## "Do jeito da casa" ou igual a uma peça que o jogador já forjou.
static func modelos(tipo: String) -> Array:
	var r := [{}]
	for it: Dictionary in Jogo.d.itens:
		if it.tipo != tipo or it.has("origem") or it.has("feito_por"): continue
		var p: Dictionary = it.partes[FabricaItem.id_principal(tipo)]
		r.append({"nome": it.nome, "molde": p.molde, "feitio": str(p.get("feitio", ""))})
	return r

static func horas(id: String, tipo: String, jeito: int) -> float:
	var t: Dictionary = Dados.tipos[tipo]
	var base: float = 2.2 + float(quantos(tipo, "minerio_ferro")) * 0.55 + (0.8 if t.grupo in ["armadura", "defesa", "magica"] else 0.0)
	return snappedf(base * [1.45, 1.0, 0.62][jeito] / RITMO[int(ficha(id).nivel)], 0.1)

# ---------------------------------------------------------------- pedir
## Devolve "" se entrou na fila, ou a resposta do ferreiro.
static func pedir(id: String, tipo: String, mat: String, cabo: String, modelo: Dictionary, jeito: int) -> String:
	if fila(id).size() >= FILA_MAX: return "Minha fila já tem %d. Deixa eu respirar." % FILA_MAX
	if not aguenta(id, mat): return "%s? Isso quebra o meu braço antes de dobrar. Procura alguém melhor que eu." % Dados.material(mat).nome
	Jogo.d.encomendas.append({"n": Jogo.novo_uid(), "quem": id, "tipo": tipo, "mat": mat, "cabo": cabo, "modelo": modelo.duplicate(true), "jeito": jeito,
		"horas": horas(id, tipo, jeito), "feitas": 0.0, "pago": false})
	return ""

static func fila(id: String) -> Array:
	return Jogo.d.encomendas.filter(func(e: Dictionary) -> bool: return e.quem == id)

static func passar_na_frente(e: Dictionary) -> void:
	Jogo.d.encomendas.erase(e)
	Jogo.d.encomendas.push_front(e)

static func cancelar(e: Dictionary) -> void:
	Jogo.d.encomendas.erase(e)
	# Matéria que já foi ao fogo não volta inteira.
	if e.pago: Jogo.dar(e.mat, quantos(e.tipo, e.mat) / 2, true)

static func falta(e: Dictionary) -> String:
	if e.pago: return ""
	if Jogo.qtd(e.mat) < quantos(e.tipo, e.mat): return str(Dados.material(e.mat).nome)
	if e.cabo != "" and Jogo.qtd(e.cabo) < (1 + (quantos(e.tipo, e.mat) if e.cabo == e.mat else 0)): return str(Dados.material(e.cabo).nome)
	return ""

## A primeira da fila que tem matéria. As outras esperam sem travar o serviço.
static func atual(id: String) -> Dictionary:
	for e: Dictionary in fila(id): if falta(e) == "": return e
	return {}

# ---------------------------------------------------------------- tempo
## Anda até agora. Chamado a cada pouco e depois de dormir: as horas de trabalho no meio contam.
static func andar() -> void:
	var agora := int(Jogo.d.dia) * 24.0 + float(Jogo.d.hora)
	var de := float(Jogo.d.get("oficina_t", agora))
	Jogo.d.oficina_t = agora
	if agora <= de: return
	de = maxf(de, agora - 48.0)
	while de < agora - 0.0001:
		var passo := minf(0.25, agora - de)
		var h := fposmod(de, 24.0)
		if trabalhando(h):
			for id in turma(): if int(Jogo.d.contratados[id].get("folga", 0)) != int(de / 24.0): _bater(id, passo)
		de += passo

static func _bater(id: String, h: float) -> void:
	var c: Dictionary = Jogo.d.contratados[id]
	var e := atual(id)
	if e.is_empty():
		c.cansaco = maxf(0.0, float(c.get("cansaco", 0.0)) - h * 0.05)
		return
	if not e.pago:
		Jogo.tirar(e.mat, quantos(e.tipo, e.mat))
		if e.cabo != "": Jogo.tirar(e.cabo)
		e.pago = true
	c.cansaco = minf(1.0, float(c.get("cansaco", 0.0)) + h * [0.05, 0.06, 0.10][int(e.jeito)])
	if int(e.jeito) == PRESSA: c.humor = maxf(0.05, float(c.humor) - h * 0.012)
	e.feitas = float(e.feitas) + h * pique(id)
	if float(e.feitas) >= float(e.horas):
		Jogo.d.encomendas.erase(e)
		_terminar(id, e)

## Quanto rende agora: cansado e triste, bate devagar.
static func pique(id: String) -> float:
	var c: Dictionary = Jogo.d.contratados[id]
	var cans := float(c.get("cansaco", 0.0))
	return (0.7 + 0.4 * float(c.humor)) * (1.0 if cans < 0.6 else lerpf(1.0, 0.45, (cans - 0.6) / 0.4))

static func novo_dia() -> void:
	for id in turma():
		var c: Dictionary = Jogo.d.contratados[id]
		c.cansaco = maxf(0.0, float(c.get("cansaco", 0.0)) - 0.55)

# ---------------------------------------------------------------- sorte
static func jeito_bom(id: String, tipo: String, jeito: int) -> float:
	var c: Dictionary = Jogo.d.contratados.get(id, {"humor": 0.6, "dias": 0})
	var b: float = 0.35 if Dados.tipos[tipo].grupo in ficha(id).especial else 0.0
	b += [0.25, 0.0, -0.35][jeito] + clampf((float(c.humor) - 0.6) * 0.5, -0.3, 0.2)
	b -= maxf(0.0, float(c.get("cansaco", 0.0)) - 0.5) * 0.7
	return b + minf(float(c.get("dias", 0)) * 0.01, 0.15)

static func risco(id: String, tipo: String, jeito: int) -> float:
	var c: Dictionary = Jogo.d.contratados.get(id, {})
	var r: float = DEFEITO[int(ficha(id).nivel)] + [-0.08, 0.0, 0.14][jeito] + maxf(0.0, float(c.get("cansaco", 0.0)) - 0.4) * 0.3
	if Dados.tipos[tipo].grupo in ficha(id).especial: r -= 0.05
	return clampf(r, 0.02, 0.6)

static func sortear_qualidade(id: String, tipo: String, jeito: int) -> int:
	var tab: Array = CHANCE[int(ficha(id).nivel)]
	var r := Jogo.rng.randf() * 100.0
	var q := 1
	for i in tab.size():
		r -= float(tab[i])
		if r <= 0.0 and tab[i] > 0: q = i; break
	var b := jeito_bom(id, tipo, jeito)
	if Jogo.rng.randf() < absf(b): q += 1 if b > 0.0 else -1
	return clampi(q, 1, TETO)

static func fazer(id: String, e: Dictionary) -> Dictionary:
	var tipo: String = e.tipo
	var pid := FabricaItem.id_principal(tipo)
	var nv := int(ficha(id).nivel)
	var p := FabricaItem.parte_crua(tipo, pid, e.mat)
	p.qualidade = sortear_qualidade(id, tipo, int(e.jeito))
	p.molde = e.modelo.molde.duplicate(true) if e.modelo.has("molde") else FabricaItem.molde_ideal(tipo, pid)
	if str(e.modelo.get("feitio", "")) != "": p.feitio = e.modelo.feitio
	p.props.volume = Materiais.volume(Dados.material(e.mat)) * quantos(tipo, e.mat) / 1.3
	p.props.espessura = float(Dados.parte(tipo, pid).esp)
	p.props.fio = maxf(float(p.props.fio), 0.25 + 0.1 * nv)
	if Jogo.rng.randf() < risco(id, tipo, int(e.jeito)):
		var d := ["torta", "cega_rapido", "ponto_fraco", "trincada"]
		if float(p.props.instabilidade) > 0.25: d.append("instavel")
		p.defeitos = [d[Jogo.rng.randi() % d.size()]]
		p.qualidade = maxi(1, int(p.qualidade) - 1)
	var partes := {pid: p}
	if e.cabo != "":
		for x: Dictionary in Dados.tipos[tipo].partes:
			if x.classe == "contato":
				partes[x.id] = FabricaItem.parte_crua(tipo, x.id, e.cabo)
				partes[x.id].qualidade = clampi(nv, 1, 3)
	var it := FabricaItem.novo_item(tipo, partes)
	it.feito_por = id
	it.qualidade = mini(int(it.qualidade), TETO)
	return it

static func _terminar(id: String, e: Dictionary) -> void:
	var it := fazer(id, e)
	Jogo.d.entregas.append({"quem": id, "item": it, "dia": int(Jogo.d.dia)})
	Conquistas.contar("encomendas")
	Jogo.avisar("%s terminou: %s." % [apelido(id), it.nome], Color("#ffd98a"))
	Som.tocar("metal", 1.3, 0.6)

static func apelido(id: String) -> String: return str(ficha(id).nome).split(",")[0]

static func prontas(id: String) -> Array:
	return Jogo.d.entregas.filter(func(x: Dictionary) -> bool: return x.quem == id)

static func receber(x: Dictionary) -> Dictionary:
	Jogo.d.entregas.erase(x)
	Jogo.d.itens.append(x.item)
	return x.item

# ---------------------------------------------------------------- palavras
static func promessa(id: String, tipo: String, jeito: int) -> String:
	var tab: Array = CHANCE[int(ficha(id).nivel)]
	var m := 1
	for i in tab.size(): if tab[i] > tab[m]: m = i
	var b := jeito_bom(id, tipo, jeito)
	if b > 0.5: m = mini(TETO, m + 1)
	elif b < -0.4: m = maxi(1, m - 1)
	var r := risco(id, tipo, jeito) * 10.0
	return "Costuma sair %s. %s" % [str(Dados.qualidade(m).nome).to_lower(), "Defeito é raro." if r < 0.8 else "De cada dez, %s com defeito." % ("uma sai" if roundi(r) <= 1 else "%d saem" % roundi(r))]

static func fala(id: String) -> String:
	var c: Dictionary = Jogo.d.contratados[id]
	var f: Dictionary = ficha(id).falas
	var k := "livre"
	if not prontas(id).is_empty(): k = "pronto"
	elif de_folga(id): k = "folga"
	elif float(c.humor) < 0.35: k = "triste"
	elif float(c.get("cansaco", 0.0)) > 0.7: k = "cansado"
	elif not fila(id).is_empty(): k = "batendo" if not atual(id).is_empty() else "falta"
	var t: String = f[k]
	return t % falta(fila(id)[0]).to_lower() if k == "falta" else t

static func animo(id: String) -> String:
	var c: Dictionary = Jogo.d.contratados[id]
	var h := float(c.humor); var k := float(c.get("cansaco", 0.0))
	return "%s %s" % ["Contente." if h > 0.75 else "De bem com a vida." if h > 0.5 else "Calado demais." if h > 0.3 else "Olha para a porta mais do que devia.", "Braço descansado." if k < 0.35 else "Cansaço leve, braço firme." if k < 0.7 else "Braço pesado: rende menos e erra mais."]
