extends Node
## Veste o aprendiz com peças prontas CC0 (KayKit Adventurers, Avramania): lê os GLB da pasta ELENCO (fora do
## projeto) e grava em recursos/equipamento/ a peça já no tamanho e na forma do corpo dele, com os pesos do
## esqueleto copiados da pele que fica embaixo. Assim a peça dobra junto e não atravessa.
##   ELENCO=<pasta> xvfb-run godot res://ferramentas/preparar_equipamento.tscn
## Cada vértice leva na cor: r = zona (de que material é), g = tom dentro da zona. Quem pinta é o Equipo.

const SAIDA := "res://recursos/equipamento/"
enum {METAL, BORDA, COURO, MADEIRA, PANO, GEMA, CLARO, LATAO, PELE}

var osso: PackedStringArray            ## nome de cada osso da pele do aprendiz
var cv: PackedVector3Array; var ci: PackedInt32Array; var cb: PackedInt32Array; var cw: PackedFloat32Array; var cn: PackedVector3Array; var cu: PackedVector2Array
var por := 4                           ## pesos por vértice
var junta := {}                        ## nome -> posição em descanso

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SAIDA))
	corpo(); cabelo()
	tronco("Knight", "peito_metal", 0.60, 1.30, 0.985, 1.435, 0.012, 0.26)
	tronco("Rogue_Hooded", "peito_couro", 0.60, 1.26, 0.985, 1.425, 0.010, 0.24)
	tronco("Barbarian", "peito_pele", 0.56, 1.35, 0.985, 1.440, 0.010, 0.24)
	tronco("Rogue_Hooded", "peito_manto", 0.60, 1.26, 0.800, 1.430, 0.013, 0.22)     # o do mago tem bolso e botão soltos: feio no corpo dele
	for m: Array in [["Knight", "metal"], ["Barbarian", "pele"], ["Rogue_Hooded", "couro"]]:
		var pre := str(m[0]).split("_")[0]
		par_de(membro.bind(m[0], pre + "_ArmLeft", "ombro_" + m[1], "braco_e", Vector2(0.10, 0.44), Vector2(-0.085, 0.125), 0.016, 0.30), "ombro_" + m[1])
		par_de(membro.bind(m[0], pre + "_ArmLeft", "manopla_" + m[1], "ante_e", Vector2(0.47, 0.72), Vector2(0.020, 0.205), 0.008, 0.26), "manopla_" + m[1])
		par_de(bota.bind(m[0], pre + "_LegLeft", "greva_" + m[1]), "greva_" + m[1])
	for q: Array in [["Knight", "Knight_Helmet", "elmo_metal"], ["Rogue_Hooded", "Rogue_Head_Hooded", "elmo_couro"], ["Barbarian", "Barbarian_Hat", "elmo_pele"], ["Mage", "Mage_Hat", "elmo_pano"]]: cabeca(q[0], q[1], q[2])
	solta("shield_round_barbarian.gltf", "escudo_metal"); solta("mdvl_weapons_shield_round_01.glb", "escudo_madeira")
	solta("Knight.glb", "escudo_cruz", "Badge_Shield"); solta("Knight.glb", "escudo_espinho", "Spike_Shield")
	solta("staff.gltf", "cajado_orbe"); solta("mdvl_weapons_staff_01.glb", "cajado_gema"); solta("mdvl_weapons_spear_01.glb", "lanca")
	solta("mdvl_weapons_shortbow_01.glb", "arco"); solta("crossbow_2handed.gltf", "besta"); solta("mdvl_weapons_arrow_01.glb", "flecha"); solta("mdvl_weapons_bolt_01.glb", "virote")
	solta("mdvl_weapons_quiver_01.glb", "aljava")
	print("FIM equipamento")
	get_tree().quit()

# ------------------------------------------------------------ leitura
func abrir(arq: String) -> Node3D:
	var d := GLTFDocument.new(); var s := GLTFState.new()
	if d.append_from_file(OS.get_environment("ELENCO") + "/" + arq, s) != OK: push_error("não abriu " + arq); return Node3D.new()
	return d.generate_scene(s)

