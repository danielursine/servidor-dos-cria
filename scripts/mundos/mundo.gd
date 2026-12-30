class_name Mundo
extends Node3D
## Constrói um bioma inteiro a partir de dados/mundos.json: relevo, estradas, líquidos,
## construções, coleta, bichos, runas, passagens e o céu (Sol e Lua).

const CEL := 72

var id := ""
var def := {}
var tam := 160.0
var _alt := PackedFloat32Array()
var _passo := 1.0
var _ruido := FastNoiseLite.new()
var perigos: Array = []         ## [a:Vector2, b:Vector2, raio] líquido que machuca
var grutas: Array[Node3D] = []
var solidos: Array = []         ## [Vector2, raio] para bichos trombarem
var ambiente: Ambiente
var canteiros: Malha            ## jardineiras da vila inteira numa malha só
var _ocupado: Array = []        ## [Vector2, raio]
var _mobs: Array = []           ## grupos: {id, centro, raio, falta:[tempos]}
var _t := 0.0
var chao: Chao
var bosque: Bosque
var canteiro: Canteiro
var enfeites := Enfeites.new()

func montar(mid: String) -> void:
	id = mid
	def = Dados.mundos[mid]
	tam = def.tamanho
	Jogo.mundo = self
	_ruido.seed = int(def.relevo.semente)
	_ruido.frequency = def.relevo.freq
	_ruido.fractal_octaves = 2
	_relevo()
	_estradas_e_liquidos()
	ambiente = Ambiente.new()
	add_child(ambiente)
	ambiente.montar(def)
	for e: Dictionary in def.estruturas:
		Estruturas.erguer(self, e)
		_ocupado.append([Dados.v2(e.pos), {"forja": 13.0, "toca_serpente": 22.0, "torre_prata": 6.0, "ruina": 7.0, "gruta": 10.0, "templo": 16.5, "stoa": 9.0, "terraco": 9.5, "fonte_afrodite": 6.0, "arvore_gigante": 17.0, "coluna": 1.6, "vaso": 1.2}.get(e.tipo, 4.5)])
	for p: Dictionary in def.passagens: _passagem(p)
	for i in def.runas.size(): _runa(def.runas[i], i)
	if canteiros:
		canteiros.no(self).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		canteiros = null
	_margens()
	_espalhar()
	enfeites.semear(self)
	chao.pronto()
	chao.detalhe(int(Jogo.grafico.grama))
	enfeites.detalhe(int(Jogo.grafico.grama))
	bosque = Bosque.new()
	add_child(bosque)
	bosque.juntar(self)
	canteiro = Canteiro.new()
	add_child(canteiro)
	canteiro.juntar(self)
	for g: Dictionary in def.mobs:
		var grupo := {"id": g.id, "centro": Dados.v2(g.centro), "raio": float(g.raio), "falta": [], "gruta": int(g.get("gruta", -1)), "n": 0}
		_mobs.append(grupo)
		for i in int(g.qtd): _nascer_mob(grupo)
	_ladroes()
	if def.has("boss") and not Jogo.d.bosses.has(def.boss.id):
		var b: Serpente = load("res://cenas/serpente.tscn").instantiate()
		add_child(b)
		var p := Dados.v2(def.boss.pos)
		b.montar(def.boss.id, Vector3(p.x, altura(p.x, p.y), p.y))
	if def.has("miniboss") and Bananarangue.de_volta():
		var mb := Bananarangue.new()
		add_child(mb)
		var pb := Dados.v2(def.miniboss.pos)
		mb.empoleirar(Vector3(pb.x, altura(pb.x, pb.y), pb.y), 0.0)
	for nid: String in Dados.npcs.moradores:
		if Contratos.onde(nid) == mid:
			var n: Npc = load("res://cenas/npc.tscn").instantiate()
			add_child(n)
			n.montar(nid)
	var bs := Bichinhos.new()
	add_child(bs)
	bs.montar(mid)
	Caderno.anotar("lugar", mid, "%s. %s" % [def.nome, def.tema], false)

