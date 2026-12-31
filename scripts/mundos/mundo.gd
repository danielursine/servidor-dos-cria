class_name Mundo
extends Node3D
## Constrói um bioma inteiro a partir de dados/mundos.json: relevo, estradas, líquidos,
## construções, coleta, bichos, runas, passagens e o céu (Sol e Lua).

const CEL := 100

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
var sala: Sala                  ## a casa em que o jogador está agora, ou nada
var canteiros: Malha            ## jardineiras da vila inteira numa malha só
var _ocupado: Array = []        ## [Vector2, raio]
var _mobs: Array = []           ## grupos: {id, centro, raio, falta:[tempos]}
var _t := 0.0
var chao: Chao
var bosque: Bosque
var canteiro: Canteiro
var enfeites := Enfeites.new()

var pronto_chao := false       ## já dá para perguntar a altura
var _fila: Array[Callable] = []  ## o que ainda falta levantar, em ordem
var _gente := false            ## bicho e morador já nasceram
var _fixos := {}               ## filhos que são do lugar; o resto pode seguir com o jogador
var _marcos := {}              ## etapa -> ms, para medir

## De uma vez, com a tela coberta.
func montar(mid: String) -> void:
	preparar(mid)
	_fila.append_array(_povoar())
	while falta(): adiantar()

func falta() -> bool: return not _fila.is_empty()

## Uma etapa por vez. Quem monta pergunta por Jogo.mundo: durante a etapa, é este.
func adiantar() -> void:
	if _fila.is_empty(): return
	var antes := Jogo.mundo; var t := Time.get_ticks_usec()
	Jogo.mundo = self
	var f: Callable = _fila.pop_front()
	f.call()
	if is_instance_valid(antes) and antes.id != "": Jogo.mundo = antes
	var ms := (Time.get_ticks_usec() - t) / 1000.0; var nome := str(f.get_method())
	if nome == "_erguer_uma": nome = str(f.get_bound_arguments()[0].tipo)
	if ms > float(_marcos.get(nome, 0.0)): _marcos[nome] = ms

func _ja(etapas: Array[Callable]) -> void:
	etapas.append_array(_fila)
	_fila = etapas

func ativo() -> bool: return Jogo.terra == null or Jogo.terra.ativo == self
## Ponto do mundo na conta deste lugar: o vizinho nasce deslocado.
func daqui(p: Vector3) -> Vector3: return p - position

## O cenário inteiro, sem bicho nem gente.
func preparar(mid: String) -> void:
	id = mid
	def = Regioes.com(mid)
	tam = def.tamanho
	set_process(ativo())
	_ruido.seed = int(def.relevo.semente)
	_ruido.frequency = def.relevo.freq
	_ruido.fractal_octaves = 2
	_fila = [_relevo, _estradas_e_liquidos, _ar]
	for e: Dictionary in def.estruturas: _fila.append(_erguer_uma.bind(e))
	_fila.append_array([_arcos, _margens, func() -> void: _ja(Agua.etapas(self)), _espalhar])
	_fila.append_array([func() -> void: _ja(enfeites.semear(self)), _campo, _acabar_chao, _agrupar])

func _ar() -> void:
	ambiente = Ambiente.new()
	add_child(ambiente)
	ambiente.montar(def)
	ambiente.ligar(ativo())
	for e: Dictionary in def.estruturas:
		_ocupado.append([Dados.v2(e.pos), {"forja": 13.0, "toca_serpente": 22.0, "torre_prata": 6.0, "ruina": 7.0, "gruta": 10.0, "templo": 16.5, "stoa": 9.0, "terraco": 9.5, "fonte_afrodite": 6.0, "arvore_gigante": 17.0, "coluna": 1.6, "vaso": 1.2}.get(e.tipo, 4.5)])
	if Jogo.terra: for b: Vector2 in Jogo.terra.bocas(id): _ocupado.append([b, 17.0])
	if id == "gaia": _ocupado.append([NoiteDaVila.TORRE, 3.6])
	if def.has("campo_cogumelo"): _ocupado.append([CampoCogumelo.centro(self), float(def.campo_cogumelo.raio) + 1.0])

func _erguer_uma(e: Dictionary) -> void: Estruturas.erguer(self, e)