func corpo() -> void:
	var c: Node = load("res://recursos/personagem/aprendiz.glb").instantiate(); add_child(c)
	var esq: Skeleton3D = c.find_children("*", "Skeleton3D", true, false)[0]
	for i in esq.get_bone_count(): junta[esq.get_bone_name(i)] = esq.get_bone_global_rest(i).origin
	for mi: MeshInstance3D in c.find_children("*", "MeshInstance3D", true, false):
		if mi.name != "corpo_curto": continue
		var a := mi.mesh.surface_get_arrays(0)
		cv = a[Mesh.ARRAY_VERTEX]; ci = a[Mesh.ARRAY_INDEX]; cb = a[Mesh.ARRAY_BONES]; cw = a[Mesh.ARRAY_WEIGHTS]; cn = a[Mesh.ARRAY_NORMAL]; cu = a[Mesh.ARRAY_TEX_UV]
		por = cb.size() / cv.size()
		for i in mi.skin.get_bind_count():
			var n := mi.skin.get_bind_name(i)
			osso.append(n if n != "" else esq.get_bone_name(mi.skin.get_bind_bone(i)))
	print("corpo ", cv.size(), " vértices, ", por, " pesos; pescoço ", junta.pescoco, " ombro ", junta.braco_e, " joelho ", junta.canela_e)

func peso(i: int, ossos: Array) -> float:
	var s := 0.0
	for k in por: if osso[cb[i * por + k]] in ossos: s += cw[i * por + k]
	return s

## Triângulos do corpo em que esses ossos mandam.
func pele(ossos: Array) -> PackedInt32Array:
	var p := PackedFloat32Array(); p.resize(cv.size())
	for i in cv.size(): p[i] = peso(i, ossos)
	var r := PackedInt32Array()
	for t in range(0, ci.size(), 3):
		if p[ci[t]] + p[ci[t + 1]] + p[ci[t + 2]] > 1.5: r.append_array([ci[t], ci[t + 1], ci[t + 2]])
	return r

## Pesos do vértice da pele mais perto, só com os ossos permitidos.
func pesos_em(p: Vector3, tri: PackedInt32Array, ossos: Array) -> Array:
	var m := {}; var perto := []
	for i in tri: 
		var d := cv[i].distance_squared_to(p)
		if perto.size() < 4 or d < perto[-1][0]:
			if perto.any(func(x: Array) -> bool: return x[1] == i): continue
			perto.append([d, i]); perto.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0]); if perto.size() > 4: perto.pop_back()
	for x: Array in perto:
		var w := 1.0 / (sqrt(x[0]) + 0.004)
		for k in por:
			var n := osso[cb[x[1] * por + k]]
			if n in ossos and cw[x[1] * por + k] > 0.01: m[cb[x[1] * por + k]] = float(m.get(cb[x[1] * por + k], 0.0)) + w * cw[x[1] * por + k]
	return em_quatro(m)

func em_quatro(m: Dictionary) -> Array:
	var l := m.keys(); l.sort_custom(func(a: int, b: int) -> bool: return m[a] > m[b]); l = l.slice(0, 4)
	var s := 0.0
	for k: int in l: s += m[k]
	var b := []; var w := []
	for i in 4: b.append(l[i] if i < l.size() else 0); w.append(m[l[i]] / s if i < l.size() else 0.0)
	return [b, w]

