class_name Passo
extends Node3D
## Desfiladeiro que liga dois mundos. Chão, paredão e enfeite nascem por pedaços de 16 m, cada um com a
## sua semente; ponte, riacho e arco em ruína são desenhados à mão. A curva em S esconde um mundo do outro.
## Tudo aqui é na conta do próprio passo: começa em (0, 0, 0) e segue para -Z até -comp.

const PEDACO := 16.0
const FILAS := 8                ## fileiras de chão por pedaço
const PONTE := 0.27             ## onde o riacho corta, em fração do caminho
const ARCO := 0.5               ## a fronteira
const CURVA := 13.0
const PE := 36.0                ## do pé de dentro ao pé de fora do paredão
var def := {}
var comp := 80.0
var _r := FastNoiseLite.new()
var _lugares := {}              ## número -> {tipo_prata: [Transform3D]}
var rocha: MeshInstance3D       ## chão e paredão inteiros numa malha só
var _mat: ShaderMaterial
## Tom de cada bioma na pintura do desfiladeiro: [pedra, quanto fica cinza, topo, chão, estrada].
const TOM := {
	"gaia": [Vector3(1.25, 1.22, 1.12), 0.0, Vector3(0.62, 0.52, 0.44), Vector3(0.62, 0.62, 0.52), Vector3(1.0, 0.98, 0.95)],
	"mercurio": [Vector3(1.12, 0.86, 0.76), 0.45, Vector3(0.78, 0.84, 0.92), Vector3(0.92, 0.88, 0.84), Vector3(0.88, 0.86, 0.86)],
	"venus": [Vector3(1.62, 1.22, 1.26), 0.55, Vector3(0.74, 0.70, 0.72), Vector3(0.78, 0.76, 0.76), Vector3(0.92, 0.86, 0.86)]}
const PEDRA_DO_ARCO := {"gaia": ["gaia_pedra_cinza-quente", Color("#b9b09c")], "mercurio": ["mercurio_pedra_marco-gravado", Color("#cfc6c4")], "venus": ["gaia_pedra_cinza-quente", Color("#f0dcd8")]}
const ARVORE := {"gaia": "carvalho", "mercurio": "arvore_prateada", "venus": "murta"}
var _finos: Array[Node3D] = []
var _miudo := true

func montar(d: Dictionary) -> void:
	def = d
	comp = float(d.comp)
	_r.seed = int(d.semente); _r.frequency = 0.11
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://recursos/sombreadores/passo.gdshader")
	_mat.set_shader_parameter("comp", comp)
	_mat.set_shader_parameter("ruido", load("res://recursos/texturas/comum/ruido.png"))
	for k: Array in [["chao", "estrada", "pedra"]]:
		for q: String in k:
			_mat.set_shader_parameter(q + "_a", load(d.pintura.a[q]))
			_mat.set_shader_parameter(q + "_b", load(d.pintura.b[q]))
	for lado: String in ["a", "b"]:
		var tom: Array = TOM[d[lado]]
		for i in 5: _mat.set_shader_parameter(["pedra_tom_", "pedra_cinza_", "topo_tom_", "chao_tom_", "estrada_tom_"][i] + lado, tom[i])
	_ponte()
	_arco()

func quantos() -> int: return int(ceilf(comp / PEDACO)) + 2      ## um a mais em cada ponta, por baixo da terra vizinha

# ---------------------------------------------------------------- forma
## Meio do caminho e meia largura na fração t.
func eixo(t: float) -> float:
	var k := clampf(t, 0.0, 1.0)
	return CURVA * sin(TAU * k) * smoothstep(0.0, 0.18, k) * smoothstep(1.0, 0.82, k)
func meia(t: float) -> float: return 6.6 + 1.1 * _r.get_noise_1d(t * 60.0) + 2.4 * (1.0 - smoothstep(-0.05, 0.12, t)) + 2.4 * smoothstep(0.88, 1.05, t)
func onde(p: Vector2) -> float: return -p.y / comp

