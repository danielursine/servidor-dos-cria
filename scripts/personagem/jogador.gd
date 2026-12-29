class_name Jogador
extends CharacterBody3D
## O aprendiz: movimento, combate, coleta e relógio de vida. Lê AÇÕES (Acoes), nunca botões.

const VEL_ANDAR := 3.6
const VEL_CORRER := 6.6
const GRAVIDADE := 22.0
const PULO := 8.2
const JANELA_APARAR := 0.20

var modelo: ModeloHumano
var camera: CameraJogador
var relogio: RelogioDeBolso
var relogio_cinto: RelogioDeCinto
var estados := Estados.new()

var estado := "livre"      ## livre, golpe, rolar, aparar, dano, coletar, caido, relogio, lancar, dormindo
var _t := 0.0              ## tempo dentro do estado
var _dur := 0.0
var folego := 100.0
var exaustao := 0.0
var escudo_magico := {}
var morto := false
var alvo_travado: Node3D
var acumulo := 0           ## acertos guardados por núcleos/pomos

var _golpe := {}
var _pesado := false
var _combo := 0
var _t_combo := 0.0
var _ja: Array = []
var _saiu := false
var _buffer := ""
var _t_buffer := 0.0
var _dir_rolar := Vector3.FORWARD
var _iframes := 0.0
var _folego_pausa := 0.0
var _empurra := Vector3.ZERO
var _no_coleta: NoColeta
var _voando := false
var _adagas_fora := 0
var _arma_no: Node3D
var _arma_malha: MeshInstance3D
var _escudo_no: Node3D
var _bolha: MeshInstance3D
var _t_perigo := 0.0
var _metros := 0.0
var _pulo := 0.0           ## antecipação do salto
var _t_inter := 0.0
var _hab := 0
var untado := {}           ## óleo/veneno passado na lâmina: {nat, forca, golpes}
var interagivel: Interagivel
var congelado := false     ## menus, forja e transições seguram o jogador

func _ready() -> void:
	Jogo.jogador = self
	collision_layer = 2
	collision_mask = 1
	floor_max_angle = deg_to_rad(50)
	floor_snap_length = 0.35
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.32
	cap.height = 1.6
	cs.shape = cap
	cs.position.y = 0.8
	add_child(cs)
	modelo = ModeloHumano.new()
	add_child(modelo)
	modelo.montar(Jogo.d.aparencia)
	modelo.animador.chao = func(x: float, z: float) -> float: return Jogo.mundo.altura(x, z)
	modelo.animador.pisou.connect(_pisou)
	_arma_no = Node3D.new()
	modelo.mao_d.add_child(_arma_no)
	_arma_malha = MeshInstance3D.new()
	_arma_no.add_child(_arma_malha)
	_escudo_no = Node3D.new()
	modelo.j.ante_e.add_child(_escudo_no)
	relogio_cinto = RelogioDeCinto.new()
	modelo.j.quadril.add_child(relogio_cinto)
	relogio_cinto.position = Vector3(-0.065, 0.075, 0.150)
	camera = CameraJogador.new()
	camera.dono = self
	add_child(camera)
	relogio = RelogioDeBolso.new()
	camera.add_child(relogio)
	Jogo.equipamento_mudou.connect(vestir)
	vestir()

# ---------------------------------------------------------------- equipamento
func vestir() -> void:
	var a := Jogo.equipado("arma")
	_arma_malha.mesh = ModeloArma.malha(a) if not a.is_empty() else null
	modelo.animador.empunha = _empunhadura(a)
	acumulo = 0
	for f in _escudo_no.get_children(): f.queue_free()
	var e := Jogo.equipado("escudo")
	if not e.is_empty():
		var mi := MeshInstance3D.new()
		mi.mesh = ModeloArma.malha(e)
		mi.position = Vector3(-0.09, 0.08, 0)
		mi.rotation_degrees = Vector3(180, 90, 0)
		_escudo_no.add_child(mi)
	for nome: String in ["peito", "pe_e", "pe_d"]:
		for f in modelo.j[nome].get_children():
			if f.has_meta("veste"): f.queue_free()
	var p := Jogo.equipado("peito")
	if not p.is_empty():
		var c := Color(p.cor)
		var m := Malha.new()
		m.em(Vector3(0, 0.05, 0.02), Vector3(180, 0, 0)).prisma([[-0.19, 0.20, 0.15, 0.05], [-0.10, 0.21, 0.17, 0.05], [0.18, 0.17, 0.15, 0.05]], c)
		for s: float in [-1, 1]: m.em(Vector3(0.21 * s, 0.21, 0.05)).bola(0.12, 8, 5, c.lightened(0.1))
		if FabricaItem.efeito(p, "espinhos") > 0:
			for i in 6: m.em(Vector3(-0.15 + i * 0.06, 0.04 + (i % 2) * 0.1, -0.14), Vector3(-80, 0, 0)).cilindro(0.04, 0, 0.2, 4, c.lightened(0.2))
		if p.tipo == "manto": m.em(Vector3(0, -0.30, 0.22), Vector3(-6, 0, 0)).caixa(Vector3(0.52, 1.0, 0.04), c, 0.72)
		_veste(m, "peito")
	var pes := Jogo.equipado("pes")
	if not pes.is_empty():
		var alado := FabricaItem.efeito(pes, "voar") > 0
		for l: String in ["e", "d"]:
			var s := -1.0 if l == "e" else 1.0
			_veste(sandalia(s, Color(pes.cor), alado), "pe_" + l)
	Jogo.d.vida = minf(Jogo.d.vida, Evolucao.vida_max())

