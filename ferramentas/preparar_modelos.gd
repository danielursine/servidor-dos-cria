extends Node
## Lê os modelos que o Daniel mandou (pasta em ELENCO, fora do projeto) e grava em recursos/modelos/
## só o que o jogo usa: malha junta, leve, já nas nossas cores. Essa pasta NÃO vai para o Git (licenças em
## docs/ASSET_CREDITS.md). Sem ela o jogo roda com os modelos feitos em código.
##   ELENCO=<pasta> xvfb-run godot res://ferramentas/preparar_modelos.tscn [-- so=goblin,javali]

const SAIDA := "res://recursos/modelos/"
var so := PackedStringArray()

func _ready() -> void:
	for a in OS.get_cmdline_user_args(): if a.begins_with("so="): so = a.substr(3).split(",")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SAIDA))
	for f: String in ["goblin", "javali", "slime", "espadas", "nautilia", "bestas", "gregos"]:
		if so.is_empty() or f in so: call(f)
	print("FIM preparar")
	get_tree().quit()

func pasta() -> String: return OS.get_environment("ELENCO") + "/"

func abrir(arq: String) -> Node3D:
	var fbx := arq.ends_with("fbx")
	var d: GLTFDocument = FBXDocument.new() if fbx else GLTFDocument.new()
	var s: GLTFState = FBXState.new() if fbx else GLTFState.new()
	if d.append_from_file(pasta() + arq, s) != OK: push_error("não abriu " + arq); return Node3D.new()
	return d.generate_scene(s)

func imagem(arq: String, lado: int) -> ImageTexture:
	var i := Image.load_from_file(pasta() + arq)
	if i.is_compressed(): i.decompress()
	i.convert(Image.FORMAT_RGB8)
	i.resize(lado, lado, Image.INTERPOLATE_LANCZOS)
	i.generate_mipmaps()
	return ImageTexture.create_from_image(i)

func gravar(r: Resource, nome: String) -> void:
	var e := ResourceSaver.save(r, SAIDA + nome, ResourceSaver.FLAG_COMPRESS)
	print("%s  %s  %d KB" % ["ok" if e == OK else "ERRO", nome, FileAccess.get_file_as_bytes(SAIDA + nome).size() / 1024])

func malhas(n: Node) -> Array: return n.find_children("*", "MeshInstance3D", true, false)
func no_mundo(n: Node) -> Transform3D:
	var t := Transform3D()
	while n is Node3D: t = (n as Node3D).transform * t; n = n.get_parent()
	return t

## Reduz até caber em `alvo` triângulos; os níveis mais leves ficam como LOD da própria malha.
func leve(arr: Array, alvo: int, extra := 0) -> ArrayMesh:
	var im := ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, null, "", extra)
	im.generate_lods(60.0, 25.0, [])
	var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]; var antes := ix.size() / 3; var lods := {}
	for i in im.get_surface_lod_count(0):
		var l := im.get_surface_lod_indices(0, i)
		if ix.size() / 3 > alvo and l.size() > 60: ix = l
		elif l.size() < ix.size() * 0.75: lods[im.get_surface_lod_size(0, i)] = l
	# Larga os vértices que ninguém mais usa.
	var novo := {}; var ordem := PackedInt32Array(); var ni := PackedInt32Array(); ni.resize(ix.size())
	for i in ix.size():
		if not novo.has(ix[i]): novo[ix[i]] = ordem.size(); ordem.append(ix[i])
		ni[i] = novo[ix[i]]
	var total: int = arr[Mesh.ARRAY_VERTEX].size(); var a2 := []; a2.resize(Mesh.ARRAY_MAX)
	for q in Mesh.ARRAY_INDEX:
		if arr[q] == null: continue
		var k: int = arr[q].size() / total; var v: Variant = arr[q].duplicate(); v.resize(ordem.size() * k)
		for i in ordem.size(): for w in k: v[i * k + w] = arr[q][ordem[i] * k + w]
		a2[q] = v
	a2[Mesh.ARRAY_INDEX] = ni
	var l2 := {}
	for t: float in lods:
		var l := PackedInt32Array(); var falta := false
		for i: int in lods[t]:
			if not novo.has(i): falta = true; break
			l.append(novo[i])
		if not falta: l2[t] = l
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a2, [], l2, extra)
	print("   %d -> %d triângulos, %d níveis" % [antes, ni.size() / 3, l2.size()])
	return m

