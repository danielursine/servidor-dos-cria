class_name FlechaCravada
extends Node3D
## Flecha que ficou no tronco, no chão ou no bicho. Treme ao fincar; quem passa perto recolhe.

const MAXIMO := 14
static var _todas: Array = []
var _t := 0.0
var _uid := -1
var _pega := true
var _leve := false      ## flecha com pena de mensageiro: solta-se e volta sozinha para a aljava

static func lasca() -> Mesh:
	return Malha.guardada("lasca_flecha", func() -> Mesh: return Malha.new().cilindro(0.011, 0.008, 0.20, 4, Color("#b08a5a")).pronta())

static func criar(p: Projetil, onde: Node3D, pega: bool) -> void:
	var f := FlechaCravada.new()
	var mi := MeshInstance3D.new(); mi.mesh = (p.get_child(0) as MeshInstance3D).mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.visibility_range_end = 45.0
	f.add_child(mi)
	f._pega = pega; f._uid = int(p.item_voo.get("uid", -1)); f._leve = p.golpe.get("volta_leve", false)
	onde.add_child(f)
	var d := p.vel.normalized() if p.vel.length() > 0.1 else -p.global_basis.z
	f.global_transform = Transform3D(p.global_basis.orthonormalized(), p.global_position - d * (0.30 if pega else 0.22))
	_todas = _todas.filter(func(x: Variant) -> bool: return is_instance_valid(x))
	_todas.append(f)
	if _todas.size() > MAXIMO: (_todas.pop_front() as Node).queue_free()

func _process(delta: float) -> void:
	_t += delta
	if _t < 0.5: (get_child(0) as Node3D).rotation = Vector3(sin(_t * 70.0), cos(_t * 61.0), 0) * 0.07 * (1.0 - _t * 2.0)
	if _t > (28.0 if _pega else 6.0): queue_free(); return
	var j: Jogador = Jogo.jogador
	if not _pega or _t < 0.7 or not is_instance_valid(j): return
	var d := j.global_position + Vector3.UP * 0.9 - global_position
	if _leve:
		if _t < 1.1: return
		top_level = true
		look_at(global_position - d + Vector3(0, 0.001, 0.001)); global_position += d.normalized() * minf(17.0 * delta, d.length())
	if d.length() < (0.7 if _leve else 1.7): _recolher()

func _recolher() -> void:
	var it := Jogo.item(_uid)
	if not it.is_empty(): it.municao = int(it.get("municao", 0)) + 1
	Som.tocar("menu", 1.5, 0.5)
	queue_free()
