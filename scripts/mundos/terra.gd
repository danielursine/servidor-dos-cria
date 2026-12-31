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
var passos: Array[Passo] = []  ## um por ligação, todos de pé desde o começo
var passo: Passo               ## o mais perto de quem joga
var liga := {}                 ## a ligação dele
var guardados := {}            ## o que é caro de erguer sai do mundo inteiro e volta igual: nome -> {no, fontes, bocas}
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
	ativo = _novo()
	ativo.id = id
	Jogo.mundo = ativo
	for l: Dictionary in ligacoes():
		var n := Passo.new()
		add_child(n); n.montar(l); n.erguer(); passos.append(n)
	_escolher(null)
	_assentar()
	if id != "gaia": _adiantar_forja()
	ativo.montar(id)
	return ativo

func _novo() -> Mundo:
	var m: Mundo = load("res://cenas/mundo.tscn").instantiate()
	add_child(m)
	return m

## A ligação que vale: a da boca mais perto. Com um vizinho de pé, é a dele até ele sair.
func _escolher(p: Variant) -> void:
	if passo and is_instance_valid(vizinho): return
	var menor := INF; var antes := passo
	for n in passos:
		if not ativo.id in [n.def.a, n.def.b]: continue
		var d := (p as Vector2).distance_to(Dados.v2(n.def.de if n.def.a == ativo.id else n.def.para)) if p is Vector2 else 0.0
		if d < menor: menor = d; passo = n; liga = n.def
	if antes and antes != passo: antes.miudo(false)

func _assentar() -> void:
	var o := _lugar(ativo.id)
	for m: Mundo in [ativo, vizinho]: if is_instance_valid(m): m.position = _lugar(m.id) - o if m != ativo else Vector3.ZERO
	for n in passos:
		var d := Dados.v2(n.def.de); n.position = _lugar(n.def.a) + Vector3(d.x, 0, d.y) - o
		n.visible = ativo.id in [n.def.a, n.def.b]
		n.process_mode = PROCESS_MODE_INHERIT if n.visible else PROCESS_MODE_DISABLED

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
	var melhor := passo; var menor := INF
	for n in passos:
		var q := _em(n, p); var d := maxf(absf(q.x), absf(q.y + n.comp * 0.5))
		if n.visible and d < menor: menor = d; melhor = n
	return melhor.altura(_em(melhor, p))
static func _em(n: Passo, p: Vector2) -> Vector2: return p - Vector2(n.position.x, n.position.z)
## O pé do paredão que entra na terra dos mundos, perto das bocas.
func encosta(p: Vector2) -> float:
	var h := -99.0
	for n in passos:
		var q := _em(n, p); var t := n.onde(q)
		if n.visible and t > -0.2 and t < 1.2 and absf(q.x) < 60.0: h = maxf(h, n.altura(q))
	return h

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
	for n in passos:
		if not id in [n.def.a, n.def.b]: continue
		var q := p - (Dados.v2(n.def.de) if n.def.a == id else Dados.v2(n.def.para) + Vector2(0, float(n.def.comp)))
		var t := n.onde(q)
		if t >= -0.2 and t <= 1.2: return Vector2(n.altura(q), absf(q.x - n.eixo(t)) - n.meia(t))
	return Vector2(-99, 99)

## Até onde vai a terra em volta deste mundo: para no meio do desfiladeiro, do lado em que houver um. x = menor z, y = maior.
func limites(id: String, meio: float, folga: float) -> Vector2:
	var r := Vector2(-INF, INF)
	for l: Dictionary in ligacoes():
		if l.a == id: r.x = -meio - folga
		if l.b == id: r.y = meio + folga
	return r