## Junta várias malhas num só conjunto de arrays (cor por vértice no lugar de material).
func juntar(partes: Array) -> Array:
	var r := []; r.resize(Mesh.ARRAY_MAX)
	var v := PackedVector3Array(); var n := PackedVector3Array(); var c := PackedColorArray(); var uv := PackedVector2Array(); var ix := PackedInt32Array(); var bo := PackedInt32Array(); var pe := PackedFloat32Array()
	for p: Dictionary in partes:
		var a: Array = p.arr; var t: Transform3D = p.get("tr", Transform3D()); var b0 := v.size(); var q: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var nb := t.basis.inverse().transposed()
		for i in q.size():
			v.append(t * q[i]); n.append((nb * (a[Mesh.ARRAY_NORMAL] as PackedVector3Array)[i]).normalized())
			c.append(p.cor.call(i))
			uv.append((a[Mesh.ARRAY_TEX_UV] as PackedVector2Array)[i] if a[Mesh.ARRAY_TEX_UV] else Vector2.ZERO)
		if a[Mesh.ARRAY_INDEX]: for i: int in a[Mesh.ARRAY_INDEX]: ix.append(b0 + i)
		else: for i in q.size(): ix.append(b0 + i)
		if a[Mesh.ARRAY_BONES]:
			for i: int in a[Mesh.ARRAY_BONES]: bo.append(i + int(p.osso))
			pe.append_array(PackedFloat32Array(Array(a[Mesh.ARRAY_WEIGHTS])))
	r[Mesh.ARRAY_VERTEX] = v; r[Mesh.ARRAY_NORMAL] = n; r[Mesh.ARRAY_COLOR] = c; r[Mesh.ARRAY_TEX_UV] = uv; r[Mesh.ARRAY_INDEX] = ix
	if not bo.is_empty(): r[Mesh.ARRAY_BONES] = bo; r[Mesh.ARRAY_WEIGHTS] = pe
	return r

## A mesma rampa de três cores do sombreador, assada no vértice.
static func rampa(o: Color, e: Color, m: Color, c: Color, tinge: float, ganho: float, meio: float) -> Color:
	var li := o.srgb_to_linear()
	var l := clampf((li.r * 0.299 + li.g * 0.587 + li.b * 0.114) * ganho, 0.0, 1.0)
	var r := e.srgb_to_linear().lerp(m.srgb_to_linear(), l / meio) if l < meio else m.srgb_to_linear().lerp(c.srgb_to_linear(), (l - meio) / (1.0 - meio))
	return Color(li.r * ganho, li.g * ganho, li.b * ganho).lerp(r, tinge).linear_to_srgb().clamp()

const PELES := [["#2c3a1c", "#7d9a48", "#c6cf86"], ["#24303a", "#5d8a86", "#b6d2b8"]]
const PANOS := [["#2a1a14", "#7a4a2c", "#b98a58", "#2a1230", "#7a3560", "#b8607e"], ["#1c1a22", "#4b4658", "#8c86a0", "#3a1414", "#a8402c", "#e08a4a"]]

func goblin() -> void:
	var n := abrir("goblin.glb")
	var esq: Skeleton3D = n.find_children("*", "Skeleton3D", true, false)[0]
	var pele := Skin.new(); var bases := []
	for m: MeshInstance3D in malhas(n):
		bases.append(pele.get_bind_count())
		for i in m.skin.get_bind_count():
			pele.add_bind(m.skin.get_bind_bone(i) if m.skin.get_bind_name(i) == &"" else esq.find_bone(m.skin.get_bind_name(i)), m.skin.get_bind_pose(i))
	for v in 2:
		var partes := []; var k := 0
		for m: MeshInstance3D in malhas(n):
			var a := m.mesh.surface_get_arrays(0); var cor: PackedColorArray = a[Mesh.ARRAY_COLOR]; var nome := str(m.name)
			var r: Array = PELES[v] + [0.92, 1.25, 0.42] if nome == "body" else PANOS[v].slice(3) + [0.95, 2.6, 0.35] if nome.contains("sash") or nome.contains("cap") else PANOS[v].slice(0, 3) + [0.9, 2.6, 0.35]
			partes.append({"arr": a, "osso": bases[k], "cor": func(i: int) -> Color: return rampa(cor[i], Color(r[0]), Color(r[1]), Color(r[2]), r[3], r[4], r[5])})
			k += 1
		gravar(leve(juntar(partes), 5000), "goblin_%d.res" % v)
	var mi: Array = malhas(n)
	for m: MeshInstance3D in mi.slice(1): m.free()
	mi[0].name = "Corpo"; mi[0].mesh = null; mi[0].skin = pele
	empacotar(n, "goblin.scn")

