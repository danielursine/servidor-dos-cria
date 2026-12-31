class_name Ovo
extends Node3D
## Ovo de aranha. Acorda quando alguém chega, incha e choca em poucos segundos; quebrado antes, não sai nada.
## O da Rainha (cura) devolve vida a ela se chocar.

const TEMPO := 6.5
var vida := 8.0
var raio := 0.55
var altura := 1.1
var estados := Estados.new()
var toca: Caverna
var cura: Node3D             ## a Rainha que botou, se foi ela
var acordado := false
var _t := TEMPO
var _bate := 0.0
var _corpo: MeshInstance3D
signal acabou

static func malha() -> Mesh:
	return Malha.guardada("ovo_aranha", func() -> Mesh:
		var m := Malha.new(); m.varia = 0.06
		m.em(Vector3(0, 0.52, 0), Vector3(4, 0, 5), Vector3(1, 1.28, 1)).bola(0.42, 10, 8, Color("#cfc4d8"), 0.06, 2)
		m.brasa()
		for i in 7: m.em(Vector3(cos(i * 2.4) * 0.37, 0.30 + 0.09 * i, sin(i * 2.4) * 0.37)).bola(0.075 - 0.004 * i, 5, 4, Color("#b4f04a"), 0.2, i)
		return m.pronta())

static func criar(t: Caverna, p: Vector3) -> Ovo:
	var o := Ovo.new(); o.toca = t; t.add_child(o); o.position = p
	o._corpo = MeshInstance3D.new(); o._corpo.mesh = malha(); o._corpo.material_override = Malha.material(); o._corpo.visibility_range_end = 40.0
	o.add_child(o._corpo); o.rotation.y = p.x * 3.0
	Teia.no(o, Vector3(0, 0.05, 0), 0.95)
	o.add_to_group("alvo")
	return o

func vivo() -> bool: return vida > 0.0
func acordar() -> void:
	if acordado: return
	acordado = true; Som.em("silvo", global_position, 1.8)

func _physics_process(delta: float) -> void:
	if vida <= 0.0: return
	if not acordado:
		if is_instance_valid(Jogo.jogador) and Jogo.jogador.global_position.distance_to(global_position) < 7.0: acordar()
		return
	_t -= delta; _bate += delta * lerpf(14.0, 4.0, _t / TEMPO)
	var s := sin(_bate) * lerpf(0.10, 0.02, _t / TEMPO)
	_corpo.scale = Vector3(1.0 + s, 1.0 - s, 1.0 + s) * lerpf(1.22, 1.0, _t / TEMPO)
	_corpo.rotation.z = s * 0.6
	if _t <= 0.0: _chocar()

func levar_golpe(g: Dictionary) -> void:
	if vida <= 0.0: return
	acordar()
	vida -= float(g.dano)
	var meio := global_position + Vector3.UP * 0.6
	Efeitos.golpe(meio, g); Efeitos.numero(meio + Vector3.UP * 0.6, float(g.dano)); Som.em("respingo", meio, 1.1)
	if vida <= 0.0: Queda.sortear([["seda_aranha", 0.35, 1, 1]], global_position); _estourar()

func _chocar() -> void:
	vida = 0.0
	for i in 1 if cura else 2: toca.nascer_filhote(global_position + Vector3(randf_range(-0.5, 0.5), 0, randf_range(-0.5, 0.5)))
	if is_instance_valid(cura) and cura.vivo(): cura.sorver(global_position)
	_estourar()

func _estourar() -> void:
	remove_from_group("alvo")
	Efeitos.estouro(global_position + Vector3.UP * 0.6, Color("#b4f04a"), 16, 4.5, 0.12, 6.0); Som.em("racha", global_position, 1.3)
	acabou.emit(); queue_free()