func _arcos() -> void:
	for p: Dictionary in def.passagens: _passagem(p)
	for i in def.runas.size(): _runa(def.runas[i], i)
	if canteiros:
		canteiros.no(self).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		canteiros = null

func _campo() -> void:
	if def.has("campo_cogumelo"): CampoCogumelo.erguer(self)
	if id == "gaia": NoiteDaVila.erguer(self)

func _acabar_chao() -> void:
	chao.pronto()
	chao.detalhe(int(Jogo.grafico.grama))
	enfeites.detalhe(int(Jogo.grafico.grama))

func _agrupar() -> void:
	bosque = Bosque.new()
	add_child(bosque)
	bosque.juntar(self)
	canteiro = Canteiro.new()
	add_child(canteiro)
	canteiro.juntar(self)
	var vulto := Vulto.new(); add_child(vulto)
	_ja(vulto.etapas(self))
	for n in get_children(): _fixos[n.get_instance_id()] = true
	_relva(ativo())

## A relva anda com a câmera pela conta do mundo de agora: só ele a mostra.
func _relva(sim: bool) -> void:
	if chao: for i in chao.relva.size(): chao.relva[i].visible = sim and (i == 0 or int(Jogo.grafico.grama) > 0)

## Bicho e gente, um por etapa.
func _povoar() -> Array[Callable]:
	_gente = true
	var r: Array[Callable] = []
	var lembra: Dictionary = Jogo.terra.lembra.get(id, {}) if Jogo.terra else {}
	for g: Dictionary in def.mobs:
		var grupo := {"id": g.id, "centro": Dados.v2(g.centro), "raio": float(g.raio), "falta": [], "gruta": int(g.get("gruta", -1)), "n": 0}
		var velhos: Variant = lembra.mobs[_mobs.size()] if lembra.has("mobs") else null
		_mobs.append(grupo)
		if velhos == null: for i in int(g.qtd): r.append(_nascer_mob.bind(grupo))
		else:
			grupo.falta = velhos.falta.duplicate()
			for v: Vector3 in velhos.vivos: r.append(_nascer_mob.bind(grupo, v))
	r.append(_ladroes)
	if def.has("campo_cogumelo"):
		for i in Duende.TODOS.size(): r.append(func() -> void: if i != Duende.na_bolsa() and i != Duende.na_forja(): Duende.soltar(i, no_chao(CampoCogumelo.centro(self) + Vector2.from_angle(i * TAU / 4.0 + 1.2) * 6.5)))
		r.append(GarrafaDeDuende.erguer); r.append(Jambo.erguer.bind(self)); r.append(GatoDaForja.erguer.bind(self))
	r.append(_chefes)
	if id == "venus": for i in 5: r.append(func() -> void: if ativo(): Abelha.aquecer(5))
	for nid: String in Dados.npcs.moradores: r.append(_morador.bind(nid))
	r.append(func() -> void:
		var bs := Bichinhos.new()
		add_child(bs)
		bs.montar(id)
		Caderno.anotar("lugar", id, "%s. %s" % [def.nome, def.tema], false))
	return r

func _chefes() -> void:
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
	if def.has("romantico") and Romantico.de_volta():
		var ro := Romantico.new()
		add_child(ro)
		ro.esperar(no_chao(Dados.v2(def.romantico.pos)), Dados.v2(def.romantico.olha))

func _morador(nid: String) -> void:
	if Contratos.onde(nid) != id: return
	for n in get_children(): if n is Npc and n.id == nid and not n.is_queued_for_deletion(): return
	var n: Npc = load("res://cenas/npc.tscn").instantiate()
	add_child(n)
	n.montar(nid)

# ---------------------------------------------------------------- dormir e acordar
static func _vivo(n: Node) -> bool: return n is Mob or n is Npc or n is Cliente or n is Serpente or n is Bichinhos or n is Colmeia or n is Ilusao or n is CoracaoRaiz or n is Nuvem or n is Duende
## O que voa, cai ou some sozinho segue com o jogador na fronteira; construção, planta e bicho ficam.
func passageiro(n: Node) -> bool: return n is Node3D and not _fixos.has(n.get_instance_id()) and not _vivo(n) and not n is NoColeta

