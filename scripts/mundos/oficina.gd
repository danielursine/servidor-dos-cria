class_name Oficina
extends Node3D
## Puxado ao lado da forja onde o ferreiro contratado bate. Só existe enquanto há alguém contratado.
## A peça da vez esfria na bigorna conforme o serviço anda, e a pronta espera na mesa.

const ONDE := Vector3(-9.4, 0, 6.6)
const GIRO := 42.0
const LUGAR := [Vector3(-1.75, 0, 0.35), Vector3(1.75, 0, 0.35)]    ## bigornas

var _n := -1
var _pecas: Array[MeshInstance3D] = []
var _chave := ["", ""]
var _mesa: Node3D
var _na_mesa := -1
var _t := 0.0

static func ponto(p: Vector3) -> Vector3: return Transform3D(Basis(Vector3.UP, deg_to_rad(GIRO)), ONDE) * p

func _ready() -> void:
	position = Jogo.mundo.no_chao(Vector2(ONDE.x, ONDE.z))
	rotation_degrees.y = GIRO
	Jogo.contratados_mudaram.connect(_rever)
	Jogo.upgrades_mudaram.connect(_rever)
	_rever()

func _rever() -> void:
	var n := 0 if Encomendas.turma().is_empty() and Jogo.d.entregas.is_empty() else Encomendas.bigornas()
	if n == _n: return
	_n = n
	Jogo.mundo.ambiente.esquecer(self)
	for f in get_children():
		f.remove_from_group("interagivel")
		f.queue_free()
	_pecas.clear()
	_chave = ["", ""]
	_na_mesa = -1
	if n > 0: _erguer()

