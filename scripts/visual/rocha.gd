class_name Rocha
## Pedra e minério quebrado de verdade: massa irregular, pedras menores encostadas, veio que segue a casca e
## lascas do material saindo da fenda. Dois nacos se soltam durante a mineração e deixam o miolo à vista.

static var _leve := false     ## pedra de longe: mesma silhueta, um quarto dos triângulos
const TEX := "comum_pedra_molhada"

static var _ico := {}

## Esfera de triângulos [direções, faces].
static func ico(nivel: int) -> Array:
	if _ico.has(nivel): return _ico[nivel]
	var v: Array[Vector3] = []; var f: Array = []
	if nivel == 0:
		var g := 1.618034
		for q: Array in [[-1, g, 0], [1, g, 0], [-1, -g, 0], [1, -g, 0], [0, -1, g], [0, 1, g], [0, -1, -g], [0, 1, -g], [g, 0, -1], [g, 0, 1], [-g, 0, -1], [-g, 0, 1]]: v.append(Vector3(q[0], q[1], q[2]).normalized())
		f = [[0, 11, 5], [0, 5, 1], [0, 1, 7], [0, 7, 10], [0, 10, 11], [1, 5, 9], [5, 11, 4], [11, 10, 2], [10, 7, 6], [7, 1, 8], [3, 9, 4], [3, 4, 2], [3, 2, 6], [3, 6, 8], [3, 8, 9], [4, 9, 5], [2, 4, 11], [6, 2, 10], [8, 6, 7], [9, 8, 1]]
	else:
		var a := ico(nivel - 1); v.assign(a[0]); var meio := {}
		var m := func(i: int, k: int) -> int:
			var c := Vector2i(mini(i, k), maxi(i, k))
			if not meio.has(c): meio[c] = v.size(); v.append((v[i] + v[k]).normalized())
			return meio[c]
		for t: Array in a[1]:
			var x: int = m.call(t[0], t[1]); var y: int = m.call(t[1], t[2]); var z: int = m.call(t[2], t[0])
			f.append_array([[t[0], x, z], [t[1], y, x], [t[2], z, y], [x, y, z]])
	_ico[nivel] = [v, f]
	return _ico[nivel]

## Massa de pedra. Planos cortam a bola em faces grandes; ruído, degraus e tranco tiram o ar de cubo.
## Devolve os cantos no lugar, para a colisão.
static func massa(m: Malha, pos: Vector3, tam: Vector3, cor: Color, s: int, nivel := 2, musgo := Color(0, 0, 0, 0), giro := Vector3.ZERO, fundo := -0.42) -> PackedVector3Array:
	var r := RandomNumberGenerator.new(); r.seed = s * 7919 + 31
	var pl: Array[Plane] = []
	for i in 15:
		var y := 1.0 - (i + 0.5) / 15.0 * 1.7; var a := i * 2.399 + r.randf_range(-0.5, 0.5)
		pl.append(Plane(Vector3(cos(a) * sqrt(maxf(1.0 - y * y, 0.0)), y, sin(a) * sqrt(maxf(1.0 - y * y, 0.0))).normalized(), r.randf_range(0.66, 1.0)))
	var g := ico(nivel); var p: Array[Vector3] = []; var fase := r.randf() * 20.0
	for d0: Vector3 in g[0]:
		var d := (d0 + Vector3(r.randf_range(-1, 1), r.randf_range(-1, 1), r.randf_range(-1, 1)) * (0.13 if nivel > 1 else 0.2)).normalized()
		var k := Natureza.casca(pl, d) * (1.0 + 0.07 * sin(d.x * 5.1 + fase) * cos(d.z * 4.3 - fase) + r.randf_range(-0.035, 0.035))
		var q := d * minf(k, 1.12)
		# Camadas da rocha: a altura prende em degraus, como laje sobre laje.
		if q.y > -0.1: q.y = lerpf(q.y, snappedf(q.y + 0.08 * q.x, 0.24), 0.45)
		q.y = maxf(q.y, fundo)
		p.append(q)
	var guarda := m.t
	m.em(pos, giro + Vector3(0, s * 57 % 360, 0), tam)
	for f: Array in (ico(nivel - 1)[1] if _leve else g[1]):
		var a: Vector3 = p[f[0]]; var b: Vector3 = p[f[1]]; var c: Vector3 = p[f[2]]
		if maxf(a.y, maxf(b.y, c.y)) < fundo + 0.02: continue
		var n := (b - a).cross(c - a).normalized()
		if n.dot(a + b + c) < 0.0: n = -n
		var y := (a.y + b.y + c.y) / 3.0
		var k := cor.darkened(0.34 * clampf(0.35 - n.y * 0.6 - y * 0.25, 0.0, 1.0)).lightened(0.16 * maxf(n.y, 0.0)).lightened(r.randf() * 0.07)
		if musgo.a > 0.0 and n.y > 0.62 and sin(a.x * 4.0 + fase) + r.randf_range(-0.3, 0.5) > -0.2: k = cor.lerp(Color(musgo, 1.0), musgo.a)
		m.tri(a, b, c, k, Vector3.ZERO)
	var cantos := PackedVector3Array()
	for i in (ico(1)[0] as Array).size(): cantos.append(m.t * p[i])
	m.t = guarda
	return cantos