func piso(p: Vector2) -> float:
	var t := onde(p)
	var h := _r.get_noise_2d(p.x, p.y) * 0.35 * smoothstep(0.0, 0.08, t) * smoothstep(1.0, 0.92, t)
	return h - 1.15 * (1.0 - smoothstep(1.4, 3.6, absf(t - PONTE) * comp)) - 0.35 * (smoothstep(0.0, -0.02, t) + smoothstep(1.0, 1.02, t))

## Altura em qualquer ponto, paredão incluído.
func altura(p: Vector2) -> float:
	var t := onde(p); var u := absf(p.x - eixo(t)) - meia(t)
	if u <= 0.0: return piso(p)
	return piso(p) + _parede(u, p)

func _parede(u: float, p: Vector2) -> float:
	var t := onde(p)
	var porte := smoothstep(-0.20, 0.10, t) * smoothstep(1.20, 0.90, t)
	var h := 0.0
	for q: Array in [[0.0, 0.0, 1.6, 4.6], [1.6, 4.6, 4.2, 10.0], [4.2, 10.0, 9.5, 17.0], [9.5, 17.0, 17.0, 15.0], [17.0, 15.0, 26.0, 8.0], [26.0, 8.0, 36.0, -5.0]]:
		if u >= q[0]: h = lerpf(q[1], q[3], clampf((u - q[0]) / (q[2] - q[0]), 0.0, 1.0))
	return h * porte * (1.0 + 0.32 * _r.get_noise_2d(p.x * 0.8 + 40.0, p.y * 0.8))

## Segura quem anda dentro do desfiladeiro.
func dentro(p: Vector2, folga := 0.45) -> bool:
	var t := onde(p)
	return t > -0.16 and t < 1.16 and absf(p.x - eixo(t)) <= meia(t) - folga
func segurar(p: Vector2, folga := 0.45) -> Vector2:
	var q := Vector2(p.x, clampf(p.y, -1.15 * comp, 0.15 * comp)); var t := onde(q)
	var m := meia(t) - folga
	return Vector2(clampf(q.x, eixo(t) - m, eixo(t) + m), q.y)

# ---------------------------------------------------------------- pedaços
## O desfiladeiro inteiro, com a tela coberta: rocha numa malha, enfeites em três. Fica até o fim da partida.
func erguer() -> void:
	var tudo_ := [PackedVector3Array(), PackedVector3Array(), PackedColorArray()]
	for i in quantos():
		var q := _erguer(i)
		for k in 3: tudo_[k].append_array(q[k])
		_lugares[i] = _sortear(i, self)
	var arr := []; arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = tudo_[0]; arr[Mesh.ARRAY_NORMAL] = tudo_[1]; arr[Mesh.ARRAY_COLOR] = tudo_[2]
	var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	rocha = MeshInstance3D.new(); rocha.mesh = am; rocha.material_override = _mat; add_child(rocha)
	var corpo := StaticBody3D.new(); var cs := CollisionShape3D.new(); var fo := ConcavePolygonShape3D.new()
	fo.backface_collision = true; fo.set_faces(tudo_[0]); cs.shape = fo; corpo.add_child(cs); add_child(corpo)
	_plantar()

## De longe fica só a rocha: planta, ponte e enfeite entram quando se chega perto.
func miudo(sim: bool) -> void:
	if sim == _miudo: return
	_miudo = sim
	for n in _finos: n.visible = sim

