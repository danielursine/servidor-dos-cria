class_name Goblin
extends Mob
## Goblin da noite. Rápido, esquiva muito e bate pouco. Se derruba o jogador, enche o saco com
## 1 a 4 coisas dele e some: fica marcado no mapa até alguém ir lá buscar (Jogo.d.furtos).

var furto := {}              ## o que ele carrega; vazio se nunca roubou
var _fuga := 0.0
var _some := false           ## o dia vem: vai embora
var _saco: Node3D

func montar(mid: String, pos: Vector3) -> void:
	super(mid, pos)
	if modelo is ModeloPronto:
		(modelo as ModeloPronto).empunhar(faca())
	_dir = Vector3.FORWARD.rotated(Vector3.UP, rotation.y)

func _novo_modelo() -> ModeloBicho:
	if randf() < 0.5: def = def.duplicate(); def.variacao = 1
	return super()

func _physics_process(delta: float) -> void:
	if estado != E.MORTO:
		if _some and _longe(46.0): queue_free(); return
		if _fuga > 0.0:
			# Foge com o saco: corre para longe até a tela escurecer.
			_fuga -= delta
			if estado != E.FUGIR: _mudar(E.FUGIR, 1.0)
	super(delta)

func _longe(d: float) -> bool: return not is_instance_valid(Jogo.jogador) or global_position.distance_to(Jogo.jogador.global_position) > d

func ir_embora() -> void:
	if furto.is_empty() and not _some and vivo(): _some = true; _bravo = 0.0; _fugir(30.0)

# ---------------------------------------------------------------- roubo
## O que dá para levar: nada vestido, nada do martelo de Hefesto, nada exposto na vitrine.
static func levaveis() -> Array:
	return Jogo.d.itens.filter(func(it: Dictionary) -> bool: return not Jogo.esta_equipado(int(it.uid)) and it.get("origem", "") != "martelo_hefesto" and not Jogo.d.vitrine.any(func(e: Dictionary) -> bool: return int(e.get("item", -1)) == int(it.uid)))

## Tira da bolsa e devolve o saco pronto.
static func furtar(quantos: int) -> Dictionary:
	var f := {"itens": [], "materiais": {}}
	var pecas := levaveis()
	var mats: Array = Jogo.d.materiais.keys()
	for i in quantos:
		if not pecas.is_empty() and (mats.is_empty() or Jogo.rng.randf() < 0.6):
			var it: Dictionary = pecas.pop_at(Jogo.rng.randi() % pecas.size())
			Jogo.remover_item(int(it.uid)); f.itens.append(it)
		elif not mats.is_empty():
			var m: String = mats.pop_at(Jogo.rng.randi() % mats.size())
			var n := maxi(1, int(ceil(Jogo.qtd(m) * 0.5)))
			Jogo.tirar(m, n); f.materiais[m] = n
	return f

static func nomes(f: Dictionary) -> String:
	var l: Array = f.itens.map(func(it: Dictionary) -> String: return str(it.nome))
	for m: String in f.materiais: l.append("%d× %s" % [int(f.materiais[m]), Dados.material(m).nome])
	return ", ".join(l)

func roubar() -> void:
	if not furto.is_empty() or not vivo(): return
	var f := furtar(Jogo.rng.randi_range(1, 4))
	if f.itens.is_empty() and f.materiais.is_empty(): return
	f.mundo = Jogo.mundo.id
	var e := esconderijo()
	f.pos = [e.x, e.y]
	Jogo.d.furtos.append(f)
	carregar(f)
	_fuga = 6.0
	Som.em("rugido", global_position, 1.9)
	Efeitos.fala(self, "Meu! Meu!", altura + 0.7, 1.6, Color("#d8ff7a"))

