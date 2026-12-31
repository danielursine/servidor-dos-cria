class_name Chao
extends RefCounted
## O chão do bioma: malha do terreno, mapa pintado (estrada, terra gasta, líquido, sombra) e relva.
##
## Mundo registra o que encosta no chão com sombra_*() e gasta() e chama pronto() no fim.
## Medidas em metros; o mapa tem N x N pontos sobre o mundo inteiro.

const N := 896
const FATIAS := 4             ## o terreno em 4x4 pedaços: o que está atrás da câmera não é desenhado
enum { ESTRADA, GASTO, LIQUIDO, SOMBRA }

var mundo: Mundo
var px := 1.0
var mapa := PackedByteArray()
var material := ShaderMaterial.new()
var relva: Array[MultiMeshInstance3D] = []

func _init(m: Mundo) -> void:
	mundo = m
	px = N / m.tam
	mapa.resize(N * N * 4)

# ---------------------------------------------------------------- terreno
## Um pedaço do terreno, com malha e colisão próprias: cada um é uma etapa do carregamento.
func malhar(alt: PackedFloat32Array, cel: int, fi: int, fj: int) -> void:
	var passo := mundo.tam / cel
	var w := cel + 1
	var corpo := StaticBody3D.new()
	mundo.add_child(corpo)
	var faces := PackedVector3Array()
	var n := cel / FATIAS
	var v := PackedVector3Array(); var no := PackedVector3Array(); var ix := PackedInt32Array()
	for j in n + 1:
		for i in n + 1:
			var x := fi * n + i; var y := fj * n + j
			v.append(Vector3(x * passo - mundo.tam * 0.5, alt[y * w + x], y * passo - mundo.tam * 0.5))
			var dx := alt[y * w + mini(x + 1, cel)] - alt[y * w + maxi(x - 1, 0)]
			var dz := alt[mini(y + 1, cel) * w + x] - alt[maxi(y - 1, 0) * w + x]
			no.append(Vector3(-dx, passo * 2.0, -dz).normalized())
	for j in n:
		for i in n:
			var a := j * (n + 1) + i
			for k: int in [a, a + 1, a + n + 2, a, a + n + 2, a + n + 1]:
				ix.append(k)
				faces.append(v[k])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_NORMAL] = no; arr[Mesh.ARRAY_INDEX] = ix
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi := MeshInstance3D.new()
	mi.mesh = am
	mi.material_override = material
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mundo.add_child(mi)
	var cs := CollisionShape3D.new()
	var forma := ConcavePolygonShape3D.new()
	forma.set_faces(faces)
	cs.shape = forma
	corpo.add_child(cs)

## A terra que continua para lá do mapa: sai da beira na mesma cor e vai subindo em morro baixo, com mata por
## cima (Bosque). É o que se vê entre o último passo do jogador e as camadas do fundo. Sem colisão.
const FILEIRAS := [0.984, 1.05, 1.13, 1.23, 1.36, 1.52]
func arredor() -> void:
	const LADO := 40
	var s := mundo.tam * 0.5; var pts: Array = []; var viz: int = Jogo.terra.lado_vizinho(mundo.id) if Jogo.terra else 0
	for f in FILEIRAS.size():
		var linha: Array[Vector3] = []
		for i in LADO * 4:
			var u := (i % LADO) / float(LADO) * 2.0 - 1.0
			var d: Vector2 = [Vector2(u, -1), Vector2(1, u), Vector2(-u, 1), Vector2(-1, -u)][i / LADO]
			var p: Vector2 = d * s * float(FILEIRAS[f])
			if viz != 0: p.y = clampf(p.y, -s - 38.0, INF) if viz < 0 else clampf(p.y, -INF, s + 38.0)
			var h := longe_daqui(p)
			if f == 0: h -= 0.35       # a primeira fileira passa por baixo da beira: não fica fresta
			linha.append(Vector3(p.x, h, p.y))
		pts.append(linha)
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for f in FILEIRAS.size():
		for p: Vector3 in pts[f]: st.add_vertex(p)
	var n := LADO * 4
	for f in FILEIRAS.size() - 1:
		for i in n:
			var k := (i + 1) % n
			for t: Array in [[f * n + i, (f + 1) * n + k, f * n + k], [f * n + i, (f + 1) * n + i, (f + 1) * n + k]]:
				var no_caminho := false
				for q: int in t:
					var p: Vector3 = pts[q / n][q % n]
					if Jogo.terra and Jogo.terra.ombro(mundo.id, Vector2(p.x, p.z)).y < 5.0: no_caminho = true
				if not no_caminho: for q: int in t: st.add_index(q)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit(); mi.material_override = material
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mundo.add_child(mi)