## Sandália calçada sobre a bota: sola, três tiras e a asa do lado de fora. s = -1 esquerda, 1 direita.
static func sandalia(s: float, cor: Color, alado: bool) -> Malha:
	var m := Malha.new()
	m.varia = 0.02
	var tira := cor.darkened(0.18)
	m.em(Vector3(0, -0.146, -0.075)).prisma([[-0.018, 0.092, 0.180, 0.055], [0.022, 0.097, 0.186, 0.058]], cor)
	m.em(Vector3(0, -0.085, -0.165), Vector3(-8, 0, 0)).prisma([[-0.05, 0.090, 0.024, 0.010], [0.022, 0.078, 0.024, 0.014]], tira)
	m.em(Vector3(0, -0.062, -0.085), Vector3(-14, 0, 0)).prisma([[-0.07, 0.092, 0.024, 0.010], [0.045, 0.078, 0.024, 0.016]], tira)
	m.em(Vector3(0, 0.075, 0.0)).prisma([[-0.024, 0.082, 0.092, 0.030], [0.024, 0.084, 0.094, 0.030]], tira)
	m.em(Vector3(0, -0.02, 0.078), Vector3(6, 0, 0)).prisma([[-0.10, 0.030, 0.014, 0.006], [0.08, 0.026, 0.014, 0.006]], tira)
	if alado:
		m.em(Vector3(0.084 * s, 0.075, 0.0), Vector3(0, 0, -90 * s)).cilindro(0.032, 0.026, 0.016, 8, Color("#d8a83a"))
		for i in 4:   # penas em leque, da maior para a menor
			m.em(Vector3(0.100 * s, 0.085 - i * 0.012, 0.012 + i * 0.012), Vector3(20 + i * 17, 0, -13 * s)).prisma([[0.0, 0.007, 0.018, 0.005], [0.12 - i * 0.012, 0.008, 0.036, 0.006], [0.24 - i * 0.034, 0.004, 0.006, 0.002]], Color("#fff6e4").darkened(0.05 * i))
	return m

static func _empunhadura(a: Dictionary) -> String:
	if a.is_empty(): return ""
	match str(a.tipo):
		"martelo", "machado", "picareta": return "martelo"
		"lanca", "cajado": return "haste"
		"arco", "besta": return "arco"
	return "lamina"

func _pisou(_lado: String) -> void:
	if not is_on_floor() or estado != "livre": return
	Som.tocar("passo", randf_range(0.92, 1.08))
	if Vector2(velocity.x, velocity.z).length() > 5.5: Efeitos.estouro(global_position, Color(Jogo.mundo.def.chao[1]).lightened(0.2), 3, 1.4, 0.09)

func _veste(m: Malha, junta: String) -> void:
	var mi := m.no(modelo.j[junta])
	mi.set_meta("veste", true)

func defesa() -> float:
	var s := 0.0
	for e: String in ["peito", "pes", "anel"]:
		var it := Jogo.equipado(e)
		if not it.is_empty() and not FabricaItem.quebrado(it): s += float(it.atributos.defesa)
	return s

func _efeito(id: String) -> float:
	var s := 0.0
	for e: String in Jogo.d.equipado: s += FabricaItem.efeito(Jogo.equipado(e), id)
	return s

func _resistencias() -> Dictionary:
	var r := {}
	for e: String in Jogo.d.equipado:
		for x: Dictionary in Jogo.equipado(e).get("efeitos", []):
			if x.id == "resiste": r[x.nat] = float(r.get(x.nat, 0.0)) + float(x.forca) * 0.6
	for n: String in ["fogo", "gelo"]:
		if estados.tem("resistir_" + n): r[n] = float(r.get(n, 0.0)) + 0.7
	return r

func agachado_no_mato() -> bool:
	return velocity.length() < 2.0

func invulneravel() -> bool:
	return _iframes > 0.0 or congelado or morto

## Direção de mira: alvo travado, alvo perto da frente, ou para onde a câmera olha.
func mira() -> Vector3:
	var f := camera.frente()
	var a: Node3D = alvo_travado if is_instance_valid(alvo_travado) else Combate.mais_perto(global_position, f, 28.0, 26.0)
	if a:
		var d := a.global_position + Vector3.UP * minf(float(a.altura) * 0.5, 0.8) - (global_position + Vector3.UP * 1.2)
		if a is CabecaSerpente: d = a.global_position - (global_position + Vector3.UP * 1.2)
		return d.normalized()
	return f

# ---------------------------------------------------------------- laço principal
func _ir(e: String, dur := 0.0) -> void:
	estado = e
	_t = 0.0
	_dur = dur

func _guardar(acao: String) -> void:
	_buffer = acao
	_t_buffer = 0.28

func _consome(acao: String) -> bool:
	if _buffer == acao and _t_buffer > 0.0:
		_buffer = ""
		return true
	return false

