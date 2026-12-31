class_name Enfeites
extends RefCounted
## O que dá idade ao bioma: pedra torta, raiz, ruína caída, árvore morta e flor estranha.
## Cada tipo é um MultiMesh: o mapa inteiro custa uma chamada por tipo.

var campos: Array = []         ## [MultiMeshInstance3D, transformações, alcance]: o Canteiro escolhe o que está perto e na frente
var _nos := {}                 ## tipo -> MultiMeshInstance3D
const ALCANCE := {"flor": 26.0, "raiz": 24.0, "pedra": 58.0, "ruina": 58.0, "seca": 64.0, "fungo": 60.0, "cristal": 60.0}
const SOLIDOS := ["pedra", "seca", "ruina", "fungo", "cristal"]      ## têm colisão: não somem com a qualidade

## Devolve as etapas, na ordem: o sorteio é um só, então a ordem não pode mudar.
func semear(m: Mundo) -> Array[Callable]:
	var etapas: Array[Callable] = []
	var prata: bool = m.id == "mercurio"
	var r := RandomNumberGenerator.new()
	r.seed = hash(m.id) + 77
	var fadas := []
	var lugares := {"pedra": [], "ruina": [], "seca": [], "flor": [], "raiz": [], "fungo": [], "cristal": []}
	var por := func(tipo: String, p: Vector2, folga: float, esc: float) -> void:
		var up := _normal(m, p).lerp(Vector3.UP, 0.4 if tipo in ["seca", "ruina"] else 0.0).normalized()
		var b := Basis(Quaternion(Vector3.UP, up)) * Basis(Vector3.UP, r.randf() * TAU)
		lugares[tipo].append(Transform3D(b.scaled_local(Vector3.ONE * esc), m.no_chao(p)))
		if folga > 0.0: m._ocupado.append([p, folga])
	var pousar := func(tipo: String, p: Vector2, e: float, folga: float, i: int) -> void:
		por.call(tipo, p, folga * e * 0.7, e)
		m.chao.sombra(p, 1.9 * e, 0.8)
		if tipo in SOLIDOS:
			var no := Node3D.new()
			m.add_child(no)
			no.position = m.no_chao(p)
			no.rotation.y = lugares[tipo][-1].basis.get_euler().y
			for cx: Array in {"pedra": [[Vector3(0, 0.55, 0), Vector3(1.25, 1.5, 1.0), 0]], "seca": [[Vector3(0, 0.8, 0), Vector3(0.6, 1.8, 0.6), 0]],
				"fungo": [[Vector3(0, 0.8, 0), Vector3(0.5, 1.7, 0.5), 0], [Vector3(0.75, 0.5, 0.35), Vector3(0.36, 1.1, 0.36), 0]], "cristal": [[Vector3(0, 0.6, 0), Vector3(0.95, 1.5, 0.95), 0]],
				"ruina": [[Vector3(0, 0.6, 0), Vector3(0.85, 1.3, 0.85), 0], [Vector3(1.05, 0.35, 0.85) + Basis(Vector3.UP, deg_to_rad(35)) * Vector3(0, 0, 0.5), Vector3(0.74, 0.8, 1.05), 35], [Vector3(-0.95, 0.25, 0.7), Vector3(0.95, 0.7, 0.5), -30]]}[tipo]:
				Estruturas.parede(no, cx[0] * e, cx[1] * e, cx[2])
			m.solidos.append([p, 0.8 * e, no])
			if tipo in ["fungo", "cristal"]:      # é ele que acende a noite
				no.set_meta("luz_fria", true)
				var luz: Color = luzes(m.id)[i % 2 if tipo == "cristal" else 0]
				m.ambiente.acender(no, Vector3(0, 1.3 * e, 0), luz, 0.05, 1.35, 7.5, 0.0, 3.8)
				fadas.append([no.position, luzes(m.id)[(i + 1) % 3]])
	for q: Array in [["pedra", 16, 15.0, 1.5], ["ruina", 9, 20.0, 2.2], ["seca", 8, 24.0, 1.3], ["fungo", 11, 17.0, 1.7], ["cristal", 11, 19.0, 1.4]]:
		if q[0] == "seca" and m.id == "venus": continue
		etapas.append(func() -> void:
			for i in q[1]:
				for tenta in 12:
					var p := Vector2.from_angle(r.randf() * TAU) * sqrt(r.randf_range(0.05, 1.0)) * float(m.def.get("antes", m.tam)) * 0.44
					if p.length() < q[2] or not m.livre(p, q[3]): continue
					pousar.call(q[0], p, r.randf_range(0.75, 1.3), q[3], i)
					break)
	# As quadras em volta, cada enfeite no lugar que a semente deu; pedra grande marca a beira do vale.
	var quantos: int = m.def.get("enfeitar", []).size()
	for de in range(0, quantos, 14): etapas.append(func() -> void:
		for i in range(de, mini(de + 14, quantos)):
			var q: Array = m.def.enfeitar[i]
			if (q[0] != "seca" or m.id != "venus") and m.livre(q[1], 0.6): pousar.call(q[0], q[1], q[2], 1.2, i))
	for i in 46 if m.def.has("antes") else 0: etapas.append(func() -> void:
		var p := Vector2.from_angle(TAU * (i + r.randf() * 0.7) / 46.0) * m.tam * r.randf_range(0.466, 0.492)
		if m._na_estrada(p) or (Jogo.terra and Jogo.terra.bocas(m.id).any(func(b: Vector2) -> bool: return b.distance_to(p) < 26.0)): return
		pousar.call("pedra" if i % 3 else "seca" if m.id != "venus" else "ruina", p, r.randf_range(1.5, 2.6), 1.0, i))
	etapas.append(func() -> void:
		# Flor estranha gosta de água, ruína e pé de pedra.
		var ninhos: Array = m.def.pocas.map(func(c: Array) -> Array: return [Vector2(c[0], c[1]), float(c[2]) + 1.4])
		for k: String in ["pedra", "ruina", "seca"]:
			for t: Transform3D in lugares[k]: ninhos.append([Vector2(t.origin.x, t.origin.z), 1.7])
		for i in 54 + 2 * m.def.get("enfeitar", []).size():
			var n: Array = ninhos[i % ninhos.size()]
			var p: Vector2 = n[0] + Vector2.from_angle(r.randf() * TAU) * (float(n[1]) + r.randf() * 1.6)
			if m._na_estrada(p) or p.length() > m.tam * 0.46: continue
			por.call("flor", p, 0.0, r.randf_range(0.7, 1.25))
		for n in m.find_children("*", "NoColeta", false, false):
			if n.def.forma == "arvore": por.call("raiz", Vector2(n.position.x, n.position.z), 0.0, n.tamanho))
	for tipo: String in lugares: etapas.append(func() -> void:
		var ts: Array = lugares[tipo]
		if ts.is_empty(): return
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = peca(tipo, prata)
		mm.instance_count = ts.size()
		for i in ts.size(): mm.set_instance_transform(i, ts[i])
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = tinta(tipo)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.add_child(mi)
		_nos[tipo] = mi
		mi.custom_aabb = AABB(Vector3.ONE * -400, Vector3.ONE * 800)
		campos.append([mi, ts, ALCANCE.get(tipo, 40.0), tipo in SOLIDOS]))
	etapas.append(_voar.bind(m, fadas))
	return etapas

