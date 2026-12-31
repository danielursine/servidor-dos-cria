class_name Teia
extends Node3D
## Teia no chão: segura quem pisa. A de bicho gruda o jogador; a do jogador prende bicho. Golpe perto rasga.

var raio := 2.0
var vida := 9999.0
var do_jogador := false
var _tic := 0.0

## Teia redonda, deitada, de fios chatos: uma malha só, dos dois lados.
static func malha(raios := 9, voltas := 4) -> Mesh:
	return Malha.guardada("teia_%d_%d" % [raios, voltas], func() -> Mesh:
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var fio := func(a: Vector3, b: Vector3, l: float) -> void:
			var s := (b - a).cross(Vector3.UP).normalized() * l
			for v: Vector3 in [a - s, a + s, b + s * 0.7, a - s, b + s * 0.7, b - s * 0.7]: st.add_vertex(v)
		var pt := func(i: int, u: float) -> Vector3:
			var g := TAU * i / raios + 0.16 * sin(i * 5.3); var q := u * (0.86 + 0.14 * sin(i * 3.7))
			return Vector3(cos(g) * q, 0.0, sin(g) * q)
		for i in raios:
			fio.call(Vector3.ZERO, pt.call(i, 1.0), 0.012)
			for v in voltas:
				var u := (v + 1.0) / (voltas + 0.35)
				var a: Vector3 = pt.call(i, u); var b: Vector3 = pt.call((i + 1) % raios, u); var m := (a + b) * 0.46
				fio.call(a, m, 0.009); fio.call(m, b, 0.009)
		return st.commit())

static func tinta(cor := Color("#8f88aa")) -> Material:
	return Malha.guardado("teia_" + cor.to_html(), func() -> Material:
		var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.albedo_color = cor
		return m)

static func no(pai: Node, pos: Vector3, tam: float, giro := Vector3.ZERO, cor := Color("#8f88aa")) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); mi.mesh = malha(); mi.material_override = tinta(cor); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.scale = Vector3.ONE * tam; mi.position = pos; mi.rotation = giro; mi.visibility_range_end = 40.0
	pai.add_child(mi)
	return mi

## Fios em volta de quem está preso.
static func casulo(r := 0.62, alto := 1.5) -> Node3D:
	var n := Node3D.new()
	for i in 4: no(n, Vector3(0, alto * (0.12 + 0.24 * i), 0), r * (1.0 - 0.08 * i), Vector3(0.35 * sin(i * 2.1), i * 1.3, 0.35 * cos(i * 1.7)), Color("#dcd6ee"))
	for i in 3: no(n, Vector3(0, alto * 0.45, 0), r * 1.25, Vector3(PI / 2, i * PI / 3, 0), Color("#dcd6ee"))
	return n

## Bola de teia que voa. Aparada no tempo certo, volta e prende quem cuspiu.
static func cuspir(autor: Node3D, alvo: Vector3, vel: float, dano: float, forca: float) -> Projetil:
	var de := autor.global_position + Vector3.UP * (1.2 if autor is Jogador else float(autor.altura) * 0.6)
	var d := (alvo - de).normalized()
	var p := Projetil.criar(Malha.guardada("bola_teia", func() -> Mesh:
		var m := Malha.new(); m.varia = 0.05; m.brasa(); m.em(Vector3.ZERO).bola(0.20, 7, 5, Color("#efeaff"), 0.16, 3)
		for i in 3: m.em(Vector3(0, 0, 0.22 + 0.16 * i)).bola(0.11 - 0.025 * i, 5, 4, Color("#cfc6ea"), 0.2, i)
		return m.pronta()), de + d * 0.7, d * vel)
	p.contra_jogador = not autor is Jogador
	p.raio = 0.42; p.vida = 1.5; p.gira = 9.0
	p.golpe = {"dano": dano, "naturezas": {"teia": forca}, "origem": de, "autor": autor, "empurra": 0.5, "cor": Color("#efeaff")}
	p.ao_acertar = func(pos: Vector3, _a: Node) -> void:
		Efeitos.estouro(pos, Color("#efeaff"), 9, 3.2, 0.06, 2.0); Som.em("respingo", pos, 1.7)
	Som.em("vento", de, 1.5)
	return p

static func estender(pos: Vector3, r: float, tempo: float, autor: Node, pai: Node = null) -> Teia:
	var t := Teia.new(); t.raio = r; t.vida = tempo; t.do_jogador = autor is Jogador
	(pai if pai else Jogo.mundo).add_child(t)
	t.global_position = pos + Vector3.UP * 0.07
	no(t, Vector3.ZERO, r, Vector3.ZERO, Color("#d6f59a") if t.do_jogador else Color("#8f88aa"))
	if tempo < 100.0: t.scale = Vector3.ONE * 0.1; t.create_tween().tween_property(t, "scale", Vector3.ONE, 0.18)
	return t

func _physics_process(delta: float) -> void:
	vida -= delta; _tic -= delta
	if vida <= 0.0: queue_free(); return
	if _tic > 0.0: return
	_tic = 0.15
	var j: Jogador = Jogo.jogador
	if do_jogador:
		for a: Node in get_tree().get_nodes_in_group("alvo"):
			if a.vivo() and a.get("estados") != null and a.global_position.distance_to(global_position) < raio + float(a.raio) * 0.5: a.estados.por("teia", 0.4); a.estados.por("envenenar", 1.0, 1.0)
	elif is_instance_valid(j) and j.global_position.distance_to(global_position) < raio * 0.9 and j.is_on_floor():
		if j.estado in ["atacar", "carregar"]: rasgar(); return
		if float(j._resistencias().get("teia", 0.0)) < 0.5: j.estados.por("pegajoso", 0.3)

func rasgar() -> void:
	Efeitos.estouro(global_position + Vector3.UP * 0.3, Color("#efeaff"), 14, 3.5, 0.06, 3.0); Som.em("corte", global_position, 1.5)
	queue_free()