## Altura da terra de fora do mapa. Emenda na beira e, perto do desfiladeiro, encosta nas costas do paredão.
func longe_daqui(p: Vector2) -> float:
	var s := mundo.tam * 0.5; var fora := maxf(absf(p.x), absf(p.y)) / s
	if fora <= 1.0: return mundo._altura(p.x, p.y)
	var beira := p / fora; var base := mundo._altura(beira.x, beira.y)
	var k := smoothstep(1.0, 1.5, fora)
	var morro := 1.5 + 13.0 * smoothstep(0.30, 0.80, mundo._ruido.get_noise_2d(p.x * 0.55 + 300.0, p.y * 0.55) * 0.5 + 0.5)
	var h := lerpf(base, morro, k)
	if Jogo.terra:
		var o: Vector2 = Jogo.terra.ombro(mundo.id, p)
		if o.y > 9.0 and o.y < 70.0: h = maxf(h, minf(13.0, maxf(o.x, 13.0)) * (1.0 - smoothstep(26.0, 70.0, o.y)))
	return h

# ---------------------------------------------------------------- mapa
func _pintar(canal: int, q: Rect2, quanto: Callable) -> void:
	var meio := Vector2.ONE * mundo.tam * 0.5
	var a := Vector2i(((q.position + meio) * px).floor()).clampi(0, N - 1)
	var b := Vector2i(((q.end + meio) * px).ceil()).clampi(0, N - 1)
	for y in range(a.y, b.y + 1):
		for x in range(a.x, b.x + 1):
			var k: float = quanto.call(Vector2(x + 0.5, y + 0.5) / px - meio)
			if k <= 0.0: continue
			var i := (y * N + x) * 4 + canal
			mapa[i] = maxi(mapa[i], int(minf(k, 1.0) * 255.0))

## Faixa cuja borda vale 0,5; "macio" é quantos metros vão de 0,5 a 0.
func faixa(canal: int, a: Vector2, b: Vector2, raio: float, macio := 1.5) -> void:
	_pintar(canal, Rect2(a, Vector2.ZERO).expand(b).grow(raio + macio), func(p: Vector2) -> float: return 0.5 + (raio - Mundo._dist_seg(p, a, b)) / macio * 0.5)

## Terra gasta: cheia no meio, some até a beirada.
func gasta(a: Vector2, b: Vector2, raio: float, forca := 1.0) -> void:
	_pintar(GASTO, Rect2(a, Vector2.ZERO).expand(b).grow(raio), func(p: Vector2) -> float: return forca * (1.0 - smoothstep(raio * 0.25, raio, Mundo._dist_seg(p, a, b))))

func sombra(c: Vector2, raio: float, forca := 0.8) -> void:
	_pintar(SOMBRA, Rect2(c, Vector2.ZERO).grow(raio), func(p: Vector2) -> float: return forca * (1.0 - smoothstep(raio * 0.2, raio, p.distance_to(c))))

