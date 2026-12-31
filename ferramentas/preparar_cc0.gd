extends "res://ferramentas/preparar_modelos.gd"
## Os bichos que nascem de base pronta CC0 (Quaternius) e por isso podem ir no Git: Chapéu Andante, duende e gato.
## ELENCO=<pasta com mushroom_king.glb, blob_wizard.glb e fox.glb descomprimidos> godot res://ferramentas/preparar_cc0.tscn
## A cor de cada pedaço fica guardada como número em UV.x (a paleta entra no jogo, ModeloCC0) e a sombra na cor do vértice.

enum P {PELE, ROUPA, CALCA, BOTA, CHAPEU, FITA, OLHO, PUPILA, PINTA, BRASA, BARBA}
const N := 11.0

func _ready() -> void:
	cogumelo(); duende(); gato(); print("FIM preparar_cc0"); get_tree().quit()

func _uv(p: int) -> Vector2: return Vector2((p + 0.5) / N, 0.5)

## Vértice no chão, na pose de descanso: soma dos ossos, como o jogo faz.
func deitar(m: MeshInstance3D, esq: Skeleton3D, a: Array) -> PackedVector3Array:
	var ch := no_mundo(esq); var bs := []; var r := PackedVector3Array(); var q: int = a[10].size() / a[0].size()
	for b in m.skin.get_bind_count():
		var i := m.skin.get_bind_bone(b); if i < 0: i = esq.find_bone(m.skin.get_bind_name(b))
		bs.append(ch * esq.get_bone_global_rest(i) * m.skin.get_bind_pose(b))
	for i in a[0].size():
		var v := Vector3.ZERO; var s := 0.0
		for k in q: v += (bs[a[10][i * q + k]] * a[0][i]) * a[11][i * q + k]; s += a[11][i * q + k]
		r.append(v / maxf(s, 0.001))
	return r

func osso_de(m: MeshInstance3D, esq: Skeleton3D, a: Array, i: int) -> String:
	var q: int = a[10].size() / a[0].size(); var bom := 0
	for k in q: if a[11][i * q + k] > a[11][i * q + bom]: bom = k
	var b: int = a[10][i * q + bom]; var o := m.skin.get_bind_bone(b); return esq.get_bone_name(o) if o >= 0 else String(m.skin.get_bind_name(b))

## Junta as superfícies que `cor` aceita (devolve a peça, ou -1 para jogar fora).
func corpo(m: MeshInstance3D, esq: Skeleton3D, cor: Callable) -> Array:
	var r := []; r.resize(Mesh.ARRAY_MAX); r[0] = PackedVector3Array(); r[1] = PackedVector3Array(); r[3] = PackedColorArray(); r[4] = PackedVector2Array(); r[10] = PackedInt32Array(); r[11] = PackedFloat32Array(); r[12] = PackedInt32Array()
	for s in m.mesh.get_surface_count():
		var a := m.mesh.surface_get_arrays(s); var no_chao := deitar(m, esq, a); var nome: String = m.mesh.surface_get_material(s).resource_name; var q: int = a[10].size() / a[0].size()
		var pec := PackedInt32Array(); for i in a[0].size(): pec.append(cor.call(nome, no_chao[i], osso_de(m, esq, a, i)))
		var b0: int = r[0].size()
		for i in a[0].size():
			r[0].append(a[0][i]); r[1].append(a[1][i]); r[3].append(Color(1, 1, 1, 0.0 if pec[i] == P.BRASA else 1.0)); r[4].append(_uv(maxi(pec[i], 0)))
			for k in 4: r[10].append(a[10][i * q + k] if k < q else 0); r[11].append(a[11][i * q + k] if k < q else 0.0)
		for t in range(0, a[12].size(), 3):
			if pec[a[12][t]] >= 0 and pec[a[12][t + 1]] >= 0 and pec[a[12][t + 2]] >= 0: for k in 3: r[12].append(b0 + a[12][t + k])
	return r

func pecas(arr: Array, h: Malha, p: int, m: MeshInstance3D, esq: Skeleton3D, osso: String) -> void:
	var de: int = arr[0].size(); grudar(arr, h, m, esq, osso)
	for i in range(de, arr[0].size()): arr[4][i] = _uv(p); arr[3][i] = Color(1, 1, 1, 0.0 if p == P.BRASA else 1.0)

