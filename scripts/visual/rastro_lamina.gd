class_name RastroLamina
extends MeshInstance3D
## Fita que segue a pontinha da arma de verdade: guarda onde ela esteve e costura uma curva lisa.

const COSTURA := 4       ## pedaços entre duas amostras

var vida := 0.15
var _pts: Array = []     ## [ponta, meio, idade]
var _im := ImmediateMesh.new()
var _mt := ShaderMaterial.new()

func _ready() -> void:
	top_level = true
	add_to_group("lembra_lugar")
	global_transform = Transform3D.IDENTITY      # os pontos já vêm em coordenadas do mundo
	mesh = _im
	_mt.shader = load("res://recursos/sombreadores/rastro.gdshader")
	material_override = _mt
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3.ONE * -500, Vector3.ONE * 1000)
	visible = false

func deslocar(d: Vector3) -> void: for p: Array in _pts: p[0] += d; p[1] += d

func comecar(cores: Array, forte: bool) -> void:
	_pts.clear()
	vida = 0.30 if forte else 0.16
	_mt.set_shader_parameter("cor", cores[0])
	_mt.set_shader_parameter("cor2", cores[1])
	_mt.set_shader_parameter("forte", 1.0 if forte else 0.0)

## Um passo. `ligado` acrescenta a posição de agora; desligado, o rastro só termina de sumir.
func passar(delta: float, ligado: bool, ponta := Vector3.ZERO, meio := Vector3.ZERO) -> void:
	if not ligado and _pts.is_empty(): return
	for p: Array in _pts: p[2] += delta / vida
	while not _pts.is_empty() and _pts[0][2] >= 1.0: _pts.pop_front()
	if ligado: _pts.append([ponta, meio, 0.0])
	_im.clear_surfaces()
	visible = _pts.size() > 1
	if not visible: return
	_im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var n := _pts.size()
	for i in n - 1:
		var a: Array = _pts[maxi(i - 1, 0)]; var b: Array = _pts[i]; var c: Array = _pts[i + 1]; var d: Array = _pts[mini(i + 2, n - 1)]
		for k in (COSTURA + 1 if i == n - 2 else COSTURA):
			var t := float(k) / COSTURA
			var idade := lerpf(b[2], c[2], t)
			_im.surface_set_uv(Vector2(idade, 1.0)); _im.surface_add_vertex((b[0] as Vector3).cubic_interpolate(c[0], a[0], d[0], t))
			_im.surface_set_uv(Vector2(idade, 0.0)); _im.surface_add_vertex((b[1] as Vector3).cubic_interpolate(c[1], a[1], d[1], t))
	_im.surface_end()

## [cor nova, cor velha] do rastro: o que está na lâmina manda; sem nada, manda o metal.
static func cores_de(a: Dictionary, untado: Dictionary) -> Array:
	var nat := FabricaItem.naturezas_golpe(a) if not a.is_empty() else {}
	if int(untado.get("golpes", 0)) > 0:
		if untado.get("slime", false): return [Color("#8cf53a"), Color("#2f9a3a")]
		nat = nat.duplicate(); nat[untado.nat] = float(nat.get(untado.nat, 0.0)) + float(untado.forca)
	if Vampiro.ativo() and a.get("uid") == Jogo.equipado("arma").get("uid"): return [Color("#ff2a48"), Color("#3a0a24")]
	if a.has("lenda"): return [Color(Lendas.TODAS[a.lenda].luz), Color(Lendas.TODAS[a.lenda].fundo)]
	var mais := ""; var pico := 0.12
	for n: String in nat:
		if float(nat[n]) > pico: pico = nat[n]; mais = n
	match mais:
		"veneno": return [Color("#a83cff"), Color("#4fd040")]
		"fogo": return [Color("#ff9020"), Color("#e03a10")]
	if mais == "" and FabricaItem.efeito(a, "vampiro") > 0.0: return [Color("#ff2a48"), Color("#5a0a1c")]
	var mat := ""
	if not a.is_empty() and a.has("partes"):
		for p: Dictionary in a.partes.values():
			var q: String = p.get("props", {}).get("principal", "")
			if "mercurio" in q or "prata" in q: mat = q
	if mat != "" and mais == "": return [Color("#f2f7ff"), Color("#aab8ca")]
	if mais != "" and Dados.naturezas.has(mais):
		var c := Color(Dados.naturezas[mais].cor)
		return [c.lightened(0.25), c]
	return [Color("#c4dcff"), Color("#5f92f0")]
