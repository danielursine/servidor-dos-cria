class_name ArmaViva
## A arma que cresce com quem usa: sobe de nível batendo, refina na bancada, gasta, leva remendo e estraga se ninguém cuida.
## Tudo que é novo no item é chave opcional (uso, refino, remendos, duende): save antigo abre igual, no nível 1.

const NIVEL_MAX := 10
const REFINO_MAX := 5
const REMENDOS_MAX := 4
const ABRE_ENCAIXE := [3, 7]              ## níveis que abrem mais um encaixe
const CHANCE := [1.0, 0.9, 0.8, 0.68, 0.55]
const ROMANO := ["", "I", "II", "III"]
## O que a peça encaixada faz além da natureza que o material já carrega.
const SIGILOS := {
	"pedra": {"golpe": {"peso": 0.35}, "dur": 0.15, "texto": "pesa no golpe e aguenta mais"},
	"cristal": {"amplia": 0.25, "texto": "aumenta a força de todo efeito"},
	"olho_hipnotico": {"critico": 0.08, "texto": "acha o ponto fraco"},
	"pena_pomba": {"vel": 0.05, "equilibrio": 7.0, "texto": "alivia a mão"},
	"pena_dodo": {"vel": 0.04, "equilibrio": 9.0, "texto": "alivia a mão"},
	"pena_mensageira": {"vel": 0.08, "equilibrio": 6.0, "texto": "apressa o golpe"},
	"minerio_mercurio": {"golpe": {"peso": 0.4}, "equilibrio": 5.0, "texto": "o metal corre para a ponta na hora da batida"},
	"gosma": {"golpe": {"gosma": 0.5}, "texto": "gruda o pé de quem apanha"},
	"gosma_viva": {"golpe": {"gosma": 0.8}, "texto": "gruda o pé de quem apanha"}}
## Cada natureza em três graus: quanto dura e o que muda. O grau sai da força, e a força cresce com nível, refino e cristal.
const GRAUS := {
	"fogo": {"dura": [1.6, 3.0, 4.6], "faz": ["esquenta: queimadura curta", "queima por tempo", "queima, pula para quem está perto e explode gosma"]},
	"gelo": {"dura": [1.5, 2.5, 4.0], "faz": ["esfria: o passo pesa", "congela o passo", "congela também quem está perto"]},
	"veneno": {"dura": [3.0, 5.0, 7.0], "faz": ["arde um pouco", "envenena por tempo", "envenena e contagia"]},
	"eletrico": {"dura": [0.4, 0.7, 1.0], "faz": ["estala, às vezes trava", "trava com frequência", "trava e o raio salta para mais dois"]},
	"sono": {"dura": [2.5, 4.0, 6.0], "faz": ["dá bocejo", "às vezes adormece", "adormece fundo"]},
	"vento": {"dura": [0.0, 0.0, 0.0], "faz": ["empurra", "joga longe", "joga longe todo mundo em volta"]},
	"peso": {"dura": [0.0, 0.5, 0.9], "faz": ["empurra mais", "o golpe forte atordoa", "o golpe forte atordoa por mais tempo"]},
	"gosma": {"dura": [0.8, 1.6, 2.6], "faz": ["gruda um instante", "gruda o pé", "gruda firme"]},
	"sagrado": {"dura": [0.0, 0.0, 0.0], "faz": ["purifica", "purifica", "purifica"]},
	"demoniaco": {"dura": [0.0, 0.0, 0.0], "faz": ["devolve um fio de vida", "devolve vida", "devolve muita vida"]}}
const NOMES := {"gosma": "gosma"}

static func grau(forca: float) -> int: return 1 if forca < 0.45 else 2 if forca < 0.95 else 3
static func dura(nat: String, forca: float) -> float: return float(GRAUS[nat].dura[grau(forca) - 1])
static func eh_arma(it: Dictionary) -> bool: return not it.is_empty() and Dados.tipos[it.tipo].espaco == "arma"

# ---------------------------------------------------------------- nível por uso
## Uso que falta juntar para sair do nível n.
static func pede(n: int) -> float: return roundf(14.0 * pow(float(n), 1.35))
static func nivel(it: Dictionary) -> int: return clampi(int(it.get("nivel_uso", 1)), 1, NIVEL_MAX)
static func refino(it: Dictionary) -> int: return clampi(int(it.get("refino", 0)), 0, REFINO_MAX)

