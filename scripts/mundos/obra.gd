class_name Obra
extends RefCounted
## Caixa de peças das construções: parede com vão de verdade, janela, porta, telhado, toldo.
##
## Cada casa são duas malhas: `m` (corpo, sempre visível) e `d` (miudezas, somem de longe).
## A frente é +Z e o chão é y = 0. Medidas em metros; o personagem tem 1,80.

var m := Malha.new()
var d := Malha.new()
var luzes: Array = []         ## [posição, cor, energia dia, energia noite, alcance, fogo, auréola]
var madeira := "gaia_madeira_casa"
var viga := Color("#6b4630")
var folha_porta := Color("#8a5632")
var vidro := cor("#ffbe55")
var oco := false              ## telhado que se vê por dentro (forja): só a casca barra; nas casas fechadas o sótão é maciço
var _agua: Array[PackedVector3Array] = []      ## pedaços convexos do telhado, já na moldura da peça

## Cor lisa de uma peça.
static func cor(hex: String) -> Color: return Color(hex)

func _init() -> void:
	m.varia = 0.02
	d.varia = 0.03

## Move a moldura das duas malhas (ala, andar de cima).
func em(pos := Vector3.ZERO, giro := 0.0) -> Obra:
	m.base = Transform3D(Basis(Vector3.UP, deg_to_rad(giro)), pos)
	d.base = m.base
	return self

## Bloco de quinas chanfradas, apoiado em pos.y.
static func bloco(k: Malha, pos: Vector3, tam: Vector3, c: Color, ch := 0.03, rot := Vector3.ZERO) -> void:
	k.em(pos, rot).prisma([[0.0, tam.x * 0.5, tam.z * 0.5, ch], [tam.y, tam.x * 0.5, tam.z * 0.5, ch]], c)

## Viga entre dois pontos.
static func viga_de(k: Malha, a: Vector3, b: Vector3, esp: float, c: Color, prof := 0.0) -> void:
	var v := b - a
	var y := v.normalized()
	var x := y.cross(Vector3.BACK)
	if x.length_squared() < 0.01: x = Vector3.RIGHT
	x = x.normalized()
	k.t = k.base * Transform3D(Basis(x, y, x.cross(y)), a)
	k.prisma([[0.0, esp * 0.5, (prof if prof > 0.0 else esp) * 0.5, 0.02], [v.length(), esp * 0.5, (prof if prof > 0.0 else esp) * 0.5, 0.02]], c)

## Parede vista de frente, com vãos recortados. pos = meio do pé da parede; giro em graus.
## vaos: [[x do meio, y de baixo, largura, altura], ...]
func parede(pos: Vector3, giro: float, larg: float, alt: float, vaos: Array, c: Color, fundo := 0.16) -> void:
	m.em(pos, Vector3(0, giro, 0))
	var xs := [-larg * 0.5, larg * 0.5]; var ys := [0.0, alt]
	for v: Array in vaos:
		xs.append_array([v[0] - v[2] * 0.5, v[0] + v[2] * 0.5]); ys.append_array([v[1], v[1] + v[3]])
	xs.sort(); ys.sort()
	for i in xs.size() - 1:
		for j in ys.size() - 1:
			var x0: float = xs[i]; var x1: float = xs[i + 1]; var y0: float = ys[j]; var y1: float = ys[j + 1]
			if x1 - x0 < 0.001 or y1 - y0 < 0.001: continue
			var mx := (x0 + x1) * 0.5; var my := (y0 + y1) * 0.5
			var furo := false
			for v: Array in vaos: furo = furo or (absf(mx - v[0]) < v[2] * 0.5 and my > v[1] and my < v[1] + v[3])
			if not furo: m.quad(Vector3(x0, y0, 0), Vector3(x1, y0, 0), Vector3(x1, y1, 0), Vector3(x0, y1, 0), c, Vector3(mx, my, -1))
	for v: Array in vaos:   # a espessura da parede, dentro do vão
		var a := Vector2(v[0] - v[2] * 0.5, v[1]); var b := Vector2(v[0] + v[2] * 0.5, v[1] + v[3])
		var o := Vector3(v[0], v[1] + v[3] * 0.5, -fundo * 0.5)
		for q: Array in [[a.x, a.y, a.x, b.y], [b.x, a.y, b.x, b.y], [a.x, b.y, b.x, b.y], [a.x, a.y, b.x, a.y]]:
			var p0 := Vector3(q[0], q[1], 0); var p1 := Vector3(q[2], q[3], 0); var z := Vector3(0, 0, -fundo)
			var fora := (p0 + p1) * 0.5 * 2.0 - o     # vira para dentro do vão
			m.quad(p0, p1, p1 + z, p0 + z, c.darkened(0.22), Vector3(fora.x, fora.y, -fundo * 0.5))

