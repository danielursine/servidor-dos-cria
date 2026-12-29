class_name Elenco
## Prancha de aprovação: modelos prontos lidos de FORA do projeto (pasta em ELENCO) e vestidos no
## nosso estilo. Nada daqui entra no jogo antes de o Daniel aprovar a foto.

static func pasta() -> String: return OS.get_environment("ELENCO")

static func abrir(arq: String) -> Node3D:
	var d: GLTFDocument = FBXDocument.new() if arq.ends_with("fbx") else GLTFDocument.new()
	var s: GLTFState = FBXState.new() if arq.ends_with("fbx") else GLTFState.new()
	if d.append_from_file(pasta() + "/" + arq, s) != OK: push_error("não abriu " + arq); return Node3D.new()
	return d.generate_scene(s)

static func imagem(arq: String, lado := 512) -> Texture2D:
	var i := Image.load_from_file(pasta() + "/" + arq)
	if i.get_width() > lado: i.resize(lado, lado, Image.INTERPOLATE_LANCZOS)
	i.generate_mipmaps()
	return ImageTexture.create_from_image(i)

static func tinta(par: Dictionary, traco := 0.012) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://recursos/sombreadores/base.gdshader")
	for k: String in par: m.set_shader_parameter(k, Color(par[k]) if par[k] is String else par[k])
	if traco > 0.0:
		var o := ShaderMaterial.new()
		o.shader = load("res://recursos/sombreadores/contorno.gdshader")
		o.set_shader_parameter("espessura", traco); o.set_shader_parameter("por_normal", 1.0)
		m.next_pass = o
	return m

static func malhas(n: Node) -> Array: return n.find_children("*", "MeshInstance3D", true, false)

## Põe na pose pedida, estica ossos e devolve na altura certa, de pé no chão.
static func posar(n: Node3D, anim: String, t: float, ossos := {}) -> void:
	for a: AnimationPlayer in n.find_children("*", "AnimationPlayer", true, false):
		if a.has_animation(anim): a.play(anim); a.seek(t, true); a.pause()
	for s: Skeleton3D in n.find_children("*", "Skeleton3D", true, false):
		for o: String in ossos:
			var i := s.find_bone(o)
			if i >= 0: s.set_bone_pose_scale(i, Vector3.ONE * float(ossos[o]))
		s.force_update_all_bone_transforms()

static func goblin(pele: Array, pano: Array, anim := "Idle", t := 0.4) -> Node3D:
	var n := abrir("goblin.glb")
	var mp := tinta({"tem_pintura": 0.0, "tinge": 0.92, "escura": pele[0], "media": pele[1], "clara": pele[2], "ganho": 1.25, "meio": 0.42})
	var mv := tinta({"tem_pintura": 0.0, "tinge": 0.9, "escura": pano[0], "media": pano[1], "clara": pano[2], "ganho": 2.6, "meio": 0.35})
	var mf := tinta({"tem_pintura": 0.0, "tinge": 0.95, "escura": pano[3], "media": pano[4], "clara": pano[5], "ganho": 2.6, "meio": 0.35})
	for m: MeshInstance3D in malhas(n): m.material_override = mp if m.name == "body" else mf if str(m.name).contains("sash") or str(m.name).contains("cap") else mv
	posar(n, anim, t, {"Head": 1.22, "LeftHand": 1.25, "RightHand": 1.25, "LeftFoot": 1.15, "RightFoot": 1.15})
	return n

static func na_mao(n: Node3D, malha: Mesh, giro: Vector3, tam: float) -> void:
	for s: Skeleton3D in n.find_children("*", "Skeleton3D", true, false):
		var b := BoneAttachment3D.new(); s.add_child(b); b.bone_name = "RightHand"
		var m := MeshInstance3D.new(); m.mesh = malha; b.add_child(m)
		m.rotation_degrees = giro; m.scale = Vector3.ONE * tam; m.position = Vector3(0, 0.07, 0.02)

