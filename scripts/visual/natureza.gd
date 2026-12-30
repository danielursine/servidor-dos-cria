class_name Natureza
extends RefCounted
## Árvores, pedras, minérios e plantas, no mesmo padrão das casas: peça limpa, chanfrada,
## com a sombra pintada na cor. Tudo sai de sementes: mesma variante, mesma forma.

const VARIANTES := 4

## Pedra lapidada: a interseção de planos tirados de uma bola, com as quinas chanfradas.
## Devolve os cantos (para a colisão). alto: achatamento; musgo: cor que assenta em cima.
static func pedra(m: Malha, pos: Vector3, tam: Vector3, cor: Color, semente: int, cortes := 13, musgo := Color(0, 0, 0, 0), chanfro := 0.13) -> PackedVector3Array:
	var pl := planos(semente, cortes)
	var cantos := Geometry3D.compute_convex_mesh_points(pl)
	var guarda := m.t
	m.em(pos, Vector3(0, semente * 57 % 360, 0), tam)
	var faces: Array = []       # [normal, pontos em ordem, pontos encolhidos]
	for p in pl:
		var pts: Array[Vector3] = []
		for c in cantos:
			if absf(p.distance_to(c)) < 0.004 and not pts.any(func(o: Vector3) -> bool: return o.distance_to(c) < 0.01): pts.append(c)
		if pts.size() < 3: continue
		var meio := Vector3.ZERO
		for c in pts: meio += c / pts.size()
		var u := (pts[0] - meio).normalized(); var v := p.normal.cross(u)
		pts.sort_custom(func(a: Vector3, b: Vector3) -> bool: return atan2((a - meio).dot(v), (a - meio).dot(u)) < atan2((b - meio).dot(v), (b - meio).dot(u)))
		var d: Array[Vector3] = []
		for c in pts: d.append(c + (meio - c).normalized() * minf(chanfro, c.distance_to(meio) * 0.45))
		faces.append([p.normal, pts, d])
		if p.normal.y < -0.7: continue
		var luz := clampf(p.normal.y * 0.5 + 0.5, 0.0, 1.0)
		var c := cor.darkened(0.30 * (1.0 - luz)).lightened(0.12 * luz)
		if musgo.a > 0.0 and p.normal.y > 0.55: c = cor.lerp(musgo, musgo.a)
		for i in range(1, d.size() - 1): m.tri(d[0], d[i], d[i + 1], c, Vector3.ZERO)
	# Quina: cada par de faces vizinhas divide dois cantos.
	for i in faces.size():
		for k in range(i + 1, faces.size()):
			var a: Array = []; var b: Array = []
			for x in faces[i][1].size():
				for y in faces[k][1].size():
					if faces[i][1][x].distance_to(faces[k][1][y]) < 0.012: a.append(faces[i][2][x]); b.append(faces[k][2][y])
			if a.size() == 2 and minf(faces[i][0].y, faces[k][0].y) > -0.7:
				m.quad(a[0], a[1], b[1], b[0], cor.lightened(0.13 if maxf(faces[i][0].y, faces[k][0].y) > 0.2 else 0.05), Vector3.ZERO)
	# Canto: onde três faces ou mais se encontram.
	var feitos: Array[Vector3] = []
	for c in cantos:
		if feitos.any(func(o: Vector3) -> bool: return o.distance_to(c) < 0.012): continue
		feitos.append(c)
		var ps: Array[Vector3] = []
		for f: Array in faces:
			for x in f[1].size():
				if f[1][x].distance_to(c) < 0.012: ps.append(f[2][x])
		if ps.size() < 3 or c.y < -0.6: continue
		var o := Vector3.ZERO
		for q in ps: o += q / ps.size()
		var u := (ps[0] - o).normalized(); var v := c.normalized().cross(u)
		ps.sort_custom(func(a: Vector3, b: Vector3) -> bool: return atan2((a - o).dot(v), (a - o).dot(u)) < atan2((b - o).dot(v), (b - o).dot(u)))
		for x in range(1, ps.size() - 1): m.tri(ps[0], ps[x], ps[x + 1], cor.lightened(0.17), Vector3.ZERO)
	var saida := PackedVector3Array()
	for c in cantos: saida.append(m.t * c)
	m.t = guarda
	return saida

