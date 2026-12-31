class_name Romantico
extends Mob
## A Sombra Romântica: Narciso no lago. Fase 1 dança com os floretes e os reflexos; fase 2 chama rosa, espinho e perfume; aí ele se rende a um
## golpe de Chipre, ou, na força bruta, a roseira toma o corpo e vem a fase 3, com o coração petrificado enraizado no chão.

const ARENA := 19.0
const VOLTA := 4                      ## dias até reaparecer
const F2 := 0.62
const F3 := 0.28
const RESTO := 0.45                   ## vida da fase 3, em partes da vida cheia
var centro := Vector3.ZERO
var modo := "espera"                  ## espera, luta, muda, ajoelha
var fase := 1
var ilusoes: Array[Ilusao] = []
var _fila: Array = []
var _g := {}                          ## golpe em andamento
var _tg := 0.0
var _tm := 0.0
var _pausa := 1.0
var _lado := 1.0
var _nato := 0
var _chipre := false
var _fim := false
var _falas: Array = []
var coracao: CoracaoRaiz
var _t_coracao := 0.0                 ## até brotar outro
const CASCA := 0.40                   ## quanto o corpo sente enquanto o coração bate
const OUTRO_CORACAO := 9.0

static func de_volta() -> bool: return not Jogo.d.marcas.has("romantico_dia") or int(Jogo.d.dia) - int(Jogo.d.marcas.romantico_dia) >= VOLTA

func _novo_modelo() -> ModeloBicho: return ModeloRomantico.new()

func esperar(p: Vector3, olha: Vector2) -> void:
	centro = p; montar("romantico", p); add_to_group("chefe")
	_dir = (Vector3(olha.x, p.y, olha.y) - p).normalized(); rotation.y = atan2(-_dir.x, -_dir.z)
	for i in 2:
		var x := Ilusao.new(); Jogo.mundo.add_child.call_deferred(x); x.ready.connect(x.montar.bind(self), CONNECT_ONE_SHOT); ilusoes.append(x)
	_mo().armas(false)
	ArenaRomance.erguer.call_deferred(self, p)

func _mo() -> ModeloRomantico: return modelo as ModeloRomantico
func _exit_tree() -> void: for x in ilusoes: if is_instance_valid(x): x.queue_free()

func deitar() -> void:
	if not vivo() or _fim: return
	modo = "espera"; fase = 1; vida = float(def.vida); estados.ativos.clear(); estado = 0 as E; _g = {}; _fila.clear(); _lampejo = 0.0; global_position = centro
	_mo().trocar(false); _mo().armas(false)
	for x in ilusoes: x.esconder()
	if is_instance_valid(coracao): coracao.queue_free()

func placa() -> Dictionary:
	if modo == "espera" or not vivo() or _fim or Jogo.jogador.global_position.distance_to(centro) > 34.0: return {}
	var cheia := float(def.vida) * (RESTO if fase == 3 else 1.0)
	return {"musica": "romantico", "nome": "Sombra Romântica", "titulo": "Narciso, o que amou o reflexo" if fase < 3 else "O coração está no chão" if is_instance_valid(coracao) and coracao.vivo() else "Carne de roseira", "nivel": nivel, "fase": fase, "total": 3, "fases": [F2, F3] if fase < 3 else [], "trechos": [[maxf(vida, 0.0), cheia]]}

# ---------------------------------------------------------------- quadro a quadro
func _physics_process(delta: float) -> void:
	var j: Jogador = Jogo.jogador
	if not is_instance_valid(j): return
	if estado == E.MORTO: super(delta); return
	var d := (j.global_position - global_position) * Vector3(1, 0, 1); var dist := d.length()
	visible = dist < Ajustes.vista(80.0)
	if not visible:
		if modo == "luta": deitar()
		return
	if _lampejo > 0.0: _lampejo -= delta * 6.0; modelo.material.set_shader_parameter("lampejo", maxf(_lampejo, 0.0))
	_sacudir(delta)
	_tm -= delta
	match modo:
		"espera":
			_mo().gesto("implorar", 0.0, delta)
			if dist < 11.0: _levantar()
		"muda": _virando(delta)
		"ajoelha": _rendido(delta)
		"luta":
			if fase == 3: _enraizar(delta)
			var dano := estados.passar(delta)
			if dano > 0.0: _ferir(dano)
			if estado == E.MORTO or modo != "luta": return
			if j.morto or j.global_position.distance_to(centro) > ARENA + 13.0: deitar(); return
			global_position += _empurra * delta; _empurra = _empurra.move_toward(Vector3.ZERO, delta * 30.0)
			if estado == E.CAIDO:
				_t -= delta; _mo().gesto("dano", 0.0, delta, 0.6)
				if _t <= 0.0: estado = 0 as E; _pausa = 0.25
			elif not _g.is_empty(): _golpear(j, d, delta)
			else: _dancar(j, d, delta)
	_no_lugar()