# ---------------------------------------------------------------- relevo
func _altura_bruta(x: float, z: float) -> float:
	var h := _ruido.get_noise_2d(x, z) * float(def.relevo.amp) * 1.6
	var p := Vector2(x, z)
	for pl: Array in def.planos:
		h *= smoothstep(float(pl[2]) * 0.75, float(pl[2]) * 1.35, p.distance_to(Vector2(pl[0], pl[1])))
	for pc: Array in def.pocas:
		h *= smoothstep(float(pc[2]), float(pc[2]) + 6.0, p.distance_to(Vector2(pc[0], pc[1])))
	for m: Array in def.montes:
		var k := 1.0 - smoothstep(float(m[2]) * 0.58, float(m[2]), p.distance_to(Vector2(m[0], m[1])))
		h = lerpf(h, float(m[3]), k)
	return h

func _relevo() -> void:
	_passo = tam / CEL
	_alt.resize((CEL + 1) * (CEL + 1))
	for j in CEL + 1:
		for i in CEL + 1:
			_alt[j * (CEL + 1) + i] = _altura_bruta(i * _passo - tam * 0.5, j * _passo - tam * 0.5)
	chao = Chao.new(self)
	chao.malhar(_alt, CEL)

## Altura do chão, na mesma triangulação da malha.
func altura(x: float, z: float) -> float:
	var u := clampf((x + tam * 0.5) / _passo, 0.0, CEL - 0.001)
	var v := clampf((z + tam * 0.5) / _passo, 0.0, CEL - 0.001)
	var i := int(u); var j := int(v)
	var fu := u - i; var fv := v - j
	var w := CEL + 1
	var a := _alt[j * w + i]; var c := _alt[(j + 1) * w + i + 1]
	if fu >= fv:
		var b := _alt[j * w + i + 1]
		return a + (b - a) * fu + (c - b) * fv
	var d := _alt[(j + 1) * w + i]
	return a + (d - a) * fv + (c - d) * fu

func no_chao(p: Vector2, sobe := 0.0) -> Vector3:
	return Vector3(p.x, altura(p.x, p.y) + sobe, p.y)

# ---------------------------------------------------------------- estradas e mercúrio
func _estradas_e_liquidos() -> void:
	for e: Array in def.estradas: chao.faixa(Chao.ESTRADA, Vector2(e[0], e[1]), Vector2(e[2], e[3]), float(e[4]) * 0.5)
	for t: Array in def.get("trilhas", []): chao.gasta(Vector2(t[0], t[1]), Vector2(t[2], t[3]), float(t[4]), float(t[5]))
	for r: Array in def.riachos:
		for i in r.size() - 1:
			var a := Dados.v2(r[i]); var b := Dados.v2(r[i + 1])
			chao.faixa(Chao.LIQUIDO, a, b, 1.4, 1.2)
			perigos.append([a, b, 1.35])
	for pc: Array in def.pocas:
		var c := Vector2(pc[0], pc[1])
		perigos.append([c, c, float(pc[2]) * 0.93])
		# Três lóbulos: poça de contorno solto, sempre dentro do raio que machuca.
		for i in 3: chao.faixa(Chao.LIQUIDO, c, c + Vector2.from_angle(i * 2.1 + c.x) * float(pc[2]) * 0.16, float(pc[2]) * 0.86, 1.2)

## Beira de pedra, estaca com pano laranja e vapor: o perigo se lê de longe, antes de pisar.
func _margens() -> void:
	(func() -> void: for e in _estacas: Estruturas.parede(self, e + Vector3(0, 0.8, 0), Vector3(0.3, 1.8, 0.3))).call_deferred()
	for pc: Array in def.pocas:
		var c := Vector2(pc[0], pc[1]); var raio := float(pc[2])
		var fora := func(ang: float) -> float:
			var r := raio * 1.05
			while r > 0.5:
				for i in 3:
					if (Vector2.from_angle(ang) * r).distance_to(Vector2.from_angle(i * 2.1 + c.x) * raio * 0.16) < raio * 0.86: return r
				r -= 0.08
			return r
		var pts: Array[Vector2] = []
		var n := int(raio * 6.2)
		for i in n:
			var a := TAU * (i + 0.3 * sin(i * 7.3)) / n
			pts.append(c + Vector2.from_angle(a) * (float(fora.call(a)) + 0.22 + 0.16 * sin(i * 3.7)))
		var avisos: Array[Vector2] = []
		for i in 0 if def.get("agua_rasa", false) else 3:
			var a := c.y + i * TAU / 3.0
			avisos.append(c + Vector2.from_angle(a) * (float(fora.call(a)) + 1.0))
		_margem(no_chao(c), pts, avisos, int(c.x * 3.0))
		if not def.get("agua_rasa", false):
			for i in 2: ambiente.fumegar(self, no_chao(c + Vector2.from_angle(i * 3.0) * raio * 0.4), Color("#cfd4de"))
	for r: Array in def.riachos:
		for i in r.size() - 1:
			var a := Dados.v2(r[i]); var b := Dados.v2(r[i + 1])
			var u := (b - a).normalized(); var s := Vector2(-u.y, u.x)
			var pts: Array[Vector2] = []
			var q := 0.8
			while q < a.distance_to(b):
				for lado: float in [-1.0, 1.0]:
					if sin(q * 5.1 + lado) > -0.45: pts.append(a + u * (q + lado * 0.3) + s * lado * (1.62 + 0.2 * sin(q * 2.3)))
				q += 1.15
			_margem(no_chao((a + b) * 0.5), pts, [], int(a.x + b.y))