## Luz de noite de cada mundo: a do cogumelo, a do cristal e a da fada.
static func luzes(id: String) -> Array:
	return {"mercurio": [Color("#ff9a3a"), Color("#b070ff"), Color("#ffd45a")], "venus": [Color("#ff6ab8"), Color("#8f8bff"), Color("#ffd0f0")]}.get(id, [Color("#38c8ff"), Color("#a45cff"), Color("#5affd8")])

## Enxame de fadinhas rodando cada cogumelo e cristal: só à noite, uma chamada para o mapa todo.
func _voar(m: Mundo, onde: Array) -> void:
	if onde.is_empty(): return
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true
	mm.mesh = QuadMesh.new(); mm.instance_count = onde.size() * 9
	for i in mm.instance_count:
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, onde[i / 9][0])); mm.set_instance_color(i, onde[i / 9][1])
		mm.set_instance_custom_data(i, Color(fposmod(i * 0.377, 1.0), fposmod(i * 0.618, 1.0), fposmod(i * 0.271, 1.0), 0))
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = Ambiente._mat("fada")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.extra_cull_margin = 4.0
	m.add_child(mi)

var corte := 1.0               ## parte da miudeza que a qualidade deixa
func detalhe(q: int) -> void:
	for tipo: String in _nos:
		if not tipo in SOLIDOS: corte = [0.35, 0.7, 1.0][q]

