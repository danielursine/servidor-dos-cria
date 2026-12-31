class_name LuzDeMao
extends Node3D
## Lanterna no cinto. Acende sozinha onde é escuro: na toca e, de noite, na rua. Uma luz só, sem sombra.

var acesa := false
var _luz: OmniLight3D
var _corpo: MeshInstance3D
var _t := 0.0
var _v := 0.0

static func tem() -> bool: return Jogo.d.marcas.has("lanterna")

func _process(delta: float) -> void:
	_t -= delta; _v += delta
	if _t <= 0.0:
		_t = 0.25; _conferir()
	if _luz and _luz.visible: _luz.light_energy = (1.9 if Ambiente.na_caverna > 0.0 else 0.8) * (1.0 + 0.05 * sin(_v * 11.0) + 0.03 * sin(_v * 27.0))

func _conferir() -> void:
	var tenho := tem()
	if tenho and _corpo == null: _montar()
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