func _physics_process(delta: float) -> void:
	_t += delta
	_t_buffer -= delta
	_t_combo -= delta
	_iframes -= delta
	_folego_pausa -= delta
	exaustao = maxf(0.0, exaustao - float(Dados.magia.limites.exaustao_queda) * delta)
	var fmax := Evolucao.folego_max()
	if _folego_pausa <= 0.0 and not _voando: folego = minf(fmax, folego + 34.0 * delta)
	Jogo.d.mana = minf(Evolucao.mana_max(), float(Jogo.d.mana) + float(Dados.magia.limites.mana_regen) * delta)
	var dc := estados.passar(delta)
	if dc > 0.0 and not congelado: sofrer(dc, false)
	_passar_escudo(delta)
	if congelado:
		velocity.x = 0; velocity.z = 0
		if not is_on_floor(): velocity.y -= GRAVIDADE * delta
		move_and_slide()
		if estado != "caido": modelo.animar("parado", 0, delta)
		return
	if not morto and estado != "dormindo": _ler_acoes()
	var dir := _direcao()
	var vel_alvo := Vector3.ZERO
	var anim := "parado"
	var prog := clampf(_t / maxf(_dur, 0.001), 0.0, 1.0)
	var nome_golpe := ""
	var agil := 1.0
	for e: String in ["peito", "pes"]:
		agil *= float(Jogo.equipado(e).get("atributos", {}).get("agilidade", 1.0))
	agil *= estados.lentidao()
	match estado:
		"livre":
			var correndo := Input.is_action_pressed("correr") and folego > 1.0 and dir.length() > 0.3
			var v := (VEL_CORRER if correndo else VEL_ANDAR) * agil
			vel_alvo = dir * v
			if correndo and is_on_floor(): _gastar(9.0 * delta, 0.3)
			if dir.length() > 0.1: _virar(dir, delta, 12.0)
			elif is_instance_valid(alvo_travado): _virar(alvo_travado.global_position - global_position, delta, 10.0)
			anim = "andar" if Vector2(velocity.x, velocity.z).length() > 0.4 else "parado"
			_agir()
		"golpe":
			var g := _golpe
			var vm := _vel_ataque()
			prog = clampf(_t * vm / float(g.dur), 0.0, 1.0)
			nome_golpe = g.anim
			modelo.animador.janela = Vector2(float(g.ativo[0]), float(g.ativo[1])) / float(g.dur)
			anim = "golpe"
			var a0 := float(g.ativo[0]); var a1 := float(g.ativo[1])
			var tt := _t * vm
			if tt < a0: _virar(_dir_golpe(dir), delta, 14.0)
			if tt > a0 * 0.6 and tt < a1: vel_alvo = -global_basis.z * float(g.avanco)
			if tt >= a0 and tt <= a1: _acertar(g)
			# Janela de encadear: depois do golpe ativo, atacar/rolar/aparar cancelam o resto.
			if tt > a1 + 0.04:
				if _buffer in ["atacar", "atacar_forte"] and _t_buffer > 0.0:
					var forte := _buffer == "atacar_forte"
					_buffer = ""
					_atacar(forte)
				elif _buffer in ["desviar", "aparar"] and _t_buffer > 0.0:
					_ir("livre"); _agir()
			if tt >= float(g.dur) and estado == "golpe":
				_t_combo = 0.45
				_ir("livre")
		"rolar":
			anim = "rolar"
			vel_alvo = _dir_rolar * lerpf(10.5, 4.0, prog) * agil
			if _t >= _dur:
				_ir("livre")
		"aparar":
			anim = "aparar"
			vel_alvo = dir * 1.4
			if is_instance_valid(alvo_travado): _virar(alvo_travado.global_position - global_position, delta, 12.0)
			if (not Input.is_action_pressed("aparar") and _t > 0.32) or folego <= 0.0: _ir("livre")
			elif _consome("desviar"): _rolar(dir)
		"dano":
			anim = "dano"
			if _t >= _dur: _ir("livre")
		"coletar":
			anim = "coletar" if _no_coleta and _no_coleta.def.ferramenta != "" else "pegar"
			prog = clampf(_t / _dur, 0, 1)
			if not _saiu and prog > 0.55:
				_saiu = true
				_bater_coleta()
			if _buffer == "desviar" and _t_buffer > 0: _ir("livre"); _agir()
			elif _t >= _dur:
				if is_instance_valid(_no_coleta) and _no_coleta.vivo() and Input.is_action_pressed("interagir"): coletar(_no_coleta)
				else: _ir("livre"); vestir_ferramenta("")
		"lancar":
			anim = "lancar"
			_virar(mira(), delta, 16.0)
			if _t >= _dur: _ir("livre")
		"relogio":
			anim = "relogio"
			relogio.atualizar(delta)
			if _t > 1.3 and not Input.is_action_pressed("ver_vida") or dir.length() > 0.5 or (_t_buffer > 0.0 and _buffer != "" and _buffer != "ver_vida"):
				ver_relogio(false)
		"dormindo":
			anim = "dormir"
			if _t >= _dur: _ir("livre")
		"caido": anim = "caido"
	# Vertical
	var quer_voar := estado == "livre" and Input.is_action_pressed("pular") and not is_on_floor() and _t > 0.12 and velocity.y < 3.5
	var forca_voo := FabricaItem.efeito(Jogo.equipado("pes"), "voar")
	_voando = quer_voar and forca_voo > 0.0
	if _voando:
		# Sandálias aladas: sobe enquanto houver fôlego, depois plana.
		if folego > 2.0:
			_gastar(24.0 / clampf(forca_voo + 0.4, 0.7, 2.0) * delta, 0.7)
			velocity.y = move_toward(velocity.y, 3.6, 30.0 * delta)
		else: velocity.y = move_toward(velocity.y, -1.5, 40.0 * delta)
		vel_alvo = (dir if dir.length() > 0.1 else -global_basis.z * 0.3) * 8.2
		anim = "voar"
		if Caderno.anotar("forja", "voar", "Com vento nos pés, segurar o pulo no ar me leva para cima. O fôlego acaba, mas a queda vira passeio."): Som.tocar("conquista", 1.3, 0.6)
	elif not is_on_floor():
		velocity.y -= GRAVIDADE * delta
		if estado == "livre": anim = "ar"
	if _pulo > 0.0:
		_pulo -= delta
		anim = "pular"
		if _pulo <= 0.0 and is_on_floor():
			velocity.y = PULO
			Som.tocar("pulo")
	var acel := 60.0 if is_on_floor() else 16.0
	if estado in ["rolar", "golpe"]: acel = 160.0
	vel_alvo += _empurra
	velocity.x = move_toward(velocity.x, vel_alvo.x, acel * delta)
	velocity.z = move_toward(velocity.z, vel_alvo.z, acel * delta)
	_empurra = _empurra.move_toward(Vector3.ZERO, 30.0 * delta)
	var no_ar := not is_on_floor()
	var vy := velocity.y
	move_and_slide()
	if no_ar and is_on_floor():
		modelo.animador.impacto(clampf(-vy * 0.55, 0.0, 6.0))
		if vy < -6.0:
			Som.tocar("passo", 0.8, 1.6)
			Efeitos.estouro(global_position, Color(Jogo.mundo.def.chao[1]).lightened(0.2), 6, 2.0, 0.1)
	_limites()
	var v2 := Vector2(velocity.x, velocity.z).length()
	if is_on_floor() and v2 > 1.0 and estado == "livre":
		_metros += v2 * delta
		if _metros > 2.3:
			_metros = 0.0
			Conquistas.contar("metros", 2.3)
	modelo.animador.vy = velocity.y
	modelo.animar(anim, v2, delta, prog, nome_golpe)
	_arma_malha.visible = _adagas_fora < 2
	_ambiente(delta)

