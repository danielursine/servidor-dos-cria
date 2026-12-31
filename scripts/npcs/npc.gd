class_name Npc
extends Node3D
## Morador com rotina por horário. O cérebro é separado dos dados: humor, memória do
## jogador e "ja_falou" vivem em Jogo.d.npcs[id], prontos para comportamentos mais ricos.

var id := ""
var def := {}
var modelo: ModeloHumano
var inter: Interagivel
var _vel := 0.0
var _gesto := "parado"
var _troca := 0.0
var _batida := 3.0
var fixo := Vector2.INF   ## chamado pelo criativo: fica onde foi posto
var _ouvindo := 0.0        ## segundos de conversa que ainda restam
var reacao: Reacao
var raio := 0.35
var altura := 1.7
var empurra := Vector3.ZERO
var espera_ajuda := 2.0
var _agindo := 0.0
var lugar := ""            ## id da casa em que está; "" = na rua
var _ausente := 0.0        ## segundos em que fica na rua mesmo sendo hora de estar em casa
var _musica: AudioStreamPlayer
var _demora := 0.0
var _posto := {}

## Em que casa esta pessoa deveria estar agora: dados/npcs.json, "dentro": [[das, até, casa]].
func casa_agora() -> String:
	if not def.has("dentro") or fixo != Vector2.INF or _indo_embora > 0.0 or _ausente > 0.0 or contratado() or Par.segue(id): return ""
	var h := float(Jogo.d.hora)
	for d: Array in def.dentro: if h >= float(d[0]) and h < float(d[1]) or h + 24.0 < float(d[1]): return d[2]
	return ""

func dormindo() -> bool: return lugar != "" and _posto.get("gesto", "") == "dormir"

## Anda até o ponto desviando do que houver. Verdadeiro quando chega.
func ir_para(p: Vector3, v: float, delta: float, gesto := "andar") -> bool:
	var d := (p - position) * Vector3(1, 0, 1)
	_demora += delta
	if d.length() < 0.45 or _demora > 14.0: _demora = 0.0; return true
	correr(d.normalized(), v, delta, gesto)
	return false

func para_a_rua(fica := 0.0) -> void:
	_ausente = fica; _demora = 0.0; lugar = ""; _posto = {}
	if get_parent() is Sala: (get_parent() as Sala).devolver(self)

## O que muda com portas: quem está em outra casa não existe para o jogador. Verdadeiro = nada mais a fazer agora.
func _portas(delta: float) -> bool:
	_ausente -= delta
	var s: Sala = Jogo.mundo.sala
	var quer := casa_agora()
	if s == null:
		if lugar != "":
			if quer != lugar:
				var p := PortaCasa.de(lugar)
				lugar = ""; _demora = 0.0
				if p: position = p.fora()
			else: return true
		elif quer != "" and reacao.modo == "" and _ouvindo <= 0.0:
			var p := PortaCasa.de(quer)
			if p == null: return false
			var longe := position.distance_to(Jogo.jogador.position) > 45.0
			if longe or ir_para(p.fora(0.9), 1.6, delta): lugar = quer; _demora = 0.0; if not longe: Som.em("madeira", global_position, 0.8)
			return visible and not longe
		return false
	if get_parent() != s:
		if Par.segue(id): s.receber(self); return false
		if quer == s.id:
			if s.vaga(): Som.em("madeira", s.soleira(), 0.8); s.receber(self)
		else: lugar = quer
		return true
	if reacao.ativa() or Par.segue(id) or _ouvindo > 0.0: return false
	if quer != lugar:
		_posto = {}
		if ir_para(s.soleira(), 1.5, delta): para_a_rua()
		return true
	return _no_posto(s, delta)

func _no_posto(s: Sala, delta: float) -> bool:
	var q := s.posto(id); var p := s.ponto(q.p)
	if _posto != q:
		if delta < 90.0 and not ir_para(p, 1.4, delta): return true
		_posto = q; _vel = 0.0
	position = Vector3(p.x, s.piso + float(q.y), p.z)
	var o := s.ponto(q.olha) - p
	rotation.y = lerp_angle(rotation.y, atan2(-o.x, -o.z), minf(delta * 5.0, 1.0))
	modelo.falando = false
	modelo.animar(q.gesto, 0.0, minf(delta, 0.1))
	return true