func adormecer() -> void:
	set_process(false)
	ambiente.ligar(false)
	_relva(false)
	for n in get_children():
		if n is Npc and Par.segue(n.id): n.queue_free()      # quem acompanha atravessa junto
		elif _vivo(n): n.process_mode = PROCESS_MODE_DISABLED; n.visible = false

func acordar(de: Mundo) -> void:
	set_process(true)
	ambiente.ligar(true, de.ambiente if de else null)
	_relva(true)
	for n in get_children(): if _vivo(n): n.process_mode = PROCESS_MODE_INHERIT; n.visible = true
	if not _gente: _fila.append_array(_povoar())
	elif Par.companhia() != "": _fila.append(_morador.bind(Par.companhia()))

## Vai sair da memória: guarda o estado simples de cada bicho e do que foi colhido.
func largar() -> void:
	set_process(false)
	_fila.clear()
	var mobs: Array = []
	for g: Dictionary in _mobs: mobs.append({"falta": g.falta.duplicate(), "vivos": []})
	var colhidos := {}; var i := 0
	for n in get_children():
		if n is Mob and n.has_meta("grupo") and n.vivo(): mobs[int(n.get_meta("grupo"))].vivos.append(Vector3(n.position.x, n.vida, n.position.z))
		elif n is NoColeta:
			if n._renasce > 0.0: colhidos[i] = n._renasce
			i += 1
	var l := {"colhidos": colhidos, "quando": Time.get_ticks_msec()}
	if _gente: l["mobs"] = mobs
	elif Jogo.terra.lembra.get(id, {}).has("mobs"): l["mobs"] = Jogo.terra.lembra[id].mobs
	Jogo.terra.lembra[id] = l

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
	return Agua.cavar(def, p, h + _beira(p))

## A terra sobe de leve onde o jogador não passa mais: beira de vale, não parede.
func _beira(p: Vector2) -> float:
	var r := p.length() / tam
	if r < 0.44: return 0.0
	var k := smoothstep(0.44, 0.56, r) * (2.2 + 2.6 * (_ruido.get_noise_2d(p.x * 0.7, p.y * 0.7 + 90.0) * 0.5 + 0.5))
	if Jogo.terra: for b: Vector2 in Jogo.terra.bocas(id): k *= smoothstep(9.0, 34.0, absf(p.x - b.x)) if signf(p.y) == signf(b.y) and absf(p.y) > tam * 0.36 else 1.0
	return k

func _relevo() -> void:
	_passo = tam / CEL
	_alt.resize((CEL + 1) * (CEL + 1))
	var e: Array[Callable] = []
	for j in range(0, CEL + 1, 12): e.append(_linhas.bind(j, mini(j + 12, CEL + 1)))
	e.append(_malhar)
	_ja(e)

func _linhas(de: int, ate: int) -> void:
	for j in range(de, ate):
		for i in CEL + 1:
			_alt[j * (CEL + 1) + i] = _altura_bruta(i * _passo - tam * 0.5, j * _passo - tam * 0.5)

func _malhar() -> void:
	chao = Chao.new(self)
	var e: Array[Callable] = []
	for j in Chao.FATIAS: for i in Chao.FATIAS: e.append(chao.malhar.bind(_alt, CEL, i, j))
	e.append(func() -> void: pronto_chao = true)
	e.append(chao.arredor)
	_ja(e)

## Altura do chão, na mesma triangulação da malha.
## Fora do quadrado deste mundo responde a Terra: desfiladeiro ou o vizinho.
func altura(x: float, z: float) -> float:
	if sala: return sala.chao(x, z)
	if Jogo.terra and Jogo.terra.passo:
		var fora := absf(x) > tam * 0.5 or absf(z) > tam * 0.5
		if fora or absf(z) > tam * 0.5 - 18.0:
			var p := Vector2(x + position.x, z + position.z)
			if fora: return Jogo.terra.altura(p)
			return maxf(_altura(x, z), Jogo.terra.encosta(p))
	return _altura(x, z)