## Raio de fora para dentro até a casca. Vazio se passar direto.
static func bate(tm: TriangleMesh, de: Vector3, para: Vector3) -> Dictionary: return tm.intersect_ray(de, (para - de).normalized())

## Caminho torto pela casca, de onde nasce veio e rachadura: lista de [ponto, normal].
static func caminho(tm: TriangleMesh, centro: Vector3, d: Vector3, rumo: Vector3, passos: int, passo: float, torto: float, r: RandomNumberGenerator) -> Array:
	var l: Array = []; d = d.normalized()
	for i in passos + 1:
		var h := bate(tm, centro + d * 4.0, centro)
		if not h.is_empty() and h.position.y > -0.05:
			var n: Vector3 = h.normal
			l.append([h.position, n if n.dot(d) > 0.0 else -n])
		var t := (rumo - d * rumo.dot(d)).normalized()
		var lado := d.cross(t)
		t = (t + lado * r.randf_range(-torto, torto)).normalized()
		d = (d + t * passo * r.randf_range(0.7, 1.3)).normalized()
	return l

## Fita sobre a casca com a largura afinando nas pontas; `alto` faz a crista saltar.
static func fita(m: Malha, l: Array, centro: Vector3, larg: float, alto: float, cor: Color, claro: Color, r: RandomNumberGenerator, ponta := 0.0) -> void:
	m.em(Vector3.ZERO)
	var antes: Array = []
	for i in l.size():
		var p: Vector3 = l[i][0]; var n: Vector3 = l[i][1]
		var t: Vector3 = (l[mini(i + 1, l.size() - 1)][0] - l[maxi(i - 1, 0)][0]).normalized()
		var k := i / maxf(l.size() - 1.0, 1.0)
		var w := larg * lerpf(minf(k * 5.0 + ponta, 1.0) * minf((1.0 - k) * 4.0, 1.0), 1.0, 0.06) * r.randf_range(0.6, 1.25)
		var lado := n.cross(t).normalized()
		var a := [p + lado * w + n * 0.012, p + n * alto, p - lado * w + n * 0.012]
		if not antes.is_empty():
			m.quad(antes[0], a[0], a[1], antes[1], cor, centro)
			m.quad(antes[1], a[1], a[2], antes[2], claro, centro)
		antes = a

