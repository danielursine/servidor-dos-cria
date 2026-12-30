class_name Explosao
extends RefCounted
## A pancada que vem do alto: terra que levanta, chão que racha, anel da cor da arma e o que o material solta.
## Só desenho e som. O dano é do golpe (Jogador._onda_no_chao).

const RACHA := 1.5             ## segundos que a rachadura fica
static var _panos: Array = []

## Que explosão esta arma faz. O material fala mais alto que a natureza fraca que ele carrega.
static func tipo(a: Dictionary, untado: Dictionary) -> String:
	var passado := int(untado.get("golpes", 0)) > 0
	if passado and untado.get("slime", false): return "slime"
	var nat := FabricaItem.naturezas_golpe(a).duplicate() if not a.is_empty() else {}
	if passado and untado.nat != "": nat[untado.nat] = float(nat.get(untado.nat, 0.0)) + float(untado.forca) + 0.3
	var mais := ""; var pico := 0.12
	for n: String in nat: if float(nat[n]) > pico: pico = nat[n]; mais = n
	if mais in ["", "veneno"] and not passado:
		for p: Dictionary in a.get("partes", {}).values():
			if "mercurio" in str(p.get("props", {}).get("principal", "")): return "mercurio"
	return mais if mais != "" else "terra"

static func cores(qual: String, a: Dictionary, untado: Dictionary) -> Array:
	return {"mercurio": [Color("#f4f9ff"), Color("#8fa3ba")], "gelo": [Color("#e8fbff"), Color("#4aaef2")], "demoniaco": [Color("#c05cff"), Color("#3a0f5c")],
		"sagrado": [Color("#fffbe0"), Color("#ffc94a")], "eletrico": [Color("#fffbd0"), Color("#ffc21a")], "peso": [Color("#ffe2ae"), Color("#9a6a3a")], "terra": [Color("#fff0cc"), Color("#e09a4a")]}.get(qual, RastroLamina.cores_de(a, untado))

static func no_chao(onde: Vector3, r: float, forte: bool, a: Dictionary, untado: Dictionary) -> void:
	if not is_instance_valid(Jogo.mundo): return
	var qual := tipo(a, untado)
	var c := cores(qual, a, untado)
	var terra := Color(Jogo.mundo.def.pintura.terra)
	var farto: int = int(Jogo.grafico.particulas)
	_rachar(onde, r * (1.25 if qual == "peso" else 1.0), forte, c)
	# Terra: coroa de poeira baixa e torrões que saltam para fora.
	var n: int = [3, 4, 6][farto] if forte else [2, 3, 4][farto]
	var giro := randf() * TAU
	for i in n:
		var d := Vector3(cos(giro + TAU * i / n), 0, sin(giro + TAU * i / n))
		var p := onde + d * r * 0.62
		p.y = Jogo.mundo.altura(p.x, p.z) + 0.30
		Efeitos.marca(Efeitos.M.NUVEM, p, terra.lightened(0.38), terra.darkened(0.18), (1.7 if forte else 1.15) * randf_range(0.85, 1.15), 0.62 if forte else 0.45)
	Efeitos.estouro(onde + Vector3.UP * 0.1, terra.darkened(0.15), 18 if forte else 10, 6.2 if forte else 4.2, 0.12, 13.0)
	for i in ([3, 5, 8][farto] if forte else [1, 2, 3][farto]):
		var ang: float = giro + i * 2.4
		Efeitos.naco(NoColeta._naco_pedra(terra.darkened(0.30)), onde + Vector3(cos(ang), 0.3, sin(ang)) * 0.4, Vector3(cos(ang) * 2.8, randf_range(3.0, 5.2) * (1.0 if forte else 0.7), sin(ang) * 2.8), 0.8, randf_range(0.5, 1.0) * (1.0 if forte else 0.7))
	_material(qual, onde, r, forte, c)
	Som.tocar("estrondo", 0.8 if forte else 1.25, 1.0 if forte else 0.7)
	Jogo.principal.tremer(0.48 if forte else 0.26)
	Jogo.principal.congelar_impacto(0.09 if forte else 0.05)
	Jogo.ui.tela.pulso(0.75 if forte else 0.4)
	Acoes.vibrar(1.0 if forte else 0.5, 0.16 if forte else 0.09)

