class_name RelogioDeBolso
extends Node3D
## Relógio de bolso: a única barra de vida do jogo, na palma da mão do ferreiro.

var _coracoes: Node3D
var _ponteiro: Node3D
var _min: Node3D

func _ready() -> void:
	var m := Malha.new()
	m.varia = 0.03
	var ouro := Color("#d8a83a")
	m.tex("comum_metal_latao", 0.2)
	m.em(Vector3.ZERO, Vector3(90, 0, 0)).cilindro(0.075, 0.075, 0.022, 14, ouro)
	# Tampa aberta, presa na dobradiça do lado direito.
	m.em(Vector3(0.125, 0.018, 0.028), Vector3(90, 0, 0)).cilindro(0.012, 0.012, 0.03, 6, ouro)
	m.em(Vector3(0.132, 0.02, -0.022), Vector3(90, -62, 0)).cilindro(0.074, 0.07, 0.012, 14, ouro)
	m.tex()
	m.em(Vector3(0, 0, 0.024), Vector3(90, 0, 0)).cilindro(0.062, 0.062, 0.002, 14, Color("#fff6de"))
	m.tex("comum_metal_latao", 0.2)
	m.em(Vector3(0, 0.074, 0.01)).cilindro(0.012, 0.012, 0.02, 6, ouro)
	m.em(Vector3(0, 0.105, 0.01), Vector3(90, 0, 0)).cilindro(0.018, 0.018, 0.006, 8, ouro)
	m.tex()
	for i in 12:
		var a := TAU * i / 12
		m.em(Vector3(sin(a) * 0.052, cos(a) * 0.052, 0.027), Vector3(0, 0, -rad_to_deg(a))).caixa(Vector3(0.003, 0.010 if i % 3 == 0 else 0.005, 0.002), Color("#3a2a1c"))
	m.no(self)
	_ponteiro = _haste(0.03, 0.005)
	_min = _haste(0.045, 0.003)
	_coracoes = Node3D.new()
	add_child(_coracoes)
	visible = false

func _haste(c: float, l: float) -> Node3D:
	var n := Node3D.new()
	n.position.z = 0.029
	add_child(n)
	Malha.new().em(Vector3(0, c * 0.5, 0)).caixa(Vector3(l, c, 0.002), Color("#241a14")).no(n)
	return n

func atualizar() -> void:
	var h := float(Jogo.d.hora)
	_ponteiro.rotation.z = -h / 12.0 * TAU
	_min.rotation.z = -fposmod(h, 1.0) * TAU
	for f in _coracoes.get_children(): f.queue_free()
	var total := int(Evolucao.vida_max() / 10.0)
	var vida := float(Jogo.d.vida)
	for i in total:
		var cheio := clampf((vida - i * 10.0) / 10.0, 0.0, 1.0)
		var mi := MeshInstance3D.new()
		mi.mesh = _coracao()
		# Dois mostradores: a fileira em arco acima e a marca no próprio relógio.
		var u := (i - (total - 1) * 0.5)
		mi.position = Vector3(u * 0.036, 0.155 - u * u * 0.0011, 0.03)
		mi.scale = Vector3.ONE * (0.0165 if cheio > 0.0 else 0.0145)
		mi.material_override = Malha.brilhante(Color("#6f6a68").lerp(Color("#e0303a"), 0.0 if cheio <= 0 else 0.35 + 0.65 * cheio))
		_coracoes.add_child(mi)
		var p := MeshInstance3D.new()
		p.mesh = _coracao()
		var a := TAU * i / total
		p.position = Vector3(sin(a) * 0.036, cos(a) * 0.036, 0.028)
		p.scale = Vector3.ONE * 0.0055
		p.material_override = mi.material_override
		_coracoes.add_child(p)

static func _coracao() -> Mesh:
	return Malha.guardada("coracao", func() -> Mesh:
		var m := Malha.new()
		var pts := PackedVector2Array()
		for i in 18:
			var t := TAU * i / 18
			pts.append(Vector2(pow(sin(t), 3.0), -(13 * cos(t) - 5 * cos(2 * t) - 2 * cos(3 * t) - cos(4 * t)) / 16.0))
		m.t = Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3.ZERO)
		m.chapa(pts, 0.25, Color.WHITE)
		return m.pronta())
