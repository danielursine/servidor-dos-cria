class_name Espinho
extends Node3D
## Roseira do Narciso: o chão avisa, os espinhos sobem de uma vez. O círculo prende, a fileira só fere.

var raio := 1.6
var _espera := 0.8
var _vida := 1.5
var _g := {}
var _mi: MeshInstance3D
var _subiu := false

## Moita de hastes tortas com espinho e duas rosas escuras. Uma malha para todas.
static func moita() -> Mesh:
	return Malha.guardada("roseira_brava", func() -> Mesh:
		var m := Malha.new(); m.varia = 0.06
		for i in 11:
			var g := i * 2.4; var r := 0.12 + 0.075 * i
			var p := Vector3(cos(g) * r, -0.15, sin(g) * r); var alto := 1.55 - r * 0.85 + 0.2 * sin(i * 3.1)
			var meio := p + Vector3(cos(g + 0.9) * 0.36, alto * 0.50, sin(g + 0.9) * 0.36); var topo := meio + Vector3(cos(g - 0.9) * 0.34, alto * 0.50, sin(g - 0.9) * 0.34)
			var c := Color("#4a2a34") if i % 3 else Color("#2e3a2c")
			Obra.viga_de(m.em(Vector3.ZERO), p, meio, 0.085, c); Obra.viga_de(m.em(Vector3.ZERO), meio, topo, 0.045, c.lightened(0.08))
			for k in 5:
				var q := p.lerp(meio, 0.40 + 0.28 * k) if k < 3 else meio.lerp(topo, 0.30 * (k - 2))
				m.em(q, Vector3(64, i * 70 + k * 120, 0)).cilindro(0.034, 0.002, 0.21, 3, Color("#c8a890"))
			if i in [1, 4, 7]: rosa(m, topo, 0.12, Color("#8a1432"))
		return m.pronta())

static func rosa(m: Malha, p: Vector3, r: float, cor: Color, giro := Vector3.ZERO) -> void:
	for k in 3:
		for i in 5 - k: m.em(p, giro + Vector3(0, i * 360.0 / (5 - k) + k * 31, 0)).chapa(PackedVector2Array([Vector2(0, 0), Vector2(r * (0.62 - 0.12 * k), r * 0.35), Vector2(r * (0.95 - 0.28 * k), r * (0.55 + 0.3 * k)), Vector2(r * (0.45 - 0.1 * k), r * (0.95 + 0.22 * k)), Vector2(0, r * 0.75)]), r * 0.10, cor.lightened(0.10 * (2 - k)))
	m.em(p + Basis.from_euler(giro * PI / 180.0) * Vector3(0, r * 0.6, 0)).bola(r * 0.34, 6, 4, cor.darkened(0.25))

## O que enrola em quem ficou preso.
static func laco() -> Node3D:
	var n := Node3D.new()
	var mi := MeshInstance3D.new(); mi.material_override = Malha.material(); n.add_child(mi)
	mi.mesh = Malha.guardada("roseira_laco", func() -> Mesh:
		var m := Malha.new(); m.varia = 0.05; var ant := Vector3.ZERO
		for i in 34:
			var g := i * 0.62; var y := 0.05 + i * 0.038; var r := 0.52 - 0.10 * sin(i * 0.3)
			var p := Vector3(cos(g) * r, y, sin(g) * r)
			if i > 0: Obra.viga_de(m.em(Vector3.ZERO), ant, p, 0.055, Color("#4a2a34"))
			if i % 2: m.em(p, Vector3(0, -rad_to_deg(g), -80)).cilindro(0.022, 0.002, 0.13, 4, Color("#c8a890"))
			if i % 11 == 6: rosa(m, p, 0.10, Color("#a81a3c"), Vector3(0, -rad_to_deg(g), -70))
			ant = p
		return m.pronta())
	return n

static func brotar(pos: Vector3, r: float, espera: float, autor: Node, dano: float, prende: bool) -> Espinho:
	var e := Espinho.new(); e.raio = r; e._espera = espera
	Jogo.mundo.add_child(e); e.global_position = Jogo.mundo.no_chao(Vector2(pos.x, pos.z))
	e._g = {"dano": dano, "naturezas": {"espinho": 1.0, "veneno": 0.7} if prende else {"veneno": 0.25}, "origem": e.global_position, "autor": autor, "empurra": 0.5 if prende else 3.0, "inaparavel": true, "cor": Color("#c0204a")}
	Efeitos.zona(e.global_position, r, Color("#ff3a6a"), espera)
	return e

func _physics_process(delta: float) -> void:
	_espera -= delta
	if _espera > 0.0: return
	if not _subiu:
		_subiu = true
		_mi = MeshInstance3D.new(); _mi.mesh = moita(); _mi.material_override = Malha.material(); add_child(_mi); _mi.rotation.y = randf() * TAU
		_mi.scale = Vector3(raio * 0.85, 0.05, raio * 0.85)
		_mi.create_tween().tween_property(_mi, "scale", Vector3(raio * 0.85, 1.0 + raio * 0.12, raio * 0.85), 0.10).set_ease(Tween.EASE_OUT)
		Som.em("racha", global_position, 1.3); Efeitos.estouro(global_position + Vector3.UP * 0.3, Color("#8a1432"), 10, 4.0, 0.09, 7.0)
		var j: Jogador = Jogo.jogador
		if is_instance_valid(j) and ((j.global_position - global_position) * Vector3(1, 0, 1)).length() < raio + 0.25 and j.global_position.y - global_position.y < 0.9: j.levar_golpe(_g)
	_vida -= delta
	if _vida < 0.4: _mi.position.y -= delta * 4.5
	if _vida <= 0.0: queue_free()
