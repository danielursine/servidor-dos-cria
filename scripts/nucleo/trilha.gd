class_name Trilha
extends Node
## Música e ambiente. A cada quarto de segundo pergunta onde o jogador está e o que acontece, escolhe uma música
## e as camadas de fundo, e leva o volume de uma para outra devagar. Só o que toca fica na memória: a música chega
## em segundo plano e é solta quando some. Trocar uma música é trocar o arquivo em recursos/sons/musica.

const MUSICA := "res://recursos/sons/musica/%s.ogg"
const AMBIENTE := "res://recursos/sons/ambiente/%s.ogg"
const CRUZA := 2.6            ## segundos do cruzamento comum
const CRUZA_BOSS := 0.7       ## entrada do chefe
const SAI_BOSS := 3.5
const FIRME := 1.0            ## o lugar tem de valer por este tempo para a música mudar
const ALCANCE_FOGO := 16.0
const ALCANCE_AGUA := 26.0

var agora := ""               ## música pedida
var _quer := ""
var _ha := 0.0                ## há quanto tempo _quer é o mesmo
var _t := 0.0
var _toca: Array[Dictionary] = []      ## {nome, p, v, alvo, vel}
var _camadas := {}            ## nome -> {p, v, alvo}
var _pontos := {}             ## nome -> AudioStreamPlayer3D, som preso a um lugar
var _abafo := AudioEffectLowPassFilter.new()
var _corte := 20000.0
var _solta := 4.0             ## até o próximo som avulso (pássaro, coruja, gota, copo)
static var bardo := 0.0       ## alguém toca alaúde por perto: a trilha dá lugar
static var forcar := ""       ## só para os filmes de prova

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	_abafo.cutoff_hz = _corte
	AudioServer.add_bus_effect(AudioServer.get_bus_index("Ambiente"), _abafo)

# ---------------------------------------------------------------- onde estou
## O nome da música que combina com este instante. "" é silêncio de propósito.
static func contexto() -> String:
	if forcar != "": return forcar
	if not is_instance_valid(Jogo.jogador) or not is_instance_valid(Jogo.mundo) or Jogo.mundo.ambiente == null: return "menu"
	if Ambiente.na_forja: return ""                  # na bigorna quem faz a música é o martelo
	var c := BarraDeChefe.em_briga()
	if not c.is_empty() and not Jogo.jogador.morto: return "boss_romantico" if str(c.get("musica", "")) == "romantico" else "boss"
	if Jogo.mundo.sala: return "taverna" if Jogo.mundo.sala.def.tipo == "taverna" else "vila"
	if Ambiente.na_caverna > 0.0: return ""
	if Ambiente.campo > 0.45: return "cogumelos"
	if Jogo.mundo.id == "gaia" and na_vila(): return "vila"
	if Jogo.mundo.id == "gaia" and noite(): return "noite"
	return {"gaia": "gaia_dia", "mercurio": "mercurio", "venus": "venus"}.get(Jogo.mundo.id, "noite")

static func noite() -> bool: return Jogo.forca_do_sol() < -0.05
static func aqui() -> Vector2:
	var p: Vector3 = Jogo.mundo.daqui(Jogo.jogador.global_position)
	return Vector2(p.x, p.z)
static func na_vila() -> bool: return aqui().distance_to(Vector2(42, -22)) < 27.0

## Camadas de fundo deste lugar: nome -> volume.
static func fundo() -> Dictionary:
	if not is_instance_valid(Jogo.jogador) or not is_instance_valid(Jogo.mundo) or Jogo.mundo.ambiente == null: return {"vento": 0.35, "grilos": 0.4}
	if Ambiente.na_forja: return {"fogueira": 0.55}
	if Ambiente.na_caverna > 0.0: return {"vento_oco": 0.5, "gotas": 0.9}
	var r := {}
	var n := noite(); var sopra: float = {"vento": 0.9, "neblina": 0.25}.get(Jogo.clima()[0], 0.4)
	match str(Jogo.mundo.id):
		"mercurio": r = {"vento_oco": sopra + 0.25}
		"venus": r = {"vento": sopra * 0.6, "jardim": 0.0 if n else 0.75}
		_: r = {"vento": sopra, "floresta": 0.0 if n else 0.8}
	if Ambiente.campo > 0.3: r = {"vento_oco": 0.25, "grilos": 0.45, "jardim": 0.25}
	elif n: r["grilos"] = 0.35 if Jogo.mundo.id == "mercurio" else 0.85
	if Brisa.forca() > 0.0: for k: String in ["floresta", "jardim", "grilos", "vento"]: if r.has(k): r[k] = float(r[k]) * (1.0 + 0.4 * Brisa.forca())
	if Jogo.mundo.sala:
		for k: String in r: r[k] = float(r[k]) * 0.5     # a parede tira volume; o filtro tira o agudo
		r["conversa_dentro" if Jogo.mundo.sala.def.tipo == "taverna" else "fogo_dentro"] = 0.8 if Jogo.mundo.sala.def.tipo == "taverna" else 0.35
	return r