static func peca(tipo: String, prata: bool) -> Mesh:
	return Malha.guardada("enfeite_%s_%s" % [tipo, prata], func() -> Mesh: return {"pedra": _pedra, "ruina": _ruina, "seca": _seca, "raiz": _raiz, "fungo": _fungo, "cristal": _cristal, "flor": _flor}[tipo].call(prata))
static func tinta(tipo: String) -> Material:
	return Malha.guardado("vento_enfeite", func() -> Material: return Malha.material_novo(0.0, {"vento": 0.10})) if tipo == "flor" else Malha.material()

static func _normal(m: Mundo, p: Vector2) -> Vector3:
	return Vector3(m.altura(p.x - 0.8, p.y) - m.altura(p.x + 0.8, p.y), 1.6, m.altura(p.x, p.y - 0.8) - m.altura(p.x, p.y + 0.8)).normalized()

# ---------------------------------------------------------------- peças
static func _pintura(prata: bool) -> String: return "mercurio_pedra_marco-gravado" if prata else "gaia_pedra_cinza-quente"

## Três lajes fincadas, cada uma caindo para um lado, com musgo no topo.
static func _pedra(prata: bool) -> Mesh:
	var m := Malha.new()
	var cor := Color("#8d8498") if prata else Color("#8b8c86")
	var musgo := Color("#c98a3a", 0.35) if prata else Color("#5d7d3e", 0.75)
	m.sombras = [[-0.1, 0.75, 0.5]]
	for q: Array in [[Vector3(0, 0.55, 0), Vector3(0.34, 1.0, 0.20), Vector3(7, 10, -13)], [Vector3(0.55, 0.28, 0.22), Vector3(0.26, 0.62, 0.17), Vector3(-9, 50, 24)], [Vector3(-0.52, 0.12, 0.25), Vector3(0.42, 0.20, 0.27), Vector3(4, -25, 6)]]:
		m.base = Transform3D(Basis.from_euler(q[2] * PI / 180.0), q[0])
		m.tex(_pintura(prata), 0.6)
		Natureza.pedra(m, Vector3.ZERO, q[1], cor, 5 + int(q[1].x * 90), 11, musgo, 0.10)
	return m.pronta()

## Tambor de coluna tombado, toco em pé e bloco de cornija.
static func _ruina(prata: bool) -> Mesh:
	var m := Malha.new()
	var cor := Color("#d8d2cc") if prata else Color("#b9b2a2")
	var limo := Color("#7a6aa0") if prata else Color("#6f8650")
	m.tex(_pintura(prata), 0.6)
	m.sombras = [[-0.1, 0.7, 0.5]]
	m.em(Vector3(0, 0.05, 0), Vector3(3, 20, -5)).caixa(Vector3(1.15, 0.32, 1.15), cor.darkened(0.12), 0.94)
	m.em(Vector3(0, 0.18, 0), Vector3(3, 0, -5)).cilindro(0.42, 0.40, 0.75, 9, cor)
	m.em(Vector3(0.05, 0.90, 0.02), Vector3(14, 30, -16)).cilindro(0.39, 0.30, 0.20, 7, cor.lightened(0.06))
	m.em(Vector3(1.05, 0.30, 0.85), Vector3(90, 35, 4)).cilindro(0.38, 0.38, 1.0, 9, cor.darkened(0.05))
	m.em(Vector3(-0.95, 0.16, 0.7), Vector3(8, -30, 12)).caixa(Vector3(0.95, 0.36, 0.42), cor.lightened(0.04), 0.92)
	m.tex()
	for i in 5: m.em(Vector3([0.1, 1.2, -0.9, 0.95, -0.2][i], [0.92, 0.66, 0.34, 0.64, 0.24][i], [0.05, 1.15, 0.7, 1.35, 0.55][i]), Vector3(0, i * 50, 0), Vector3(1.2, 0.28, 1.0)).bola(0.20, 6, 3, limo.darkened(0.05 * (i % 3)), 0.2, i)
	return m.pronta()

