class_name Npc
extends Node3D
## Morador com rotina por horário. O cérebro é separado dos dados: humor, memória do
## jogador e "ja_falou" vivem em Jogo.d.npcs[id], prontos para comportamentos mais ricos.

var id := ""
var def := {}
var modelo: ModeloHumano
var inter: Interagivel
var _vel := 0.0
var _gesto := "parado"
var _troca := 0.0
var _batida := 3.0
var _ouvindo := 0.0        ## segundos de conversa que ainda restam

static func estado(nid: String) -> Dictionary:
	if not Jogo.d.npcs.has(nid):
		Jogo.d.npcs[nid] = {"conhece": false, "humor": 0.5, "falas": 0, "memoria": []}
	return Jogo.d.npcs[nid]

func montar(nid: String) -> void:
	id = nid
	def = Dados.npcs.moradores[nid]
	modelo = ModeloHumano.new()
	add_child(modelo)
	modelo.montar(def.visual, 0.006, true)
	modelo.animador.chao = func(x: float, z: float) -> float: return Jogo.mundo.altura(x, z)
	preparar(modelo, def.visual)
	inter = Interagivel.criar(self, Vector3.ZERO, func() -> String: return "Falar com " + str(def.nome), falar, 2.4)
	var p := destino()
	position = Vector3(p.x, Jogo.mundo.altura(p.x, p.y), p.y)
	rotation.y = randf() * TAU

## Diz ao animador o que a pessoa traz nas mãos.
static func preparar(m: ModeloHumano, visual: Dictionary) -> void:
	var it: Array = visual.get("itens", [])
	var a := m.animador
	if "lanca" in it or "cajado" in it or "vassoura" in it: a.empunha = "haste"
	elif "martelo" in it or "picareta" in it: a.empunha = "martelo"
	a.segura = "caixa" if "caixa" in it else "cesta" if "cesta" in it else "ombro" if "picareta" in it else ""

func destino() -> Vector2:
	var r := passo()
	return Vector2(r.pos[0], r.pos[1])

func passo() -> Dictionary:
	var r: Array = def.rotina
	var atual: Dictionary = r[-1]
	for x: Dictionary in r:
		if Jogo.d.hora >= float(x.hora): atual = x
	return atual

func falar() -> void:
	_ouvindo = 5.0
	var e := estado(id)
	e.conhece = true
	var falas: Array = def.noite if Jogo.de_noite() and randf() < 0.6 else def.falas
	var t: String = falas[int(e.falas) % falas.size()]
	e.falas = int(e.falas) + 1
	Caderno.anotar("gente", "conheci_" + id, "%s, de %s." % [def.nome, Dados.mundos[def.mundo].nome], false)
	if def.has("ensina") and int(e.falas) == 3:
		t = "Você volta sempre. Toma: uma palavra pequena, pra não tropeçar no escuro."
		Magia.aprender(def.ensina, 2)
	Jogo.ui.abrir_dialogo(self, t)

func _process(delta: float) -> void:
	var j: Node3D = Jogo.jogador
	if not is_instance_valid(j): return
	var dj := global_position.distance_to(j.global_position)
	visible = dj < 70.0
	if not visible: return
	var p := destino()
	var alvo := Vector3(p.x, 0, p.y) - Vector3(position.x, 0, position.z)
	var quer := 0.0
	if alvo.length() > 0.5 and dj > 2.2:
		quer = 1.5
		rotation.y = lerp_angle(rotation.y, atan2(-alvo.x, -alvo.z), delta * 6.0)
		position += alvo.normalized() * _vel * delta
		position.y = Jogo.mundo.altura(position.x, position.z)
	else:
		var olha := Vector3.ZERO
		if dj < 4.0: olha = j.global_position - global_position
		elif passo().has("olha"): olha = Vector3(passo().olha[0], 0, passo().olha[1]) - global_position
		if olha != Vector3.ZERO: rotation.y = lerp_angle(rotation.y, atan2(-olha.x, -olha.z), 1.0 - exp(-5.0 * delta))
	_vel = lerpf(_vel, quer, delta * 6.0)
	_ouvindo = maxf(_ouvindo - delta, 0.0)
	modelo.falando = _ouvindo > 0.0
	var gesto := "andar" if _vel > 0.2 else _fazer(delta, dj)
	modelo.animar(gesto, _vel, delta)
	# Faísca no instante em que o martelo encontra a bigorna.
	if gesto == "martelar" and dj < 24.0:
		var bate := fposmod(modelo.animador.tempo / float(modelo.animador.LACO.martelar), 1.0) * 3.0
		if _batida < 1.7 and bate >= 1.7: Efeitos.estouro(global_position - global_basis.z * 0.8 + Vector3.UP * 0.95, Color("#ffc46a"), 9, 3.4, 0.035, 8.0)
		_batida = bate

## Parado no lugar: trabalha no ofício ou alterna gestos. Com alguém perto, para e dá atenção.
func _fazer(delta: float, dj: float) -> String:
	if _ouvindo > 0.0: return "conversar"
	var of := str(def.get("oficio", ""))
	var trabalha := of in ["martelar", "garimpar", "varrer", "colher", "brincar"]
	if trabalha and not Jogo.de_noite(): return of if dj > 3.0 else "parado"
	_troca -= delta
	if _troca <= 0.0:
		_troca = randf_range(3.5, 8.0)
		var l := of.split(" ", false)
		_gesto = "parado" if trabalha or l.is_empty() or _gesto != "parado" else l[randi() % l.size()]
	return _gesto
