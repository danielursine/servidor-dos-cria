class_name Caverna
extends Sala
## A toca das aranhas, embaixo do buraco da Anfisbena: galerias e salões num campo de distância só, malha em cinco
## pedaços (o que está fora da câmera não se desenha) e tudo o que vive nela parado enquanto ninguém está dentro.

## Salões: x, z, raio, altura do teto, chão.
const SALOES := [[0.0, 0.0, 3.8, 4.4, 0.0], [-19.0, -8.0, 7.6, 6.0, -1.2], [-42.0, -4.0, 8.6, 6.6, -2.4], [-54.0, -36.0, 15.5, 9.6, -4.0], [-73.0, -59.0, 5.6, 5.0, -3.4]]
## Galerias: de, para (x, z, chão), raio, altura.
const GALERIAS := [[0.0, 0.0, 0.0, -10.0, -1.0, -0.6, 2.5, 3.5], [-10.0, -1.0, -0.6, -19.0, -8.0, -1.2, 2.5, 3.5], [-19.0, -8.0, -1.2, -31.0, 1.0, -1.8, 2.5, 3.4], [-31.0, 1.0, -1.8, -42.0, -4.0, -2.4, 2.6, 3.4],
	[-42.0, -4.0, -2.4, -46.0, -16.0, -3.2, 2.8, 3.8], [-46.0, -16.0, -3.2, -53.0, -26.0, -4.0, 3.0, 4.2], [-54.0, -36.0, -4.0, -66.0, -50.0, -3.6, 2.5, 3.4], [-66.0, -50.0, -3.6, -73.0, -59.0, -3.4, 2.5, 3.4]]
const TERRA := ["#5a4a4a", "#5c4c44", "#4c5044", "#54444e", "#6a4c50"]
const ROCHA := ["#6c6276", "#746860", "#5f6a62", "#6a5a70", "#8a6468"]
const PASSO := 1.25
const CANTO := Vector2(-81.0, -67.5)
const NX := 70
const NZ := 59
const COLUNAS := [[-21.5, -11.0, 0.7], [-16.6, -3.8, 0.55], [-39.0, -8.0, 0.75], [-45.5, 0.2, 0.6], [-46.0, -31.0, 1.1], [-61.5, -33.0, 1.2], [-51.0, -45.0, 1.0]]
const VEIOS := [["veio_ferro", -23.5, -5.0], ["veio_ferro", -14.5, -11.5], ["veio_mercurio", -36.5, -8.5], ["veio_mercurio", -47.5, -7.5], ["quartzo", -40.5, 2.0], ["veio_chipre", -42.0, -40.0], ["veio_chipre", -65.5, -40.5],
	["veio_chipre", -58.0, -48.0], ["veio_chipre", -76.0, -56.5], ["veio_chipre", -69.8, -61.5], ["veio_chipre", -75.5, -62.0]]
const OVOS := [[-38.0, -1.5], [-46.5, -2.5], [-43.0, -9.5], [-40.0, 1.0], [-50.5, -29.0], [-59.5, -29.5]]
const BICHOS := [["goblin", -20.0, -9.5, 0.0], ["goblin", -17.0, -8.0, 0.0], ["goblin", -22.0, -6.0, 0.0], ["aranha", -31.0, 0.6, 2.6], ["aranha", -40.0, -6.5, 5.2], ["aranha", -44.5, -4.5, 5.2], ["aranha", -47.0, -17.5, 2.9]]
const TEIAS := [[-28.0, -1.0, 1.7], [-35.5, -1.0, 1.9], [-44.5, -11.0, 2.0], [-50.0, -21.5, 2.0], [-60.0, -40.0, 2.4], [-47.0, -38.0, 2.2]]
const LUMES := [[0, "#7a5aff", 0.6, 7.0], [1, "#ff9a4a", 0.9, 9.0], [2, "#8ae04a", 0.8, 10.0], [3, "#ff6a8a", 1.7, 20.0], [4, "#ff9ac0", 1.3, 9.0]]

var _r := FastNoiseLite.new()
var _campo := PackedFloat32Array()      ## beira, chão e teto de cada vértice
var _pts := PackedVector2Array()
var _bichos: Array = []
var _coletas: Array = []
var _ninho: Array[Filhote] = []
var _cortina: Node3D
var rainha: AranhaRainha