static func javali(par: Dictionary, anim := "idle", t := 0.4, comp := 2.0) -> Node3D:
	var fora := Node3D.new(); var n := abrir("javali.fbx"); fora.add_child(n)
	par = par.merged({"pintura": imagem("T_Boar_Diffuse_Blue.png")})
	for m: MeshInstance3D in malhas(n): m.material_override = tinta(par, 0.0); m.extra_cull_margin = 10.0
	posar(n, anim, t, {"Head": 1.12})
	fora.set_meta("comp", comp)
	return fora

static func slime(par := {}) -> Node3D:
	var n := abrir("Astral_Slime.fbx")
	var m := tinta({"pintura": imagem("Slime_low_M_Slime_Diffuse.png"), "acesa": imagem("Slime_low_M_Slime_Diffuse.png"), "acende": 0.22, "ganho": 1.35}.merged(par, true), 0.0)
	posar(n, "Take 001", 1.0)
	for q: MeshInstance3D in malhas(n):
		if q.name in ["display", "cage"]: q.visible = false
		q.material_override = m
	return n

const ESPADAS := {"BloodSword_Mesh": ["BloodSword_Mat1", "png", ""], "ThinSword_Mesh": ["ThinSword_Mat", "png", "png"], "SunSword_Mesh": ["SunSword_Mat", "png", ""], "MeteorSword_Mesh": ["MeteorSword_Mat", "png", "png"],
	"IceSword_Mesh": ["IceSword_Mat", "png", "png"], "SpaceSword_Mesh": ["PointySword_Mat", "jpg", "jpg"], "polySurface124": ["LavaSword_Mat", "png", "png"]}

static func espada(nome: String) -> Node3D:
	var n := abrir("esp/Swords_Group.fbx"); var fora := Node3D.new(); fora.add_child(n)
	var e: Array = ESPADAS[nome]
	var par := {"pintura": imagem("esp/%s_Base_Color.%s" % [e[0], e[1]]), "ganho": 1.0}
	if e[2] != "": par.acesa = imagem("esp/%s_Emissive.%s" % [e[0], e[2]]); par.acende = 0.7
	for q: MeshInstance3D in malhas(n):
		q.visible = q.name == nome
		if q.visible: q.material_override = tinta(par, 0.0)
	return fora

static func nautilia() -> Node3D:
	var n := abrir("A_Nautilia.fbx")
	for q: MeshInstance3D in malhas(n): q.material_override = tinta({"pintura": imagem("M_Nautilia_Albedo.png"), "ganho": 1.7}, 0.0)
	return n

## Besta: a textura do pacote não veio no zip; pintada com madeira e ferro nossos pela posição na paleta.
static func besta(arq: String) -> MeshInstance3D:
	var k := Malha.new()
	for q: MeshInstance3D in malhas(abrir(arq)):
		var a := q.mesh.surface_get_arrays(0); var v: PackedVector3Array = a[0]; var uv: PackedVector2Array = a[4]; var ix: PackedInt32Array = a[12]
		for i in range(0, ix.size(), 3):
			var c := uv[ix[i]]
			var cor := Color("#8a5a34"); k.tex("gaia_madeira_casa", 0.8)
			if c.x > 0.5: cor = Color("#8d929c"); k.tex("comum_metal_ferro", 0.7)
			if c.y < 0.25: cor = Color("#d9c49a"); k.tex()
			k.tri(v[ix[i]], v[ix[i + 1]], v[ix[i + 2]], cor)
	return k.no()

const MARMORE := {"marble": "#f3cfcb", "marble light": "#fbeee8", "marble dark": "#dba9a8", "warm white": "#f6e4d8", "mid grey": "#c0a5a4", "terracotta": "#d9707f", "aegean blue": "#4f9a63", "aegean blue dark": "#2f7a5a", "dark wood": "#7a4638", "soot black": "#4a2a3a", "olive green": "#e58bb0"}