## Malha de origem: triângulos soltos com posição, normal e cor de zona. Descarta o que o filtro recusar.
## planos: [normal, d]; fica o lado normal·p > d. Corta o triângulo no plano, para a borda sair reta.
func origem(cena: Node, nome := "", aceita := Callable(), planos := []) -> Array:
	var v := PackedVector3Array(); var n := PackedVector3Array(); var c := PackedColorArray()
	for mi: MeshInstance3D in cena.find_children("*", "MeshInstance3D", true, false):
		if nome != "" and mi.name != nome: continue
		var t := Transform3D.IDENTITY
		if nome == "" or mi.skin == null: 
			if nome == "" and mi.skin == null: var p: Node = mi; while p is Node3D and p != cena: t = p.transform * t; p = p.get_parent()
		for s in mi.mesh.get_surface_count():
			var a := mi.mesh.surface_get_arrays(s)
			var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] else PackedInt32Array(range(a[Mesh.ARRAY_VERTEX].size()))
			var mt: BaseMaterial3D = mi.mesh.surface_get_material(s)
			var im: Image = mt.albedo_texture.get_image() if mt and mt.albedo_texture else null
			if im and im.is_compressed(): im.decompress()
			for q in range(0, ix.size(), 3):
				var uv := Vector2.ZERO; var meio := Vector3.ZERO
				for k in 3: uv += a[Mesh.ARRAY_TEX_UV][ix[q + k]] / 3.0 if a[Mesh.ARRAY_TEX_UV] else Vector2.ZERO; meio += a[Mesh.ARRAY_VERTEX][ix[q + k]] / 3.0
				var cor := im.get_pixel(clampi(int(fposmod(uv.x, 1.0) * im.get_width()), 0, im.get_width() - 1), clampi(int(fposmod(uv.y, 1.0) * im.get_height()), 0, im.get_height() - 1)) if im else (mt.albedo_color if mt else Color.GRAY)
				if aceita.is_valid() and not aceita.call(meio, cor): continue
				var z := zona(cor); var pol := []
				for k in 3: pol.append([a[Mesh.ARRAY_VERTEX][ix[q + k]], a[Mesh.ARRAY_NORMAL][ix[q + k]]])
				for pl: Array in planos: pol = cortar(pol, pl[0], pl[1])
				for f in range(1, pol.size() - 1):
					for x: Array in [pol[0], pol[f], pol[f + 1]]:
						v.append(t * x[0]); n.append((t.basis * x[1]).normalized())
						c.append(Color(z / 16.0 + 0.01, clampf(cor.v, 0.05, 1.0), 0.5, 1))
	if nome == "Knight_Body":           # o brasão vermelho do pacote sai: a peça é da cor do material
		for i in c.size(): if int(c[i].r * 16.0) in [GEMA, LATAO]: c[i].r = METAL / 16.0 + 0.01
	return [v, n, c]

func cortar(pol: Array, n: Vector3, d: float) -> Array:
	var r := []
	for i in pol.size():
		var a: Array = pol[i]; var b: Array = pol[(i + 1) % pol.size()]; var da := n.dot(a[0]) - d; var db := n.dot(b[0]) - d
		if da >= 0.0: r.append(a)
		if (da >= 0.0) != (db >= 0.0): var k := da / (da - db); r.append([(a[0] as Vector3).lerp(b[0], k), (a[1] as Vector3).lerp(b[1], k)])
	return r

func zona(c: Color) -> int:
	if c.s < 0.24: return CLARO if c.v > 0.93 else (PANO if c.v < 0.36 else (BORDA if c.v > 0.80 else METAL))
	if c.h < 0.055 or c.h > 0.93: return GEMA if c.s > 0.72 and c.v > 0.5 else COURO
	if c.h < 0.17:
		if c.v > 0.86 and c.s < 0.38: return CLARO
		if c.h > 0.095 and c.s > 0.55 and c.v > 0.5: return LATAO
		return MADEIRA if c.v > 0.52 and c.h > 0.055 else COURO
	if c.h > 0.52 and c.h < 0.68 and c.s < 0.45: return METAL
	if c.h > 0.52 and c.h < 0.64 and c.s > 0.55 and c.v > 0.75: return GEMA
	return PANO

func gravar(o: Array, nome: String, ossos := PackedInt32Array(), pesos := PackedFloat32Array()) -> void:
	quinas(o)
	var a := []; a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = o[0]; a[Mesh.ARRAY_NORMAL] = o[1]; a[Mesh.ARRAY_COLOR] = o[2]
	if not ossos.is_empty(): a[Mesh.ARRAY_BONES] = ossos; a[Mesh.ARRAY_WEIGHTS] = pesos
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var e := ResourceSaver.save(m, SAIDA + nome + ".res", ResourceSaver.FLAG_COMPRESS)
	var zs := {}
	for c: Color in o[2]: zs[int(c.r * 16.0)] = int(zs.get(int(c.r * 16.0), 0)) + 1
	print("%s %s %d tri %d KB caixa %s zonas %s" % ["ok" if e == OK else "ERRO", nome, o[0].size() / 3, FileAccess.get_file_as_bytes(SAIDA + nome + ".res").size() / 1024, m.get_aabb(), zs])

