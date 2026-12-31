class_name Fadas
extends Node3D
## Fadas de noite: uma nuvem pequena que acompanha o jogador, em duas chamadas de desenho e uma luz só.
## Com um jarro de mel na bolsa dá para prender uma e levar a luz dela.

const CORES: Array[Color] = [Color("#ffe48a"), Color("#8af0ff"), Color("#ffa0d8"), Color("#a8ff9a")]
const NOMES := ["dourada", "azul", "rosa", "verde"]
const QUANTAS := {"venus": 8, "gaia": 4, "mercurio": 4}
const LONGE := 24.0
var bando: Array = []          ## {p, alvo, v, c, some}
var _corpo: MultiMeshInstance3D
var _halo: MultiMeshInstance3D
var _luz: OmniLight3D
var _i: Interagivel
var _perto := -1
var _t := 0.0

static func malha() -> Mesh:
	return Malha.guardada("fada", func() -> Mesh:
		var t := Bichinhos.Tira.new()
		t.bola(Vector3(0, 0.075, 0), Vector3(0.026, 0.028, 0.026), 6, 4, false); t.bola(Vector3(0, 0.02, 0), Vector3(0.019, 0.042, 0.017), 5, 4, false)
		for s: float in [-1.0, 1.0]:
			t.tri(Vector3(0.008 * s, 0, 0), Vector3(0.022 * s, -0.085, 0.012), Vector3(0.0, -0.02, 0.012), 0.0)
			t.tri(Vector3(0.012 * s, 0.035, 0.01), Vector3(0.125 * s, 0.035, -0.055), Vector3(0.105 * s, 0.035, 0.045), 0.0, 1.0)
			t.tri(Vector3(0.012 * s, 0.030, 0.015), Vector3(0.090 * s, 0.030, 0.050), Vector3(0.045 * s, 0.030, 0.095), 0.2, 1.0)
		return t.pronta())

static func brilho(c: Color, tam: float, pai: Node3D) -> MeshInstance3D: return Efeitos.aureola(pai, c, tam)

func montar(mid: String) -> void:
	var n: int = QUANTAS.get(mid, 4)
	_corpo = _multi(malha(), Fadas.tinta()); _halo = _multi(QuadMesh.new(), _tinta_halo()); _halo.multimesh.use_custom_data = false
	for m: MultiMeshInstance3D in [_corpo, _halo]: m.multimesh.instance_count = n
	for i in n:
		bando.append({"p": Vector3.INF, "alvo": Vector3.ZERO, "v": Vector3.ZERO, "c": i % CORES.size(), "some": 0.0})
		_corpo.multimesh.set_instance_color(i, CORES[i % 4]); _corpo.multimesh.set_instance_custom_data(i, Color(1, i * 0.37, 0, 0)); _halo.multimesh.set_instance_color(i, CORES[i % 4] * Color(1, 1, 1, 0.55))
	_luz = OmniLight3D.new(); _luz.omni_range = 5.5; _luz.light_energy = 0.0; _luz.shadow_enabled = false; add_child(_luz)
	_i = Interagivel.criar(self, Vector3.ZERO, _rotulo, prender, 2.8)
	visible = false

static func tinta() -> ShaderMaterial:
	return Malha.guardado("fada_tinta", func() -> ShaderMaterial:
		var mt := ShaderMaterial.new(); mt.shader = load("res://recursos/sombreadores/bichinho.gdshader"); mt.set_shader_parameter("abre", 1.0); mt.set_shader_parameter("ritmo", 34.0); mt.set_shader_parameter("aceso", 1.0)
		return mt)

static func _tinta_halo() -> StandardMaterial3D:
	return Malha.guardado("fada_halo", func() -> StandardMaterial3D:
		var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; m.billboard_keep_scale = true; m.vertex_color_use_as_albedo = true; m.disable_fog = true
		var g := GradientTexture2D.new(); g.width = 64; g.height = 64; g.fill = GradientTexture2D.FILL_RADIAL; g.fill_from = Vector2(0.5, 0.5); g.fill_to = Vector2(1.0, 0.5)
		var gr := Gradient.new(); gr.set_color(0, Color(1, 1, 1, 0.9)); gr.set_color(1, Color(1, 1, 1, 0)); gr.add_point(0.25, Color(1, 1, 1, 0.32)); g.gradient = gr
		m.albedo_texture = g
		return m)

func _multi(malha_: Mesh, mt: Material) -> MultiMeshInstance3D:
	var mi := MultiMeshInstance3D.new(); mi.multimesh = MultiMesh.new(); mi.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	mi.multimesh.use_colors = true; mi.multimesh.use_custom_data = true; mi.multimesh.mesh = malha_; mi.material_override = mt
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.custom_aabb = AABB(Vector3.ONE * -400, Vector3.ONE * 800); add_child(mi)
	return mi