func _direcao() -> Vector3:
	var v := Acoes.direcao()
	if morto or estado == "dormindo": return Vector3.ZERO
	return (Vector3(v.x, 0, v.y)).rotated(Vector3.UP, camera.rumo()).limit_length(1.0)

func _virar(d: Vector3, delta: float, k: float) -> void:
	if Vector2(d.x, d.z).length() > 0.01: rotation.y = lerp_angle(rotation.y, atan2(-d.x, -d.z), 1.0 - exp(-k * delta))

func _ler_acoes() -> void:
	for a: String in ["pular", "desviar", "atacar", "atacar_forte", "aparar", "interagir", "habilidade", "ver_vida", "usar_pocao"]:
		if Input.is_action_just_pressed(a): _guardar(a)
	if Input.is_action_just_pressed("trocar_arma"): _trocar_arma()
	if Input.is_action_just_pressed("trocar_magia"): _trocar_habilidade()
	if Input.is_action_just_pressed("travar_mira"): _travar()
	if is_instance_valid(alvo_travado) and (not alvo_travado.vivo() or alvo_travado.global_position.distance_to(global_position) > 32.0): alvo_travado = null

## Decide o que o botão guardado faz agora.
func _agir() -> void:
	if _t_buffer <= 0.0 or _buffer == "": return
	var chao := is_on_floor()
	match _buffer:
		"pular":
			if chao and folego > 5.0:
				_buffer = ""
				_pulo = 0.06     # quatro quadros de agachada: lê como impulso sem atrasar o dedo
				_t = 0.0
				_gastar(6.0, 0.3)
		"desviar":
			if chao: _buffer = ""; _rolar(_direcao())
		"atacar": _buffer = ""; _atacar(false)
		"atacar_forte": _buffer = ""; _atacar(true)
		"aparar":
			_buffer = ""
			_ir("aparar")
		"interagir":
			if interagivel and chao: _buffer = ""; interagivel.usar()
		"habilidade": _buffer = ""; _habilidade()
		"ver_vida":
			if chao: _buffer = ""; ver_relogio(true)
		"usar_pocao": _buffer = ""; usar_consumivel(str(Jogo.d.get("na_mao", "")))

func _gastar(q: float, pausa := 0.8) -> void:
	folego = maxf(0.0, folego - q)
	_folego_pausa = maxf(_folego_pausa, pausa)

# ---------------------------------------------------------------- combate
func _rolar(dir: Vector3) -> void:
	if folego < 12.0:
		Som.tocar("nao", 0.7, 0.5)
		return
	_dir_rolar = dir.normalized() if dir.length() > 0.2 else -global_basis.z
	rotation.y = atan2(-_dir_rolar.x, -_dir_rolar.z)
	_gastar(22.0)
	_iframes = 0.34
	_ir("rolar", 0.46)
	Som.tocar("rolar")

func _dir_golpe(dir: Vector3) -> Vector3:
	if is_instance_valid(alvo_travado): return alvo_travado.global_position - global_position
	var base := dir if dir.length() > 0.2 else -global_basis.z
	# Ajuda leve de mira para o polegar no vidro.
	var a := Combate.mais_perto(global_position, base.normalized(), 5.0, 60.0)
	return a.global_position - global_position if a else base

func _vel_ataque() -> float:
	var a := Jogo.equipado("arma")
	return float(a.atributos.get("vel", 1.0)) if not a.is_empty() else 1.2

func _atacar(forte: bool) -> void:
	var custo := 20.0 if forte else 9.0
	if folego < custo * 0.5:
		Som.tocar("nao", 0.7, 0.5)
		return
	var a := Jogo.equipado("arma")
	if _adagas_fora >= 2 and FabricaItem.efeito(a, "arremesso") > 0: return
	var mov := Combate.golpes_da_arma(a)
	if forte:
		_golpe = mov.pesado
		_combo = 0
	else:
		if _t_combo <= 0.0 and estado != "golpe": _combo = 0
		_golpe = mov.leves[_combo % mov.leves.size()]
		_combo += 1
	_pesado = forte
	if _golpe.get("projetil", false) and _flecha().is_empty():
		Jogo.avisar("A corda está vazia. Falta o que atirar.")
		Som.tocar("nao")
		return
	_ja = []
	_saiu = false
	_gastar(custo)
	_ir("golpe", float(_golpe.dur))

func _flecha() -> Dictionary:
	var m := Jogo.equipado("municao")
	return m if not m.is_empty() and int(m.get("municao", 0)) > 0 else {}

