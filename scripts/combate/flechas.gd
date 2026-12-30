class_name Flechas
## O que a ponta faz no voo e na chegada: rastro da cor dela, chama, gelo, veneno, gosma, dente e Chipre.

const CAUDA := {"fogo": "#ff8a2a", "gelo": "#9ae4ff", "veneno": "#8ad84a", "demoniaco": "#c0284a", "eletrico": "#ffe45a", "vento": "#d8f0ff", "sagrado": "#fff0b0", "sono": "#c09aff"}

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
	g.ponta = ponta(fl)
	g.cor = c
	var bebe := FabricaItem.efeito(fl, "vampiro")
	p.ao_acertar = func(pos: Vector3, alvo: Node3D) -> void: chegar(pos, alvo, g, bebe)

static func chegar(pos: Vector3, alvo: Node3D, g: Dictionary, bebe: float) -> void:
	var nat: Dictionary = g.naturezas
	var j: Jogador = Jogo.jogador
	var chao := Vector3(pos.x, Jogo.mundo.altura(pos.x, pos.z), pos.z)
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