static func planos(semente: int, cortes: int) -> Array[Plane]:
	var r := RandomNumberGenerator.new()
	r.seed = semente * 977 + 13
	var pl: Array[Plane] = [Plane(Vector3.DOWN, 0.30), Plane(Vector3(r.randf_range(-0.25, 0.25), 1, r.randf_range(-0.25, 0.25)).normalized(), r.randf_range(0.72, 0.9))]
	for i in cortes - 2:      # espiral: planos bem distribuídos, com um tranco de cada
		var y := 1.0 - (i + 0.8) / (cortes - 1.0) * 1.35
		var a := i * 2.399 + r.randf_range(-0.35, 0.35)
		pl.append(Plane(Vector3(cos(a) * sqrt(maxf(1.0 - y * y, 0.0)), y, sin(a) * sqrt(maxf(1.0 - y * y, 0.0))).normalized(), r.randf_range(0.76, 1.0)))
	return pl

## Até onde a pedra vai na direção d (antes da escala e do giro).
static func casca(pl: Array[Plane], d: Vector3) -> float:
	var s := 9.0
	for p in pl:
		var k := p.normal.dot(d)
		if k > 0.001: s = minf(s, p.d / k)
	return s

## Veio de minério: fita saltada que risca a pedra de fora a fora, seguindo a superfície.
static func veio(m: Malha, pos: Vector3, tam: Vector3, semente: int, cortes: int, giro: float, tomba: float, larg: float, cor: Color, claro: Color) -> void:
	var pl := planos(semente, cortes)
	m.em(pos, Vector3(0, semente * 57 % 360, 0), tam)
	var b := Basis.from_euler(Vector3(tomba, giro, 0))
	var antes: Array = []
	for i in 19:
		var a := lerpf(-0.25, PI + 0.25, i / 18.0)
		var w := larg * (0.55 + 0.45 * sin(i * 1.9 + semente)) * smoothstep(0.0, 0.2, minf(i, 18 - i) / 18.0 + 0.04)
		var torto := 0.10 * sin(i * 1.3 + semente * 2.0)
		var ds: Array[Vector3] = []
		for s: float in [-1.0, 0.0, 1.0]:
			var d := (b * Vector3(cos(a), sin(a), torto + s * w)).normalized()
			ds.append(d * casca(pl, d) * (1.055 if s == 0.0 else 0.995))
		if not antes.is_empty():
			m.quad(antes[0], ds[0], ds[1], antes[1], cor, Vector3.ZERO)
			m.quad(antes[1], ds[1], ds[2], antes[2], claro, Vector3.ZERO)
		antes = ds

## Ponto na casca, para encostar pepita e cristal.
static func na_casca(m: Malha, pos: Vector3, tam: Vector3, semente: int, cortes: int, d: Vector3) -> Vector3:
	m.em(pos, Vector3(0, semente * 57 % 360, 0), tam)
	return m.t * (d.normalized() * casca(planos(semente, cortes), d.normalized()))

# ---------------------------------------------------------------- árvore
static func _eixo(v: int, k: float) -> Vector3: return Vector3(sin(k * 2.6 + v) * 0.16 * k, k * (2.35 + v * 0.22), cos(k * 2.1 + v * 2) * 0.13 * k)

## Só o tronco e as raízes, engordados de `folga`: casca virada do avesso que faz o contorno dourado.
static func traco_tronco(v: int, folga: float) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const L := 16
	var an: Array = []
	for i in 7:
		var k := i / 6.0
		var l: Array[Vector3] = []
		for q in L:
			var a := TAU * q / L
			var ponta := absf(fposmod(q * 0.5, 2.0) - 1.0)      # raiz grande, raiz pequena, como no tronco
			var r := lerpf(0.27, 0.15, k) + 0.24 * pow(1.0 - minf(k * 3.0, 1.0), 2.0) * lerpf(0.35, 1.0, ponta) + folga
			l.append(_eixo(v, k) + Vector3(cos(a) * r, -0.18 if i == 0 else 0.0, sin(a) * r))
		an.append(l)
	for i in 6:
		for q in L:
			var w := (q + 1) % L
			for p: Vector3 in [an[i][q], an[i][w], an[i + 1][w], an[i][q], an[i + 1][w], an[i + 1][q]]: st.add_vertex(p)
	return st.commit()

## Qualquer malha engordada por igual: cantos soldados e normais somadas, para o contorno não abrir.
static func engordar(malha: Mesh, folga: float) -> Mesh:
	var a := malha.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var soma := {}
	for i in v.size():
		var k := Vector3i((v[i] * 400.0).round())
		var antes: Vector3 = soma.get(k, Vector3.ZERO)
		soma[k] = antes + n[i]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ix: Variant = a[Mesh.ARRAY_INDEX]
	for i in (ix.size() if ix else v.size()):
		var j: int = ix[i] if ix else i
		st.add_vertex(v[j] + (soma[Vector3i((v[j] * 400.0).round())] as Vector3).normalized() * folga)
	return st.commit()