func montar_golpe(a: Dictionary, mult: float, forte: bool) -> Dictionary:
	var dano := float(a.atributos.get("dano", 3.0)) if not a.is_empty() else 3.0
	if FabricaItem.quebrado(a): dano *= 0.3
	elif FabricaItem.desgaste(a) > 0.75: dano *= 0.85
	var nat := FabricaItem.naturezas_golpe(a)
	for e: Dictionary in a.get("efeitos", []):
		if e.id == "acumula" and acumulo > 0: nat[e.nat] = float(nat.get(e.nat, 0.0)) + float(e.forca) * acumulo * 0.22
	for esp: String in ["anel", "peito", "pes"]:
		for e: Dictionary in Jogo.equipado(esp).get("efeitos", []):
			if e.id == "aura": nat[e.nat] = float(nat.get(e.nat, 0.0)) + float(e.forca) * 0.4
	if int(untado.get("golpes", 0)) > 0: nat[untado.nat] = float(nat.get(untado.nat, 0.0)) + float(untado.forca)
	if a.get("maldito", false): dano *= 1.3
	return {"dano": dano * mult * Evolucao.mult_dano(), "naturezas": nat, "origem": global_position, "autor": self, "empurra": 5.0 if forte else 2.2, "pesado": forte}

func _acertar(g: Dictionary) -> void:
	var a := Jogo.equipado("arma")
	if g.get("projetil", false):
		if not _saiu:
			_saiu = true
			_atirar(a, float(g.mult))
		return
	if not _saiu:
		_saiu = true
		Som.tocar("vento_forte" if _pesado else "vento", clampf(float(a.get("atributos", {}).get("vel", 1.2)), 0.7, 1.4))
	var golpe := montar_golpe(a, float(g.mult), _pesado)
	golpe.quebra = g.get("quebra", false)
	var alcance := float(Dados.tipos[a.tipo].alcance) if not a.is_empty() else 1.4
	# Lâmina torta puxa para o lado.
	var torto := float(a.get("atributos", {}).get("desvio", 0.0))
	if torto > 0.0: rotation.y += torto * 0.12
	var n := Combate.leque(self, alcance, float(g.arco), golpe, _ja)
	for no: Node in get_tree().get_nodes_in_group("coleta"):
		if n > 0 or _ja.has(no) or not no.vivo() or no.def.ferramenta == "": continue
		var d: Vector3 = no.global_position - global_position
		if d.length() < alcance + 0.3 and rad_to_deg((-global_basis.z).angle_to(Vector3(d.x, 0, d.z))) < float(g.arco) * 0.5:
			_ja.append(no)
			no.bater(str(Dados.tipos[a.tipo].get("ferramenta", "")) if not a.is_empty() else "", float(golpe.dano) * 0.7)
			_gastar_arma(a, 0.7)
	if n > 0: _acertou(a, golpe, n)

func _acertou(a: Dictionary, golpe: Dictionary, n: int) -> void:
	Evolucao.praticar("lutador", 1.5 * n)
	Acoes.vibrar(0.7 if _pesado else 0.35, 0.09)
	Jogo.principal.congelar_impacto(0.075 if _pesado else 0.04)
	if _pesado: Jogo.principal.tremer(0.18)
	acumulo = mini(acumulo + 1, 5)
	if int(untado.get("golpes", 0)) > 0: untado.golpes -= 1
	var dreno := float(golpe.naturezas.get("demoniaco", 0.0))
	if dreno > 0.1: curar(dreno * 2.0, false)
	if a.is_empty(): return
	for e: Dictionary in a.efeitos:
		if e.id == "fere_dono" and Jogo.rng.randf() < 0.3: sofrer(float(e.forca) * 1.6, false)
	if a.maldito: sofrer(0.8, false)
	if Jogo.rng.randf() < float(a.atributos.revide) * 0.5:
		sofrer(3.0)
		Efeitos.estouro(global_position + Vector3.UP, Color("#ffb070"), 10)
		Jogo.avisar("A arma cuspiu a própria força na sua mão.", Color("#ff9a70"))
	_gastar_arma(a, 1.0 + (0.6 if _pesado else 0.0))

func _gastar_arma(a: Dictionary, q: float) -> void:
	if not a.is_empty() and FabricaItem.gastar(a, q):
		Som.tocar("racha")
		Jogo.avisar("%s quebrou. O resto ainda serve: troque a parte na bancada." % a.nome, Color("#ff9a70"))
		Caderno.anotar("erro", "quebrou", "Arma gasta quebra, mas não some. Uma parte nova e ela volta.")

func _atirar(a: Dictionary, mult: float) -> void:
	var fl := _flecha()
	if fl.is_empty(): return
	fl.municao = int(fl.municao) - 1
	var g := montar_golpe(a, mult, _pesado)
	g.dano = float(g.dano) + float(fl.atributos.dano) * mult * 0.8
	var fn := FabricaItem.naturezas_golpe(fl)
	for n: String in fn: g.naturezas[n] = float(g.naturezas.get(n, 0.0)) + float(fn[n])
	var d := mira()
	var pena: Dictionary = fl.partes.get("pena", {})
	var estavel := 0.02 if not pena.is_empty() else 0.09
	d = d.rotated(Vector3.UP, randfn(0.0, estavel) + float(a.atributos.desvio) * 0.35)
	var malha := Malha.guardada("flecha_" + str(fl.cor), func() -> Mesh:
		var m := Malha.new()
		m.em(Vector3(0, 0, 0.4), Vector3(-90, 0, 0)).cilindro(0.018, 0.018, 0.8, 4, Color("#a07a50"))
		m.em(Vector3(0, 0, -0.38), Vector3(-90, 0, 0)).cilindro(0.05, 0.0, 0.18, 4, Color(fl.cor))
		m.em(Vector3(0, 0, 0.36)).caixa(Vector3(0.12, 0.01, 0.16), Color("#ff9a2e"))
		return m.pronta())
	var p := Projetil.criar(malha, global_position + Vector3.UP * 1.25 + d * 0.6, d * (30.0 if _pesado else 24.0) * (1.0 + 0.4 * minf(float(g.naturezas.get("vento", 0.0)), 1.0)))
	p.gravidade = 3.0
	p.golpe = g
	Som.tocar("corda")
	Evolucao.praticar("lutador", 1.0)
	_gastar_arma(a, 0.7)