## Azul da cor: 0,5 liso, mais alto na quina que pega luz, mais baixo no vão onde junta sombra.
func quinas(o: Array) -> void:
	var g := {}
	for t in range(0, o[0].size(), 3):
		var c: Vector3 = (o[0][t] + o[0][t + 1] + o[0][t + 2]) / 3.0; var n: Vector3 = (o[0][t] - o[0][t + 2]).cross(o[0][t] - o[0][t + 1])
		for k in 3:
			var ch: Vector3 = (o[0][t + k] * 900.0).round()
			if not g.has(ch): g[ch] = []
			g[ch].append([c, n])
	for i in o[0].size():
		var n := Vector3.ZERO; var s := 0.0; var l: Array = g[(o[0][i] * 900.0).round()]
		for x: Array in l: n += x[1]
		n = n.normalized()
		for x: Array in l: var d: Vector3 = o[0][i] - x[0]; s += n.dot(d.normalized()) if d.length() > 1e-6 else 0.0
		o[2][i].b = clampf(0.5 + s / l.size() * 0.9, 0.0, 1.0)

## Normais refeitas na forma nova: lisas entre faces próximas, com quina onde a dobra é forte.
func normais(v: PackedVector3Array) -> PackedVector3Array:
	var g := {}; var f := PackedVector3Array()
	for t in range(0, v.size(), 3):
		var n := (v[t] - v[t + 2]).cross(v[t] - v[t + 1])
		f.append(n)
		for k in 3:
			var c := (v[t + k] * 900.0).round()
			if not g.has(c): g[c] = []
			g[c].append(n)
	var r := PackedVector3Array()
	for t in v.size():
		var eu := f[t / 3].normalized(); var s := Vector3.ZERO
		for n: Vector3 in g[(v[t] * 900.0).round()]: if n.normalized().dot(eu) > 0.62: s += n
		r.append(s.normalized() if s.length() > 1e-9 else eu)
	return r

# ------------------------------------------------------------ mapa de raios
## Raio do corpo em volta de um eixo: [alturas][ângulos], alisado para a peça não copiar cada ruga.
func mapa(tri: PackedInt32Array, base: Transform3D, h0: float, h1: float, na := 36, nh := 22, aperto := 0.55) -> Array:
	var inv := base.affine_inverse(); var pts: Array[PackedVector3Array] = []
	for t in range(0, tri.size(), 3): pts.append(PackedVector3Array([inv * cv[tri[t]], inv * cv[tri[t + 1]], inv * cv[tri[t + 2]]]))
	var g := []
	for i in nh:
		var h := lerpf(h0, h1, i / float(nh - 1)); var perto := pts.filter(func(p: PackedVector3Array) -> bool: return minf(p[0].y, minf(p[1].y, p[2].y)) <= h and maxf(p[0].y, maxf(p[1].y, p[2].y)) >= h)
		var l := PackedFloat32Array()
		for q in na:
			var a := TAU * q / na; var d := Vector3(sin(a), 0, cos(a)); var r := 0.0
			for p: PackedVector3Array in perto:
				var x: Variant = Geometry3D.ray_intersects_triangle(Vector3(0, h, 0), d, p[0], p[1], p[2])
				if x != null: r = maxf(r, Vector2((x as Vector3).x, (x as Vector3).z).length())
			l.append(r)
		g.append(l)
	# Buracos (fim do braço, gola) herdam a linha vizinha.
	for volta in nh:
		for i in nh:
			for q in na:
				if g[i][q] > 0.0: continue
				var s := 0.0; var k := 0
				for v: float in [g[i][(q + 1) % na], g[i][(q + na - 1) % na], g[maxi(i - 1, 0)][q], g[mini(i + 1, nh - 1)][q]]: if v > 0.0: s += v; k += 1
				if k > 1 or k == 1 and volta > 6: g[i][q] = s / k
	var m := []
	for i in nh:
		var l := PackedFloat32Array()
		for q in na:
			var mx := 0.0; var s := 0.0
			for di in [-1, 0, 1]:
				for dq in [-1, 0, 1]:
					var v: float = g[clampi(i + di, 0, nh - 1)][(q + dq + na) % na]; mx = maxf(mx, v); s += v
			l.append(lerpf(s / 9.0, mx, aperto))
		m.append(l)
	return [m, h0, h1]