## O que fica no chão depois do corte.
static func toco(prata: bool, tronco: String) -> Mesh:
	var m := Malha.new()
	var c := Color("#c9ccd2") if prata else Color("#7d5232")
	m.tex(tronco, 0.35).em(Vector3(0, -0.1, 0)).cilindro(0.42, 0.27, 0.42, 8, c)
	m.tex().em(Vector3(0, 0.31, 0)).cilindro(0.265, 0.25, 0.03, 8, Color("#e6c48a"))
	m.em(Vector3(0, 0.335, 0)).cilindro(0.13, 0.12, 0.012, 8, Color("#b98a50"))
	return m.pronta()

## Pedaço do tronco caído, deitado em Y.
static func tora(prata: bool, tronco: String) -> Mesh:
	var m := Malha.new()
	m.tex(tronco, 0.35).em(Vector3(0, -0.35, 0)).cilindro(0.20, 0.18, 0.7, 7, Color("#c9ccd2") if prata else Color("#7d5232"))
	m.tex()
	for y: float in [-0.365, 0.345]: m.em(Vector3(0, y, 0)).cilindro(0.175, 0.17, 0.02, 7, Color("#e6c48a"))
	return m.pronta()

## partes: "tudo" ou "longe" (metade das folhas, sem ramo).
static func arvore(v: int, prata: bool, tronco: String, folhas: String, longe := false) -> Mesh:
	var m := Malha.new()
	m.varia = 0.03
	var r := RandomNumberGenerator.new()
	r.seed = v * 311 + (7 if prata else 0)
	var casca_c := Color("#c9ccd2") if prata else Color("#7d5232")
	var folha: Array[Color] = []
	for q: String in (["#f08a1e", "#f7b32e", "#d9601a"] if prata else ["#5f9e3a", "#86bb45", "#3d7a33"]): folha.append(Color(q))
	var alt := 2.35 + v * 0.22
	# Tronco torcido, em anéis, com raiz que se abre no chão.
	var lados := 5 if longe else 8
	var eixo := func(k: float) -> Vector3: return _eixo(v, k)
	m.tex(tronco, 0.35)
	m.em(Vector3.ZERO)
	var aneis: Array = []
	for i in (4 if longe else 7):
		var k := i / (3.0 if longe else 6.0)
		var linha: Array[Vector3] = []
		for l in lados:
			var a := TAU * l / lados
			var rr := lerpf(0.27, 0.15, k) + 0.24 * pow(1.0 - minf(k * 3.0, 1.0), 2.0) * (1.0 if l % 2 == 0 else 0.35)
			linha.append(eixo.call(k) + Vector3(cos(a) * rr, -0.18 if i == 0 else 0.0, sin(a) * rr))
		aneis.append([linha, eixo.call(k)])
	for i in aneis.size() - 1:
		for l in lados:
			var q := (l + 1) % lados
			m.quad(aneis[i][0][l], aneis[i][0][q], aneis[i + 1][0][q], aneis[i + 1][0][l], casca_c.darkened(0.22 * smoothstep(0.6, 1.0, float(i) / aneis.size()) + (0.16 if i == 0 else 0.0)), (aneis[i][1] + aneis[i + 1][1]) * 0.5)
	# Copa: nuvens de folha em volta de galhos que se abrem.
	var topo: Vector3 = eixo.call(1.0)
	var nuvens: Array = [[topo + Vector3(0, 1.15, 0), 1.18]]
	var n := 5
	for i in n:
		var a := TAU * i / n + v * 0.7 + r.randf_range(-0.25, 0.25)
		var d := r.randf_range(0.92, 1.16)
		nuvens.append([topo + Vector3(cos(a) * d, r.randf_range(0.10, 0.75), sin(a) * d), r.randf_range(0.74, 0.96)])
	nuvens.append([topo + Vector3(r.randf_range(-0.3, 0.3), 2.0, r.randf_range(-0.3, 0.3)), 0.74])
	if not longe:
		for i in range(1, n + 1, 2 if prata else 1): Obra.viga_de(m, eixo.call(0.74 + 0.05 * i), nuvens[i][0] - Vector3(0, 0.25, 0), 0.13, casca_c.darkened(0.15))
	var centro := topo + Vector3(0, 0.85, 0)
	var chao_copa := topo.y - 0.5; var teto := topo.y + 2.7
	for i in nuvens.size(): _nuvem(m, nuvens[i][0], nuvens[i][1], centro, chao_copa, teto, folhas, folha, v * 10 + i, longe)
	if prata and not longe:      # flores roxas em cacho, na borda da copa
		m.tex()
		for i in 16:
			var q: Array = nuvens[i % nuvens.size()]
			var d: Vector3 = (Vector3(cos(i * 2.4 + v), 0.15 + 0.6 * fposmod(i * 0.37, 1.0), sin(i * 2.4 + v)) + (q[0] - centro) * 0.5).normalized()
			for k in 3:
				var p: Vector3 = q[0] + d * q[1] * 1.0 + Vector3(cos(k * 2.1), 0.3 * k, sin(k * 2.1)) * 0.11
				m.em(p, Vector3(0, i * 40, 0)).bola(0.10 - 0.015 * k, 5, 2, Color("#8f4fc8") if k < 2 else Color("#c79af0"))
	return m.pronta()

