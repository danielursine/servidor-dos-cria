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
	var mi := MeshInstance3D.new()
	mi.mesh = Explosao.pano(pos, r * 1.2)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mt := Ambiente._mat("poca"); mi.material_override = mt
	mt.set_shader_parameter("luz", cor.lerp(Color("#fff0b0"), 0.55)); mt.set_shader_parameter("luz2", cor.darkened(0.12).lerp(Color("#d8300a"), 0.45) if cor.r > 0.8 else cor.darkened(0.2))
	mt.set_shader_parameter("sorte", randf() * 9.0)
	mt.set_shader_parameter("casca", 0.0 if float(nat.get("fogo", 0.0)) > 0.0 else 1.0)
	p.add_child(mi)
	mi.create_tween().tween_method(func(x: float) -> void: mt.set_shader_parameter("t", x), 0.0, 1.0, tempo)
	Efeitos.clarao(pos + Vector3.UP * 0.8, cor, r * 2.6, minf(tempo, 1.2))
	return p

func _physics_process(delta: float) -> void:
	_vida -= delta; _tic -= delta
	if _vida <= 0.0: queue_free(); return
	if _tic > 0.0: return
	_tic = 0.6
	Efeitos.estouro(global_position + Vector3(randf_range(-1, 1), 0.1, randf_range(-1, 1)) * raio * 0.6, _g.cor, 5, 2.2, 0.09, -3.0)
	for a: Node in get_tree().get_nodes_in_group("alvo"):
		if a.vivo() and a.global_position.distance_to(global_position) < raio + float(a.raio) * 0.5: a.levar_golpe(_g)