func raio(mp: Array, h: float, a: float) -> float:
	var g: Array = mp[0]; var na: int = g[0].size()
	var y := clampf((h - mp[1]) / (mp[2] - mp[1]), 0.0, 1.0) * (g.size() - 1); var x := fposmod(a / TAU, 1.0) * na
	var i := mini(int(y), g.size() - 2); var q := int(x) % na
	return lerpf(lerpf(g[i][q], g[i][(q + 1) % na], x - int(x)), lerpf(g[i + 1][q], g[i + 1][(q + 1) % na], x - int(x)), y - i)

## Raio "liso" da peça de origem por altura e lado: o que passa dele é relevo (cinto, gola, aro) e se mantém.
func perfil(v: PackedVector3Array, u0: float, u1: float) -> Callable:
	var n := 16; var fx := []; for i in n: fx.append([])
	for p in v: fx[clampi(int((p.y - u0) / (u1 - u0) * n), 0, n - 1)].append(Vector2(p.x, p.z).length())
	var med := []
	for l: Array in fx: l.sort(); med.append(l[int(l.size() * 0.45)] if not l.is_empty() else 0.0)
	for i in n: if med[i] == 0.0: med[i] = med[i - 1] if i > 0 else med.filter(func(x: float) -> bool: return x > 0.0)[0]
	return func(y: float) -> float:
		var c := clampf((y - u0) / (u1 - u0), 0.0, 1.0) * n; var s := 0.0; var t := 0.0
		for i in n: var w := exp(-pow((i + 0.5 - c) / 3.2, 2.0)); s += w * med[i]; t += w
		return s / t

# ------------------------------------------------------------ peças
const TRONCO := ["quadril", "tronco", "peito", "pescoco", "ombro_e", "ombro_d", "relogio", "martelo", "coxa_e", "coxa_d"]
func tronco(arq: String, nome: String, u0: float, u1: float, v0: float, v1: float, folga: float, k: float) -> void:
	var prefixo := arq.split("_")[0]
	var o := origem(abrir(arq + ".glb"), prefixo + "_Body", Callable(), [[Vector3.UP, u0]])
	var tri := pele(["quadril", "tronco", "peito", "pescoco", "ombro_e", "ombro_d", "coxa_e", "coxa_d"])
	var eixo := Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.015))
	var mp := mapa(tri, eixo, v0 - 0.01, v1, 64, 34, 0.92); var pf := perfil(o[0], u0, u1)
	var pesc := mapa(pele(["pescoco", "cabeca"]), Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.045)), 1.40, 1.47, 40, 6, 0.9)
	var v := PackedVector3Array(); var b := PackedInt32Array(); var w := PackedFloat32Array(); var feito := {}
	for p: Vector3 in o[0]:
		p = Vector3(-p.x, p.y, -p.z)                       # o deles olha para +Z, o nosso para -Z
		var y := lerpf(v0, v1, (p.y - u0) / (u1 - u0)); var a := atan2(p.x, p.z); var res := Vector2(p.x, p.z).length() - float(pf.call(p.y))
		var r := raio(mp, y, a) + maxf(folga * 0.5, folga + res * k)
		var q := eixo * Vector3(sin(a) * r, y, cos(a) * r)
		var g := smoothstep(v1 - 0.075, v1 - 0.01, y)          # em cima a peça fecha no pescoço, sem buraco na gola
		if g > 0.0:
			var an := atan2(q.x, q.z - 0.045); var rn := raio(pesc, y + 0.02 * g, an) + 0.010 + clampf(res * 0.16, -0.002, 0.02)
			var lado := smoothstep(0.45, 0.85, absf(sin(an))); var atras := maxf(cos(an), 0.0)
			q = q.lerp(Vector3(sin(an) * rn, y + (0.022 + 0.020 * atras) * g, cos(an) * rn + 0.045), g * lerpf(1.0, 0.30, maxf(lado, atras)))
		v.append(q)
		var ch := (q * 500.0).round()
		if not feito.has(ch): feito[ch] = pesos_em(q, tri, TRONCO.slice(0, 6) + (["coxa_e", "coxa_d"] if v0 < 0.9 else []))
		b.append_array(PackedInt32Array(feito[ch][0])); w.append_array(PackedFloat32Array(feito[ch][1]))
	gravar([v, normais(v), o[2]], nome, b, w)