## Vértices, normais e cores de um pedaço.
func _erguer(i: int) -> Array:
	var z0 := (i - 1) * PEDACO
	# O paredão é um morro inteiro: sobe, tem costas e termina debaixo da terra. Encosta que acaba no ar vira faixa.
	var us := [-PE, -26.0, -17.0, -9.5, -4.2, -1.6, 0.0]
	var linhas: Array = []
	for f in FILAS + 1:
		var z := -(z0 + PEDACO * f / FILAS); var t := -z / comp
		var e := eixo(t); var m := meia(t); var linha: Array = []
		for u: float in us: linha.append(Vector2(e - m + u, z))
		for k: float in [-0.62, -0.22, 0.22, 0.62]: linha.append(Vector2(e + m * k, z))
		for q in 7: linha.append(Vector2(e + m - float(us[6 - q]), z))
		linhas.append(linha.map(func(p: Vector2) -> Vector3: return Vector3(p.x, altura(p), p.y)))
	var v := PackedVector3Array(); var no := PackedVector3Array(); var c := PackedColorArray()
	for f in FILAS:
		for k in 17:
			var a: Vector3 = linhas[f][k]; var b: Vector3 = linhas[f][k + 1]; var d: Vector3 = linhas[f + 1][k + 1]; var g: Vector3 = linhas[f + 1][k]
			var chao := k >= 6 and k <= 10
			for tr: Array in [[a, b, d], [a, d, g]]:
				var nm := ((tr[2] - tr[0]) as Vector3).cross(tr[1] - tr[0]).normalized()
				if nm.y < 0.0: nm = -nm; tr = [tr[0], tr[2], tr[1]]
				for q: Vector3 in tr:
					v.append(q); no.append(nm if not chao else (nm + Vector3.UP * 2.0).normalized())
					var t := -q.z / comp
					c.append(Color(0.0 if chao else 1.0, clampf(1.0 - absf(q.x - eixo(t)) / (meia(t) * 0.75), 0.0, 1.0), clampf(-0.2 - q.y, 0.0, 1.0)))
	return [v, no, c]

## O que cresce em cada pedaço: a mesma semente dá sempre o mesmo lugar, venha-se de que lado vier.
func _sortear(i: int, n: Node3D) -> Dictionary:
	var r := RandomNumberGenerator.new(); r.seed = hash([int(def.semente), i])
	var tudo_ := {}
	if i == 0 or i == quantos() - 1: return tudo_
	var z0 := (i - 1) * PEDACO
	for tipo: String in ["pedra", "pedra", "pedra", "cristal", "cristal", "fungo", "fungo", "flor", "flor", "flor", "flor", "flor", "ruina", "seca", "arvore"]:
		if tipo == "ruina" and r.randf() < 0.55: continue
		for tenta in 6:
			var z := -(z0 + r.randf() * PEDACO); var t := -z / comp
			if absf(t - PONTE) * comp < 5.5 or absf(t - ARCO) * comp < 4.0: continue
			var lado := -1.0 if r.randf() < 0.5 else 1.0
			var u := r.randf_range(0.80, 1.0) if tipo != "flor" else r.randf_range(0.45, 0.98)
			var p := Vector2(eixo(t) + lado * meia(t) * u, z)
			var prata := r.randf() < smoothstep(0.25, 0.75, t)      # o bioma muda aos poucos, planta por planta
			var e := r.randf_range(0.75, 1.35)
			var o := Vector3(p.x, altura(p) - 0.05, p.y)
			if tipo == "arvore":
				var a := NoColeta.new(); n.add_child(a); a.position = o
				var bio: String = def.b if prata else def.a; a.montar(ARVORE[bio], r.randi() % 1000, bio)
				_finos.append(a)
				break
			var bioma: String = def.b if prata else def.a
			var ch := "%s_%s" % ["ruina" if tipo == "seca" and bioma == "venus" else tipo, bioma == "mercurio"]
			if not tudo_.has(ch): tudo_[ch] = []
			tudo_[ch].append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * e), o))
			if tipo in ["pedra", "ruina", "seca", "cristal", "fungo"]: Estruturas.parede(n, o + Vector3(0, 0.7, 0), Vector3(0.95, 1.7, 0.95) * e)
			break
	return tudo_

## Tudo assado em três malhas: o que é de pedra em duas metades, a flor (que balança) inteira.
func _plantar() -> void:
	var partes := {}
	for i: int in _lugares:
		for ch: String in _lugares[i]:
			var tipo := ch.get_slice("_", 0); var malha := Enfeites.peca(tipo, ch.ends_with("true"))
			for tr: Transform3D in _lugares[i][ch]:
				var onde_ := "flor" if tipo == "flor" else "ida" if tr.origin.z > -ARCO * comp else "volta"
				if not partes.has(onde_): partes[onde_] = Fundir.new()
				partes[onde_].somar(malha, 0, tr)
	for k: String in partes:
		var mi := MeshInstance3D.new(); mi.mesh = partes[k].pronta(); mi.material_override = Enfeites.tinta("flor" if k == "flor" else "pedra")
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.visible = _miudo
		add_child(mi); _finos.append(mi)