static func _material(qual: String, onde: Vector3, r: float, forte: bool, c: Array) -> void:
	var k := 1.0 if forte else 0.65
	var alto := onde + Vector3.UP * 0.7 * k
	match qual:
		"fogo":
			_pilar(onde, r * 0.42, 3.4 * k, Color("#ff7a20"), 0.55, 1.0)
			Efeitos.marca(Efeitos.M.NUVEM, alto + Vector3.UP * 0.5, Color("#ffd870"), Color("#e8481a"), 2.7 * k, 0.42)
			Efeitos.estouro(onde + Vector3.UP * 0.3, Color("#ffb040"), 18 if forte else 10, 5.0, 0.07, -3.0)
			Efeitos.clarao(alto, Color("#ff8a2a"), 5.5 * k, 0.3)
			Som.tocar("chiado", 0.8, 0.55)
		"veneno":
			for i in 3: Efeitos.marca(Efeitos.M.NUVEM, onde + Vector3(cos(i * 2.1) * r * 0.35, 0.5 + 0.35 * i, sin(i * 2.1) * r * 0.35), Color("#c06cff") if i % 2 else Color("#8ae05a"), Color("#3a7a34"), 2.3 * k, 1.0 + 0.2 * i)
			Efeitos.estouro(alto, Color("#62d850"), 12, 2.4, 0.09, -1.2)
			Som.tocar("silvo", 0.7, 0.6)
		"slime":
			for i in (9 if forte else 5): Efeitos.naco(_gota(Color("#7fe83a")), onde + Vector3.UP * 0.3, Vector3(cos(i * 1.4) * randf_range(1.6, 3.4), randf_range(2.4, 5.0), sin(i * 1.4) * randf_range(1.6, 3.4)), 0.9, randf_range(0.6, 1.3) * k)
			Efeitos.marca(Efeitos.M.NUVEM, alto, Color("#c6ff7a"), Color("#3aa03a"), 2.4 * k, 0.5)
			Som.tocar("visgo", 0.9, 0.9)
		"mercurio":
			for i in (11 if forte else 6): Efeitos.naco(_gota(Color("#dfe8f2")), onde + Vector3.UP * 0.2, Vector3(cos(i * 1.2) * randf_range(1.8, 3.8), randf_range(2.6, 5.4), sin(i * 1.2) * randf_range(1.8, 3.8)), 1.0, randf_range(0.35, 0.95) * k)
			Efeitos.marca(Efeitos.M.ESTRELA, alto, Color.WHITE, Color("#a9bccf"), 2.6 * k, 0.26)
			Som.tocar("metal", 0.75, 0.6)
			Som.tocar("respingo", 1.5, 0.6)
		"gelo":
			_espinhos(onde, r, forte, Color("#bfeaff"), Color("#4fb2f0"), 0.75)
			Efeitos.marca(Efeitos.M.ESTRELA, alto, Color("#f0fcff"), Color("#5ab8ff"), 2.4 * k, 0.24)
			Efeitos.estouro(alto, Color("#dff6ff"), 14, 4.6, 0.10, 11.0)
			Som.tocar("racha", 1.5, 0.7)
		"eletrico":
			for i in (5 if forte else 3):
				var p := onde + Vector3(cos(i * 1.9), 0, sin(i * 1.9)) * r * 0.45 * (0 if i == 0 else 1)
				Efeitos.marca(Efeitos.M.RAIO, p + Vector3.UP * 1.0 * k, Color("#fffbd0"), Color("#ffd42a"), 3.0 * k, 0.16 + 0.05 * i, PI * 0.5 + randf_range(-0.35, 0.35))
			_pilar(onde, 0.22, 6.0 * k, Color("#ffe45a"), 0.22, 0.0)
			Efeitos.clarao(alto, Color("#ffe98a"), 5.0 * k, 0.16)
			Som.tocar("trovao", 1.0, 0.9)
		"sagrado":
			_pilar(onde, r * 0.40, 5.4 * k, Color("#ffd97a"), 0.75, 0.0)
			_pilar(onde, r * 0.16, 7.0 * k, Color("#fff3c8"), 0.6, 0.0)
			Efeitos.clarao(alto, Color("#ffe39a"), 5.0 * k, 0.4)
			Efeitos.estouro(onde + Vector3.UP * 0.3, Color("#fff0b0"), 14, 3.4, 0.06, -3.2)
			Som.tocar("sino", 1.0, 0.8)
		"demoniaco":
			_espinhos(onde, r, forte, Color("#6a2a96"), Color("#14081f"), 0.6)
			for i in 2: Efeitos.marca(Efeitos.M.NUVEM, alto + Vector3.UP * 0.5 * i, Color("#7a2ab0"), Color("#12071c"), 2.7 * k, 0.7 + 0.2 * i)
			Som.tocar("rugido", 0.7, 0.45)
		"vento":
			for i in 3: Efeitos.marca(Efeitos.M.ONDA, onde + Vector3.UP * (0.2 + 0.5 * i), Color("#f2fff8"), Color("#9ad8c4"), r * (2.4 + 0.5 * i), 0.36 + 0.08 * i)
			Som.tocar("vento_forte", 0.7, 0.9)
		"sono":
			for i in 3: Efeitos.marca(Efeitos.M.NUVEM, alto + Vector3(cos(i * 2.1), 0.2 * i, sin(i * 2.1)) * 0.7, Color("#e2d0ff"), Color("#8a6cc8"), 2.1 * k, 0.9)
			Som.tocar("sono", 0.8, 0.6)
		_: Efeitos.marca(Efeitos.M.ESTRELA, alto, c[0], c[1], 2.0 * k, 0.18)