func _na_parede(pos: Vector3, giro: float, x: float, y: float, z: float) -> Vector3:
	return pos + Vector3(x, y, z).rotated(Vector3.UP, deg_to_rad(giro))

## Janela do vão v numa parede: moldura, vidro aceso em quatro folhas, peitoril e enfeites.
func janela(pos: Vector3, giro: float, v: Array, moldura: Color, flores := false, venez := Color(0, 0, 0, 0), tex := "") -> void:
	var w: float = v[2]; var h: float = v[3]; var r := Vector3(0, giro, 0)
	m.brasa()
	for i in 2:
		for j in 2:
			var c := vidro.lightened(0.18 if (i + j) % 2 == 0 else 0.0).darkened(0.16 * j)
			m.em(_na_parede(pos, giro, v[0] + (i - 0.5) * w * 0.5, v[1] + (j + 0.5) * h * 0.5, -0.13), r).caixa(Vector3(w * 0.5, h * 0.5, 0.02), c)
	luzes.append([m.base * _na_parede(pos, giro, v[0], v[1] + h * 0.5, 0.45), Color("#ffb45a"), 0.0, 0.85, 4.6, 0.0, maxf(w, h) * 2.0])
	m.tex(tex if tex != "" else madeira, 0.6)
	for s: float in [-1.0, 1.0]:
		bloco(m, _na_parede(pos, giro, v[0] + s * (w * 0.5 + 0.05), v[1] - 0.06, 0.0), Vector3(0.12, h + 0.12, 0.14), moldura, 0.025, r)
	m.em(_na_parede(pos, giro, v[0], v[1] + h + 0.07, 0.01), r).caixa(Vector3(w + 0.34, 0.14, 0.18), moldura)
	m.em(_na_parede(pos, giro, v[0], v[1] - 0.05, 0.06), r).caixa(Vector3(w + 0.36, 0.09, 0.28), moldura.lightened(0.08))
	m.em(_na_parede(pos, giro, v[0], v[1] + h * 0.5, -0.09), r).caixa(Vector3(0.055, h, 0.06), moldura)
	m.em(_na_parede(pos, giro, v[0], v[1] + h * 0.52, -0.09), r).caixa(Vector3(w, 0.055, 0.06), moldura)
	if venez.a > 0.0:
		d.tex()
		for s: float in [-1.0, 1.0]:
			var x: float = v[0] + s * (w * 0.75 + 0.13)
			bloco(d, _na_parede(pos, giro, x, v[1], 0.045), Vector3(w * 0.46, h, 0.05), venez, 0.015, r)
			for k in 4: d.em(_na_parede(pos, giro, x, v[1] + h * (0.17 + k * 0.22), 0.078), r + Vector3(-18, 0, 0)).caixa(Vector3(w * 0.34, h * 0.15, 0.02), venez.lightened(0.14))
	if flores:
		d.tex(madeira, 0.5)
		d.em(_na_parede(pos, giro, v[0], v[1] - 0.2, 0.22), r + Vector3(180, 0, 0)).caixa(Vector3(w + 0.2, 0.22, 0.24), viga.lightened(0.15), 0.9)
		d.tex()
		var cores := [cor("#e8433a"), cor("#ffd23c"), cor("#f7f0e0"), cor("#e87bb0")]
		var n := int((w + 0.1) / 0.17)
		for i in n:
			var x: float = v[0] + (i - (n - 1) * 0.5) * 0.17
			d.em(_na_parede(pos, giro, x, v[1] - 0.07, 0.22), Vector3(0, i * 50, 0)).bola(0.12, 6, 3, cor("#4f9a3a").lightened(0.08 * (i % 2)))
			d.em(_na_parede(pos, giro, x + 0.02, v[1] + 0.05 + 0.03 * (i % 2), 0.27)).bola(0.058, 5, 3, cores[i % 4])