var _estacas: Array[Vector3] = []
func _margem(centro: Vector3, pedras: Array[Vector2], avisos: Array[Vector2], semente: int) -> void:
	var limpo := func(p: Vector2) -> bool:
		if _na_estrada(p): return false
		for d: Array in perigos:
			if _dist_seg(p, d[0], d[1]) < float(d[2]) * 0.93: return false
		return true
	var m := Malha.new()
	for i in pedras.size():
		var p := pedras[i]
		if not limpo.call(p): continue
		var t := 0.21 + 0.15 * absf(sin(i * 5.7 + semente))
		var cor := Color("#b9b4ae") if i % 3 else Color("#8d6a5c")
		Natureza.pedra(m, no_chao(p, t * 0.12) - centro, Vector3(t * 1.2, t * 0.95, t), cor, semente + i % 7, 10, Color(0, 0, 0, 0), 0.0)
	for i in avisos.size():
		var p := avisos[i]
		if not limpo.call(p): continue
		chao.sombra(p, 0.5, 0.8)
		var o := no_chao(p) - centro
		m.tex("mercurio_madeira_meio-prateada", 0.6)
		m.em(o + Vector3(0, -0.2, 0), Vector3(4, i * 70, -5)).cilindro(0.07, 0.05, 1.9, 6, Color("#7a5a44"))
		m.tex().em(o + Vector3(0, 1.32, 0), Vector3(0, i * 70, 0))
		for f: float in [-1.0, 1.0]:      # losango laranja com gota escura
			if f < 0.0: _estacas.append(no_chao(p))
			m.quad(Vector3(0, 0.34, 0.08 * f), Vector3(0.34, 0, 0.08 * f), Vector3(0, -0.34, 0.08 * f), Vector3(-0.34, 0, 0.08 * f), Color("#ff7a1c"), Vector3(0, 0, -9 * f))
			m.quad(Vector3(0, 0.19, 0.095 * f), Vector3(0.10, -0.06, 0.095 * f), Vector3(0, -0.17, 0.095 * f), Vector3(-0.10, -0.06, 0.095 * f), Color("#2a1c24"), Vector3(0, 0, -9 * f))
	var mi := m.no(self)
	mi.position = centro
	mi.visibility_range_end = 60.0
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func em_perigo(p: Vector3) -> bool:
	var q := Vector2(p.x, p.z)
	if def.get("agua_rasa", false) or p.y > altura(p.x, p.z) + 0.35: return false
	# Na estrada há ponte: a pedra clara cobre o riacho.
	if _na_estrada(q): return false
	for d: Array in perigos:
		if _dist_seg(q, d[0], d[1]) < float(d[2]): return true
	return false

func _na_estrada(p: Vector2) -> bool:
	for e: Array in def.estradas:
		if _dist_seg(p, Vector2(e[0], e[1]), Vector2(e[2], e[3])) < float(e[4]) * 0.5: return true
	return false

static func _dist_seg(p: Vector2, a: Vector2, b: Vector2) -> float:
	return p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b))

func livre(p: Vector2, folga: float) -> bool:
	if p.length() > tam * 0.46: return false
	for o: Array in _ocupado:
		if p.distance_to(o[0]) < float(o[1]) + folga: return false
	for e: Array in def.estradas:
		if _dist_seg(p, Vector2(e[0], e[1]), Vector2(e[2], e[3])) < float(e[4]) * 0.5 + folga: return false
	for d: Array in perigos:
		if _dist_seg(p, d[0], d[1]) < float(d[2]) + folga: return false
	return true

