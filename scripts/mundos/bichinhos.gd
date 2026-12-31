class_name Bichinhos
extends Node3D
## Passarinhos e borboletas que só dão vida ao lugar: não atacam, não têm colisão nem queda.
## Dois MultiMesh (duas chamadas de desenho) com umas trinta figuras que mudam de lugar junto com o jogador.

const PASSAROS := {"gaia": ["#9a6a44", "#5f86c4", "#c4573c", "#8c7a5c"], "mercurio": ["#d98a3c", "#b9b2a4", "#7a8aa6"], "venus": ["#f4eee6", "#f0d8d8", "#a9785a"]}
const BORBOLETAS := {"gaia": ["#f2b134", "#5aa0e8", "#f4f0e2", "#e0673c"], "mercurio": ["#f0a040", "#e8dcc0", "#c87ad8"], "venus": ["#ff8fb4", "#fff0f4", "#ffc46a", "#c98af0"]}
const ALCANCE := 30.0

var _aves: MultiMeshInstance3D
var _borb: MultiMeshInstance3D
var aves: Array = []         ## {p, alvo, de, k, dur, voa, fase, gui, espera, bando, cor}
var borb: Array = []
var _bandos: Array = []      ## [centro, susto]
var _r := RandomNumberGenerator.new()
var _t := 0.0

func montar(mid: String) -> void:
	_r.randomize()
	_aves = _multi(_passaro(), 0.0, 27.0)
	_borb = _multi(_borboleta(), 1.0, 15.0)
	var fd := Fadas.new(); add_child(fd); fd.montar(mid)
	var cp: Array = PASSAROS.get(mid, PASSAROS.gaia); var cb: Array = BORBOLETAS.get(mid, BORBOLETAS.gaia)
	for b in 4:
		_bandos.append([Vector3.INF, 0.0])
		for i in 4: aves.append({"p": Vector3.INF, "de": Vector3.ZERO, "alvo": Vector3.ZERO, "k": 1.0, "dur": 1.0, "voa": 0.0, "fase": _r.randf(), "gui": _r.randf() * TAU, "espera": _r.randf_range(0.3, 4.0), "bando": b, "tam": _r.randf_range(0.85, 1.15), "cor": Color(cp[b % cp.size()]).lightened(_r.randf() * 0.12)})
	for i in 16: borb.append({"p": Vector3.INF, "alvo": Vector3.ZERO, "v": Vector3.ZERO, "voa": 1.0, "fase": _r.randf(), "gui": 0.0, "espera": 0.0, "tam": _r.randf_range(0.8, 1.25), "cor": Color(cb[i % cb.size()])})
	_aves.multimesh.instance_count = aves.size(); _borb.multimesh.instance_count = borb.size()
	for i in aves.size(): _aves.multimesh.set_instance_color(i, aves[i].cor)
	for i in borb.size(): _borb.multimesh.set_instance_color(i, borb[i].cor)

func _multi(malha: Mesh, abre: float, ritmo: float) -> MultiMeshInstance3D:
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = MultiMesh.new()
	mi.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	mi.multimesh.use_colors = true
	mi.multimesh.use_custom_data = true
	mi.multimesh.mesh = malha
	var mt := ShaderMaterial.new()
	mt.shader = load("res://recursos/sombreadores/bichinho.gdshader")
	mt.set_shader_parameter("abre", abre); mt.set_shader_parameter("ritmo", ritmo)
	mi.material_override = mt
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3.ONE * -400, Vector3.ONE * 800)
	add_child(mi)
	return mi

func _process(delta: float) -> void:
	var j: Node3D = Jogo.jogador
	if not is_instance_valid(j): return
	var poucos := int(Jogo.grafico.get("particulas", 2)) == 0
	var dia := not Jogo.de_noite()
	_aves.visible = dia; _borb.visible = dia and not poucos and Jogo.clima()[0] != "vento"
	if not dia: return
	delta = minf(delta, 0.1); _t += delta
	var pj := j.global_position
	_voar_aves(delta, pj)
	if _borb.visible: _voar_borboletas(delta, pj)