func _altura(x: float, z: float) -> float:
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
	var et: Array[Callable] = []
	for e: Array in def.estradas:
		var a := Vector2(e[0], e[1]); var b := Vector2(e[2], e[3]); var n := ceili(a.distance_to(b) / 40.0)
		for i in n: et.append(chao.faixa.bind(Chao.ESTRADA, a.lerp(b, float(i) / n), a.lerp(b, (i + 1.0) / n), float(e[4]) * 0.5))
	_ja(et)
	_ja(Agua.pintar(self))
	for t: Array in def.get("trilhas", []): chao.gasta(Vector2(t[0], t[1]), Vector2(t[2], t[3]), float(t[4]), float(t[5]))
	for i in range(0, def.veredas.size(), 6): _fila.push_front(_pisar.bind(i))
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

func _pisar(de: int) -> void:
	for k in range(de, mini(de + 6, def.veredas.size())):
		var v: Array = def.veredas[k]; var largo: bool = v[0].distance_to(v[1]) < 0.2
		chao.gasta(v[0], v[1], 3.4 if largo else 1.35, 0.62 if largo else 0.85)

## Beira de pedra, estaca com pano laranja e vapor: o perigo se lê de longe, antes de pisar.
func _margens() -> void:
	var e: Array[Callable] = []
	for pc: Array in def.pocas: e.append(_margem_poca.bind(pc))
	for r: Array in def.riachos: for i in r.size() - 1: e.append(_margem_riacho.bind(r, i))
	e.append(_estacar)
	_ja(e)

func _estacar() -> void:
	(func() -> void: for e in _estacas: Estruturas.parede(self, e + Vector3(0, 0.8, 0), Vector3(0.3, 1.8, 0.3))).call_deferred()

func _margem_poca(pc: Array) -> void:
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
func _margem_riacho(r: Array, i: int) -> void:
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
	# Pedra custa caro de esculpir: poucas por etapa.
	var m := Malha.new(); var etapas: Array[Callable] = []
	for i in range(0, pedras.size(), 5): etapas.append(_pedras.bind(m, centro, pedras, i, semente, limpo))
	etapas.append(_fim_margem.bind(m, centro, avisos, limpo))
	_ja(etapas)

func _pedras(m: Malha, centro: Vector3, pedras: Array[Vector2], de: int, semente: int, limpo: Callable) -> void:
	for i in range(de, mini(de + 5, pedras.size())):
		var p := pedras[i]
		if not limpo.call(p): continue
		var t := 0.21 + 0.15 * absf(sin(i * 5.7 + semente))
		var cor := Color("#b9b4ae") if i % 3 else Color("#8d6a5c")
		Natureza.pedra(m, no_chao(p, t * 0.12) - centro, Vector3(t * 1.2, t * 0.95, t), cor, semente + i % 7, 10, Color(0, 0, 0, 0), 0.0)

func _fim_margem(m: Malha, centro: Vector3, avisos: Array[Vector2], limpo: Callable) -> void:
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
	if sala: return false
	var q := Vector2(p.x, p.z)
	if def.get("agua_rasa", false) or p.y > altura(p.x, p.z) + 0.35: return false
	# Na estrada há ponte: a pedra clara cobre o riacho.
	if _na_estrada(q): return false
	for d: Array in perigos:
		if _dist_seg(q, d[0], d[1]) < float(d[2]): return true
	return false

## Altura da lâmina de água funda neste ponto, ou Agua.FORA.
func nivel_agua(x: float, z: float) -> float: return Agua.FORA if sala else Agua.nivel(def, Vector2(x, z)) if def.has("aguas") else Agua.FORA
## Bicho e gente a pé param onde a água passa do joelho.
func alaga(p: Vector3) -> bool: return sala.fora_dela(p) if sala else def.has("aguas") and nivel_agua(p.x, p.z) - _altura(p.x, p.z) > 0.55

func _na_estrada(p: Vector2) -> bool:
	for e: Array in def.estradas:
		if _dist_seg(p, Vector2(e[0], e[1]), Vector2(e[2], e[3])) < float(e[4]) * 0.5: return true
	return false

static func _dist_seg(p: Vector2, a: Vector2, b: Vector2) -> float:
	return p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b))

