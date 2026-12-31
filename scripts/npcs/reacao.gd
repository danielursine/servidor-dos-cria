class_name Reacao
extends RefCounted
## Como um morador responde a pancada, conforme dados/gente.json: "reage" é foge, fecha, pede,
## crianca, guarda, martelo, vassoura, punho ou sopro. Ninguém morre: quem perde o fôlego cai,
## levanta e vai embora magoado. Criança nunca é ferida nem luta.

const LUTAM := ["guarda", "martelo", "vassoura", "punho", "sopro"]
## [golpe, alcance, dano, empurrão, duração, fôlego, velocidade]
const LUTA := {
	"guarda": ["estocada", 2.5, 7.0, 4.0, 1.00, 90.0, 4.4],
	"martelo": ["vertical", 1.7, 9.0, 6.0, 1.25, 70.0, 3.4],
	"vassoura": ["corte_d", 1.9, 2.0, 5.0, 0.72, 40.0, 3.6],
	"punho": ["corte_d", 1.4, 5.0, 3.0, 0.85, 60.0, 3.8],
	"sopro": ["estocada", 5.0, 2.0, 15.0, 1.40, 40.0, 1.6],
}
const CORRE := {"crianca": 3.9, "pede": 2.2, "foge": 4.0, "fecha": 3.8}

var n: Npc
var modo := ""               ## "", susto, fugir, lutar, caido, pedir, medo
var t := 0.0                 ## tempo no modo
var falta := 0.0             ## quanto ainda dura
var folego := 30.0
var tipo := "foge"
var licoes := 0              ## golpes que já acertou no jogador
var _bateu := false
var _pausa := 0.0
var _lado := 1.0
var _medo := 0.0             ## segundos em que ainda se afasta do jogador
var _fala := 0.0

func _init(npc: Npc) -> void:
	n = npc
	tipo = str(Gente.perfil(n.id).get("reage", "foge"))
	folego = cheio()

func cheio() -> float: return float(LUTA[tipo][5]) if tipo in LUTAM else 22.0
func ativa() -> bool: return modo != ""
func luta() -> bool: return modo == "lutar"

func mudar(m: String, dura := 0.0) -> void:
	modo = m; t = 0.0; falta = dura; _bateu = false; _pausa = 0.0
	n.modelo.animo = {"lutar": "raiva", "fugir": "medo", "pedir": "medo", "susto": "raiva" if tipo in LUTAM else "medo", "caido": "triste", "mordido": "medo"}.get(m, "")
	if m == "lutar" and not n.is_in_group("alvo"): n.add_to_group("alvo")
	elif m != "lutar" and n.is_in_group("alvo"): n.remove_from_group("alvo")
	n.armar(m == "lutar")

func grita(i := -1) -> void:
	if _fala > 0.0: return
	_fala = 1.6
	var g: Array = Gente.perfil(n.id).get("gritos", ["Ei!"])
	n.dizer(g[i if i >= 0 else randi() % g.size()], "", Color("#ffb59a"))
	Som.em("grito_crianca" if tipo == "crianca" else "grito", n.global_position, 1.25 if n.def.visual.sexo == "f" else 0.9)

func apanhou(g: Dictionary) -> void:
	if Jogo.mundo.sala: Jogo.mundo.sala.alarme = true
	if modo in ["caido"] or modo == "fugir" and tipo == "crianca" and t < 1.0: return
	var de: Vector3 = (n.global_position - g.origem) * Vector3(1, 0, 1)
	Gente.estado(n.id).conhece = true
	if tipo == "crianca":
		# O golpe passa por cima: a criança se abaixa, grita e corre. A vila inteira sente.
		Gente.lembrar(n.id, "bateu_crianca")
		grita(0)
		Gente.testemunhas(n)
		mudar("fugir", 12.0)
		return
	var dano := minf(float(g.dano), 14.0) * (1.4 if g.get("pesado", false) else 1.0)
	folego -= dano
	n.empurra = de.normalized() * minf(float(g.get("empurra", 2.0)), 4.0)
	Som.em("acerto_forte" if g.get("pesado", false) else "acerto", n.global_position)
	Efeitos.estouro(n.global_position + Vector3.UP * 1.2 - de.normalized() * 0.2, Color("#fff1cf"), 7, 3.6, 0.07)
	Gente.lembrar(n.id, "bateu", 1.0 if modo != "lutar" else 0.4)
	if modo != "lutar": Gente.testemunhas(n)
	if folego <= 0.0:
		Gente.lembrar(n.id, "derrubou")
		mudar("caido", 3.4)
		if tipo == "guarda": _pedir_reforco()
		return
	if modo == "lutar":
		if g.get("pesado", false) or tipo == "vassoura": _pausa = 0.5; t = 0.0; _bateu = false
		return
	grita(0)
	mudar("susto", 0.42)

## Viu alguém apanhar.
func viu(vitima: Npc, laco: bool) -> void:
	if modo in ["caido", "lutar"]: return
	if tipo == "guarda" or laco and tipo in LUTAM:
		grita(0)
		mudar("lutar", 26.0)
	elif n.global_position.distance_to(vitima.global_position) < 11.0: mudar("fugir", 5.0 if tipo != "crianca" else 9.0)