func empacotar(n: Node, nome: String) -> void:
	for f: Node in n.find_children("*", "", true, false): f.owner = n
	for a: AnimationPlayer in n.find_children("*", "AnimationPlayer", true, false):
		for k in a.get_animation_list(): a.get_animation(k).loop_mode = Animation.LOOP_LINEAR if k.to_lower() in ["idle", "run", "walk"] else Animation.LOOP_NONE
	var p := PackedScene.new(); p.pack(n); gravar(p, nome); n.free()

func javali() -> void:
	var n := abrir("javali.fbx"); var m: MeshInstance3D = malhas(n)[0]
	var a := m.mesh.surface_get_arrays(0)
	gravar(leve(a, 4600), "javali_0.res")
	gravar(imagem("T_Boar_Diffuse_Blue.png", 512), "javali_tinta.res")
	m.name = "Corpo"; m.mesh = null; m.material_override = null
	empacotar(n, "javali.scn")

func slime() -> void:
	var n := abrir("Astral_Slime.fbx"); var partes := []
	for m: MeshInstance3D in malhas(n):
		if m.name in ["display", "cage"]: continue
		var a := m.mesh.surface_get_arrays(0)
		var alvo: int = {"astralField_low": 900, "bones_low": 700, "upperSkull_low": 500}.get(str(m.name), 9999)
		if a[Mesh.ARRAY_INDEX].size() / 3 > alvo: a = leve(a, alvo).surface_get_arrays(0)
		partes.append({"arr": a, "tr": no_mundo(m), "cor": func(_i: int) -> Color: return Color.WHITE})
	# De frente para -Z, com 1 m de altura e o pé no chão.
	var j := juntar(partes); var cx := AABB(j[0][0], Vector3.ZERO)
	for p: Vector3 in j[0]: cx = cx.expand(p)
	var t := Transform3D(Basis(Vector3.UP, PI / 2)) * Transform3D(Basis.from_scale(Vector3.ONE / cx.size.y), Vector3.ZERO) * Transform3D(Basis(), -Vector3(cx.get_center().x, cx.position.y, cx.get_center().z))
	for i in j[0].size(): j[0][i] = t * (j[0][i] as Vector3); j[1][i] = (t.basis * (j[1][i] as Vector3)).normalized()
	gravar(leve(j, 9999), "slime_0.res")
	gravar(imagem("Slime_low_M_Slime_Diffuse.png", 512), "slime_tinta.res")
	n.free()

const ESPADAS := {"BloodSword_Mesh": ["BloodSword_Mat1", "png", "", "sangue"], "ThinSword_Mesh": ["ThinSword_Mat", "png", "png", "aurora"], "SunSword_Mesh": ["SunSword_Mat", "png", "", "sol"], "MeteorSword_Mesh": ["MeteorSword_Mat", "png", "png", "meteoro"],
	"IceSword_Mesh": ["IceSword_Mat", "png", "png", "gelo"], "SpaceSword_Mesh": ["PointySword_Mat", "jpg", "jpg", "vazio"], "polySurface124": ["LavaSword_Mat", "png", "png", "lava"]}

func espadas() -> void:
	var n := abrir("esp/Swords_Group.fbx")
	for m: MeshInstance3D in malhas(n):
		var e: Array = ESPADAS[str(m.name)]
		var a := m.mesh.surface_get_arrays(0); var t := no_mundo(m)
		a = juntar([{"arr": a, "tr": t, "cor": func(_i: int) -> Color: return Color.WHITE}])
		var cx := AABB(a[0][0], Vector3.ZERO)
		for p: Vector3 in a[0]: cx = cx.expand(p)
		var giro := Basis(Vector3.UP, PI / 2) if cx.size.z > cx.size.x and e[3] != "meteoro" else Basis()
		for i in a[0].size(): a[0][i] = giro * ((a[0][i] as Vector3) - Vector3(cx.get_center().x, cx.position.y, cx.get_center().z)) / cx.size.y; a[1][i] = giro * (a[1][i] as Vector3)
		gravar(leve(a, 3200), "espada_%s.res" % e[3])
		gravar(imagem("esp/%s_Base_Color.%s" % [e[0], e[1]], 512), "espada_%s_tinta.res" % e[3])
		if e[2] != "": gravar(imagem("esp/%s_Emissive.%s" % [e[0], e[2]], 256), "espada_%s_luz.res" % e[3])
	n.free()

