class_name Mob
extends Node3D
## Bicho comum, dirigido por dados/mobs.json. Anda pela altura do terreno (sem física pesada),
## avisa antes de atacar e tromba em árvore e pedra se investir sem olhar.

signal morreu

enum E {PASSEAR, FUGIR, PERSEGUIR, AVISO, ATACAR, RECUPERAR, CAIDO, MORTO}

var id := ""
var def := {}
var vida := 20.0
var raio := 0.8
var altura := 1.0
var estados := Estados.new()
var modelo: ModeloBicho
var casa := Vector3.ZERO
var estado := E.PASSEAR
var _t := 0.0
var _dir := Vector3.FORWARD
var _vel := 0.0
var _empurra := Vector3.ZERO
var _bravo := 0.0
var _acertou := false
var _alt_voo := 0.0
var _lampejo := 0.0
var _apar := 0.0

func montar(mid: String, pos: Vector3) -> void:
	id = mid
	def = Dados.mobs[mid]
	vida = def.vida
	raio = def.raio
	altura = def.altura
	modelo = ModeloBicho.new()
	add_child(modelo)
	modelo.montar(def)
	position = pos
	casa = pos
	rotation.y = randf() * TAU
	_alt_voo = 2.0 if def.get("voa", false) else 0.0
	add_to_group("alvo")
	_mudar(E.PASSEAR, randf_range(0, 2))

func vivo() -> bool:
	return estado != E.MORTO

func _mudar(e: E, t: float) -> void:
	estado = e
	_t = t