## Onde quem anda pode estar: no círculo do mundo, no desfiladeiro, ou no círculo do vizinho.
func limitar(p: Vector2, folga: float) -> Vector2:
	var r := ativo.tam * folga
	if p.length() <= r or passo == null: return p.limit_length(r)
	for n in passos: if n.visible and Jogo.passagem_aberta(str(n.def.a), str(n.def.b)) and n.dentro(_em(n, p)): return p
	if not aberto(): return p.limit_length(r)
	var q := _no_passo(p)
	if is_instance_valid(vizinho):
		var c := Vector2(vizinho.position.x, vizinho.position.z)
		if p.distance_to(c) <= vizinho.tam * folga: return p
	var a := p.limit_length(r)
	var b := passo.segurar(q) + Vector2(passo.position.x, passo.position.z)
	return a if a.distance_to(p) <= b.distance_to(p) else b

## Quem acabou de chegar: a ligação perto dele já vale no primeiro quadro.
func firmar() -> void:
	if is_instance_valid(Jogo.jogador): _escolher(Vector2(Jogo.jogador.global_position.x, Jogo.jogador.global_position.z))

# ---------------------------------------------------------------- forja guardada
## A forja leva perto de um décimo de segundo para erguer. Em vez de refazer a cada volta, ela sai da árvore
## inteira e é devolvida no lugar. Quem começa a partida em outro mundo já a ergue com a tela coberta.
func guardar(nome: String, n: Node3D, a: Ambiente) -> void:
	var meu := func(f: Array) -> bool: return is_instance_valid(f[0]) and (f[0] == n or n.is_ancestor_of(f[0]))
	guardados[nome] = {"no": n, "onde": n.global_position - (a.get_parent() as Node3D).global_position, "fontes": a._fontes.filter(meu), "bocas": a._bocas.filter(meu)}
	n.get_parent().remove_child(n)

## Devolve o nó já no pai novo, com as luzes e a fumaça dele, ou nada se não houver.
func devolver(nome: String, pai: Node3D, onde: Vector3, a: Ambiente) -> Node3D:
	if not guardados.has(nome): return null
	var g: Dictionary = guardados[nome]; guardados.erase(nome)
	if not is_instance_valid(g.no): return null
	pai.add_child(g.no); g.no.position = onde
	var d: Vector3 = g.no.global_position - (a.get_parent() as Node3D).global_position - g.onde
	for q: Array in [[g.fontes, a._fontes], [g.bocas, a._bocas]]:
		for f: Array in q[0]: f[1] += d; q[1].append(f)
	a._sujo = true
	if g.no.has_method("voltou"): g.no.voltou()
	return g.no

func _adiantar_forja() -> void:
	var m := Mundo.new(); m.id = "gaia"; add_child(m); m.set_process(false)
	m.ambiente = Ambiente.new(); m.add_child(m.ambiente)
	var antes := Jogo.mundo; Jogo.mundo = m
	var f := ForjaCasa.new(); m.add_child(f); guardar("forja", f, m.ambiente)
	Jogo.mundo = antes; m.free()

func _notification(o_que: int) -> void:
	if o_que == NOTIFICATION_PREDELETE: for g: Dictionary in guardados.values(): if is_instance_valid(g.no): g.no.free()

# ---------------------------------------------------------------- o que existe agora
func _process(delta: float) -> void:
	if dormindo or passo == null: return
	var j: Jogador = Jogo.jogador
	if not is_instance_valid(j) or not j.is_inside_tree(): return
	var p := Vector2(j.global_position.x, j.global_position.z)
	_escolher(p)
	var boca := Dados.v2(liga.de if ativo.id == liga.a else liga.para)
	var t := caminho(p); var meu := t if ativo.id == liga.a else 1.0 - t      # quanto já andei para o outro lado
	var dist := 0.0 if meu > 0.0 else p.distance_to(boca)
	var ini := Time.get_ticks_usec()
	passo.miudo(dist < 62.0)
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
	for n in vizinho.find_children("*", "ForjaCasa", true, false): guardar("forja", n, vizinho.ambiente)
	for n in vizinho.find_children("*", "Oficina", false, false): guardar("oficina", n, vizinho.ambiente)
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