# ---------------------------------------------------------------- povoar
func _espalhar() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = hash(id)
	for g in grutas:        # canteiro fixo de cogumelo dentro da gruta
		for i in 6:
			var q := g.to_global(Vector3([-3.2, 3.3, -1.6, 1.9, 0.2, -3.6][i], 0, [-1.2, -0.6, -3.6, -3.4, -4.2, 1.6][i]))
			var n := NoColeta.new()
			add_child(n)
			n.position = no_chao(Vector2(q.x, q.z))
			n.montar("cogumelo_sonho", 100 + i * 7)
	for c: Dictionary in def.coleta:
		for i in int(c.qtd):
			for tenta in 14:
				var p := Vector2.from_angle(r.randf() * TAU) * r.randf_range(float(c.rmin), float(c.rmax))
				if not livre(p, 1.6): continue
				var n := NoColeta.new()
				add_child(n)
				n.position = no_chao(p)
				n.montar(c.id, r.randi() % 1000)
				_ocupado.append([p, n.raio + 0.6])
				if n.def.ferramenta != "": chao.sombra(p, n.raio * 1.5 + 0.9, 0.85)
				if n.def.ferramenta != "": solidos.append([p, n.raio, n])
				break

## Morcego da gruta dorme no teto, sempre nos mesmos dois ganchos.
func _nascer_morcego(g: Dictionary) -> void:
	var casa: Node3D = grutas[g.gruta]
	var i: int = g.n
	g.n = i + 1
	var m := Morcego.new()
	add_child(m)
	m.empoleirar(casa.to_global([Vector3(-1.9, 3.62, -1.5), Vector3(2.0, 3.62, -0.6)][i % 2]), casa.global_rotation.y, casa)
	m.morreu.connect(func() -> void: g.falta.append(randf_range(150, 240)))

## De noite, até dois morcegos pendurados em árvore, longe da vila. Com o Sol, vão embora.
const SOLTOS := 2
var _soltos: Array[Morcego] = []
func _noite_dos_morcegos() -> void:
	_soltos.assign(_soltos.filter(func(m: Variant) -> bool: return is_instance_valid(m) and m.vivo()))
	if not Morcego.noite():
		for m in _soltos: m.ir_embora()
		return
	if _soltos.size() >= SOLTOS or not is_instance_valid(Jogo.jogador) or randf() > 0.12: return
	var p: Vector3 = Jogo.jogador.global_position
	var arv := find_children("*", "NoColeta", false, false).filter(func(n: NoColeta) -> bool:
		var d := n.global_position.distance_to(p)
		return n.def.forma == "arvore" and n.vivo() and d > 20.0 and d < 52.0 and ambiente.claridade(n.global_position) < 0.05 and not _soltos.any(func(m: Morcego) -> bool: return m.global_position.distance_to(n.global_position) < 14.0))
	if arv.is_empty(): return
	var n: NoColeta = arv.pick_random()
	var ang := randf() * TAU
	var m := Morcego.new()
	add_child(m)
	m.empoleirar(n.global_position + Vector3(sin(ang) * 1.15, 1.93, cos(ang) * 1.15) * n.tamanho, ang)
	_soltos.append(m)

## Goblin não tem canto: de noite, um ou dois saem do escuro perto de quem anda fora da luz.
const GOBLINS := 2
var _goblins: Array[Goblin] = []
func _noite_dos_goblins() -> void:
	_goblins.assign(_goblins.filter(func(m: Variant) -> bool: return is_instance_valid(m) and m.vivo() and m.furto.is_empty()))
	if not Morcego.noite():
		for m in _goblins: m.ir_embora()
		return
	if _goblins.size() >= GOBLINS or not is_instance_valid(Jogo.jogador) or Jogo.jogador.morto or randf() > (0.02 if _goblins.is_empty() else 0.006): return
	surgir_goblin()

func surgir_goblin(perto := 24.0, longe := 40.0) -> Goblin:
	for i in 12:
		var p := Vector2(Jogo.jogador.global_position.x, Jogo.jogador.global_position.z) + Vector2.from_angle(randf() * TAU) * randf_range(perto, longe)
		if not livre(p, 0.8) or ambiente.claridade(no_chao(p)) > 0.05: continue
		var g: Goblin = nascer("goblin", no_chao(p))
		g._acordar_bravo(7.0)
		_goblins.append(g)
		Som.em("rugido", g.global_position, 2.1)
		return g
	return null