func sombrear(arr: Array, fundo := 0.36) -> void:
	for i in arr[0].size():
		var k: float = clampf(arr[1][i].y * 0.5 + 0.5, 0.0, 1.0); var l := 1.0 - fundo * (1.0 - k); arr[3][i] = Color(l, l, l, arr[3][i].a)

func fechar(n: Node, m: MeshInstance3D, arr: Array, nome: String, alvo: int, alto: float) -> void:
	var esq: Skeleton3D = n.find_children("*", "Skeleton3D", true, false)[0]; var cx := AABB(); var pr := true
	var falso := MeshInstance3D.new(); falso.skin = m.skin
	for v in deitar(falso, esq, arr): cx = AABB(v, Vector3.ZERO) if pr else cx.expand(v); pr = false
	falso.free(); print(nome, " caixa ", cx, " tri ", arr[12].size() / 3)
	sombrear(arr); gravar(leve(arr, alvo), nome + "_0.res")
	for q: MeshInstance3D in malhas(n): if q != m: q.get_parent().remove_child(q); q.free()
	m.name = "Corpo"; m.mesh = null; m.owner = null
	if m.get_parent() != esq: m.get_parent().remove_child(m); esq.add_child(m); m.transform = Transform3D.IDENTITY
	m.skeleton = NodePath("..")
	var e := alto / cx.size.y; (n as Node3D).transform = Transform3D(Basis().scaled(Vector3.ONE * e), Vector3(0, -cx.position.y * e, 0)) * (n as Node3D).transform
	for ap: AnimationPlayer in n.find_children("*", "AnimationPlayer", true, false):
		var lib := ap.get_animation_library("")
		for k: StringName in lib.get_animation_list():
			var c := str(k)
			if not "|" in c: lib.remove_animation(k)
		for k: StringName in lib.get_animation_list(): lib.rename_animation(k, str(k).get_slice("|", str(k).get_slice_count("|") - 1))
	empacotar(n, nome + ".scn")

func rei(nome_da_malha := "MushroomKing") -> Array:
	var n := abrir("mushroom_king.glb"); var esq: Skeleton3D = n.find_children("*", "Skeleton3D", true, false)[0]
	for q: MeshInstance3D in malhas(n): if str(q.name) == nome_da_malha: return [n, esq, q]
	return []

func cogumelo() -> void:
	var r := rei(); var n: Node3D = r[0]; var esq: Skeleton3D = r[1]; var m: MeshInstance3D = r[2]; var topo: Array[Vector3] = []
	var arr := corpo(m, esq, func(mat: String, v: Vector3, osso: String) -> int:
		if mat == "Eye_White": return P.OLHO
		if mat == "Eye_Black": return P.PUPILA
		if mat == "Orc_Main": return P.CALCA
		if mat == "MushroomKing_Secondary":
			if osso == "Head": topo.append(v)
			return P.CHAPEU
		return P.PELE)
	# Pintas acesas no chapéu: em espiral, pousadas na superfície.
	var cx := AABB(topo[0], Vector3.ZERO); for v in topo: cx = cx.expand(v)
	var c := cx.get_center(); var rr := cx.size.x * 0.5; var h := Malha.new(); h.varia = 0.0
	for i in 13:
		var a := i * 2.399; var u := sqrt((i + 0.6) / 13.0) * 0.86; var alvo := Vector2(cos(a), sin(a)) * u * rr; var y := cx.position.y; var perto := 9.0
		for v in topo:
			var d := Vector2(v.x - c.x, v.z - c.z).distance_to(alvo) - 0.02 * v.y
			if d < perto: perto = d; y = v.y
		h.em(Vector3(c.x + alvo.x, y, c.z + alvo.y), Vector3(0, -rad_to_deg(a), -58.0 * u * u), Vector3(1, 0.36, 1)).bola(rr * (0.15 - 0.03 * (i % 3)), 7, 4, Color.WHITE)
	pecas(arr, h, P.BRASA, m, esq, "Head"); fechar(n, m, arr, "cogumelo", 2600, 1.0)