## Porta de tábuas com ferragem, no vão v.
func porta(pos: Vector3, giro: float, v: Array, moldura: Color, folha := Color(0, 0, 0, 0), dupla := false) -> void:
	var w: float = v[2]; var h: float = v[3]; var r := Vector3(0, giro, 0)
	var c := folha if folha.a > 0.0 else folha_porta
	var n := int(round(w / 0.21))
	m.tex(madeira, 0.75)
	for i in n:
		var pw := w / n
		m.em(_na_parede(pos, giro, v[0] - w * 0.5 + (i + 0.5) * pw, v[1] + h * 0.5, -0.11), r).caixa(Vector3(pw - 0.012, h, 0.06), c.lightened(0.07 if i % 2 == 0 else 0.0))
	for s: float in [-1.0, 1.0]:
		bloco(m, _na_parede(pos, giro, v[0] + s * (w * 0.5 + 0.07), v[1], 0.01), Vector3(0.16, h, 0.18), moldura, 0.03, r)
	bloco(m, _na_parede(pos, giro, v[0], v[1] + h, 0.02), Vector3(w + 0.46, 0.17, 0.22), moldura, 0.03, r)
	d.tex("comum_metal_ferro", 0.8)
	var ferro := Color("#4a4d58")
	for s: float in ([-1.0, 1.0] if dupla else [-1.0]):
		for y: float in [0.2, 0.78]:
			var comp := w * (0.4 if dupla else 0.72)
			d.em(_na_parede(pos, giro, v[0] + s * (w * 0.5 - comp * 0.5), v[1] + h * y, -0.07), r).caixa(Vector3(comp, 0.075, 0.025), ferro)
			for k in 3: d.em(_na_parede(pos, giro, v[0] + s * (w * 0.5 - comp * (0.14 + k * 0.33)), v[1] + h * y, -0.05), r).bola(0.022, 5, 2, ferro.lightened(0.2))
	d.tex()
	for s: float in ([-1.0, 1.0] if dupla else [1.0]):
		var x: float = v[0] + (s * 0.12 if dupla else w * 0.5 - 0.14)
		d.em(_na_parede(pos, giro, x, v[1] + h * 0.46, -0.045), r + Vector3(90, 0, 0)).cilindro(0.05, 0.045, 0.02, 8, cor("#8a6420"))
		d.em(_na_parede(pos, giro, x, v[1] + h * 0.46, -0.0)).bola(0.042, 7, 4, cor("#e0b040"))

## Lampião de parede, aceso.
func lampiao(p: Vector3, giro := 0.0) -> void:
	var f := Vector3(0, 0, 1).rotated(Vector3.UP, deg_to_rad(giro))
	d.tex()
	d.em(p + f * 0.09 + Vector3.UP * 0.2, Vector3(0, giro, 0)).caixa(Vector3(0.03, 0.03, 0.2), cor("#2c2e38"))
	d.em(p + f * 0.18 + Vector3.UP * 0.1).cilindro(0.09, 0.02, 0.09, 6, cor("#2c2e38"))
	d.em(p + f * 0.18 - Vector3.UP * 0.13).cilindro(0.055, 0.075, 0.03, 6, cor("#2c2e38"))
	luzes.append([d.base * (p + f * 0.26), Color("#ffae50"), 0.0, 1.0, 5.0, 0.4, 1.0])
	d.brasa().em(p + f * 0.18 - Vector3.UP * 0.1).cilindro(0.05, 0.07, 0.2, 6, cor("#ffc860"))
	d.tex()