## Prédio grego: todas as peças numa malha só, no mármore rosado de Vênus. Uma chamada de desenho.
static func grego(arq: String, escala: float) -> MeshInstance3D:
	var k := Malha.new(); k.varia = 0.035
	var n := abrir(arq)
	for q: MeshInstance3D in malhas(n):
		var tr := Transform3D(); var x: Node = q
		while x is Node3D: tr = (x as Node3D).transform * tr; x = x.get_parent()
		for s in q.mesh.get_surface_count():
			var nome: String = q.mesh.surface_get_material(s).resource_name
			var cor := Color(MARMORE.get(nome, "#ff00ff"))
			var parede := str(q.name).begins_with("cella") or str(q.name).begins_with("wall")
			if nome.begins_with("marble") or nome in ["warm white", "mid grey"]: k.tex("mercurio_parede_pedra-clara" if parede else "gaia_parede_reboco-creme", 0.95)
			elif nome == "terracotta": k.tex("gaia_telhado_telha-barro", 0.95)
			elif nome == "dark wood": k.tex("gaia_madeira_casa", 0.8)
			elif nome == "olive green": k.tex("gaia_parede_reboco-creme", 0.95)
			else: k.tex()
			var a := q.mesh.surface_get_arrays(s); var v: PackedVector3Array = a[0]
			var ix: PackedInt32Array = a[12] if a[12] else PackedInt32Array(range(v.size()))
			for i in range(0, ix.size(), 3):
				k.tri(tr * v[ix[i]] * escala, tr * v[ix[i + 1]] * escala, tr * v[ix[i + 2]] * escala, cor)
	n.free()
	return k.no()

## Árvore que entorta em coração: o tronco racha em dois galhos que abrem, sobem e se encontram no vale.
static func _coracao(t: float) -> Vector2:
	return Vector2(16.0 * pow(sin(t), 3.0), 13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t))

