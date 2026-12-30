class_name Par
## Amor em Vênus: cada morador de lá tem uma flor. Quem recebe a certa vira par, pode andar junto e
## ajuda do seu jeito. Ciúme e quantos pares cabem dependem da pessoa (campo "ciume" em dados/npcs.json).
## Fica em Jogo.d.pares (lista) e Jogo.d.companhia (quem anda junto agora).

const FLORES := ["rosa_carmim", "lirio_perola", "anemona_azul", "narciso_mel"]
const CIUMENTO := 0.5
## [segundos entre ajudas, o que faz]
const AJUDA := {"cura": [18.0, "cura quando a vida baixa"], "flecha": [2.8, "atira de longe"], "laco": [7.0, "prende o bicho na linha"], "espinho": [6.0, "faz brotar roseira debaixo do bicho"]}

static func todos() -> Array:
	if not Jogo.d.has("pares"): Jogo.d.pares = []
	return Jogo.d.pares
static func eh(nid: String) -> bool: return nid in todos()
static func companhia() -> String: return str(Jogo.d.get("companhia", ""))
static func segue(nid: String) -> bool: return nid != "" and companhia() == nid
static func def(nid: String) -> Dictionary: return Dados.npcs.moradores[nid]
static func ciume(nid: String) -> float: return float(def(nid).get("ciume", 1.0))
static func nome(nid: String) -> String: return str(def(nid).nome)

## Entrega a flor e devolve o que a pessoa responde.
static func dar_flor(nid: String, flor: String) -> String:
	if not def(nid).has("flor") or not Jogo.tirar(flor): return ""
	var d := def(nid)
	if flor != str(d.flor):
		if int(Gente.estado(nid).get("flor_dia", 0)) != int(Jogo.d.dia): Gente.lembrar(nid, "ajudou")
		Gente.estado(nid).flor_dia = int(Jogo.d.dia)
		return "É linda. Mas a minha é outra. %s" % str(d.dica)
	if eh(nid):
		Gente.lembrar(nid, "presente_querido")
		return "Mais uma? Vou acabar sem vaso. Obrigada." if d.visual.sexo == "f" else "Mais uma? Vou acabar sem vaso. Obrigado."
	var outros := todos().duplicate()
	if not outros.is_empty() and ciume(nid) >= CIUMENTO:
		Gente.lembrar(nid, "ajudou")
		return "Eu guardo a flor. Mas %s já anda do seu lado, e eu não sei dividir." % nome(outros[0])
	todos().append(nid)
	Gente.lembrar(nid, "presente_querido", 1.6)
	Caderno.anotar("gente", "par_" + nid, "A flor de %s era %s. Agora anda comigo quando eu chamo e %s." % [nome(nid), str(Dados.material(flor).nome), AJUDA[d.ajuda][1]])
	# Quem é ciumento sente; se a relação já não aguentava, acaba ali.
	for o: String in outros:
		if ciume(o) < CIUMENTO: continue
		Gente.lembrar(o, "viu_bater_parente", 1.0 + ciume(o))
		if Gente.relacao(o) < 10.0: terminar(o, "%s soube da flor e foi embora." % nome(o))
		else: Jogo.avisar("%s soube da flor. Não gostou nada." % nome(o), Color("#ff9ab0"))
	return str(d.aceita)

static func terminar(nid: String, aviso := "") -> void:
	todos().erase(nid)
	if segue(nid): Jogo.d.companhia = ""
	if aviso != "": Jogo.avisar(aviso, Color("#ff9ab0"))

static func chamar(nid: String) -> String:
	var antes := companhia()
	Jogo.d.companhia = nid
	if antes != "" and antes != nid and ciume(antes) >= CIUMENTO: Gente.lembrar(antes, "viu_bater")
	return "Vou. Deixa só eu pegar minhas coisas." if antes == "" or antes == nid else "E %s? Tudo bem, vamos." % nome(antes)

static func ficar(nid: String) -> void: if segue(nid): Jogo.d.companhia = ""

