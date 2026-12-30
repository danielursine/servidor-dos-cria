class_name Flechas
## O que a ponta faz no voo e na chegada: rastro da cor dela, chama, gelo, veneno, gosma, dente e Chipre.

const CAUDA := {"fogo": "#ff8a2a", "gelo": "#9ae4ff", "veneno": "#8ad84a", "demoniaco": "#c0284a", "eletrico": "#ffe45a", "vento": "#d8f0ff", "sagrado": "#fff0b0", "sono": "#c09aff"}

const fumo := {"fogo": ["#ff9a3a", 0.085], "veneno": ["#a060e0", 0.09], "sono": ["#c9a8ff", 0.08], "prata": ["#eef4ff", 0.035], "gosma": ["#8a6cff", 0.06]}
static func rastro_de(fl: Dictionary) -> String:
	match ponta(fl):
		"gosma": return "gosma"
		"minerio_mercurio": return "prata"
		"cogumelo_sonho", "cogumelo": return "sono"
	return Materiais.dominante(FabricaItem.naturezas_golpe(fl), 0.15)

## Fere, empurra ou adormece quem está em volta de onde a flecha bateu.
static func _em_volta(pos: Vector3, r: float, menos: Node, g: Dictionary, j: Jogador) -> void:
	g.merge({"origem": pos, "autor": j, "longe": true, "cor": Color.WHITE})
	for a: Node in Engine.get_main_loop().get_nodes_in_group("alvo"):
		if a != menos and a.vivo() and (a as Node3D).global_position.distance_to(pos) < r + float(a.raio): a.levar_golpe(g.duplicate(true))

static func _nuvem(pos: Vector3, cor: Color) -> void:
	for i in 3: Efeitos.estouro(pos + Vector3(randf_range(-0.5, 0.5), 0.2 + i * 0.2, randf_range(-0.5, 0.5)), cor.lightened(0.12 * i), 9, 1.3, 0.20, -1.2)

static func ponta(fl: Dictionary) -> String: return str(fl.partes.ponta.props.principal)

static func cor(fl: Dictionary) -> Color:
	match ponta(fl):
		"gosma": return Color("#8a6cff")
		"dente_morcego": return Color("#ff5a78")
		"chipre": return Color("#ff9ab8")
	var d := Materiais.dominante(FabricaItem.naturezas_golpe(fl), 0.15)
	return Color(CAUDA.get(d, "#fff4dc"))

static func vestir(p: Projetil, fl: Dictionary, g: Dictionary) -> void:
	var c := cor(fl)
	var cauda := MeshInstance3D.new()
	cauda.mesh = Malha.guardada("cauda_flecha", func() -> Mesh:
		var arr := []; arr.resize(Mesh.ARRAY_MAX)
		var v := PackedVector3Array(); var cs := PackedColorArray()
		for i in 2:       # duas fitas em cruz: aparece de qualquer lado
			var l := Vector3(0.028, 0, 0) if i == 0 else Vector3(0, 0.028, 0)
			for q: Array in [[l, 1.0], [-l, 1.0], [Vector3(0, 0, 2.4), 0.0]]: v.append(q[0] + Vector3(0, 0, 0.1)); cs.append(Color(1, 1, 1, q[1] * 0.55))
		arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_COLOR] = cs
		var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		return m)
	var mt := StandardMaterial3D.new()
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; mt.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mt.cull_mode = BaseMaterial3D.CULL_DISABLED; mt.vertex_color_use_as_albedo = true; mt.albedo_color = c
	cauda.material_override = mt
	cauda.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.add_child(cauda)
	if fumo.has(rastro_de(fl)): p.add_child(Efeitos.rastro_continuo(Color(fumo[rastro_de(fl)][0]), 14, 0.45, 0.5, fumo[rastro_de(fl)][1], -0.8))
	g.ponta = ponta(fl)
	g.cor = c
	var bebe := FabricaItem.efeito(fl, "vampiro")
	p.ao_acertar = func(pos: Vector3, alvo: Node3D) -> void: chegar(pos, alvo, g, bebe)

static func chegar(pos: Vector3, alvo: Node3D, g: Dictionary, bebe: float) -> void:
	var nat: Dictionary = g.naturezas
	var j: Jogador = Jogo.jogador
	var chao := Vector3(pos.x, Jogo.mundo.altura(pos.x, pos.z), pos.z)
	var ponta_: String = str(g.ponta)
	if float(nat.get("fogo", 0.0)) > 0.3:
		Efeitos.clarao(pos, Color("#ff8a2a"), 2.2, 0.22); Efeitos.anel(pos, 1.6, Color("#ffb050"), 0.3); Efeitos.estouro(pos, Color("#ff7a22"), 14, 5.5, 0.10, 5.0); Som.em("explosao", pos, 1.5)
		_em_volta(pos, 1.7, alvo, {"dano": float(g.dano) * 0.35, "naturezas": {"fogo": 0.3}, "empurra": 3.0}, j)
	if float(nat.get("veneno", 0.0)) > 0.3: _nuvem(pos, Color("#a060e0"))
	if ponta_ == "gosma": Efeitos.anel(pos, 2.2, Color("#8a6cff"), 0.35); _em_volta(pos, 2.2, null, {"dano": 0.5, "naturezas": {}, "empurra": 9.0}, j)
	if ponta_ == "minerio_mercurio": Efeitos.estouro(pos, Color("#eef4ff"), 16, 6.5, 0.05, 6.0); Efeitos.clarao(pos, Color("#dfe9ff"), 1.3, 0.16); Som.em("metal_frio", pos, 1.3)
	if ponta_ in ["cogumelo_sonho", "cogumelo"]: _nuvem(pos, Color("#c09aff")); _em_volta(pos, 1.6, null, {"dano": 0.3, "naturezas": {"sono": 1.0}, "empurra": 0.0}, j)
	if ponta_ == "chipre": Efeitos.coracoes(pos, 6)
	if float(nat.get("fogo", 0.0)) > 0.3: Poca.criar(chao, 1.1, 3.0, 1.6, j, {"fogo": 0.35}, Color("#ff7a22"))
	elif float(nat.get("veneno", 0.0)) > 0.3: Poca.criar(chao, 1.2, 3.5, 0.8, j, {"veneno": 0.5}, Color("#7ac83a"))
	elif str(g.ponta) == "gosma":
		Poca.criar(chao, 1.5, 4.0, 0.3, j, {"gelo": 0.45}, Color("#8a6cff"))
		Som.em("visgo", pos)
	if float(nat.get("gelo", 0.0)) > 0.3: Efeitos.estouro(pos, Color("#c8f2ff"), 10, 3.4, 0.09); Som.em("chiado", pos, 1.8)
	if alvo and bebe > 0.0 and is_instance_valid(j) and not j.morto:
		var q := minf(float(g.dano) * 0.2 * bebe + 0.5, 2.0 + 4.0 * bebe)
		j.curar(q, false)
		Efeitos.fio(pos, j, 1.15)
		Efeitos.numero(j.global_position + Vector3.UP * 2.0, maxf(1.0, q), false, Color("#ff7a8a"))
		Som.tocar("succao")