# ---------------------------------------------------------------- passarinhos
func _chao_perto(c: Vector3, r0: float, r1: float) -> Vector3:
	for i in 10:
		var q := Vector2(c.x, c.z) + Vector2.from_angle(_r.randf() * TAU) * _r.randf_range(r0, r1)
		if Jogo.mundo.livre(q, 0.3) and not Jogo.mundo.em_perigo(Jogo.mundo.no_chao(q)): return Jogo.mundo.no_chao(q)
	return Vector3.INF

func _mandar(a: Dictionary, alvo: Vector3, vel: float) -> void:
	a.de = a.p; a.alvo = alvo; a.k = 0.0
	a.dur = maxf(0.35, (a.p as Vector3).distance_to(alvo) / vel)
	a.gui = atan2(-(alvo.x - a.p.x), -(alvo.z - a.p.z))

func _voar_aves(delta: float, pj: Vector3) -> void:
	for b: Array in _bandos:
		b[1] = float(b[1]) - delta
		if b[0] == Vector3.INF or (b[0] as Vector3).distance_to(pj) > ALCANCE + 14.0:
			# Bando que ficou para trás reaparece adiante, longe o bastante para ninguém ver.
			var novo := _chao_perto(pj, 16.0, ALCANCE)
			if novo == Vector3.INF: continue
			b[0] = novo
			for a: Dictionary in aves:
				if _bandos[a.bando] == b:
					var q := _chao_perto(novo, 0.4, 2.4)
					a.p = q if q != Vector3.INF else novo
					a.k = 1.0; a.voa = 0.0
	for i in aves.size():
		var a: Dictionary = aves[i]; var b: Array = _bandos[a.bando]
		if a.p == Vector3.INF: _aves.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO)); continue
		var perto: float = (a.p as Vector3).distance_to(pj)
		if float(a.k) >= 1.0 and perto < 4.6 and float(b[1]) <= 0.0:
			# Um se assusta e o bando inteiro levanta voo para o mesmo lado.
			b[1] = 2.5
			var foge := ((a.p as Vector3) - pj) * Vector3(1, 0, 1)
			var longe := _chao_perto((a.p as Vector3) + foge.normalized() * 17.0, 0.0, 6.0)
			b[0] = longe if longe != Vector3.INF else (b[0] as Vector3) + foge.normalized() * 14.0
			Som.em("asa", a.p, 1.9)
			for o: Dictionary in aves:
				if o.bando == a.bando:
					var q := _chao_perto(b[0], 0.3, 2.6)
					_mandar(o, q if q != Vector3.INF else Jogo.mundo.no_chao(Vector2(b[0].x, b[0].z)), _r.randf_range(6.5, 8.5))
		if float(a.k) < 1.0:
			a.k = minf(1.0, float(a.k) + delta / float(a.dur))
			var k: float = a.k
			var alto: float = minf(4.5, (a.de as Vector3).distance_to(a.alvo) * 0.24)
			a.p = (a.de as Vector3).lerp(a.alvo, k * k * (3.0 - 2.0 * k)) + Vector3.UP * alto * sin(PI * pow(k, 0.8))
			a.voa = minf(1.0, float(a.voa) + delta * 9.0) if k < 0.93 else maxf(0.0, float(a.voa) - delta * 6.0)
			if k >= 1.0: a.espera = _r.randf_range(0.6, 3.5)
		else:
			a.voa = maxf(0.0, float(a.voa) - delta * 6.0)
			a.espera = float(a.espera) - delta
			if float(a.espera) <= 0.0:
				a.espera = _r.randf_range(0.5, 3.2)
				if _r.randf() < 0.6:      # pulinho
					var d := Vector2.from_angle(_r.randf() * TAU) * _r.randf_range(0.25, 0.6)
					_mandar(a, Jogo.mundo.no_chao(Vector2(a.p.x, a.p.z) + d), 1.5); a.dur = 0.22
				else: a.gui = float(a.gui) + _r.randf_range(-1.5, 1.5)
		if float(a.dur) < 0.3: a.voa = 0.0
		# Bica o chão de vez em quando.
		var bica := maxf(0.0, sin(_t * 7.0 + float(a.fase) * 40.0)) * smoothstep(0.55, 0.8, sin(_t * 0.9 + float(a.fase) * 20.0)) if float(a.k) >= 1.0 else 0.0
		var bs := Basis.from_euler(Vector3(-0.9 * bica + 0.22 * float(a.voa), a.gui, 0)).scaled(Vector3.ONE * float(a.tam))
		_aves.multimesh.set_instance_transform(i, Transform3D(bs, a.p))
		_aves.multimesh.set_instance_custom_data(i, Color(a.voa, a.fase, 0, 0))