## Sombra de contato de uma construção: a caixa dela no chão, virada como ela está.
func sombra_caixa(n: Node3D, caixa: AABB, forca := 0.9, macio := 1.3) -> void:
	var gt := Transform3D(n.global_basis, mundo.daqui(n.global_position))
	var inv := gt.affine_inverse()
	var meio := Vector2(caixa.get_center().x, caixa.get_center().z)
	var metade := Vector2(caixa.size.x, caixa.size.z) * 0.5
	var c3 := gt * caixa.get_center()
	_pintar(SOMBRA, Rect2(Vector2(c3.x, c3.z), Vector2.ZERO).grow(metade.length() + macio), func(p: Vector2) -> float:
		var l := inv * Vector3(p.x, 0, p.y)
		var d := (Vector2(l.x, l.z) - meio).abs() - metade
		var fora := d.max(Vector2.ZERO).length() + minf(maxf(d.x, d.y), 0.0)
		return forca * (1.0 - smoothstep(-0.5, macio, fora)))

# ---------------------------------------------------------------- acabamento
func pronto() -> void:
	var def := mundo.def
	var pt: Dictionary = def.pintura
	var im := Image.create_from_data(N, N, false, Image.FORMAT_RGBA8, mapa)
	var tex := ImageTexture.create_from_image(im)
	var w := Mundo.CEL + 1
	var alt := ImageTexture.create_from_image(Image.create_from_data(w, w, false, Image.FORMAT_RF, mundo._alt.to_byte_array()))
	var prata: bool = mundo.id == "mercurio"
	var ruido: Texture2D = load("res://recursos/texturas/comum/ruido.png")
	material.shader = load("res://recursos/sombreadores/chao.gdshader")
	for k: String in ["base", "variacao", "estrada"]:
		if pt.has(k): material.set_shader_parameter(k, load("res://recursos/texturas/%s/%s.png" % [mundo.id, pt[k]]))
	material.set_shader_parameter("marmore", 1.0 if mundo.id == "venus" else 0.0)
	material.set_shader_parameter("relevo", load("res://recursos/texturas/comum/chao_relevo.webp"))
	for k: String in ["media_base", "media_estrada", "terra"]: material.set_shader_parameter(k, Color(pt[k]))
	var mats: Array[ShaderMaterial] = [material]
	# Relva e miudezas: duas grades que andam com a câmera.
	for g: Array in [[_folhas(), 53, 22.0, true], [_miudezas(), 16, 17.0, false]]:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = g[0]
		mm.instance_count = g[1] * g[1]
		for i in mm.instance_count:
			mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3((i % g[1] + 0.5) / g[1] - 0.5, 0, (i / g[1] + 0.5) / g[1] - 0.5) * g[2]))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.custom_aabb = AABB(Vector3.ONE * -300, Vector3.ONE * 600)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mt := ShaderMaterial.new()
		mt.shader = load("res://recursos/sombreadores/relva.gdshader")
		mt.set_shader_parameter("alturas", alt)
		mt.set_shader_parameter("cel", float(Mundo.CEL))
		mt.set_shader_parameter("lado", g[2])
		mt.set_shader_parameter("grama", g[3])
		mt.set_shader_parameter("porte", 0.8 if prata and g[3] else 1.0)
		for k: String in ["petala_a", "petala_b", "folha", "pedra"]: mt.set_shader_parameter(k, Color(pt[k]))
		mi.material_override = mt
		mats.append(mt)
		mundo.add_child(mi)
		relva.append(mi)
	for mt in mats:
		mt.set_shader_parameter("mapa", tex)
		mt.set_shader_parameter("ruido", ruido)
		mt.set_shader_parameter("tamanho", mundo.tam)
		mt.set_shader_parameter("prata", prata)
		for k: String in ["viva", "seca", "funda"]: mt.set_shader_parameter(k, Color(pt[k]))
	mapa = PackedByteArray()

## Qualidade: 0 leve, 1 média, 2 alta.
func detalhe(q: int) -> void:
	for mi in relva:
		mi.visible = q > 0 or mi == relva[0]
		mi.multimesh.visible_instance_count = -1
		mi.material_override.set_shader_parameter("densidade", [0.35, 0.75, 1.0][q])

