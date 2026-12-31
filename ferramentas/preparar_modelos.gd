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
	for f: String in ["goblin", "javali", "slime", "espadas", "nautilia", "bestas", "gregos", "bichos", "insetos", "macaco", "slime_longe"]:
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

## Malha de longe e de sombra: junta os vértices vizinhos numa grade, cada vez mais grossa, até caber em `alvo`.
func tosca(arr: Array, alvo: int) -> ArrayMesh:
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]; var ns: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]; var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var cx := AABB(vs[ix[0]], Vector3.ZERO)
	for i in ix: cx = cx.expand(vs[i])
	var lado := cx.get_longest_axis_size(); var ni := PackedInt32Array(); var grupo := {}
	for passo in 40:
		var cel := lado / (64.0 * pow(0.92, passo)); var dono := {}; grupo = {}; ni = PackedInt32Array(); var visto := {}
		for t in range(0, ix.size(), 3):
			var q := [0, 0, 0]
			for k in 3:
				var i := ix[t + k]; var n := ns[i]
				var c := Vector4i(roundi(vs[i].x / cel), roundi(vs[i].y / cel), roundi(vs[i].z / cel), int(n.x > 0.0) + 2 * int(n.y > 0.0) + 4 * int(n.z > 0.0))
				if not dono.has(c): dono[c] = i; grupo[i] = {}
				grupo[dono[c]][i] = true
				q[k] = dono[c]
			if vs[q[0]] == vs[q[1]] or vs[q[1]] == vs[q[2]] or vs[q[0]] == vs[q[2]]: continue
			var ch := [q[0], q[1], q[2]]; ch.sort()
			if visto.has(ch): continue
			visto[ch] = true; ni.append_array(q)
		if ni.size() / 3 <= alvo: break
	# Cada vértice que ficou vale pela média do grupo: sem isso a cara vira cacos.
	var a := arr.duplicate(); a[Mesh.ARRAY_INDEX] = ni
	var v2 := vs.duplicate(); var n2 := ns.duplicate(); var cs: Variant = arr[Mesh.ARRAY_COLOR]; var c2: Variant = cs.duplicate() if cs else null
	for i: int in grupo:
		var p := Vector3.ZERO; var n := Vector3.ZERO; var c := Color(0, 0, 0, 0); var q := float(grupo[i].size())
		for w: int in grupo[i]:
			p += vs[w]; n += ns[w]
			if cs: c += cs[w]
		v2[i] = p / q; n2[i] = n.normalized() if n.length() > 0.01 else ns[i]
		if cs: c2[i] = c / q
	a[Mesh.ARRAY_VERTEX] = v2; a[Mesh.ARRAY_NORMAL] = n2
	if cs: a[Mesh.ARRAY_COLOR] = c2
	return leve(a, 99999)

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
		var todas := juntar(partes)
		gravar(leve(todas, 5000), "goblin_%d.res" % v); gravar(tosca(todas, 1700), "goblin_%d_longe.res" % v)
	var mi: Array = malhas(n)
	for m: MeshInstance3D in mi.slice(1): m.free()
	mi[0].name = "Corpo"; mi[0].mesh = null; mi[0].skin = pele
	empacotar(n, "goblin.scn")

func empacotar(n: Node, nome: String) -> void:
	for f: Node in n.find_children("*", "", true, false): f.owner = n
	for a: AnimationPlayer in n.find_children("*", "AnimationPlayer", true, false):
		for k in a.get_animation_list(): a.get_animation(k).loop_mode = Animation.LOOP_LINEAR if k.to_lower() in ["idle", "run", "walk", "jump_idle"] else Animation.LOOP_NONE
	var p := PackedScene.new(); p.pack(n); gravar(p, nome); n.free()

func javali() -> void:
	var n := abrir("javali.fbx"); var m: MeshInstance3D = malhas(n)[0]
	var a := m.mesh.surface_get_arrays(0)
	gravar(leve(a, 4600), "javali_0.res"); gravar(tosca(a, 1700), "javali_0_longe.res")
	gravar(imagem("T_Boar_Diffuse_Blue.png", 512), "javali_tinta.res")
	m.name = "Corpo"; m.mesh = null; m.material_override = null
	empacotar(n, "javali.scn")

## O slime de longe e da sombra: sai do próprio slime pronto.
func slime_longe() -> void:
	gravar(tosca((load("res://recursos/modelos/slime_0.res") as Mesh).surface_get_arrays(0), 1300), "slime_0_longe.res")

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