static func arvore_coracao(sem: int, alt := 1.0) -> MeshInstance3D:
	var m := Malha.new(); m.varia = 0.05
	var casca := Color("#8a5a4c")
	var p := func(t: float) -> Vector3:
		var c := _coracao(t); return Vector3(c.x * 0.105, (c.y + 17.0) * 0.105 + 1.0, 0.0) * alt
	m.tex("gaia_arvore_tronco", 0.6)
	m.em(Vector3(0, -0.2, 0)).cilindro(0.42 * alt, 0.24 * alt, 1.5 * alt, 8, casca)
	for i in 6: m.em(Vector3(cos(i * 1.05) * 0.3, -0.02, sin(i * 1.05) * 0.3) * alt, Vector3(sin(i * 1.05) * 72, 0, -cos(i * 1.05) * 72)).cilindro(0.14 * alt, 0.02, 0.75 * alt, 5, casca.darkened(0.1))
	m.em(Vector3.ZERO)
	for lado: float in [1.0, -1.0]:
		for i in 12:
			Obra.viga_de(m, p.call((PI - i * PI / 12.0) * lado), p.call((PI - (i + 1) * PI / 12.0) * lado), lerpf(0.34, 0.10, i / 12.0) * alt, casca)
	var cores: Array[Color] = [Color("#f07fae"), Color("#ffc6d8"), Color("#b8467f")]
	var r := RandomNumberGenerator.new(); r.seed = sem
	# Copa cheia no contorno, com o miolo do coração aberto para o céu.
	for lado: float in [1.0, -1.0]:
		for i in 9:
			var t := lado * lerpf(2.45, 0.16, i / 8.0)
			var c: Vector3 = p.call(t); var raio := (0.56 + 0.10 * sin(i * PI / 8.0) + r.randf_range(-0.04, 0.04)) * alt
			c.z += r.randf_range(-0.12, 0.12)
			var lados := 9; var aneis := 6
			for q in 1:
				m.tex("gaia_parede_reboco-creme", 1.0); m.em(Vector3.ZERO)
				var ini := m._v.size()
				var pt := func(jj: int, ii: int) -> Vector3:
					var fi := PI * jj / aneis; var th := TAU * (posmod(ii, lados) + (jj % 2) * 0.5) / lados
					var rr := raio * (1.0 + 0.10 * sin(th * 3.0 + i) * sin(fi * 2.0 + i))
					return c + Vector3(sin(fi) * cos(th), cos(fi) * 0.92, sin(fi) * sin(th) * 1.15) * rr
				for jj in aneis:
					for ii in lados:
						var a: Vector3 = pt.call(jj, ii); var b: Vector3 = pt.call(jj, ii + 1); var d: Vector3 = pt.call(jj + 1, ii); var e: Vector3 = pt.call(jj + 1, ii + 1)
						for tr: Array in ([[a, b, d], [b, e, d]] if jj % 2 == 0 else [[a, b, e], [a, e, d]]):
							var y: float = clampf(((tr[0].y + tr[1].y + tr[2].y) / 3.0 - c.y) / raio * 0.5 + 0.5, 0.0, 1.0)
							m.tri(tr[0], tr[1], tr[2], cores[2].lerp(cores[0], smoothstep(0.05, 0.45, y)).lerp(cores[1], smoothstep(0.55, 1.0, y)), c)
				# Pétalas deitadas, uma fileira sobre a outra: quebram a bola e fazem a borda macia.
				m.tex()
				for n in 90:
					var th := n * 2.399; var y := 1.0 - 1.9 * (n + 0.5) / 90.0; var h := sqrt(1.0 - y * y)
					var d := Vector3(cos(th) * h, y, sin(th) * h); var o := c + d * Vector3(1, 0.92, 1.15) * raio * 0.97
					var ds := (Vector3.DOWN + d * y); ds = ds.normalized() if ds.length() > 0.1 else Vector3(cos(th), 0, sin(th))
					var u := d.cross(ds).normalized() * 0.075 * alt; var v := (ds + d * 0.55).normalized() * 0.19 * alt
					var cor := cores[2].lerp(cores[0], smoothstep(-0.9, -0.1, y)).lerp(cores[1], smoothstep(0.1, 0.9, y)).lightened(0.12 * fposmod(n * 0.37, 1.0))
					m.quad(o - u * 0.6, o + u * 0.6, o + u + v * 0.6, o - u + v * 0.6, cor, c)
					m.tri(o - u + v * 0.6, o + u + v * 0.6, o + v, cor.lightened(0.1), c)
				for x in range(ini, m._v.size()): m._n[x] = ((m._v[x] - c).normalized() * 0.7 + (m._v[x] - Vector3(0, 2.6 * alt, 0)).normalized() * 0.5).normalized()
	return m.no()