## Nuvem de folhas: bola amassada com luz e sombra pintadas de cima a baixo e pontas soltas na silhueta.
static func _nuvem(m: Malha, c: Vector3, raio: float, centro: Vector3, y0: float, y1: float, folhas: String, cores: Array[Color], semente: int, longe: bool) -> void:
	var lados := 7 if longe else 9
	var aneis := 4 if longe else 6
	var ponto := func(j: int, i: int) -> Vector3:
		i = posmod(i, lados)
		var fi := PI * j / aneis
		var th := TAU * (i + (j % 2) * 0.5) / lados
		var rr := raio * (1.0 + 0.13 * sin(th * 3.0 + semente) * sin(fi * 2.0 + semente * 1.7) + 0.07 * sin(th * 5.0 + semente * 3.1))
		return c + Vector3(sin(fi) * cos(th), cos(fi) * 0.86, sin(fi) * sin(th)) * rr
	var pinta := func(p: Vector3) -> Color:
		var k := clampf((p.y - y0) / (y1 - y0), 0.0, 1.0)
		var fora := clampf(p.distance_to(centro) / 1.9, 0.0, 1.0)
		var q := cores[2].lerp(cores[0], smoothstep(0.05, 0.5, k * 0.6 + fora * 0.45))
		q = q.lerp(cores[1], smoothstep(0.55, 1.0, k) * 0.85)
		return q.darkened(0.42 * (1.0 - smoothstep(0.45, 0.95, fora)) + 0.2 * (1.0 - smoothstep(0.0, 0.25, k)))
	m.em(Vector3.ZERO).tex(folhas, 0.85)
	for j in aneis:
		for i in lados:
			var a: Vector3 = ponto.call(j, i); var b: Vector3 = ponto.call(j, i + 1); var d: Vector3 = ponto.call(j + 1, i); var e: Vector3 = ponto.call(j + 1, i + 1)
			var ts: Array = [[a, b, d], [b, e, d]] if j % 2 == 0 else [[a, b, e], [a, e, d]]
			for t: Array in ts:
				var meio: Vector3 = (t[0] + t[1] + t[2]) / 3.0
				if meio.distance_to(centro) < 0.75: continue        # lado de dentro, ninguém vê
				m.tri(t[0], t[1], t[2], pinta.call(meio), c)
	if longe: return
	m.tex(folhas, 0.95)
	for i in 15:       # pontas de folha saindo da silhueta
		var a := i * 2.399 + semente
		var y := 0.92 - 1.5 * (i + 0.5) / 15.0
		var d := Vector3(cos(a) * sqrt(1.0 - y * y), y * 0.86, sin(a) * sqrt(1.0 - y * y))
		var p := c + d * raio * 0.97
		if (p + d * 0.2).distance_to(centro) < 0.95: continue
		var u := d.cross(Vector3.UP).normalized() * 0.13
		var cai := (d + Vector3.DOWN * 0.95).normalized()
		var q: Color = pinta.call(p + d * 0.3)
		m.pano2(p - u, p + u, p + u * 0.35 + cai * 0.21, p - u * 0.35 + cai * 0.21, q.lightened(0.06))
		m.tri(p - u * 0.35 + cai * 0.21, p + u * 0.35 + cai * 0.21, p + cai * 0.30, q.lightened(0.1), p + Vector3.DOWN * 3.0)