## Peça de braço: o eixo deles é +X (braço aberto), o nosso desce reto. Sai a esquerda; a direita é o espelho.
func membro(arq: String, malha: String, nome: String, junta_de: String, u: Vector2, v_: Vector2, folga: float, k: float) -> Array:
	var ossos: Array = ["braco_e", "ombro_e"] if junta_de == "braco_e" else ["ante_e", "mao_e"]
	var tri := pele(["braco_e", "ombro_e"] if junta_de == "braco_e" else ["ante_e"])
	var j0: Vector3 = junta[junta_de]; var cena := abrir(arq + ".glb")
	var eixo := Transform3D(Basis(Vector3(-1, 0, 0), Vector3(0, -1, 0), Vector3(0, 0, 1)), j0)
	var mp := mapa(tri, eixo, v_.x, v_.y, 28, 14)
	var v := PackedVector3Array(); var c := PackedColorArray(); var b := PackedInt32Array(); var w := PackedFloat32Array()
	# Metal vem em lâminas que sobem uma na outra; couro e pele, numa peça só.
	var placas := 3 if nome == "ombro_metal" else 1; var passo := (u.y - u.x) / placas
	for i in placas:
		var u0 := u.x + passo * i - (0.03 if i > 0 else 0.0); var u1 := u.x + passo * (i + 1)
		var o := origem(cena, malha, Callable(), [[Vector3.RIGHT, u0], [Vector3.LEFT, -u1]])
		var loc := PackedVector3Array()                  # y = distância pelo braço, x = para fora, z = para trás
		for p: Vector3 in o[0]: loc.append(Vector3(p.y - 1.107, p.x, -p.z))
		var pf := perfil(loc, u.x, u.y)
		for q_ in loc.size():
			var p := loc[q_]; var h := lerpf(v_.x, v_.y, (p.y - u.x) / (u.y - u.x)); var a := atan2(p.x, p.z); var res := Vector2(p.x, p.z).length() - float(pf.call(p.y))
			var t := (p.y - u0) / (u1 - u0)
			var r := raio(mp, h, a) + maxf(folga * 0.5, folga + res * k)
			if placas > 1: r += 0.016 * t * t + 0.004 * (placas - i)
			if junta_de == "braco_e": r *= smoothstep(-0.105, -0.02, h) * 0.55 + 0.45       # fecha a calota por cima do ombro
			v.append(eixo * Vector3(sin(a) * r, h, cos(a) * r))
			var cor: Color = o[2][q_]; cor.a = 1.0 - (0.5 * smoothstep(0.8, 1.0, t) if placas > 1 else 0.0)
			c.append(cor)
			var cima := (1.0 - smoothstep(-0.05, 0.05, h)) * 0.45 if junta_de == "braco_e" else 0.0
			var q := em_quatro({osso.find(ossos[0]): 1.0 - cima, osso.find(ossos[1]): cima})
			b.append_array(PackedInt32Array(q[0])); w.append_array(PackedFloat32Array(q[1]))
	return [v, normais(v), c, b, w]

func meio_em(tri: PackedInt32Array, y0: float, y1: float) -> Vector3:
	var cx := AABB(); var tem := false
	for i in tri:
		if cv[i].y < y0 or cv[i].y > y1: continue
		cx = cx.expand(cv[i]) if tem else AABB(cv[i], Vector3.ZERO); tem = true
	return Vector3(cx.get_center().x, (y0 + y1) * 0.5, cx.get_center().z)