## Fofúo em três silhuetas: 0 pompom de orelha de gato, 1 gota de orelha comprida caída, 2 urso baixo de topete.
static func fofuo(v: int) -> Node3D:
	var n := Node3D.new(); var m := Malha.new(); m.varia = 0.02
	var cima: Color = [Color("#ff9cc4"), Color("#ffb79f"), Color("#e889d8")][v]
	var baixo: Color = [Color("#fff1ea"), Color("#fff3df"), Color("#ffe9f6")][v]
	var fundo: Color = [Color("#d65f94"), Color("#d9775f"), Color("#a94fa0")][v]
	var eixo: Vector3 = [Vector3(0.47, 0.45, 0.45), Vector3(0.43, 0.52, 0.42), Vector3(0.52, 0.40, 0.46)][v]
	var meio := Vector3(0, eixo.y + 0.05, 0)
	# Superfície do corpo na direção d; a gota afina em cima.
	var pele := func(d: Vector3) -> Vector3:
		var k := 1.0 - (0.26 * smoothstep(-0.2, 1.0, d.y) if v == 1 else 0.0)
		return meio + Vector3(d.x * eixo.x * k, d.y * eixo.y, d.z * eixo.z * k)
	var cor_em := func(y: float) -> Color: return fundo.lerp(cima, smoothstep(-1.0, 0.1, y)).lerp(cima.lightened(0.25), smoothstep(0.5, 1.0, y))
	var ini := m._v.size()
	m.em(meio, Vector3.ZERO, eixo * 0.97 * (Vector3(0.93, 1, 0.93) if v == 1 else Vector3.ONE)).bola(1.0, 18, 12, cima.darkened(0.08))
	m.em(Vector3.ZERO)
	# Pelo deitado, em fileiras que se cobrem: a de cima tampa a raiz da de baixo.
	var fil := 15
	for j in fil:
		var y := 0.97 - 1.80 * j / (fil - 1.0); var h := sqrt(maxf(0.0, 1.0 - y * y)); var q := maxi(5, int(40 * h))
		for i in q:
			var a := TAU * (i + 0.5 * (j % 2)) / q + sin(i * 7.1 + j) * 0.04
			var d := Vector3(sin(a) * h, y, -cos(a) * h)
			if d.z < 0.0 and Vector2(d.x / 0.76, (d.y - 0.08) / (0.62 if v == 2 else 0.54)).length() < 1.0: continue
			var o: Vector3 = pele.call(d); var fora := (d / eixo).normalized()
			var desce := (Vector3.DOWN - fora * Vector3.DOWN.dot(fora)); desce = desce.normalized() if desce.length() > 0.05 else Vector3(sin(a), 0, -cos(a))
			var comp := (0.155 + 0.035 * sin(i * 5.7 + j * 2.0)); var u := fora.cross(desce).normalized() * (0.056 + 0.010 * sin(i * 3.3 + j))
			var p1 := o + desce * comp * 0.55 + fora * 0.045; var p2 := o + desce * comp + fora * (0.050 + 0.02 * sin(i * 2.1 + j))
			var c: Color = cor_em.call(y); c = c.lightened(0.10 * (0.5 + 0.5 * sin(i * 2.7 + j * 1.9)))
			o -= fora * 0.02
			m.quad(o - u, o + u, p1 + u * 0.92, p1 - u * 0.92, c, meio)
			m.tri(p1 - u * 0.92, p1 + u * 0.92, p2, c.lightened(0.12), meio)
	# Pelo recebe luz como uma bola só, não como mil placas.
	for i in range(ini, m._v.size()): m._n[i] = ((m._v[i] - meio) / (eixo * eixo)).normalized()
	var rosto: Vector3 = pele.call(Vector3(0, 0.06, -0.998)); var ry := rosto.y; var rz := rosto.z
	ini = m._v.size()
	var cr := Vector3(0, ry, rz + 0.155)
	m.em(cr, Vector3.ZERO, Vector3(0.335, 0.235, 0.185)).bola(1.0, 18, 10, baixo)
	for i in range(ini, m._v.size()): m._n[i] = ((m._v[i] - cr) / Vector3(0.112, 0.055, 0.034)).normalized()
	for s: float in [-1.0, 1.0]:
		m.em(Vector3(0.150 * s, ry + 0.030, rz - 0.010), Vector3(0, -20 * s, 0), Vector3(0.80, 1.05, 0.35)).bola(0.082, 14, 8, Color("#2a1430"))
		m.em(Vector3(0.150 * s - 0.024, ry + 0.062, rz - 0.040)).bola(0.024, 8, 5, Color("#ffffff"))
		m.em(Vector3(0.150 * s + 0.022, ry - 0.004, rz - 0.040)).bola(0.012, 6, 4, Color("#ffc4e4"))
		m.em(Vector3(0.232 * s, ry - 0.070, rz + 0.022), Vector3(0, -42 * s, 0), Vector3(1.0, 0.6, 0.3)).bola(0.045, 10, 5, Color("#ff86ab"))
		m.em(Vector3(0.18 * s, 0.05, -0.27), Vector3.ZERO, Vector3(1.0, 0.62, 1.3)).bola(0.105, 10, 6, fundo.lightened(0.15))
		m.em(Vector3(0.016 * s, ry - 0.036, rz - 0.032)).bola(0.021, 8, 5, Color("#d93a68"))
		# Sorriso
		for i in 5:
			var a := lerpf(0.15, 2.4, i / 4.0); m.em(Vector3((0.020 + 0.020 * (1.0 - cos(a))) * s, ry - 0.082 - 0.016 * sin(a), rz - 0.024)).bola(0.0065, 5, 3, Color("#7a2848"))
		if v == 0:
			var b: Vector3 = pele.call(Vector3(0.55 * s, 0.80, 0.0))
			m.em(b - Vector3(0, 0.05, 0), Vector3(0, 0, -26 * s), Vector3(1, 1, 0.5)).cilindro(0.135, 0.02, 0.27, 9, cima)
			m.em(b + Vector3(0, -0.03, -0.045), Vector3(0, 0, -26 * s), Vector3(1, 1, 0.35)).cilindro(0.085, 0.012, 0.19, 7, baixo)
		elif v == 1:
			var x: Vector3 = pele.call(Vector3(0.62 * s, 0.76, 0.0)) - Vector3(0.04 * s, 0, 0)
			for i in 4:
				m.em(x, Vector3(0, 0, -[98.0, 146.0, 168.0, 176.0][i] * s), Vector3(1, 1, 0.42)).cilindro([0.075, 0.095, 0.125, 0.125][i], [0.095, 0.125, 0.125, 0.03][i], 0.17, 10, cima.lerp(baixo, i * 0.22))
				x = m.t * Vector3(0, 0.15, 0)
		else:
			var b: Vector3 = pele.call(Vector3(0.70 * s, 0.68, 0.0))
			m.em(b, Vector3.ZERO, Vector3(1, 1, 0.55)).bola(0.125, 12, 7, cima)
			m.em(b + Vector3(0, 0.0, -0.045), Vector3.ZERO, Vector3(1, 1, 0.4)).bola(0.078, 10, 6, baixo)
	m.em(Vector3(0, ry - 0.058, rz - 0.030), Vector3.ZERO, Vector3(1, 1, 0.6)).cilindro(0.0, 0.033, 0.030, 8, Color("#d93a68"))
	# Rabo e topete
	var tras: Vector3 = pele.call(Vector3(0, -0.25, 0.97))
	for i in 3: m.em(tras + Vector3([0.0, 0.07, -0.05][i], 0.05 * i, 0.05 + 0.02 * i)).bola(0.11, 10, 6, cima.lerp(baixo, 0.4 + 0.2 * i))
	if v != 1:
		var topo: Vector3 = pele.call(Vector3(0, 1, 0))
		for i in 5: m.em(topo + Vector3((i - 2) * 0.030, -0.03, -0.03), Vector3(-28 - i * 3, 0, (2 - i) * 21), Vector3(1, 1, 0.6)).cilindro(0.05, 0.0, 0.20 + (0.05 if i == 2 else 0.0), 6, cima.lerp(baixo, 0.55))
	else:   # florzinha na testa
		var o: Vector3 = pele.call(Vector3(0.18, 0.80, -0.57))
		for i in 5: m.em(o + Vector3(cos(i * 1.257), sin(i * 1.257), -0.25) * 0.045, Vector3.ZERO, Vector3(1, 1, 0.5)).bola(0.036, 7, 4, Color("#ffffff"))
		m.em(o + Vector3(0, 0, -0.030)).bola(0.024, 7, 4, Color("#ffcf5a"))
	n.add_child(m.no())
	return n