## Contorno do coração (t = PI no vale de baixo, 0 em cima).
static func _coracao(t: float) -> Vector2:
	return Vector2(16.0 * pow(sin(t), 3.0), 13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t))

## Murta de Vênus: o tronco racha em dois galhos que abrem, sobem e se encontram, em coração.
static func arvore_coracao(v: int, longe := false) -> Mesh:
	var m := Malha.new(); m.varia = 0.05
	var alt := 0.96 + 0.05 * v
	var casca_c := Color("#8a5a4c")
	var p := func(t: float) -> Vector3:
		var c := _coracao(t); return Vector3(c.x * 0.105, (c.y + 17.0) * 0.105 + 1.65, 0.0) * alt
	m.tex("gaia_arvore_tronco", 0.6)
	m.em(Vector3(0, -0.2, 0)).cilindro(0.42 * alt, 0.24 * alt, 2.1 * alt, 5 if longe else 8, casca_c)
	if not longe: for i in 5: m.em(Vector3(cos(i * 1.26) * 0.3, -0.02, sin(i * 1.26) * 0.3) * alt, Vector3(sin(i * 1.26) * 72, 0, -cos(i * 1.26) * 72)).cilindro(0.14 * alt, 0.02, 0.75 * alt, 5, casca_c.darkened(0.1))
	m.em(Vector3.ZERO)
	var gomos := 4 if longe else 8
	for lado: float in [1.0, -1.0]: for i in gomos - 1: Obra.viga_de(m, p.call((PI - i * PI / gomos) * lado), p.call((PI - (i + 1) * PI / gomos) * lado), lerpf(0.34, 0.12, i / float(gomos)) * alt, casca_c)
	var cores: Array[Color] = [Color("#f07fae"), Color("#ffc6d8"), Color("#b8467f")]
	if v == 2: cores = [Color("#f4a0b0"), Color("#ffe6e0"), Color("#c0607a")]
	var r := RandomNumberGenerator.new(); r.seed = v * 71 + 5
	var lados := 6 if longe else 8; var aneis := 3 if longe else 5
	# Copa cheia no contorno, com o miolo do coração aberto para o céu.
	for lado: float in [1.0, -1.0]:
		for i in 8:
			var c: Vector3 = p.call(lado * lerpf(2.45, 0.16, i / 7.0)); var raio := (0.58 + 0.11 * sin(i * PI / 7.0) + r.randf_range(-0.04, 0.04)) * alt
			c.z += (0.34 if (i + v) % 2 else -0.34) * alt * lerpf(1.0, 0.4, i / 7.0) + r.randf_range(-0.08, 0.08)
			var ini := m._v.size()
			m.tex("gaia_parede_reboco-creme", 1.0)
			var pt := func(jj: int, ii: int) -> Vector3:
				var fi := PI * jj / aneis; var th := TAU * (posmod(ii, lados) + (jj % 2) * 0.5) / lados
				return c + Vector3(sin(fi) * cos(th), cos(fi) * 0.92, sin(fi) * sin(th) * 1.15) * raio * (1.0 + 0.10 * sin(th * 3.0 + i) * sin(fi * 2.0 + i))
			for jj in aneis:
				for ii in lados:
					var a: Vector3 = pt.call(jj, ii); var b: Vector3 = pt.call(jj, ii + 1); var d: Vector3 = pt.call(jj + 1, ii); var e: Vector3 = pt.call(jj + 1, ii + 1)
					for tr: Array in ([[a, b, d], [b, e, d]] if jj % 2 == 0 else [[a, b, e], [a, e, d]]):
						if tr[0].distance_to(tr[1]) < 0.01 or tr[1].distance_to(tr[2]) < 0.01 or tr[0].distance_to(tr[2]) < 0.01: continue
						var y: float = clampf(((tr[0].y + tr[1].y + tr[2].y) / 3.0 - c.y) / raio * 0.5 + 0.5, 0.0, 1.0)
						m.tri(tr[0], tr[1], tr[2], cores[2].lerp(cores[0], smoothstep(0.05, 0.45, y)).lerp(cores[1], smoothstep(0.55, 1.0, y)), c)
			# Pétalas deitadas, uma fileira sobre a outra: quebram a bola e fazem a borda macia.
			m.tex()
			for n in 0 if longe else 34:
				var th := n * 2.399; var y := 1.0 - 1.9 * (n + 0.5) / 34.0; var h := sqrt(1.0 - y * y)
				var d := Vector3(cos(th) * h, y, sin(th) * h); var o := c + d * Vector3(1, 0.92, 1.15) * raio * 0.97
				var ds := Vector3.DOWN + d * y; ds = ds.normalized() if ds.length() > 0.1 else Vector3(cos(th), 0, sin(th))
				var u := d.cross(ds).normalized() * 0.115 * alt; var w := (ds + d * 0.55).normalized() * 0.27 * alt
				var cor := cores[2].lerp(cores[0], smoothstep(-0.9, -0.1, y)).lerp(cores[1], smoothstep(0.1, 0.9, y)).lightened(0.12 * fposmod(n * 0.37, 1.0))
				m.quad(o - u * 0.6, o + u * 0.6, o + u + w * 0.6, o - u + w * 0.6, cor, c)
				m.tri(o - u + w * 0.6, o + u + w * 0.6, o + w, cor.lightened(0.1), c)
			for x in range(ini, m._v.size()): m._n[x] = ((m._v[x] - c).normalized() * 0.7 + (m._v[x] - Vector3(0, 2.6 * alt, 0)).normalized() * 0.5).normalized()
	return m.pronta()