## Lebre, pomba e cordeiro de Vênus: mesma malha do pacote, nas nossas cores.
const BICHOS := {"lebre": ["mountain-hare-base.glb", "#5a3a34", "#d8b89c", "#fff6ea", 0.62, 1.05, 0.40], "pomba": ["pigeon-base.glb", "#c98a9c", "#f4dcd8", "#fffaf4", 0.90, 3.2, 0.36], "cordeiro": ["sheep-base.glb", "#6a3a48", "#f0c4c0", "#fff6ee", 0.94, 1.25, 0.45]}

func bichos() -> void:
	for b: String in BICHOS:
		var r: Array = BICHOS[b]
		var n := abrir(r[0]); var m: MeshInstance3D = malhas(n)[0]
		var partes := []
		for s in m.mesh.get_surface_count():
			var a := m.mesh.surface_get_arrays(s); var mt: Material = m.mesh.surface_get_material(s)
			var fixa: Color = (mt as BaseMaterial3D).albedo_color if mt is BaseMaterial3D else Color.WHITE
			var cs: Variant = a[Mesh.ARRAY_COLOR]
			partes.append({"arr": a, "osso": 0, "cor": func(i: int) -> Color:
				var o: Color = cs[i] if cs else fixa
				# Bico, pé e olho guardam a cor deles.
				if b == "pomba" and o.r > o.g * 2.0 and o.r > 0.4 or o.get_luminance() < 0.03 and b != "cordeiro": return o
				return rampa(o, Color(r[1]), Color(r[2]), Color(r[3]), r[4], r[5], r[6])})
		var arr := juntar(partes)
		if b == "cordeiro": _la(arr, m, n.find_children("*", "Skeleton3D", true, false)[0])
		gravar(leve(arr, 9999), b + "_0.res"); gravar(tosca(arr, {"cordeiro": 1700, "lebre": 900}.get(b, 600)), b + "_0_longe.res")
		m.name = "Corpo"; m.mesh = null; m.material_override = null
		empacotar(n, b + ".scn")

## Aranha da toca, Aranha Rainha e abelha: a pintura do pacote troca de cor por papel (corpo escuro, listra viva).
const INSETOS := {"aranha": ["tarantula-base.glb", "#3a2850", "#6f5288", "#a8e04a", 4.2], "rainha": ["tarantula-base.glb", "#3a1a34", "#7a3a62", "#ff5a4a", 4.2], "abelha": ["honeybee-base.glb", "#3a2418", "#6a4526", "#ffb828", 0.36]}

func insetos() -> void:
	for b: String in INSETOS:
		var r: Array = INSETOS[b]
		var n := abrir(r[0]); var m: MeshInstance3D = malhas(n)[0]
		var partes := []
		for s in m.mesh.get_surface_count():
			var a := m.mesh.surface_get_arrays(s); var mt: Material = m.mesh.surface_get_material(s)
			var fixa: Color = (mt as BaseMaterial3D).albedo_color if mt is BaseMaterial3D else Color.WHITE
			var cs: Variant = a[Mesh.ARRAY_COLOR]; var ns: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
			partes.append({"arr": a, "osso": 0, "cor": func(i: int) -> Color:
				var o: Color = cs[i] if cs else fixa
				if o.r > 0.25 and o.r > o.b * 1.8: return Color(r[3]).lerp(Color(r[3]).lightened(0.25), clampf(ns[i].y, 0.0, 1.0))
				if o.get_luminance() > 0.55: return Color("#fff6e0")
				return Color(r[1]).lerp(Color(r[2]), clampf(ns[i].y * 0.6 + 0.45, 0.0, 1.0))})
		var arr := juntar(partes); var esq: Skeleton3D = n.find_children("*", "Skeleton3D", true, false)[0]
		if b == "rainha": _coroar(arr, m, esq)
		gravar(leve(arr, 9999), b + "_0.res"); gravar(tosca(arr, 800), b + "_0_longe.res")
		m.name = "Corpo"; m.mesh = null; m.material_override = null
		n.scale = Vector3.ONE * float(r[4])
		empacotar(n, b + ".scn")