func _no_lugar() -> void:
	var f := (global_position - centro) * Vector3(1, 0, 1)
	if f.length() > ARENA: f = f.normalized() * ARENA; global_position = centro + f
	if Jogo.mundo.alaga(global_position): global_position = global_position.lerp(centro, 0.12)
	global_position.y = Jogo.mundo.altura(global_position.x, global_position.z) + _alto

func _olhar(d: Vector3, delta: float, k := 10.0) -> void:
	if d.length() < 0.2: return
	_dir = _dir.lerp(d.normalized(), 1.0 - exp(-k * delta)).normalized()
	rotation.y = atan2(-_dir.x, -_dir.z)

## Entre um ataque e outro ele roda em volta, nunca parado.
func _dancar(j: Jogador, d: Vector3, delta: float) -> void:
	_olhar(d, delta)
	_pausa -= delta
	var anda := 0.0
	if not estados.tem("teia"):
		var quer := 3.4 if fase < 3 else 2.4
		var v := d.normalized().cross(Vector3.UP) * _lado * (2.6 if fase < 3 else 1.4) + d.normalized() * clampf(d.length() - quer, -2.2, 4.8)
		v *= estados.lentidao(); global_position += v * delta; anda = v.length()
	_mo().gesto("andar" if anda > 0.3 else "parado", anda, delta)
	if _pausa > 0.0: return
	if _fila.is_empty(): _escolher(d.length())
	_g = _fila.pop_front(); _tg = 0.0; _g.feito = false; _comecar(j, d)

const CORTES := ["corte_d", "corte_e", "giro", "corte_d"]
func _corte(anim: String, dur: float, mult: float, avanca: float, alcance := 2.3) -> Dictionary: return {"tipo": "corte", "anim": anim, "dur": dur, "mult": mult, "avanca": avanca, "alcance": alcance}
func _estocada(dur := 1.05, mult := 1.25) -> Dictionary: return {"tipo": "estocada", "anim": "estocada", "dur": dur, "mult": mult, "avanca": 19.0, "alcance": 1.5}

func _escolher(dist: float) -> void:
	_nato += 1; _lado = -_lado if _nato % 2 else _lado
	var v := 1.0 if fase == 1 else 0.88 if fase == 2 else 0.80
	var combo := [_corte("corte_d", 0.62 * v, 0.8, 4.5), _corte("corte_e", 0.52 * v, 0.8, 4.0), _corte("giro", 0.80 * v, 1.1, 5.0, 2.7)]
	match fase:
		1:
			match _nato % 4:
				1: _fila = combo if dist < 6.0 else [_estocada()]
				2: _fila = [_estocada(), _estocada(0.75, 1.0)]
				3: _fila = [{"tipo": "ilusao", "anim": "", "dur": 1.0}, _estocada(0.75)]
				0: _fila = combo
		2:
			match _nato % 6:
				5: _fila = [{"tipo": "perfume", "anim": "giro", "dur": 0.9}, _estocada(0.8)]
				1: _fila = [{"tipo": "petalas", "anim": "ascendente", "dur": 1.0, "n": 5}]
				2: _fila = combo if dist < 6.0 else [_estocada(0.9), _corte("giro", 0.7, 1.1, 4.0, 2.7)]
				3: _fila = [{"tipo": "roseira", "anim": "vertical", "dur": 1.1, "n": 3}]
				4: _fila = [{"tipo": "ilusao", "anim": "", "dur": 0.9}, _estocada(0.7), _estocada(0.7)]
				0: _fila = [{"tipo": "petalas", "anim": "ascendente", "dur": 0.9, "n": 6}, _estocada(0.85)]
		3:
			match _nato % 5:
				4: _fila = [{"tipo": "perfume", "anim": "redemoinho", "dur": 0.9}, _corte("giro", 0.7, 1.1, 5.0, 3.0)]
				1: _fila = [{"tipo": "salto", "anim": "vertical", "dur": 1.25}, _corte("giro", 0.7, 1.2, 3.0, 3.0)]
				2: _fila = [{"tipo": "ondas", "anim": "vertical", "dur": 1.0, "n": 5}]
				3: _fila = combo + [_corte("redemoinho", 0.95, 1.3, 6.0, 3.0)]
				0: _fila = [{"tipo": "petalas", "anim": "redemoinho", "dur": 1.0, "n": 8}, {"tipo": "roseira", "anim": "vertical", "dur": 1.0, "n": 4}]