static func traco_murta(folga: float) -> Mesh:
	return Malha.new().em(Vector3(0, -0.2, 0)).cilindro(0.42 + folga, 0.24 + folga, 2.2, 8, Color.WHITE).pronta()

## Flor de Vênus em touceira: duas voltas de pétala, cada uma terminando em coração.
static func _flor_venus(m: Malha, v: int, c: Array) -> void:
	for q in 3:
		var onde := Vector3(cos(q * 2.2 + v), 0, sin(q * 2.2 + v)) * (0.0 if q == 0 else 0.20)
		var alt: float = [0.50, 0.36, 0.28][q]; var cor: Color = c[1]
		m.em(onde).cilindro(0.018, 0.013, alt, 4, c[0]); m.em(onde)
		for l: float in [1.0, -1.0]: m.pano2(Vector3(0, 0.05, -0.03), Vector3(0, 0.05, 0.03), Vector3(0.18 * l, 0.17, 0.05), Vector3(0.18 * l, 0.17, -0.05), Color(c[0]).lightened(0.12))
		for k in 2:
			for i in 5:
				m.em(onde + Vector3(0, alt, 0), Vector3(0, i * 72 + k * 36 + q * 20, 0), Vector3.ONE * 1.25); var g: float = [1.0, 0.66][k]; var y: float = [0.045, 0.085][k]
				var x := cor.lightened(0.22 * k); var e := Vector3(g, 1, g)
				m.pano2(Vector3(-0.018, 0, 0.01), Vector3(0.018, 0, 0.01), Vector3(0.062, y, 0.10) * e, Vector3(-0.062, y, 0.10) * e, x)
				for l: float in [1.0, -1.0]: m.pano2(Vector3(0, y, 0.10) * Vector3(1, 1, g), Vector3(0.062 * l, y, 0.10) * e, Vector3(0.050 * l, y + 0.03, 0.155) * e, Vector3(0.016 * l, y + 0.03, 0.150) * e, x.lightened(0.15))
		m.brasa().em(onde + Vector3(0, alt + 0.04, 0)).bola(0.032, 6, 4, Color("#ffd873")); m.tex()