# ---------------------------------------------------------------- música
func _process(delta: float) -> void:
	delta = minf(delta / maxf(Engine.time_scale, 0.01), 0.1)      # a micro pausa da pancada não segura a música
	_t -= delta
	if _t <= 0.0: _t = 0.25; _olhar(0.25)
	bardo = move_toward(bardo, 0.0, delta * 0.8)
	_misturar(delta)
	_fundir(delta)

func _olhar(dt: float) -> void:
	var c := contexto()
	if c != _quer: _quer = c; _ha = 0.0
	else: _ha += dt
	var briga := c.begins_with("boss") or agora.begins_with("boss")
	if c != agora and (_ha >= FIRME or c.begins_with("boss")): tocar(c, CRUZA_BOSS if c.begins_with("boss") else SAI_BOSS if briga else CRUZA)
	var f := fundo()
	for k: String in _camadas: _camadas[k].alvo = 0.0
	for k: String in f: if float(f[k]) > 0.0: _camada(k, float(f[k]))
	_lugares()

## Troca a música com cruzamento de t segundos.
func tocar(nome: String, t := CRUZA) -> void:
	agora = nome
	for m in _toca: m.alvo = 1.0 if m.nome == nome else 0.0; m.vel = 1.0 / maxf(t, 0.05)
	if nome == "" or _toca.any(func(m: Dictionary) -> bool: return m.nome == nome): return
	var c := MUSICA % nome
	if not ResourceLoader.exists(c): return
	ResourceLoader.load_threaded_request(c, "AudioStream", false, ResourceLoader.CACHE_MODE_REUSE)
	_toca.append({"nome": nome, "p": null, "v": 0.0, "alvo": 1.0, "vel": 1.0 / maxf(t, 0.05)})

func _misturar(delta: float) -> void:
	for i in range(_toca.size() - 1, -1, -1):
		var m: Dictionary = _toca[i]
		if m.p == null:
			var s := ResourceLoader.load_threaded_get_status(MUSICA % m.nome)
			if s == ResourceLoader.THREAD_LOAD_IN_PROGRESS: continue
			var st: AudioStream = ResourceLoader.load_threaded_get(MUSICA % m.nome) if s == ResourceLoader.THREAD_LOAD_LOADED else null
			if st == null: _toca.remove_at(i); continue
			if st is AudioStreamOggVorbis: st.loop = true
			m.p = AudioStreamPlayer.new(); m.p.stream = st; m.p.bus = "Musica"; m.p.volume_db = -80.0; add_child(m.p); m.p.play()
		m.v = move_toward(m.v, m.alvo, delta * float(m.vel))
		if m.v <= 0.0 and m.alvo <= 0.0:
			m.p.stop(); m.p.stream = null; m.p.queue_free(); _toca.remove_at(i); continue
		# Curva de mesma força: no meio da troca o volume total não afunda.
		m.p.volume_db = linear_to_db(maxf(sin(m.v * PI * 0.5) * (1.0 - 0.85 * bardo), 0.0001))

# ---------------------------------------------------------------- ambiente
const ALIAS := {"conversa_dentro": "conversa", "fogo_dentro": "fogueira"}
func _camada(k: String, v: float) -> void:
	if _camadas.has(k): _camadas[k].alvo = v; return
	var st := _laco(ALIAS.get(k, k))
	if st == null: return
	var p := AudioStreamPlayer.new(); p.stream = st; p.volume_db = -80.0
	# O que está dentro de casa não passa pelo filtro que abafa a rua.
	p.bus = "Dentro" if ALIAS.has(k) or k in ["gotas", "fogueira"] else "Ambiente"
	add_child(p); p.play(randf() * st.get_length())
	_camadas[k] = {"p": p, "v": 0.0, "alvo": v}

func _laco(nome: String) -> AudioStream:
	var c := AMBIENTE % nome
	if not ResourceLoader.exists(c): return null
	var st: AudioStream = load(c)
	if st is AudioStreamOggVorbis: st.loop = true
	return st

func _fundir(delta: float) -> void:
	for k: String in _camadas.keys():
		var c: Dictionary = _camadas[k]
		c.v = move_toward(c.v, c.alvo, delta * 0.55)
		if c.v <= 0.0 and c.alvo <= 0.0: c.p.stop(); c.p.queue_free(); _camadas.erase(k); continue
		c.p.volume_db = linear_to_db(maxf(c.v, 0.0001))
	var dentro := false
	if is_instance_valid(Jogo.jogador): dentro = is_instance_valid(Jogo.mundo) and Jogo.mundo.sala != null or Ambiente.na_forja or Jogo.jogador.submerso()
	_corte = lerpf(_corte, 620.0 if dentro else 20000.0, 1.0 - exp(-5.0 * delta))
	_abafo.cutoff_hz = _corte
	_solta -= delta
	if _solta <= 0.0: _solta = randf_range(5.0, 12.0); _avulso()

