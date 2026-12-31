class_name Regioes
## O que há em volta dos pontos desenhados à mão: a coroa entre o mapa antigo e a beira do novo é dividida em
## quadras de 34 m, e cada quadra tira da própria semente um lugar (roda de pedra, pedreira, mata, clareira,
## cogumelal, ruína, cristais) e a trilha até ele. Só dados: quem constrói é o Mundo, com as peças de sempre.
## A mesma quadra dá sempre o mesmo lugar; mexer numa não muda as outras.

const QUADRA := 34.0
## Peso de cada tema por mundo.
const TEMAS := {
	"gaia": {"mata": 5, "clareira": 3, "pedreira": 3, "roda": 2, "cogumelal": 2, "ruina": 2, "cristais": 1},
	"mercurio": {"pedreira": 4, "ruina": 4, "mata": 3, "cristais": 3, "roda": 2, "clareira": 2, "cogumelal": 1},
	"venus": {"clareira": 4, "ruina": 4, "mata": 4, "pedreira": 2, "cogumelal": 2, "roda": 1, "cristais": 1}}
const PLANTAS := {
	"gaia": {"arvore": "carvalho", "minerio": ["veio_ferro", "pedregulho", "quartzo"], "flor": ["erva", "canhamo"], "fungo": "cogumelo_sonho"},
	"mercurio": {"arvore": "arvore_prateada", "minerio": ["veio_mercurio", "rocha_laranja"], "flor": ["flor_roxa", "acafrao"], "fungo": "cogumelo_sonho"},
	"venus": {"arvore": "murta", "minerio": ["veio_chipre", "marmore_bruto"], "flor": ["rosa_carmim", "lirio_perola", "anemona_azul", "narciso_mel"], "fungo": "cogumelo_sonho"}}
const BICHOS := {"gaia": ["javali", "coelho", "slime"], "mercurio": ["dodo", "cobrinha"], "venus": ["lebre", "cordeiro", "fofuo"]}
static var _guarda := {}

## A definição do mundo com as quadras somadas. O original não é tocado.
static func com(id: String) -> Dictionary:
	if _guarda.has(id): return _guarda[id]
	var d: Dictionary = Dados.mundos[id].duplicate(true)
	d["lugares"] = []; d["plantar"] = []; d["enfeitar"] = []; d["veredas"] = []
	_guarda[id] = d
	if not d.has("antes"): return d
	var tam := float(d.tamanho); var n := int(ceilf(tam / QUADRA))
	for j in n: for i in n: _quadra(d, id, Vector2i(i, j), (Vector2(i, j) + Vector2(0.5, 0.5)) * QUADRA - Vector2.ONE * n * QUADRA * 0.5)
	_trilhar(d)
	return d

static func _longe_de(p: Vector2, d: Dictionary) -> float:
	var m := 999.0
	for e: Array in d.estradas: m = minf(m, Mundo._dist_seg(p, Vector2(e[0], e[1]), Vector2(e[2], e[3])) - float(e[4]) * 0.5)
	for r: Array in d.riachos: for i in r.size() - 1: m = minf(m, Mundo._dist_seg(p, Dados.v2(r[i]), Dados.v2(r[i + 1])) - 2.0)
	for q: Array in d.pocas: m = minf(m, p.distance_to(Vector2(q[0], q[1])) - float(q[2]))
	m = minf(m, Agua.margem(d, p))
	if d.has("campo_cogumelo"): m = minf(m, p.distance_to(Dados.v2(d.campo_cogumelo.pos)) - float(d.campo_cogumelo.raio) - 3.0)
	for q: Dictionary in d.passagens: m = minf(m, p.distance_to(Dados.v2(q.pos)) - 8.0)
	return m