static func escuro() -> bool: return Jogo.forca_do_sol() < -0.05
func _process(delta: float) -> void:
	var j: Jogador = Jogo.jogador
	if not is_instance_valid(j): return
	visible = Fadas.escuro() and not Ambiente.na_sala and not Ambiente.na_forja and Ambiente.na_caverna <= 0.0
	_perto = -1
	if not visible: return
	delta = minf(delta, 0.1); _t += delta
	var pj := j.global_position; var menor := 99.0
	for i in bando.size():
		var f: Dictionary = bando[i]
		f.some = maxf(0.0, float(f.some) - delta)
		if f.p == Vector3.INF or Vector2(f.p.x - pj.x, f.p.z - pj.z).length() > LONGE + 4.0:
			var q := Vector2(pj.x, pj.z) + Vector2.from_angle(randf() * TAU) * randf_range(6.0 if f.p == Vector3.INF else 15.0, LONGE)
			f.p = Jogo.mundo.no_chao(q) + Vector3.UP * randf_range(0.8, 1.9); f.alvo = f.p
		var d: float = (f.p as Vector3).distance_to(pj + Vector3.UP)
		if (f.p as Vector3).distance_to(f.alvo) < 0.4:
			var g := Vector2.from_angle(randf() * TAU) * randf_range(1.5, 4.5)
			f.alvo = Jogo.mundo.no_chao(Vector2(f.p.x, f.p.z) + g) + Vector3.UP * randf_range(0.7, 2.0)
		# Tímida com quem corre, curiosa com quem anda devagar.
		var foge := d < 4.0 and j.velocity.length() > 4.5
		var quer := ((f.alvo as Vector3) - (f.p as Vector3)).normalized() * (0.45 if d < 4.0 and not foge else 1.1)
		if foge: quer = ((f.p as Vector3) - pj).normalized() * 3.4 + Vector3.UP * 0.5
		f.v = (f.v as Vector3).lerp(quer, 1.0 - exp(-2.6 * delta))
		f.p = (f.p as Vector3) + (f.v as Vector3) * delta + Vector3(0, sin(_t * 2.7 + i * 1.9) * 0.25 * delta, 0)
		var chao: float = maxf(Jogo.mundo.altura(f.p.x, f.p.z), Jogo.mundo.nivel_agua(f.p.x, f.p.z)); f.p.y = clampf(f.p.y, chao + 0.55, chao + 2.3)
		var k := 0.0 if float(f.some) > 0.0 else 1.0
		var pul := 1.0 + 0.18 * sin(_t * 3.1 + i * 2.2)
		_corpo.multimesh.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(0.15, atan2(-f.v.x, -f.v.z), 0)).scaled(Vector3.ONE * 1.7 * k), f.p))
		_halo.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 1.25 * pul * k), f.p + Vector3.UP * 0.06))
		if k > 0.0 and d < menor: menor = d; _perto = i
	if _perto >= 0:
		var f: Dictionary = bando[_perto]
		_luz.light_color = CORES[f.c]; _luz.light_energy = lerpf(_luz.light_energy, 0.8 if menor < 15.0 else 0.0, 1.0 - exp(-3.0 * delta)); _luz.global_position = f.p
		_i.global_position = Vector3(f.p.x, pj.y, f.p.z)
		if menor > 2.8: _perto = -1

func _rotulo() -> String:
	if _perto < 0: return ""
	return "Prender fada no mel" if _jarro() != "" else "Fada (gosta de mel no jarro)"

static func _jarro() -> String:
	for k: String in Jogo.d.consumiveis: if k.begins_with("mel:") and int(Jogo.d.consumiveis[k]) > 0: return k
	return ""

func prender() -> void:
	if _perto < 0: return
	var k := Fadas._jarro()
	if k == "": Jogo.avisar("Ela olha a sua bolsa e desiste. Com um jarro de mel, chegaria perto.", Color("#ffe48a")); return
	var f: Dictionary = bando[_perto]
	Jogo.d.consumiveis[k] = int(Jogo.d.consumiveis[k]) - 1
	if int(Jogo.d.consumiveis[k]) <= 0: Jogo.d.consumiveis.erase(k)
	for v: String in Jogo.d.consumiveis.keys(): if v.begins_with("fada:"): Jogo.d.consumiveis.erase(v)      # uma por vez: a outra vai embora
	FadaSolta.recolher()
	Jogo.dar_consumivel("fada", int(f.c) + 1); f.some = 45.0
	Efeitos.clarao(f.p, CORES[f.c], 2.6, 0.5); Efeitos.estouro(f.p, CORES[f.c], 14, 2.2, 0.05, -1.0); Som.tocar("magia", 1.6, 0.7)
	Jogo.avisar("Fada %s no jarro. Usar solta e chama de volta." % NOMES[f.c], CORES[f.c])
	Caderno.anotar("bicho", "fada", "Fada não se caça, se convida: jarro de mel aberto, de noite, e passo lento. No jarro ela é lanterna; solta, ilumina o lugar e fica voando ali.")