## Um mimo por dia, do que a pessoa costuma carregar.
static func mimo(nid: String) -> String:
	var e := Gente.estado(nid)
	if int(e.get("mimo_dia", 0)) == int(Jogo.d.dia): return ""
	e.mimo_dia = int(Jogo.d.dia)
	var m: String = Gente.perfil(nid).inventario.pick_random()
	Jogo.dar(m, 1)
	Gente.lembrar(nid, "ajudou", 0.4)
	return m

static func virar_o_dia() -> void:
	for nid: String in todos().duplicate(): if Gente.relacao(nid) < 0.0: terminar(nid, "%s não quer mais andar com você." % nome(nid))

# ---------------------------------------------------------------- andando junto
## Passo de quem acompanha: fica a dois passos, corre se ficou para trás, para quando o jogador para.
static func acompanhar(n: Npc, j: Jogador, delta: float) -> void:
	var d := (j.global_position - n.global_position) * Vector3(1, 0, 1)
	n._ouvindo = maxf(n._ouvindo - delta, 0.0)
	n.modelo.falando = n._ouvindo > 0.0
	n.espera_ajuda -= delta
	if d.length() > 26.0:
		var p := j.global_position + j.global_basis.z * 3.0
		n._por(p)
		return
	if n._agindo > 0.0:
		n._agindo -= delta
		n.modelo.animar("conversar" if n.def.ajuda != "flecha" else "cruzados", 0.0, delta)
		return
	if d.length() > (4.6 if n._vel < 0.3 else 2.6):
		n.correr(d.normalized(), clampf(d.length() * 1.1 - 1.2, 1.6, 7.4), delta, "andar")
	else:
		n._vel = lerpf(n._vel, 0.0, 1.0 - exp(-8.0 * delta))
		n.virar(d, delta, 4.0)
		n.modelo.animar("andar" if n._vel > 0.2 else n._fazer(delta, d.length()) if n._ouvindo <= 0.0 else "conversar", n._vel, delta)
	if n.espera_ajuda <= 0.0: _ajudar(n, j)

static func _ajudar(n: Npc, j: Jogador) -> void:
	n.espera_ajuda = 0.5
	var q := str(n.def.ajuda)
	if q == "cura":
		if j.morto or float(Jogo.d.vida) > Evolucao.vida_max() * 0.6: return
		j.curar(Evolucao.vida_max() * 0.22)
		Efeitos.coracoes(j.global_position + Vector3.UP * 1.4, 8)
		n.dizer("Fica quieto um instante." if randf() < 0.5 else "Respira. Já passa.", "alegre")
	else:
		var alvo := Mob.da_briga(j, 13.0)
		if alvo == null: return
		n.virar(alvo.global_position - n.global_position, 1.0, 9.0)
		var g := {"dano": 5.0, "naturezas": {}, "origem": n.global_position, "autor": n, "empurra": 1.0, "cor": Color("#ff9ab8")}
		match q:
			"flecha":
				var de := n.global_position + Vector3.UP * 1.3
				var d := (alvo.global_position + Vector3.UP * minf(alvo.altura * 0.5, 0.8) - de).normalized()
				g.dano = 8.0
				var p := Projetil.criar(CordaDoArco.malha_flecha(Color("#ffd0de")), de + d * 0.6, d * 26.0)
				p.gravidade = 1.5; p.golpe = g
				Som.em("corda", n.global_position)
			"laco":
				g.naturezas = {"gelo": 0.0}
				alvo.levar_golpe(g)
				alvo.estados.por("congelar", 4.0, 1.4)
				Efeitos.fio(n.global_position + Vector3.UP * 1.2, alvo, 0.6)
			"espinho":
				g.dano = 9.0; g.empurra = 5.0; g.ergue = 4.0
				alvo.levar_golpe(g)
				Efeitos.estouro(alvo.global_position + Vector3.UP * 0.2, Color("#d8344f"), 16, 4.0, 0.12, 4.0)
				Efeitos.estouro(alvo.global_position + Vector3.UP * 0.2, Color("#4f8a46"), 12, 3.0, 0.14, 4.0)
	n._agindo = 0.55
	n.espera_ajuda = float(AJUDA[q][0])
