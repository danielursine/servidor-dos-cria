class_name LuzDeMao
extends Node3D
## Lanterna ou fada no jarro de mel, no cinto. Acende sozinha onde é escuro: na toca e, de noite, na rua. Uma luz só, sem sombra.

var acesa := false
var _luz: OmniLight3D
var _corpo: MeshInstance3D
var _t := 0.0
var _v := 0.0
var _fada := -1               ## o que está no cinto: 0 lanterna, 1 a 4 a cor da fada
var _halo: Node3D

static func tem() -> bool: return Jogo.d.marcas.has("lanterna") or FadaSolta.no_jarro()

func _process(delta: float) -> void:
	_t -= delta; _v += delta
	if _t <= 0.0:
		_t = 0.25; _conferir()
	if _luz and _luz.visible: _luz.light_energy = (1.9 if Ambiente.na_caverna > 0.0 else 0.8) * (1.0 + 0.05 * sin(_v * 11.0) + 0.03 * sin(_v * 27.0))

func _conferir() -> void:
	var tenho := tem()
	var qual := FadaSolta.cor() if FadaSolta.no_jarro() else 0
	if tenho and _corpo == null: _montar()
	if tenho and qual != _fada: _vestir(qual)
	if _corpo: _corpo.visible = tenho
	var quer := tenho and is_instance_valid(Jogo.mundo) and (Ambiente.na_caverna > 0.0 or not Ambiente.na_sala and not Ambiente.na_forja and Jogo.forca_do_sol() < -0.05)
	if _luz: _luz.visible = quer
	if quer != acesa: acesa = quer; if quer: Som.tocar("fogo_acende" if Som.RECEITAS.has("fogo_acende") else "metal", 1.6, 0.3)
	if Ambiente.na_caverna > 0.0:
		var alvo := 2.0 if quer else 1.0
		if Ambiente.na_caverna != alvo: Ambiente.na_caverna = alvo; Jogo.mundo.ambiente.pintar()

func _montar() -> void:
	_corpo = MeshInstance3D.new(); _corpo.mesh = Moveis.solto("lanterna", Vector3.ONE * 0.62); _corpo.material_override = Malha.material(); _corpo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_corpo.position = Vector3(0.21, -0.20, 0.02); add_child(_corpo)
	_luz = OmniLight3D.new(); _luz.light_color = Color("#ffbf78"); _luz.omni_range = 14.0; _luz.omni_attenuation = 0.8; _luz.shadow_enabled = false
	_luz.position = Vector3(0.35, 0.75, -0.35); add_child(_luz)

## Troca o que pende do cinto: lanterna de ferro ou jarro de mel com a fada dentro.
func _vestir(qual: int) -> void:
	_fada = qual
	if is_instance_valid(_halo): _halo.queue_free(); _halo = null
	if qual == 0:
		_corpo.mesh = Moveis.solto("lanterna", Vector3.ONE * 0.62); _luz.light_color = Color("#ffbf78"); _luz.omni_range = 14.0
		return
	var c := Fadas.CORES[clampi(qual, 1, 4) - 1]
	_corpo.mesh = Malha.guardada("jarro_fada%d" % qual, func() -> Mesh:
		var m := Malha.new(); m.varia = 0.03
		m.em(Vector3(0, 0.150, 0)).cilindro(0.034, 0.034, 0.030, 8, Color("#8a5a34")); m.em(Vector3(0, 0.0, 0)).cilindro(0.040, 0.052, 0.014, 9, Color("#c8b48a")); m.em(Vector3(0, 0.134, 0)).cilindro(0.044, 0.030, 0.018, 9, Color("#c8b48a"))
		m.brasa(); m.em(Vector3(0, 0.012, 0)).cilindro(0.050, 0.055, 0.045, 9, Color("#f0a020")); m.em(Vector3(0, 0.057, 0)).cilindro(0.055, 0.044, 0.078, 9, c.lerp(Color("#ffd070"), 0.35))
		m.em(Vector3(0, 0.095, -0.048)).bola(0.020, 6, 4, Color.WHITE.lerp(c, 0.3))
		return m.pronta())
	_halo = Fadas.brilho(c * Color(1, 1, 1, 0.45), 0.55, _corpo); _halo.position = Vector3(0, 0.09, 0)
	_luz.light_color = c.lightened(0.45); _luz.omni_range = 13.0