# ---------------------------------------------------------------- poderes (LT)
func habilidades() -> Array:
	var a := Jogo.equipado("arma")
	var r: Array = []
	if a.is_empty(): return r
	if FabricaItem.efeito(a, "arremesso") > 0: r.append({"id": "arremesso", "nome": "Arremessar"})
	if FabricaItem.efeito(a, "caduceu") > 0:
		r.append({"id": "tregua", "nome": "Trégua"})
		r.append({"id": "sono", "nome": "Sono"})
	if Dados.tipos[a.tipo].get("magico", false):
		for m: Dictionary in Jogo.d.magias: r.append({"id": "magia", "nome": Magia.nome_magia(m), "magia": m})
	return r

func _trocar_habilidade() -> void:
	var h := habilidades()
	if h.is_empty(): return
	_hab = (_hab + 1) % h.size()
	Jogo.avisar(h[_hab].nome)
	Som.tocar("menu")

func _habilidade() -> void:
	var h := habilidades()
	if h.is_empty(): return
	var x: Dictionary = h[_hab % h.size()]
	var a := Jogo.equipado("arma")
	match str(x.id):
		"arremesso":
			if _adagas_fora >= 2 or folego < 6.0: return
			_gastar(10.0)
			_adagas_fora += 1
			var d := mira()
			var p := Projetil.criar(ModeloArma.malha(a), global_position + Vector3.UP * 1.25 + d * 0.5, d * 22.0)
			p.get_child(0).rotation_degrees.x = -90
			p.gira = 26.0
			p.vida = 0.95
			p.volta = self
			p.golpe = montar_golpe(a, 1.25, false)
			p.golpe.naturezas.erase("vento")
			p.ao_acertar = func(_pos: Vector3, alvo: Node) -> void:
				if alvo: _acertou(a, p.golpe, 1)
			p.tree_exited.connect(func() -> void: _adagas_fora = maxi(0, _adagas_fora - 1))
			_ir("lancar", 0.22)
			Som.tocar("vento", 1.3)
		"magia":
			_ir("lancar", 0.4)
			Lancador.lancar(self, x.magia, a)
		"tregua", "sono":
			if float(Jogo.d.mana) < 8.0:
				Som.tocar("nao")
				return
			Jogo.d.mana = float(Jogo.d.mana) - 8.0
			_ir("lancar", 0.5)
			if x.id == "tregua": Lancador.tregua(self)
			else: Lancador.sono(self)

func _passar_escudo(delta: float) -> void:
	if escudo_magico.is_empty():
		if is_instance_valid(_bolha): _bolha.queue_free()
		return
	if not is_instance_valid(_bolha):
		_bolha = Malha.new().bola(1.05, 9, 6, Color.WHITE).no(self, Vector3.UP * 0.9)
		_bolha.material_override = Malha.brilhante(escudo_magico.cor, 0.22)
		_bolha.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bolha.rotation.y += delta
	escudo_magico.tempo -= delta
	if escudo_magico.tempo <= 0.0 or escudo_magico.forca <= 0.0: escudo_magico = {}

# ---------------------------------------------------------------- apanhar
## Devolve "esquivou", "aparou", "bloqueou" ou "acertou".
func levar_golpe(g: Dictionary) -> String:
	if invulneravel(): return "esquivou"
	var autor: Node = g.get("autor")
	var de: Vector3 = g.origem - global_position
	de.y = 0
	var frente := rad_to_deg((-global_basis.z).angle_to(de)) < 100.0 or de.length() < 0.6
	var esc := Jogo.equipado("escudo")
	if estado == "aparar" and frente and not g.get("inaparavel", false):
		if _t <= JANELA_APARAR + Conquistas.bonus("janela_aparar"):
			# No instante certo: nega o dano e abre o inimigo.
			Som.tocar("aparar")
			Efeitos.estouro(global_position + Vector3.UP * 1.2 - global_basis.z * 0.6, Color("#fff2c0"), 16, 7.0, 0.08)
			Jogo.principal.congelar_impacto(0.11)
			Jogo.principal.tremer(0.2)
			Acoes.vibrar(1.0, 0.14)
			folego = minf(Evolucao.folego_max(), folego + 18.0)
			Conquistas.contar("aparadas")
			_revidar(autor, 1.0)
			if is_instance_valid(autor) and autor.has_method("aparado"): autor.aparado()
			_iframes = 0.3
			return "aparou"
		var seg := 0.5
		if not esc.is_empty() and not FabricaItem.quebrado(esc): seg = clampf(0.6 + float(esc.atributos.defesa) * 0.03, 0.6, 0.95)
		_gastar(float(g.dano) * (1.4 - seg))
		_empurra = -de.normalized() * float(g.get("empurra", 3.0)) * 0.5
		Som.tocar("metal", 0.7, 0.7)
		FabricaItem.gastar(esc, 1.5)
		_revidar(autor, 0.6)
		_tomar(float(g.dano) * (1.0 - seg), {})
		return "bloqueou"
	_empurra = -de.normalized() * float(g.get("empurra", 3.0))
	_revidar(autor, 0.35, true)
	_tomar(float(g.dano), g.get("naturezas", {}))
	relogio_cinto.apanhou()
	if not morto:
		relogio.visible = false
		camera.no_relogio = false
		vestir_ferramenta("")
		_ir("dano", 0.34)
		_iframes = 0.65
	return "acertou"