## Coroa de cristal na cabeça e pedras de Vênus cravadas no abdome.
func _coroar(arr: Array, m: MeshInstance3D, esq: Skeleton3D) -> void:
	var chao := no_mundo(esq)
	var em := func(o: String) -> Vector3: return (chao * esq.get_bone_global_rest(esq.find_bone(o))).origin
	var bac: Vector3 = em.call("Hips"); var abd: Vector3 = em.call("Abdomen"); var pal: Vector3 = (em.call("LeftPedipalp") + em.call("RightPedipalp")) * 0.5
	print("   ossos: bacia ", bac, " abdome ", abd, " boca ", pal)
	var h := Malha.new(); h.varia = 0.06
	var cab := bac.lerp(pal, 0.55) + Vector3(0, 0.030, 0)
	for i in 7:
		var a := lerpf(-1.25, 1.25, i / 6.0); var alto := 0.046 - 0.012 * absf(i - 3.0)  * 0.6
		h.em(cab + Vector3(sin(a) * 0.026, 0.0, -0.012 * cos(a)), Vector3(-14, 0, -rad_to_deg(a) * 0.55)).cilindro(0.0062, 0.0008, alto, 5, Color("#ffd86a"))
	h.em(cab + Vector3(0, 0.012, 0.004)).bola(0.0085, 6, 4, Color("#ff9ac0"))
	grudar(arr, h, m, esq, "Hips")
	var k := Malha.new(); k.varia = 0.08; var tras := (abd - bac).normalized()
	for i in 9:
		var a := (i % 3 - 1) * 0.55; var u := 0.012 + 0.026 * (i / 3)
		k.em(abd + tras * u + Vector3(sin(a) * 0.040, 0.030 + 0.012 * cos(a), 0), Vector3(-12 + 9 * (i % 2), i * 40, -rad_to_deg(a))).cilindro(0.009, 0.001, 0.040 - 0.004 * (i / 3), 5, Color("#ff8a9c").lerp(Color("#ffd0c0"), (i % 3) * 0.3))
	grudar(arr, k, m, esq, "Abdomen")

## Lã em cachos por cima do corpo liso do pacote, topete e rabinho de pompom.
func _la(arr: Array, m: MeshInstance3D, esq: Skeleton3D) -> void:
	var chao := no_mundo(esq)
	var em := func(o: String) -> Vector3: return (chao * esq.get_bone_global_rest(esq.find_bone(o))).origin
	var bac: Vector3 = em.call("Hips"); var peito: Vector3 = em.call("Chest"); var cab: Vector3 = em.call("Head")
	for lado: Array in [["Hips", 0.0, 0.5], ["Chest", 0.5, 1.0]]:
		var h := Malha.new(); h.varia = 0.04
		for i in 5:
			var k := lerpf(lado[1], lado[2], i / 5.0); var c := bac.lerp(peito + (peito - bac) * 0.25, k)
			for q in 9:
				var a := (q + 0.5 * (i % 2)) * TAU / 9.0
				if cos(a) < -0.80: continue
				var o := Vector3(c.x + sin(a) * 0.27, c.y - 0.02 + cos(a) * 0.25, c.z)
				h.em(o, Vector3(i * 40, q * 50, 0)).bola(0.125 + 0.02 * sin(q * 2.7 + i), 6, 4, Color("#f2c3c4").lerp(Color("#fff4ec"), clampf(cos(a) * 0.6 + 0.55, 0.0, 1.0)))
		if lado[0] == "Hips": h.em(bac + Vector3(0, 0.04, (bac - peito).normalized().z * 0.36)).bola(0.10, 8, 6, Color("#fff4ec"))
		grudar(arr, h, m, esq, lado[0])
	var t := Malha.new(); t.varia = 0.04
	for i in 6: t.em(cab + Vector3(0.07 * cos(i * 1.05), 0.13 + 0.03 * (i % 2), 0.07 * sin(i * 1.05) - 0.02)).bola(0.075, 7, 5, Color("#fff4ec"))
	grudar(arr, t, m, esq, "Head")

const MACACO := {"Yeti_Main": "#7a4a2a", "Yeti_Secondary": "#e0ac74", "Eye_Black": "#1a1014", "Eye_White": "#fff6dc", "Yeti_Teeth": "#f4e6c0", "Tongue": "#c8485a"}

## Prende peças nossas a um osso: medidas no chão do bicho, voltam para o espaço da malha dele.
func grudar(arr: Array, h: Malha, m: MeshInstance3D, esq: Skeleton3D, osso: String) -> void:
	var ix := esq.find_bone(osso); var bind := -1
	for b in m.skin.get_bind_count(): if m.skin.get_bind_bone(b) == ix or m.skin.get_bind_name(b) == osso: bind = b
	var t := (no_mundo(esq) * esq.get_bone_global_rest(ix) * m.skin.get_bind_pose(bind)).affine_inverse()
	var nb := t.basis.inverse().transposed()
	for i in h._v.size():
		arr[0].append(t * h._v[i]); arr[1].append((nb * h._n[i]).normalized()); arr[3].append(Color(h._c[i], 1.0)); arr[4].append(Vector2.ZERO)
		arr[12].append(arr[0].size() - 1); arr[10].append_array([bind, 0, 0, 0]); arr[11].append_array([1.0, 0.0, 0.0, 0.0])

