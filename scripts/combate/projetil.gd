class_name Projetil
extends Node3D
## Projétil genérico: flecha, adaga arremessada, cuspe de veneno, magia.

var vel := Vector3.ZERO
var gravidade := 0.0
var vida := 3.0
var golpe := {}
var contra_jogador := false
var raio := 0.45
var persegue: Node3D
var volta: Node3D            ## se definido, retorna para este nó depois de acertar
var ao_acertar := Callable() ## (pos, alvo) -> void
var gira := 0.0
var atravessa := false        ## bumerangue: não para em quem acerta e fere também na volta
var _voltando := false
var _ja: Array = []
signal retornou

static func criar(malha: Mesh, pos: Vector3, v: Vector3) -> Projetil:
	var p := Projetil.new()
	var mi := MeshInstance3D.new()
	mi.mesh = malha
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.add_child(mi)
	Jogo.mundo.add_child(p)
	p.global_position = pos
	p.vel = v
	p._apontar()
	return p

func _apontar() -> void:
	if vel.length() > 0.1 and absf(vel.normalized().y) < 0.99:
		look_at(global_position + vel)

func _physics_process(delta: float) -> void:
	vida -= delta
	if _voltando:
		if not is_instance_valid(volta):
			queue_free()
			return
		var alvo := volta.global_position + Vector3.UP
		vel = (alvo - global_position).normalized() * 24.0
		if global_position.distance_to(alvo) < 0.9:
			retornou.emit()
			queue_free()
			return
	elif is_instance_valid(persegue) and persegue.vivo():
		var alvo := persegue.global_position + Vector3.UP * 0.6
		vel = vel.lerp((alvo - global_position).normalized() * vel.length(), delta * 6.0)
	vel.y -= gravidade * delta
	global_position += vel * delta
	_apontar()
	if gira != 0.0:
		get_child(0).rotate_x(gira * delta)
	if _voltando and not atravessa:
		return
	if contra_jogador:
		var j: Jogador = Jogo.jogador
		if j and global_position.distance_to(j.global_position + Vector3.UP * 0.9) < raio + 0.55:
			var r := j.levar_golpe(golpe)
			if r == "esquivou":
				return
			if r == "aparou" and is_instance_valid(golpe.get("autor")):
				# Aparar no tempo devolve o projétil.
				contra_jogador = false
				golpe = {"dano": float(golpe.dano) * 1.5, "naturezas": golpe.get("naturezas", {}), "origem": j.global_position, "autor": j, "empurra": 1.0}
				vel = -vel * 1.3
				return
			_fim(j)
			return
	else:
		for a: Node in get_tree().get_nodes_in_group("alvo"):
			if not a.vivo() or _ja.has(a):
				continue
			var alt: float = a.get("altura") if a.get("altura") != null else 1.0
			var p: Vector3 = a.global_position
			p.y = clampf(global_position.y, p.y - 0.3, p.y + alt)
			if global_position.distance_to(p) < raio + float(a.raio):
				_ja.append(a)
				golpe.longe = true
				golpe.erase("errou")
				a.levar_golpe(golpe)
				if golpe.get("errou", false): continue        # passou por onde ele estava
				if atravessa:
					if ao_acertar.is_valid(): ao_acertar.call(global_position, a)
					continue
				_fim(a)
				return
		if golpe.get("autor") is Jogador:
			for a: Npc in Gente.por_perto(global_position, 2.2):
				if a.vivo() and not _ja.has(a) and Vector2(a.global_position.x - global_position.x, a.global_position.z - global_position.z).length() < raio + a.raio and global_position.y < a.global_position.y + a.altura:
					_ja.append(a); a.levar_golpe(golpe); _fim(a)
					return
	if _voltando: return
	if vida <= 0.0 or global_position.y < Jogo.mundo.altura(global_position.x, global_position.z) + 0.02:
		_fim(null)

func _fim(alvo: Node) -> void:
	if ao_acertar.is_valid():
		ao_acertar.call(global_position, alvo)
	if volta:
		_voltando = true
		_ja.clear()
	else:
		queue_free()
