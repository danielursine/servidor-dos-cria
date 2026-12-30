class_name Queda
extends Node3D
## Material caído no chão. Salta, assenta e voa para o jogador quando ele chega perto.

var id := ""
var qtd := 1
var _vy := 4.0
var _vh := Vector3.ZERO
var _t := 0.0

static func soltar(mat: String, n: int, pos: Vector3) -> void:
	if n <= 0 or not is_instance_valid(Jogo.mundo): return
	var q := Queda.new()
	q.id = mat
	q.qtd = n
	var mi := MeshInstance3D.new()
	mi.mesh = Malha.guardada("queda_" + mat, func() -> Mesh:
		var m := Dados.material(mat)
		var pol := Materiais.poligono(m, 5)
		var k := 0.42 / maxf(float(m.forma.comp), float(m.forma.larg))
		for i in pol.size(): pol[i] *= k
		return Malha.new().chapa(pol, 0.09, Color(m.cor)).pronta())
	q.add_child(mi)
	Jogo.mundo.add_child(q)
	q.global_position = pos + Vector3.UP * 0.5
	q._vh = Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * 2.2

static func sortear(lista: Array, pos: Vector3, extra := 0) -> void:
	var primeiro := true
	for d: Array in lista:
		if Jogo.rng.randf() < Sorte.queda(float(d[1])):
			soltar(d[0], Jogo.rng.randi_range(int(d[2]), int(d[3])) + (extra if primeiro else 0) + Sorte.brinde(), pos)
		primeiro = false

func _physics_process(delta: float) -> void:
	_t += delta
	get_child(0).rotation.y += delta * 2.0
	var chao: float = Jogo.mundo.altura(global_position.x, global_position.z) + 0.2
	if is_instance_valid(Jogo.jogador) and _t > 0.5:
		var dif: Vector3 = Jogo.jogador.global_position + Vector3.UP * 0.8 - global_position
		if dif.length() < 0.6:
			Jogo.dar(id, qtd)
			Som.tocar("pegar")
			queue_free()
			return
		if dif.length() < 3.4:
			global_position += dif.normalized() * delta * 11.0
			return
	_vy -= 14.0 * delta
	global_position += _vh * delta + Vector3.UP * _vy * delta
	if global_position.y < chao:
		global_position.y = chao
		_vy = 0.0
		_vh = Vector3.ZERO
	if _t > 180.0: queue_free()
