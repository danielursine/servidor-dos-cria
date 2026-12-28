class_name Npc
extends Node3D
## Morador com rotina por horário. O cérebro é separado dos dados: humor, memória do
## jogador e "ja_falou" vivem em Jogo.d.npcs[id], prontos para comportamentos mais ricos.

var id := ""
var def := {}
var modelo: ModeloHumano
var inter: Interagivel
var _vel := 0.0

static func estado(nid: String) -> Dictionary:
	if not Jogo.d.npcs.has(nid):
		Jogo.d.npcs[nid] = {"conhece": false, "humor": 0.5, "falas": 0, "memoria": []}
	return Jogo.d.npcs[nid]

func montar(nid: String) -> void:
	id = nid
	def = Dados.npcs.moradores[nid]
	modelo = ModeloHumano.new()
	add_child(modelo)
	modelo.montar(def.visual)
	modelo.animador.chao = func(x: float, z: float) -> float: return Jogo.mundo.altura(x, z)
	inter = Interagivel.criar(self, Vector3.ZERO, func() -> String: return "Falar com " + str(def.nome), falar, 2.4)
	var p := destino()
	position = Vector3(p.x, Jogo.mundo.altura(p.x, p.y), p.y)
	rotation.y = randf() * TAU

func destino() -> Vector2:
	var r: Array = def.rotina
	var atual: Dictionary = r[-1]
	for x: Dictionary in r:
		if Jogo.d.hora >= float(x.hora): atual = x
	return Vector2(atual.pos[0], atual.pos[1])

func falar() -> void:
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
	elif dj < 4.0:
		var d := j.global_position - global_position
		rotation.y = lerp_angle(rotation.y, atan2(-d.x, -d.z), delta * 5.0)
	_vel = lerpf(_vel, quer, delta * 6.0)
	modelo.animar("andar" if _vel > 0.2 else "parado", _vel, delta)