func _erguer() -> void:
	var o := Obra.new()
	var m := o.m; var d := o.d
	var mad := Color("#6b4630"); var clara := Color("#a87448"); var pedra := Color("#a89d90"); var ferro := Color("#646a78")
	const MAD := "gaia_madeira_casa"; const FERRO := "comum_metal_ferro"; const PEDRA := "gaia_pedra_cinza-quente"
	# Chão batido com laje torta na beira, em vez de piso novo.
	m.tex("gaia_chao_terra-batida", 0.35).em(Vector3(0, -0.10, 0)).cilindro(3.5, 3.3, 0.14, 14, Color("#8a6a48"))
	m.tex(PEDRA, 0.4)
	for i in 9: Obra.bloco(m, Vector3(-3.0 + i * 0.76, -0.06, 1.95 - absf(i - 4) * 0.12), Vector3(0.66, 0.15, 0.5), pedra.darkened(0.06 * (i % 3)), 0.05, Vector3(0, (i % 3 - 1) * 6, 0))
	# Quatro esteios, travessa e lona em remendo.
	m.tex(MAD, 0.8)
	for x: float in [-3.0, 3.0]:
		Obra.bloco(m, Vector3(x, 0, -1.6), Vector3(0.2, 3.15, 0.2), mad, 0.03)
		Obra.bloco(m, Vector3(x, 0, 1.55), Vector3(0.18, 2.5, 0.18), mad, 0.03)
		Obra.viga_de(m, Vector3(x, 3.08, -1.75), Vector3(x, 2.42, 1.75), 0.13, mad)
		Obra.viga_de(m, Vector3(x, 2.4, -1.6), Vector3(x - signf(x) * 0.6, 3.05, -1.6), 0.11, mad)
	for q: Array in [[3.1, -1.6], [2.46, 1.55]]: Obra.viga_de(m, Vector3(-3.2, q[0], q[1]), Vector3(3.2, q[0], q[1]), 0.14, mad)
	o.toldo(Vector3(0, 3.24, -1.75), 0.0, 6.4, 3.6, 0.68, Obra.cor("#a8442e"), Obra.cor("#e4cfa0"))
	# Parede de fundo a meia altura, com ferramenta pendurada.
	m.tex(MAD, 0.75)
	for i in 5: Obra.bloco(m, Vector3(0, 0.12 + i * 0.36, -1.62), Vector3(5.9, 0.33, 0.07), clara.darkened(0.10 + 0.07 * (i % 2)), 0.02)
	for i in 5:
		var x := -2.5 + i * 0.42
		d.tex(MAD, 0.8).em(Vector3(x, 1.12, -1.55)).caixa(Vector3(0.04, 0.42, 0.04), mad)
		d.tex(FERRO, 0.6).em(Vector3(x, 1.38, -1.55)).caixa(Vector3(0.2 - 0.03 * (i % 3), 0.11, 0.09), ferro.darkened(0.1 * (i % 2)))
	# Braseiro de ferro e barril de têmpera entre as bigornas.
	m.tex(PEDRA, 0.5)
	Obra.bloco(m, Vector3(0, 0, -0.95), Vector3(1.25, 0.72, 0.95), pedra.darkened(0.1), 0.06)
	m.tex(FERRO, 0.6)
	for q: Array in [[Vector3(0, 0.72, -0.5), Vector3(1.2, 0.16, 0.08)], [Vector3(0, 0.72, -1.4), Vector3(1.2, 0.16, 0.08)], [Vector3(-0.58, 0.72, -0.95), Vector3(0.08, 0.16, 0.9)], [Vector3(0.58, 0.72, -0.95), Vector3(0.08, 0.16, 0.9)]]: Obra.bloco(m, q[0], q[1], ferro, 0.02)
	m.tex()
	for i in 14: m.em(Vector3(-0.44 + (i % 5) * 0.22, 0.75, -1.22 + (i / 5) * 0.26), Vector3(0, i * 47, 0)).bola(0.12, 5, 3, Obra.cor("#2a1c18"))
	m.brasa()
	for i in 9: m.em(Vector3(-0.34 + (i % 4) * 0.23, 0.82, -1.15 + (i / 4) * 0.2), Vector3(0, i * 31, 0)).bola(0.085, 5, 3, Obra.cor(["#ff6a1c", "#ff9a2c", "#ffc24a"][i % 3]))
	m.tex(MAD, 0.7).em(Vector3(0.05, 0, 0.12)).cilindro(0.25, 0.29, 0.62, 10, clara.darkened(0.2), Obra.cor("#2f5a68"))
	m.tex(FERRO, 0.6)
	for y: float in [0.1, 0.46]: m.em(Vector3(0.05, y, 0.12)).tubo(0.275 + y * 0.045, 0.285 + y * 0.045, 0.06, 10, ferro)
	for i in _n: _bigorna(m, LUGAR[i], ferro)
	if _n == 1:
		# Lugar vago: cepo sem bigorna e lenha em cima.
		m.tex(MAD, 0.5).em(LUGAR[1]).cilindro(0.34, 0.30, 0.5, 10, mad.lightened(0.1), clara)
		for i in 3: m.em(LUGAR[1] + Vector3(-0.2 + i * 0.17, 0.58 + (0.13 if i == 1 else 0.0), 0.28), Vector3(-90, 0, 0)).cilindro(0.075, 0.075, 0.6, 7, mad.lightened(0.06 * i), clara)
	# Cepo de sentar no almoço, um de cada lado.
	for x: float in [-3.75, 3.75]: m.tex(MAD, 0.5).em(Vector3(x, -0.06, 0.95)).cilindro(0.27, 0.25, 0.46, 9, mad, clara)
	# Mesa das peças prontas.
	m.tex(MAD, 0.75)
	Obra.bloco(m, Vector3(0, 0.72, 1.3), Vector3(1.75, 0.09, 0.62), clara, 0.02)
	for x: float in [-0.76, 0.76]:
		for z: float in [1.07, 1.53]: Obra.bloco(m, Vector3(x, 0, z), Vector3(0.09, 0.72, 0.09), mad, 0.015)
	o.luzes = [[Vector3(0, 1.05, -0.85), Color("#ff8a3a"), 0.0, 0.0, 1.0, 1.0, 1.0], [Vector3(0, 1.9, 0.75), Color("#ffa860"), 1.5, 1.9, 6.5, 1.0, 0.01]]
	o.erguer(self)
	Estruturas.parede(self, Vector3(0, 0.9, -1.62), Vector3(6.0, 1.8, 0.2))
	Estruturas.parede(self, Vector3(0, 0.45, -0.6), Vector3(1.3, 0.9, 1.7))
	Estruturas.parede(self, Vector3(0, 0.4, 1.3), Vector3(1.8, 0.8, 0.65))
	for p: Vector3 in LUGAR: Estruturas.parede(self, p + Vector3.UP * 0.45, Vector3(0.7, 0.9, 0.5))
	for i in _n:
		var mi := MeshInstance3D.new()
		mi.position = LUGAR[i] + Vector3(-0.14, 0.892, 0.02)
		mi.basis = _deitada(8)
		add_child(mi)
		_pecas.append(mi)
	_mesa = Node3D.new()
	add_child(_mesa)
	Interagivel.criar(self, Vector3(0, 0, 1.9), func() -> String: return "Pegar a peça pronta" if not Jogo.d.entregas.is_empty() else "Ver as encomendas", _usar, 1.9)