## Quem roubou neste mundo continua aqui, no esconderijo, de dia ou de noite.
func _ladroes() -> void:
	for f: Dictionary in Jogo.d.furtos:
		if f.mundo != id: continue
		var g: Goblin = nascer("goblin", no_chao(Dados.v2(f.pos)))
		g.carregar(f)

func _nascer_mob(g: Dictionary) -> void:
	if g.gruta >= 0: _nascer_morcego(g); return
	for tenta in 20:
		var p: Vector2 = g.centro + Vector2.from_angle(randf() * TAU) * sqrt(randf()) * g.raio
		if not livre(p, 0.8): continue
		if is_instance_valid(Jogo.jogador) and no_chao(p).distance_to(Jogo.jogador.global_position) < 22.0: continue
		var m: Mob = load("res://cenas/mob.tscn").instantiate()
		add_child(m)
		m.montar(g.id, no_chao(p))
		m.morreu.connect(func() -> void: g.falta.append(randf_range(60, 110)))
		return
	g.falta.append(10.0)

## Faz nascer qualquer bicho do jogo num ponto, chefe inclusive.
func nascer(mid: String, p: Vector3) -> Node3D:
	var chao_p := no_chao(Vector2(p.x, p.z))
	var b: Node3D
	match mid:
		"goblin": b = Goblin.new(); add_child(b); b.montar(mid, chao_p)
		"morcego": b = Morcego.new(); add_child(b); b.soltar(chao_p)
		"bananarangue":
			b = Bananarangue.new(); add_child(b)
			var arv := chao_p
			for e: Dictionary in def.estruturas: if e.tipo == "arvore_gigante": arv = no_chao(Dados.v2(e.pos))
			b.empoleirar(arv, 0.0)
		"serpente_dupla": b = load("res://cenas/serpente.tscn").instantiate(); add_child(b); b.montar(mid, chao_p)
		_: b = load("res://cenas/mob.tscn").instantiate(); add_child(b); b.montar(mid, chao_p)
	return b

func _runa(r: Dictionary, i: int) -> void:
	var p := Dados.v2(r.pos)
	var n := Node3D.new()
	add_child(n)
	n.position = no_chao(p)
	n.rotation.y = i * 1.3
	var m := Malha.new()
	m.tex("mercurio_pedra_marco-gravado", 0.5)
	m.em(Vector3(0, 0.7, 0), Vector3(-6, 0, 4)).caixa(Vector3(1.0, 1.7, 0.35), Color("#b8ae9c"), 0.8)
	m.no(n)
	Estruturas.parede(n, Vector3(0, 0.7, 0), Vector3(1.05, 1.7, 0.45))
	# Meia runa: glifo cortado ao meio, gerado do próprio nome da palavra.
	var g := Malha.new()
	var h := absi(hash(r.runa))
	var lado := 1.0 if i % 2 == 0 else -1.0
	for k in 4:
		var bit := (h >> (k * 3)) % 8
		g.em(Vector3((0.05 + (bit % 3) * 0.09) * lado, 0.5 + k * 0.17, 0.2 - k * 0.018), Vector3(0, 0, bit * 25)).caixa(Vector3(0.05, 0.24, 0.05), Color.WHITE)
	var gm := g.no(n)
	gm.material_override = Malha.brilhante(Color("#ffd98a"))
	var marca := "%s_runa_%d" % [id, i]
	Interagivel.criar(n, Vector3(0, 0, 0.5), "Passar a mão na inscrição", func() -> void:
		Jogo.avisar(Magia.achar_metade(r.runa, marca), Color("#ffe9a8"))
		gm.material_override = Malha.brilhante(Color("#8a8070")), 2.0)
	_ocupado.append([p, 2.0])

