class_name AranhaRainha
extends Aranha
## Dona da toca. Luta no chão, sobe parede e teto, chove teia e ovo lá de cima e despenca sobre o jogador.
## Teia aparada volta e prende ela; tiro certeiro derruba do teto.

var toca: Caverna
var centro := Vector3.ZERO
var modo := "dorme"           ## dorme, chao, subir, teto, mira, cair
var _tm := 0.0
var _caminho: Array = []      ## [ponto, frente, cima] da escalada
var _ato := 0.0
var _atos := 0
var _marca := Vector3.ZERO
var _rede: Node3D

func reinar(t: Caverna, p: Vector3) -> void:
	toca = t; centro = p
	montar("aranha_rainha", p)
	add_to_group("chefe")
	_ao_teto(p)
	# Um lume no ventre: no breu ela precisa ser lida no teto antes de despencar.
	var l := OmniLight3D.new(); l.light_color = Color("#ff5a6a"); l.light_energy = 1.4; l.omni_range = 6.5; l.position = Vector3(0, 2.9, 0.6); add_child(l)

## Quem foge deixa ela descansar: volta ao teto inteira.
func deitar() -> void:
	if not vivo(): return
	if is_instance_valid(_rede): _rede.queue_free()
	modo = "dorme"; vida = float(def.vida); estados.ativos.clear(); estado = 0 as E; _lampejo = 0.0
	_ao_teto(centro)

func fase() -> int: return 2 if vida < float(def.vida) * 0.5 else 1
func placa() -> Dictionary:
	var j: Jogador = Jogo.jogador
	if modo == "dorme" or not vivo() or j.global_position.distance_to(centro) > 30.0: return {}
	return {"nome": def.nome, "titulo": "Senhora da toca", "nivel": nivel, "fase": fase(), "total": 2, "fases": [0.5], "trechos": [[maxf(vida, 0.0), float(def.vida)]]}

func _girar(frente: Vector3, cima: Vector3) -> void:
	var z := -frente.normalized(); var x := cima.cross(z).normalized()
	global_basis = Basis(x, z.cross(x), z).orthonormalized()

func _ao_teto(p: Vector3) -> void:
	global_position = Vector3(p.x, toca.teto(p.x, p.z) - 0.15, p.z)
	_girar(_dir if absf(_dir.y) < 0.1 and _dir.length() > 0.1 else Vector3.FORWARD, Vector3.DOWN)

func _physics_process(delta: float) -> void:
	var j: Jogador = Jogo.jogador
	if not is_instance_valid(j): return
	var d := (j.global_position - global_position) * Vector3(1, 0, 1)
	var perto := j.global_position.distance_to(centro)
	if modo == "dorme":
		visible = d.length() < 45.0
		modelo.animar("parado", 0.0, delta)
		if perto < 13.0 or _lampejo > 0.0: _acordar()
		return
	if estado == E.MORTO: super(delta); return
	if perto > 27.0: vida = minf(float(def.vida), vida + delta * 6.0)
	if modo == "chao":
		_tm -= delta
		super(delta)
		_empurra *= 0.7
		if estado != E.CAIDO and is_instance_valid(_rede): _rede.queue_free()
		if _tm <= 0.0 and estado == E.PERSEGUIR and perto < 20.0 and not estados.tem("teia"): _subir()
		return
	if _lampejo > 0.0: _lampejo -= delta * 6.0; modelo.material.set_shader_parameter("lampejo", maxf(_lampejo, 0.0))
	_sacudir(delta)
	var dano := estados.passar(delta)
	if dano > 0.0: _ferir(dano)
	if estado == E.MORTO: return
	_tm -= delta
	match modo:
		"subir":
			var u := clampf(1.0 - _tm / 2.0, 0.0, 1.0) * (_caminho.size() - 1); var i := mini(int(u), _caminho.size() - 2); var k := u - i
			global_position = (_caminho[i][0] as Vector3).lerp(_caminho[i + 1][0], k)
			var q := Quaternion(_base_de(_caminho[i])).slerp(Quaternion(_base_de(_caminho[i + 1])), k)
			global_basis = Basis(q)
			modelo.animar("andar", 6.0, delta)
			if _tm <= 0.0: modo = "teto"; _tm = 8.0; _ato = 0.6; _atos = 0; _dir = d.normalized()
		"teto":
			_ato -= delta
			var anda := d.length() > 2.5 and _ato > 0.5
			_dir = _dir.lerp(d.normalized(), 1.0 - exp(-4.0 * delta)).normalized()
			var p := global_position + (_dir * 3.4 * delta if anda else Vector3.ZERO)
			if toca.beira(Vector2(p.x, p.z)) < 3.0: p = global_position
			_ao_teto(p)
			modelo.animar("cuspe" if _ato < 0.5 else "andar" if anda else "parado", 3.4 if anda else 0.0, delta)
			if _ato <= 0.0:
				_atos += 1; _ato = 1.7 if fase() == 2 else 2.2
				if _atos % 2 == 1: _chover(j)
				else: _botar()
			if _tm <= 0.0 or j.morto:
				modo = "mira"; _tm = 0.95; _marca = Vector3(j.global_position.x, toca.chao(j.global_position.x, j.global_position.z), j.global_position.z)
				if toca.beira(Vector2(_marca.x, _marca.z)) < 2.2: _marca = Vector3(centro.x, toca.chao(centro.x, centro.z), centro.z)
				Efeitos.zona(_marca, 3.6, Color("#ff5a4a"), 0.95); Som.em("silvo", global_position, 0.6)
		"mira":
			_ao_teto(global_position.lerp(_marca, 1.0 - exp(-9.0 * delta)))
			modelo.animar("aviso", 0.0, delta)
			if _tm <= 0.0: modo = "cair"; _tm = 0.32
		"cair": _cair_no_chao(delta, j)