## O alaúde se ouve no salão inteiro e vaza pela porta para quem passa na rua.
func _tocar(dj: float) -> void:
	if str(def.get("oficio", "")) != "tocar": return
	var s: Sala = Jogo.mundo.sala; var v := 0.0
	if reacao.modo == "" and _ouvindo <= 0.0 and _vel < 0.2:
		if get_parent() is Sala: v = clampf(1.15 - dj / 16.0, 0.25, 1.0)
		elif s: v = 0.0
		elif lugar != "":
			var p := PortaCasa.de(lugar)
			if p: v = 0.22 * clampf(1.0 - p.global_position.distance_to(Jogo.jogador.global_position) / 20.0, 0.0, 1.0)
		elif casa_agora() == "": v = 0.8 * clampf(1.0 - dj / 26.0, 0.0, 1.0)
	if _musica == null:
		if v <= 0.0: return
		_musica = AudioStreamPlayer.new(); var st: AudioStreamOggVorbis = load("res://recursos/sons/alaude_%s.ogg" % def.mundo); st.loop = true
		_musica.stream = st; _musica.bus = "Musica"; add_child(_musica); _musica.volume_db = -60.0
	Trilha.bardo = maxf(Trilha.bardo, minf(v, 1.0))
	if v > 0.0 and not _musica.playing and is_inside_tree(): _musica.play()
	_musica.volume_db = linear_to_db(maxf(move_toward(db_to_linear(_musica.volume_db), v * 0.7, 0.02), 0.0001))
	if v <= 0.0 and _musica.volume_db < -55.0: _musica.stop()

static func estado(nid: String) -> Dictionary:
	if not Jogo.d.npcs.has(nid):
		Jogo.d.npcs[nid] = {"conhece": false, "humor": 0.5, "falas": 0, "memoria": []}
	return Jogo.d.npcs[nid]

func montar(nid: String) -> void:
	id = nid
	def = Dados.npcs.moradores[nid]
	reacao = Reacao.new(self)
	altura = float(def.visual.get("altura", 1.7))
	add_to_group("gente")
	_vestir()
	Jogo.contratados_mudaram.connect(_mudou_de_vida)
	inter = Interagivel.criar(self, Vector3.ZERO, func() -> String: return "Falar com " + str(def.nome), falar, 2.4)
	var p := destino()
	if Par.segue(id) and is_instance_valid(Jogo.jogador): p = Vector2(Jogo.jogador.position.x + 1.6, Jogo.jogador.position.z + 1.6)
	position = Vector3(p.x, Jogo.mundo.altura(p.x, p.y), p.y)
	rotation.y = randf() * TAU

## Contratado como ferreiro, ganha martelo e avental, seja quem for.
var _ferreiro := false
func _vestir() -> void:
	_ferreiro = contratado()
	var vis: Dictionary = def.visual
	if _ferreiro:
		vis = vis.duplicate(true)
		if not "martelo" in vis.itens: vis.itens.append("martelo")
		if not vis.has("avental"): vis.avental = "#7a4a2c"
	if modelo: modelo.queue_free()
	modelo = ModeloHumano.new()
	add_child(modelo)
	modelo.montar(vis, 0.006, true)
	modelo.animador.chao = func(x: float, z: float) -> float: return Jogo.mundo.altura(x, z)
	preparar(modelo, vis)

func contratado() -> bool: return def.has("contrato") and Jogo.d.contratados.has(def.contrato) and Encomendas.eh_ferreiro(def.contrato)

var _indo_embora := 0.0
var _sono := Sono.new()
func _mudou_de_vida() -> void:
	if Contratos.onde(id) != Jogo.mundo.id: _indo_embora = 14.0
	elif _ferreiro != contratado(): _vestir()