## Junta uso. Devolve true quando sobe de nível.
static func usar(it: Dictionary, q: float) -> bool:
	if not eh_arma(it) or nivel(it) >= NIVEL_MAX: return false
	it.uso = float(it.get("uso", 0.0)) + q * (1.5 if duende(it) >= 0 else 1.0); var subiu := false
	while nivel(it) < NIVEL_MAX and float(it.uso) >= pede(nivel(it)): it.uso = float(it.uso) - pede(nivel(it)); it.nivel_uso = nivel(it) + 1; subiu = true
	if subiu: FabricaItem.recalcular(it)
	return subiu

# ---------------------------------------------------------------- entra no fim do cálculo da peça
static func aplicar(it: Dictionary) -> void:
	var a: Dictionary = it.atributos; var arma := eh_arma(it); var nv := nivel(it) - 1; var rf := refino(it); var mais := 1.0 + 0.02 * nv + 0.04 * rf; var eq := 0.0; var amplia := 1.0 + 0.06 * nv + 0.08 * rf
	for e: String in it.encantos:
		var s: Dictionary = SIGILOS.get(e, {}); eq += float(s.get("equilibrio", 0.0)); amplia += float(s.get("amplia", 0.0))
		if s.has("vel") and a.has("vel"): a.vel = snappedf(float(a.vel) * (1.0 + float(s.vel)), 0.01)
		if s.has("dur"): a.durabilidade = roundf(float(a.durabilidade) * (1.0 + float(s.dur)))
		if s.has("critico"): a.critico = float(a.get("critico", 0.0)) + float(s.critico)
		if arma: for n: String in s.get("golpe", {}): FabricaItem._por(it.efeitos, "golpe", n, float(s.golpe[n]), "O golpe %s." % ("gruda" if n == "gosma" else FabricaItem._verbo_golpe(n)))
	for k: String in ["dano", "defesa"]: if a.has(k) and mais > 1.0: a[k] = snappedf(float(a[k]) * mais, 0.1)
	if amplia > 1.0: for e: Dictionary in it.efeitos: if e.id in ["golpe", "acumula", "revida", "resiste"]: e.forca = snappedf(float(e.forca) * amplia, 0.01)
	if rf > 0 or it.has("remendos"): a.durabilidade = maxf(10.0, roundf(float(a.durabilidade) * (1.0 + 0.08 * rf) * (1.0 - 0.07 * int(it.get("remendos", 0)))))
	if not arma: return
	# Balanço: mão confortável, peso perto do justo e lâmina reta. 50 é o neutro.
	var p := float(a.peso); a.equilibrio = roundf(clampf(50.0 + (float(a.conforto) - 0.9) * 55.0 - maxf(0.0, p - 0.8) * 28.0 + maxf(0.0, 0.5 - p) * 10.0 - float(a.get("desvio", 0.0)) * 60.0 + eq + rf * 2.0, 5.0, 98.0))
	for n: int in ABRE_ENCAIXE: if nivel(it) >= n: it.slots = int(it.slots) + 1

## Quanto do fôlego a arma cobra para bater, rolar, deslizar e emendar golpe: 1,3 na mal equilibrada, 0,7 na perfeita.
static func folego(it: Dictionary) -> float: return lerpf(1.3, 0.7, float(it.atributos.get("equilibrio", 50.0)) / 100.0) if eh_arma(it) else 1.0

# ---------------------------------------------------------------- bancada
static func ocupados(it: Dictionary) -> int: return it.encantos.size() + (1 if duende(it) >= 0 else 0)
static func duende(it: Dictionary) -> int: return int(it.get("duende", -1))
static func _principal(it: Dictionary) -> String: return str(it.partes[FabricaItem.id_principal(it.tipo)].props.principal)
static func mexe(it: Dictionary) -> bool: return not it.is_empty() and not it.has("origem")

static func custo_refino(it: Dictionary) -> Dictionary:
	var r := refino(it); var c := {_principal(it): 1 + r / 2}; c["carvao"] = int(c.get("carvao", 0)) + 1 + r; return c
static func ouro_refino(it: Dictionary) -> int: return 10 * (refino(it) + 1)
static func chance(it: Dictionary) -> float: return minf(1.0, float(CHANCE[mini(refino(it), REFINO_MAX - 1)]) + (0.05 if Sorte.tem() or Duende.ativo() else 0.0))
static func tem(c: Dictionary) -> bool: return c.keys().all(func(k: String) -> bool: return Jogo.qtd(k) >= int(c[k]))
static func escrever(c: Dictionary) -> String: return ", ".join(PackedStringArray(c.keys().map(func(k: String) -> String: return "%d %s" % [int(c[k]), Dados.material(k).curto])))
static func pode_refinar(it: Dictionary) -> bool:
	return mexe(it) and not FabricaItem.quebrado(it) and not (refino(it) >= REFINO_MAX and _teto(it)) and tem(custo_refino(it)) and int(Jogo.d.ouro) >= ouro_refino(it)