# ---------------------------------------------------------------- forma
## [quanto falta até a parede, chão, altura do teto] neste ponto, na conta da toca.
func medir(p: Vector2) -> Vector3:
	var soma := 0.0; var y := 0.0; var h := 0.0
	for s: Array in SALOES:
		var d := float(s[2]) - Vector2(p.x - s[0], p.y - s[1]).length()
		if d < -7.0: continue
		var w := exp(d * 1.6); soma += w; y += w * float(s[4]); h += w * float(s[3])
	for g: Array in GALERIAS:
		var a := Vector2(g[0], g[1]); var ab := Vector2(g[3], g[4]) - a
		var t := clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
		var d := float(g[6]) - p.distance_to(a + ab * t)
		if d < -7.0: continue
		var w := exp(d * 1.6); soma += w; y += w * lerpf(g[2], g[5], t); h += w * float(g[7])
	if soma <= 0.0: return Vector3(-7.0, 0.0, 1.0)
	return Vector3(log(soma) / 1.6 + _r.get_noise_2d(p.x * 9.0, p.y * 9.0) * 1.1 - 0.15, y / soma, h / soma)

func _piso_em(p: Vector2, m: Vector3) -> float:
	var k := 1.0 - clampf(m.x / 1.6, 0.0, 1.0)
	return m.y + 0.55 * k * k + 0.16 * _r.get_noise_2d(p.x * 16.0 + 50.0, p.y * 16.0)

func _teto_em(p: Vector2, m: Vector3, chao_: float) -> float:
	var k := 1.0 - clampf(m.x / (m.z * 0.55), 0.0, 1.0)
	return chao_ + m.z * sqrt(maxf(0.0, 1.0 - k * k)) * (1.0 + 0.14 * _r.get_noise_2d(p.x * 14.0, p.y * 14.0 + 80.0))

func _local(x: float, z: float) -> Vector2: return Vector2(x - _casca.position.x, z - _casca.position.z)
func chao(x: float, z: float) -> float: var p := _local(x, z); return FUNDO + _piso_em(p, medir(p))
func teto(x: float, z: float) -> float: var p := _local(x, z); var m := medir(p); return FUNDO + _teto_em(p, m, _piso_em(p, m))
func beira(p: Vector2) -> float: return medir(p - Vector2(_casca.position.x, _casca.position.z)).x
func fora_dela(p: Vector3) -> bool:
	var q := _local(p.x, p.z)
	if medir(q).x < 0.7: return true
	return COLUNAS.any(func(c: Array) -> bool: return Vector2(q.x - c[0], q.y - c[1]).length() < float(c[2]) + 0.35)
func aqui(x: float, z: float) -> Vector3: var p := Vector2(x, z); return Vector3(x + _casca.position.x, FUNDO + _piso_em(p, medir(p)), z + _casca.position.z)

func preparar() -> void:
	visible = false; process_mode = Node.PROCESS_MODE_DISABLED
	_r.seed = 4117; _r.frequency = 0.02
	_casca = Node3D.new(); add_child(_casca)
	var g: Vector3 = Jogo.mundo.daqui(porta.global_position)
	_casca.position = Vector3(g.x, FUNDO, g.z)
	_campo.resize((NX + 1) * (NZ + 1) * 3); _pts.resize((NX + 1) * (NZ + 1))
	for j in range(0, NZ + 1, 6): _fila.append(_linhas_de.bind(j, mini(j + 6, NZ + 1)))
	for z in SALOES.size(): _fila.append(_pedaco.bind(z))
	_fila.append(_vestir_toca)
	for i in VEIOS.size(): _fila.append(_veio.bind(i))
	for i in BICHOS.size(): _fila.append(_bicho.bind(i))
	_fila.append(_ovos_e_teias)
	_fila.append(_tesouro)
	if not Jogo.d.bosses.has("aranha_rainha"): _fila.append(_coroar)