static func _quadra(d: Dictionary, id: String, q: Vector2i, meio: Vector2) -> void:
	var r := RandomNumberGenerator.new(); r.seed = hash([id, q.x, q.y, 15])
	var dentro := float(d.antes) * 0.43; var fora := float(d.tamanho) * 0.435
	var c := meio + Vector2(r.randf_range(-7, 7), r.randf_range(-7, 7))
	if c.length() < dentro + 4.0 or c.length() > fora: return
	for tenta in 6:
		if _longe_de(c, d) > 8.5: break
		c = meio + Vector2(r.randf_range(-11, 11), r.randf_range(-11, 11))
	if _longe_de(c, d) <= 8.5: return
	var pesos: Dictionary = TEMAS[id]; var tema: String = pesos.keys()[r.rand_weighted(PackedFloat32Array(pesos.values()))]
	var pl: Dictionary = PLANTAS[id]; var giro := r.randf() * TAU
	var em := func(ang: float, dist: float) -> Vector2: return c + Vector2.from_angle(giro + ang) * dist
	var planta := func(t: String, p: Vector2) -> void: d.plantar.append([t, p, r.randi() % 1000])
	var enfeite := func(t: String, p: Vector2, e: float) -> void: d.enfeitar.append([t, p, e])
	match tema:
		"mata":
			for i in 7: planta.call(pl.arvore, em.call(i * 2.4, 3.0 + 1.55 * i))
			enfeite.call("seca", em.call(1.1, 2.0), 1.2)
			for i in 3: planta.call(pl.fungo if i == 0 else pl.flor[i % pl.flor.size()], em.call(3.0 + i, 4.5))
		"clareira":
			for i in 8: planta.call(pl.arvore, em.call(TAU * i / 8.0 + r.randf() * 0.3, 11.0 + r.randf() * 2.0)) if i % 4 != 3 else enfeite.call("pedra", em.call(TAU * i / 8.0, 10.5), 1.3)
			for i in 6: planta.call(pl.flor[i % pl.flor.size()], em.call(i * 1.9, 1.5 + 0.8 * i))
		"pedreira":
			for i in 4: planta.call(pl.minerio[(0 if i < 3 else 1) % pl.minerio.size()], em.call(i * 1.35, 3.6 + i))
			for i in 3: enfeite.call("pedra", em.call(2.0 + i * 1.1, 7.0 + i), 1.5 + 0.3 * i)
			planta.call(pl.minerio[-1], em.call(5.2, 5.0))
		"roda":
			for i in 7: enfeite.call("pedra", em.call(TAU * i / 7.0, 6.2), 1.55 + 0.25 * (i % 2))
			enfeite.call("cristal", c, 1.5)
			for i in 3: planta.call(pl.flor[i % pl.flor.size()], em.call(i * 2.1 + 0.4, 3.2))
		"cogumelal":
			for i in 4: enfeite.call("fungo", em.call(i * 1.7, 1.0 + 2.1 * i), 1.75 - 0.25 * i)
			for i in 3: planta.call(pl.fungo, em.call(i * 2.2 + 0.7, 4.0))
			for i in 2: planta.call(pl.arvore, em.call(3.3 + i * 1.4, 9.5))
		"ruina":
			for i in 4: enfeite.call("ruina", em.call(i * 1.55, 4.2 + 1.3 * (i % 2)), 1.35 + 0.2 * (i % 3))
			enfeite.call("seca", em.call(5.4, 8.0), 1.3); enfeite.call("fungo", em.call(3.9, 7.0), 0.9)
			planta.call(pl.minerio[0], c); planta.call(pl.flor[0], em.call(0.8, 2.4))
		"cristais":
			for i in 4: enfeite.call("cristal", em.call(i * 2.0, 0.8 + 2.4 * i), 1.9 - 0.3 * i)
			planta.call(pl.minerio[0], em.call(1.0, 6.0)); enfeite.call("pedra", em.call(4.2, 6.5), 1.3)
	d.lugares.append([c, tema])
	if (q.x * 3 + q.y * 5) % 6 == 0:
		var b: Array = BICHOS[id]
		d.mobs.append({"id": b[r.randi() % b.size()], "qtd": 3, "centro": [c.x, c.y], "raio": 11})

## Cada lugar ganha uma vereda de terra pisada, em curva, até o vizinho mais perto do centro ou até a estrada.
static func _trilhar(d: Dictionary) -> void:
	for i in d.lugares.size():
		var c: Vector2 = d.lugares[i][0]; var alvo := Vector2.ZERO; var melhor := 999.0
		for e: Array in d.estradas:
			var p := Geometry2D.get_closest_point_to_segment(c, Vector2(e[0], e[1]), Vector2(e[2], e[3]))
			if p.distance_to(c) < melhor: melhor = p.distance_to(c); alvo = p
		for k in d.lugares.size():
			var o: Vector2 = d.lugares[k][0]
			if k != i and o.length() < c.length() - 2.0 and o.distance_to(c) < melhor: melhor = o.distance_to(c); alvo = o
		if melhor > 75.0: continue
		var lado := (alvo - c).orthogonal().normalized() * melhor * 0.16 * (1.0 if i % 2 else -1.0); var ant := c; var n := ceili(melhor / 7.0)
		for k in n:
			var u := (k + 1.0) / n; var p := c.lerp(alvo, u) + lado * sin(u * PI)
			d.veredas.append([ant, p]); ant = p
		d.veredas.append([c, c + Vector2(0.1, 0)])
