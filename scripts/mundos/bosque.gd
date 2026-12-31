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
	multimesh.instance_count = _nos.size()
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
	custom_aabb = AABB(Vector3.ONE * -200, Vector3.ONE * 400)

func mostrar(n: NoColeta, sim: bool) -> void:
	multimesh.set_instance_transform(n.no_bosque, Transform3D(Basis.from_scale(Vector3.ONE * (n.tamanho if sim else 0.0)), n.position))