static func _teto(it: Dictionary) -> bool: return int(it.partes[FabricaItem.id_principal(it.tipo)].qualidade) >= 4 or it.has("lenda")

## Refinar cobra material e pode falhar: a falha gasta a peça, nunca a destrói. No quinto refino, mais um sobe a qualidade e zera a conta.
static func refinar(it: Dictionary, sorte := Jogo.rng.randf()) -> Dictionary:
	if not pode_refinar(it): return {"ruim": true, "texto": "Falta material, ouro ou conserto."}
	var c := custo_refino(it); var ch := chance(it); Jogo.ganhar_ouro(-ouro_refino(it))
	for k: String in c: Jogo.tirar(k, int(c[k]))
	Evolucao.praticar("ferreiro", 4.0)
	if sorte >= ch:
		it.desgaste = minf(float(it.desgaste) + float(it.atributos.durabilidade) * 0.25, float(it.atributos.durabilidade) * 0.98)
		return {"ruim": true, "texto": "O metal chiou e não aceitou. A peça gastou um pouco, o refino ficou em +%d." % refino(it)}
	if refino(it) >= REFINO_MAX:
		var p: Dictionary = it.partes[FabricaItem.id_principal(it.tipo)]; p.qualidade = int(p.qualidade) + 1; it.refino = 0; FabricaItem.recalcular(it)
		return {"texto": "O metal virou outro. A lâmina subiu para %s." % str(Dados.qualidade(int(p.qualidade)).nome)}
	it.refino = refino(it) + 1; FabricaItem.recalcular(it); return {"texto": "Refino +%d." % refino(it)}

static func pode_amolar(it: Dictionary) -> bool: return mexe(it) and not FabricaItem.quebrado(it) and FabricaItem.desgaste(it) > 0.12 and Jogo.qtd("pedra") >= 1
static func amolar(it: Dictionary) -> bool:
	if not pode_amolar(it): return false
	Jogo.tirar("pedra"); it.desgaste = maxf(float(it.atributos.durabilidade) * 0.1, float(it.desgaste) - float(it.atributos.durabilidade) * 0.35); return true

static func custo_remendo(it: Dictionary) -> Dictionary:
	var c := {_principal(it): 1}; c["carvao"] = int(c.get("carvao", 0)) + 1; return c
static func pode_remendar(it: Dictionary) -> bool: return mexe(it) and FabricaItem.desgaste(it) > 0.5 and int(it.get("remendos", 0)) < REMENDOS_MAX and tem(custo_remendo(it))
## Remendo levanta até a quebrada, mas cada um deixa a peça mais curta de vida. No quarto, só trocando a parte.
static func remendar(it: Dictionary) -> bool:
	if not pode_remendar(it): return false
	var c := custo_remendo(it)
	for k: String in c: Jogo.tirar(k, int(c[k]))
	it.remendos = int(it.get("remendos", 0)) + 1; FabricaItem.recalcular(it); it.desgaste = float(it.atributos.durabilidade) * 0.25; return true

## Continuar batendo com a peça quebrada estraga de verdade: perde refino ou ganha trinca. Devolve true quando acontece.
static func descuido(it: Dictionary) -> bool:
	if not mexe(it) or not FabricaItem.quebrado(it) or float(it.desgaste) < float(it.atributos.durabilidade) * 1.35: return false
	if refino(it) > 0: it.refino = refino(it) - 1
	else:
		var p: Dictionary = it.partes[FabricaItem.id_principal(it.tipo)]
		if not p.defeitos.has("trincada"): p.defeitos.append("trincada")
	FabricaItem.recalcular(it); it.desgaste = float(it.atributos.durabilidade); return true

static func pode_por_duende(it: Dictionary) -> bool: return eh_arma(it) and duende(it) < 0 and Duende.na_bolsa() >= 0 and ocupados(it) < int(it.slots)
static func por_duende(it: Dictionary) -> bool:
	if not pode_por_duende(it): return false
	var k := Duende.na_bolsa(); var ch := "duende:%d" % (k + 1); Jogo.d.consumiveis[ch] = int(Jogo.d.consumiveis[ch]) - 1
	if int(Jogo.d.consumiveis[ch]) <= 0: Jogo.d.consumiveis.erase(ch)
	it.duende = k; return true
