class_name Morcego
extends Mob
## Morcego gigante. Dorme pendurado na gruta ou numa árvore, acorda de noite e ataca do alto:
## voo rasante, grito e mergulho. Foge de luz e de fogo; quem apara o derruba.

enum M {PENDURADO, VOAR, MIRAR, GRITO, RASANTE, PAIRAR, SUBIR, MERGULHO, CAIDO, POUSAR, IR_EMBORA}
const ALTO := 3.9
const DENTE := 0.16          ## chance do dente; o sétimo morcego sempre dá um

var modo := M.PENDURADO
var gruta: Node3D
var _tm := 0.0
var _v := Vector3.ZERO
var _ang := 0.0
var _sentido := 1.0
var _poleiro := Transform3D.IDENTITY
var _fila: Array[int] = []
var _rumo := Vector3.FORWARD
var _bateu := false
var _na_luz := 0.0
var _asa := 0.0
var _q := 0.0

func _novo_modelo() -> ModeloBicho: return ModeloMorcego.new()

## pos é o meio do corpo pendurado; giro é para onde a barriga olha.
func empoleirar(pos: Vector3, giro: float, casa_dele: Node3D = null) -> void:
	montar("morcego", pos)
	gruta = casa_dele
	rotation = Vector3(0, giro, 0)
	_poleiro = transform
	_alt_voo = 0.0
	_sentido = 1.0 if randf() < 0.5 else -1.0
	for i in 40: modelo.animar("pendurado", 0.0, 0.05)

## Solto no ar, sem galho: já nasce caçando (modo criativo).
func soltar(pos: Vector3) -> void:
	empoleirar(pos + Vector3.UP * ALTO, 0.0)
	_ir(M.VOAR, 3.0)

static func noite() -> bool: return float(Jogo.d.hora) >= 19.0 or float(Jogo.d.hora) < 5.2

func _ir(m: M, t: float) -> void:
	modo = m
	_tm = t
	estado = E.CAIDO if m == M.CAIDO else E.PERSEGUIR if m != M.PENDURADO else E.PASSEAR