## Bota: a própria bota dele, um pouco para fora e na cor do material, mais a caneleira do modelo por cima.
func bota(arq: String, malha: String, nome: String) -> Array:
	var v := PackedVector3Array(); var n := PackedVector3Array(); var c := PackedColorArray(); var b := PackedInt32Array(); var w := PackedFloat32Array()
	var tri := pele(["pe_e", "ponta_e", "canela_e"]); var metal := nome.ends_with("metal")
	for t in range(0, tri.size(), 3):
		var m := (cv[tri[t]] + cv[tri[t + 1]] + cv[tri[t + 2]]) / 3.0
		if m.y > 0.225: continue
		for k in 3:
			var i := tri[t + k]
			v.append(cv[i] + cn[i] * (0.007 if m.y > 0.03 else 0.004)); n.append(cn[i]); c.append(Color((BORDA if metal and m.y < 0.03 else METAL if metal else COURO if m.y < 0.03 or m.z > 0.02 and m.y < 0.07 else (PANO if nome.ends_with("couro") else METAL)) / 16.0 + 0.01, 0.62, 0.5, 1))
			b.append_array(cb.slice(i * por, i * por + 4)); w.append_array(cw.slice(i * por, i * por + 4))
	print("  bota ", v.size() / 3)
	var o := origem(abrir(arq + ".glb"), malha, Callable(), [[Vector3.UP, 0.155], [Vector3.DOWN, -0.42]])
	var j0 := meio_em(pele(["canela_e", "pe_e"]), 0.42, 0.46); var j1 := meio_em(pele(["canela_e", "pe_e"]), 0.13, 0.17); var y := (j0 - j1).normalized(); var x := y.cross(Vector3(0, 0, 1)).normalized()
	var eixo := Transform3D(Basis(x, y, x.cross(y)), j1); var alto := j0.distance_to(j1); var u := Vector2(0.155, 0.42); var v_ := Vector2(0.015, alto + 0.005)
	print("  canela ", alto, " eixo ", eixo)
	var loc := PackedVector3Array(); var meio := Vector3(0.169, 0, 0.0)
	for p: Vector3 in o[0]: loc.append(Vector3(-(p.x - meio.x), p.y, -(p.z - meio.z)))
	var mp := mapa(pele(["canela_e"]), eixo, v_.x, v_.y, 28, 14); var pf := perfil(loc, u.x, u.y); var nv := PackedVector3Array()
	for p in loc:
		var h := lerpf(v_.x, v_.y, (p.y - u.x) / (u.y - u.x)); var a := atan2(p.x, p.z); var res := Vector2(p.x, p.z).length() - float(pf.call(p.y))
		var r := raio(mp, h, a) + maxf(0.005, 0.009 + res * 0.22)
		nv.append(eixo * Vector3(sin(a) * r, h, cos(a) * r))
		var k := 1.0 - smoothstep(0.0, 0.05, h); var q := em_quatro({osso.find("canela_e"): 1.0 - k * 0.5, osso.find("pe_e"): k * 0.5})
		b.append_array(PackedInt32Array(q[0])); w.append_array(PackedFloat32Array(q[1]))
	v.append_array(nv); n.append_array(normais(nv)); c.append_array(o[2])
	return [v, n, c, b, w]

## O corpo dele não é um espelho perfeito: a direita é feita à parte, com o corpo virado, e desvirada no fim.
func espelhar() -> void:
	for i in cv.size(): cv[i].x *= -1.0; cn[i].x *= -1.0
	for t in range(0, ci.size(), 3): var x := ci[t + 1]; ci[t + 1] = ci[t + 2]; ci[t + 2] = x
	for i in osso.size():
		if osso[i].ends_with("_e"): osso[i] = osso[i].trim_suffix("_e") + "_d"
		elif osso[i].ends_with("_d"): osso[i] = osso[i].trim_suffix("_d") + "_e"
	var g := {}
	for n: String in junta:
		var o := n.trim_suffix("_e") + "_d" if n.ends_with("_e") else (n.trim_suffix("_d") + "_e" if n.ends_with("_d") else n)
		g[o] = junta[n] * Vector3(-1, 1, 1)
	junta = g

func par_de(fazer: Callable, nome: String) -> void:
	var e: Array = fazer.call(); espelhar(); var d: Array = fazer.call(); espelhar()
	var v: PackedVector3Array = e[0]; var n: PackedVector3Array = e[1]; var c: PackedColorArray = e[2]; var b: PackedInt32Array = e[3]; var w: PackedFloat32Array = e[4]
	for t in range(0, d[0].size(), 3):
		for k: int in [0, 2, 1]:
			v.append(d[0][t + k] * Vector3(-1, 1, 1)); n.append(d[1][t + k] * Vector3(-1, 1, 1)); c.append(d[2][t + k])
			for x in 4: b.append(d[3][(t + k) * 4 + x]); w.append(d[4][(t + k) * 4 + x])
	gravar([v, n, c], nome, b, w)