static func tirar_duende(it: Dictionary) -> void:
	if duende(it) >= 0: Jogo.dar_consumivel("duende", duende(it) + 1); it.erase("duende")

# ---------------------------------------------------------------- no golpe
static var _t_onda := 0

## Depois que o golpe pegou: uso, e o que o grau três faz em volta. `alvo` é o último que apanhou.
static func ao_acertar(j: Jogador, a: Dictionary, golpe: Dictionary, alvo: Node3D, forte: bool) -> void:
	if a.is_empty(): return
	var morreu: bool = alvo != null and alvo is Mob and not alvo.vivo()
	if usar(a, (1.6 if forte else 1.0) + (5.0 if morreu else 0.0)):
		Som.tocar("conquista", 1.2, 0.7); Efeitos.clarao(j.global_position + Vector3.UP * 1.2, Color("#ffe08a"), 3.0, 0.4)
		Jogo.avisar("%s chegou ao nível %d.%s" % [a.nome, nivel(a), " Abriu um encaixe." if nivel(a) in ABRE_ENCAIXE else ""], Color("#ffe08a"))
		if nivel(a) == 2: Caderno.anotar("forja", "arma_viva", "Arma usada aprende: sobe de nível batendo, e o efeito dela cresce junto. Na bancada dá para refinar, amolar e remendar.")
	if alvo == null or alvo.get("estados") == null: return
	var nat: Dictionary = golpe.get("naturezas", {}); var chefe: bool = alvo is Mob and alvo.def.get("chefe", false); var onde := alvo.global_position
	var agora := Time.get_ticks_msec()
	if float(nat.get("fogo", 0.0)) >= 0.45 and alvo.estados.tem("pegajoso") and agora >= _t_onda: _explodir(alvo, float(golpe.dano)); return
	if nat.has("gosma"): alvo.estados.por("pegajoso", dura("gosma", float(nat.gosma)))
	var ol: Dictionary = j.oleo(a)
	if int(ol.get("golpes", 0)) > 0 and ol.get("slime", false): alvo.estados.por("pegajoso", 1.6)
	if forte and not chefe and float(nat.get("peso", 0.0)) >= 0.45: alvo.estados.por("atordoar", dura("peso", float(nat.peso)))
	if agora < _t_onda: return
	var fez := false
	for n: String in ["fogo", "gelo", "veneno", "eletrico", "vento"]:
		if grau(float(nat.get(n, 0.0))) < 3: continue
		var perto: Array = Lendas._perto(onde, 2.8).filter(func(x: Node3D) -> bool: return x != alvo and x != j and x.get("estados") != null and not x is Npc)
		fez = true
		match n:
			"fogo": Efeitos.clarao(onde + Vector3.UP, Color("#ff8a2a"), 4.0, 0.7); Efeitos.anel(onde + Vector3.UP * 0.1, 2.8, Color("#ff9a3a"), 0.3); for x: Node3D in perto: x.estados.por("queimar", 2.4, 0.6)
			"gelo": Efeitos.anel(onde + Vector3.UP * 0.1, 2.8, Color("#9fe6ff"), 0.3); for x: Node3D in perto: x.estados.por("congelar", 2.0, 0.7)
			"veneno": Efeitos.anel(onde + Vector3.UP * 0.1, 2.8, Color("#9ae05a"), 0.3); for x: Node3D in perto: x.estados.por("envenenar", 3.0, 0.6)
			"eletrico":
				for x: Node3D in perto.slice(0, 2): Efeitos.marca(Efeitos.M.RAIO, x.global_position + Vector3.UP * 0.9, Color("#fffbd0"), Color("#ffd42a"), 1.8, 0.18, PI * 0.5); x.levar_golpe({"dano": float(golpe.dano) * 0.3, "naturezas": {}, "origem": onde, "autor": j, "empurra": 1.0})
			"vento": for x: Node3D in perto: if x is Mob: x._empurra = ((x.global_position - onde) * Vector3(1, 0, 1)).normalized() * 7.0
	if fez: _t_onda = agora + 700

