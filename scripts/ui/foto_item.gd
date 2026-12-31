class_name FotoItem
extends SubViewportContainer
## Retrato 3D da peça girando, usado no inventário e na revelação da forja.

var item := {}
var tamanho := Vector2i(420, 190)
var _no: Node3D
var _t := 0.0
var _em_pe := false          ## roupa fica de pé e mostra a frente; arma rola deitada

func _ready() -> void:
	custom_minimum_size = tamanho
	stretch = true
	mouse_filter = MOUSE_FILTER_IGNORE
	var sv := SubViewport.new()
	sv.size = tamanho
	sv.own_world_3d = true
	sv.transparent_bg = true
	sv.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	add_child(sv)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	sv.add_child(cam)
	cam.position = Vector3(0, 0, 4)
	var l := DirectionalLight3D.new()
	l.rotation_degrees = Vector3(-35, -30, 0)
	l.light_energy = 1.3
	sv.add_child(l)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0, 0, 0, 0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#e8dcc8")
	env.ambient_light_energy = 0.6
	we.environment = env
	sv.add_child(we)
	_no = Node3D.new()
	sv.add_child(_no)
	var malha := ModeloArma.vitrine(item)
	var mi := MeshInstance3D.new()
	mi.mesh = malha
	var cx := malha.get_aabb()
	mi.position = -cx.get_center()
	var eixo := Node3D.new()
	eixo.rotation_degrees.z = -78 if cx.size.y > cx.size.x else 12
	_no.add_child(eixo)
	eixo.add_child(mi)
	_em_pe = str(Dados.tipos[item.tipo].espaco) in ["peito", "cabeca", "pes"]
	if _em_pe:
		eixo.rotation = Vector3.ZERO
		_no.rotation = Vector3(0.24, PI - 0.5, 0)
		cam.size = maxf(cx.size.y * 1.12 + cx.size.z * 0.3, Vector2(cx.size.x, cx.size.z).length() * float(tamanho.y) / tamanho.x * 1.1)
	else: cam.size = maxf(cx.size.length() * float(tamanho.y) / tamanho.x * 1.08, minf(cx.size.x, cx.size.y) * 1.5 + 0.05)

func _process(delta: float) -> void:
	if _em_pe: _t += delta; _no.rotation.y = PI - 0.5 + 0.7 * sin(_t * 0.8)
	else: _no.rotation.x += delta * 0.9