func _base_de(c: Array) -> Basis:
	var z: Vector3 = -(c[1] as Vector3).normalized(); var x: Vector3 = (c[2] as Vector3).cross(z).normalized()
	return Basis(x, z.cross(x), z).orthonormalized()

func _acordar() -> void:
	modo = "mira"; _tm = 1.1; _bravo = 60.0
	_marca = Vector3(centro.x, toca.chao(centro.x, centro.z), centro.z)
	Som.tocar("rugido", 1.3); Jogo.principal.tremer(0.4); Jogo.avisar(def.nome, Color("#ff8a6a"))
	Efeitos.zona(_marca, 3.6, Color("#ff5a4a"), 1.1)

## Corre até a parede mais perto, vira para cima e segue de ponta-cabeça até perto do meio.
func _subir() -> void:
	var fora := ((global_position - centro) * Vector3(1, 0, 1)); fora = fora.normalized() if fora.length() > 0.5 else Vector3.RIGHT
	var w := global_position
	for i in 40:
		if toca.beira(Vector2(w.x, w.z) + Vector2(fora.x, fora.z) * 0.6) < 0.9: break
		w += fora * 0.6
	var baixo := Vector3(w.x, toca.chao(w.x, w.z), w.z); var dentro := w - fora * 3.0
	var alto := Vector3(w.x, toca.teto(dentro.x, dentro.z) - 1.4, w.z)
	var c := Vector3(dentro.x - fora.x * 1.5, 0, dentro.z - fora.z * 1.5); c.y = toca.teto(c.x, c.z) - 0.15
	_caminho = [[global_position, fora, Vector3.UP], [baixo, fora, Vector3.UP], [baixo.lerp(alto, 0.3) , Vector3.UP, -fora], [alto, Vector3.UP, -fora], [c, -fora, Vector3.DOWN]]
	modo = "subir"; _tm = 2.0; Som.em("silvo", global_position, 0.8)

func _chover(j: Jogador) -> void:
	var n := 3 if fase() == 2 else 1
	for i in n:
		var lado := global_basis.x * (i - (n - 1) * 0.5) * 2.6
		var p := Teia.cuspir(self, j.global_position + Vector3.UP * 0.8 + lado, 14.0, 3.0, 1.0)
		p.global_position = global_position + Vector3.DOWN * 1.2; p.vel = (j.global_position + Vector3.UP * 0.8 + lado - p.global_position).normalized() * 14.0
		p.vida = 2.0
		p.ao_acertar = func(pos: Vector3, a: Node) -> void:
			Efeitos.estouro(pos, Color("#efeaff"), 9, 3.2, 0.06, 2.0); Som.em("respingo", pos, 1.7)
			if a == null and is_instance_valid(toca): Teia.estender(Vector3(pos.x, toca.chao(pos.x, pos.z), pos.z), 1.8, 7.0, self, toca)