func _linhas_de(de: int, ate: int) -> void:
	for j in range(de, ate): for i in NX + 1:
		var p := CANTO + Vector2(i, j) * PASSO; var m := medir(p); var k := j * (NX + 1) + i
		if m.x <= 0.0 and m.x > -2.4:
			# Vértice logo fora da parede encosta nela: chão e teto se fecham sem degrau.
			var gr := Vector2(medir(p + Vector2(0.3, 0)).x - m.x, medir(p + Vector2(0, 0.3)).x - m.x)
			if gr.length() > 0.01: p += gr.normalized() * minf(-m.x, 1.7)
		_pts[k] = p
		var c := _piso_em(p, Vector3(maxf(m.x, 0.0), m.y, m.z))
		_campo[k * 3] = m.x; _campo[k * 3 + 1] = c; _campo[k * 3 + 2] = c if m.x <= 0.0 else _teto_em(p, m, c)

func _zona_de(p: Vector2) -> int:
	var melhor := 0; var perto := 1e9
	for i in SALOES.size():
		var d := Vector2(p.x - SALOES[i][0], p.y - SALOES[i][1]).length() - float(SALOES[i][2])
		if d < perto: perto = d; melhor = i
	return melhor

func _cores_em(p: Vector2) -> Array:
	var t := Color(0, 0, 0); var r := Color(0, 0, 0); var soma := 0.0
	for i in SALOES.size():
		var w := exp(-maxf(0.0, Vector2(p.x - SALOES[i][0], p.y - SALOES[i][1]).length() - float(SALOES[i][2])) / 3.0)
		soma += w; t += Color(TERRA[i]) * w; r += Color(ROCHA[i]) * w
	return [Color(t / soma, 1.0), Color(r / soma, 1.0)]

func _face(m: Malha, q: Array, cor: Color, oco: Vector3, dois: bool) -> void:
	for t: Array in [[q[0], q[1], q[2]], [q[0], q[2], q[3]]]:
		m.tri(t[0], t[1], t[2], cor, ((t[0] as Vector3) + t[1] + t[2]) * (2.0 / 3.0) - oco)
		if dois: m.tri(t[0], t[1], t[2], cor, oco)

func _pedaco(z: int) -> void:
	var m := Malha.new(); m.varia = 0.10
	var rocha := Color(ROCHA[z])
	for j in NZ: for i in NX:
		var k := j * (NX + 1) + i; var q := [k, k + 1, k + NX + 2, k + NX + 1]
		if q.all(func(a: int) -> bool: return _campo[a * 3] <= 0.0) or _zona_de(CANTO + Vector2(i + 0.5, j + 0.5) * PASSO) != z: continue
		var c: Array = q.map(func(a: int) -> Vector3: return Vector3(_pts[a].x, _campo[a * 3 + 1], _pts[a].y))
		var t: Array = q.map(func(a: int) -> Vector3: return Vector3(_pts[a].x, _campo[a * 3 + 2], _pts[a].y))
		# A face olha para o oco: o canto mais fundo do salão, a meia altura.
		var f := 0
		for a in 4: if _campo[q[a] * 3] > _campo[q[f] * 3]: f = a
		var borda: bool = q.any(func(a: int) -> bool: return _campo[a * 3] <= 0.0)      # na beira a malha pode dobrar: pinta os dois lados
		var oco: Vector3 = ((c[f] as Vector3) + t[f]) * 0.5; var cor := _cores_em(_pts[q[f]])
		m.tex("gaia_chao_terra-batida", 0.8).em(Vector3.ZERO); _face(m, c, cor[0], oco, borda)
		m.tex("comum_pedra_molhada", 0.7).em(Vector3.ZERO); _face(m, t, cor[1], oco, borda)
	for c: Array in COLUNAS:
		if _zona_de(Vector2(c[0], c[1])) != z: continue
		var p := Vector2(c[0], c[1]); var d := medir(p); var b := _piso_em(p, d); var h := _teto_em(p, d, b) - b; var r: float = c[2]
		m.tex("comum_pedra_molhada", 0.7)
		m.em(Vector3(p.x, b - 0.3, p.y), Vector3(2, 30, -3)).cilindro(r * 1.5, r * 0.75, h * 0.5 + 0.3, 7, rocha.lightened(0.08))
		m.em(Vector3(p.x, b + h * 0.5, p.y), Vector3(-2, 10, 2)).cilindro(r * 0.75, r * 1.6, h * 0.5 + 0.5, 7, rocha)
	var ale := RandomNumberGenerator.new(); ale.seed = 90 + z
	var s: Array = SALOES[z]
	for i in 8 + int(float(s[2])):
		# Estalactite no teto e dente de pedra no rodapé, nunca no meio do caminho.
		var a := ale.randf() * TAU; var p := Vector2(s[0], s[1]) + Vector2.from_angle(a) * float(s[2]) * ale.randf_range(0.2, 0.95); var d := medir(p)
		if d.x < 0.5: continue
		var b := _piso_em(p, d); var cima := _teto_em(p, d, b); var l := ale.randf_range(0.5, 1.5) * float(s[3]) / 6.0
		m.tex("comum_pedra_molhada", 0.7)
		m.em(Vector3(p.x, cima - l, p.y)).cilindro(0.03, 0.26 * l + 0.1, l + 0.3, 5, rocha.darkened(0.1))
	var mi := m.no(_casca); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var corpo := StaticBody3D.new(); var cs := CollisionShape3D.new(); var f := ConcavePolygonShape3D.new()
	f.backface_collision = true; f.set_faces(mi.mesh.get_faces()); cs.shape = f; corpo.add_child(cs); _casca.add_child(corpo)

