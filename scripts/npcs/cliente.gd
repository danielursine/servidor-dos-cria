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

func comecar(origem: Vector3) -> void:
	add_to_group("cliente")
	_origem = origem
	tipo = Loja.sortear_cliente()
	modelo = ModeloHumano.new()
	add_child(modelo)
	var peles := ["#d8a47c", "#b07850", "#8a5a3a", "#e0b090"]
	modelo.montar({"pele": peles[randi() % 4], "roupa": tipo.cor, "cor_cabelo": ["#2a1a14", "#6a4020", "#c0c0c0", "#1a1620"][randi() % 4], "barba": randf() < 0.3})
	modelo.animador.chao = func(x: float, z: float) -> float: return Jogo.mundo.altura(x, z)
	position = _origem + Vector3(20, 0, -1)
	_fila = [_origem + Vector3(12, 0, 2), _origem + Vector3(8.6, 0, 1.0 + randf_range(-0.8, 0.8))]

func _process(delta: float) -> void:
	if _espera > 0.0:
		_espera -= delta
		modelo.animar("parado", 0, delta)
		rotation.y = lerp_angle(rotation.y, PI * 0.5, delta * 6.0)
		if _espera <= 0.0:
			if _fase == 1: _decidir()
			elif _fase == 2: _fila = [_origem + Vector3(12, 0, 3), _origem + Vector3(24, 0, -3)]
		return
	if _fila.is_empty():
		if _fase == 0:
			_fase = 1
			_espera = randf_range(1.6, 2.8)
		else: queue_free()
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