## Lasca de cristal: seis lados, corpo torto, ponta fora do meio e miolo aceso na base.
static func lasca(m: Malha, p: Vector3, eixo: Vector3, alt: float, l: float, cor: Color, giro: float) -> void:
	var y := eixo.normalized(); var x := y.cross(Vector3(0.3, 0.2, 1).normalized()).normalized()
	var b := Basis(x, y, x.cross(y)) * Basis(Vector3.UP, giro)
	m.em(Vector3.ZERO); m.t = m.base * Transform3D(b, p)
	var an: Array = []
	for q: Array in [[-0.10, 0.72, 0.0], [0.62, 1.0, 0.05]]:
		var li: Array[Vector3] = []
		for k in 6: li.append(Vector3(cos(k * TAU / 6.0) * l * q[1] * (1.0 if k % 2 else 0.8) + q[2] * l, q[0] * alt, sin(k * TAU / 6.0) * l * q[1]))
		an.append(li)
	var topo := Vector3(l * 0.45, alt, l * 0.1)
	for k in 6:
		var w := (k + 1) % 6; var c := cor.darkened(0.20) if k % 3 == 0 else cor if k % 3 == 1 else cor.lightened(0.16)
		m.quad(an[0][k], an[0][w], an[1][w], an[1][k], c, Vector3(0, alt * 0.3, 0))
		m.tri(an[1][k], an[1][w], topo, c.lightened(0.18), Vector3(0, alt * 0.4, 0))
	m.em(Vector3.ZERO)

## Gota de metal líquido, chata onde encosta.
static func gota(m: Malha, p: Vector3, n: Vector3, l: float, cor: Color) -> void:
	m.em(p + n * l * 0.25, Vector3.ZERO, Vector3(1.0, 0.85, 1.0)).bola(l, 6, 4, cor)

