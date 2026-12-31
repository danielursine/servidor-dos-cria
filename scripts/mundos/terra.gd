class_name Terra
extends Node3D
## O mundo aberto: guarda os mundos levantados e o desfiladeiro entre eles, e decide o que existe agora.
##
## Cada Mundo foi escrito na conta dele, com o meio em (0, 0). Em vez de reescrever tudo, a Terra inteira se
## desloca quando o jogador cruza a fronteira: o mundo onde ele está fica sempre no zero. Jogador, câmera e
## vizinhança andam juntos no mesmo quadro, então nada se mexe na tela.
##
##  longe da boca     só o mundo de agora
##  CARREGA metros    o vizinho começa a nascer, um pouco por quadro, sem gente nem bicho
##  no arco           troca: o novo acorda (gente e bicho nascem aos poucos), o velho dorme
##  SOLTA metros      o velho sai da memória, também aos poucos

const CARREGA := 64.0
const SOLTA := 150.0       ## a vila de um mundo maior fica a uns 137 m da boca: ir até ela e voltar não reconstrói o vizinho
const ESCONDE := 0.72          ## fração do caminho em que a curva já tapou o mundo de trás

var ativo: Mundo
var vizinho: Mundo
var passo: Passo
var liga := {}                 ## a ligação perto do mundo de agora
var _geo := {}                 ## id -> canto do mundo na conta da Terra
var _guarda: Array = []        ## pinturas pedidas em segundo plano, seguras até o vizinho nascer
var _pedidas: Array = []
var _lixo: Array[Node] = []
var _t := 0.0
var lembra := {}               ## id -> estado simples do que saiu da memória
var pior_passo := 0.0          ## maior trabalho num quadro só, em ms (testes)
var dormindo := false

static func ligacoes() -> Array: return Dados.terra.passos
static func ligados(a: String, b: String) -> bool:
	return ligacoes().any(func(l: Dictionary) -> bool: return (l.a == a and l.b == b) or (l.a == b and l.b == a))

func _init() -> void:
	name = "Terra"
	Jogo.terra = self
	_geo["gaia"] = Vector2.ZERO
	for l: Dictionary in ligacoes(): _geo[l.b] = (_geo[l.a] as Vector2) + Dados.v2(l.de) - Vector2(0, float(l.comp)) - Dados.v2(l.para)

func _lugar(id: String) -> Vector3:
	var g: Vector2 = _geo.get(id, Vector2.ZERO)
	return Vector3(g.x, 0, g.y)

## Levanta de uma vez o mundo onde a partida começa: só com a tela coberta.
func erguer(id: String) -> Mundo:
	for l: Dictionary in ligacoes(): if id in [l.a, l.b]: liga = l
	ativo = _novo()
	ativo.id = id
	Jogo.mundo = ativo
	if not liga.is_empty():
		passo = Passo.new()
		add_child(passo)
		passo.montar(liga)
		_assentar()
	ativo.montar(id)
	return ativo

func _novo() -> Mundo:
	var m: Mundo = load("res://cenas/mundo.tscn").instantiate()
	add_child(m)
	return m

func _assentar() -> void:
	var o := _lugar(ativo.id)
	for m: Mundo in [ativo, vizinho]: if is_instance_valid(m): m.position = _lugar(m.id) - o if m != ativo else Vector3.ZERO
	if passo: var d := Dados.v2(liga.de); passo.position = _lugar(liga.a) + Vector3(d.x, 0, d.y) - o

# ---------------------------------------------------------------- perguntas
func _no_passo(p: Vector2) -> Vector2: return p - Vector2(passo.position.x, passo.position.z)
## Fração do caminho: 0 na boca do primeiro mundo, 1 na do segundo.
func caminho(p: Vector2) -> float: return passo.onde(_no_passo(p)) if passo else -1.0
func aberto() -> bool: return passo != null and Jogo.passagem_aberta(str(liga.a), str(liga.b))
## Quanto o mundo b já tomou conta de céu, névoa e luz neste ponto.
func mistura(p: Vector2) -> float: return smoothstep(0.02, 0.98, caminho(p)) if passo else 0.0

