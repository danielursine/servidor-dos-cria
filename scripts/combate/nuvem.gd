class_name Nuvem
extends Node3D
## Nuvem baixa que confunde quem passa por dentro: perfume do Romântico e esporo do cogumelo.
## Sempre curta, sempre visível antes de pegar, e sem dano: quem sai dela sai do efeito.

var raio := 2.4
var _vida := 3.0
var _espera := 0.0
var _tic := 0.0
var _nat := {}
var _cor := Color.WHITE

static func criar(pos: Vector3, r: float, tempo: float, cor: Color, nat: Dictionary, espera := 0.0) -> Nuvem:
	var n := Nuvem.new(); n.raio = r; n._vida = tempo; n._cor = cor; n._nat = nat; n._espera = espera
	Jogo.mundo.add_child(n); n.global_position = Jogo.mundo.no_chao(Vector2(pos.x, pos.z))
	if espera > 0.0: Efeitos.zona(n.global_position, r, cor, espera)
	return n

func _soltar() -> void:
	var q: int = [14, 24, 34][int(Jogo.grafico.particulas)]
	var p := CPUParticles3D.new(); var m := QuadMesh.new(); m.size = Vector2.ONE * raio * 0.85
	p.mesh = m; p.material_override = Nuvem.tinta(_cor); p.amount = q; p.lifetime = 1.7; p.preprocess = 0.3; p.explosiveness = 0.1
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; p.emission_box_extents = Vector3(raio * 0.72, 0.25, raio * 0.72)
	p.direction = Vector3.UP; p.spread = 70.0; p.initial_velocity_min = 0.15; p.initial_velocity_max = 0.5; p.gravity = Vector3(0, 0.12, 0)
	p.scale_amount_min = 0.7; p.scale_amount_max = 1.2; p.angle_max = 360.0
	var g := Gradient.new(); g.set_color(0, Color(1, 1, 1, 0)); g.set_color(1, Color(1, 1, 1, 0)); g.add_point(0.2, Color(1, 1, 1, 0.55)); g.add_point(0.6, Color(1, 1, 1, 0.4)); p.color_ramp = g
	p.position.y = 0.7; p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(p); p.name = "Fumo"

static func tinta(cor: Color) -> StandardMaterial3D:
	return Malha.guardado("nuvem_" + cor.to_html(), func() -> StandardMaterial3D:
		var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; m.billboard_keep_scale = true      # sem isto a partícula que ainda não nasceu aparece preta
		m.vertex_color_use_as_albedo = true; m.albedo_color = Color(cor, 0.5)
		# Bola macia pintada ponto a ponto: a textura de gradiente chegava preta no primeiro uso.
		var im := Image.create(32, 32, false, Image.FORMAT_RGBA8)
		for y in 32: for x in 32:
			var d := Vector2(x - 15.5, y - 15.5).length() / 15.5
			im.set_pixel(x, y, Color(1, 1, 1, snappedf(pow(clampf(1.0 - d, 0.0, 1.0), 1.3), 0.125)))
		m.albedo_texture = ImageTexture.create_from_image(im); m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		return m)

func _physics_process(delta: float) -> void:
	if _espera > 0.0:
		_espera -= delta
		if _espera > 0.0: return
	if not has_node("Fumo"): _soltar()
	_vida -= delta; _tic -= delta
	if _vida < 0.9: (get_node("Fumo") as CPUParticles3D).emitting = false
	if _vida <= -0.8: queue_free(); return
	if _tic > 0.0 or _vida <= 0.0: return
	_tic = 0.2
	var j: Jogador = Jogo.jogador
	if is_instance_valid(j) and not j.morto and ((j.global_position - global_position) * Vector3(1, 0, 1)).length() < raio and j.global_position.y - global_position.y < 1.6: j.entontecer(_nat)