## Telhado de duas águas com espessura, beiral e cumeeira ao longo de X.
## w, prof: medidas da parede; y: topo da parede; alt: altura da cumeeira acima dela.
func duas_aguas(w: float, prof: float, y: float, alt: float, tex: String, c: Color, borda: Color, bx := 0.45, bz := 0.55, cumeeira := Color(0, 0, 0, 0), forro := "gaia_madeira_casa") -> void:
	var p := alt / (prof * 0.5)
	var e := 0.16
	var lx := w * 0.5 + bx; var lz := prof * 0.5 + bz
	var baixo := y - p * bz
	var up := Vector3(0, e * sqrt(1.0 + p * p), 0)
	var o := Vector3(0, y, 0)
	for s: float in [-1.0, 1.0]:
		var a := Vector3(-lx, baixo, lz * s); var b := Vector3(lx, baixo, lz * s)
		var f := Vector3(lx, y + alt, 0); var g := Vector3(-lx, y + alt, 0)
		m.em(Vector3.ZERO).tex(tex, 0.75)
		m.quad(a + up, b + up, f + up, g + up, c.lightened(0.04 if s > 0 else 0.0), o)
		m.tex(forro, 0.7)
		m.quad(a, b, f, g, viga.lightened(0.05), Vector3(0, y + alt * 3.0, lz * s))
		m.tex()
		m.quad(a, b, b + up, a + up, borda, Vector3(0, baixo, 0))
		# Tábua que fecha a empena, um pouco à frente das telhas.
		m.tex(forro, 0.7)
		for q: float in [-1.0, 1.0]:
			viga_de(m, Vector3(lx * q, baixo - 0.05, (lz + 0.03) * s), Vector3(lx * q, y + alt + up.y * 0.8, 0), 0.24, viga, 0.09)
		laje([a, b, f, g], up)
	if not oco: _agua.append(m.base * PackedVector3Array([Vector3(-w * 0.5, y, -prof * 0.5), Vector3(w * 0.5, y, -prof * 0.5), Vector3(w * 0.5, y, prof * 0.5), Vector3(-w * 0.5, y, prof * 0.5), Vector3(-w * 0.5, y + alt, 0), Vector3(w * 0.5, y + alt, 0)]))
	# Cumeeira: canudos de barro, um depois do outro.
	m.tex()
	var cc := cumeeira if cumeeira.a > 0.0 else borda.lightened(0.1)
	var n := maxi(3, int(round(lx * 2.0 / 0.55)))
	for i in n:
		var x := -lx + (i + 0.5) * lx * 2.0 / n
		m.em(Vector3(x - lx / n * 1.06, y + alt + up.y * 0.72, 0), Vector3(0, 0, -90)).cilindro(0.15, 0.125, lx * 2.12 / n, 7, cc.lightened(0.10 * (i % 2)))

## Água do telhado que barra o corpo: segue a inclinação pintada, para andar, pular e deslizar em cima.
func laje(cantos: Array, grossura: Vector3) -> void:
	var p := PackedVector3Array()
	for c: Vector3 in cantos: p.append(m.base * c); p.append(m.base * (c + grossura))
	_agua.append(p)

## Bloco de pé que barra (chaminé).
func pilar(p: Vector3, tam: Vector3) -> void:
	var c: Array = []
	for x: float in [-0.5, 0.5]: for z: float in [-0.5, 0.5]: c.append(p + Vector3(x * tam.x, 0, z * tam.z))
	laje(c, Vector3(0, tam.y, 0))

## Empena triangular que fecha a parede até a cumeeira. lado: -1 ou 1 em X.
func empena(w: float, prof: float, y: float, alt: float, lado: float, tex: String, c: Color) -> void:
	m.em(Vector3.ZERO).tex(tex)
	var x := w * 0.5 * lado
	m.tri(Vector3(x, y, -prof * 0.5), Vector3(x, y, prof * 0.5), Vector3(x, y + alt, 0), c, Vector3(0, y + alt * 0.3, 0))

