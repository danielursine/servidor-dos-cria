class_name Bosque
extends MultiMeshInstance3D
## Todas as árvores distantes do bioma numa chamada só: cada uma é uma imagem virada para a câmera.
## As imagens saem de ferramentas/assar_arvores.gd (uma tira com as quatro variantes).

const LONGE := 58.0
var _nos: Array[NoColeta] = []

func juntar(m: Mundo) -> void:
	for n in m.find_children("*", "NoColeta", false, false): if n.def.forma == "arvore": _nos.append(n)
	var q := QuadMesh.new()
	q.size = Vector2(6.4, 6.4)
	q.center_offset = Vector3(0, 3.0, 0)
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = q
	var mata := _mata(m)
	multimesh.instance_count = _nos.size() + mata.size()
	for i in mata.size():
		multimesh.set_instance_custom_data(_nos.size() + i, Color((i % 4) / 4.0, 0, 0, 0))
		multimesh.set_instance_transform(_nos.size() + i, mata[i])
	for i in _nos.size():
		_nos[i].no_bosque = i
		multimesh.set_instance_custom_data(i, Color(_nos[i].variante / 4.0, 0, 0, 0))
		mostrar(_nos[i], _nos[i].vivo())
	var mt := ShaderMaterial.new()
	mt.shader = load("res://recursos/sombreadores/arvore_longe.gdshader")
	mt.set_shader_parameter("imagem", load("res://recursos/texturas/%s/%s_arvores_longe.png" % [m.id, m.id]))
	mt.set_shader_parameter("inicio", LONGE)
	material_override = mt
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3.ONE * -400, Vector3.ONE * 800)

## A mata do outro lado da beira: só imagem, em moitas, onde ninguém chega. Dois triângulos por árvore.
func _mata(m: Mundo) -> Array[Transform3D]:
	var r := RandomNumberGenerator.new(); r.seed = hash([m.id, "mata"]); var ts: Array[Transform3D] = []
	if not m.def.has("antes"): return ts
	var viz: Vector2 = Jogo.terra.limites(m.id, m.tam * 0.5, 34.0) if Jogo.terra else Vector2(-INF, INF)
	for i in 46:
		var c := Vector2.from_angle(TAU * (i + r.randf()) / 46.0) * m.tam * r.randf_range(0.51, 0.72)
		for k in r.randi_range(2, 7):
			var p := c + Vector2.from_angle(k * 2.4) * (2.6 + 2.1 * k)
			if p.length() < m.tam * 0.49 or p.y < viz.x or p.y > viz.y: continue
			if Jogo.terra and Jogo.terra.ombro(m.id, p).y < 40.0: continue
			ts.append(Transform3D(Basis.from_scale(Vector3.ONE * r.randf_range(0.85, 1.45)), Vector3(p.x, m.chao.longe_daqui(p) - 0.5, p.y)))
	return ts

func mostrar(n: NoColeta, sim: bool) -> void:
	multimesh.set_instance_transform(n.no_bosque, Transform3D(Basis.from_scale(Vector3.ONE * (n.tamanho if sim else 0.0)), n.position))