func _physics_process(delta: float) -> void:
	var j: Jogador = Jogo.jogador
	if not is_instance_valid(j): return
	var dif := j.global_position - global_position
	dif.y = 0
	var dist := dif.length()
	# Longe do jogador o bicho dorme: economia de bateria.
	visible = dist < 75.0
	if dist > 75.0 and estado != E.MORTO: return
	if _lampejo > 0.0:
		_lampejo -= delta * 6.0
		modelo.material.set_shader_parameter("lampejo", maxf(_lampejo, 0.0))
	_t -= delta
	if estado == E.MORTO:
		modelo.animar("morto", 0, delta)
		if _t < 0.8: modelo.position.y -= delta * 0.8
		if _t <= 0.0: queue_free()
		return
	var dano := estados.passar(delta)
	if dano > 0.0: _ferir(dano)
	if estado == E.MORTO: return
	_bravo = maxf(0.0, _bravo - delta)
	global_position += _empurra * delta
	_empurra = _empurra.move_toward(Vector3.ZERO, delta * 26.0)
	var anim := "parado"
	var quer := 0.0
	if estados.parado() or estado == E.CAIDO:
		anim = "dormir" if estados.tem("dormir") else "tonto"
		if estado != E.CAIDO: _mudar(E.RECUPERAR, 0.3)
		elif _t <= 0.0: _mudar(E.PERSEGUIR, 6.0)
	elif estados.tem("calmar"):
		estado = E.PASSEAR
		_bravo = 0.0
	else:
		match estado:
			E.PASSEAR:
				if _t <= 0.0:
					_t = randf_range(1.5, 4.5)
					var volta := casa - global_position
					_dir = Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized() if volta.length() < 9.0 else volta.normalized()
					_vel = 0.0 if randf() < 0.45 else 0.35
				quer = _vel * float(def.vel)
				_notar(j, dist)
			E.FUGIR:
				_dir = _dir.lerp(-dif.normalized(), delta * 3.0).normalized()
				quer = float(def.vel) * 1.5
				if def.get("voa", false): _alt_voo = minf(_alt_voo + delta * 2.0, 5.0)
				if _t <= 0.0:
					_mudar(E.PERSEGUIR if _bravo > 0.0 and def.ataque != "" else E.PASSEAR, 3.0)
					if def.get("voa", false): _alt_voo = 2.0
			E.PERSEGUIR:
				_dir = _dir.lerp(dif.normalized(), delta * 5.0).normalized()
				quer = float(def.vel)
				anim = "andar"
				if j.morto or dist > float(def.visao) * 2.4 or _t <= 0.0 and _bravo <= 0.0: _mudar(E.PASSEAR, 1.0)
				elif dist < (7.0 if def.ataque == "investida" else 3.4) and absf(dif.normalized().signed_angle_to(_dir, Vector3.UP)) < 0.35:
					_mudar(E.AVISO, float(def.aviso))
					Som.em(def.modelo if Som.RECEITAS.has(def.modelo) else "silvo", global_position)
					Efeitos.fala(self, "!", altura + 0.7, 0.6, Color("#ff6a3a"))
			E.AVISO:
				anim = "aviso"
				if _t > 0.22: _dir = _dir.lerp(dif.normalized(), delta * 8.0).normalized()
				if _t <= 0.0:
					_acertou = false
					_mudar(E.ATACAR, 0.95 if def.ataque == "investida" else 0.34)
			E.ATACAR:
				anim = "ataque"
				quer = float(def.vel_carga)
				_vel = quer
				if not _acertou and dist < raio + 0.75:
					_acertou = true
					var r := j.levar_golpe({"dano": def.dano, "naturezas": {def.natureza: 0.7} if def.has("natureza") else {}, "origem": global_position, "autor": self, "empurra": 6.0})
					if r == "aparou": pass
					elif r == "acertou": _mudar(E.RECUPERAR, float(def.recupera) * 0.7)
				elif def.ataque == "investida" and _trombou():
					_mudar(E.CAIDO, 2.4)
					Efeitos.estouro(global_position + Vector3.UP, Color("#ffe9a8"), 10, 4.0)
					Som.em("acerto_forte", global_position)
					Caderno.anotar("bicho", "tromba_" + id, "%s investe sem olhar. Se tiver árvore no caminho, ele cai tonto." % def.nome)
				if _t <= 0.0 and estado == E.ATACAR: _mudar(E.RECUPERAR, float(def.recupera))
			E.RECUPERAR:
				if _t <= 0.0: _mudar(E.PERSEGUIR, 6.0)
	if estado == E.CAIDO or estado == E.RECUPERAR or estado == E.AVISO: quer = 0.0
	quer *= estados.lentidao()
	if estado != E.PASSEAR or quer > 0.0: _vel_real(quer, delta)
	if quer > 0.2 and anim == "parado": anim = "andar"
	rotation.y = lerp_angle(rotation.y, atan2(-_dir.x, -_dir.z), delta * 9.0)
	modelo.animar(anim, quer, delta)
	var lim := float(Jogo.mundo.tam) * 0.47
	var p2 := Vector2(global_position.x, global_position.z)
	if p2.length() > lim: p2 = p2.normalized() * lim
	var chao: float = Jogo.mundo.altura(p2.x, p2.y)
	global_position = Vector3(p2.x, lerpf(global_position.y, chao + (0.0 if estados.parado() else _alt_voo), minf(1.0, delta * (18.0 if _alt_voo == 0.0 else 4.0))), p2.y)

func _vel_real(v: float, delta: float) -> void:
	global_position += _dir * v * delta

func _trombou() -> bool:
	var p := Vector2(global_position.x, global_position.z)
	for s: Array in Jogo.mundo.solidos:
		if absf(p.x - s[0].x) < 2.0 and p.distance_to(s[0]) < raio + float(s[1]) and s[2].vivo(): return true
	return false

func _notar(j: Jogador, dist: float) -> void:
	if j.morto: return
	var v := float(def.visao) * (0.6 if j.agachado_no_mato() else 1.0)
	match str(def.comportamento):
		"territorial":
			if dist < v * 0.75: _acordar_bravo(8.0)
		"bobo":
			# Curioso: encara de longe. De perto, ou foge correndo torto, ou investe.
			if dist < v * 0.5:
				if randf() < 0.5: _acordar_bravo(10.0)
				else: _fugir(1.8)
		"medroso":
			if dist < v * 0.7: _fugir(3.0)