## Chapéu, capuz ou elmo: a cabeça deles (1,09 de largura) vira a dele. Rígido, preso no osso da cabeça.
func cabeca(arq: String, malha: String, nome: String) -> void:
	var o := origem(abrir(arq + ".glb"), malha, func(m: Vector3, c: Color) -> bool: return malha != "Rogue_Head_Hooded" or (c.h > 0.2 and c.h < 0.6 and c.s > 0.3))
	var v := PackedVector3Array(); var j0: Vector3 = junta.cabeca
	# Cabeça deles: 1,086 x 1,098 x 1,01 em volta de (0; 1,763; 0,02). A dele, já com cabelo: 0,25 x 0,31 x 0,26.
	var solto := malha != "Rogue_Head_Hooded"; var esc := Vector3(0.25 / 1.086, 0.315 / 1.098, 0.265 / 1.01) * 1.07; var meio := Vector3(0, 1.616, 0.026) - j0
	for p: Vector3 in o[0]:
		var q := p + Vector3(0, 1.216 if solto else 0.0, 0) - Vector3(0, 1.763, 0.02)
		if malha == "Mage_Hat": q.y += 0.295; q = Vector3(q.x * 0.82, q.y, q.z * 0.82)
		v.append(Vector3(-q.x, q.y, -q.z) * esc + meio)
	gravar([v, normais(v), o[2]], nome)
	print("   junta da cabeça ", j0)

## Que vértices do corpo ficam debaixo de cada peça: o jogo recolhe esses quando a peça está vestida.
func cabelo() -> void:
	var im: Image = load("res://recursos/personagem/aprendiz_mascara.png").get_image()
	if im.is_compressed(): im.decompress()
	var r := {}
	var tr := []; var pern := []
	for i in osso.size(): 
		if osso[i] in ["quadril", "tronco", "peito", "pescoco", "ombro_e", "ombro_d"]: tr.append(i)
		if osso[i] in ["canela_e", "canela_d", "pe_e", "pe_d", "ponta_e", "ponta_d"]: pern.append(i)
	for mi: MeshInstance3D in get_child(0).find_children("*", "MeshInstance3D", true, false):
		if not str(mi.name).begins_with("corpo"): continue
		var a := mi.mesh.surface_get_arrays(0); var l := []; var peito := []; var manto := []; var pes := []; var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]; var bo: PackedInt32Array = a[Mesh.ARRAY_BONES]; var pe: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]; var k := bo.size() / uv.size()
		for i in uv.size():
			var m := im.get_pixel(clampi(int(uv[i].x * im.get_width()), 0, im.get_width() - 1), clampi(int(uv[i].y * im.get_height()), 0, im.get_height() - 1))
			if m.g + m.b > 0.3 and a[Mesh.ARRAY_VERTEX][i].y > (1.565 if a[Mesh.ARRAY_VERTEX][i].z < -0.03 else 1.42): l.append(i)
			var y: float = a[Mesh.ARRAY_VERTEX][i].y; var pt := 0.0; var pp := 0.0
			for q in k:
				if bo[i * k + q] in tr: pt += pe[i * k + q]
				if bo[i * k + q] in pern: pp += pe[i * k + q]
			var lim := 1.415 + 0.040 * smoothstep(0.01, 0.05, a[Mesh.ARRAY_VERTEX][i].z)      # na nuca a gola da regata sobe mais
			if pt > 0.6 and y > 1.0 and y < lim: peito.append(i)
			if pt > 0.6 and y > 0.80 and y < lim: manto.append(i)
			if pp > 0.6 and y < 0.435: pes.append(i)
		r[str(mi.name)] = {"elmo": l, "peito": peito, "manto": manto, "pes": pes}; print("cabelo ", mi.name, " ", l.size())
	FileAccess.open(SAIDA + "corpo.json", FileAccess.WRITE).store_string(JSON.stringify(r))

func solta(arq: String, nome: String, malha := "") -> void:
	var o := origem(abrir(arq), malha)
	gravar(o, nome)