## De chapa na mesa: a ponta para o lado e o fio na horizontal.
static func _deitada(graus: float) -> Basis:
	return Basis(Vector3.UP, deg_to_rad(graus)) * Basis(Vector3.BACK, -PI / 2) * Basis(Vector3.UP, PI / 2)

static func _bigorna(m: Malha, p: Vector3, f: Color) -> void:
	m.tex("gaia_madeira_casa", 0.4).em(p).cilindro(0.33, 0.29, 0.54, 10, Color("#7a5236"), Color("#a87448"))
	m.tex("comum_metal_ferro", 0.7).em(p + Vector3(0, 0.54, 0)).prisma([[0.0, 0.24, 0.16, 0.03], [0.06, 0.24, 0.16, 0.03], [0.12, 0.14, 0.09, 0.03], [0.18, 0.14, 0.09, 0.03], [0.24, 0.29, 0.14, 0.03], [0.33, 0.31, 0.15, 0.02]], f)
	m.em(p + Vector3(-0.29, 0.81, 0), Vector3(0, 0, 84), Vector3(0.72, 1, 1.15)).cilindro(0.095, 0.012, 0.32, 8, f.lightened(0.08))

func _usar() -> void:
	if not Jogo.d.entregas.is_empty(): Jogo.ui.abrir_entrega(Jogo.d.entregas[0])
	else: Jogo.ui.abrir_encomendas(Encomendas.turma()[0])

func _process(delta: float) -> void:
	_t -= delta
	if _t > 0.0 or _n <= 0: return
	_t = 0.4
	if Encomendas.turma().is_empty() and Jogo.d.entregas.is_empty(): _rever(); return
	var turma := Encomendas.turma()
	for i in _pecas.size():
		var e := Encomendas.atual(turma[i]) if i < turma.size() else {}
		_pecas[i].visible = not e.is_empty() and e.pago
		if not _pecas[i].visible: continue
		if _chave[i] != str(e.n):
			_chave[i] = str(e.n)
			_pecas[i].mesh = _rascunho(e)
			_pecas[i].material_overlay = Malha.brilhante(Color("#ff7a1c"), 0.9).duplicate()
		# Começa barra curta em brasa e termina no tamanho certo, quase fria.
		var k := clampf(float(e.feitas) / float(e.horas), 0.0, 1.0)
		_pecas[i].scale = Vector3(lerpf(0.75, 0.55, k), lerpf(0.30, 0.55, k), 0.55)
		var calor := 0.5 + 0.5 * cos(k * TAU * 3.0)
		(_pecas[i].material_overlay as StandardMaterial3D).albedo_color = Color(Color("#ff5a14").lerp(Color("#ffc860"), calor), lerpf(0.9, 0.12, k) * (0.6 + 0.4 * calor))
	if _na_mesa != Jogo.d.entregas.size():
		_na_mesa = Jogo.d.entregas.size()
		for f in _mesa.get_children(): f.queue_free()
		for i in mini(4, _na_mesa):
			var mi := MeshInstance3D.new()
			mi.mesh = ModeloArma.malha(Jogo.d.entregas[i].item)
			mi.position = Vector3(-0.45, 0.85, 1.13 + i * 0.12)
			mi.basis = _deitada(4 - i * 3).scaled_local(Vector3.ONE * 0.62)
			_mesa.add_child(mi)

static func _rascunho(e: Dictionary) -> Mesh:
	var pid := FabricaItem.id_principal(e.tipo)
	var p := FabricaItem.parte_crua(e.tipo, pid, e.mat)
	p.molde = e.modelo.molde if e.modelo.has("molde") else FabricaItem.molde_ideal(e.tipo, pid)
	var it := {"uid": -1, "tipo": e.tipo, "partes": {pid: p}, "encantos": [], "maldito": false, "desgaste": 0.0}
	FabricaItem.recalcular(it)
	return ModeloArma.malha(it)
