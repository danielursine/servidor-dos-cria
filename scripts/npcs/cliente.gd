class_name Cliente
extends Node3D
## Freguês da vitrine: chega pela estrada, olha uma peça, reage ao preço e vai embora.

var tipo := {}
var modelo: ModeloHumano
var _origem := Vector3.ZERO
var _fila: Array[Vector3] = []
var _espera := 0.0
var _fase := 0     ## 0 chegando, 1 olhando, 2 indo embora
var _comprou := false

static var _de_folga: Array = []       ## fregueses que já foram embora e podem voltar outro dia
const POR_TIPO := 2                    ## rostos guardados de cada tipo antes de começar a repetir

## Freguês pronto para chegar: um que já foi esculpido, se houver, ou uma pessoa nova.
static func pegar() -> Cliente:
	_de_folga = _de_folga.filter(func(c: Variant) -> bool: return is_instance_valid(c) and c.get_parent() == Jogo.mundo)
	var t := Loja.sortear_cliente()
	var iguais: Array = _de_folga.filter(func(c: Cliente) -> bool: return c.tipo.nome == t.nome)
	if iguais.size() >= POR_TIPO:
		var c: Cliente = iguais[randi() % iguais.size()]
		_de_folga.erase(c)
		return c
	var novo: Cliente = load("res://cenas/cliente.tscn").instantiate()
	novo.tipo = t
	Jogo.mundo.add_child(novo)
	return novo

func _ir_embora() -> void:
	remove_from_group("cliente")
	visible = false
	set_process(false)
	_de_folga.append(self)

func comecar(origem: Vector3) -> void:
	add_to_group("cliente")
	_origem = origem
	_fase = 0; _espera = 0.0; _comprou = false
	visible = true
	set_process(true)
	if modelo:
		position = _origem + Vector3(20, 0, -1)
		_fila = [_origem + Vector3(12 + ForjaCasa.folga(), 0, 2), _origem + Vector3(8.6 + ForjaCasa.folga(), 0, 1.0 + randf_range(-0.8, 0.8))]
		return
	if tipo.is_empty(): tipo = Loja.sortear_cliente()
	modelo = ModeloHumano.new()
	add_child(modelo)
	var v := visual_de(tipo, randi())
	modelo.montar(v, 0.006, true)
	Npc.preparar(modelo, v)
	modelo.animador.chao = func(x: float, z: float) -> float: return Jogo.mundo.altura(x, z)
	position = _origem + Vector3(20, 0, -1)
	_fila = [_origem + Vector3(12 + ForjaCasa.folga(), 0, 2), _origem + Vector3(8.6 + ForjaCasa.folga(), 0, 1.0 + randf_range(-0.8, 0.8))]