func _comecar(j: Jogador, d: Vector3) -> void:
	match str(_g.tipo):
		"estocada":
			Som.em("aviso", global_position, 1.3); Efeitos.clarao(global_position + Vector3.UP * 1.3 + _dir * 0.5, Color("#ff8aa0"), 1.3, 0.3)
		"petalas": Som.em("rosa", global_position, 1.0)
		"roseira": Som.em("folhas", global_position, 0.6)
		"perfume": Som.em("rosa", global_position, 0.75); Efeitos.fala(self, "Respire fundo.", 2.4, 1.0, Color("#ffd0da"))
		"salto":
			_g.de = global_position; var p := j.global_position + (j.velocity * Vector3(1, 0, 1)) * 0.35
			_g.ate = Jogo.mundo.no_chao(Vector2(p.x, p.z)); Efeitos.zona(_g.ate, 3.2, Color("#ff3a4a"), float(_g.dur) * 0.62); Som.em("rugido", global_position, 1.5)
		"ilusao":
			var c := j.global_position; var a := randf() * TAU
			Efeitos.estouro(global_position + Vector3.UP, Color("#d0204a"), 22, 3.6, 0.12, 1.0); Som.em("vento", global_position, 0.8)
			for i in 3:
				var q := c + Vector3(cos(a + i * TAU / 3), 0, sin(a + i * TAU / 3)) * 5.0
				if Jogo.mundo.alaga(q): q = c - (q - c)
				if i == 0: global_position = q
				else: ilusoes[i - 1].dancar(Jogo.mundo.no_chao(Vector2(q.x, q.z)))

func _golpear(j: Jogador, d: Vector3, delta: float) -> void:
	_tg += delta
	var u := clampf(_tg / float(_g.dur), 0.0, 1.0); var ja: Vector2 = _mo()._agora.animador.janela
	match str(_g.tipo):
		"corte", "estocada":
			var investe: bool = _g.tipo == "estocada"
			if u < ja.x * (0.80 if investe else 1.0): _olhar(d, delta, 7.0)
			if u > ja.x and u < ja.y:
				if investe or d.length() > 1.2: global_position += _dir * float(_g.avanca) * delta
				if investe and int(_tg * 30.0) % 3 == 0: Efeitos.estouro(global_position + Vector3.UP * 0.9, Color("#d0204a"), 2, 1.4, 0.10, 1.0)
				if not _g.feito and d.length() < float(_g.alcance) and (d.normalized().dot(_dir) > 0.25 or d.length() < 0.8 or _g.anim in ["giro", "redemoinho"]):
					_g.feito = true
					j.levar_golpe({"dano": float(def.dano) * float(_g.mult), "naturezas": {"romance": 0.6} if fase > 1 and _g.anim == "giro" else {}, "origem": global_position, "autor": self, "empurra": 4.0, "cor": Color("#ff6a8a")})
					if estado == E.CAIDO: return
			_mo().gesto("golpe", 0.0, delta, u, _g.anim)
			if u > ja.x and not _g.get("som", false): _g.som = true; Som.em("corte_fino", global_position, 0.85 if investe else randf_range(0.95, 1.15))
		"ilusao":
			_olhar(d, delta); global_position += _dir.cross(Vector3.UP) * 2.4 * delta; _mo().gesto("andar", 2.4, delta)
		"salto":
			var k := clampf((u - 0.30) / 0.32, 0.0, 1.0)
			if k > 0.0 and k < 1.0:
				var p: Vector3 = (_g.de as Vector3).lerp(_g.ate, k); global_position = p; _alto = sin(k * PI) * 3.6
			_mo().gesto("golpe", 0.0, delta, u * 0.95, "vertical")
			if k >= 1.0 and not _g.feito:
				_g.feito = true; _alto = 0.0; _vmolda -= 8.0
				Jogo.principal.tremer(0.45); Som.em("explode", global_position, 0.9); Efeitos.anel(global_position + Vector3.UP * 0.2, 3.4, Color("#ff5a7a"), 0.35)
				if d.length() < 3.2 and j.is_on_floor(): j.levar_golpe({"dano": float(def.dano) * 1.4, "naturezas": {}, "origem": global_position, "autor": self, "empurra": 8.0, "inaparavel": true})
				for i in 6: Espinho.brotar(global_position + Vector3(cos(i * TAU / 6), 0, sin(i * TAU / 6)) * 4.0, 1.0, 0.30, self, float(def.dano) * 0.6, false)
		_:
			_olhar(d, delta, 5.0); _mo().gesto("golpe", 0.0, delta, u, _g.anim)
			if u > ja.x and not _g.feito:
				_g.feito = true
				match str(_g.tipo):
					"petalas": _petalas(j, int(_g.n))
					"roseira": _roseira(j, int(_g.n))
					"ondas": _ondas(int(_g.n))
					"perfume":
						Nuvem.criar(j.global_position, 2.7, 3.4, Color("#ff7ab0"), {"romance": 1.0}, 0.75)
						if fase == 3: Nuvem.criar(j.global_position + _dir.cross(Vector3.UP) * 4.6 * _lado, 2.4, 3.2, Color("#ff7ab0"), {"romance": 1.0}, 1.1)
	if u >= 1.0:
		_g = {}; _alto = 0.0
		_pausa = 0.06 if not _fila.is_empty() else [0.0, 1.25, 1.0, 0.85][fase]