func duende() -> void:
	var r := rei(); var n: Node3D = r[0]; var esq: Skeleton3D = r[1]; var m: MeshInstance3D = r[2]; var olho := [AABB(), true]; var aba := [AABB(), true]
	var arr := corpo(m, esq, func(mat: String, v: Vector3, osso: String) -> int:
		if mat in ["Eye_White", "Eye_Black"]:
			olho[0] = AABB(v, Vector3.ZERO) if olho[1] else (olho[0] as AABB).expand(v); olho[1] = false; return P.OLHO if mat == "Eye_White" else P.PUPILA
		if mat == "MushroomKing_Secondary":
			if osso != "Head": return -1
			aba[0] = AABB(v, Vector3.ZERO) if aba[1] else (aba[0] as AABB).expand(v); aba[1] = false; return -1
		if mat == "Orc_Main": return P.CALCA
		if osso.begins_with("Foot"): return P.BOTA
		if "Leg" in osso: return P.CALCA
		if osso in ["Torso", "Abdomen", "Shoulder.L", "Shoulder.R", "UpperArm.L", "UpperArm.R"]: return P.ROUPA
		if osso in ["Hips", "Body", "Root"]: return P.CALCA
		return P.PELE)
	var ox: AABB = olho[0]; var ax: AABB = aba[0]; var c := ox.get_center(); var fr := signf(ox.get_center().z - ax.get_center().z)
	# O chapéu vem do feiticeiro do mesmo autor.
	var w := abrir("blob_wizard.glb"); var we: Skeleton3D = w.find_children("*", "Skeleton3D", true, false)[0]; var maior: MeshInstance3D; var alto := -99.0
	for q: MeshInstance3D in malhas(w):
		for s in q.mesh.get_surface_count(): for v in deitar(q, we, q.mesh.surface_get_arrays(s)): if v.y > alto: alto = v.y; maior = q
	for q: MeshInstance3D in malhas(w): print("  feiticeiro ", q.name, " ", q.mesh.get_surface_count(), " mais alto: ", q == maior)
	var h := Malha.new(); var f := Malha.new(); var hx := AABB(); var pr := true; var tr := []
	for s in maior.mesh.get_surface_count():
		if maior.mesh.surface_get_material(s).resource_name.begins_with("Eye"): continue
		var a := maior.mesh.surface_get_arrays(s); var v := deitar(maior, we, a); var fita: bool = maior.mesh.surface_get_material(s).resource_name == "Wizard_Secondary"
		for i in range(0, a[12].size(), 3): tr.append([v[a[12][i]], v[a[12][i + 1]], v[a[12][i + 2]], fita])
		for q in v: hx = AABB(q, Vector3.ZERO) if pr else hx.expand(q); pr = false
	print("  chapeu ", hx, " aba ", ax, " olhos ", ox, " tri ", tr.size())
	var e := ax.size.x * 0.88 / hx.size.x; var pe := Vector3(ax.get_center().x, ax.position.y - ax.size.y * 0.10, ax.get_center().z)
	for t: Array in tr:
		var q := []; for k in 3: q.append((t[k] - Vector3(hx.get_center().x, hx.position.y, hx.get_center().z)) * e * Vector3(1, 1.12, 1) + pe)
		(f if t[3] else h).em(Vector3.ZERO).tri(q[0], q[1], q[2], Color.WHITE, Vector3(pe.x, (q[0].y + q[1].y + q[2].y) / 3.0 - 0.3, pe.z))
	w.free(); pecas(arr, h, P.CHAPEU, m, esq, "Head"); pecas(arr, f, P.FITA, m, esq, "Head")
	# Orelha, nariz e barba.
	var u := ox.size.x; var g := Malha.new(); g.varia = 0.0
	for l: float in [-1.0, 1.0]: g.em(Vector3(c.x + l * u * 0.62, c.y - u * 0.02, ax.get_center().z), Vector3(0, 0, -72.0 * l), Vector3(1, 1, 0.45)).cilindro(u * 0.17, 0.0, u * 0.62, 7, Color.WHITE)
	g.em(Vector3(c.x, c.y - u * 0.20, c.z + fr * u * 0.24)).bola(u * 0.15, 9, 6, Color.WHITE); pecas(arr, g, P.PELE, m, esq, "Head")
	var b := Malha.new(); b.varia = 0.0
	for k in 5: b.em(Vector3(c.x + (k - 2) * u * 0.17, c.y - u * (0.40 - 0.03 * absf(k - 2)), c.z + fr * u * (0.10 - 0.05 * absf(k - 2))), Vector3(180.0 - fr * 14.0, 0, (k - 2) * -9.0)).cilindro(u * 0.15, 0.0, u * (0.72 - 0.12 * absf(k - 2)), 6, Color.WHITE)
	pecas(arr, b, P.BARBA, m, esq, "Head"); fechar(n, m, arr, "duende", 3400, 1.0)