## Pegou o jogador com a mão na coisa dos outros.
func flagrou() -> void:
	if modo in ["caido", "lutar"]: return
	n.dizer("Ladrão!" if tipo != "crianca" else "Mãe! Ele tá pegando!", "raiva", Color("#ffb59a")); _fala = 1.6
	Som.em("grito", n.global_position, 1.25 if n.def.visual.sexo == "f" else 0.9)
	if tipo in LUTAM: mudar("lutar", 20.0)
	elif tipo == "crianca": mudar("fugir", 9.0)
	else: _decidir()

func _pedir_reforco() -> void:
	for o: Npc in Gente.por_perto(n.global_position, 60.0):
		if o != n and o.reacao.tipo in LUTAM: o.reacao.viu(n, true)

## Depois do susto, cada um segue o seu jeito.
func _decidir() -> void:
	match tipo:
		"foge": mudar("fugir", 8.0)
		"fecha":
			Gente.estado(n.id).fechada_ate = Gente.agora() + 10.0
			mudar("fugir", 9.0)
			Jogo.avisar("%s fechou a loja." % n.def.nome, Color("#ffb59a"))
		"pede":
			mudar("pedir", 5.0)
			_pedir_reforco()
		_: mudar("lutar", 24.0)

func passo(delta: float) -> void:
	t += delta; falta -= delta; _fala -= delta; _medo -= delta
	var j: Jogador = Jogo.jogador
	var d := (j.global_position - n.global_position) * Vector3(1, 0, 1)
	n.andar_empurrado(delta)
	match modo:
		"susto":
			n.modelo.animar("dano", 0.0, delta)
			if falta <= 0.0: _decidir()
		"mordido":
			n.modelo.animar("dano", 0.0, delta)
			if falta <= 0.0: mudar("caido", 4.5)
		"caido":
			n.modelo.animar("derrubado", 0.0, delta)
			if falta <= 0.0: folego = cheio() * 0.6; mudar("fugir", 7.0); _medo = 40.0
		"pedir":
			n.virar(d, delta, 6.0)
			n.modelo.animar("implorar", 0.0, delta)
			if t > 1.7 and _fala <= 0.0: grita(1)
			if falta <= 0.0: mudar("fugir", 6.0)
		"fugir":
			var v: float = CORRE.get(tipo, 3.6)
			if n.lugar != "" and Jogo.mundo.sala:      # dentro de casa foge pela porta
				if n.ir_para(Jogo.mundo.sala.soleira(), v, delta, "correr_medo"): _medo = 25.0; _acabar(); n.para_a_rua(30.0)
				return
			if _fala <= 0.0 and randf() < delta * 0.5: grita(1)
			var foge := -d.normalized() if d.length() > 0.1 else n.global_basis.z
			n.correr(foge, v, delta, "correr_medo" if tipo == "crianca" or d.length() < 7.0 and tipo != "pede" else "andar")
			if falta <= 0.0 or d.length() > 24.0: _medo = 25.0; _acabar()
		"lutar": _lutar(j, d, delta)

func _lutar(j: Jogador, d: Vector3, delta: float) -> void:
	var l: Array = LUTA[tipo]
	var fim: String = ""
	if j.morto: fim = "Que sirva de lição."
	elif licoes >= (2 if tipo == "vassoura" else 4): fim = "Que sirva de lição."
	elif float(Jogo.d.vida) < Evolucao.vida_max() * 0.15: fim = "Chega. Levanta a cabeça e pede desculpa."
	elif falta <= 0.0 or d.length() > 30.0: fim = "E não volta!"
	if fim != "" and (t > float(l[4]) or not _golpeando()):
		licoes = 0
		n.dizer(fim, "raiva")
		_acabar()
		return
	if _pausa > 0.0:
		_pausa -= delta; t = 0.0
		n.virar(d, delta, 8.0)
		n.modelo.animar("parado", 0.0, delta)
		return
	if not _golpeando():
		if d.length() > float(l[1]) * 0.86: n.correr(d.normalized(), float(l[6]), delta, "andar"); t = 0.0; return
		if n.angulo(d) > 0.3: n.virar(d, delta, 10.0); n.modelo.animar("parado", 0.0, delta); t = 0.0; return
		_golpe = true; t = 0.0; _bateu = false
		if randf() < 0.3: grita(1)
	var p := clampf(t / float(l[4]), 0.0, 1.0)
	if p < 0.40: n.virar(d, delta, 5.0)
	n.modelo.animador.janela = Vector2(0.45, 0.65)
	n.modelo.animar("golpe", 0.0, delta, p, l[0])
	if p >= 0.48 and not _bateu:
		_bateu = true
		Som.em("vento", n.global_position, 0.9)
		if tipo == "sopro": Efeitos.onda(n.global_position - n.global_basis.z * 1.2, 2.2, Color("#cfe6ff"))
		if d.length() < float(l[1]) + 0.4 and n.angulo(d) < 0.8:
			var r := j.levar_golpe({"dano": l[2], "empurra": l[3], "origem": n.global_position, "autor": n})
			if r == "acertou" or r == "bloqueou": licoes += 1
	if p >= 1.0: _golpe = false; _pausa = randf_range(0.35, 0.9)

var _golpe := false
func _golpeando() -> bool: return _golpe

func aparado() -> void: _golpe = false; _pausa = 1.6

func _acabar() -> void:
	_golpe = false
	folego = cheio()
	mudar("")

## Fora de briga: quem tem medo não deixa o jogador chegar perto.
func arisco(dj: float) -> bool:
	return _medo > 0.0 and dj < 5.0 and Gente.relacao(n.id) < -5.0