# ---------------------------------------------------------------- pedra e minério
## Devolve [malha, cantos da pedra maior].
static func rocha(v: int, forma: String, c: Array, prata: bool) -> Array:
	var m := Malha.new()
	m.varia = 0.03
	m.tex()
	m.varia = 0.045
	var musgo := Color("#d08a3c", 0.45) if prata else Color("#6f9440", 0.62)
	var s := v * 5 + forma.length() + (3 if prata else 0)
	# Quatro jeitos: bloco, laje deitada, dente em pé, par de pedras.
	var tam: Vector3 = [Vector3(1.0, 0.92, 0.9), Vector3(1.35, 0.62, 1.05), Vector3(0.78, 1.42, 0.74), Vector3(0.98, 1.04, 0.86)][v % 4]
	m.sombras = [[-0.1, 0.45, 0.42]]
	var pos := Vector3(0, tam.y * 0.22, 0)
	var cortes := 13
	var cantos: PackedVector3Array
	match forma:
		"cristal":
			tam = Vector3(1.0, 0.45, 0.9); pos.y = 0.08
			cantos = pedra(m, pos, tam, c[0], s, cortes, musgo)
			m.tex("comum_metal_prata", 0.95)
			for i in 7:
				var a := i * 2.4 + v
				var alt: float = [1.25, 0.95, 0.8, 0.7, 0.55, 0.5, 0.4][i]
				m.em(Vector3(cos(a), 0, sin(a)) * 0.13 * sqrt(i) * 1.2 + Vector3(0, 0.12, 0), Vector3(sin(a) * 9 * i, i * 33, -cos(a) * 9 * i))
				var l: float = 0.15 - i * 0.010
				var cc: Color = Color(c[1]).lerp(Color("#8fd0e8"), 0.25 * (i % 3))
				m.cilindro(l * 0.8, l, alt * 0.75, 6, cc.darkened(0.12))
				m.t = m.t * Transform3D(Basis.IDENTITY, Vector3(0, alt * 0.75, 0))
				m.cilindro(l, 0.0, alt * 0.28, 6, cc.lightened(0.25))
		_:
			cantos = pedra(m, pos, tam, c[0], s, cortes, musgo if forma == "rocha" else Color(0, 0, 0, 0))
			for i in (3 if v % 4 == 3 else 2):
				var a := i * 2.3 + v * 1.1
				var l := 0.48 - i * 0.10 if v % 4 != 3 else 0.62 - i * 0.16
				pedra(m, Vector3(cos(a) * tam.x * 0.98, l * 0.12, sin(a) * tam.z * 1.02), Vector3(l * 1.15, l * 0.9, l), Color(c[0]).lightened(0.04), s + 11 + i, 10, musgo if forma == "rocha" else Color(0, 0, 0, 0), 0.12)
	if forma == "minerio":
		m.sombras = []
		var cor: Color = c[1]
		if prata: m.tex("comum_metal_prata", 0.7)      # a prata reflete o céu: o veio parece molhado
		else: m.tex("comum_metal_latao", 0.8)
		veio(m, pos, tam, s, cortes, 0.5 + v, 0.35, 0.115, cor.darkened(0.06), cor.lightened(0.2))
		veio(m, pos, tam, s, cortes, 2.0 + v, -0.5, 0.075, cor.darkened(0.12), cor.lightened(0.12))
		veio(m, pos, tam, s, cortes, 3.3 + v, 0.85, 0.055, cor.darkened(0.12), cor.lightened(0.08))
		for i in 7:
			var a := i * 0.9 + 0.3
			var b := Basis.from_euler(Vector3(0.35, 0.5 + v, 0))
			var p := na_casca(m, pos, tam, s, cortes, b * Vector3(cos(a * 0.55 + 0.3), sin(a * 0.55 + 0.3), 0.12 * (1 if i % 2 else -1)))
			if prata: m.em(p, Vector3(0, i * 50, 0), Vector3(1, 0.8, 1)).bola(0.09 + 0.035 * (i % 3), 7, 4, cor.lightened(0.15))
			else: m.em(p, Vector3(i * 40, i * 60, 0)).caixa(Vector3.ONE * (0.13 + 0.05 * (i % 3)), cor.lightened(0.05 * (i % 3)), 0.7)
	# Cascalho no pé.
	m.tex().em(Vector3.ZERO)
	m.sombras = []
	for i in 5:
		var a := i * 1.26 + v
		m.em(Vector3(cos(a) * tam.x * 1.25, 0.02, sin(a) * tam.z * 1.25), Vector3(0, i * 70, 0), Vector3(1.2, 0.8, 1)).bola(0.10 + 0.03 * (i % 3), 5, 2, Color(c[0]).darkened(0.05 * i), 0.15, i)
	return [m.pronta(), cantos]