# ---------------------------------------------------------------- desenhado à mão
func _ponte() -> void:
	var z := -PONTE * comp; var x := eixo(PONTE)
	var n := Node3D.new(); n.position = Vector3(x, 0.02, z); add_child(n); _finos.append(n)
	# A ponte acompanha a curva do caminho.
	n.rotation.y = -atan2(eixo(PONTE + 0.02) - eixo(PONTE - 0.02), 0.04 * comp)
	var m := Malha.new(); var mad := Color("#7a5636")
	m.sombras = [[-0.6, 0.4, 0.4]]
	m.tex("gaia_madeira_casa", 0.7)
	for i in 15:
		var k := (i - 7) / 7.0
		m.em(Vector3(0, 0.34 * (1.0 - k * k) + 0.03, k * 4.3), Vector3(-k * 9.0, 2.0 * sin(i * 3.1), 0)).caixa(Vector3(3.5 + 0.18 * sin(i * 2.3), 0.12, 0.56), mad.lightened(0.07 * (i % 3)))
	for s: float in [-1.0, 1.0]:
		for i in 5:
			var k := (i - 2) / 2.0
			m.em(Vector3(1.72 * s, 0.34 * (1.0 - k * k) + 0.45, k * 3.9), Vector3(0, 12 * i, 2 * s)).caixa(Vector3(0.17, 1.15, 0.17), mad.darkened(0.15), 0.9)
			if i < 4: m.em(Vector3(1.72 * s, 0.34 * (1.0 - (k + 0.25) * (k + 0.25)) + 0.86, k * 3.9 + 0.97), Vector3([9.0, 3.0, -3.0, -9.0][i], 0, 0)).caixa(Vector3(0.10, 0.11, 2.05), mad)
		m.tex("gaia_pedra_cinza-quente", 0.6)
		for k: float in [-1.0, 1.0]: m.em(Vector3(1.9 * s, 0.1, 4.4 * k), Vector3(0, 20 * k, 0)).caixa(Vector3(0.75, 1.3, 0.75), Color("#9a968c"), 0.82)
		m.tex("gaia_madeira_casa", 0.7)
	m.no(n)
	var b := StaticBody3D.new(); var c := CollisionShape3D.new(); var f := ConvexPolygonShape3D.new(); var pts := PackedVector3Array()
	for s: float in [-1.75, 1.75]:
		for q: Array in [[-5.0, -0.12], [-2.4, 0.32], [2.4, 0.32], [5.0, -0.12], [-4.0, -0.7], [4.0, -0.7]]: pts.append(Vector3(s, q[1], q[0]))
	f.points = pts; c.shape = f; b.add_child(c); n.add_child(b)
	for s: float in [-1.0, 1.0]: Estruturas.parede(n, Vector3(1.78 * s, 0.7, 0), Vector3(0.16, 1.3, 8.4))
	# Riacho raso que desce do paredão e passa por baixo.
	var ag := MeshInstance3D.new(); var arr := []; arr.resize(Mesh.ARRAY_MAX)
	var v := PackedVector3Array(); var no := PackedVector3Array(); var cor := PackedColorArray(); var mw := meia(PONTE)
	var quadro := func(q: Array, nm: Vector3) -> void:
		for k: int in [0, 1, 2, 0, 2, 3]: v.append(q[k]); no.append(nm); cor.append(Color(0, 0, 0, 0))
	quadro.call([Vector3(x - mw - 1.2, -0.55, z - 3.4), Vector3(x + mw + 1.2, -0.55, z - 3.4), Vector3(x + mw + 1.2, -0.55, z + 3.4), Vector3(x - mw - 1.2, -0.55, z + 3.4)], Vector3.UP)
	var ant := Vector3(x - mw + 0.35, -0.55, z)      # cascata, colada na pedra
	for u: float in [1.3, 2.9, 4.4]:
		var p := Vector2(x - mw - u, z); var a := Vector3(p.x + 0.5, altura(p) + 0.45, z)
		quadro.call([ant + Vector3(0, 0, 0.85), ant - Vector3(0, 0, 0.85), a - Vector3(0, 0, 0.62), a + Vector3(0, 0, 0.62)], Vector3(0.8, 0.6, 0)); ant = a
	arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_NORMAL] = no; arr[Mesh.ARRAY_COLOR] = cor
	var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr); ag.mesh = am
	ag.material_override = Ambiente._mat("riacho"); ag.material_override.set_shader_parameter("ruido", load("res://recursos/texturas/comum/ruido.png"))
	ag.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ag); _finos.append(ag)

