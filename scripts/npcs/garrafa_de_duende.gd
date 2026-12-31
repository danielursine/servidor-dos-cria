class_name GarrafaDeDuende
extends Node3D
## O duende que mora ao lado da forja: um toco, uma garrafa e alguém batendo no vidro. Um só, na Gaia.

const ONDE := Vector2(-4.4, 7.4)
static var fora: GarrafaDeDuende
var _dentro: Node3D
var _t := 0.0

static func erguer() -> void:
	if is_instance_valid(fora): fora.queue_free(); fora = null
	if Duende.na_forja() < 0 or not is_instance_valid(Jogo.mundo) or Jogo.mundo.id != "gaia": return
	fora = GarrafaDeDuende.new(); Jogo.mundo.add_child(fora); fora.position = Jogo.mundo.no_chao(ONDE)

func _ready() -> void:
	var m := Malha.new(); m.varia = 0.05; m.tex("gaia_arvore_tronco", 0.6)
	m.em(Vector3(0, -0.05, 0)).cilindro(0.36, 0.30, 0.55, 9, Color("#8a5a3c")); m.tex().em(Vector3(0, 0.50, 0)).cilindro(0.29, 0.29, 0.03, 9, Color("#d8b080")); m.em(Vector3(0, 1.06, 0)).cilindro(0.055, 0.07, 0.10, 7, Color("#b08050"))
	m.no(self)
	var v := MeshInstance3D.new(); v.mesh = Malha.guardada("garrafa_vidro", func() -> Mesh:
		var g := Malha.new(); g.em(Vector3(0, 0.53, 0)).tubo(0.17, 0.19, 0.30, 10, Color.WHITE); g.em(Vector3(0, 0.83, 0)).tubo(0.19, 0.07, 0.12, 10, Color.WHITE); g.em(Vector3(0, 0.95, 0)).tubo(0.07, 0.07, 0.12, 10, Color.WHITE)
		return g.pronta())
	var mt := StandardMaterial3D.new(); mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; mt.albedo_color = Color(0.75, 1.0, 0.85, 0.28); mt.roughness = 0.1; mt.cull_mode = BaseMaterial3D.CULL_DISABLED; v.material_override = mt; add_child(v)
	var h := ModeloHumano.new(); add_child(h); h.montar(Duende.aparencia(maxi(Duende.na_forja(), 0)), 0.0, true); h.scale = Vector3.ONE * 0.255; h.position.y = 0.55; _dentro = h
	Efeitos.aureola(self, Color("#c8ff8a", 0.12), 1.2).position = Vector3(0, 0.75, 0)
	Estruturas.parede(self, Vector3(0, 0.5, 0), Vector3(0.6, 1.0, 0.6))
	Interagivel.criar(self, Vector3(0, 0, 0.5), func() -> String: return "Levar a garrafa" if Jogo.jogador.agachado and Duende.na_bolsa() < 0 else "Falar com %s" % Duende.TODOS[maxi(Duende.na_forja(), 0)].nome, _usar, 2.0)

func _usar() -> void:
	var k := Duende.na_forja()
	if k < 0: return
	if Jogo.jogador.agachado and Duende.na_bolsa() < 0:
		Jogo.d.marcas.erase("duende_forja"); Jogo.dar_consumivel("duende", k + 1); Som.tocar("garrafa"); Jogo.avisar("%s voltou para a bolsa." % Duende.TODOS[k].nome, Color("#c8ff8a")); Jogo.salvar(); fora = null; queue_free(); return
	Som.em("duende_ri", global_position); Efeitos.fala(self, Duende.TODOS[k].falas.pick_random(), 1.7, 3.0, Color("#dfffc0"))

func _process(delta: float) -> void:
	_t += delta; (_dentro as ModeloHumano).animar("parado", 0.0, delta); _dentro.rotation.y = sin(_t * 0.6) * 1.2; _dentro.position.y = 0.55 + absf(sin(_t * 2.3)) * 0.02