## Rocha inteira. {malhas: [inteira, sem um naco, sem dois], nacos: [[malha, lugar]], cantos}
static func erguer(v: int, forma: String, c: Array, prata: bool) -> Dictionary:
	var s := v * 5 + forma.length() * 3 + (3 if prata else 0)
	var r := RandomNumberGenerator.new(); r.seed = s * 131 + 7
	var musgo := Color("#d08a3c", 0.40) if prata else Color("#64883a", 0.62)
	var cor: Color = c[0]; var min_: Color = c[1]
	var tam: Vector3 = [Vector3(0.98, 1.0, 0.86), Vector3(1.22, 0.78, 0.98)][v % 2]
	if forma == "cristal": tam = Vector3(1.0, 0.62, 0.9)
	var pos := Vector3(0, tam.y * 0.36, 0)
	if forma != "rocha": musgo = Color(0, 0, 0, 0)
	# Dois nacos encostados na massa, em lados opostos: são os que caem.
	var lugares: Array[Vector3] = []; var nacos: Array = []; var tn := Vector3(0.46, 0.44, 0.42)
	for i in 2:
		var a := 0.9 + i * 2.7 + v
		lugares.append(Vector3(cos(a) * tam.x * 0.66, pos.y + tam.y * [0.42, 0.28][i], sin(a) * tam.z * 0.66))
	var montar := func(sem: int, leve := false) -> Array:
		_leve = leve
		var m := Malha.new(); m.varia = 0.03; m.sombras = [[-0.1, 0.5, 0.45]]
		m.tex(TEX, 0.88)
		var cantos := massa(m, pos, tam, cor, s, 2, musgo)
		for i in 3:      # pedras menores encostadas, uma em pé
			var a := i * 2.2 + v * 1.4 + 0.3; var l: float = [0.52, 0.40, 0.30][i]
			massa(m, Vector3(cos(a) * tam.x * 0.92, l * 0.32, sin(a) * tam.z * 0.95), Vector3(l, l * [1.25, 0.8, 0.9][i], l * 0.85), cor.lightened(0.03 * i), s + 11 + i, 1, musgo, Vector3(8 * i - 8, 0, 14 - 12 * i))
		for i in range(sem, 2): massa(m, lugares[i], tn, cor.lightened(0.05), s + 40 + i, 1, musgo, Vector3(20 * i, 0, 15))
		var tm := TriangleMesh.new(); tm.create_from_faces(m._v)
		r.seed = s * 77 + 5
		var so_pedra := m.pronta()
		var lisa := cor.lerp(Color("#efe6d6"), 0.35)
		# Onde o naco estava: casca aberta, pedra clara e fresca, com o material dentro.
		for i in sem:
			var eixo := (lugares[i] - pos).normalized()
			var h := bate(tm, pos + eixo * 4.0, pos)
			if h.is_empty(): continue
			var o: Vector3 = h.position; var u := eixo.cross(Vector3.UP).normalized(); var w := u.cross(eixo)
			var aro: Array[Vector3] = []
			for k in 9:
				var q := pos + (o + (u * cos(k * TAU / 9.0) + w * sin(k * TAU / 9.0)) * 0.34 * r.randf_range(0.7, 1.15) - pos).normalized() * 4.0
				var hh := bate(tm, q, pos)
				aro.append((hh.position if not hh.is_empty() else o) + eixo * 0.015)
			m.tex(TEX, 0.95).em(Vector3.ZERO)
			for k in 9: m.tri(o + eixo * 0.03, aro[k], aro[(k + 1) % 9], lisa.darkened(0.10 * (k % 3)), pos)
			if forma != "rocha": for k in 4: _semente(m, o + (u * r.randf_range(-0.18, 0.18) + w * r.randf_range(-0.18, 0.18)), eixo + u * r.randf_range(-0.5, 0.5) + w * r.randf_range(-0.4, 0.4), min_, forma, prata, r, 0.9)
		match forma:
			"minerio":
				var rumos := [[Vector3(-1, 0.05, 0.55), Vector3(1, 0.55, 0.35)], [Vector3(0.9, -0.05, -0.6), Vector3(-0.6, 0.9, -0.3)], [Vector3(-0.2, 0.0, -1), Vector3(-0.5, 0.8, 0.5)]]
				for i in (2 if leve else 3):
					var g := Basis(Vector3.UP, v * 1.1)
					var l := caminho(tm, pos, g * rumos[i][0], g * rumos[i][1], [13, 10, 8][i], 0.22, 0.75, r)
					if l.size() < 3: continue
					_pele(m, prata); fita(m, l, pos, [0.105, 0.08, 0.06][i], 0.045, min_.darkened(0.40 if prata else 0.18), min_.darkened(0.22 if prata else 0.0), r)
					if leve: continue
					m.brasa(); fita(m, l, pos, 0.022, 0.06, _aceso(min_), _aceso(min_).lightened(0.2), r)
					for k in range(1, l.size() - 1, 2 + i):
						var n: Vector3 = l[k][1]
						for q in (2 if i == 0 else 1): _semente(m, l[k][0], n + Vector3(r.randf_range(-0.6, 0.6), r.randf_range(0, 0.5), r.randf_range(-0.6, 0.6)), min_, forma, prata, r, 1.0 - 0.18 * i - 0.25 * q)
			"cristal":
				var topo := bate(tm, pos + Vector3(0.05, 4, 0), pos)
				var o: Vector3 = topo.position if not topo.is_empty() else pos + Vector3.UP * 0.4
				for i in (6 if leve else 11):
					var a := i * 2.399 + v; var d := 0.115 * sqrt(i) * 1.15; var inc := 0.17 * sqrt(i)
					var h := bate(tm, Vector3(o.x + cos(a) * d, 4, o.z + sin(a) * d), Vector3(o.x + cos(a) * d, 0, o.z + sin(a) * d))
					var p: Vector3 = h.position if not h.is_empty() else o
					m.tex("comum_metal_prata", 0.97)
					lasca(m, p, Vector3(cos(a) * inc, 1, sin(a) * inc), [1.15, 0.85, 0.72, 0.62, 0.7, 0.45, 0.5, 0.34, 0.4, 0.28, 0.3][i], 0.15 - i * 0.008, min_.lerp(Color("#7cc4ea"), 0.35 * (i % 3) / 2.0), i * 1.3)
				m.brasa().em(o + Vector3(0, 0.015, 0), Vector3.ZERO, Vector3(1, 0.25, 1)).bola(0.27, 8, 3, _aceso(min_), 0.2, v)
		# Cascalho no pé.
		m.tex(TEX, 0.9); m.sombras = []
		for i in (0 if leve else 5):
			var a := i * 1.26 + v
			m.em(Vector3(cos(a) * tam.x * 1.25, 0.03, sin(a) * tam.z * 1.28), Vector3(0, i * 70, 0), Vector3(1.2, 0.8, 1)).bola(0.09 + 0.03 * (i % 3), 5, 2, cor.darkened(0.05 * i), 0.3, i)
		m.em(Vector3.ZERO)
		_leve = false
		return [m.pronta(), cantos, so_pedra]
	var a: Array = montar.call(0)
	for i in 2:
		var m := Malha.new(); m.varia = 0.03; m.tex(TEX, 0.88)
		massa(m, Vector3.ZERO, tn, cor.lightened(0.05), s + 40 + i, 1, musgo, Vector3(20 * i, 0, 15), -1.0)
		if forma != "rocha": for k in 3: _semente(m, Vector3(cos(k * 2.1), 0.3 * k - 0.3, sin(k * 2.1)) * 0.27, Vector3(cos(k * 2.1), 0.3, sin(k * 2.1)), min_, forma, prata, r, 0.9)
		nacos.append([m.pronta(), lugares[i]])
	var b: Array = montar.call(1); var d: Array = montar.call(2)
	return {"malhas": [a[0], b[0], d[0]], "nacos": nacos, "cantos": a[1], "centro": pos, "pedras": [a[2], b[2], d[2]], "longe": montar.call(0, true)[0]}