func altura(p: Vector2) -> float:
	if passo == null: return 0.0
	for m: Mundo in [ativo, vizinho]:
		if not is_instance_valid(m) or not m.pronto_chao: continue
		var q := p - Vector2(m.position.x, m.position.z)
		if absf(q.x) <= m.tam * 0.5 and absf(q.y) <= m.tam * 0.5: return maxf(m._altura(q.x, q.y), encosta(p))
	return passo.altura(_no_passo(p))
## O pé do paredão que entra na terra dos mundos, perto das bocas.
func encosta(p: Vector2) -> float:
	var q := _no_passo(p); var t := passo.onde(q)
	return passo.altura(q) if t > -0.2 and t < 1.2 and absf(q.x) < 60.0 else -99.0

## As bocas do desfiladeiro neste mundo: ali não nasce nada.
func bocas(id: String) -> Array[Vector2]:
	var r: Array[Vector2] = []
	for l: Dictionary in ligacoes():
		if l.a == id: r.append(Dados.v2(l.de))
		if l.b == id: r.append(Dados.v2(l.para))
	return r

## Altura do morro da passagem para quem monta a terra em volta deste mundo, com ou sem o vizinho no lugar.
## x = altura do morro, y = metros até o pé de dentro (negativo: é o caminho, ali não vai terra nenhuma).
func ombro(id: String, p: Vector2) -> Vector2:
	if passo == null or not id in [liga.a, liga.b]: return Vector2(-99, 99)
	var q := p - (Dados.v2(liga.de) if liga.a == id else Dados.v2(liga.para) + Vector2(0, float(liga.comp)))
	var t := passo.onde(q)
	if t < -0.2 or t > 1.2: return Vector2(-99, 99)
	return Vector2(passo.altura(q), absf(q.x - passo.eixo(t)) - passo.meia(t))

## Para que lado deste mundo fica o vizinho: a terra em volta para no meio do desfiladeiro.
func lado_vizinho(id: String) -> int:
	if passo == null: return 0
	return -1 if liga.a == id else 1

## Onde quem anda pode estar: no círculo do mundo, no desfiladeiro, ou no círculo do vizinho.
func limitar(p: Vector2, folga: float) -> Vector2:
	var r := ativo.tam * folga
	if p.length() <= r or passo == null: return p.limit_length(r)
	if not aberto(): return p.limit_length(r)
	var q := _no_passo(p)
	if passo.dentro(q): return p
	if is_instance_valid(vizinho):
		var c := Vector2(vizinho.position.x, vizinho.position.z)
		if p.distance_to(c) <= vizinho.tam * folga: return p
	var a := p.limit_length(r)
	var b := passo.segurar(q) + Vector2(passo.position.x, passo.position.z)
	return a if a.distance_to(p) <= b.distance_to(p) else b

## Chão pronto debaixo de quem acabou de chegar: os pedaços em volta de uma vez.
func firmar() -> void:
	if passo and is_instance_valid(Jogo.jogador):
		var p := _no_passo(Vector2(Jogo.jogador.global_position.x, Jogo.jogador.global_position.z))
		for i in passo.quantos() * 2: passo.cuidar(p, 9999.0)