## Relva rosa e verde com pétalas e caminho de mármore, assentada no relevo.
static func relva(centro: Vector2, lado: float, passo: float) -> MeshInstance3D:
	var m := Malha.new(); m.varia = 0.03
	var q := int(lado / passo)
	var h := func(x: float, z: float) -> Vector3:
		var v: Vector3 = Jogo.mundo.no_chao(Vector2(x, z)); return v + Vector3(0, 0.035, 0)
	for i in q:
		for j in q:
			var x := centro.x - lado / 2 + i * passo; var z := centro.y - lado / 2 - 9.0 + j * passo
			var mx := x + passo / 2 - centro.x; var mz := z + passo / 2 - centro.y
			if absf(mx - 1.6 * sin(mz * 0.16)) < 1.0 and mz < -1.0: m.tex("mercurio_chao_estrada-pedra", 0.7)
			else: m.tex("gaia_parede_reboco-creme", 1.0)
			var trilha := m._camada == 24; var ini := m._v.size()
			m.quad(h.call(x, z), h.call(x + passo, z), h.call(x + passo, z + passo), h.call(x, z + passo), Color.WHITE, Vector3(x, -99, z))
			for k in range(ini, m._v.size()):
				var p := m._v[k] - Vector3(centro.x, 0, centro.y)
				var ru := sin(p.x * 0.43 + 1.0) * cos(p.z * 0.37) + 0.6 * sin(p.x * 0.91 - p.z * 0.71) + 0.25 * sin(p.x * 2.9 + p.z * 1.7)
				m._n[k] = Vector3.UP
				m._c[k] = m._tinta(Color("#f0d3cd") if trilha else Color("#6f9f4a").lerp(Color("#4f8446"), smoothstep(-0.2, -1.2, ru)).lerp(Color("#e58fb2"), smoothstep(0.35, 1.05, ru)))
	m.tex()
	for i in 900:
		var x := centro.x + (fposmod(sin(i * 12.99) * 4375.5, 1.0) - 0.5) * lado * 0.9; var z := centro.y - 9.0 + (fposmod(sin(i * 78.2) * 4375.5, 1.0) - 0.5) * lado * 0.9
		var o: Vector3 = h.call(x, z) + Vector3(0, 0.012, 0); var a := i * 1.7; var u := Vector3(cos(a), 0, sin(a)) * 0.07; var w := Vector3(-sin(a), 0.15, cos(a)) * 0.05
		m.quad(o - u, o + w, o + u, o - w, [Color("#ffd3e2"), Color("#ff9cc0"), Color("#fff0f4")][i % 3], o - Vector3(0, 9, 0))
	return m.no()