static func _aceso(c: Color) -> Color: return Color.from_hsv(c.h, minf(c.s * 1.05, 0.85), 1.0)

static func _pele(m: Malha, prata: bool) -> void: m.tex("comum_metal_prata" if prata else "comum_metal_latao", 0.75 if prata else 0.85)

## Um grão do material: gota no mercúrio, lasca facetada no resto.
static func _semente(m: Malha, p: Vector3, eixo: Vector3, cor: Color, forma: String, prata: bool, r: RandomNumberGenerator, k: float) -> void:
	if forma == "minerio" and prata: _pele(m, true); gota(m, p, eixo.normalized(), r.randf_range(0.06, 0.13) * k, cor.darkened(r.randf_range(0.10, 0.28))); return
	if forma == "cristal": m.tex("comum_metal_prata", 0.97)
	else: _pele(m, false)
	lasca(m, p, eixo, r.randf_range(0.17, 0.33) * k, r.randf_range(0.055, 0.095) * k, cor.lightened(r.randf() * 0.12), r.randf() * 6.0)

## Rachadura que nasce no ponto da picareta e anda pela casca. `quanto` de 0 a 1 diz o quanto já abriu.
static func rachadura(malha: Mesh, centro: Vector3, onde: Vector3, quanto: float, semente: int, aceso: Color) -> Mesh:
	var tm: TriangleMesh = Malha.guardado("tm%d" % malha.get_instance_id(), func() -> TriangleMesh: return malha.generate_triangle_mesh())
	var r := RandomNumberGenerator.new(); r.seed = semente
	var m := Malha.new(); m.brasa()
	var d := (onde - centro).normalized(); var u := d.cross(Vector3(0.13, 1, 0.2)).normalized(); var w := u.cross(d)
	for i in 5:
		var a := i * TAU / 5.0 + r.randf_range(-0.4, 0.4)
		var rumo := u * cos(a) + w * sin(a)
		var cheio := r.randi_range(8, 13)
		var sub := r.randf_range(-1.2, 1.2)
		var l := caminho(tm, centro, d, rumo, cheio, 0.10, 1.5, r)
		var n := ceili(cheio * quanto)
		if l.size() < 2: continue
		var vis := l.slice(0, n + 1)
		if vis.size() < 2: continue
		var larg := 0.011 + 0.017 * quanto
		fita(m, vis, centro, larg, 0.016, Color("#17110f"), Color("#241a17"), r, 1.0)
		if quanto > 0.6 and aceso.a > 0.0: fita(m, vis.slice(0, maxi(2, vis.size() - 2)), centro, larg * 0.3, 0.022, aceso, aceso, r, 1.0)
		if quanto > 0.3 and vis.size() > 3:      # galho
			var q: Vector3 = vis[vis.size() / 2][0]; var dq := (q - centro).normalized()
			var g := caminho(tm, centro, dq, rumo.rotated(dq, sub), ceili(5 * quanto), 0.09, 1.4, r)
			if g.size() > 1: fita(m, g, centro, larg * 0.6, 0.015, Color("#17110f"), Color("#241a17"), r, 1.0)
	return m.pronta()