## A fronteira: um arco em ruína, metade na pedra quente de um lado, metade na pedra gravada do outro.
func _arco() -> void:
	var z := -ARCO * comp
	var n := Node3D.new(); n.position = Vector3(eixo(ARCO), piso(Vector2(eixo(ARCO), z)), z); add_child(n)
	n.rotation.y = -atan2(eixo(ARCO + 0.02) - eixo(ARCO - 0.02), 0.04 * comp)
	var m := Malha.new(); m.sombras = [[-0.2, 1.4, 0.5]]
	for q: Array in [[-1.0] + PEDRA_DO_ARCO[def.a] + [def.cores[0]], [1.0] + PEDRA_DO_ARCO[def.b] + [def.cores[1]]]:
		var s: float = q[0]; var cor: Color = q[2]
		m.tex(q[1], 0.7)
		m.em(Vector3(3.7 * s, 0.3, 0), Vector3(0, 6 * s, 0)).caixa(Vector3(2.1, 1.0, 2.0), cor.darkened(0.14))
		for k in 4: m.em(Vector3((3.7 - 0.05 * k) * s, 1.4 + k * 1.28, 0.05 * (k % 2)), Vector3(0, (k * 7 - 9) * s, (k - 1) * 1.2)).caixa(Vector3(1.45 - 0.07 * k, 1.26, 1.4 - 0.05 * k), cor.lightened(0.04 * (k % 2)), 0.96)
		m.em(Vector3(3.35 * s, 6.55, 0), Vector3(0, 0, 11 * s)).caixa(Vector3(2.1, 0.9, 1.6), cor, 0.93)
		if s < 0.0: m.em(Vector3(-1.5, 7.05, 0), Vector3(2, 0, -7)).caixa(Vector3(1.9, 0.85, 1.5), cor.darkened(0.06), 0.93)
		else: m.em(Vector3(1.35, 0.38, 1.7), Vector3(18, 34, 9)).caixa(Vector3(1.7, 0.8, 1.3), cor.darkened(0.08), 0.92); Estruturas.parede(n, Vector3(1.35, 0.3, 1.7), Vector3(1.7, 0.9, 1.3), 34.0)
		m.tex()
		m.em(Vector3(3.55 * s, 4.1, 0.80), Vector3(-3, 0, 0)).caixa(Vector3(0.78, 2.1, 0.05), Color(q[3]), 0.86)      # flâmula do lado de lá
		m.em(Vector3(3.55 * s, 4.1, -0.80), Vector3(3, 0, 0)).caixa(Vector3(0.78, 2.1, 0.05), Color(q[3]), 0.86)
		m.brasa().em(Vector3(3.55 * s, 5.55, 0.86)).bola(0.17, 6, 4, Color(q[3]).lightened(0.2)); m.brasa().em(Vector3(3.55 * s, 5.55, -0.86)).bola(0.17, 6, 4, Color(q[3]).lightened(0.2))
		Estruturas.parede(n, Vector3(3.7 * s, 3.0, 0), Vector3(1.7, 6.5, 1.6))
	m.no(n)