## Cristal e cogumelo aceso na beira: marcam o caminho sem gastar luz. Um lume fraco por salão.
func _vestir_toca() -> void:
	var ale := RandomNumberGenerator.new(); ale.seed = 7
	for q: Array in [["cristal", 26], ["fungo", 34]]:
		var ts: Array[Transform3D] = []; var voltas := 0
		while ts.size() < int(q[1]) and voltas < 500:
			voltas += 1
			var p := CANTO + Vector2(ale.randf() * NX, ale.randf() * NZ) * PASSO; var d := medir(p)
			if d.x < 0.55 or d.x > 1.5: continue
			ts.append(Transform3D(Basis(Vector3.UP, ale.randf() * TAU).scaled(Vector3.ONE * ale.randf_range(0.6, 1.15)), Vector3(p.x, _piso_em(p, d) - 0.05, p.y)))
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = Enfeites.peca(q[0], q[0] == "cristal"); mm.instance_count = ts.size()
		for i in ts.size(): mm.set_instance_transform(i, ts[i])
		var n := MultiMeshInstance3D.new(); n.multimesh = mm; n.material_override = Enfeites.tinta(q[0]); n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _casca.add_child(n)
	for l: Array in LUMES:
		var s: Array = SALOES[l[0]]
		_luz(Vector3(s[0], float(s[4]) + float(s[3]) * 0.55, s[1]), Color(l[1]), l[2], l[3], 0.3)
	# Corda de subida e o fio de luz da boca.
	var m := Malha.new(); m.varia = 0.05
	m.em(Vector3(1.6, 0.0, 0.9)).cilindro(0.035, 0.035, 4.6, 5, Color("#a8854e"))
	for i in 7: m.em(Vector3(1.6, 0.35 + 0.6 * i, 0.9)).bola(0.075, 6, 4, Color("#8a6a3c"))
	m.no(_casca)
	var inter := Interagivel.criar(_casca, Vector3(1.6, 1.0, 0.9), "Subir pela corda", sair, 1.9); inter.prioridade = 1.0

# ---------------------------------------------------------------- moradores
func _dia() -> Dictionary:
	if not Jogo.d.has("toca") or int(Jogo.d.toca.get("dia", -1)) != int(Jogo.d.dia): Jogo.d.toca = {"dia": int(Jogo.d.dia), "veios": [], "bichos": []}
	return Jogo.d.toca

func _tem(l: Array, i: int) -> bool: return l.any(func(x: Variant) -> bool: return int(x) == i)

func _veio(i: int) -> void:
	var v: Array = VEIOS[i]; var n := NoColeta.new(); _casca.add_child(n)
	var p := Vector2(v[1], v[2]); n.position = Vector3(p.x, _piso_em(p, medir(p)) - 0.05, p.y); n.montar(v[0], 11 + i * 7, "mercurio")
	n.set_meta("i", i); _coletas.append(n)
	if _tem(_dia().veios, i): n.ja_colhido(300.0)

func _bicho(i: int) -> void:
	if _tem(_dia().bichos, i): return
	var b: Array = BICHOS[i]; var m: Mob = Goblin.new() if b[0] == "goblin" else Aranha.new()
	m.nivel = int(Nivel.PISO.mercurio) + 1; add_child(m); m.montar(b[0], aqui(b[1], b[2])); m.set_meta("i", i)
	if float(b[3]) > 0.0: (m as Aranha).pendurar(b[3])
	m.remove_from_group("alvo"); _bichos.append(m)