func _revidar(autor: Variant, k: float, so_armadura := false) -> void:
	if not is_instance_valid(autor) or not autor.has_method("levar_golpe") or autor is Jogador: return
	var nat := {}
	var dano := 0.0
	for e: String in Jogo.d.equipado:
		if so_armadura and e == "arma": continue
		for x: Dictionary in Jogo.equipado(e).get("efeitos", []):
			if x.id == "revida": nat[x.nat] = float(nat.get(x.nat, 0.0)) + float(x.forca) * k * 1.6; dano += 2.0 * k
			elif x.id == "espinhos": dano += float(x.forca) * 9.0 * k
	if not escudo_magico.is_empty(): Materiais.somar_natureza(nat, escudo_magico.naturezas); dano += 1.0
	if dano > 0.0 and autor.global_position.distance_to(global_position) < 5.0:
		autor.levar_golpe({"dano": dano, "naturezas": nat, "origem": global_position, "autor": self, "empurra": 1.0})

func _tomar(d: float, nat: Dictionary) -> void:
	if not escudo_magico.is_empty():
		var seg := minf(d, float(escudo_magico.forca))
		escudo_magico.forca -= seg
		d -= seg
	estados.aplicar_golpe(nat, _resistencias())
	if estados.tem("dormir"):
		estados.tirar("dormir")
		if d > 0.0: call_deferred("adormecer", 1.2)
	var final := d * (1.0 - Evolucao.reducao_dano()) * 100.0 / (100.0 + defesa() * 6.0)
	Evolucao.praticar("resistencia", d)
	Conquistas.contar("dano_sofrido", d)
	for e: String in ["peito", "pes"]:
		var it := Jogo.equipado(e)
		if FabricaItem.gastar(it, d * 0.12): Jogo.avisar("%s se partiu." % it.nome, Color("#ff9a70"))
	if final > 0.0: sofrer(final)

func sofrer(d: float, barulho := true) -> void:
	if morto: return
	Jogo.d.vida = float(Jogo.d.vida) - d
	if barulho:
		Som.tocar("dano")
		Acoes.vibrar(0.8, 0.15)
		Jogo.principal.tremer(0.22)
		Jogo.ui.piscar_dano()
	if Jogo.d.vida <= 0.0:
		Jogo.d.vida = 0.0
		_cair()

func curar(q: float, som := true) -> void:
	Jogo.d.vida = minf(Evolucao.vida_max(), float(Jogo.d.vida) + q)
	if som:
		Som.tocar("cura")
		Efeitos.estouro(global_position + Vector3.UP, Color("#8fe07a"), 12, 2.5, 0.08, -2.0)

func adormecer(t: float) -> void:
	if morto: return
	_ir("dormindo", t)
	Efeitos.fala(self, "z z z", 2.2, t, Color("#d9a7ff"))

func _cair() -> void:
	morto = true
	_ir("caido")
	ver_relogio(false)
	_ir("caido")
	Conquistas.contar("quedas")
	var perde := int(int(Jogo.d.ouro) * 0.1)
	await get_tree().create_timer(2.0).timeout
	Jogo.principal.escurecer(func() -> void:
		Jogo.ganhar_ouro(-perde)
		Jogo.d.vida = Evolucao.vida_max() * 0.6
		estados.ativos.clear()
		morto = false
		_ir("livre")
		global_position = Jogo.mundo.no_chao(Dados.v2(Jogo.mundo.def.nascer), 0.3)
		Jogo.avisar("Alguém te arrastou de volta." + (" A bolsa está %d mais leve." % perde if perde > 0 else "")))

# ---------------------------------------------------------------- relógio, coleta, itens
func ver_relogio(liga: bool) -> void:
	relogio.visible = liga
	camera.no_relogio = liga
	if liga:
		relogio.abrir()
		_ir("relogio")
		Som.tocar("relogio")
		_arma_no.visible = false
	else:
		_arma_no.visible = true
		if estado == "relogio": _ir("livre")

func coletar(n: NoColeta) -> void:
	_no_coleta = n
	_saiu = false
	var d := n.global_position - global_position
	rotation.y = atan2(-d.x, -d.z)
	_ir("coletar", 0.62 if n.def.ferramenta != "" else 0.5)
	vestir_ferramenta(n.def.ferramenta)

func _ferramenta(tipo: String) -> Dictionary:
	var melhor := {}
	for it: Dictionary in Jogo.d.itens:
		if Dados.tipos[it.tipo].get("ferramenta", "") == tipo and not FabricaItem.quebrado(it):
			if melhor.is_empty() or float(it.atributos.dano) > float(melhor.atributos.dano): melhor = it
	return melhor

## Mostra a ferramenta na mão durante a coleta, sem trocar a arma equipada.
func vestir_ferramenta(tipo: String) -> void:
	var it := _ferramenta(tipo) if tipo != "" else {}
	if it.is_empty(): it = Jogo.equipado("arma")
	_arma_malha.mesh = ModeloArma.malha(it) if not it.is_empty() else null
	modelo.animador.empunha = _empunhadura(it)

func _bater_coleta() -> void:
	if not is_instance_valid(_no_coleta): return
	var tipo: String = _no_coleta.def.ferramenta
	if tipo == "":
		_no_coleta.bater("", 5.0)
		return
	_gastar(5.0, 0.4)
	var it := _ferramenta(tipo)
	if it.is_empty(): _no_coleta.bater("", float(Jogo.equipado("arma").get("atributos", {}).get("dano", 3.0)))
	else:
		_no_coleta.bater(tipo, float(it.atributos.dano))
		_gastar_arma(it, 0.8)
	Acoes.vibrar(0.3, 0.06)

