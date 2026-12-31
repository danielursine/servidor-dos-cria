class_name Abelha
extends Mob
## Abelha de Vênus. Vem de um enxame reaproveitado (nunca é refeita): a da colmeia ataca quem mexe no mel,
## a chamada pela Floreio voa do lado do jogador, pica o inimigo e some.

const MAX := 10
const FOLGA := 8.5            ## segundos que a chamada fica
static var enxame: Array[Abelha] = []
var aliada := false
var _fim := 0.0
var _pica := 0.0
var _gira := 0.0
var _alvo_dela: Node3D

## Traz n abelhas para perto de p. Usa as que estão paradas; passou do limite, não nasce mais nenhuma.
static func chamar(p: Vector3, n: int, do_jogador: bool) -> Array[Abelha]:
	enxame = enxame.filter(func(b: Variant) -> bool: return is_instance_valid(b) and not b.is_queued_for_deletion())
	var r: Array[Abelha] = []
	for i in n:
		var b := _livre()
		if b == null: break
		b.renascer(p + Vector3(cos(i * 2.4), 0.0, sin(i * 2.4)) * 0.7, do_jogador)
		r.append(b)
	return r

static func _livre() -> Abelha:
	for b in enxame:
		if b.estado != E.MORTO or b.visible: continue
		if b.get_parent() != Jogo.mundo: b.reparent(Jogo.mundo, false)
		return b
	return _nova() if enxame.size() < MAX else null

static func _nova() -> Abelha:
	var b := Abelha.new(); Jogo.mundo.add_child(b); b.montar("abelha", Vector3.ZERO); b.guardar(); enxame.append(b)
	return b

## Deixa algumas prontas enquanto o mundo carrega, para a primeira picada não engasgar.
static func aquecer(n: int) -> void:
	enxame = enxame.filter(func(b: Variant) -> bool: return is_instance_valid(b) and not b.is_queued_for_deletion())
	if enxame.size() < n: _nova()

func _sumir() -> void: visible = false; process_mode = Node.PROCESS_MODE_DISABLED
func guardar() -> void:
	estado = E.MORTO; remove_from_group("alvo"); _sumir()

func renascer(p: Vector3, do_jogador: bool) -> void:
	aliada = do_jogador; _fim = FOLGA if aliada else 16.0; _pica = randf() * 0.4; _gira = randf() * TAU; _alvo_dela = null
	process_mode = Node.PROCESS_MODE_INHERIT; visible = true
	global_position = p; casa = p; vida = float(def.vida); _lampejo = 0.0
	estados.ativos.clear(); modelo.transform = Transform3D(Basis.from_scale(Vector3.ONE * float(def.escala)), Vector3.ZERO); _empurra = Vector3.ZERO; _alt_voo = 1.1
	if aliada: remove_from_group("alvo"); _mudar(E.PERSEGUIR, 9.0)
	else:
		if not is_in_group("alvo"): add_to_group("alvo")
		_acordar_bravo(16.0)

func _physics_process(delta: float) -> void:
	if estado != E.MORTO:
		_fim -= delta
		if _fim <= 0.0:
			Efeitos.estouro(global_position, Color("#ffd86a"), 5, 1.8, 0.05, 1.0); guardar(); return
	if aliada: _ajudar(delta); return
	super(delta)
	if estado == E.MORTO: global_position.y = move_toward(global_position.y, Jogo.mundo.altura(global_position.x, global_position.z) + 0.1, delta * 5.0)
	else: _alt_voo = 0.75 if estado == E.ATACAR else 1.25

func _serve(a: Variant) -> bool:
	if not is_instance_valid(a) or not a is Mob or not a.vivo() or a.amigo > 0.0 or a.def.get("imune", false): return false
	return a._bravo > 0.0 or a.def.get("chefe", false) or a.def.comportamento in ["territorial", "noturno"]

func _ajudar(delta: float) -> void:
	var j: Jogador = Jogo.jogador
	if not is_instance_valid(j): return
	_pica -= delta; _gira += delta * 3.2
	if not _serve(_alvo_dela) or not _alvo_dela.is_in_group("alvo"):
		_alvo_dela = null; var perto := 13.0
		for a: Node in get_tree().get_nodes_in_group("alvo"):
			if _serve(a) and a.global_position.distance_to(j.global_position) < perto: perto = a.global_position.distance_to(j.global_position); _alvo_dela = a
	var ir := j.global_position + Vector3(cos(_gira) * 1.3, 1.7, sin(_gira) * 1.3)
	if _alvo_dela: ir = _alvo_dela.global_position + Vector3(cos(_gira) * 0.5, clampf(float(_alvo_dela.altura) * 0.6, 0.5, 1.7), sin(_gira) * 0.5) * Vector3(float(_alvo_dela.raio) + 0.4, 1, float(_alvo_dela.raio) + 0.4)
	var d := ir - global_position
	global_position += d.normalized() * minf(d.length() * 6.0, 9.5) * delta
	if d.length() > 0.2: rotation.y = lerp_angle(rotation.y, atan2(-d.x, -d.z), 1.0 - exp(-9.0 * delta))
	var bica := false
	if _alvo_dela and d.length() < 0.9:
		bica = _pica > 0.45
		if _pica <= 0.0:
			_pica = 0.8; bica = true
			_alvo_dela.levar_golpe({"dano": 3.0, "naturezas": {"veneno": 0.35}, "origem": global_position, "autor": j, "empurra": 0.2, "cor": Color("#ffd23c")})
			Som.em("corte", global_position, 2.0)
	modelo.animar("ataque" if bica else "andar", 3.5, delta)