func _petalas(j: Jogador, n: int) -> void:
	for i in n:
		var a := (i - (n - 1) * 0.5) * (0.42 if fase < 3 else TAU / n)
		var v := _dir.rotated(Vector3.UP, a); v.y = 0.45
		var p := Projetil.criar(ModeloRomantico.petala(), global_position + Vector3.UP * 1.5 + v * 0.8, v.normalized() * 8.5)
		p.contra_jogador = true; p.persegue = j; p.curva = 1.7; p.vida = 2.6 + i * 0.08; p.raio = 0.18; p.gira = 0.0
		p.golpe = {"dano": float(def.dano) * 0.40, "naturezas": {"romance": 0.7}, "origem": global_position, "autor": self, "empurra": 1.0, "cor": Color("#ff3a6a")}
		p.ao_acertar = func(pos: Vector3, _a: Node) -> void: Efeitos.estouro(pos, Color("#c81e4a"), 6, 2.6, 0.08, 3.0)
	Som.em("petala", global_position)

func _roseira(j: Jogador, n: int) -> void:
	for i in n:
		var p := j.global_position + (j.velocity * Vector3(1, 0, 1)) * 0.5 * i
		if i > 0: p += Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * 2.2
		Espinho.brotar(p, 1.6, 0.95 + i * 0.18, self, float(def.dano) * 0.5, true)

func _ondas(raios: int) -> void:
	for r in raios:
		var a := _dir.rotated(Vector3.UP, r * TAU / raios)
		for k in 5: Espinho.brotar(global_position + a * (2.0 + k * 2.0), 0.95, 0.40 + k * 0.17, self, float(def.dano) * 0.7, false)
	Jogo.principal.tremer(0.25)

# ---------------------------------------------------------------- viradas
func _levantar() -> void:
	modo = "luta"; _pausa = 1.6; _bravo = 60.0; _mo().armas(true)
	Som.tocar("sino", 0.7); Jogo.avisar("Sombra Romântica", Color("#ff9ab0"))
	Efeitos.fala(self, "Ela me olhava daqui. Todo dia.", 2.4, 2.6, Color("#ffd0da"))
	Caderno.anotar("bicho", "romantico_dica", "Narciso vela o próprio reflexo no lago de Vênus. Dizem que só o cobre de Chipre fala com quem ama errado.")

