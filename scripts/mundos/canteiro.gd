class_name Canteiro
extends Node3D
## Planta, pedra, árvore e enfeite do mesmo feitio numa chamada só. Só entra o que está perto e na frente
## da câmera; o que está logo ao lado fica, porque a sombra dele cai na tela.
## O que foi mexido (golpe, colheita, rebrota) sai daqui e é desenhado sozinho até sossegar.

const PASSO := 0.35
const FOLGA := 3.0     ## quanto se corre entre duas contas: sobra um pouco para nada piscar
const VOLTA := 9.0     ## em volta do olho entra tudo, até o que está atrás
const LONGE := 20.0    ## daqui para lá a pedra é a simples
var _grupos := {}      ## malha -> [MultiMeshInstance3D, nós]
var _campos: Array = []
const CELA := 28.0     ## o mundo em quadros: quadro longe ou atrás da câmera nem é percorrido
var _celas := {}       ## Vector2i -> verdadeiro se o quadro interessa agora
var _enfeites: Enfeites
var _t := 0.0
var _rumo := Vector3.ZERO

func juntar(m: Mundo) -> void:
	_enfeites = m.enfeites; _campos = m.enfeites.campos
	for n: NoColeta in m.find_children("*", "NoColeta", false, false):
		var peca := n.em_grupo()
		var g: Array = _grupos.get(peca.mesh, [])
		if g.is_empty():
			g = [_novo(peca, peca.mesh), {}, _novo(peca, n.simples()) if n.simples() else null, 0]
			_grupos[peca.mesh] = g
		var ca := Vector2i((Vector2(n.position.x, n.position.z) / CELA).floor())
		if not g[1].has(ca): g[1][ca] = []
		g[1][ca].append(n); _celas[ca] = true
		g[3] += 1
	for g: Array in _grupos.values():
		g[0].multimesh.instance_count = g[3]
		if g[2]: g[2].multimesh.instance_count = g[3]
	refazer()

func _novo(peca: MeshInstance3D, malha: Mesh) -> MultiMeshInstance3D:
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = MultiMesh.new()
	mi.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	mi.multimesh.mesh = malha
	mi.material_override = peca.material_override
	mi.cast_shadow = peca.cast_shadow
	mi.custom_aabb = AABB(Vector3.ONE * -200, Vector3.ONE * 400)
	add_child(mi)
	return mi

func _process(delta: float) -> void:
	_t -= delta
	var cam := get_viewport().get_camera_3d()
	# Virou a câmera, refaz na hora: a folga do cone cobre o quadro que falta.
	if _t <= 0.0 or (cam and _rumo.dot(-cam.global_basis.z) < 0.985): refazer()

func refazer() -> void:
	_t = PASSO
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	# Conta tudo no chão deste mundo, onde quer que ele esteja.
	var olho := to_local(cam.global_position) if cam else Vector3.ZERO
	var rumo := -cam.global_basis.z if cam else Vector3.ZERO
	_rumo = rumo
	var frente := Vector2(rumo.x, rumo.z).normalized() if cam and absf(rumo.y) < 0.8 else Vector2.ZERO
	var aqui := Vector2(olho.x, olho.z)
	var abre := 0.55      # cosseno: 57 graus para cada lado, mais a folga
	if cam and cam.fov > 80.0: abre = 0.3
	var perto: Array[Vector2i] = []
	for ca: Vector2i in _celas:
		var v := (Vector2(ca) + Vector2(0.5, 0.5)) * CELA - aqui; var d := v.length()
		if d < 88.0 + CELA * 0.71 and (d < VOLTA + CELA * 0.71 or frente == Vector2.ZERO or v.dot(frente) > d * abre - 5.0 - CELA * 1.3): perto.append(ca)
	for g: Array in _grupos.values():
		var mm: MultiMesh = g[0].multimesh
		var i := 0; var j := 0
		for ca in perto: for n: NoColeta in g[1].get(ca, []):
			var junta := n.sossegada()
			if n._renasce <= 0.0: n.em_grupo().visible = not junta
			if not junta: continue
			var d := olho.distance_to(n.position)
			if d >= n.longe + FOLGA or d <= n.perto - FOLGA: continue
			if d > VOLTA and frente != Vector2.ZERO and (Vector2(n.position.x, n.position.z) - aqui).dot(frente) < d * abre - 5.0: continue
			if g[2] and d > LONGE:
				g[2].multimesh.set_instance_transform(j, n.transform * n._malha.transform); j += 1
			else:
				mm.set_instance_transform(i, n.transform * n._malha.transform); i += 1
		mm.visible_instance_count = i
		g[0].visible = i > 0
		if g[2]: g[2].multimesh.visible_instance_count = j; g[2].visible = j > 0
	for c: Array in _campos:
		var mm: MultiMesh = c[0].multimesh; var ts: Array = c[1]; var i := 0
		for k in ts.size() if c[3] else int(ts.size() * _enfeites.corte):
			var o: Vector3 = ts[k].origin
			var d := olho.distance_to(o)
			if d > float(c[2]): continue
			if d > VOLTA and frente != Vector2.ZERO and (Vector2(o.x, o.z) - aqui).dot(frente) < d * abre - 5.0: continue
			mm.set_instance_transform(i, ts[k]); i += 1
		mm.visible_instance_count = i
		c[0].visible = i > 0