func _physics_process(delta: float) -> void:
	var j: Jogador = Jogo.jogador
	if not is_instance_valid(j): return
	var dif := j.global_position + Vector3.UP - global_position
	var dist := dif.length()
	visible = dist < 75.0
	if not visible and estado != E.MORTO:
		if modo == M.IR_EMBORA: queue_free()
		return
	if _lampejo > 0.0:
		_lampejo -= delta * 6.0
		modelo.material.set_shader_parameter("lampejo", maxf(_lampejo, 0.0))
	_sacudir(delta)
	var chao: float = Jogo.mundo.altura(global_position.x, global_position.z)
	if estado == E.MORTO:
		_t -= delta
		_cair_no_chao(delta, chao)
		if _t < 0.7: scale = Vector3.ONE * maxf(0.05, _t / 0.7)
		if _t <= 0.0: queue_free()
		return
	var dano := estados.passar(delta)
	if dano > 0.0: _ferir(dano)
	if estado == E.MORTO: return
	if estados.parado() and modo != M.CAIDO and modo != M.PENDURADO: derrubar(1.0)
	_tm -= delta
	_empurra = _empurra.move_toward(Vector3.ZERO, delta * 20.0)
	global_position += _empurra * delta
	var anim := "voar"
	var perto: bool = _abrigado(j.global_position)
	match modo:
		M.PENDURADO:
			anim = "pendurado"
			if j.morto or estados.tem("calmar"): pass
			elif dist < float(def.visao) * (0.55 if not noite() else 1.0) * (0.6 if j.agachado_no_mato() else 1.0) and (gruta == null or perto or dist < 6.0): acordar()
		M.VOAR:
			var r := 3.0 if perto else 6.5
			_ang += _sentido * delta * float(def.vel) / r
			var c := gruta.global_position if perto and gruta else j.global_position
			var alto := 3.1 if perto else ALTO
			if _claro(j, delta): r = 9.0; alto = 5.5
			_voar_para(c + Vector3(cos(_ang) * r, alto + 0.35 * sin(_ang * 2.0), sin(_ang) * r), float(def.vel), 16.0, delta)
			if j.morto or estados.tem("calmar") or _na_luz > 7.0 or dist > 34.0 or gruta and not noite() and not perto and dist > 13.0: _ir(M.POUSAR, 12.0)
			elif _tm <= 0.0 and _na_luz <= 0.0 and dist < 14.0: _armar()
		M.MIRAR:
			anim = "grito" if _tm > 0.12 else "rasante"
			_v = _v.move_toward(Vector3(-dif.x, 1.2, -dif.z).normalized() * 1.6, delta * 22.0)
			_olhar(dif, delta * 9.0)
			if _tm <= 0.0:
				_bateu = false
				_rumo = (dif * Vector3(1, 0, 1)).normalized()
				_ir(M.RASANTE, 1.25 if not perto else 0.75)
				Som.em("vento_forte", global_position, 1.5)
		M.RASANTE:
			anim = "rasante"
			# Mergulha até a altura do peito, passa reto e só então sobe.
			var h := chao + 0.95 - global_position.y
			_v = _v.move_toward(_rumo * float(def.vel_carga) + Vector3.UP * clampf(h * 5.0, -11.0, 11.0), delta * 70.0)
			_morder(j, 1.0)
			if _tm <= 0.0: _ir(M.PAIRAR, float(def.recupera))
		M.PAIRAR:
			# A hora de revidar: cansado, baixo e virando devagar.
			_v = _v.move_toward(Vector3(dif.x, 0, dif.z).normalized() * 1.4 + Vector3.UP * (chao + 1.25 - global_position.y) * 3.0, delta * 26.0)
			_olhar(dif, delta * 4.0)
			if _tm <= 0.0: _ir(M.VOAR, randf_range(1.6, 2.8)); _ang = _angulo(j)
		M.GRITO:
			anim = "grito"
			_v = _v.move_toward(Vector3.UP * (chao + 2.3 - global_position.y) * 2.0, delta * 18.0)
			_olhar(dif, delta * 9.0)
			if _tm <= 0.0: _gritar(j, dif)
		M.SUBIR:
			var topo := j.global_position + Vector3.UP * (3.4 if perto else 7.0)
			_voar_para(topo, 11.0, 40.0, delta)
			if _tm <= 0.45 and _rumo != Vector3.ZERO:
				_rumo = Vector3.ZERO
				_poso = j.global_position
				Efeitos.zona(_poso, 1.9, Color("#c03050"), 0.45)
				Som.em("guincho", global_position, 1.35)
			if _tm <= 0.0: _bateu = false; _ir(M.MERGULHO, 1.2)
		M.MERGULHO:
			anim = "mergulho"
			_v = (_poso + Vector3.UP * 0.3 - global_position).normalized() * 18.0
			_olhar(_poso - global_position, delta * 12.0)
			_morder(j, 1.4)
			if global_position.distance_to(_poso) < 0.9 or global_position.y < chao + 0.5 or _tm <= 0.0: _espatifar(j)
		M.CAIDO:
			anim = "caido"
			_cair_no_chao(delta, chao)
			if estados.parado(): _tm = maxf(_tm, 0.4)
			if _tm <= 0.0: _ir(M.VOAR, 2.2); _v = Vector3.UP * 5.0; _ang = _angulo(j)
		M.POUSAR:
			_voar_para(_poleiro.origin - Vector3.UP * 0.2, float(def.vel), 18.0, delta)
			if global_position.distance_to(_poleiro.origin) < 0.6 or _tm <= 0.0:
				transform = _poleiro
				_v = Vector3.ZERO; _na_luz = 0.0
				vida = minf(float(def.vida), vida + float(def.vida) * 0.4)
				_ir(M.PENDURADO, 0.0)
		M.IR_EMBORA:
			_voar_para(global_position + Vector3(-dif.x, 9.0, -dif.z).normalized() * 9.0, 10.0, 14.0, delta)
			if _tm <= 0.0: queue_free()
	if modo != M.CAIDO: _q = 0.0
	if modo not in [M.PENDURADO, M.CAIDO]:
		global_position += _v * estados.lentidao() * delta
		if modo in [M.VOAR, M.POUSAR, M.SUBIR, M.IR_EMBORA]: _olhar(_v, delta * 6.0)
		_respeitar_parede()
		global_position.y = maxf(global_position.y, chao + 0.55)
		var lim := float(Jogo.mundo.tam) * 0.47
		if Vector2(global_position.x, global_position.z).length() > lim and modo != M.IR_EMBORA:
			var p := Vector2(global_position.x, global_position.z).normalized() * lim
			global_position.x = p.x; global_position.z = p.y
		if anim == "voar":
			_asa -= delta
			if _asa <= 0.0: _asa = 0.62; Som.em("asa", global_position)
	modelo.animar(anim, _v.length() if anim == "voar" else 1.0 if anim == "caido" and _tm < 0.7 else 0.0, delta)

var _poso := Vector3.ZERO

# ---------------------------------------------------------------- voo
func _angulo(j: Node3D) -> float: return atan2(global_position.z - j.global_position.z, global_position.x - j.global_position.x)

