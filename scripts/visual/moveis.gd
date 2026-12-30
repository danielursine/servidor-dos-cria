class_name Moveis
extends RefCounted
## Móveis prontos (Avramania e Fool's Foundry, CC0) pintados com as nossas cores e juntados na malha da construção:
## a casa inteira continua saindo em uma chamada de desenho.

const PASTA := "res://recursos/moveis/"
## O pacote pinta estes de marrom, mas não são tábua: ficam sem a pintura de madeira.
const SEM_TABUA := ["saco", "cesto", "pao", "queijo", "moedas", "almofada", "tapete", "corda", "cortina", "ervas", "livros", "vela", "frasco", "caneca", "balanca"]
static var _lido := {}

static func _forma(nome: String) -> Array:
	if not _lido.has(nome): _lido[nome] = (load(PASTA + nome + ".res") as ArrayMesh).surface_get_arrays(0)
	return _lido[nome]

static func tamanho(nome: String) -> Vector3: return (load(PASTA + nome + ".res") as ArrayMesh).get_aabb().size

## Põe o móvel em pé em pos. madeira e metal: cor que puxa a original (transparente deixa como veio); pano troca a cor de tecido.
static func por(m: Malha, nome: String, pos: Vector3, giro := 0.0, escala := Vector3.ONE, madeira := Color("#8f5f3a"), pano := Color(0, 0, 0, 0), metal := Color("#6a6f7c")) -> void:
	var a := _forma(nome); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]; var c: PackedColorArray = a[Mesh.ARRAY_COLOR]
	m.em(pos, Vector3(0, giro, 0), escala)
	var bn := m.t.basis.inverse().transposed(); var vr := m.varia; m.varia = 0.015
	for i in range(0, v.size(), 3):
		var z := int(c[i].a * 4.0 + 0.5); var k := Color(c[i], 1.0)
		if z == 1 and nome in SEM_TABUA:
			m.tex()
			if nome in ["saco", "cesto", "corda"]: k = _puxar(k, madeira, 0.6)
			elif pano.a > 0.0 and k.s > 0.55: k = _puxar(k, pano, 0.5)
		elif z == 1: k = _puxar(k, madeira, 0.75); m.tex("gaia_madeira_casa", 0.9)
		elif z == 2: k = _puxar(k, metal, 0.8); m.tex()
		else:
			m.tex()
			if pano.a > 0.0 and k.s > 0.30: k = _puxar(k, pano, 0.9)
		var q := m._v.size()
		m.tri(v[i], v[i + 1], v[i + 2], k)
		if m._v.size() == q: continue
		for x in 3: m._n[q + x] = (bn * n[i + x]).normalized()
	m.varia = vr; m.tex().em(Vector3.ZERO)

## Troca o tom e guarda o claro-escuro que o artista pôs.
static func _puxar(de: Color, para: Color, quanto: float) -> Color:
	if para.a == 0.0: return de
	var luz := clampf(de.get_luminance() / 0.36, 0.45, 1.7)
	return de.lerp(Color(minf(para.r * luz, 1.0), minf(para.g * luz, 1.0), minf(para.b * luz, 1.0)), quanto)

## Malha solta, para o que se mexe sozinho (tampa do baú).
static func solto(nome: String, escala := Vector3.ONE, madeira := Color("#8f5f3a"), metal := Color("#6a6f7c")) -> Mesh:
	return Malha.guardada("mv_%s_%s_%s_%s" % [nome, escala, madeira.to_html(), metal.to_html()], func() -> Mesh:
		var m := Malha.new(); por(m, nome, Vector3.ZERO, 0.0, escala, madeira, Color(0, 0, 0, 0), metal); return m.pronta())