# ---------------------------------------------------------------- o que existe agora
func _process(delta: float) -> void:
	if dormindo or passo == null: return
	var j: Jogador = Jogo.jogador
	if not is_instance_valid(j) or not j.is_inside_tree(): return
	var p := Vector2(j.global_position.x, j.global_position.z)
	var boca := Dados.v2(liga.de if ativo.id == liga.a else liga.para)
	var t := caminho(p); var meu := t if ativo.id == liga.a else 1.0 - t      # quanto já andei para o outro lado
	var dist := 0.0 if meu > 0.0 else p.distance_to(boca)
	var ini := Time.get_ticks_usec()
	passo.miudo(dist < 62.0)
	passo.cuidar(_no_passo(p), 9999.0)
	if dist < CARREGA and aberto() and not is_instance_valid(vizinho): _chamar(str(liga.b if ativo.id == liga.a else liga.a))
	elif dist > SOLTA and is_instance_valid(vizinho): _soltar()
	var folga := 3500 if meu < 0.0 else 6000 if meu < 0.35 else 14000
	if is_instance_valid(vizinho) and _pinturas_prontas(meu > 0.40):
		while vizinho.falta() and Time.get_ticks_usec() - ini < folga: vizinho.adiantar()
		vizinho.visible = meu > 1.0 - ESCONDE
		if vizinho.visible and vizinho.chao and not vizinho.falta(): vizinho.chao.seguir(get_viewport().get_camera_3d())
	while ativo.falta() and Time.get_ticks_usec() - ini < 3500: ativo.adiantar()
	ativo.visible = meu < ESCONDE
	while not _lixo.is_empty() and Time.get_ticks_usec() - ini < 3500:
		var n: Node = _lixo.pop_back()
		if is_instance_valid(n): n.free()
	if meu > 0.52 and is_instance_valid(vizinho) and (j.estado in ["livre", "coletar"] or meu > 0.70):
		while vizinho.falta(): vizinho.adiantar()       # só acontece se o aparelho não deu conta no caminho todo
		_cruzar()
	pior_passo = maxf(pior_passo, (Time.get_ticks_usec() - ini) / 1000.0)
	# Céu, névoa e luz mudam a cada passo de quem atravessa, não de meio em meio segundo.
	_t -= delta
	if meu > -0.05 and _t <= 0.0: _t = 0.05; ativo.ambiente.pintar()

func _chamar(id: String) -> void:
	_pedidas.clear(); _guarda.clear()
	var dir := "res://recursos/texturas/%s" % id
	for f: String in ResourceLoader.list_directory(dir):
		if f.ends_with(".png") or f.ends_with(".webp"): _pedidas.append(dir + "/" + f); ResourceLoader.load_threaded_request(dir + "/" + f)
	vizinho = _novo()
	vizinho.id = id
	vizinho.visible = false
	_assentar()
	vizinho.preparar(id)
	Vigia.passo("vizinho nasce: " + id)

func _pinturas_prontas(ja: bool) -> bool:
	while not _pedidas.is_empty():
		if not ja and ResourceLoader.load_threaded_get_status(_pedidas[-1]) == ResourceLoader.THREAD_LOAD_IN_PROGRESS: return false
		_guarda.append(ResourceLoader.load_threaded_get(_pedidas.pop_back()))
	return true

## Tira o mundo de trás da memória. Os filhos vão um a um, poucos por quadro.
func _soltar() -> void:
	Vigia.passo("vizinho sai: " + vizinho.id)
	_pinturas_prontas(true); _guarda.clear()
	vizinho.largar()
	vizinho.visible = false
	_lixo.append(vizinho)
	_lixo.append_array(vizinho.get_children())
	vizinho = null

## O jogador passou o arco: o vizinho vira o mundo de agora e tudo se desloca para ele ficar no zero.
func _cruzar() -> void:
	var velho := ativo; var novo := vizinho; var j: Jogador = Jogo.jogador
	var d := _lugar(novo.id) - _lugar(velho.id)
	ativo = novo; vizinho = velho
	velho.adormecer()
	_assentar()
	Jogo.mundo = novo
	Jogo.d.mundo = novo.id
	j.deslocar(-d)
	# O que voa ou some sozinho segue com o jogador; o que é do lugar fica no lugar.
	for n in velho.get_children(): if velho.passageiro(n): n.reparent(novo)
	novo.acordar(velho)
	Jogo.principal.mundo_cruzado(novo)
	if not Jogo.d.mundos_livres.has(novo.id): Jogo.d.mundos_livres.append(novo.id)
	Vigia.passo("cruzou: " + novo.id)
	Jogo.avisar(novo.def.nome, Color(novo.def.paleta[0]).lightened(0.3))

## Durante a forja nada disso aparece.
func dormir(sim: bool) -> void:
	dormindo = sim
	visible = not sim
	process_mode = PROCESS_MODE_DISABLED if sim else PROCESS_MODE_PAUSABLE
	ativo.ambiente.process_mode = PROCESS_MODE_PAUSABLE if sim else PROCESS_MODE_INHERIT