func _olhar(d: Vector3, k: float) -> void:
	if Vector2(d.x, d.z).length() < 0.2: return
	var antes := rotation.y
	rotation.y = lerp_angle(rotation.y, atan2(-d.x, -d.z), minf(1.0, k))
	rotation.x = lerp_angle(rotation.x, 0.0, minf(1.0, k))
	# Deita na curva, como quem voa de verdade.
	rotation.z = lerp_angle(rotation.z, clampf(angle_difference(antes, rotation.y) * 9.0, -0.6, 0.6), minf(1.0, k * 0.6))

func _abrigado(p: Vector3) -> bool:
	return gruta != null and Vector2(p.x - gruta.global_position.x, p.z - gruta.global_position.z).length() < 6.4

## Parede não se atravessa: entra e sai da gruta pela boca, e passa por cima do morro.
func _voar_para(alvo: Vector3, v: float, acel: float, delta: float) -> void:
	if gruta:
		var l := gruta.to_local(global_position)
		var dentro := Vector2(l.x, l.z).length() < 7.6 and l.y < 5.5
		var quer := _abrigado(alvo)
		if dentro and not quer: alvo = gruta.to_global(Vector3(0, 1.9, 10.5 if absf(l.x) < 1.3 else 3.4))
		elif quer and not dentro: alvo = gruta.to_global(Vector3(0, 1.9, 5.0) if l.z > 6.5 and absf(l.x) < 1.6 and l.y < 3.6 else Vector3(0, 2.2, 11.5))
		elif not dentro and Vector2(l.x, l.z).length() < 10.5 and l.z < 7.0: alvo.y = maxf(alvo.y, gruta.global_position.y + 9.0)
	_v = _v.move_toward((alvo - global_position).limit_length(1.0) * v, acel * delta)

## Sala da gruta: por dentro não passa do miolo, por fora não entra na pedra. Só a boca é livre.
func _respeitar_parede() -> void:
	for g: Node3D in Jogo.mundo.grutas:
		var l := g.to_local(global_position)
		var r := Vector2(l.x, l.z).length()
		if r > 9.0 or l.y > 6.5: continue
		if l.z > 0.0 and absf(l.x) < 1.5: continue
		var dentro := r < 6.4 and l.y < 5.0
		if dentro and r > 4.7 or not dentro and r < 8.6:
			var k := (4.7 if dentro else 8.6) / maxf(r, 0.1)
			l.x *= k; l.z *= k
		if dentro: l.y = minf(l.y, 3.7)
		global_position = g.to_global(l)

func _cair_no_chao(delta: float, chao: float) -> void:
	_q += 24.0 * delta
	var y := global_position.y - _q * delta
	if y <= chao + 0.42:
		if _q > 5.0:
			Efeitos.estouro(global_position, Color(Jogo.mundo.def.chao[1]).lightened(0.2), 10, 3.0, 0.12, 4.0)
			Som.em("acerto_forte", global_position, 0.8)
		_q = 0.0
		y = chao + 0.42
	global_position.y = y
	rotation.x = lerp_angle(rotation.x, 0.0, minf(1.0, delta * 6.0)); rotation.z = lerp_angle(rotation.z, 0.0, minf(1.0, delta * 6.0))

# ---------------------------------------------------------------- caça
func acordar() -> void:
	if modo != M.PENDURADO: return
	_v = Vector3.DOWN * 4.0
	_fila = []
	_ang = _angulo(Jogo.jogador)
	_ir(M.VOAR, 1.3)
	Som.em("guincho", global_position)
	Efeitos.fala(self, "!", 1.2, 0.7, Color("#ff6a3a"))
	Efeitos.estouro(global_position, Color("#4a3350"), 8, 2.4, 0.09, 2.0)

func ir_embora() -> void:
	if modo in [M.PENDURADO, M.VOAR, M.POUSAR]: _ir(M.IR_EMBORA, 9.0); _v = Vector3.UP * 3.0

func _armar() -> void:
	if _fila.is_empty(): _fila = [M.MIRAR, M.GRITO, M.MIRAR, M.SUBIR]
	var m: int = _fila.pop_front()
	_rumo = Vector3.FORWARD
	_ir(m as M, {M.MIRAR: float(def.aviso), M.GRITO: 0.8, M.SUBIR: 1.35}[m])
	if m != M.SUBIR:
		Som.em("guincho", global_position, 0.8 if m == M.GRITO else 1.25)
		Efeitos.fala(self, "!", 1.2, 0.5, Color("#ff6a3a") if m == M.MIRAR else Color("#d9a7ff"))