## Piso de casa: dentro desta caixa (meio x z, metade x z) não nasce nada.
func piso(q: Vector4) -> void:
	for mi in relva: mi.material_override.set_shader_parameter("piso", q)

## Leva a relva para a frente da câmera, onde ela é vista.
func seguir(cam: Camera3D) -> void:
	var f := -cam.global_basis.z
	var c := Vector2(cam.global_position.x, cam.global_position.z) + Vector2(f.x, f.z).normalized() * 9.5
	for mi in relva: mi.material_override.set_shader_parameter("centro", c)

static func _malha(v: PackedVector3Array, c: PackedColorArray) -> ArrayMesh:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_COLOR] = c
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m

## Um tufo: quatro folhas de um triângulo, abertas em leque.
static func _folhas() -> Mesh:
	var v := PackedVector3Array(); var c := PackedColorArray()
	for i in 4:
		var a := i * 2.4
		var pe := Vector3(cos(a), 0, sin(a)) * (0.05 + 0.03 * i)
		var l := Vector3(-sin(a), 0, cos(a)) * 0.027
		v.append_array([pe - l, pe + l, pe * 2.6 + Vector3.UP * (0.29 - i * 0.035)])
		c.append_array([Color(0, 0, 0), Color(0, 0, 0), Color(1, 1, 1)])
	return _malha(v, c)

## Flor, folha caída e pedrinha na mesma malha: o sombreador mostra só a que saiu no sorteio.
static func _miudezas() -> Mesh:
	var v := PackedVector3Array(); var c := PackedColorArray()
	var flor := 0.2; var fo := 0.5; var pe := 0.8
	for q: Array in [[Vector3.ZERO, 0.30], [Vector3(0.13, 0, 0.07), 0.22], [Vector3(-0.08, 0, 0.13), 0.25]]:
		var o: Vector3 = q[0]; var h: float = q[1]
		v.append_array([o + Vector3(-0.012, 0, 0), o + Vector3(0.012, 0, 0), o + Vector3.UP * h])
		for i in 3: c.append(Color(0, 0, 0, flor))
		for i in 5:
			var a := TAU * i / 5
			var r := Vector3(cos(a), 0.25, sin(a)) * 0.062; var s := Vector3(-sin(a), 0, cos(a)) * 0.034
			v.append_array([o + Vector3.UP * h, o + Vector3.UP * h + r - s, o + Vector3.UP * h + r + s])
			for k in 3: c.append(Color(0.5, 0.5, 0.5, flor))
		var m := o + Vector3.UP * (h + 0.012)
		v.append_array([m + Vector3(-0.024, 0, -0.014), m + Vector3(0.024, 0, -0.014), m + Vector3(0, 0, 0.028)])
		for k in 3: c.append(Color(1, 1, 1, flor))
	for o: Vector3 in [Vector3.ZERO, Vector3(0.3, 0, 0.16)]:
		v.append_array([o + Vector3(-0.09, 0.02, 0), o + Vector3(0, 0.035, 0.04), o + Vector3(0.09, 0.03, 0), o + Vector3(-0.09, 0.02, 0), o + Vector3(0.09, 0.03, 0), o + Vector3(0, 0.018, -0.045)])
		for k in 6: c.append(Color(0.5, 0.5, 0.5, fo))
	for o: Array in [[Vector3.ZERO, 0.11], [Vector3(0.24, 0, 0.12), 0.06]]:
		for i in 5:
			var a := TAU * i / 5; var b := TAU * (i + 1) / 5
			var r: float = o[1]
			var p0: Vector3 = o[0] + Vector3(cos(a) * r, -0.01, sin(a) * r * 0.8); var p1: Vector3 = o[0] + Vector3(cos(b) * r, -0.01, sin(b) * r * 0.8)
			v.append_array([p0, p1, o[0] + Vector3(0.02, r * 0.75, 0.01)])
			for k in 3: c.append(Color(0.75 + 0.35 * cos(a - 0.8), 0.5, 0.5, pe))
	return _malha(v, c)