func _passagem(p: Dictionary) -> void:
	var dest: Dictionary = Dados.mundos[p.destino]
	var pos := Dados.v2(p.pos)
	var n := Node3D.new()
	add_child(n)
	n.position = no_chao(pos)
	n.rotation.y = atan2(-pos.x, -pos.y)
	var m := Malha.new()
	var pedra := Color("#cfc4ae")
	m.tex("gaia_pedra_cinza-quente", 0.8)
	for s: float in [-1, 1]:
		m.em(Vector3(1.7 * s, 0, 0)).caixa(Vector3(1.1, 0.6, 1.1), pedra.darkened(0.1))
		m.em(Vector3(1.7 * s, 1.9, 0), Vector3(0, 0, -s * 3)).caixa(Vector3(0.75, 3.6, 0.7), pedra, 0.8)
		m.em(Vector3(1.7 * s, 2.6, 0.36)).caixa(Vector3(0.3, 0.3, 0.1), Color(dest.paleta[0]))
	m.em(Vector3(0, 3.8, 0)).caixa(Vector3(4.6, 0.6, 0.9), pedra, 0.94)
	m.em(Vector3(0, 4.3, 0)).bola(0.45, 7, 5, Color(dest.paleta[1]))
	# Gravura no arco: martelo sobre sandália alada (Gaia) — a pista está na pedra.
	m.em(Vector3(-0.2, 3.8, 0.47)).caixa(Vector3(0.5, 0.16, 0.06), Color(dest.paleta[0]))
	m.em(Vector3(-0.2, 3.68, 0.47)).caixa(Vector3(0.1, 0.36, 0.06), Color(dest.paleta[0]))
	m.no(n)
	Estruturas.parede(n, Vector3(1.7, 1.5, 0), Vector3(0.8, 3, 0.8))
	Estruturas.parede(n, Vector3(-1.7, 1.5, 0), Vector3(0.8, 3, 0.8))
	var veu := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(2.7, 3.4)
	veu.mesh = q
	veu.position = Vector3(0, 1.8, 0)
	veu.material_override = Malha.brilhante(Color(dest.paleta[0]), 0.45)
	veu.set_script(null)
	n.add_child(veu)
	veu.name = "Veu"
	veu.visible = _aberta(p)
	n.set_meta("passagem", p)
	n.add_to_group("passagem")
	Interagivel.criar(n, Vector3(0, 0, 0.4), func() -> String: return "Atravessar" if _aberta(p) else "Tocar o arco de pedra", func() -> void: _atravessar(p), 2.3)
	_ocupado.append([pos, 5.0])

func _aberta(p: Dictionary) -> bool:
	var r: String = p.requisito
	if r == "": return true
	if r == "primeira_forja": return float(Jogo.d.contadores.get("pecas_forjadas", 0)) >= 1
	if r.begins_with("boss:"): return Jogo.d.bosses.has(r.substr(5))
	return false

func _atravessar(p: Dictionary) -> void:
	if not _aberta(p):
		Som.tocar("nao")
		Jogo.avisar("A pedra está fria. Há um martelo gravado no alto, ainda sem brilho." if p.requisito == "primeira_forja" else "A pedra vibra, mas não cede. Algo no monte ainda respira.")
		return
	if not Dados.mundos[p.destino].implementado:
		Som.tocar("magia", 0.6)
		Jogo.avisar("Do outro lado há cheiro de rosas e brilho de cobre. O chão de lá ainda não existe.", Color(Dados.mundos[p.destino].paleta[0]).lightened(0.3))
		return
	Jogo.principal.trocar_mundo(p.destino)

func aplicar_opcoes() -> void:
	ambiente.qualidade()
	if chao: chao.detalhe(int(Jogo.grafico.grama)); enfeites.detalhe(int(Jogo.grafico.grama))
	get_tree().call_group("coleta", "alcance", int(Jogo.grafico.visao))

## Durante a forja ninguém vê o mundo: gente, bicho e física param; só o ambiente segue, que é ele quem
## escurece a oficina. O relógio continua em Principal.
func dormir(sim: bool) -> void:
	process_mode = PROCESS_MODE_DISABLED if sim else PROCESS_MODE_PAUSABLE
	ambiente.process_mode = PROCESS_MODE_PAUSABLE if sim else PROCESS_MODE_INHERIT

func _process(delta: float) -> void:
	Jogo.avancar_tempo(delta)
	_t -= delta
	if _t <= 0.0:
		_t = 0.5
		Encomendas.andar()
		for n in get_tree().get_nodes_in_group("passagem"):
			n.get_node("Veu").visible = _aberta(n.get_meta("passagem"))
		_noite_dos_morcegos()
		_noite_dos_goblins()
		for g: Dictionary in _mobs:
			for i in range(g.falta.size() - 1, -1, -1):
				g.falta[i] -= 0.5
				if g.falta[i] <= 0.0:
					g.falta.remove_at(i)
					_nascer_mob(g)
	var cam := get_viewport().get_camera_3d()
	if cam: chao.seguir(cam)