## Tronco morto e torcido: silhueta escura contra o céu, sem folha.
static func _seca(prata: bool) -> Mesh:
	var m := Malha.new()
	var cor := Color("#8f8f9c") if prata else Color("#5b4a4c")
	m.sombras = [[-0.1, 1.1, 0.45]]
	var ramo := func(pts: Array, r0: float, r1: float, lados: int) -> void:
		var antes: Array = []
		for i in pts.size():
			var d: Vector3 = (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
			var u := d.cross(Vector3(0.3, 0.1, 1)).normalized(); var w := d.cross(u)
			var r := lerpf(r0, r1, float(i) / (pts.size() - 1))
			var an: Array = []
			for k in lados: an.append(pts[i] + (u * cos(TAU * k / lados + i * 0.35) + w * sin(TAU * k / lados + i * 0.35)) * r * (1.0 if k % 2 else 0.78))
			if i > 0: for k in lados: m.quad(antes[k], antes[(k + 1) % lados], an[(k + 1) % lados], an[k], cor.lightened(0.07 * (k % 2)), (pts[i - 1] + pts[i]) * 0.5)
			antes = an
	m.em(Vector3.ZERO)
	m.tex("mercurio_arvore_tronco-prateado" if prata else "gaia_arvore_tronco", 0.75)
	ramo.call([Vector3(0, -0.2, 0), Vector3(0.10, 0.6, 0.05), Vector3(-0.12, 1.3, 0.12), Vector3(0.14, 2.0, -0.04), Vector3(0.52, 2.65, 0.10), Vector3(0.46, 3.3, 0.22)], 0.30, 0.03, 6)
	ramo.call([Vector3(-0.08, 1.25, 0.1), Vector3(-0.62, 1.75, 0.2), Vector3(-0.80, 2.35, 0.02), Vector3(-1.28, 2.75, 0.16)], 0.13, 0.02, 4)
	ramo.call([Vector3(-0.76, 2.2, 0.05), Vector3(-0.62, 2.75, -0.25), Vector3(-0.80, 3.15, -0.42)], 0.06, 0.012, 4)
	ramo.call([Vector3(0.13, 1.95, 0), Vector3(0.42, 2.15, -0.52), Vector3(0.98, 2.45, -0.70), Vector3(1.12, 2.95, -0.98)], 0.11, 0.015, 4)
	ramo.call([Vector3(0.48, 2.55, 0.1), Vector3(0.98, 2.95, 0.34), Vector3(1.38, 2.98, 0.42)], 0.06, 0.012, 4)
	for i in 4:
		var d := Vector3(cos(i * 1.7 + 0.4), 0, sin(i * 1.7 + 0.4))
		ramo.call([d * 0.12 + Vector3.UP * 0.32, d * 0.48 + Vector3.UP * 0.12, d * 0.98 - Vector3.UP * 0.10], 0.13, 0.03, 4)
	return m.pronta()

## Raízes que saem do pé da árvore, sobem um pouco e mergulham.
static func _raiz(prata: bool) -> Mesh:
	var m := Malha.new()
	var cor := Color("#8e8f98") if prata else Color("#4f3524")
	m.varia = 0.03
	m.em(Vector3.ZERO)
	for i in 5:
		var a := i * TAU / 5.0 + sin(i * 4.0) * 0.3
		var comp := 1.25 + 0.75 * absf(sin(i * 2.7))
		var antes: Array = []
		for s in 5:
			var k := s / 4.0
			var ang := a + sin(k * 4.0 + i) * 0.30
			var c := Vector3(cos(ang), 0, sin(ang)) * (0.26 + comp * k) + Vector3.UP * (0.13 * (1.0 - k) + 0.07 * sin(k * PI * 1.5) - 0.10 * k)
			var l := Vector3(-sin(ang), 0, cos(ang)); var r := lerpf(0.10, 0.02, k)
			var an: Array = [c - l * r - Vector3.UP * 0.10, c - l * r * 0.45 + Vector3.UP * r, c + l * r * 0.45 + Vector3.UP * r, c + l * r - Vector3.UP * 0.10]
			if s > 0: for q in 3: m.quad(antes[q], antes[q + 1], an[q + 1], an[q], cor.lightened(0.12 if q == 1 else 0.0), c - Vector3.UP * 0.15)
			antes = an
	return m.pronta()

## Família de cogumelos altos: chapéu escuro pintado, saia e lamelas acesas por baixo.
static func _fungo(prata: bool) -> Mesh:
	var m := Malha.new()
	var casca := Color("#6a3426") if prata else Color("#3b2f78")
	var pe := Color("#c8b8a4") if prata else Color("#a9a6c8")
	var luz := Color("#ffa040") if prata else Color("#46d2ff")
	m.sombras = [[-0.1, 1.0, 0.5]]
	for q: Array in [[Vector3.ZERO, 1.75, 0.78, 0.20], [Vector3(0.75, 0, 0.35), 1.12, 0.50, -0.26], [Vector3(-0.62, 0, 0.42), 0.72, 0.36, 0.30], [Vector3(0.15, 0, 0.82), 0.42, 0.22, -0.15]]:
		var h: float = q[1]; var r: float = q[2]; var t: float = q[3]
		m.em(q[0] + Vector3(0, -h * 0.03, 0), Vector3(0, 0, -t * 40)).cilindro(r * 0.27, r * 0.17, h * 0.50, 7, pe.darkened(0.25), pe)
		m.em(q[0] + Vector3(t * h * 0.30, h * 0.42, 0), Vector3(0, 0, -t * 25)).cilindro(r * 0.17, r * 0.15, h * 0.48, 7, pe, pe.lightened(0.15))
		var c: Vector3 = q[0] + Vector3(t * h * 0.50, h * 0.86, 0); var g := Vector3(0, 0, -t * 55)
		m.brasa().em(c - Basis.from_euler(g * PI / 180.0) * Vector3(0, r * 0.13, 0), g).tubo(r * 0.16, r * 0.86, r * 0.16, 10, luz * 0.55, luz)
		m.tex()
		m.em(c, g).tubo(r * 0.90, r * 1.0, r * 0.12, 10, casca.darkened(0.3), casca)
		m.em(c + Basis.from_euler(g * PI / 180.0) * Vector3(0, r * 0.12, 0), g).tubo(r * 1.0, r * 0.62, r * 0.34, 10, casca, casca.lightened(0.10))
		m.em(c + Basis.from_euler(g * PI / 180.0) * Vector3(0, r * 0.46, 0), g).tubo(r * 0.62, 0.0, r * 0.24, 10, casca.lightened(0.10), casca.lightened(0.22))
		var bz := Basis.from_euler(g * PI / 180.0)
		for i in 7:      # pinta acesa
			var a := i * 2.4; var k: float = [0.90, 0.55, 0.88, 0.40, 0.86, 0.62, 0.84][i]
			m.brasa().em(c + bz * Vector3(cos(a) * r * k, r * (0.70 - 0.62 * k), sin(a) * r * k), g, Vector3(1, 0.7, 1)).bola(r * (0.12 if i % 2 else 0.085), 5, 3, luz)
			m.tex()
	return m.pronta()

## Druza de cristal: lascas tortas, facetadas, com o miolo aceso na ponta.
static func _cristal(prata: bool) -> Mesh:
	var m := Malha.new()
	var fundo := Color("#5a2c78") if prata else Color("#3a2a86")
	var claro := Color("#d89aff") if prata else Color("#b48cff")
	m.sombras = [[-0.1, 0.9, 0.5]]
	for q: Array in [[Vector3(0, 0, 0), 1.7, 0.27, Vector3(4, 10, -7)], [Vector3(0.34, 0, 0.16), 1.15, 0.20, Vector3(10, 50, -30)], [Vector3(-0.32, 0, 0.12), 1.0, 0.19, Vector3(6, 20, 32)], [Vector3(0.05, 0, -0.34), 0.85, 0.17, Vector3(-32, 0, 5)], [Vector3(0.08, 0, 0.36), 0.62, 0.14, Vector3(36, 30, 0)], [Vector3(-0.40, 0, -0.22), 0.5, 0.12, Vector3(-20, 0, 38)]]:
		var b := Basis.from_euler(q[3] * PI / 180.0); var h: float = q[1]; var r: float = q[2]
		m.em(q[0] + b * Vector3(0, h * -0.02, 0), q[3]).tubo(r * 0.72, r, h * 0.76, 6, fundo.darkened(0.35), fundo.lightened(0.18))
		m.brasa().em(q[0] + b * Vector3(0, h * 0.74, 0), q[3]).tubo(r, 0.0, h * 0.26, 6, claro * 0.42, claro)
		m.em(q[0] + b * Vector3(0, h * 0.10, 0), q[3]).tubo(r * 0.30, r * 1.03, h * 0.62, 3, fundo * 0.7, claro * 0.55)
		m.tex()
	return m.pronta()

## Flor de caule curvo, sino caído e miolo que acende: nada na vila dá igual.
static func _flor(prata: bool) -> Mesh:
	var m := Malha.new()
	var sino := Color("#8a3fae") if prata else Color("#4a5cc0")
	var luz := Color("#ffc24a") if prata else Color("#7fe8e0")
	for i in 3:
		var a := i * 2.2 + 0.4
		var h: float = [0.92, 0.66, 0.48][i]
		var d := Vector3(cos(a), 0, sin(a))
		var pts: Array = [d * 0.05, d * 0.14 + Vector3.UP * h * 0.72, d * 0.42 + Vector3.UP * h * 0.94]
		var ta := d.cross(Vector3.UP) * 0.016
		var haste := Color("#5a4a58") if prata else Color("#3f5a44")
		m.em(Vector3.ZERO)
		for k in 2: m.pano2(pts[k] - ta, pts[k] + ta, pts[k + 1] + ta, pts[k + 1] - ta, haste)
		var t: Vector3 = pts[2]
		var c := sino.lightened(0.1 * i)
		m.em(t + Vector3.DOWN * 0.13, Vector3(0, i * 40, 0)).tubo(0.105, 0.035, 0.14, 5, c, sino)
		m.em(t + Vector3.DOWN * 0.21, Vector3(0, i * 40, 0)).tubo(0.175, 0.105, 0.08, 5, c.lightened(0.22))
		m.brasa().em(t + Vector3.DOWN * 0.27).tubo(0.0, 0.055, 0.06, 5, luz)
		m.em(t + Vector3.DOWN * 0.21).tubo(0.055, 0.0, 0.08, 5, luz)
		m.tex()
		for s: float in [-1.0, 1.0]:      # folha em lâmina no pé
			var l := d.rotated(Vector3.UP, s * 1.1)
			m.em(Vector3.ZERO)
			m.pano2(l * 0.02, l * 0.16 + Vector3(0, 0.15, 0) + l.cross(Vector3.UP) * 0.05, l * 0.36 + Vector3(0, 0.12, 0), l * 0.16 + Vector3(0, 0.13, 0) - l.cross(Vector3.UP) * 0.05, Color("#35584a") if not prata else Color("#6a4a5a"))
	return m.pronta()