func _coroar() -> void:
	rainha = AranhaRainha.new(); rainha.nivel = int(Nivel.PISO.mercurio) + 4; add_child(rainha); rainha.reinar(self, aqui(SALOES[3][0], SALOES[3][1]))
	rainha.remove_from_group("alvo"); rainha.remove_from_group("chefe"); _bichos.append(rainha)

func _ovos_e_teias() -> void:
	for i in 4:
		var f := Filhote.new(); f.nivel = int(Nivel.PISO.mercurio); add_child(f); f.montar("filhote", aqui(0, 0)); f.guardar(); _ninho.append(f)
	for o: Array in OVOS: var n := Ovo.criar(self, aqui(o[0], o[1])); n.remove_from_group("alvo"); _bichos.append(n)
	for t: Array in TEIAS: Teia.estender(aqui(t[0], t[1]), t[2], 9999.0, null, self)
	for q: Array in [[-42.0, -11.8, 0.0], [-49.5, -4.5, 1.4], [-54.0, -51.0, 0.0], [-69.0, -36.0, 1.5], [-41.0, -33.0, 1.7]]:
		var p := aqui(q[0], q[1]); Teia.no(self, p + Vector3.UP * 2.6, 2.3, Vector3(PI / 2 - 0.2, q[2], 0), Color("#6c6684"))

## Ninhada reaproveitada: nunca mais de oito filhotes ao mesmo tempo.
func nascer_filhote(p: Vector3) -> void:
	for f in _ninho: if f.livre(): f.renascer(p); return
	if _ninho.size() >= Filhote.MAX: return
	var f := Filhote.new(); f.nivel = int(Nivel.PISO.mercurio); add_child(f); f.montar("filhote", p); _ninho.append(f); f.renascer(p)

func ovos_dela() -> int: return get_children().filter(func(n: Node) -> bool: return n is Ovo and n.cura != null and n.vivo()).size()

# ---------------------------------------------------------------- tesouro
func _tesouro() -> void:
	if not Jogo.d.bosses.has("aranha_rainha"):
		_cortina = Node3D.new(); _casca.add_child(_cortina)
		var p := Vector2(-62.5, -45.9); _cortina.position = Vector3(p.x, _piso_em(p, medir(p)), p.y); _cortina.rotation.y = atan2(-12.0, -14.0)
		for i in 3: Teia.no(_cortina, Vector3(0, 1.6, 0.12 * i), 3.1, Vector3(PI / 2, 0, i * 0.5), Color("#a79fc4"))
		Estruturas.parede(_cortina, Vector3(0, 2.0, 0), Vector3(7.0, 5.0, 0.6))
		Interagivel.criar(_cortina, Vector3(0, 1.2, 0.8), "Teia grossa demais enquanto a Rainha viver", func() -> void: Som.tocar("nao"), 2.4)
	var m := Malha.new()
	for q: Array in [[-73.6, -61.6, 0.0], [-70.6, -57.4, -60.0]]:
		var p := Vector2(q[0], q[1]); Moveis.por(m, "bau", Vector3(p.x, _piso_em(p, medir(p)), p.y), q[2], Vector3.ONE * 1.25, Color("#6a4030")); Moveis.por(m, "bau_tampa", Vector3(p.x, _piso_em(p, medir(p)) + 0.42, p.y), q[2], Vector3.ONE * 1.25, Color("#6a4030"))
	m.no(_casca)
	_bau(-73.6, -61.6, "bau_aranha", func() -> void:
		Jogo.d.itens.append(Lendas.criar("aranha")); Jogo.avisar("Você pegou: Espada Senhor das Aranhas", Color("#c8ff6a")))
	_bau(-70.6, -57.4, "couro_cifrado", func() -> void:
		Jogo.dar("seda_aranha", 3); Jogo.dar("chipre", 4)
		Jogo.avisar("Um couro escrito em cifra. Na bancada de ferro dá para decifrar.", Color("#ffe27a"))
		Caderno.anotar("projeto", "couro_cifrado", "Couro cifrado da toca: \"grandes poderes pedem grandes responsabilidades\". O resto só na bancada, com calma e três sedas."))