## O macaco dos bananarangues: o yeti do Quaternius (CC0) de pelo castanho, com orelha, rabo e coroa de folha.
func macaco() -> void:
	var n := abrir("macaco.glb"); var m: MeshInstance3D = malhas(n)[0]
	var esq: Skeleton3D = n.find_children("*", "Skeleton3D", true, false)[0]
	var partes := []
	for s in m.mesh.get_surface_count():
		var cor := Color(MACACO[m.mesh.surface_get_material(s).resource_name])
		partes.append({"arr": m.mesh.surface_get_arrays(s), "osso": 0, "cor": func(_i: int) -> Color: return cor})
	var arr := juntar(partes)
	# Sombra pintada: pelo mais claro em cima, mais fundo embaixo e nas costas.
	var cx := AABB(arr[0][0], Vector3.ZERO)
	for v: Vector3 in arr[0]: cx = cx.expand(v)
	for i in arr[0].size():
		var k: float = clampf(arr[1][i].y * 0.5 + 0.5, 0.0, 1.0)
		arr[3][i] = (arr[3][i] as Color).darkened(0.34 * (1.0 - k)).lightened(0.10 * k)
	var h := Malha.new(); h.varia = 0.03
	var chao := no_mundo(esq)
	var cab := chao * esq.get_bone_global_rest(esq.find_bone("Head")).origin
	var pelo := Color(MACACO.Yeti_Main); var pele := Color(MACACO.Yeti_Secondary)
	for l: float in [-1.0, 1.0]:
		h.em(cab + Vector3(0.68 * l, 0.36, -0.02), Vector3(0, 0, 0), Vector3(0.75, 1.0, 0.42)).bola(0.34, 12, 8, pelo)
		h.em(cab + Vector3(0.72 * l, 0.36, 0.09), Vector3(0, 0, 0), Vector3(0.70, 1.0, 0.35)).bola(0.23, 10, 6, pele)
	for i in 9:           # coroa de folha de bananeira
		var a := TAU * i / 9.0; var d := Vector3(sin(a), 0, cos(a)); var u := Vector3(cos(a), 0, -sin(a)) * 0.13
		var o := cab + Vector3(0, 0.66, -0.02) + d * Vector3(0.40, 0, 0.36); var c := Color("#5f9e3a") if i % 2 else Color("#8cc24a")
		h.em(Vector3.ZERO)
		h.pano2(o - u, o + u, o + u * 1.1 + d * 0.16 + Vector3(0, 0.26, 0), o - u * 1.1 + d * 0.16 + Vector3(0, 0.26, 0), c)
		h.pano2(o - u * 1.1 + d * 0.16 + Vector3(0, 0.26, 0), o + u * 1.1 + d * 0.16 + Vector3(0, 0.26, 0), o + u * 0.1 + d * 0.42 + Vector3(0, 0.40, 0), o - u * 0.1 + d * 0.42 + Vector3(0, 0.40, 0), c.lightened(0.12))
	grudar(arr, h, m, esq, "Head"); h = Malha.new(); h.varia = 0.03
	var bac := chao * esq.get_bone_global_rest(esq.find_bone("Hips")).origin
	var antes := bac + Vector3(0, 0.02, -0.18)
	for i in 14:          # rabo em gancho, para cima
		var k := (i + 1) / 14.0; var a := k * 4.4
		var p := bac + Vector3(0.12 * sin(k * 5.0), 0.05 + 1.05 * k + 0.30 * (1.0 - cos(a)) * 0.4, -0.18 - 1.20 * sin(k * 2.4) + 0.35 * smoothstep(0.7, 1.0, k))
		Obra.viga_de(h.em(Vector3.ZERO), antes, p, lerpf(0.17, 0.10, k), pelo.darkened(0.1 * (1.0 - k)))
		antes = p
	h.em(antes).bola(0.12, 8, 6, pelo.lightened(0.08))
	grudar(arr, h, m, esq, "Hips")
	gravar(leve(arr, 9000), "macaco_0.res")
	m.name = "Corpo"; m.mesh = null
	for ap: AnimationPlayer in n.find_children("*", "AnimationPlayer", true, false):
		var lib := ap.get_animation_library("")
		for k: StringName in lib.get_animation_list(): lib.rename_animation(k, str(k).get_slice("|", 1))
	empacotar(n, "macaco.scn")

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