func livre(p: Vector2, folga: float) -> bool:
	if p.length() > tam * 0.46 or def.has("aguas") and Agua.margem(def, p) < folga: return false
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
			var q := daqui(g.to_global(Vector3([-3.2, 3.3, -1.6, 1.9, 0.2, -3.6][i], 0, [-1.2, -0.6, -3.6, -3.4, -4.2, 1.6][i])))
			var n := NoColeta.new()
			add_child(n)
			n.position = no_chao(Vector2(q.x, q.z))
			n.montar("cogumelo_sonho", 100 + i * 7)
	var etapas: Array[Callable] = []
	for c: Dictionary in def.coleta: for i in int(c.qtd): etapas.append(_brotar.bind(c, r))
	for q: Array in def.plantar: etapas.append(_plantar.bind(q))
	etapas.append(_colhidos)
	_ja(etapas)

## Planta de quadra: tem lugar certo; se caiu na estrada ou na água, não nasce.
func _plantar(q: Array) -> void: if livre(q[1], 0.8): _fincar(q[0], q[1], q[2])

func _brotar(c: Dictionary, r: RandomNumberGenerator) -> void:
	for tenta in 14:
		var p := Vector2.from_angle(r.randf() * TAU) * r.randf_range(float(c.rmin), float(c.rmax))
		if not livre(p, 1.6): continue
		_fincar(c.id, p, r.randi() % 1000)
		return

func _fincar(tipo: String, p: Vector2, semente: int) -> void:
	var n := NoColeta.new()
	add_child(n)
	n.position = no_chao(p)
	n.montar(tipo, semente)
	_ocupado.append([p, n.raio + 0.6])
	if n.def.ferramenta != "": chao.sombra(p, n.raio * 1.5 + 0.9, 0.85)
	if n.def.ferramenta != "": solidos.append([p, n.raio, n])

## O que foi colhido antes de sair da memória continua colhido, descontado o tempo que passou.
func _colhidos() -> void:
	var l: Dictionary = Jogo.terra.lembra.get(id, {}) if Jogo.terra else {}
	if not l.has("colhidos") or l.colhidos.is_empty(): return
	var passou := (Time.get_ticks_msec() - int(l.quando)) / 1000.0; var i := 0
	for n in get_children():
		if not n is NoColeta: continue
		if l.colhidos.has(i) and float(l.colhidos[i]) > passou: n.ja_colhido(float(l.colhidos[i]) - passou)
		i += 1

## Morcego da gruta dorme no teto, sempre nos mesmos dois ganchos.
func _nascer_morcego(g: Dictionary) -> void:
	var casa: Node3D = grutas[g.gruta]
	var i: int = g.n
	g.n = i + 1
	var m := Morcego.new()
	add_child(m)
	m.empoleirar(daqui(casa.to_global([Vector3(-1.9, 3.62, -1.5), Vector3(2.0, 3.62, -0.6)][i % 2])), casa.global_rotation.y, casa)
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
	if not BarraDeChefe.em_briga().is_empty(): return      # duelo é duelo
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

func _nascer_mob(g: Dictionary, antes := Vector3.INF) -> void:
	if g.gruta >= 0: _nascer_morcego(g); return
	if antes != Vector3.INF:      # voltou da memória: mesmo lugar, mesma vida
		_soltar_mob(g, no_chao(Vector2(antes.x, antes.z))).vida = antes.y
		return
	for tenta in 20:
		var p: Vector2 = g.centro + Vector2.from_angle(randf() * TAU) * sqrt(randf()) * g.raio
		if g.id != "cogumelo_vivo" and not livre(p, 0.8): continue      # o do campo nasce entre os chapéus
		if is_instance_valid(Jogo.jogador) and no_chao(p).distance_to(Jogo.jogador.global_position) < 22.0: continue
		_soltar_mob(g, no_chao(p))
		return
	g.falta.append(10.0)

func _soltar_mob(g: Dictionary, p: Vector3) -> Mob:
	var m: Mob = CogumeloVivo.new() if g.id == "cogumelo_vivo" else load("res://cenas/mob.tscn").instantiate()
	add_child(m)
	m.montar(g.id, p)
	m.set_meta("grupo", _mobs.find(g))
	m.morreu.connect(func() -> void: g.falta.append(randf_range(60, 110)))
	return m