func _trocar_arma() -> void:
	var armas: Array = Jogo.d.itens.filter(func(i: Dictionary) -> bool: return Dados.tipos[i.tipo].espaco == "arma")
	if armas.size() < 2 or estado != "livre": return
	var i := 0
	for k in armas.size():
		if int(armas[k].uid) == int(Jogo.d.equipado.get("arma", -1)): i = k + 1
	Jogo.d.equipado["arma"] = armas[i % armas.size()].uid
	_hab = 0
	Jogo.equipamento_mudou.emit()
	Jogo.avisar(armas[i % armas.size()].nome)
	Som.tocar("metal", 1.4, 0.4)

func usar_consumivel(chave: String) -> void:
	if int(Jogo.d.consumiveis.get(chave, 0)) <= 0:
		chave = ""
		for k: String in Jogo.d.consumiveis:
			if k.begins_with("cura"): chave = k
		if chave == "":
			Jogo.avisar("Nenhum frasco à mão.")
			return
	var par := Alquimia.partir(chave)
	var pot := float(par[1])
	Jogo.d.consumiveis[chave] = int(Jogo.d.consumiveis[chave]) - 1
	if Jogo.d.consumiveis[chave] <= 0: Jogo.d.consumiveis.erase(chave)
	match str(Dados.alquimia.resultados[par[0]].uso):
		"cura": curar(14.0 + 14.0 * pot); estados.tirar("envenenar")
		"mana":
			Jogo.d.mana = minf(Evolucao.mana_max(), float(Jogo.d.mana) + 14.0 * pot)
			exaustao = 0.0
			Som.tocar("magia")
		"untar_veneno": untado = {"nat": "veneno", "forca": 0.4 + 0.3 * pot, "golpes": 12}; Jogo.avisar("A lâmina ficou brilhando de roxo.")
		"untar_fogo": untado = {"nat": "fogo", "forca": 0.4 + 0.3 * pot, "golpes": 12}; Jogo.avisar("A lâmina pega fogo sem se consumir.")
		"resistir_gelo": estados.por("resistir_gelo", 60.0 * pot); Som.tocar("cura")
		"resistir_fogo": estados.por("resistir_fogo", 60.0 * pot); Som.tocar("cura")
		"explodir": _jogar_frasco(pot)
		_:
			estados.por("envenenar", 3.0)
			Jogo.avisar("Era só lodo. E agora está no seu estômago.")

func _jogar_frasco(pot: float) -> void:
	_ir("lancar", 0.3)
	var malha := Malha.guardada("frasco", func() -> Mesh: return Malha.new().bola(0.16, 6, 4, Color("#ff5a2a")).pronta())
	var d := mira()
	var p := Projetil.criar(malha, global_position + Vector3.UP * 1.4 + d * 0.5, d * 14.0 + Vector3.UP * 3.0)
	p.gravidade = 14.0
	p.ao_acertar = func(pos: Vector3, _a: Node) -> void:
		Som.em("explode", pos)
		Efeitos.anel(pos, 4.0, Color("#ff8a3a"), 0.3)
		Efeitos.estouro(pos, Color("#ff8a3a"), 26, 9.0, 0.2)
		Jogo.principal.tremer(0.4)
		for a: Node in Jogo.get_tree().get_nodes_in_group("alvo"):
			if a.vivo() and a.global_position.distance_to(pos) < 4.0 + float(a.raio): a.levar_golpe({"dano": 12.0 + 10.0 * pot, "naturezas": {"fogo": 0.5}, "origem": pos, "autor": self, "empurra": 9.0, "pesado": true})

func _travar() -> void:
	if is_instance_valid(alvo_travado): alvo_travado = null
	else:
		alvo_travado = Combate.mais_perto(global_position, camera.frente(), 24.0, 70.0)
	Som.tocar("menu")

# ---------------------------------------------------------------- mundo
func _limites() -> void:
	var p := Vector2(global_position.x, global_position.z)
	var lim := float(Jogo.mundo.tam) * 0.475
	if p.length() > lim:
		p = p.normalized() * lim
		global_position.x = p.x; global_position.z = p.y
	var h: float = Jogo.mundo.altura(p.x, p.y)
	if global_position.y < h - 1.0:
		global_position.y = h + 0.2
		velocity.y = 0.0

func _ambiente(delta: float) -> void:
	_t_perigo -= delta
	if _t_perigo <= 0.0:
		_t_perigo = 0.4
		if not morto and Jogo.mundo.em_perigo(global_position):
			# Mercúrio líquido: bonito e venenoso.
			sofrer(3.0 * (1.0 - clampf(float(_resistencias().get("veneno", 0.0)), 0.0, 0.8)))
			estados.por("envenenar", 2.0, 0.6)
			Efeitos.estouro(global_position, Color("#c9d2dc"), 6, 2.5)
			Caderno.anotar("lugar", "mercurio_liquido", "O rio de prata é lindo e queima a perna. Atravessar só pela estrada, ou por cima.")
	_t_inter -= delta
	if _t_inter <= 0.0:
		_t_inter = 0.1
		interagivel = null
		var melhor := 1e9
		if estado == "livre":
			for n: Node in get_tree().get_nodes_in_group("interagivel"):
				if not n.is_inside_tree(): continue
				var d: Vector3 = n.global_position - global_position
				d.y *= 0.5
				var dist := d.length()
				if dist > n.raio: continue
				var k := dist + rad_to_deg((-global_basis.z).angle_to(d + Vector3.FORWARD * 0.001)) * 0.008
				if k < melhor and n.rotulo() != "":
					melhor = k
					interagivel = n