func _bau(x: float, z: float, marca: String, da: Callable) -> void:
	Interagivel.criar(_casca, aqui(x, z) - _casca.position + Vector3.UP * 0.7, func() -> String: return "" if Jogo.d.marcas.has(marca) else "Abrir o baú", func() -> void:
		if Jogo.d.marcas.has(marca): return
		Jogo.d.marcas[marca] = true; Som.tocar("conquista"); da.call(); Jogo.salvar(), 1.9)

func rainha_caiu() -> void:
	Jogo.d.bosses.append("aranha_rainha"); Jogo.ganhar_ouro(250)
	Som.tocar("conquista", 0.7); Jogo.principal.tremer(0.7); Jogo.avisar("A teia da passagem apodrece e cai.", Color("#ffd98a"))
	for f in _ninho: if f.vivo(): f._ferir(999.0)
	for o in get_children(): if o is Ovo and o.vivo(): o.cura = null; o.vida = 0.0; o._estourar()
	if is_instance_valid(_cortina): _cortina.queue_free()
	Caderno.anotar("bicho", "aranha_rainha", "A Aranha Rainha caiu. Atrás da teia dela tem Chipre que não acaba mais e dois baús.")
	Jogo.salvar()

# ---------------------------------------------------------------- entrar e sair
func abrir() -> void:
	process_mode = Node.PROCESS_MODE_INHERIT
	_entrada = Vector3(0.4, _piso_em(Vector2(0.4, 0.3), medir(Vector2(0.4, 0.3))), 0.3 + 1.7)
	Ambiente.na_caverna = 2.0 if LuzDeMao.tem() else 1.0
	for b: Variant in _bichos: if is_instance_valid(b) and b.vivo(): b.add_to_group("alvo"); if b is AranhaRainha: b.add_to_group("chefe")
	super()
	Ambiente.na_sala = false; Jogo.mundo.ambiente.pintar()
	Som.laco("fogo", 0.0)
	_por_jogador(ponto(_entrada + Vector3(0, 0.05, -1.7)), PI * 0.5)
	if not LuzDeMao.tem(): Jogo.avisar("Está um breu. Dolon vende lanterna na vila de Mercúrio.", Color("#c8b8ff"))

func fechar() -> void:
	if not aberta: return
	var d := _dia()
	d.veios = _coletas.filter(func(n: NoColeta) -> bool: return not n.vivo()).map(func(n: NoColeta) -> int: return int(n.get_meta("i")))
	var vivos := _bichos.filter(func(b: Variant) -> bool: return is_instance_valid(b) and b is Mob and b.has_meta("i") and b.vivo()).map(func(b: Variant) -> int: return int(b.get_meta("i")))
	d.bichos = range(BICHOS.size()).filter(func(i: int) -> bool: return not i in vivos)
	Ambiente.na_caverna = 0.0
	super()
	for f in _ninho: f.guardar()
	for o in get_children(): if o is Ovo and o.cura: o.queue_free()
	if is_instance_valid(rainha): rainha.deitar()
	for b: Variant in _bichos.duplicate():
		if not is_instance_valid(b): _bichos.erase(b); continue
		b.remove_from_group("alvo"); b.remove_from_group("chefe")
		if b is Goblin and not b.furto.is_empty():      # levou o saque: agora mora lá fora
			_bichos.erase(b); remove_child(b); Jogo.mundo.add_child(b); b.casa = Jogo.mundo.no_chao(Dados.v2(b.furto.pos)); b.position = b.casa; b.add_to_group("alvo")
	process_mode = Node.PROCESS_MODE_DISABLED

func posto(_nid: String) -> Dictionary: return {"p": _entrada, "olha": Vector3.ZERO, "gesto": "cruzados", "y": 0.0}

func _process(delta: float) -> void:
	if not aberta: return
	_t += delta
	var j: Jogador = Jogo.jogador
	for i in _luzes.size():
		var l: Array = _luzes[i]
		l[0].visible = l[0].global_position.distance_to(j.global_position) < 34.0
		l[0].light_energy = l[1] * (0.85 + 0.15 * sin(_t * 0.9 + i * 2.0))
	if j.global_position.y < FUNDO - 14.0: _por_jogador(ponto(_entrada + Vector3(0, 0.05, -1.7)), PI * 0.5)