## Telhado de quatro águas com cumeeira curta em X.
func quatro_aguas(w: float, prof: float, y: float, alt: float, tex: String, c: Color, borda: Color, b := 0.5) -> void:
	var lx := w * 0.5 + b; var lz := prof * 0.5 + b
	var k := maxf(lx - lz, 0.0)
	var e := Vector3(0, 0.16, 0)
	var p := [Vector3(-lx, y, -lz), Vector3(lx, y, -lz), Vector3(lx, y, lz), Vector3(-lx, y, lz)]
	var g := Vector3(-k, y + alt, 0); var f := Vector3(k, y + alt, 0)
	var o := Vector3(0, y, 0)
	_agua.append(m.base * PackedVector3Array(p + [p[0] + e, p[1] + e, p[2] + e, p[3] + e, g + e, f + e]))
	m.em(Vector3.ZERO).tex(tex, 0.6)
	m.quad(p[3] + e, p[2] + e, f + e, g + e, c, o); m.quad(p[1] + e, p[0] + e, g + e, f + e, c, o)
	m.tri(p[2] + e, p[1] + e, f + e, c.darkened(0.04), o); m.tri(p[0] + e, p[3] + e, g + e, c.darkened(0.04), o)
	m.tex()
	m.quad(p[0], p[1], p[2], p[3], borda.darkened(0.35), o + Vector3.UP)
	for i in 4: m.quad(p[i], p[(i + 1) % 4], p[(i + 1) % 4] + e, p[i] + e, borda, o)
	for q: Array in [[p[0], g], [p[3], g], [p[1], f], [p[2], f]]: viga_de(m, q[0] + e, q[1] + e, 0.14, borda.lightened(0.12))
	if k > 0.05: viga_de(m, g + e, f + e, 0.16, borda.lightened(0.12))

## Toldo listrado que nasce na parede (z = 0) e cai para a frente.
func toldo(pos: Vector3, giro: float, larg: float, prof: float, queda: float, c1: Color, c2: Color, k: Malha = null) -> void:
	k = k if k else m
	k.em(pos, Vector3(0, giro, 0)).tex()
	var n := int(round(larg / 0.36)); n += 1 - n % 2
	for i in n:
		var x0 := -larg * 0.5 + larg * i / n; var x1 := x0 + larg / n
		var c := c1 if i % 2 == 0 else c2
		k.pano2(Vector3(x0, 0, 0), Vector3(x1, 0, 0), Vector3(x1, -queda, prof), Vector3(x0, -queda, prof), c)
		# Barra recortada em língua.
		var xm := (x0 + x1) * 0.5
		k.pano2(Vector3(x0, -queda, prof), Vector3(x1, -queda, prof), Vector3(x1, -queda - 0.14, prof), Vector3(x0, -queda - 0.14, prof), c)
		k.pano2(Vector3(x0, -queda - 0.14, prof), Vector3(x1, -queda - 0.14, prof), Vector3(xm + 0.05, -queda - 0.24, prof), Vector3(xm - 0.05, -queda - 0.24, prof), c)

## Chaminé de pedra com coroa e boca escura. Devolve onde nasce a fumaça.
func chamine(p: Vector3, alt: float, lado := 0.8, tex := "gaia_pedra_cinza-quente", c := Color("#9a8f84")) -> Vector3:
	m.tex(tex, 0.6)
	bloco(m, p, Vector3(lado, alt, lado * 0.85), c, 0.04)
	pilar(p, Vector3(lado, alt + 0.36, lado * 0.85))
	bloco(m, p + Vector3.UP * alt, Vector3(lado + 0.2, 0.16, lado * 0.85 + 0.2), c.lightened(0.12), 0.05)
	bloco(m, p + Vector3.UP * (alt + 0.16), Vector3(lado * 0.72, 0.2, lado * 0.6), c, 0.04)
	m.tex().em(p + Vector3.UP * (alt + 0.365)).caixa(Vector3(lado * 0.5, 0.01, lado * 0.4), cor("#1a1412"))
	return m.base * (p + Vector3.UP * (alt + 0.4))

## Entrega as malhas ao nó. A de miudezas some a 42 m e não projeta sombra.
func erguer(n: Node3D) -> void:
	Estruturas.barrar_camera_de(m.no(n))
	if not _agua.is_empty():
		var corpo := StaticBody3D.new(); corpo.add_to_group("telhado")
		for p in _agua:
			var fo := ConvexPolygonShape3D.new(); fo.points = p
			var cs := CollisionShape3D.new(); cs.shape = fo; corpo.add_child(cs)
		n.add_child(corpo)
	var mi := d.no(n)
	mi.visibility_range_end = 30.0
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for l: Array in luzes: Jogo.mundo.ambiente.acender(n, l[0], l[1], l[2], l[3], l[4], l[5], l[6])

static func fumaca(n: Node3D, p: Vector3, c := Color("#d8d2ca")) -> void:
	Jogo.mundo.ambiente.fumegar(n, p, c)
