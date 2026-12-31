class_name Gente
## O que os moradores sentem pelo jogador. Dados fixos em dados/gente.json; o que muda fica
## em Jogo.d.npcs[id]: relacao (-100 a 100), memoria [{dia, fato, n}] e fechada_ate (hora corrida).
## Nada aqui fala com a rede: é só o terreno pronto para uma conversa mais esperta no futuro.

const FATOS := {"bateu": -18, "bateu_crianca": -30, "derrubou": -14, "viu_bater": -7, "viu_bater_parente": -20,
	"ajudou": 7, "presente": 14, "presente_querido": 24, "desculpa": 0, "perdoou": 0, "mordeu": -24, "viu_morder": -14, "negocio": 1,
	"roubou": -26, "viu_roubar": -10, "sumiu": -4, "rodada": 5}

static func perfil(nid: String) -> Dictionary: return Dados.gente.get(nid, {})

static func estado(nid: String) -> Dictionary:
	var e := Npc.estado(nid)
	if not e.has("relacao"): e.relacao = 0.0
	if not e.has("fechada_ate"): e.fechada_ate = 0.0
	return e

static func relacao(nid: String) -> float: return float(estado(nid).relacao)
static func agora() -> float: return float(Jogo.d.dia) * 24.0 + float(Jogo.d.hora)
static func fechada(nid: String) -> bool: return agora() < float(estado(nid).fechada_ate)

## Guarda o que aconteceu e muda a relação. Fato repetido no mesmo dia só soma na conta.
static func lembrar(nid: String, fato: String, k := 1.0) -> void:
	var e := estado(nid)
	e.relacao = clampf(float(e.relacao) + float(FATOS[fato]) * k, -100.0, 100.0)
	var m: Array = e.memoria
	if not m.is_empty() and m[-1].fato == fato and int(m[-1].dia) == int(Jogo.d.dia): m[-1].n = int(m[-1].n) + 1
	else: m.append({"dia": int(Jogo.d.dia), "fato": fato, "n": 1})
	if m.size() > 12: m.pop_front()

static func contar(nid: String, fato: String) -> int:
	var n := 0
	for m: Dictionary in estado(nid).memoria: n += int(m.n) if m.fato == fato else 0
	return n

## Um dia novo: a mágoa e o entusiasmo esfriam, cada um no seu passo.
static func virar_o_dia() -> void:
	Par.virar_o_dia()
	for nid: String in Jogo.d.npcs:
		var e := estado(nid)
		e.relacao = move_toward(float(e.relacao), 0.0 if float(e.relacao) < 0.0 else minf(float(e.relacao), 40.0), 2.0 + 5.0 * float(perfil(nid).get("paciencia", 0.5)))

static func sentimento(nid: String) -> String:
	var r := relacao(nid)
	var ela: bool = Dados.npcs.moradores[nid].visual.sexo == "f"
	if r <= -60.0: return "Não quer ver você."
	if r <= -25.0: return "Está magoada com você." if ela else "Está magoado com você."
	if r < -5.0: return "Desconfia de você."
	if r < 12.0: return "Conhece você de vista."
	if r < 40.0: return "Gosta da sua companhia."
	return "Confia em você." if r < 75.0 else "É família."

## Quem gosta cobra menos; quem desconfia cobra mais. Até 12% para cada lado.
static func desconto(nid: String) -> float: return clampf(relacao(nid) * 0.0016, -0.12, 0.12)

static func preco_desculpa(nid: String) -> int: return maxi(5, int(-relacao(nid) * (1.4 - 0.8 * float(perfil(nid).get("paciencia", 0.5)))))

static func pedir_desculpa(nid: String) -> bool:
	var custo := preco_desculpa(nid)
	if int(Jogo.d.ouro) < custo: return false
	Jogo.ganhar_ouro(-custo)
	var e := estado(nid)
	e.relacao = maxf(float(e.relacao), -4.0)
	e.fechada_ate = 0.0
	lembrar(nid, "perdoou")
	return true

## O que a pessoa quer e o jogador tem na bolsa. Vazio se nada serve ou se já ganhou hoje.
static func presente(nid: String) -> String:
	if int(estado(nid).get("presente_dia", 0)) == int(Jogo.d.dia): return ""
	for m: String in perfil(nid).get("desejo", []):
		if Jogo.qtd(m) > 0: return m
	return ""

static func dar_presente(nid: String, mat: String) -> void:
	if not Jogo.tirar(mat): return
	estado(nid).presente_dia = int(Jogo.d.dia)
	lembrar(nid, "presente_querido" if mat == perfil(nid).desejo[0] else "presente")

# ---------------------------------------------------------------- no mundo
static func por_perto(pos: Vector3, r: float) -> Array:
	return Jogo.get_tree().get_nodes_in_group("gente").filter(func(n: Node) -> bool: return n is Npc and n.visible and n.global_position.distance_to(pos) < r)

## Golpe corpo a corpo do jogador que pegou em gente. A mira nunca puxa para morador: só acerta quem está bem à frente.
static func leque(autor: Node3D, alcance: float, golpe: Dictionary, ja: Array) -> void:
	var frente := -autor.global_basis.z
	for n: Npc in por_perto(autor.global_position, alcance + 0.5):
		if ja.has(n) or not n.vivo() or n.is_in_group("alvo"): continue
		var d := (n.global_position - autor.global_position) * Vector3(1, 0, 1)
		if d.length() > alcance * 0.85 + n.raio or d.length() > 0.5 and rad_to_deg(frente.angle_to(d)) > 32.0: continue
		ja.append(n)
		n.levar_golpe(golpe)

## Quem viu a agressão guarda; os guardas vêm; a família sente mais.
static func testemunhas(vitima: Npc) -> void:
	for n: Npc in por_perto(vitima.global_position, 34.0):
		if n == vitima: continue
		var laco: bool = perfil(vitima.id).get("relacoes", {}).has(n.id) or perfil(n.id).get("relacoes", {}).has(vitima.id)
		if n.global_position.distance_to(vitima.global_position) < 18.0: lembrar(n.id, "viu_bater_parente" if laco else "viu_bater")
		n.reacao.viu(vitima, laco)

## Quem está perto e enxerga: parede no meio esconde.
static func quem_viu(vitima: Npc) -> Array:
	var r: Array = []
	var olho := vitima.global_position + Vector3.UP * 1.5
	for n: Npc in por_perto(vitima.global_position, 17.0):
		if n == vitima or not n.vivo(): continue
		var q := PhysicsRayQueryParameters3D.create(olho, n.global_position + Vector3.UP * 1.5, 1)
		if vitima.get_world_3d().direct_space_state.intersect_ray(q).is_empty(): r.append(n)
	return r

## Bicho derrubado perto de morador conta como ajuda.
static func bicho_caiu(pos: Vector3, perigoso: bool) -> void:
	for n: Npc in por_perto(pos, 13.0):
		lembrar(n.id, "ajudou", 1.0 if perigoso else 0.35)
		if perigoso and n.reacao.modo == "" and relacao(n.id) > -25.0: n.dizer(["Essa foi por pouco. Obrigado!" if n.def.visual.sexo == "m" else "Essa foi por pouco. Obrigada!", "Bela pancada!", "Vou lembrar disso."].pick_random(), "alegre")