# ---------------------------------------------------------------- borboletas
func _voar_borboletas(delta: float, pj: Vector3) -> void:
	for i in borb.size():
		var a: Dictionary = borb[i]
		if a.p == Vector3.INF or Vector2(a.p.x - pj.x, a.p.z - pj.z).length() > 20.0:
			var q := _chao_perto(pj, 4.0 if a.p == Vector3.INF else 13.0, 18.0)
			if q == Vector3.INF: _borb.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO)); continue
			a.p = q + Vector3.UP * _r.randf_range(0.5, 1.5); a.alvo = a.p; a.espera = 0.0; a.voa = 1.0
		var perto: float = (a.p as Vector3).distance_to(pj + Vector3.UP)
		if float(a.voa) < 0.5 and perto > 2.4 and float(a.espera) > 0.0: a.espera = float(a.espera) - delta   # pousada, abre e fecha a asa
		else:
			if (a.p as Vector3).distance_to(a.alvo) < 0.35 or perto < 1.6 and float(a.espera) <= 0.0:
				if a.has("pousa"): a.erase("pousa"); a.voa = 0.0; a.espera = _r.randf_range(1.5, 5.0)
				var d := Vector2.from_angle(_r.randf() * TAU) * _r.randf_range(1.2, 4.0)
				if perto < 2.4: d = Vector2(a.p.x - pj.x, a.p.z - pj.z).normalized() * 4.0
				var f: Vector3 = Jogo.mundo.no_chao(Vector2(a.p.x, a.p.z) + d)
				if perto > 3.0 and _r.randf() < 0.3: a.pousa = true; a.alvo = f + Vector3.UP * 0.34
				else: a.alvo = f + Vector3.UP * _r.randf_range(0.5, 1.9)
				if float(a.voa) < 0.5: _pintar(i, a); continue
			a.voa = 1.0; a.espera = 0.0
			var quer := ((a.alvo as Vector3) - (a.p as Vector3)).normalized() * 1.5
			a.v = (a.v as Vector3).lerp(quer, 1.0 - exp(-2.4 * delta))
			# Sobe e desce aos trancos, como borboleta mesmo.
			a.p = (a.p as Vector3) + (a.v as Vector3) * delta + Vector3(sin(_t * 3.1 + i), sin(_t * 8.3 + i * 2.0) * 1.3, cos(_t * 2.7 + i)) * delta * 0.55
			a.p.y = maxf(a.p.y, Jogo.mundo.altura(a.p.x, a.p.z) + 0.25)
			if (a.v as Vector3).length() > 0.1: a.gui = lerp_angle(a.gui, atan2(-a.v.x, -a.v.z), 1.0 - exp(-5.0 * delta))
		_pintar(i, a)

func _pintar(i: int, a: Dictionary) -> void:
	_borb.multimesh.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(0.25, a.gui, 0)).scaled(Vector3.ONE * float(a.tam)), a.p))
	_borb.multimesh.set_instance_custom_data(i, Color(a.voa, a.fase, 0, 0))