## Dia de quem trabalha na oficina: bate, almoça sentado, bate, descansa e some para dormir.
func _turno() -> Dictionary:
	var k := maxi(0, Encomendas.turma().find(def.contrato))
	var h := float(Jogo.d.hora)
	var lugar: Vector3 = Oficina.LUGAR[mini(k, 1)]
	var r := {"faz": "folga", "p": Vector3(-3.75 if k == 0 else 3.75, 0, 1.0), "olha": Vector3(-3.75 if k == 0 else 3.75, 0, 9.0)}
	if h < 5.5 or h >= 22.0: r.faz = "dorme"
	elif Encomendas.trabalhando(h) and not Encomendas.de_folga(def.contrato):
		r.faz = "bate" if not Encomendas.atual(def.contrato).is_empty() else "espera"
		r.p = lugar + Vector3(0, 0, -0.80)
		r.olha = lugar
	return r

## Diz ao animador o que a pessoa traz nas mãos.
static func preparar(m: ModeloHumano, visual: Dictionary) -> void:
	var it: Array = visual.get("itens", [])
	var a := m.animador
	if "lanca" in it or "cajado" in it or "vassoura" in it: a.empunha = "haste"
	elif "martelo" in it or "picareta" in it: a.empunha = "martelo"
	if "alaude" in it: a.empunha = ""
	a.segura = "caixa" if "caixa" in it else "cesta" if "cesta" in it else "ombro" if "picareta" in it else ""

func destino() -> Vector2:
	if fixo != Vector2.INF: return fixo
	if _indo_embora > 0.0: return Vector2(position.x, position.z) + Vector2(position.x, position.z).normalized() * 6.0
	if contratado():
		# Vem da vila dando a volta pela frente da forja, não por dentro dela.
		if position.x > 1.0: return Vector2(0.0, 8.0)
		var alvo := Oficina.ponto(_turno().p)
		var l := Transform3D(Basis(Vector3.UP, deg_to_rad(Oficina.GIRO)), Oficina.ONDE).affine_inverse() * position
		var fundo: bool = _turno().p.z < 0.0
		var x: float = signf(_turno().p.x)
		# Entra e sai pelo corredor ao lado da bigorna: entre o cepo e o esteio.
		var no_corredor := absf(l.x - x * 2.6) < 0.3
		if fundo and l.z > 0.05: alvo = Oficina.ponto(Vector3(x * 2.6, 0, -0.2 if no_corredor else maxf(2.3, l.z - 0.3)))
		elif not fundo and absf(l.x) < 3.0 and l.z < 1.9: alvo = Oficina.ponto(Vector3(x * 2.6, 0, 2.3 if no_corredor else -0.3))
		elif not fundo and absf(l.x) < 3.4 and l.z < 3.0: alvo = Oficina.ponto(Vector3(x * 3.8, 0, 2.4))
		return Vector2(alvo.x, alvo.z)
	var r := passo()
	return Vector2(r.pos[0], r.pos[1])

func passo() -> Dictionary:
	var r: Array = def.rotina
	var atual: Dictionary = r[-1]
	for x: Dictionary in r:
		if Jogo.d.hora >= float(x.hora): atual = x
	return atual

func falar() -> void:
	if contratado() and not Encomendas.prontas(def.contrato).is_empty():
		Jogo.ui.abrir_entrega(Encomendas.prontas(def.contrato)[0])
		return
	if reacao.ativa(): return
	if Gente.relacao(id) <= -60.0 and randf() < 0.5: dizer("Não tenho nada pra falar com você.", "raiva"); 
	_ouvindo = 5.0
	var e := estado(id)
	e.conhece = true
	var falas: Array = def.noite if Jogo.de_noite() and randf() < 0.6 else def.falas
	var t: String = falas[int(e.falas) % falas.size()]
	e.falas = int(e.falas) + 1
	if contratado() and int(e.falas) % 2 == 1: t = Encomendas.fala(def.contrato)
	Caderno.anotar("gente", "conheci_" + id, "%s, de %s." % [def.nome, Dados.mundos[def.mundo].nome], false)
	if Gente.relacao(id) <= -25.0: t = ["Você de novo.", "Fala logo o que quer.", "Eu não esqueci."][int(e.falas) % 3]
	elif Gente.relacao(id) >= 40.0 and int(e.falas) % 3 == 0: t = ["Que bom que você veio.", "Estava falando de você agora mesmo.", "Precisa de alguma coisa? É só dizer."][int(e.falas) % 9 / 3]
	if def.has("ensina") and int(e.falas) == 3:
		t = "Você volta sempre. Toma: uma palavra pequena, pra não tropeçar no escuro."
		Magia.aprender(def.ensina, 2)
	if Par.eh(id) and int(e.falas) % 2 == 0: t = def.carinho[int(e.falas) / 2 % def.carinho.size()]
	elif def.mundo == Jogo.mundo.id and Gente.relacao(id) > -25.0 and int(e.falas) % 5 == 3 and Fama.fala_vila(int(e.falas) / 5 + id.length()) != "": t = Fama.fala_vila(int(e.falas) / 5 + id.length())
	Jogo.ui.abrir_dialogo(self, t)

