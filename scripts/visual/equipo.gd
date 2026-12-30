class_name Equipo
## Peças de recursos/equipamento/ (KayKit e Avramania, CC0, ajustadas por ferramentas/preparar_equipamento.gd)
## pintadas com o material de verdade do item. As de corpo têm os pesos do esqueleto do aprendiz: dobram com ele.

enum {METAL, BORDA, COURO, MADEIRA, PANO, GEMA, CLARO, LATAO, PELE}
const PASTA := "res://recursos/equipamento/"

static func tem(nome: String) -> bool: return ResourceLoader.exists(PASTA + nome + ".res")

## Que família de peça o material pede: metal, couro, pele ou manto.
static func familia(it: Dictionary) -> String:
	if it.get("tipo", "") == "manto": return "manto"
	var mat := str(it.partes[FabricaItem.id_principal(it.tipo)].props.get("principal", ""))
	match str(Dados.material(mat).get("tipo", "")):
		"pele", "pena": return "pele"
		"couro", "fibra", "planta": return "couro"
	return "metal"

static func _da(it: Dictionary, parte: String, reserva: String) -> Color:
	return Color(it.partes[parte].props.cor) if it.get("partes", {}).has(parte) else Color(reserva)

## Zona da peça -> [cor, pintura]. A cor principal é a do material que o jogador escolheu.
static func cores(it: Dictionary, fam: String) -> Dictionary:
	var prim: Dictionary = it.partes[FabricaItem.id_principal(it.tipo)]
	var c := ModeloArma._cor(prim) if fam == "metal" else Color(it.cor)
	var ouro := int(it.get("qualidade", 0)) >= 3
	var couro := _da(it, "correias", "#6b4329"); var forro := _da(it, "forro", "#38333f").darkened(0.35)
	var gema := _da(it, "nucleo", "#c8323c").lightened(0.12)
	var r := {COURO: [couro, ""], MADEIRA: [couro.lightened(0.12), ""], PANO: [forro, ""], GEMA: [gema, ""], CLARO: [Color("#efe3c8"), ""], LATAO: [Color("#c89a48"), ""]}
	r[METAL] = [c, ""]; r[BORDA] = [Color("#cfa04c") if ouro else c.lightened(0.28), ""]
	match fam:
		"couro": r[PANO] = [c, ""]; r[COURO] = [couro.darkened(0.25), ""]; r[MADEIRA] = [couro.darkened(0.1), ""]; r[METAL] = [Color("#9aa0ac"), ""]
		"pele": r[METAL] = [c.darkened(0.12), ""]; r[PANO] = [c.darkened(0.45), ""]; r[BORDA] = [c.lightened(0.45), ""]
		"manto": r[METAL] = [Color("#5a3a26"), ""]; r[COURO] = [Color("#6b4329"), ""]; r[PANO] = [c.lerp(Color("#8a7a5c"), 0.18), ""]; r[BORDA] = [Color("#cfa04c") if ouro else c.lightened(0.35), ""]
	return r

## Malha pintada. Peça de corpo sai com ossos; peça solta, sem.
static func malha(nome: String, cor: Dictionary, t := Transform3D.IDENTITY) -> ArrayMesh:
	return Malha.guardada("eq_%s_%s_%s" % [nome, hash(cor), hash(t)], func() -> Mesh:
		var m := Malha.new(); m.varia = 0.025; m.t = t
		var a := por_em(m, nome, cor)
		var arr := []; arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = m._v; arr[Mesh.ARRAY_NORMAL] = m._n; arr[Mesh.ARRAY_COLOR] = m._c; arr[Mesh.ARRAY_TEX_UV] = m._uv
		if a[Mesh.ARRAY_BONES]: arr[Mesh.ARRAY_BONES] = a[Mesh.ARRAY_BONES]; arr[Mesh.ARRAY_WEIGHTS] = a[Mesh.ARRAY_WEIGHTS]
		var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr); am.surface_set_material(0, Malha.material())
		return am)

## Junta a peça numa Malha em construção (para escudo com alça, cajado com cogumelo). Devolve as listas de origem.
static func por_em(m: Malha, nome: String, cor: Dictionary) -> Array:
	var a: Array = (load(PASTA + nome + ".res") as ArrayMesh).surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]; var c: PackedColorArray = a[Mesh.ARRAY_COLOR]
	var de := m._v.size(); var antes := -1
	for i in range(0, v.size(), 3):
		var z := int(c[i].r * 16.0)
		if not cor.has(z): continue
		if z != antes: m.tex(str(cor[z][1]), 0.85); antes = z
		var k := lerpf(-0.14, 0.14, clampf((c[i].g - 0.35) / 0.55, 0.0, 1.0)); var base: Color = cor[z][0]
		var q := m._v.size()
		m.tri(v[i], v[i + 1], v[i + 2], base.lightened(k) if k > 0.0 else base.darkened(-k))
		if m._v.size() == q:                     # triângulo sem área: guarda o lugar, para os pesos continuarem certos
			for x in 3: m._v.append(m.t * v[i + x]); m._n.append(Vector3.UP); m._c.append(base); m._uv.append(Vector2.ZERO)
		for x in 3:
			m._n[q + x] = (m.t.basis * n[i + x]).normalized()
			var f := (c[i + x].b - 0.5) * 2.0 + (1.0 - c[i + x].a); var cf: Color = m._c[q + x]; var al := cf.a    # luz na quina, sombra no vão
			cf = cf.lightened(f * 0.5) if f > 0.0 else cf.darkened(-f * 0.55); cf.a = al; m._c[q + x] = cf
	m.tex()
	a.append(de)
	return a

## Prende a peça ao esqueleto do aprendiz.
static func vestir(modelo: ModeloHumano, nome: String, cor: Dictionary) -> void:
	if not tem(nome): return
	var mi := MeshInstance3D.new()
	mi.mesh = malha(nome, cor); mi.skin = modelo.pele_do_corpo; mi.extra_cull_margin = 1.0
	mi.material_override = _material()
	mi.set_meta("veste", true)
	modelo._esq.add_child(mi)
	mi.skeleton = NodePath("..")

static var _mat: ShaderMaterial
static func _material() -> ShaderMaterial:
	if _mat == null: _mat = Malha.material_novo(0.005)
	return _mat

## A mesma malha do corpo, com o que fica debaixo da peça recolhido: cabelo sob o elmo, alça sob o peitoral.
static func corpo_vestido(de: Mesh, nome: String, partes: Array) -> Mesh:
	return Malha.guardada("corpo_%s_%s" % [nome, "_".join(partes)], func() -> Mesh:
		var l: Dictionary = (JSON.parse_string(FileAccess.get_file_as_string(PASTA + "corpo.json")) as Dictionary).get(nome, {})
		var a := de.surface_get_arrays(0); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]; var c := Vector3(0, 1.605, 0.03)
		for p: String in partes:
			for i: int in l.get(p, []):
				if p == "elmo": v[i] = c + (v[i] - c).limit_length(0.082)
				elif p == "pes": v[i] -= n[i] * 0.009
				else:
					# A regata entra; na nuca ela também desce, senão a gola branca aparece por cima da peça.
					var nuca := smoothstep(1.35, 1.41, v[i].y) * smoothstep(0.0, 0.04, v[i].z)
					v[i] -= n[i] * (0.016 + 0.010 * nuca) + Vector3(v[i].x, 0, v[i].z - 0.015) * 0.08 + Vector3(0, 0.075 * nuca, 0.0)
		a[Mesh.ARRAY_VERTEX] = v
		var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); m.surface_set_material(0, de.surface_get_material(0))
		return m)
