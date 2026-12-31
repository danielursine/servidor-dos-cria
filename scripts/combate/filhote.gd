class_name Filhote
extends Mob
## Filhote de aranha. Vem de ninhada reaproveitada (nunca é refeito). Pula, gruda no corpo e morde até ser sacudido:
## rolar ou bater solta.

const MAX := 8
var _grude := 0.0
var _morde := 0.0
var _lugar := Vector3.ZERO

func _mudar(e: E, t: float) -> void:
	super(e, t)
	# Só o bote que acertou de verdade recupera mais cedo: é esse que gruda.
	if e == E.RECUPERAR and _acertou and t < float(def.recupera) * 0.9: _grudar()

func _grudar() -> void:
	_acertou = false
	var j: Jogador = Jogo.jogador
	if j.global_position.distance_to(global_position) > 2.2 or get_tree().get_nodes_in_group("alvo").filter(func(a: Node) -> bool: return a is Filhote and a._grude > 0.0).size() >= 3: return
	_grude = 4.0; _morde = 0.8
	_lugar = Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * 0.30 + Vector3.UP * randf_range(0.6, 1.25)

func _physics_process(delta: float) -> void:
	if _grude <= 0.0 or estado == E.MORTO: super(delta); return
	var j: Jogador = Jogo.jogador
	_grude -= delta; _morde -= delta
	global_position = j.global_position + _lugar.rotated(Vector3.UP, j.rotation.y)
	rotation.y = j.rotation.y + atan2(_lugar.x, _lugar.z)
	modelo.animar("ataque" if _morde < 0.2 else "andar", 1.0, delta)
	j.estados.por("pegajoso", 0.2)
	if _morde <= 0.0:
		_morde = 0.8; j._tomar(float(def.dano) * 0.5, {"veneno": 0.25}); Som.em("corte", global_position, 1.9)
	if _grude <= 0.0 or j.morto or j.estado in ["rolar", "deslizar"]: soltar()

func soltar() -> void:
	_grude = 0.0
	var j: Jogador = Jogo.jogador
	_empurra = ((global_position - j.global_position) * Vector3(1, 0, 1)).normalized() * 6.0
	super._mudar(E.CAIDO, 1.3)

func levar_golpe(g: Dictionary) -> void:
	if _grude > 0.0: soltar()
	super(g)

func livre() -> bool: return not visible and estado == E.MORTO
func _sumir() -> void:
	visible = false; process_mode = Node.PROCESS_MODE_DISABLED

func guardar() -> void:
	estado = E.MORTO; _grude = 0.0; remove_from_group("alvo"); _sumir()

func renascer(p: Vector3) -> void:
	process_mode = Node.PROCESS_MODE_INHERIT; visible = true
	global_position = p; casa = p; vida = float(def.vida)
	estados.ativos.clear(); modelo.position = Vector3.ZERO; _empurra = Vector3.ZERO; _grude = 0.0; _alto = 0.4; _valto = 3.0
	if not is_in_group("alvo"): add_to_group("alvo")
	_acordar_bravo(30.0)
