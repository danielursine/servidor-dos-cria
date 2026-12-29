class_name Poca
extends Node3D
## Mancha no chão que fere devagar quem pisa: lava da espada, fogo da flecha.

var raio := 2.0
var _vida := 5.0
var _tic := 0.0
var _g := {}

static func criar(pos: Vector3, r: float, tempo: float, dano: float, autor: Node, nat := {"fogo": 0.5}, cor := Color("#ff7a22")) -> Poca:
	var p := Poca.new()
	Jogo.mundo.add_child(p); p.global_position = pos
	p.raio = r; p._vida = tempo
	p._g = {"dano": dano, "naturezas": nat, "origem": pos, "autor": autor, "empurra": 0.0, "cor": cor}
	Efeitos.zona(pos, r, cor, tempo)
	return p

func _physics_process(delta: float) -> void:
	_vida -= delta; _tic -= delta
	if _vida <= 0.0: queue_free(); return
	if _tic > 0.0: return
	_tic = 0.6
	Efeitos.estouro(global_position + Vector3(randf_range(-1, 1), 0.1, randf_range(-1, 1)) * raio * 0.6, _g.cor, 5, 2.2, 0.09, -3.0)
	for a: Node in get_tree().get_nodes_in_group("alvo"):
		if a.vivo() and a.global_position.distance_to(global_position) < raio + float(a.raio) * 0.5: a.levar_golpe(_g)