static func _gota(cor: Color) -> Mesh:
	return Malha.guardada("gota" + cor.to_html(), func() -> Mesh: return Malha.new().bola(0.13, 7, 4, cor).pronta())

## Quadrado de lado 2r que veste o relevo em volta de um ponto.
static func pano(onde: Vector3, r: float) -> ArrayMesh:
	const L := 8
	var v := PackedVector3Array(); var uv := PackedVector2Array(); var ix := PackedInt32Array()
	for j in L + 1:
		for i in L + 1:
			var u := Vector2(i, j) / L
			var p := (u - Vector2.ONE * 0.5) * 2.0 * r
			v.append(Vector3(p.x, Jogo.mundo.altura(onde.x + p.x, onde.z + p.y) - onde.y + 0.045, p.y))
			uv.append(u)
	for j in L:
		for i in L:
			var q := j * (L + 1) + i
			ix.append_array([q, q + 1, q + L + 2, q, q + L + 2, q + L + 1])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_TEX_UV] = uv; arr[Mesh.ARRAY_INDEX] = ix
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return am

## Pano moldado no terreno, para a rachadura não boiar em ladeira. Quatro no máximo, reaproveitados.
static func _rachar(onde: Vector3, r: float, forte: bool, c: Array) -> void:
	_panos = _panos.filter(func(x: Variant) -> bool: return is_instance_valid(x) and x.get_parent() == Jogo.mundo)
	var mi: MeshInstance3D = null
	for x: MeshInstance3D in _panos: if not x.visible: mi = x; break
	if mi == null and _panos.size() >= 4: mi = _panos[0]
	if mi == null:
		mi = MeshInstance3D.new()
		mi.material_override = Ambiente._mat("rachadura")
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		Jogo.mundo.add_child(mi)
	else: _panos.erase(mi)
	_panos.append(mi)
	mi.mesh = pano(onde, r)
	mi.global_position = onde
	mi.visible = true
	var mt: ShaderMaterial = mi.material_override
	mt.set_shader_parameter("sorte", randf() * 9.0)
	mt.set_shader_parameter("forca", 1.0 if forte else 0.35)
	mt.set_shader_parameter("luz", c[0]); mt.set_shader_parameter("luz2", c[1])
	mt.set_shader_parameter("terra", Color(Jogo.mundo.def.pintura.terra).darkened(0.22))
	if mi.has_meta("tw") and (mi.get_meta("tw") as Tween).is_valid(): (mi.get_meta("tw") as Tween).kill()
	var tw := mi.create_tween()
	mi.set_meta("tw", tw)
	tw.tween_method(func(x: float) -> void: mt.set_shader_parameter("t", x), 0.0, 1.0, RACHA * (1.0 if forte else 0.75))
	tw.tween_callback(func() -> void: mi.visible = false)