## Põe o saco nas costas e a marca no mapa.
func carregar(f: Dictionary) -> void:
	furto = f
	casa = Jogo.mundo.no_chao(Dados.v2(f.pos))
	if _saco: return
	_saco = Node3D.new(); add_child(_saco)
	var m := Malha.new(); m.varia = 0.05
	m.em(Vector3(0, 0.72, 0.30), Vector3(-14, 0, 6), Vector3(1.0, 1.12, 0.9)).bola(0.25, 9, 7, Color("#a07a48"), 0.05, 3)
	m.em(Vector3(0.02, 1.0, 0.27), Vector3(-14, 0, 6)).cilindro(0.07, 0.13, 0.14, 8, Color("#8a663a"))
	m.em(Vector3(0.02, 0.96, 0.27), Vector3(-14, 0, 6)).cilindro(0.085, 0.085, 0.035, 8, Color("#c0392b"))
	m.no(_saco)
	Efeitos.aureola(_saco, Color("#ffd76a"), 1.7).position = Vector3(0, 0.8, 0.1)

## Um canto livre, longe da vila e de onde o jogador renasce.
static func esconderijo() -> Vector2:
	var w: Mundo = Jogo.mundo
	for i in 60:
		var p := Vector2.from_angle(Jogo.rng.randf() * TAU) * Jogo.rng.randf_range(w.tam * 0.18, w.tam * 0.40)
		if w.livre(p, 2.0) and p.distance_to(Dados.v2(w.def.nascer)) > 30.0 and w.ambiente.claridade(w.no_chao(p)) < 0.05: return p
	return Vector2(w.tam * 0.3, 0.0)

## Terminou a fuga: vai para o esconderijo sem ninguém ver.
func esconder() -> void:
	if furto.is_empty(): return
	_fuga = 0.0; _bravo = 0.0
	position = casa
	_mudar(E.PASSEAR, 1.0)

# ---------------------------------------------------------------- morte
func _ferir(d: float) -> void:
	var antes := vivo()
	super(d)
	if not antes or vivo(): return
	if not furto.is_empty(): devolver(furto); furto = {}
	if _saco: _saco.queue_free()
	var primeira: bool = not Jogo.d.marcas.has("faca_goblin")
	if primeira or Jogo.rng.randf() < 0.30 * (1.3 if Sorte.tem() else 1.0):
		Jogo.d.marcas["faca_goblin"] = true
		var it := Lendas.criar("goblin")
		Jogo.d.itens.append(it)
		Jogo.avisar("Pegou: %s." % it.nome, Color("#d8ff7a"))
		Som.tocar("pegar")
		if primeira: Caderno.anotar("bicho", "goblin", "Goblin sai de noite, em qualquer lugar escuro. Se me derruba, leva coisa minha e se esconde: o saco aparece no mapa. A faca dele é leve e corta sem parar; segurando, ela dá um bote.")

static func devolver(f: Dictionary) -> void:
	for it: Dictionary in f.itens: Jogo.d.itens.append(it)
	for m: String in f.materiais: Jogo.dar(m, int(f.materiais[m]), true)
	Jogo.d.furtos.erase(f)
	Som.tocar("conquista")
	Jogo.avisar("De volta na bolsa: %s." % nomes(f), Color("#ffe08a"))

## Faca de osso e ferro velho: lâmina larga, dente quebrado e cabo de pano.
static func faca() -> ArrayMesh:
	return Malha.guardada("faca_goblin", func() -> Mesh:
		var m := Malha.new(); m.varia = 0.03
		m.em(Vector3.ZERO).prisma([[-0.065, 0.012, 0.011, 0.004], [0.045, 0.014, 0.012, 0.004]], Color("#5a3a2a"))
		for i in 4: m.em(Vector3(0, -0.045 + i * 0.026, 0), Vector3(0, 0, 14 if i % 2 else -14)).prisma([[-0.008, 0.017, 0.015, 0.005], [0.008, 0.017, 0.015, 0.005]], Color("#a8402c") if i % 2 else Color("#7a2c20"))
		m.em(Vector3(0, 0.052, 0)).caixa(Vector3(0.075, 0.016, 0.026), Color("#6a6e78"))
		m.em(Vector3(0, 0.058, 0)).perfil([0.020, 0.024, 0.028, 0.030, 0.026, 0.016, 0.002], [0.0, 0.0, 0.002, 0.006, 0.012, 0.020, 0.030], 0.24, 0.012, Color("#aab2bf"), true)
		m.em(Vector3(0, -0.072, 0)).bola(0.018, 6, 4, Color("#e8dcc0"))
		return m.pronta())