func _process(delta: float) -> void:
	var j: Node3D = Jogo.jogador
	if not is_instance_valid(j): return
	var dj := global_position.distance_to(j.global_position)
	visible = dj < Ajustes.vista(70.0)
	_tocar(dj)
	if lugar != "" and Jogo.mundo.sala != get_parent(): visible = false
	if _portas(delta): return
	if _indo_embora > 0.0:
		_indo_embora -= delta
		if _indo_embora <= 0.0: queue_free(); return
	var tn := _turno() if contratado() else {}
	if not tn.is_empty() and tn.faz == "dorme": visible = false
	if not visible: return
	delta = _sono.acorda(self, dj, delta, reacao.ativa() or Par.segue(id) or _ouvindo > 0.0)
	if delta <= 0.0: return
	if reacao.ativa(): reacao.passo(delta); return
	reacao.t += delta; reacao._medo -= delta; reacao._fala -= delta
	if reacao.arisco(dj):
		modelo.animo = "medo"
		correr((global_position - j.global_position).normalized(), 2.2, delta, "andar")
		return
	if Par.segue(id):
		_animo_t -= delta
		if _animo_t <= 0.0: modelo.animo = "alegre" if dj < 4.0 else ""
		Par.acompanhar(self, j as Jogador, delta)
		return
	if _animo_t > 0.0: _animo_t -= delta
	else: modelo.animo = "raiva" if dj < 6.0 and Gente.relacao(id) <= -25.0 else "alegre" if dj < 4.0 and Gente.relacao(id) >= 40.0 else ""
	var p := destino()
	var alvo := Vector3(p.x, 0, p.y) - Vector3(position.x, 0, position.z)
	var quer := 0.0
	if alvo.length() > (0.5 if tn.is_empty() else 0.16) and (dj > 2.2 or not tn.is_empty()):
		quer = 1.5
		rotation.y = lerp_angle(rotation.y, atan2(-alvo.x, -alvo.z), delta * 6.0)
		position += alvo.normalized() * _vel * delta
		position.y = Jogo.mundo.altura(position.x, position.z)
	else:
		var olha := Vector3.ZERO
		if not tn.is_empty() and _ouvindo <= 0.0 and (tn.faz != "espera" or dj > 4.0): olha = Oficina.ponto(tn.olha) - global_position
		elif dj < 4.0: olha = j.global_position - global_position
		elif passo().has("olha"): olha = Vector3(passo().olha[0], 0, passo().olha[1]) - global_position
		if olha != Vector3.ZERO: rotation.y = lerp_angle(rotation.y, atan2(-olha.x, -olha.z), 1.0 - exp(-5.0 * delta))
	_vel = lerpf(_vel, quer, delta * 6.0)
	_ouvindo = maxf(_ouvindo - delta, 0.0)
	modelo.falando = _ouvindo > 0.0
	var gesto := "andar" if _vel > 0.2 else _fazer(delta, dj)
	if not tn.is_empty() and _vel <= 0.2 and _ouvindo <= 0.0: gesto = {"bate": "martelar", "folga": "sentado", "espera": "cruzados"}[tn.faz]
	modelo.animar(gesto, _vel, delta)
	# Faísca no instante em que o martelo encontra a bigorna.
	if gesto == "martelar" and dj < 24.0:
		var bate := fposmod(modelo.animador.tempo / float(modelo.animador.LACO.martelar), 1.0) * 3.0
		if _batida < 1.7 and bate >= 1.7: Efeitos.estouro(global_position - global_basis.z * 0.8 + Vector3.UP * 0.95, Color("#ffc46a"), 9, 3.4, 0.035, 8.0); Som.em("metal", global_position, 1.15 if _ferreiro else 1.0)
		_batida = bate

