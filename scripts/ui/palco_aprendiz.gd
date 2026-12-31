class_name PalcoAprendiz
extends SubViewportContainer
## O aprendiz de corpo inteiro na roda de pedra, com brasa atrás e a peça escolhida na mão. Arrastar gira.

var _sv: SubViewport
var _corpo: ModeloHumano
var _arma: MeshInstance3D
var _giro := 0.35
var _parado := 0.0

func _ready() -> void:
	stretch = true
	mouse_filter = MOUSE_FILTER_STOP
	_sv = SubViewport.new()
	_sv.own_world_3d = true
	_sv.transparent_bg = true
	_sv.msaa_3d = Viewport.MSAA_2X
	_sv.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	add_child(_sv)
	var cam := Camera3D.new()
	cam.fov = 31
	_sv.add_child(cam)
	cam.look_at_from_position(Vector3(0, 1.30, 3.75), Vector3(0, 0.84, 0))
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0, 0, 0, 0)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color("#7c84a8")
	we.environment.ambient_light_energy = 0.55
	_sv.add_child(we)
	for q: Array in [[Vector3(-38, 32, 0), Color("#ffe2b8"), 1.25], [Vector3(-12, 205, 0), Color("#ff8a3c"), 0.9]]:
		var l := DirectionalLight3D.new()
		l.rotation_degrees = q[0]
		l.light_color = q[1]
		l.light_energy = q[2]
		_sv.add_child(l)
	var m := Malha.new()
	m.varia = 0.05
	m.em(Vector3(0, -0.16, 0)).cilindro(1.28, 1.20, 0.16, 16, Color("#4c4a52"))
	m.em(Vector3(0, -0.02, 0)).cilindro(1.12, 1.12, 0.03, 16, Color("#8a6838"))
	m.em(Vector3(0, -0.01, 0)).cilindro(1.05, 1.05, 0.03, 16, Color("#5c5860"))
	m.no(_sv)
	_corpo = ModeloHumano.new()
	_sv.add_child(_corpo)
	_corpo.montar(Jogo.d.aparencia)
	_arma = MeshInstance3D.new()
	_pega = Node3D.new(); _corpo.mao_d.add_child(_pega); _pega.add_child(_arma)
	_corda = CordaDoArco.new(); _pega.add_child(_corda)
	segurar({})

## Peça escolhida na mão; sem escolha, a que está em uso.
func segurar(it: Dictionary) -> void:
	if not is_instance_valid(_arma): return
	var tr := {"escudo": Jogo.equipado("escudo"), "peito": Jogo.equipado("peito"), "pes": Jogo.equipado("pes"), "cabeca": Jogo.equipado("cabeca"), "anel": Jogo.equipado("anel")}
	if not it.is_empty() and tr.has(Dados.tipos[it.tipo].espaco): tr[Dados.tipos[it.tipo].espaco] = it
	Jogador.trajar(_corpo, tr.escudo, tr.peito, tr.pes, tr.cabeca, tr.anel)
	if it.is_empty() or Dados.tipos[it.tipo].espaco != "arma": it = Jogo.equipado("arma")
	_arma.mesh = ModeloArma.malha(it, not it.get("tipo", "") in ["arco", "besta"]) if not it.is_empty() else null
	Jogador.encaixar(_corpo, _pega, it)
	_arma.transform = ModeloArma.assento(it)
	_esq = Duplas.vestir(_corpo, _esq)
	if int(it.get("uid", -1)) != int(Jogo.equipado("arma").get("uid", -2)): _esq.visible = false; _corpo.animador.comp_e = 0.0      # olhando outra arma
	_corda.montar(it, _arma)
	_corpo.animador.assento = _arma.basis
	_corpo.animador.comp = _arma.mesh.get_aabb().end.y if _arma.mesh else 0.0
	_corpo.animador.folga = clampf(_arma.mesh.get_aabb().size.x * 0.45, 0.02, 0.15) if _arma.mesh else 0.03
	_corpo.animador.empunha = Jogador._empunhadura(it)
	if _corpo.martelo_cinto: _corpo.martelo_cinto.visible = it.get("tipo", "") != "martelo"

var _pega: Node3D
var _esq: MeshInstance3D
var _corda: CordaDoArco

func _process(d: float) -> void:
	if not is_visible_in_tree(): return
	_parado += d
	var v := Input.get_axis("camera_esquerda", "camera_direita")
	if absf(v) > 0.2: _giro += v * d * 3.0
	_corpo.rotation.y = _giro + PI
	_corpo.animar("parado", 0.0, d)

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT: _giro += e.relative.x * 0.012