static func _pilar(onde: Vector3, r: float, alto: float, cor: Color, tempo: float, chama: float) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = Malha.guardada("pilar", func() -> Mesh:
		var cil := CylinderMesh.new()
		cil.top_radius = 1.0; cil.bottom_radius = 1.0; cil.height = 1.0; cil.radial_segments = 16; cil.rings = 3
		cil.cap_top = false; cil.cap_bottom = false
		return cil)
	var mt := Ambiente._mat("pilar")
	mt.set_shader_parameter("cor", cor); mt.set_shader_parameter("chama", chama)
	mi.material_override = mt
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Jogo.mundo.add_child(mi)
	mi.global_position = onde + Vector3.UP * alto * 0.5
	var tw := mi.create_tween()
	tw.tween_method(func(x: float) -> void:
		mt.set_shader_parameter("t", x)
		var q := 1.0 - pow(1.0 - minf(x * 3.0, 1.0), 2.0)
		mi.scale = Vector3(r * (0.6 + 0.6 * x), alto * q, r * (0.6 + 0.6 * x))
		mi.global_position = onde + Vector3.UP * alto * q * 0.5, 0.0, 1.0, tempo)
	tw.tween_callback(mi.queue_free)

## Lanças de gelo ou de sombra que furam o chão numa coroa, seguram e afundam. Uma malha só.
static func _espinhos(onde: Vector3, r: float, forte: bool, claro: Color, fundo: Color, segura: float) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = Malha.guardada("espinhos%s%s" % [claro.to_html(), forte], func() -> Mesh:
		var m := Malha.new()
		var g := RandomNumberGenerator.new(); g.seed = 4
		# Coroa inclinada para fora, alta no meio: cada lança em dois tons, base escura e ponta clara.
		for i in (17 if forte else 9):
			var a: float = i * 2.399 + g.randf_range(-0.2, 0.2)
			var d := 0.16 + 0.74 * sqrt(float(i) / (17.0 if forte else 9.0))
			var h := g.randf_range(0.7, 1.1) * (0.95 - d * 0.62)
			var gira := Vector3(8.0 + 24.0 * d, 90.0 - rad_to_deg(a), 0)
			var base := Vector3(cos(a) * d, -0.06, sin(a) * d)
			var sobe: Vector3 = Basis.from_euler(gira * PI / 180.0) * Vector3.UP
			var tom := claro.lerp(fundo, 0.25 + g.randf() * 0.45)
			m.em(base, gira).cilindro(0.055 + 0.05 * h, 0.075 + 0.05 * h, h * 0.5, 5, fundo, tom)
			m.em(base + sobe * h * 0.5, gira).cilindro(0.075 + 0.05 * h, 0.0, h * 0.5, 5, tom, claro)
		return m.pronta())
	mi.material_override = Malha.guardado("esp" + claro.to_html(), func() -> Material: return Malha.material_novo(0.0, {"brilho": 0.10, "cor_brilho": claro}))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Jogo.mundo.add_child(mi)
	var tam := r * 0.72
	mi.global_position = onde
	mi.rotation.y = randf() * TAU
	mi.scale = Vector3(tam, 0.05, tam)
	var tw := mi.create_tween()
	tw.tween_property(mi, "scale", Vector3(tam, tam * 0.85, tam), 0.13).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(segura)
	tw.tween_property(mi, "scale", Vector3(tam * 0.9, 0.02, tam * 0.9), 0.35).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(mi.queue_free)