func gato() -> void:
	var n := abrir("fox.glb"); var esq: Skeleton3D = n.find_children("*", "Skeleton3D", true, false)[0]; var m: MeshInstance3D = malhas(n)[0]; var ch := no_mundo(esq)
	var onde := func(o: String) -> Vector3: return ch * esq.get_bone_global_rest(esq.find_bone(o)).origin
	var cab: Vector3 = onde.call("Head"); var fr := signf(cab.z - (onde.call("Tail1") as Vector3).z); var rabo := []; for k in 8: rabo.append(onde.call("Tail%d" % (k + 1)))
	print("  gato cabeca ", cab, " frente ", fr, " rabo ", rabo[0], rabo[7])
	var cx := [AABB(), true]
	var arr := corpo(m, esq, func(_mat: String, v: Vector3, osso: String) -> int:
		if osso == "Head": cx[0] = AABB(v, Vector3.ZERO) if cx[1] else (cx[0] as AABB).expand(v); cx[1] = false
		return P.PELE)
	# Focinho de raposa vira cara de gato; o rabo afina.
	var falso := MeshInstance3D.new(); falso.skin = m.skin; var chao := deitar(falso, esq, arr); var k0: AABB = cx[0]; var tras := k0.position.z if fr > 0 else k0.end.z; var fundo := k0.size.z
	for i in arr[0].size():
		var o := osso_de(m, esq, arr, i); var v := chao[i]; var x := v
		if o == "Head":
			var q := (v.z - tras) * fr / fundo
			if q > 0.45: x.z = tras + fr * fundo * (0.45 + (q - 0.45) * 0.30); x.y = lerpf(v.y, k0.get_center().y, 0.10); x.x = v.x * (1.0 + 0.55 * smoothstep(0.45, 0.9, q))
		elif o.begins_with("Tail"):
			var bom: Vector3 = rabo[0]; for r: Vector3 in rabo: if r.distance_to(v) < bom.distance_to(v): bom = r
			x = bom + (v - bom) * Vector3(0.45, 0.45, 0.9)
		if x != v:
			var bnd := arr[10][i * 4] as int; var ix := m.skin.get_bind_bone(bnd); if ix < 0: ix = esq.find_bone(m.skin.get_bind_name(bnd))
			arr[0][i] = (ch * esq.get_bone_global_rest(ix) * m.skin.get_bind_pose(bnd)).affine_inverse() * x
	falso.free()
	# Os olhos: dois no lugar certo, os outros onde quiseram nascer.
	var c := k0.get_center(); var u := k0.size.x; var h := Malha.new(); h.varia = 0.0; var p := Malha.new(); p.varia = 0.0; var z := tras + fr * fundo * 0.50
	for q: Array in [[-0.24, 0.04, 0.0, 0.13], [0.24, 0.04, 0.0, 0.13], [0.0, 0.26, -0.05, 0.10], [-0.30, 0.30, -0.16, 0.065], [0.33, 0.27, -0.16, 0.075], [-0.40, 0.10, -0.22, 0.05], [0.42, 0.08, -0.24, 0.055]]:
		var o := Vector3(c.x + float(q[0]) * u, c.y + float(q[1]) * u, z + fr * float(q[2]) * u); h.em(o, Vector3.ZERO, Vector3(1, 0.86, 0.5)).bola(float(q[3]) * u, 8, 5, Color.WHITE); p.em(o + Vector3(0, 0, fr * float(q[3]) * u * 0.42), Vector3.ZERO, Vector3(0.26, 0.80, 0.3)).bola(float(q[3]) * u, 6, 4, Color.WHITE)
	pecas(arr, h, P.BRASA, m, esq, "Head"); pecas(arr, p, P.PUPILA, m, esq, "Head")
	fechar(n, m, arr, "gato", 2400, 0.62)