## Fogo em quem está grudento: a gosma vai pelos ares.
static func _explodir(alvo: Node3D, dano: float) -> void:
	var p := alvo.global_position; alvo.estados.tirar("pegajoso"); _t_onda = Time.get_ticks_msec() + 700
	Efeitos.clarao(p + Vector3.UP * 0.8, Color("#ff9a3a"), 6.0, 0.5); Efeitos.estouro(p + Vector3.UP * 0.6, Color("#ffb040"), 22, 5.0, 0.09, 3.0); Efeitos.anel(p + Vector3.UP * 0.1, 3.0, Color("#ff7a2a"), 0.3); Som.em("estrondo", p, 1.2)
	for x: Node3D in Lendas._perto(p, 3.0): if x.has_method("levar_golpe") and not x is Jogador and not x is Npc: x.levar_golpe({"dano": 4.0 + dano * 0.4, "naturezas": {"fogo": 0.5}, "origem": p, "autor": Jogo.jogador, "empurra": 5.0})

# ---------------------------------------------------------------- ficha
## De onde vem esta natureza: as peças e os encaixes que a carregam.
static func origem(it: Dictionary, nat: String) -> String:
	var r := PackedStringArray()
	for id: String in it.partes:
		for m: String in it.partes[id].props.get("materiais", {}): if Dados.material(m).get("natureza", {}).has(nat) and not r.has(str(Dados.material(m).curto)): r.append(str(Dados.material(m).curto))
	for e: String in it.encantos: if (Dados.material(e).get("natureza", {}).has(nat) or SIGILOS.get(e, {}).get("golpe", {}).has(nat)) and not r.has(str(Dados.material(e).nome)): r.append(str(Dados.material(e).nome))
	return ", ".join(r)

static func _n(x: float, c := 0.1) -> String: return str(snappedf(x, c)).replace(".", ",").trim_suffix(",0")

## "Fogo II: queima por tempo. Dura 3 s, força 60%. Vem de Runa da Brasa."
static func linha_efeito(it: Dictionary, e: Dictionary) -> String:
	var g := grau(float(e.forca)); var d := dura(e.nat, float(e.forca)); var o := origem(it, e.nat); var nome: String = NOMES.get(e.nat, Dados.naturezas.get(e.nat, {}).get("nome", e.nat))
	return "%s %s: %s.%s força %d%%.%s" % [nome.left(1).to_upper() + nome.substr(1), ROMANO[g], GRAUS[e.nat].faz[g - 1], " Dura %s s," % _n(d) if d > 0.0 else " Tem", roundi(float(e.forca) * 100.0), " Vem de %s." % o if o != "" else ""]

static func palavra_do_balanco(q: float) -> String: return "péssimo" if q < 25 else "ruim" if q < 42 else "justo" if q < 58 else "bom" if q < 76 else "perfeito"

static func arma_ou(it: Dictionary) -> bool: return eh_arma(it) and it.atributos.has("conforto")
static func linhas(it: Dictionary) -> PackedStringArray:
	var l := PackedStringArray(); var a: Dictionary = it.atributos
	if eh_arma(it): l.append("Nível %d%s%s" % [nivel(it), "" if nivel(it) >= NIVEL_MAX else " (uso %d de %d)" % [int(it.get("uso", 0)), int(pede(nivel(it)))], ", refino +%d" % refino(it) if refino(it) > 0 else ""])
	elif refino(it) > 0: l.append("Refino +%d" % refino(it))
	if a.has("durabilidade"): l.append("%sAguenta %d de uso" % ["Conforto %s. " % _n(a.conforto) if arma_ou(it) else "", int(a.durabilidade)])
	if a.has("equilibrio"): l.append("Balanço %s (%d): gasta %d%% do fôlego" % [palavra_do_balanco(a.equilibrio), int(a.equilibrio), roundi(folego(it) * 100.0)])
	return l

static func linhas_encaixe(it: Dictionary) -> PackedStringArray:
	var l := PackedStringArray(); var n := maxi(int(it.slots), ocupados(it))
	if n <= 0: return l
	l.append("Encaixes: %d de %d" % [ocupados(it), int(it.slots)])
	for e: String in it.encantos: l.append("◆ %s%s" % [Dados.material(e).nome, ": " + str(SIGILOS[e].texto) if SIGILOS.has(e) else ""])
	if duende(it) >= 0: l.append("◆ %s na garrafa: dá sorte e a arma aprende mais rápido" % Duende.TODOS[duende(it) % Duende.TODOS.size()].nome)
	for i in maxi(0, int(it.slots) - ocupados(it)): l.append("◇ vazio")
	return l

static func estado(it: Dictionary) -> String:
	if it.has("origem"): return ""
	var r := int(it.get("remendos", 0)); var t := "Estado %d%%" % roundi((1.0 - FabricaItem.desgaste(it)) * 100.0)
	return t + (", %d remendo%s" % [r, "" if r == 1 else "s"] if r > 0 else "")
