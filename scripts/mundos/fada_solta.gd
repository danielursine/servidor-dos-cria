class_name FadaSolta
extends Node3D
## A fada do jarro, solta num lugar: voa em roda e ilumina ali. Volta para o jarro se for chamada ou se o dono for longe.

static var fora: FadaSolta
var _luz: OmniLight3D
var _corpo: MultiMeshInstance3D
var _halo: Node3D
var _t := 0.0

static func cor() -> int:
	for k: String in Jogo.d.consumiveis: if k.begins_with("fada:"): return int(k.get_slice(":", 1))
	return 0
static func no_jarro() -> bool: return cor() > 0 and not is_instance_valid(fora)

static func recolher() -> void:
	if not is_instance_valid(fora): return
	Efeitos.clarao(fora.global_position, Fadas.CORES[maxi(cor(), 1) - 1], 1.6, 0.3); fora.queue_free(); fora = null

static func alternar() -> void:
	if is_instance_valid(fora): recolher(); Som.tocar("magia", 1.8, 0.5); return
	var j: Jogador = Jogo.jogador; fora = FadaSolta.new(); Jogo.mundo.add_child(fora)
	fora.global_position = j.global_position - j.global_basis.z * 1.3 + Vector3.UP * 1.7
	fora._montar(Fadas.CORES[clampi(cor(), 1, 4) - 1]); Som.tocar("magia", 1.6, 0.6)

func _montar(c: Color) -> void:
	_corpo = MultiMeshInstance3D.new(); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true; mm.mesh = Fadas.malha(); mm.instance_count = 1
	mm.set_instance_transform(0, Transform3D(Basis.from_scale(Vector3.ONE * 1.9), Vector3.ZERO)); mm.set_instance_color(0, c); mm.set_instance_custom_data(0, Color(1, 0, 0, 0))
	_corpo.multimesh = mm; _corpo.material_override = Fadas.tinta(); _corpo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(_corpo)
	_halo = Fadas.brilho(c * Color(1, 1, 1, 0.6), 1.5, _corpo)
	_luz = OmniLight3D.new(); _luz.light_color = c.lightened(0.35); _luz.omni_range = 12.0; _luz.omni_attenuation = 0.8; _luz.light_energy = 1.3; _corpo.add_child(_luz)
	Interagivel.criar(self, Vector3.DOWN * 1.4, "Chamar a fada", func() -> void: FadaSolta.recolher(), 1.8)

func _process(delta: float) -> void:
	_t += delta
	var p := Vector3(cos(_t * 0.9) * 0.55, sin(_t * 2.1) * 0.16, sin(_t * 0.9) * 0.55)
	_corpo.rotation.y = atan2(-(p.x - _corpo.position.x), -(p.z - _corpo.position.z)); _corpo.position = p
	if not is_instance_valid(Jogo.jogador) or FadaSolta.cor() == 0 or Jogo.jogador.global_position.distance_to(global_position) > 55.0:
		if FadaSolta.cor() > 0: Jogo.avisar("A fada voltou para o jarro.", Color("#ffe48a"))
		FadaSolta.recolher()