## Sorteia uma pessoa inteira para o tipo de freguês: corpo, idade, rosto, cabelo e roupa.
static func visual_de(t: Dictionary, semente: int) -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = semente
	var um := func(l: Array) -> Variant: return l[r.randi() % l.size()]
	var f := r.randf() < 0.5
	var idade: String = um.call(["jovem", "adulto", "adulto", "velho"])
	var v := {"sexo": "f" if f else "m", "idade": idade, "altura": r.randf_range(1.56, 1.76) if f else r.randf_range(1.66, 1.92), "peso": r.randf_range(0.88, 1.32),
		"pele": um.call(["#f0c8a4", "#e0ae86", "#d8a47c", "#b88258", "#96643e", "#744a30"]), "olhos": um.call(["#5a3a1c", "#3a6a34", "#3a6a9a", "#2a1a12", "#7a6a3a"]),
		"cor_cabelo": um.call(["#e6e2dc", "#cfc8c0"]) if idade == "velho" else um.call(["#2a1a14", "#6a4020", "#a8401c", "#d8a04a", "#1a1620", "#8a5a34"]),
		"cabelo": um.call(["longo", "tranca", "coque", "rabo", "cacheado"]) if f else um.call(["curto", "topete", "bagunca", "raspado", "calvo", "cacheado"]),
		"barba": "" if f or idade == "jovem" else um.call(["", "curta", "cheia", "bigode", "cavanhaque"]), "humor": um.call(["", "", "alegre"]),
		"calca": um.call(["#6a5642", "#4f4438", "#5a5a68", "#7a5a3c"]), "bota": um.call(["#6a4228", "#4a3224", "#7a4e30"]), "roupa": t.get("cor", "#8a7a4a"), "roupa2": um.call(["#f2e4c6", "#e8c45c", "#fff4e0"])}
	match str(t.get("nome", "")):
		"Camponês": v.merge({"traje": "vestido" if f else "colete", "roupa": um.call(["#8a9a3c", "#b8743a", "#5a86a0", "#b0503c"]), "manga": "curta", "chapeu": "palha"}, true)
		"Desesperado": v.merge({"traje": "tunica", "roupa": um.call(["#7a6458", "#6a6a5a"]), "roupa2": "#8a7462", "peso": 0.86, "humor": "triste", "chapeu": "capuz", "cor_chapeu": "#5f5048"}, true)
		"Ferreiro de fora": v.merge({"traje": "camisa", "roupa": um.call(["#c8b898", "#a85a3a"]), "avental": "#7a4a2c", "manga": "curta", "bracos": 1.2, "peso": 1.18, "itens": ["cinto_ferramentas"]}, true)
		"Viajante": v.merge({"traje": "tunica", "roupa": um.call(["#3f86a8", "#4a8a6a", "#b86a2c"]), "cachecol": um.call(["#e0a83c", "#d8483a"]), "itens": ["mochila"]}, true)
		"Guilda de Caça": v.merge({"traje": "tunica", "roupa": "#a8482a", "roupa2": "#5a7a3a", "chapeu": "pena", "cor_chapeu": "#5a7a3a", "bota_alta": true, "itens": ["aljava", "arco"], "humor": "bravo"}, true)
		"Nobre": v.merge({"traje": "manto", "roupa": um.call(["#7a4aa8", "#2f6fb0", "#a82f5a"]), "roupa2": "#f0c44c", "manga": "larga", "chapeu": "coroa", "itens": ["colar"]}, true)
		"Caçador Lendário": v.merge({"traje": "couraca", "metal": "#d8a83a", "roupa": "#8a2f2a", "roupa2": "#f0c44c", "capa": "#a8322a", "bota_alta": true, "peso": 1.08, "altura": 1.80 if f else 1.94, "itens": ["aljava"], "humor": "bravo"}, true)
	return v

func _process(delta: float) -> void:
	if _espera > 0.0:
		_espera -= delta
		modelo.falando = _fase == 2
		modelo.animar("conversar" if _fase == 2 else "cocar" if _espera < 1.5 and _fase == 1 else "parado", 0, delta)
		rotation.y = lerp_angle(rotation.y, PI * 0.5, delta * 6.0)
		if _espera <= 0.0:
			if _fase == 1: _decidir()
			elif _fase == 2: _fila = [_origem + Vector3(12 + ForjaCasa.folga(), 0, 3), _origem + Vector3(24, 0, -3)]
		return
	if _fila.is_empty():
		if _fase == 0:
			_fase = 1
			_espera = randf_range(1.6, 2.8)
			var dito := FamaForja.dito_do_fregues()
			if dito != "" and randf() < 0.4: Efeitos.fala(self, dito, 2.3, 2.4)
		else: _ir_embora()
		return
	var d := _fila[0] - position
	d.y = 0
	if d.length() < 0.25:
		_fila.pop_front()
		return
	var v := 3.2 if _comprou else 2.2
	position += d.normalized() * v * delta
	position.y = Jogo.mundo.altura(position.x, position.z)
	rotation.y = lerp_angle(rotation.y, atan2(-d.x, -d.z), delta * 8.0)
	modelo.animar("andar", v, delta)

func _decidir() -> void:
	_fase = 2
	_espera = 1.8
	if Jogo.d.vitrine.is_empty():
		var l: Array = Dados.pedidos.reacoes.vazio
		Efeitos.fala(self, l[0])
		return
	var e: Dictionary = Jogo.d.vitrine[Jogo.rng.randi() % Jogo.d.vitrine.size()]
	var nome := Loja.nome_exposto(e)
	var r := Loja.avaliar(tipo, e)
	var cor: Color = {"barato": Color("#8fe07a"), "justo": Color("#ffe9a8"), "caro": Color("#ffb060"), "absurdo": Color("#ff6a50")}.get(r.reacao, Color("#d8cfc0"))
	Efeitos.fala(self, r.texto, 2.3, 3.0, cor)
	if r.compra:
		_comprou = true
		Efeitos.estouro(global_position + Vector3.UP * 1.8, Color("#ffd04a"), 14 if r.reacao == "barato" else 7, 3.0, 0.08)
		Som.em("moeda", global_position)
		Jogo.avisar("%s levou %s por %d." % [tipo.nome, nome, int(e.preco)], Color("#ffd04a"))
		Loja.vender_exposto(e)
	else:
		Som.em("nao", global_position)