## Faz nascer qualquer bicho do jogo num ponto, chefe inclusive.
func nascer(mid: String, p: Vector3) -> Node3D:
	var chao_p := no_chao(Vector2(p.x, p.z))
	var b: Node3D
	match mid:
		"aranha": b = Aranha.new(); add_child(b); b.montar(mid, chao_p)
		"filhote": b = Filhote.new(); add_child(b); b.montar(mid, chao_p)
		"aranha_rainha": b = AranhaRainha.new(); add_child(b); b.montar(mid, chao_p)
		"abelha": b = Abelha.new(); add_child(b); b.montar(mid, chao_p); b._fim = 9999.0
		"romantico": b = Romantico.new(); add_child(b); b.esperar(chao_p, Vector2(p.x, p.z + 8.0))
		"cogumelo_vivo": b = CogumeloVivo.new(); add_child(b); b.montar(mid, chao_p)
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
	_ocupado.append([pos, 5.0])
	if p.get("a_pe", false): _portao(n, p); return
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

## Marco de quem vai a pé: nada de véu. Fechado, duas traves e uma corrente; aberto, só o arco.
func _portao(n: Node3D, p: Dictionary) -> void:
	if _aberta(p): return
	var g := Node3D.new(); n.add_child(g)
	var m := Malha.new().tex("gaia_madeira_casa", 0.7)
	for s: float in [-1.0, 1.0]: m.em(Vector3(0, 1.45, 0.1 * s), Vector3(0, 0, 38 * s)).caixa(Vector3(3.5, 0.26, 0.14), Color("#7a5636").lightened(0.05 * s))
	m.tex().em(Vector3(0, 1.45, 0.24)).caixa(Vector3(0.42, 0.42, 0.1), Color("#c9a24a"), 0.8)
	m.no(g)
	Estruturas.parede(g, Vector3(0, 1.4, 0), Vector3(2.7, 2.8, 0.4))
	g.set_meta("passagem", p)
	g.add_to_group("portao")
	Interagivel.criar(g, Vector3(0, 0, 0.4), "Tocar o arco de pedra", func() -> void: _atravessar(p), 2.3)

func _aberta(p: Dictionary) -> bool: return Jogo.passagem_aberta(id, str(p.destino)) if p.get("a_pe", false) else Jogo.requisito(p)

func _atravessar(p: Dictionary) -> void:
	if not _aberta(p):
		Som.tocar("nao")
		Jogo.avisar("A pedra está fria. Há um martelo gravado no alto, ainda sem brilho." if p.requisito == "primeira_forja" else "A pedra vibra, mas não cede. Algo no monte ainda respira.")
		return
	if not Dados.mundos[p.destino].implementado:
		Som.tocar("magia", 0.6)
		Jogo.avisar("Do outro lado há cheiro de rosas e brilho de cobre. O chão de lá ainda não existe.", Color(Dados.mundos[p.destino].paleta[0]).lightened(0.3))
		return
	if p.get("a_pe", false): return
	Jogo.principal.trocar_mundo(p.destino)

func aplicar_opcoes() -> void:
	if falta(): return      # ainda nascendo: já nasce com a opção nova
	ambiente.qualidade()
	if chao: chao.detalhe(int(Jogo.grafico.grama)); _relva(ativo()); enfeites.detalhe(int(Jogo.grafico.grama))
	get_tree().call_group("coleta", "alcance", int(Jogo.grafico.visao))

func _process(delta: float) -> void:
	Jogo.avancar_tempo(delta)
	_t -= delta
	if _t <= 0.0:
		_t = 0.5
		Encomendas.andar()
		for n in get_tree().get_nodes_in_group("passagem"):
			n.get_node("Veu").visible = _aberta(n.get_meta("passagem"))
		for n in get_tree().get_nodes_in_group("portao"):
			if not _aberta(n.get_meta("passagem")): continue
			Efeitos.estouro(n.global_position + Vector3.UP * 1.4, Color("#c9a24a"), 14, 3.0, 0.14, 4.0)
			n.queue_free()
		if not sala: _noite_dos_morcegos(); _noite_dos_goblins()
		for g: Dictionary in _mobs:
			for i in range(g.falta.size() - 1, -1, -1):
				g.falta[i] -= 0.5
				if g.falta[i] <= 0.0:
					g.falta.remove_at(i)
					_nascer_mob(g)
	var cam := get_viewport().get_camera_3d()
	if cam and not sala: chao.seguir(cam)