func _ferir(d: float) -> void:
	if modo in ["muda", "ajoelha"]: return
	var cheia := float(def.vida)
	if fase == 1 and vida - d <= cheia * F2:
		vida = cheia * F2; _para_fase(2); return
	if fase == 2 and vida - d <= cheia * F3:
		vida = cheia * F3
		if _chipre: _render()
		else: _para_fase(3)
		return
	super(d)
	if not vivo(): _caiu()

func _limpar() -> void:
	_g = {}; _fila.clear(); _alto = 0.0; _nato = 0; estado = 0 as E; estados.ativos.clear()
	for x in ilusoes: if x.visible: x.desfazer()

func _para_fase(n: int) -> void:
	_limpar(); fase = n; modo = "muda"; _tm = 1.9 if n == 2 else 3.2; _tg = 0.0
	Jogo.principal.tremer(0.35); Som.tocar("rugido" if n == 3 else "magia", 0.8)
	Efeitos.fala(self, "Rosa sem espinho é mentira." if n == 2 else "Então leve tudo. Até o que apodreceu.", 2.4, 2.6, Color("#ff9ab0"))
	if n == 3: vida = float(def.vida) * RESTO; _t_coracao = 0.6

func _virando(delta: float) -> void:
	_tg += delta
	_mo().gesto("golpe" if fase == 2 else "implorar", 0.0, delta, minf(_tg / 1.9, 0.6), "ascendente")
	if int(_tg * 60.0) % 9 == 0: Efeitos.estouro(global_position + Vector3(randf_range(-0.8, 0.8), 0.3, randf_range(-0.8, 0.8)), Color("#8a1432"), 5, 3.4, 0.12, -1.5)
	if fase == 3 and _tg > 1.7 and not _mo().bravo.visible:
		_mo().trocar(true); Efeitos.clarao(global_position + Vector3.UP * 1.2, Color("#ff2a4a"), 4.5, 0.6); Efeitos.estouro(global_position + Vector3.UP, Color("#4a2a34"), 34, 6.5, 0.18, 7.0); Som.tocar("racha", 0.6); Jogo.principal.tremer(0.6)
		Efeitos.anel(global_position + Vector3.UP * 0.2, 5.0, Color("#ff3a6a"), 0.5)
	if _tm <= 0.0: modo = "luta"; _pausa = 0.6; _lampejo = 0.0

## Na fase 3 a roseira puxa o coração para fora do peito e o planta na arena, a uns passos de quem luta.
func _enraizar(delta: float) -> void:
	if is_instance_valid(coracao): return
	_t_coracao -= delta
	if _t_coracao > 0.0: return
	var j: Vector3 = Jogo.jogador.global_position; var melhor := centro; var longe := -1.0
	for i in 10:
		var p := centro + Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 10.0 + _tm) * randf_range(6.0, 11.0)
		if Jogo.mundo.alaga(p): continue
		var d := absf(p.distance_to(j) - 8.0)
		if longe < 0.0 or d < longe: longe = d; melhor = p
	coracao = CoracaoRaiz.brotar(self, melhor)
	if not Jogo.d.marcas.has("dica_coracao"):
		Jogo.d.marcas["dica_coracao"] = true; Jogo.avisar("O coração dele está preso no chão. É ali que dói.", Color("#ff9ab0"))
		Caderno.anotar("bicho", "romantico_coracao", "Na última dança a Sombra Romântica planta o coração petrificado no chão. Enquanto ele bate, a lâmina quase não morde o corpo. Partido, ela cai.")

## O que o coração sofre, ele sofre.
func sentir(d: float) -> void:
	if modo != "luta" or not vivo(): return
	_lampejo = 0.6; _ferir(d * 0.8)

func coracao_partiu() -> void:
	_t_coracao = OUTRO_CORACAO
	if not vivo() or modo != "luta": return
	_g = {}; _fila.clear(); _alto = 0.0; estado = E.CAIDO; _t = 3.4
	Efeitos.fala(self, "Não... esse não.", 2.4, 1.8, Color("#ffd0da")); Jogo.principal.tremer(0.4)

## Fim com minério de Vênus: ele para, conversa e entrega a espada.
func _render() -> void:
	_limpar(); _fim = true; modo = "ajoelha"; _tm = 11.0; _tg = 0.0; remove_from_group("alvo"); _mo().armas(false)
	Som.tocar("sino", 1.2); Efeitos.coracoes(global_position + Vector3.UP * 1.6, 14)
	_falas = [[0.4, "Esse cobre... é dela."], [3.0, "Fiquei olhando a água e nunca olhei para o lado."], [5.8, "A Floreio é sua. Deixe as abelhas dançarem."], [8.6, "Vou aprender a sair daqui."]]

