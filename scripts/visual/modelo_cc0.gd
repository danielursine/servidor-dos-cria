class_name ModeloCC0
extends ModeloBicho
## Corpo de base pronta CC0 (cogumelo, duende, gato), feito por ferramentas/preparar_cc0.gd: uma malha, um material,
## a paleta escolhida aqui e os clipes de quem fez. Serve de bicho (animar) e de gente pequena.

static var _tintas := {}
var _raiz: Node3D
var _ap: AnimationPlayer
var _clipe := ""
var _cab := -1
var _incha := 1.0

func montar(def: Dictionary) -> void:
	var c: Array = def.cores
	vestir("cogumelo", [c[2], c[2], Color(c[1]).darkened(0.35), c[1], c[0], c[1], "#fff6e0", "#1c0f26", "#ffffff", Color(c[1]).lightened(0.55), "#ffffff"], float(def.altura) * float(def.escala) * 1.12)
	fase = randf() * 9.0

## cores: pele, roupa, calça, bota, chapéu, fita, olho, pupila, pinta, brasa, barba.
func vestir(nome: String, cores: Array, alto: float) -> void:
	tipo = nome; _raiz = (Modelos.pegar(nome + ".scn") as PackedScene).instantiate(); add_child(_raiz)
	_raiz.transform = Transform3D(Basis(Vector3.UP, PI).scaled(Vector3.ONE * alto), Vector3.ZERO) * _raiz.transform
	_esq = _raiz.find_children("*", "Skeleton3D", true, false)[0]; _ap = _raiz.find_children("*", "AnimationPlayer", true, false)[0]
	_ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	var im := Image.create_empty(cores.size(), 1, false, Image.FORMAT_RGB8)
	for i in cores.size(): im.set_pixel(i, 0, Color(cores[i]))
	material = Modelos.tinta({"tem_pintura": 0.0, "tem_paleta": 1.0, "brasa": 0.9, "paleta": ImageTexture.create_from_image(im)})
	var mi: MeshInstance3D = _esq.get_node("Corpo"); mi.mesh = Modelos.pegar(nome + "_0.res"); mi.material_override = material; mi.extra_cull_margin = 1.0; mi.visibility_range_end = 48.0
	_cab = _esq.find_bone("Head"); _tocar("Idle", 0.0); _ap.advance(randf() * 2.0)

func _tocar(c: String, mistura := 0.18, ritmo := 1.0) -> void:
	if not _ap.has_animation(c): return
	if _clipe != c: _clipe = c; _ap.play(c, mistura)
	_ap.speed_scale = ritmo

func _mover(estado: String, vel: float, delta: float) -> void:
	var quer := 1.0; fase += delta
	match estado:
		"aviso": _tocar("Wave" if tipo == "duende" else "Duck", 0.15, 0.7); quer = 1.42 + 0.07 * sin(fase * 30.0)      # o chapéu enche: vai estourar
		"ataque": _tocar("Jump_Land", 0.06, 1.4); quer = 0.72
		"apanha": _tocar("HitReact", 0.05, 1.3)
		"tonto", "dormir": _tocar("No" if estado == "tonto" else "Idle", 0.2, 0.7); quer = 0.85
		"morto": _tocar("Death", 0.1, 1.2); quer = 0.7
		"rir": _tocar("Yes", 0.12, 1.8)
		"nega": _tocar("No", 0.12, 1.4)
		"mexe": _tocar("Punch", 0.4, 0.45)
		"come": _tocar("Eating", 0.3, 0.9)
		_: _tocar("Gallop" if tipo == "gato" and vel > 2.2 else "Run" if vel > 2.0 else "Walk" if vel > 0.15 else "Idle", 0.2, 1.0 if vel < 0.15 else clampf(vel * (0.75 if tipo == "gato" else 0.62), 0.8, 2.2))
	_ap.advance(delta)
	_incha = lerpf(_incha, quer, 1.0 - exp(-11.0 * delta))
	if tipo == "cogumelo" and _cab >= 0: _esq.set_bone_pose_scale(_cab, Vector3.ONE * _incha)
