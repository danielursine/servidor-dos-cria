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
var curva := 6.0             ## quanto vira atrás do alvo
var volta: Node3D            ## se definido, retorna para este nó depois de acertar
var ao_acertar := Callable() ## (pos, alvo) -> void
var gira := 0.0
var atravessa := false        ## bumerangue: não para em quem acerta e fere também na volta
var _voltando := false
var _ja: Array = []
var mao_esquerda := false    ## de que mão saiu: é para ela que volta
var modo := ""               ## "flecha" (crava ou quebra), "adaga" (vai e volta reta), "bume" (curva larga girando)
var item_voo := {}
var _t := 0.0
var _de := Vector3.ZERO; var _rumo := Vector3.FORWARD; var _lado := 1.0; var _longe := 10.0; var _dura := 1.4; var _larg := 3.6
var _gira := 0.0
var _zuniu := false           ## já passou perto do ouvido
signal retornou

## Bumerangue: gira deitado no próprio eixo e dá a volta larga, passando pelo alvo no ponto mais longe.
func curvar(rumo: Vector3, longe: float, lado: float, abre := 1.0) -> void:
	modo = "bume"; _de = global_position; _rumo = rumo.normalized(); _longe = longe; _lado = lado; _larg = clampf(longe * 0.34, 1.8, 4.2) * abre
	_dura = 0.42 + longe * 0.115; vida = _dura + 2.0

## Entre onde estava e onde vai estar: parede, tronco ou pedra no caminho.
func _barra(ate: Vector3) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(global_position, ate, 1); q.hit_from_inside = false
	return get_world_3d().direct_space_state.intersect_ray(q)

func mao_de(n: Node3D) -> Vector3: return (n as Jogador).mao_que_pega(mao_esquerda) if n is Jogador else n.global_position + Vector3.UP

func _voar_bume(delta: float) -> void:
	_t += delta / _dura
	var antes := global_position
	_gira += delta * 25.0
	if not _voltando:
		var lat := _rumo.cross(Vector3.UP).normalized() * _lado
		var alvo := _de + _rumo * _longe * sin(PI * minf(_t, 1.0)) + lat * _larg * sin(TAU * minf(_t, 1.0))
		alvo.y += 0.55 * sin(PI * minf(_t, 1.0))
		# Da metade em diante o ponto de chegada vai passando do lugar do arremesso para a mão, onde ela estiver.
		if is_instance_valid(volta): alvo += (mao_de(volta) - _de) * smoothstep(0.45, 1.0, _t)
		alvo.y = maxf(alvo.y, Jogo.mundo.altura(alvo.x, alvo.z) + 0.45)
		var b := _barra(alvo)
		if _t > 0.06 and _t < 0.9 and not b.is_empty() and not b.collider is CharacterBody3D:
			_voltando = true; Som.em("machado", b.position, 1.5); Efeitos.estouro(b.position, Color("#ffe6b0"), 6, 3.0, 0.05)
		else: global_position = alvo
		if _t >= 1.0: _voltando = true
	elif is_instance_valid(volta):
		global_position = global_position.move_toward(mao_de(volta), 19.0 * delta)
	vel = (global_position - antes) / maxf(delta, 0.001)
	var tomba := Vector3.UP.lerp(_rumo.cross(Vector3.UP).normalized() * -_lado, 0.30).normalized()
	var x := tomba.cross(_rumo).normalized()
	global_basis = Basis(x, x.cross(-tomba), tomba).orthonormalized() * Basis(Vector3.BACK, _gira * _lado)
	if int(_gira / TAU) != int((_gira - delta * 25.0) / TAU) and int(_gira / TAU) % 2 == 0: Som.em("bume_gira", global_position, 0.85 if _voltando or _t > 0.5 else 1.0)

func _voar_adaga(delta: float) -> void:
	_t += delta
	if _voltando:
		# Volta de cabo para a frente: uma curva curta logo depois do toque, e reto para a mão.
		var alvo := mao_de(volta)
		var d := alvo - global_position
		vel = vel.lerp(d.normalized() * 27.0, 1.0 - exp(-16.0 * delta))
		global_position += vel * delta
		if d.length() < 5.0: global_position = global_position.move_toward(alvo, 12.0 * delta)
		if vel.length() > 1.0: look_at(global_position - vel)
		return
	var b := _barra(global_position + vel * delta)
	if not b.is_empty():
		Som.em("metal", b.position, 1.5); Efeitos.estouro(b.position, Color("#ffd98a"), 8, 4.5, 0.045, 7.0)
		_virar_adaga(b.normal); return
	global_position += vel * delta
	_apontar()