func _acordar_bravo(t: float) -> void:
	_bravo = t
	_mudar(E.PERSEGUIR, t)

func _fugir(t: float) -> void:
	_bravo = maxf(_bravo, 0.1)
	_mudar(E.FUGIR, t)
	Som.em("dodo" if id == "dodo" else "vento", global_position, 1.3)

## Chamado quando o jogador apara o golpe no tempo certo.
func aparado() -> void:
	_mudar(E.CAIDO, 2.6)
	_empurra = -_dir * 7.0
	_apar = 2.6

func levar_golpe(g: Dictionary) -> void:
	if not vivo(): return
	var dano := float(g.dano)
	if estado == E.CAIDO or estados.parado(): dano *= 1.5
	dano *= 1.0 + Conquistas.bonus("dano_contra_" + id)
	estados.tirar("dormir")
	estados.tirar("calmar")
	var nat: Dictionary = g.get("naturezas", {})
	estados.aplicar_golpe(nat, {str(def.get("natureza", "")): 0.7})
	var de: Vector3 = global_position - g.origem
	de.y = 0
	_empurra = de.normalized() * float(g.get("empurra", 2.0)) * (1.0 + float(nat.get("vento", 0.0)) * 2.0 + float(nat.get("peso", 0.0)))
	_lampejo = 0.8
	var forte: bool = g.get("pesado", false)
	var meio := global_position + Vector3.UP * altura * 0.6 - de.normalized() * raio * 0.5
	Som.em("acerto_forte" if forte else "acerto", global_position)
	Som.em("respingo" if def.get("mole", false) else "corte", global_position, 0.8 if forte else 1.0)
	Efeitos.estouro(meio, Color(def.get("sangue", "#b8382c")), 14 if forte else 7, 5.5 if forte else 4.0, 0.10 if forte else 0.08)
	Efeitos.estouro(meio, Color(g.get("cor", "#fff1cf")), 12 if forte else 5, 7.0 if forte else 5.0, 0.05, 4.0)
	if forte: Efeitos.clarao(meio, Color(g.get("cor", "#fff1cf")), 1.9, 0.18)
	Efeitos.numero(global_position + Vector3.UP * (altura + 0.35), dano, forte, Color("#ffc94a") if forte else Color("#ffe2a0") if dano > float(g.dano) * 1.2 else Color("#fff1cf"))
	if g.get("pesado", false) and estado != E.ATACAR: _mudar(E.RECUPERAR, 0.55)
	if def.comportamento == "medroso": _fugir(4.0)
	else:
		_bravo = 14.0
		if estado in [E.PASSEAR, E.FUGIR]: _mudar(E.PERSEGUIR, 14.0)
	_ferir(dano)

func _ferir(d: float) -> void:
	vida -= d
	if vida <= 0.0 and estado != E.MORTO:
		_mudar(E.MORTO, 2.2)
		remove_from_group("alvo")
		Queda.sortear(def.queda, global_position)
		if def.has("frasco") and Jogo.rng.randf() < float(def.frasco[1]):
			var par := Alquimia.partir(def.frasco[0])
			Jogo.dar_consumivel(par[0], par[1])
			Jogo.avisar("Você pegou: %s" % Alquimia.nome(par[0], par[1]), Color("#c8f59a"))
		Conquistas.contar(def.contador)
		Evolucao.praticar("lutador", 4.0)
		Caderno.anotar("bicho", id, "%s. Deixa: %s." % [def.nome, ", ".join(def.queda.map(func(q: Array) -> String: return Dados.material(q[0]).nome))])
		Efeitos.estouro(global_position + Vector3.UP * 0.7, Color(def.cores[1]), 18, 5.0, 0.13, 6.0)
		morreu.emit()