# ---------------------------------------------------------------- reação (ver Reacao)
func vivo() -> bool: return visible and reacao.modo != "caido"
func levar_golpe(g: Dictionary) -> void: reacao.apanhou(g)
func aparado() -> void: reacao.aparado()

var _animo_t := 0.0
func dizer(texto: String, animo := "", cor := Color("#fff4da")) -> void:
	for l: Node in get_children(): if l is Label3D: l.queue_free()
	Efeitos.fala(self, texto, altura + 0.55, 2.4, cor)
	if animo != "": modelo.animo = animo; _animo_t = 2.6

func angulo(d: Vector3) -> float: return absf(angle_difference(rotation.y, atan2(-d.x, -d.z)))
func virar(d: Vector3, delta: float, k: float) -> void:
	if d.length() > 0.05: rotation.y = lerp_angle(rotation.y, atan2(-d.x, -d.z), 1.0 - exp(-k * delta))

func andar_empurrado(delta: float) -> void:
	if empurra.length() < 0.05: return
	_por(position + empurra * delta)
	empurra = empurra.lerp(Vector3.ZERO, 1.0 - exp(-7.0 * delta))

func _por(p: Vector3) -> void:
	position = Vector3(p.x, Jogo.mundo.altura(p.x, p.z), p.z)

var _desvio := 0.0
var _olhou := 0.0
## Corre para um lado desviando de parede, árvore e água.
func correr(dir: Vector3, v: float, delta: float, gesto: String) -> void:
	_olhou -= delta
	if _olhou <= 0.0:
		_olhou = 0.18
		for a: float in [_desvio * 0.5, 0.0, 0.6, -0.6, 1.2, -1.2, 1.9, -1.9, 2.6]:
			_desvio = a
			if _passa(dir.rotated(Vector3.UP, a), 1.6): break
	var d := dir.rotated(Vector3.UP, _desvio)
	virar(d, delta, 9.0)
	_vel = lerpf(_vel, v, 1.0 - exp(-7.0 * delta))
	_por(position - global_basis.z * _vel * delta)
	modelo.animar(gesto, _vel, delta)

func _passa(d: Vector3, longe: float) -> bool:
	var de := global_position + Vector3.UP * 0.7
	var q := PhysicsRayQueryParameters3D.create(de, de + d * longe)
	if Jogo.jogador: q.exclude = [Jogo.jogador.get_rid()]
	if not get_world_3d().direct_space_state.intersect_ray(q).is_empty(): return false
	var f := global_position + d * longe
	return not Jogo.mundo.em_perigo(f) and not Jogo.mundo.alaga(f) and absf(Jogo.mundo.altura(f.x, f.z) - global_position.y) < 1.5

## Guarda, ferreiro e quem mais briga trocam o jeito de segurar; no resto do tempo volta ao de sempre.
func armar(luta: bool) -> void:
	preparar(modelo, def.visual)
	if luta and reacao.tipo in ["martelo", "punho"]: modelo.animador.empunha = "martelo"; modelo.animador.segura = ""

## Parado no lugar: trabalha no ofício ou alterna gestos. Com alguém perto, para e dá atenção.
func _fazer(delta: float, dj: float) -> String:
	if _ouvindo > 0.0: return "conversar"
	var of := str(def.get("oficio", ""))
	if of == "tocar" and lugar == "": return "tocar"
	var trabalha := of in ["martelar", "garimpar", "varrer", "colher", "brincar"]
	if trabalha and not Jogo.de_noite(): return of if dj > 3.0 else "parado"
	_troca -= delta
	if _troca <= 0.0:
		_troca = randf_range(3.5, 8.0)
		var l := of.split(" ", false)
		_gesto = "parado" if trabalha or l.is_empty() or _gesto != "parado" else l[randi() % l.size()]
	return _gesto