## Claridade de lampião ou fogo na mão do ferreiro: ele abre a roda, não ataca e acaba desistindo.
func _claro(j: Jogador, delta: float) -> bool:
	var a := Jogo.equipado("arma")
	var arde := float(FabricaItem.naturezas_golpe(a).get("fogo", 0.0)) if not a.is_empty() else 0.0
	if int(j.untado.get("golpes", 0)) > 0 and j.untado.nat == "fogo": arde += 0.4
	var claro: bool = arde > 0.25 or Jogo.mundo.ambiente.claridade(j.global_position) > 0.25
	if claro and _na_luz <= 0.0: Caderno.anotar("bicho", "luz_morcego", "O morcego gigante não chega perto de lampião aceso nem de lâmina em chama. Fogo o derruba.")
	_na_luz = _na_luz + delta if claro else maxf(0.0, _na_luz - delta * 3.0)
	return claro

func _morder(j: Jogador, k: float) -> void:
	if _bateu or global_position.distance_to(j.global_position + Vector3.UP * 0.95) > 1.25: return
	_bateu = true
	var r := j.levar_golpe({"dano": float(def.dano) * k, "naturezas": {}, "origem": global_position, "autor": self, "empurra": 5.0})
	if r == "acertou":
		# Bebe do que tirou. É a pista do que o dente dele faz numa lâmina.
		vida = minf(float(def.vida), vida + 5.0)
		Efeitos.fio(j.global_position + Vector3.UP * 1.1, self)
		Som.em("succao", global_position)

func _gritar(j: Jogador, dif: Vector3) -> void:
	Som.em("guincho", global_position, 0.62)
	var d := dif.normalized()
	for i in 3: Efeitos.eco(global_position + d * 0.7, d, 0.10 * i, Color("#d9a7ff"))
	if dif.length() < 9.5 and not j.morto:
		var r := j.levar_golpe({"dano": 2.0, "naturezas": {}, "origem": global_position, "autor": self, "empurra": 3.0})
		if r == "acertou":
			j.cansar(30.0)
			Jogo.ui.tela.pulso(1.0)
			Jogo.principal.tremer(0.25)
			Caderno.anotar("bicho", "grito_morcego", "O grito do morcego tira o fôlego. Aparar na hora certa devolve o som, e quem cai é ele.")
	if modo == M.GRITO: _ir(M.VOAR, randf_range(1.2, 2.0)); _ang = _angulo(j)

func _espatifar(j: Jogador) -> void:
	Efeitos.onda(_poso, 2.2, Color("#c03050"))
	Som.em("estrondo", _poso, 1.3)
	Jogo.principal.tremer(0.2)
	if not _bateu and j.global_position.distance_to(_poso) < 2.0 and j.is_on_floor():
		_bateu = true
		j.levar_golpe({"dano": float(def.dano) * 0.8, "naturezas": {}, "origem": _poso, "autor": self, "empurra": 8.0})
	# Errou: fica com a cara enterrada, à mercê.
	if modo == M.MERGULHO: derrubar(0.8 if _bateu else 2.2)

func derrubar(t: float) -> void:
	if estado == E.MORTO: return
	_v = Vector3.ZERO
	_ir(M.CAIDO, t)

func aparado() -> void:
	derrubar(2.6)
	_empurra = (global_position - Jogo.jogador.global_position).normalized() * Vector3(5, 0, 5)

func levar_golpe(g: Dictionary) -> void:
	if not vivo(): return
	var nat: Dictionary = g.get("naturezas", {})
	var queima := float(nat.get("fogo", 0.0)) + float(nat.get("sagrado", 0.0)) + float(nat.get("eletrico", 0.0)) * 0.6
	if queima > 0.15:
		g = g.duplicate()
		g.dano = float(g.dano) * 1.6
	var antes := modo; var tm := _tm
	super(g)
	if estado == E.MORTO: return
	_empurra.y = 0.0
	if queima > 0.15 and antes != M.CAIDO:
		derrubar(2.4)
		Caderno.anotar("bicho", "luz_morcego", "O morcego gigante não chega perto de lampião aceso nem de lâmina em chama. Fogo o derruba.")
	elif antes == M.PENDURADO: modo = antes; acordar()
	elif g.get("pesado", false) and antes != M.CAIDO: derrubar(1.3)
	else: _ir(antes, tm)

func _ferir(d: float) -> void:
	super(d)
	if estado != E.MORTO: return
	_v = Vector3.ZERO
	if Jogo.rng.randf() < DENTE or int(Jogo.d.contadores.get("mortes_morcego", 0)) % 7 == 0:
		Queda.sortear([["dente_morcego", 1.0, 1, 1]], global_position)
		Jogo.avisar("Um dente comprido e oco caiu no mato. Ainda está quente.", Color("#ff9aa8"))