## Flor de Vênus: seis pétalas em coração e miolo aceso.
static func flor(cor: Color, sem: int) -> MeshInstance3D:
	var m := Malha.new(); var alt := 0.32 + 0.12 * absf(sin(sem * 2.3))
	m.em(Vector3.ZERO).cilindro(0.016, 0.012, alt, 5, Color("#4f8f4a"))
	m.em(Vector3.ZERO)
	for l: float in [1.0, -1.0]: m.pano2(Vector3(0, 0.05, -0.02), Vector3(0, 0.05, 0.02), Vector3(0.13 * l, 0.15, 0.03), Vector3(0.13 * l, 0.15, -0.03), Color("#5fa352"))
	for c in 2:          # duas voltas de pétala em taça, cada uma terminando em coração
		for i in 5:
			m.em(Vector3(0, alt, 0), Vector3(0, i * 72 + c * 36, 0)); var g := [1.0, 0.66][c] as float; var y := [0.045, 0.085][c] as float
			var x := cor.lightened(0.22 * c)
			m.pano2(Vector3(-0.018, 0, 0.01), Vector3(0.018, 0, 0.01), Vector3(0.062, y, 0.10) * Vector3(g, 1, g), Vector3(-0.062, y, 0.10) * Vector3(g, 1, g), x)
			for l: float in [1.0, -1.0]: m.pano2(Vector3(0, y, 0.10) * Vector3(1, 1, g), Vector3(0.062 * l, y, 0.10) * Vector3(g, 1, g), Vector3(0.050 * l, y + 0.03, 0.155) * Vector3(g, 1, g), Vector3(0.016 * l, y + 0.03, 0.150) * Vector3(g, 1, g), x.lightened(0.15))
	m.em(Vector3(0, alt + 0.03, 0)).bola(0.026, 7, 5, Color("#ffd873"))
	return m.no()
