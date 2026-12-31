class_name Agua
extends MeshInstance3D
## Água funda: lago e rio com leito de verdade. dados/mundos.json, "aguas":
##   {"nivel": altura da lâmina, "trechos": [[x, z, x2, z2, raio, fundo], ...], "fundo": [[planta, x, z], ...], "trapiches": [[x, z, x2, z2]]}
## O leito é o próprio terreno, cavado por cavar(). Aqui só se faz a lâmina: uma malha, uma chamada.
## Mercúrio líquido não é isto: ele continua em pocas/riachos, queima e não deixa nadar.

const FORA := -1000.0          ## "aqui não há água"
const FUNDA := 1.25            ## a partir daqui não dá pé

## Distância até a margem: negativa dentro da água.
static func margem(def: Dictionary, p: Vector2) -> float:
	var m := 999.0
	for a: Dictionary in def.get("aguas", []):
		for t: Array in a.trechos: m = minf(m, Mundo._dist_seg(p, Vector2(t[0], t[1]), Vector2(t[2], t[3])) - float(t[4]))
	return m

## O chão já com o leito: a terra se deita na beira e desce até o fundo.
static func cavar(def: Dictionary, p: Vector2, h: float) -> float:
	if not def.has("aguas"): return h
	var m := 999.0; var leito := 0.0
	for a: Dictionary in def.aguas:
		for t: Array in a.trechos:
			var d := Mundo._dist_seg(p, Vector2(t[0], t[1]), Vector2(t[2], t[3])) - float(t[4])
			m = minf(m, d)
			if d < 0.0: leito = minf(leito, -float(t[5]) * smoothstep(0.0, minf(float(t[4]) * 0.85, 11.0), -d))
	return h * smoothstep(0.0, 13.0, m) + leito

static func nivel(def: Dictionary, p: Vector2) -> float:
	for a: Dictionary in def.get("aguas", []):
		for t: Array in a.trechos:
			if Mundo._dist_seg(p, Vector2(t[0], t[1]), Vector2(t[2], t[3])) < float(t[4]): return float(a.nivel)
	return FORA

static func etapas(m: Mundo) -> Array[Callable]:
	var e: Array[Callable] = []
	for a: Dictionary in m.def.get("aguas", []):
		e.append(func() -> void: var n := Agua.new(); m.add_child(n); n._lamina(m, a))
		for t: Array in a.get("trapiches", []): e.append(_trapiche.bind(m, t, float(a.nivel)))
		for q: Array in a.get("fundo", []): e.append(func() -> void: m._fincar(q[0], Vector2(q[1], q[2]), int(q[1] * 7.0)))
	return e

## Mapa pintado: o leito conta como líquido (relva não nasce, o mapa pequeno mostra) e a beira é barro.
static func pintar(m: Mundo) -> Array[Callable]:
	var e: Array[Callable] = []
	for a: Dictionary in m.def.get("aguas", []):
		for t: Array in a.trechos:
			var p := Vector2(t[0], t[1]); var q := Vector2(t[2], t[3]); var n := maxi(1, ceili(p.distance_to(q) / 30.0))
			for i in n:
				var u := p.lerp(q, float(i) / n); var v := p.lerp(q, (i + 1.0) / n)
				e.append(func() -> void: m.chao.faixa(Chao.LIQUIDO, u, v, float(t[4]) - 1.0, 1.0); m.chao.gasta(u, v, float(t[4]) + 3.0, 0.9))
	return e

const PASSO := 1.4
func _lamina(m: Mundo, a: Dictionary) -> void:
	var q := Rect2(a.trechos[0][0], a.trechos[0][1], 0, 0)
	for t: Array in a.trechos: q = q.merge(Rect2(t[0], t[1], 0, 0).expand(Vector2(t[2], t[3])).grow(float(t[4]) + PASSO))
	var y := float(a.nivel); var nx := ceili(q.size.x / PASSO); var nz := ceili(q.size.y / PASSO)
	var ix := {}; var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ponto := func(i: int, j: int) -> int:
		var k := j * (nx + 1) + i
		if not ix.has(k):
			ix[k] = ix.size()
			var p := q.position + Vector2(i, j) * PASSO
			st.set_color(Color(clampf((y - m._altura(p.x, p.y)) / 4.0, 0.0, 1.0), 0, 0)); st.set_normal(Vector3.UP); st.add_vertex(Vector3(p.x, y, p.y))
		return ix[k]
	for j in nz: for i in nx:
		var c := q.position + Vector2(i + 0.5, j + 0.5) * PASSO
		var perto := false
		for t: Array in a.trechos: perto = perto or Mundo._dist_seg(c, Vector2(t[0], t[1]), Vector2(t[2], t[3])) < float(t[4]) + PASSO * 0.5
		if not perto or y < m._altura(c.x, c.y) - 1.2: continue
		var k := [ponto.call(i, j), ponto.call(i + 1, j), ponto.call(i + 1, j + 1), ponto.call(i, j + 1)]
		for v: int in [0, 1, 2, 0, 2, 3]: st.add_index(k[v])
	mesh = st.commit()
	material_override = Ambiente._mat("agua")
	material_override.set_shader_parameter("ruido", load("res://recursos/texturas/comum/ruido.png"))
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## Trapiche de tábua: dá para correr, saltar na parte funda e subir de volta com um pulo.
static func _trapiche(m: Mundo, t: Array, y: float) -> void:
	var a := Vector2(t[0], t[1]); var b := Vector2(t[2], t[3]); var u := (b - a).normalized(); var comp := a.distance_to(b)
	var n := Node3D.new(); m.add_child(n)
	n.position = Vector3(a.x, y + 0.62, a.y); n.rotation.y = atan2(-u.x, -u.y)
	var k := Malha.new(); var tabuas := int(comp / 0.42)
	k.tex("gaia_madeira_casa", 0.7)
	for i in tabuas:
		k.em(Vector3(0.05 * sin(i * 3.1), 0.012 * sin(i * 5.3), -0.21 - i * 0.42), Vector3(0, 2.0 * sin(i * 2.3), 0)).caixa(Vector3(1.9, 0.09, 0.37), Color("#8a6a48").darkened(0.16 * absf(sin(i * 1.7))))
	for i in 3: for lado: float in [-0.92, 0.92]:
		k.em(Vector3(lado, -1.9, -0.6 - i * (comp - 0.9) / 2.0), Vector3.ZERO).cilindro(0.10, 0.085, 2.5 if i < 2 else 2.9, 7, Color("#5d4531"))
	var mi := k.no(n); mi.visibility_range_end = 90.0
	Estruturas.parede(n, Vector3(0, -0.02, -comp * 0.5), Vector3(1.9, 0.14, comp))