func nautilia() -> void:
	var n := abrir("A_Nautilia.fbx"); var m: MeshInstance3D = malhas(n)[0]
	var a := juntar([{"arr": m.mesh.surface_get_arrays(0), "tr": no_mundo(m), "cor": func(_i: int) -> Color: return Color.WHITE}])
	for i in a[0].size(): a[0][i] = (a[0][i] as Vector3) / 1.676342
	gravar(leve(a, 3600), "espada_nautilia.res")
	gravar(imagem("M_Nautilia_Albedo.png", 512), "espada_nautilia_tinta.res")
	n.free()

## A textura do pacote não veio no zip: madeira e ferro nossos, pela posição na paleta. Cano para +Y.
func bestas() -> void:
	for v in 2:
		var n := abrir(["crossbow_1handed.gltf", "crossbow_2handed.gltf"][v]); var m: MeshInstance3D = malhas(n)[0]
		var k := Malha.new(); var a := m.mesh.surface_get_arrays(0); var t := Transform3D(Basis(Vector3.RIGHT, -PI / 2)) * no_mundo(m)
		var p: PackedVector3Array = a[0]; var uv: PackedVector2Array = a[4]; var ix: PackedInt32Array = a[12]
		for i in range(0, ix.size(), 3):
			var c := uv[ix[i]]; var cor := Color("#8a5a34"); k.tex("gaia_madeira_casa", 0.8)
			if c.x > 0.5: cor = Color("#8d929c"); k.tex("comum_metal_ferro", 0.7)
			if c.y < 0.25: cor = Color("#d9c49a"); k.tex()
			k.tri(t * p[ix[i]], t * p[ix[i + 1]], t * p[ix[i + 2]], cor)
		var am := k.pronta(); am.surface_set_material(0, null)
		gravar(am, "besta_%d.res" % v); n.free()

const MARMORE := {"marble": "#f3cfcb", "marble light": "#fbeee8", "marble dark": "#dba9a8", "warm white": "#f6e4d8", "mid grey": "#c0a5a4", "terracotta": "#d9707f", "aegean blue": "#4f9a63", "aegean blue dark": "#2f7a5a", "dark wood": "#7a4638", "soot black": "#4a2a3a", "olive green": "#e58bb0"}

## Prédio grego: todas as peças numa malha só, no mármore rosado de Vênus.
func gregos() -> void:
	for g: Array in [["templo-grego.glb", 0.36, "templo"], ["stoa-grega.glb", 0.36, "stoa"], ["terraco-grego.glb", 0.30, "terraco"]]:
		var k := Malha.new(); k.varia = 0.035
		var n := abrir(g[0])
		for q: MeshInstance3D in malhas(n):
			var tr := no_mundo(q)
			for s in q.mesh.get_surface_count():
				var nome: String = q.mesh.surface_get_material(s).resource_name
				var parede := str(q.name).begins_with("cella") or str(q.name).begins_with("wall")
				if nome.begins_with("marble") or nome in ["warm white", "mid grey"]: k.tex("mercurio_parede_pedra-clara" if parede else "gaia_parede_reboco-creme", 0.95)
				elif nome == "terracotta": k.tex("gaia_telhado_telha-barro", 0.95)
				elif nome == "dark wood": k.tex("gaia_madeira_casa", 0.8)
				elif nome == "olive green": k.tex("gaia_parede_reboco-creme", 0.95)
				else: k.tex()
				var a := q.mesh.surface_get_arrays(s); var v: PackedVector3Array = a[0]
				var ix: PackedInt32Array = a[12] if a[12] else PackedInt32Array(range(v.size()))
				for i in range(0, ix.size(), 3): k.tri(tr * v[ix[i]] * g[1], tr * v[ix[i + 1]] * g[1], tr * v[ix[i + 2]] * g[1], Color(MARMORE.get(nome, "#ff00ff")))
		var am := k.pronta(); am.surface_set_material(0, null)
		gravar(am, "grego_%s.res" % g[2]); n.free()