# ---------------------------------------------------------------- malhas
class Tira:
	var v := PackedVector3Array(); var n := PackedVector3Array(); var c := PackedColorArray(); var u := PackedVector2Array()
	func tri(a: Vector3, b: Vector3, d: Vector3, cor: float, asa := 0.0) -> void:
		var nn := (d - a).cross(b - a).normalized()
		for p: Vector3 in [a, b, d]: v.append(p); n.append(nn); c.append(Color.WHITE); u.append(Vector2(cor, asa))
	func pronta() -> ArrayMesh:
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_NORMAL] = n; arr[Mesh.ARRAY_COLOR] = c; arr[Mesh.ARRAY_TEX_UV] = u
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		return m
	## Bola achatada: anéis ao longo de Z, barriga mais clara.
	func bola(o: Vector3, r: Vector3, lados: int, aneis: int, barriga := true) -> void:
		var ps: Array = []
		for i in aneis + 1:
			var t := PI * i / aneis; var l: Array = []
			for k in lados: l.append(o + Vector3(sin(TAU * k / lados) * sin(t) * r.x, cos(TAU * k / lados) * sin(t) * r.y, -cos(t) * r.z))
			ps.append(l)
		for i in aneis:
			for k in lados:
				var q := (k + 1) % lados
				var cor := 0.2 if barriga and cos(TAU * (k + 0.5) / lados) < -0.2 else 0.0
				if i > 0: tri(ps[i][k], ps[i][q], ps[i + 1][k], cor)
				if i < aneis - 1: tri(ps[i][q], ps[i + 1][q], ps[i + 1][k], cor)

static func _passaro() -> Mesh:
	var t := Tira.new()
	t.bola(Vector3(0, 0.105, 0), Vector3(0.060, 0.062, 0.105), 6, 5)
	t.bola(Vector3(0, 0.185, -0.085), Vector3(0.050, 0.050, 0.052), 6, 4, false)
	for s: float in [-1.0, 1.0]:
		t.tri(Vector3(0.014 * s, 0.186, -0.130), Vector3(0, 0.176, -0.178), Vector3(0, 0.198, -0.130), 0.6)     # bico
		t.tri(Vector3(0.014 * s, 0.182, -0.130), Vector3(0, 0.168, -0.130), Vector3(0, 0.176, -0.178), 0.6)
		t.tri(Vector3(0.044 * s, 0.200, -0.108), Vector3(0.049 * s, 0.186, -0.092), Vector3(0.049 * s, 0.206, -0.090), 0.9)   # olho
		# asa: duas penas largas, a de fora mais escura
		var a := Vector3(0.050 * s, 0.135, -0.055); var b := Vector3(0.050 * s, 0.125, 0.075)
		var c := Vector3(0.155 * s, 0.135, -0.045); var d := Vector3(0.145 * s, 0.130, 0.085); var e := Vector3(0.265 * s, 0.135, 0.030)
		t.tri(a, c, b, 0.0, 1.0); t.tri(c, d, b, 0.0, 1.0); t.tri(c, e, d, 0.4, 1.0)
		t.tri(Vector3(0.022 * s, 0.050, 0.0), Vector3(0.030 * s, 0.0, -0.022), Vector3(0.030 * s, 0.050, 0.008), 0.6)    # perna
		t.tri(Vector3(0.018 * s, 0.120, 0.080), Vector3(0.045 * s, 0.118, 0.200), Vector3(0, 0.122, 0.190), 0.4)          # rabo
	return t.pronta()

static func _borboleta() -> Mesh:
	var t := Tira.new()
	for s: float in [-1.0, 1.0]:
		var o := Vector3(0.004 * s, 0, 0)
		t.tri(o + Vector3(0, 0, -0.012), Vector3(0.085 * s, 0, -0.075), Vector3(0.105 * s, 0, -0.020), 0.0, 1.0)
		t.tri(o + Vector3(0, 0, -0.012), Vector3(0.105 * s, 0, -0.020), o + Vector3(0, 0, 0.012), 0.0, 1.0)
		t.tri(o + Vector3(0, 0, 0.010), Vector3(0.080 * s, 0, 0.018), Vector3(0.052 * s, 0, 0.078), 0.0, 1.0)
		t.tri(Vector3(0.085 * s, 0.001, -0.075), Vector3(0.112 * s, 0.001, -0.066), Vector3(0.105 * s, 0.001, -0.020), 0.9, 1.0)   # ponta escura
		t.tri(Vector3(0.052 * s, 0.001, 0.078), Vector3(0.080 * s, 0.001, 0.018), Vector3(0.072 * s, 0.001, 0.070), 0.4, 1.0)
	t.bola(Vector3.ZERO, Vector3(0.008, 0.008, 0.050), 4, 3, false)
	for i in t.u.size(): if t.u[i].y < 0.5: t.u[i] = Vector2(0.9, 0.0)
	return t.pronta()
