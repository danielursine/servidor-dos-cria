class_name Fama
## A forja tem nome, número próprio e fama dela, separada da honra de quem bate o martelo (Jogo.d.reputacao).
##
## O bloco d.forja é uma coisa inteira: dá para copiar, mandar ou visitar sem levar o resto do save.
##   id      número único da forja, sorteado uma vez e nunca trocado, nem quando muda o nome
##   nome    o que está entalhado na placa
##   dono    id do jogador que a fundou (d.jogador_id)
##   feitos  {id do jogador: {pecas, vendas, pedidos}}: quem fez o quê, já pensando em mais de uma pessoa na mesma forja
## Todo o jogo fala com a forja por atual(); se um dia ela puder ser a de um amigo, só essa função muda.

const LETRAS := 22
const VERSAO := 1

static func novo_id(tipo: String) -> String: return tipo + "_" + Crypto.new().generate_random_bytes(8).hex_encode()

static func nova(dono: String, nome := "") -> Dictionary:
	return {"id": novo_id("forja"), "versao": VERSAO, "nome": nome, "dono": dono, "fama": 0.0, "melhor": -1, "obra": {}, "feitos": {}}

static func atual() -> Dictionary: return Jogo.d.forja

## Save de antes da forja ter nome: ganha o bloco, e a fama que já existia vai para ela.
static func completar(d: Dictionary) -> void:
	if str(d.get("jogador_id", "")) == "": d.jogador_id = novo_id("jogador")
	var tem: Dictionary = d.get("forja", {})
	var f := nova(d.jogador_id, padrao(str(d.get("nome", "Aprendiz"))))
	if tem.is_empty(): f.fama = float(d.get("reputacao", 0.0))
	f.merge(tem, true)
	if str(f.id) == "": f.id = novo_id("forja")
	if str(f.nome).strip_edges() == "": f.nome = padrao(str(d.get("nome", "Aprendiz")))
	d.forja = f

static func padrao(dono: String) -> String: return limpar("Forja de " + dono)

## Uma linha só, sem espaço sobrando nem letra que a placa não tenha como entalhar.
static func limpar(t: String) -> String:
	var r := ""
	for c in t:
		if c.unicode_at(0) >= 32 and not c in "[]{}<>%\\": r += c
	while "  " in r: r = r.replace("  ", " ")
	return r.strip_edges().left(LETRAS).strip_edges()

static func nome() -> String: return str(atual().nome)

static func batizar(t: String) -> bool:
	var n := limpar(t)
	if n == "": return false
	if n == nome(): return true
	atual().nome = n
	Caderno.anotar("forja", "nome_" + n, "A placa agora diz: %s." % n, false)
	Jogo.forja_mudou.emit()
	return true

# ---------------------------------------------------------------- fama
static func valor() -> float: return float(atual().fama)

static func nivel_de(v: float) -> int:
	var n := 0
	for i in Dados.fama.niveis.size(): if v >= float(Dados.fama.niveis[i].min): n = i
	return n

static func nivel() -> int: return nivel_de(valor())
static func ficha(n := -1) -> Dictionary: return Dados.fama.niveis[nivel() if n < 0 else n]

## Quanto falta para o próximo nível, de 0 a 1. No último, cheio.
static func parte() -> float:
	var n := nivel(); var l: Array = Dados.fama.niveis
	return 1.0 if n + 1 >= l.size() else clampf((valor() - float(l[n].min)) / (float(l[n + 1].min) - float(l[n].min)), 0.0, 1.0)

static func ganhar(q: float) -> void:
	var antes := nivel()
	atual().fama = maxf(0.0, valor() + q)
	var agora := nivel()
	if agora == antes: return
	if agora > antes:
		Jogo.avisar("%s: %s." % [nome(), str(ficha().nome).to_lower()], Color("#ffd04a"))
		Caderno.anotar("forja", "fama_%d" % agora, "%s ficou %s. %s" % [nome(), str(ficha().nome).to_lower(), ficha().ganha])
		Som.tocar("ok")
	Jogo.forja_mudou.emit()

static func feito(qual: String) -> void:
	var f: Dictionary = atual().feitos
	var eu: Dictionary = f.get_or_add(str(Jogo.d.jogador_id), {})
	eu[qual] = int(eu.get(qual, 0)) + 1

static func quantos(qual: String) -> int:
	var s := 0
	for j: String in atual().feitos: s += int(atual().feitos[j].get(qual, 0))
	return s

## Peça pronta: a primeira de cada qualidade vale mais; depois, só trabalho bom espalha o nome.
static func peca(it: Dictionary) -> void:
	if it.get("contou", false) or it.get("origem", "") == "martelo_hefesto": return
	it.contou = true
	feito("pecas")
	var q := int(it.qualidade)
	var g := 0.15 * maxi(0, q - 2)
	if q > int(atual().melhor):
		g += 0.4 * q
		atual().melhor = q
		atual().obra = it.duplicate(true)
		Jogo.forja_mudou.emit()
	if g > 0.0: ganhar(g)

static func vendeu(justo: bool, it: Dictionary) -> void:
	feito("vendas")
	if justo: ganhar(0.2 + 0.05 * int(it.get("qualidade", 0)))

static func atendeu(q: float) -> void:
	feito("pedidos")
	ganhar(q)

# ---------------------------------------------------------------- quem fala dela
## Peso de cada freguês na estrada: com fama, o de bolsa curta aparece menos.
static func peso(c: Dictionary) -> float:
	return float(c.peso) * (1.0 if int(c.rep_min) > 0 else maxf(0.3, 1.0 - 0.15 * nivel()))

static func bolsa(c: Dictionary) -> float: return float(c.bolsa) * (1.0 + 0.06 * nivel())

static func _dizer(tabela: String, vez: int) -> String:
	var l: Array = Dados.fama[tabela][nivel()]
	return "" if l.is_empty() else com_nome(str(l[vez % l.size()]))

## Encaixa o nome na frase. "A Martelo Teimoso" soa errado: nome que não é feminino vira "a forja Martelo Teimoso".
static func com_nome(frase: String) -> String:
	var n := nome(); var p := n.get_slice(" ", 0).to_lower()
	var encaixa := p in ["forja", "bigorna", "brasa", "oficina", "casa", "ferraria", "fornalha", "tenda", "chama"]
	return frase % (n if encaixa else "forja " + n)

static func fala_vila(vez: int) -> String: return _dizer("vila", vez)
static func fala_cliente() -> String: return _dizer("cliente", randi())