func _virar_adaga(n := Vector3.UP) -> void:
	_voltando = true; _ja.clear(); vida = 3.0
	vel = vel.bounce(n).normalized() * 5.0 + Vector3.UP * 3.5 + global_basis.x * (-3.0 if mao_esquerda else 3.0)
	Som.em("vento", global_position, 1.5)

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
	if modo in ["bume", "adaga"]:
		if not is_instance_valid(volta): queue_free(); return
		if modo == "bume": _voar_bume(delta)
		else: _voar_adaga(delta)
		if (_voltando or _t > 0.8 and modo == "bume") and global_position.distance_to(mao_de(volta)) < 0.6 or vida < -4.0:
			retornou.emit(); queue_free(); return
		if modo == "adaga" and _voltando: return
	elif _voltando:
		if not is_instance_valid(volta):
			queue_free()
			return
		var alvo := volta.global_position + Vector3.UP
		vel = (alvo - global_position).normalized() * 24.0
		if global_position.distance_to(alvo) < 0.9:
			retornou.emit()
			queue_free()
			return
	elif is_instance_valid(persegue) and (persegue is Jogador or persegue.vivo()):
		var alvo := persegue.global_position + Vector3.UP * 0.6
		vel = vel.lerp((alvo - global_position).normalized() * vel.length(), delta * curva)
	if not modo in ["bume", "adaga"]:
		vel.y -= gravidade * delta
		if modo == "flecha":
			var b := _barra(global_position + vel * delta)
			if not b.is_empty(): _fincar(b); return
		global_position += vel * delta
		_apontar()
	if gira != 0.0:
		get_child(0).rotate_x(gira * delta)
	if _voltando and not atravessa or modo == "bume" and _voltando and vida < 0.0:
		return
	if contra_jogador:
		var j: Jogador = Jogo.jogador
		if j and not _zuniu and modo != "bume" and global_position.distance_to(j.global_position + Vector3.UP) < 3.2: _zuniu = true; Som.em("flecha_voa", global_position, 1.1)
		if j and global_position.distance_to(j.global_position + Vector3.UP * 0.9) < raio + 0.55:
			var r := j.levar_golpe(golpe)
			if r == "esquivou":
				return
			if r == "aparou" and is_instance_valid(golpe.get("autor")):
				# Aparar no tempo devolve o projétil.
				contra_jogador = false
				var golpe_de: Node3D = golpe.autor
				golpe = {"dano": float(golpe.dano) * 1.5, "naturezas": golpe.get("naturezas", {}), "origem": j.global_position, "autor": j, "empurra": 1.0}
				vel = -vel * 1.3
				if persegue: persegue = golpe_de; curva = 6.0; vida = maxf(vida, 1.5)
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
	if _voltando or modo == "bume": return
	if modo == "flecha" and global_position.y < Jogo.mundo.altura(global_position.x, global_position.z) + 0.03:
		_fincar({"position": global_position, "normal": Vector3.UP, "collider": null}); return
	if vida <= 0.0 or global_position.y < Jogo.mundo.altura(global_position.x, global_position.z) + 0.02:
		_fim(null)

## Carne, casca ou metal: o que a flecha encontra muda o som.
static func som_no_alvo(a: Node) -> String:
	if a is NoColeta: return "flecha_metal" if (a as NoColeta).def.ferramenta == "picareta" else "flecha_madeira"
	return "flecha_metal" if a is Mob and (a as Mob).def.get("metal", false) or a is CabecaSerpente else "flecha_carne"

func _fim(alvo: Node) -> void:
	if ao_acertar.is_valid():
		ao_acertar.call(global_position, alvo)
	if modo == "flecha" and alvo is Node3D: Som.em(som_no_alvo(alvo), global_position)
	if modo == "flecha" and alvo is Node3D: FlechaCravada.criar(self, alvo as Node3D, false)
	if modo == "adaga": _virar_adaga(); return
	if volta:
		_voltando = true
		_ja.clear()
	else:
		queue_free()

## O colisor da árvore e da pedra é mais gordo que o desenho: acha onde a malha começa de verdade.
func _na_casca(no: Node, p: Vector3) -> Vector3:
	if not no is NoColeta: return p
	var d := vel.normalized(); var melhor := p; var perto := 1.3
	for mi: MeshInstance3D in no.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or not mi.is_visible_in_tree(): continue
		var tm := mi.mesh.generate_triangle_mesh()
		if tm == null: continue
		var inv := mi.global_transform.affine_inverse()
		var r := tm.intersect_segment(inv * (p - d * 0.4), inv * (p + d * 1.2))
		if r.is_empty(): continue
		var q: Vector3 = mi.global_transform * (r.position as Vector3)
		if q.distance_to(p - d * 0.4) < perto: perto = q.distance_to(p - d * 0.4); melhor = q
	return melhor

## A flecha chegou em coisa dura: madeira e terra seguram; pedra quebra a haste, menos com ponta dura no tiro forte.
func _fincar(b: Dictionary) -> void:
	global_position = b.position
	var no: Node = b.collider
	set_meta("bateu", str(no.name) if no else "chão")
	while no and not no is NoColeta: no = no.get_parent()
	var pedra: bool = no is NoColeta and (no as NoColeta).def.ferramenta == "picareta"
	if ao_acertar.is_valid(): ao_acertar.call(global_position, null)
	if no is NoColeta and (no as NoColeta).def.ferramenta != "": (no as NoColeta).flechada(b.position, -vel.normalized())
	global_position = _na_casca(no, b.position)
	if pedra and not (golpe.get("pesado", false) and randf() < 0.6):
		Som.em("flecha_metal", b.position); Som.em("trinca", b.position, 1.6)
		Efeitos.estouro(b.position, Color("#ffd98a"), 9, 5.0, 0.045, 8.0)
		var n: Vector3 = b.normal
		for i in 3: Efeitos.naco(FlechaCravada.lasca(), b.position + n * 0.05, n * randf_range(1.6, 3.0) + Vector3(randf_range(-1, 1), randf_range(0.6, 2.0), randf_range(-1, 1)), 0.9, randf_range(0.8, 1.3))
	else:
		Som.em("flecha_madeira" if b.collider else "flecha_chao", b.position)
		if b.collider == null: Efeitos.estouro(b.position, Color(Jogo.mundo.def.chao[1]).lightened(0.15), 6, 2.4, 0.06, 6.0)
		FlechaCravada.criar(self, no as Node3D if no is NoColeta else Jogo.mundo, true)
	queue_free()