## Bicho e copo que soam de vez em quando, cada vez de um lado.
func _avulso() -> void:
	if get_tree().paused or not is_instance_valid(Jogo.jogador) or not is_instance_valid(Jogo.mundo) or Ambiente.na_forja: return
	var j: Jogador = Jogo.jogador
	var p := j.global_position + Vector3(randf_range(-9, 9), 3.0, randf_range(-9, 9))
	if Jogo.mundo.sala:
		if Jogo.mundo.sala.def.tipo == "taverna": Som.em("copo", p, randf_range(0.9, 1.15)); _solta = randf_range(2.0, 5.0)
	elif Ambiente.na_caverna > 0.0: Som.em("gota", p, randf_range(0.8, 1.2)); _solta = randf_range(2.0, 5.0)
	elif Ambiente.campo > 0.4: Som.em(["duende_ri", "gota", "rolha"].pick_random(), p, randf_range(0.8, 1.2)); _solta = randf_range(4.0, 9.0)
	elif noite(): if Jogo.mundo.id != "mercurio": Som.em("coruja", p, randf_range(0.92, 1.05))
	elif Jogo.mundo.id != "mercurio": Som.em("passaro", p, randf_range(0.9, 1.15) * (1.0 + 0.1 * Brisa.forca()))
	if Brisa.forca() > 0.3: _solta *= 0.35      # quem fumou o back ouve mais bicho

# ---------------------------------------------------------------- som preso ao lugar
## Rio, fogo da forja, porta da taverna: um tocador para cada, sempre no ponto mais perto.
func _lugares() -> void:
	var quer := {}
	var fora: bool = is_instance_valid(Jogo.jogador) and is_instance_valid(Jogo.mundo) and Jogo.mundo.ambiente != null and Jogo.mundo.sala == null and Ambiente.na_caverna <= 0.0 and not Ambiente.na_forja
	if fora:
		var m: Mundo = Jogo.mundo; var q := aqui()
		var agua := Vector2.INF
		for a: Dictionary in m.def.get("aguas", []):
			for t: Array in a.trechos:
				var c := Geometry2D.get_closest_point_to_segment(q, Vector2(t[0], t[1]), Vector2(t[2], t[3]))
				c = c.move_toward(q, minf(float(t[4]) * 0.8, c.distance_to(q)))      # a margem, não o meio do lago
				if c.distance_to(q) < agua.distance_to(q): agua = c
		for e: Dictionary in m.def.estruturas:
			var p := Dados.v2(e.pos)
			if e.tipo in ["fonte_hermes", "fonte_afrodite", "poco"] and e.tipo != "poco" and p.distance_to(q) < agua.distance_to(q): agua = p
			if e.tipo in ["forja", "bigorna_rua"] and p.distance_to(q) < ALCANCE_FOGO: quer["fogueira"] = [p, 1.0, ALCANCE_FOGO]
		if agua.distance_to(q) < ALCANCE_AGUA: quer["rio"] = [agua, 0.9, ALCANCE_AGUA]
		for n: Node in get_tree().get_nodes_in_group("porta_taverna"):
			var pt: Vector3 = m.daqui((n as Node3D).global_position)
			if Vector2(pt.x, pt.z).distance_to(q) < 14.0: quer["conversa"] = [Vector2(pt.x, pt.z), 0.7, 14.0]
	for k: String in _pontos.keys():
		if not quer.has(k): _pontos[k].queue_free(); _pontos.erase(k)
	for k: String in quer:
		var p: AudioStreamPlayer3D = _pontos.get(k)
		if p == null:
			var st := _laco(k)
			if st == null: continue
			p = AudioStreamPlayer3D.new(); p.stream = st; p.bus = "Ambiente"; p.unit_size = 5.0; p.panning_strength = 0.8
			p.attenuation_filter_db = -8.0; add_child(p); _pontos[k] = p
			p.play(randf() * st.get_length())
		var o: Vector2 = quer[k][0]
		p.max_distance = float(quer[k][2]); p.volume_db = linear_to_db(float(quer[k][1]))
		p.global_position = Jogo.mundo.position + Vector3(o.x, Jogo.mundo.altura(o.x, o.y) + 1.0, o.y)

## Quantas músicas e camadas estão na memória agora: o teste confere que não cresce.
func carga() -> Vector2i: return Vector2i(_toca.size(), _camadas.size() + _pontos.size())