func _botar() -> void:
	if toca.ovos_dela() >= (4 if fase() == 2 else 3): return
	for i in fase():
		var a := randf() * TAU; var p := Vector2(global_position.x, global_position.z) + Vector2.from_angle(a) * randf_range(1.5, 4.0)
		if toca.beira(p) < 1.5: p = Vector2(centro.x, centro.z) + Vector2.from_angle(a) * 3.0
		var o := Ovo.criar(toca, Vector3(p.x, global_position.y - 1.5, p.y)); o.cura = self; o.vida = 12.0; o.acordar()
		o.create_tween().tween_property(o, "position:y", toca.chao(p.x, p.y), 0.55).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)

## Ovo dela que chocou devolve um pouco de vida.
func sorver(de: Vector3) -> void:
	var q := float(def.vida) * 0.05
	vida = minf(float(def.vida), vida + q)
	Efeitos.fio(de + Vector3.UP * 0.6, self, 0.8); Efeitos.numero(global_position + Vector3.UP * altura, q, false, Color("#8ae07a"))

func _cair_no_chao(delta: float, j: Jogador) -> void:
	var chao := toca.chao(global_position.x, global_position.z)
	global_position.y = move_toward(global_position.y, chao, delta * 38.0)
	_girar(_dir, Vector3.UP)
	modelo.animar("ataque", 0.0, delta)
	if global_position.y > chao + 0.02: return
	var tonta := _tm < -50.0
	modo = "chao"; _tm = 8.0 if fase() == 2 else 10.0; _alto = 0.0; _valto = 0.0; _vmolda -= 9.0
	Som.em("explode", global_position, 0.8); Jogo.principal.tremer(0.5)
	Efeitos.anel(global_position + Vector3.UP * 0.2, 3.8, Color("#c8a0b8"), 0.4); Efeitos.estouro(global_position, Color("#8a7a8a"), 22, 5.0, 0.2, 6.0)
	if tonta: _mudar(E.CAIDO, 3.6); return
	if ((j.global_position - global_position) * Vector3(1, 0, 1)).length() < 3.6 and j.is_on_floor():
		j.levar_golpe({"dano": float(def.dano) * 1.5, "origem": global_position, "autor": self, "empurra": 9.0, "inaparavel": true})
	_mudar(E.RECUPERAR, 1.2); _bravo = 60.0; casa = centro

func _derrubar() -> void:
	modo = "cair"; _tm = -99.0; _bravo = 60.0
	Efeitos.fala(self, "Caiu!", 1.0, 1.2, Color("#ffe27a"))

func _prender() -> void:
	if modo != "chao": _derrubar()
	else: _mudar(E.CAIDO, 4.5)
	_bravo = 60.0
	if is_instance_valid(_rede): _rede.queue_free()
	_rede = Teia.casulo(2.1, 1.2); add_child(_rede)
	Efeitos.fala(self, "Presa na própria teia!", altura + 0.6, 1.8, Color("#efeaff"))
	Caderno.anotar("bicho", "rainha_teia", "A teia da Rainha volta se eu aparar no tempo. Presa nela mesma, ela apanha mais.")

func _soltar_teia() -> void:
	var j: Jogador = Jogo.jogador
	for i in fase(): Teia.cuspir(self, j.global_position + Vector3.UP * 0.8 + global_basis.x * (i - (fase() - 1) * 0.5) * 2.4, 14.0, 3.0, 1.0)

func aparado() -> void:
	# Teia aparada não a derruba na hora: quem prende é a própria teia, quando volta.
	if estado == E.ATACAR: super()

func levar_golpe(g: Dictionary) -> void:
	if not vivo(): return
	if modo == "dorme": _lampejo = 1.0
	var antes := estado; var t := _t
	super(g)
	_empurra *= 0.15; _alto = 0.0; _valto = 0.0
	if not vivo(): return
	if estado == E.RECUPERAR and antes != E.CAIDO: estado = antes; _t = t
	if float((g.get("naturezas", {}) as Dictionary).get("teia", 0.0)) > 0.3 and g.get("autor") is Jogador: estados.tirar("teia"); _prender()
	elif modo in ["teto", "mira"] and g.get("longe", false): _derrubar()

func _ferir(d: float) -> void:
	super(d)
	if vivo(): return
	if modo != "chao":
		modo = "chao"; _girar(_dir, Vector3.UP)
		create_tween().tween_property(self, "global_position:y", toca.chao(global_position.x, global_position.z), 0.4).set_ease(Tween.EASE_IN)
	_t = 4.0
	if is_instance_valid(_rede): _rede.queue_free()
	toca.rainha_caiu()
