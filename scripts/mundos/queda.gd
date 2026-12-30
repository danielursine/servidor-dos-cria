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
	# O mesmo desenho da bolsa, de pé e virado para a câmera: dá para saber o que caiu.
	var s := Sprite3D.new()
	s.texture = Arte.tex("m_" + mat if Arte.tem("m_" + mat) else "i_material")
	s.pixel_size = 0.52 / s.texture.get_width()
	s.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	s.modulate = Color(0.92, 0.9, 0.88)
	q.add_child(s)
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
	get_child(0).position.y = 0.10 + sin(_t * 3.2) * 0.05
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