# ---------------------------------------------------------------- planta e cogumelo
static func planta(v: int, tipo: String, c: Array) -> Mesh:
	var m := Malha.new()
	m.tex()
	if tipo == "flor_venus":
		_flor_venus(m, v, c)
		return m.pronta()
	if tipo == "cogumelo_sonho":
		# Chapéu em sino, alto e torto; saia de brasa por baixo e pinta que acende.
		for i in 5:
			var a := i * 2.4 + v
			var p := Vector3(cos(a), 0, sin(a)) * (0.0 if i == 0 else 0.15 + 0.05 * i)
			var h: float = [0.52, 0.36, 0.28, 0.20, 0.13][i]
			var l := h * 0.44 + 0.02
			var cor: Color = c[1] if (i + v) % 2 == 0 else c[2]
			var tomba := Vector3(sin(a) * 12.0, 0, -cos(a) * 12.0)
			var n: int = [8, 7, 6, 5, 5][i]
			m.base = Transform3D(Basis.from_euler(tomba * PI / 180.0), p)
			m.em(Vector3.ZERO).tubo(l * 0.26, l * 0.13, h * 0.86, 5, c[0], Color(c[0]).lightened(0.2))
			m.brasa().em(Vector3.UP * h * 0.82).tubo(l * 1.03, l * 0.13, h * 0.05, n, cor.lightened(0.18))
			m.tex().em(Vector3.UP * h * 0.82).tubo(l * 1.05, l * 0.80, h * 0.16, n, cor.darkened(0.12))
			m.em(Vector3.UP * h * 0.98).tubo(l * 0.80, l * 0.40, h * 0.24, n, cor)
			m.em(Vector3.UP * h * 1.22).tubo(l * 0.40, 0.0, h * 0.20, n, cor.lightened(0.15))
			m.brasa()
			if i < 3: for k in 5:
				var g := k * 72.0 + i * 57.0
				m.em(Vector3(cos(deg_to_rad(g)) * l * 0.68, h * (1.03 + 0.06 * (k % 2)), sin(deg_to_rad(g)) * l * 0.68), Vector3(0, -g, 0) + Vector3(0, 0, -45)).tubo(l * 0.13, 0.0, l * 0.09, 4, cor.lightened(0.62))
			m.tex()
			m.base = Transform3D.IDENTITY
		return m.pronta()
	if tipo == "cogumelo":
		for i in 4:
			var p := Vector3(cos(i * 2.2 + v) * 0.13 * (i + 0.4), 0, sin(i * 2.2 + v) * 0.13 * (i + 0.4))
			var h: float = [0.36, 0.25, 0.17, 0.12][i]
			var l := h * 0.62
			m.em(p, Vector3(4 * i, 0, 5 - 3 * i)).cilindro(l * 0.28, l * 0.2, h, 7, c[0])
			m.em(p + Vector3.UP * h * 0.86).cilindro(l * 0.55, l, h * 0.12, 9, Color(c[0]).darkened(0.12))
			m.em(p + Vector3.UP * h * 0.98).cilindro(l, l * 0.72, h * 0.22, 9, c[1]); m.em(p + Vector3.UP * h * 1.2).cilindro(l * 0.72, l * 0.1, h * 0.2, 9, Color(c[1]).lightened(0.08))
			if i < 3:
				for k in 5: m.em(p + Vector3(cos(k * 1.26 + i) * l * 0.68, h * 1.2, sin(k * 1.26 + i) * l * 0.68)).bola(l * 0.13, 4, 2, Color("#fff4e0"))
		return m.pronta()
	for i in 6:            # folhas largas, dobradas na nervura
		var a := i * TAU / 6 + v
		var d := Vector3(cos(a), 0, sin(a)); var l := Vector3(-sin(a), 0, cos(a)) * 0.065
		var p := d * 0.17 + Vector3.UP * 0.20; var q := d * 0.36 + Vector3.UP * 0.16
		for s: float in [-1.0, 1.0]:
			m.em(Vector3.ZERO)
			m.pano2(d * 0.03, d * 0.03 + l * 0.3 * s, p + l * s - Vector3.UP * 0.02, p, Color(c[0]).lightened(0.08 if s > 0 else 0.0))
			m.tri(p, p + l * s - Vector3.UP * 0.02, q, Color(c[0]).lightened(0.14 if s > 0 else 0.05), Vector3.DOWN * 5.0)
	for i in 5:
		var a := i * 1.26 + v
		var h: float = [0.66, 0.52, 0.56, 0.44, 0.48][i]
		var d := Vector3(cos(a), 0, sin(a)) * (0.0 if i == 0 else 0.17)
		Obra.viga_de(m.em(Vector3.ZERO), Vector3.ZERO, d + Vector3.UP * h, 0.022, Color(c[0]).darkened(0.1))
		for k in 6:        # flor de seis pétalas em taça
			var b := k * TAU / 6
			var r := Vector3(cos(b), 0, sin(b)); var t := Vector3(-sin(b), 0, cos(b)) * 0.036
			m.em(d + Vector3.UP * h)
			m.pano2(Vector3.ZERO, r * 0.062 + t + Vector3.UP * 0.034, r * 0.125 + Vector3.UP * 0.085, r * 0.062 - t + Vector3.UP * 0.034, Color(c[1]).lightened(0.10 * (k % 2)))
		m.em(d + Vector3.UP * (h + 0.02)).bola(0.034, 5, 2, Color("#ffd24a"))
	return m.pronta()