func _rendido(delta: float) -> void:
	_tg += delta; _mo().gesto("implorar", 0.0, delta)
	if not _falas.is_empty() and _tg > float(_falas[0][0]): Efeitos.fala(self, _falas.pop_front()[1], 2.0, 2.5, Color("#ffd0da"))
	if _tg > 7.6 and not _g.get("deu", false):
		_g.deu = true; Romantico._dar("floreio"); _premio(); Queda.sortear([["rosa_carmim", 1.0, 3, 4], ["la_cordeiro", 1.0, 1, 2]], global_position)
		Conquistas.contar(def.contador); Evolucao.praticar("lutador", 30.0)
		Caderno.anotar("bicho", id, "Narciso parou de lutar quando sentiu o cobre de Chipre. Deu a Floreio de presente. Nem toda briga pede um corpo no chão.")
	if _tm <= 0.0:
		for i in 3: Efeitos.estouro(global_position + Vector3.UP * (0.4 + i * 0.6), Color("#ff9ab8"), 22, 2.4, 0.13, -0.8)
		morreu.emit(); queue_free()

func _caiu() -> void:
	_fim = true; _premio()
	Efeitos.estouro(global_position + Vector3.UP, Color("#d0204a"), 40, 5.0, 0.16, 2.0); Som.tocar("racha", 0.8)
	Efeitos.fala(self, "O lago... ficou quieto.", 1.6, 2.4, Color("#ffd0da"))
	Queda.sortear([["coracao_pedra", 1.0, 1, 1]], global_position)
	# A primeira queda dá sempre a Faca Pétala; depois, a faca ou a espada dele.
	if not Jogo.d.marcas.has("petala_dada"): Jogo.d.marcas["petala_dada"] = true; Romantico._dar("petala")
	else: Romantico._dar("floreio" if Jogo.rng.randf() < 0.5 else "petala")

static func _dar(qual: String) -> void:
	var it := Lendas.criar(qual); Jogo.d.itens.append(it); Jogo.avisar("Pegou: %s." % it.nome, Color("#ff9ab0")); Som.tocar("lendario")

func _premio() -> void:
	Jogo.d.marcas["romantico_dia"] = int(Jogo.d.dia)
	if not Jogo.d.marcas.has("receita_floreio"):
		Jogo.d.marcas["receita_floreio"] = true
		Jogo.avisar("Receita na bancada da forja: Floreio", Color("#ffe27a"))
		Caderno.anotar("projeto", "floreio", "Floreio: 3 ferrões de abelha, 2 de Chipre e 1 rosa carmim, na bancada. O inimigo que cai por ela chama abelhas.")
	Jogo.salvar()

# ---------------------------------------------------------------- pancada
func aparado() -> void:
	_g = {}; _fila.clear(); _alto = 0.0; estado = E.CAIDO; _t = 1.5 if fase < 3 else 1.1
	Efeitos.fala(self, "!", 2.3, 0.5, Color("#ffe27a"))

func levar_golpe(g: Dictionary) -> void:
	if not vivo() or modo in ["muda", "ajoelha"]: return
	if modo == "espera": _levantar()
	_chipre = float(g.get("chipre", 0.0)) > 0.0
	if fase == 3 and is_instance_valid(coracao) and coracao.vivo() and estado != E.CAIDO:
		g = g.duplicate(); g.dano = float(g.dano) * CASCA; Efeitos.estouro(global_position + Vector3.UP * 1.2, Color("#4a2a34"), 5, 3.0, 0.08, 5.0)
	if _chipre and fase == 2 and not Jogo.d.marcas.has("dica_narciso"): Jogo.d.marcas["dica_narciso"] = true; Efeitos.fala(self, "Esse metal...", 2.4, 1.6, Color("#ffd0da"))
	var antes := estado; var t := _t
	super(g)
	if not vivo(): return
	_empurra *= 0.25; _alto = _alto if not _g.is_empty() and _g.tipo == "salto" else 0.0; _valto = 0.0
	if modo == "luta": estado = antes; _t = t
