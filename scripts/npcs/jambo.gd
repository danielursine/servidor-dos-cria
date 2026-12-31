class_name Jambo
extends Node3D
## Jambo, o duende do caldeirão: não vende por ouro. Traz cogumelo e um frasco vazio, ele mexe e devolve cheio.

const COR := {"nome": "Jambo", "cor": "#8a2a5a", "chapeu": "#5a2a8a", "pele": "#8ac06a", "barba": "#f0b8d0"}
## o que pede (além do frasco), o que devolve
const TROCAS := [[{"cogumelo": 3}, "cura:2", "três cogumelos"], [{"cogumelo_sonho": 2}, "sonho:2", "dois cogumelos do sonho"], [{"erva_risonha": 3}, "mana:2", "três ervas risonhas"]]
const FALAS := ["Meu preço é cogumelo. Ouro não dá caldo.", "Não prova direto da colher. Eu provei em mil duzentos e oito.", "O segredo é mexer para o lado errado.", "Se o caldo cantar, corre."]
var modelo: ModeloCC0
var _t := 0.0
var _n := 0
var _feliz := 0.0
var _bolha: CPUParticles3D

static func erguer(m: Mundo) -> void:
	var j := Jambo.new(); var p := CampoCogumelo.centro(m) + Vector2(-3.4, 2.6); m.add_child(j); j.position = m.no_chao(p); j.rotation.y = 0.6; m.solidos.append([p, 0.7, j]); m.ambiente.acender(j, Vector3(0, 1.1, -0.4), Color("#7affa0"), 0.6, 1.5, 7.0, 1.0, 0.5)
func vivo() -> bool: return true

func _ready() -> void:
	modelo = Duende.corpo(99, 1.12); add_child(modelo); modelo.position = Vector3(0, 0, 0.72)
	var m := Malha.new(); m.varia = 0.05
	m.em(Vector3(0, 0.12, 0)).tubo(0.30, 0.46, 0.18, 10, Color("#2c2834")); m.em(Vector3(0, 0.30, 0)).tubo(0.46, 0.43, 0.26, 10, Color("#383242")); m.em(Vector3(0, 0.56, 0)).tubo(0.50, 0.50, 0.07, 10, Color("#4a4258"))
	for k in 3: m.em(Vector3(cos(k * 2.09) * 0.32, 0, sin(k * 2.09) * 0.32)).cilindro(0.04, 0.05, 0.2, 5, Color("#2c2834"))
	for k in 5: m.em(Vector3(cos(k * 1.26) * 0.30, 0.03, sin(k * 1.26) * 0.30), Vector3(0, -k * 72.0, 82)).cilindro(0.05, 0.04, 0.34, 5, Color("#5a3a28"))
	m.brasa().em(Vector3(0, 0.555, 0)).cilindro(0.44, 0.44, 0.03, 10, Color("#58e88a")); m.em(Vector3(0, 0.02, 0)).bola(0.13, 6, 4, Color("#ff8a30"))
	m.tex().em(Vector3(0.10, 0.50, 0.12), Vector3(24, 0, -14)).cilindro(0.022, 0.022, 0.85, 5, Color("#8a6038"))
	var mi := m.no(self); mi.visibility_range_end = 50.0
	Estruturas.parede(self, Vector3(0, 0.4, 0), Vector3(0.95, 0.9, 0.95))
	_bolha = CPUParticles3D.new(); var s := SphereMesh.new(); s.radius = 0.05; s.height = 0.1; s.radial_segments = 6; s.rings = 3; _bolha.mesh = s; var mt := StandardMaterial3D.new(); mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mt.albedo_color = Color("#a8ffc0"); _bolha.material_override = mt
	_bolha.amount = 7; _bolha.lifetime = 1.4; _bolha.position.y = 0.6; _bolha.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE; _bolha.emission_sphere_radius = 0.28; _bolha.direction = Vector3.UP; _bolha.gravity = Vector3.UP * 0.4; _bolha.initial_velocity_min = 0.2; _bolha.initial_velocity_max = 0.6; _bolha.scale_amount_min = 0.4; add_child(_bolha)
	Interagivel.criar(self, Vector3(0, 0, 0.3), func() -> String: return "Trocar com Jambo" if _qual() >= 0 else "Falar com Jambo", _usar, 2.4)

## A primeira troca que dá para fazer com o que está na bolsa.
static func _qual() -> int:
	if Jogo.qtd("frasco_vazio") < 1: return -1
	for i in TROCAS.size(): if TROCAS[i][0].keys().all(func(k: String) -> bool: return Jogo.qtd(k) >= int(TROCAS[i][0][k])): return i
	return -1

func _usar() -> void:
	var q := _qual(); _feliz = 1.2
	if q < 0:
		var t: String = FALAS[_n % FALAS.size()] if _n % 2 == 0 else "Traz um frasco vazio e %s. Eu encho." % TROCAS[(_n / 2) % TROCAS.size()][2]
		_n += 1; Efeitos.fala(self, t, 2.0, 3.6, Color("#c8ffd8")); Som.em("duende_ri", global_position, 0.82); return
	for k: String in TROCAS[q][0]: Jogo.tirar(k, int(TROCAS[q][0][k]))
	Jogo.tirar("frasco_vazio"); var par := str(TROCAS[q][1]).split(":"); Jogo.dar_consumivel(par[0], int(par[1]))
	Som.em("respingo", global_position); Som.tocar("garrafa"); Efeitos.estouro(global_position + Vector3.UP * 0.7, Color("#7affa0"), 16, 2.2, 0.06, -0.6)
	Jogo.avisar("Jambo encheu o frasco: %s." % str(Dados.alquimia.resultados[par[0]].nome), Color("#9affb8"))
	Caderno.anotar("gente", "jambo", "Jambo, o duende do caldeirão, no Campo dos Chapéus. Troca frasco cheio por frasco vazio e cogumelo. Ouro ele não quer.")

func _process(delta: float) -> void:
	var j: Jogador = Jogo.jogador
	if not is_instance_valid(j): return
	var d := global_position.distance_to(j.global_position); visible = d < Ajustes.vista(48.0); _bolha.emitting = visible
	if not visible: return
	_feliz = maxf(0.0, _feliz - delta); _t += delta
	modelo.animar("rir" if _feliz > 0.0 else "mexe" if fmod(_t, 7.0) < 4.5 else "parado", 0.0, minf(delta, 0.1))
	var alvo := to_local(j.global_position) if d < 4.0 else Vector3.ZERO; var v := alvo - modelo.position
	modelo.rotation.y = lerp_angle(modelo.rotation.y, atan2(-v.x, -v.z), 1.0 - exp(-6.0 * delta))
