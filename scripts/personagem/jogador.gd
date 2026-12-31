class_name Jogador
extends CharacterBody3D
## O aprendiz: movimento, combate, coleta e relógio de vida. Lê AÇÕES (Acoes), nunca botões.

const VEL_ANDAR := 3.6
const GRAVIDADE := 22.0
const CAI_MAIS := 1.45        ## na descida o peso manda
const PASSO_FREIA := 5.0      ## acima disto, soltar o direcional derrapa
const CARGA_NO_PONTO := 0.22  ## logo depois de encher: soltar aqui dá o golpe perfeito
const CARGA_CHEIA := 0.70     ## segundos segurando até o golpe pesado completo
const CARGA_MINIMA := 0.22
const VEL_AGACHADO := 1.8
const TEMPO_DESLIZAR := 0.78

var modelo: ModeloHumano
var camera: CameraJogador
var relogio: RelogioDeBolso
var relogio_cinto: RelogioDeCinto
var luz_de_mao: LuzDeMao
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
var _onda_saiu := false
var _golpe_ar := {}        ## golpe aéreo em curso: a chegada ao chão usa
var _t_contra := 0.0       ## janela aberta por um aparo no instante certo
var _alvo_contra: Node3D
var _pos_rolar := 0.0      ## logo depois do desvio, atacar ainda vira investida
var _esquivou := false
var _ar := 0.0             ## há quanto tempo sem chão
var _troca := 0.0          ## empurrão lateral da câmera com a mira presa
var _corridos := 0.0
var _buffer := ""
var _t_buffer := 0.0
var _dir_rolar := Vector3.FORWARD
var _iframes := 0.0
var _folego_pausa := 0.0
var _empurra := Vector3.ZERO
var _no_coleta: NoColeta
var _voando := false
var _fora := {"d": false, "e": false}      ## mão cuja adaga está voando
var _adagas_fora: int:
	get: return int(_fora.d) + int(_fora.e)
var _arma_no: Node3D
var bracos: BracosDeArma: ## quem põe as mãos no arco, na besta e no escudo
	get: return (modelo.animador as AnimadorClipes).bracos
var _arma_malha: MeshInstance3D
var _luz_arma: StandardMaterial3D
var _comprimento := 0.6    ## do punho até a ponta do que está na mão
var _bolha: MeshInstance3D
var _t_perigo := 0.0
var _metros := 0.0
var _pulo := 0.0           ## antecipação do salto
var _t_inter := 0.0
var _hab := 0
var untado_e := {}         ## o mesmo, na lâmina da mão esquerda
var untado := {}           ## óleo/veneno passado na lâmina: {nat, forca, golpes}
var interagivel: Interagivel
var recurso: NoColeta      ## árvore, veio ou planta na mira
var alvo_perto: Node3D     ## bicho na frente da câmera
var rastro: RastroLamina
var rastro_e: RastroLamina  ## o da mão esquerda: cada lâmina risca com a sua cor
var _pedido := {}
var _carga := 0.0
var corda: CordaDoArco      ## corda viva do arco e da besta
var mirando := 0.0          ## 0 a 1: câmera no ombro e mira na tela, enquanto a corda está puxada
var _segura_carga := ""    ## ação que segura o golpe forte
var espera_amizade := 0.0   ## até poder amigar outro bicho de Vênus
var bicho_amigo: Mob
var _t_coracao := 0.0
var vampiro: Vampiro
var _t_desvio := 0.0       ## pausa entre dois desvios automáticos
var _quem: Node           ## quem bateu por último
var _flutua := 0.0         ## quanto ainda plana neste pulo
var agachado := false      ## anda baixo e quieto: bicho só nota de perto
var _corpo: CollisionShape3D
var _baixo := false
var _t_poder := -1.0       ## há quanto tempo o botão de poder está apertado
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
	_corpo = cs
	modelo = ModeloHumano.new()
	add_child(modelo)
	modelo.montar(Jogo.d.aparencia)
	modelo.animador.chao = func(x: float, z: float) -> float: return Jogo.mundo.altura(x, z)
	modelo.animador.pisou.connect(_pisou)
	_arma_no = Node3D.new()
	modelo.mao_d.add_child(_arma_no)
	_arma_malha = MeshInstance3D.new()
	_arma_no.add_child(_arma_malha)
	relogio_cinto = RelogioDeCinto.new()
	modelo.j.quadril.add_child(relogio_cinto)
	relogio_cinto.position = modelo.refs.cinto_atras
	luz_de_mao = LuzDeMao.new(); modelo.j.quadril.add_child(luz_de_mao)
	rastro = RastroLamina.new()
	add_child(rastro)
	rastro_e = RastroLamina.new()
	add_child(rastro_e)
	camera = CameraJogador.new()
	camera.dono = self
	add_child(camera)
	relogio = RelogioDeBolso.new()
	camera.add_child(relogio)
	vampiro = Vampiro.new()
	vampiro.dono = self
	add_child(vampiro)
	Jogo.equipamento_mudou.connect(vestir)
	vestir()

# ---------------------------------------------------------------- equipamento
var _malha_e: MeshInstance3D      ## segunda arma, na mão esquerda

## A arma que está batendo agora: golpe com "~" é o da mão esquerda.
func _da_vez() -> Dictionary: return Duplas.esquerda() if _mao_e() else Jogo.equipado("arma")
## Golpe em que as duas lâminas cortam juntas.
func _as_duas() -> bool: return bool(_golpe.get("as_duas", false)) and Duplas.ativa()
## O óleo da lâmina: cada mão tem o seu.
func oleo(a: Dictionary) -> Dictionary: return untado_e if Duplas.ativa() and a.get("uid", -1) == Duplas.esquerda().uid else untado
func untar(o: Dictionary) -> void:
	if Duplas.ativa() and int(untado.get("golpes", 0)) > 0 and int(untado_e.get("golpes", 0)) <= 0: untado_e = o
	else: untado = o
func _mao_e() -> bool: return str(_golpe.get("anim", "")).ends_with("~") and Duplas.ativa()

func vestir() -> void:
	var a := Jogo.equipado("arma")
	_por_na_mao(a)
	_malha_e = Duplas.vestir(modelo, _malha_e)
	if not Duplas.ativa(): untado_e = {}
	acumulo = 0
	trajar(modelo, Jogo.equipado("escudo"), Jogo.equipado("peito"), Jogo.equipado("pes"), Jogo.equipado("cabeca"), Jogo.equipado("anel"))
	relogio.vestir(Jogo.equipado("peito"))
	if Vampiro.ativo(): vampiro.nasceu()
	Jogo.d.vida = minf(Jogo.d.vida, Evolucao.vida_max())

## Põe escudo, peitoral, sandália, elmo e colar em qualquer corpo do aprendiz: o do mundo e o da bolsa.
static func trajar(modelo: ModeloHumano, e: Dictionary, p: Dictionary, pes: Dictionary, elmo := {}, colar := {}) -> void:
	for nome: String in ["ante_e", "peito", "pe_e", "pe_d", "cabeca"]:
		for f in modelo.j[nome].get_children():
			if f.has_meta("veste"): f.remove_meta("escudo"); f.queue_free()
	if modelo._esq: 
		for f in modelo._esq.get_children(): if f.has_meta("veste"): f.queue_free()
	if not e.is_empty():
		var mi := MeshInstance3D.new()
		mi.mesh = ModeloArma.malha(e)
		mi.material_override = Equipo._material()
		mi.set_meta("veste", true); mi.set_meta("escudo", true)
		modelo.j.ante_e.add_child(mi)
	guardar_escudo(modelo)
	if not p.is_empty():
		var fam := Equipo.familia(p); var cor := Equipo.cores(p, fam)
		Equipo.vestir(modelo, "peito_" + fam, cor)
		Equipo.vestir(modelo, "ombro_" + (fam if fam != "manto" else "couro"), cor)
	if not pes.is_empty():
		var fam := Equipo.familia(pes)
		var cp := Equipo.cores(pes, fam)
		if Equipo.aberta(pes):
			for l: String in ["e", "d"]: _veste(modelo, sandalia(-1.0 if l == "e" else 1.0, Color(pes.partes.sola.props.cor), Equipo._da(pes, "tiras", "#6b4329")), "pe_" + l)
		else: Equipo.vestir(modelo, "greva_" + fam, cp)
		if FabricaItem.efeito(pes, "voar") > 0:
			for l: String in ["e", "d"]: _veste(modelo, asa_do_pe(-1.0 if l == "e" else 1.0), "pe_" + l)
	var tapa := []
	if not elmo.is_empty(): tapa.append("elmo_metal" if Equipo.familia(elmo) == "metal" else "elmo")
	if not p.is_empty(): tapa.append({"manto": "manto", "metal": "peito_metal"}.get(Equipo.familia(p), "peito"))
	if not pes.is_empty() and not Equipo.aberta(pes): tapa.append("pes_metal" if Equipo.familia(pes) == "metal" else "pes")
	modelo.vestido(tapa)
	if not elmo.is_empty():
		var fam := Equipo.familia(elmo)
		var me := MeshInstance3D.new()
		me.mesh = Equipo.malha("elmo_" + fam, Equipo.cores(elmo, fam)); me.material_override = Equipo._material()
		me.set_meta("veste", true)
		modelo.j.cabeca.add_child(me)
	if colar.get("tipo", "") == "amuleto":
		var mc := Malha.new()
		mc.varia = 0.02
		ModeloArma.colar(mc, colar, 0.034 if not p.is_empty() else 0.0)
		_veste(modelo, mc, "peito")
	# Quem veste o colar do morcego perde a cor.
	var pele := Color(Jogo.d.aparencia.get("pele", "#d8a47c"))
	modelo.material.set_shader_parameter("pele", pele.lerp(Color("#8f8398"), 0.62) if FabricaItem.efeito(colar, "vampirico") > 0.0 else pele)

## Sandália calçada: sola larga e tiras cruzadas no peito do pé e no tornozelo. s = -1 esquerda, 1 direita.
static func sandalia(s: float, cor: Color, tira: Color, t := Transform3D.IDENTITY, m: Malha = null) -> Malha:
	if m == null: m = Malha.new(); m.varia = 0.02
	var em := func(p: Vector3, r := Vector3.ZERO) -> Malha: m.em(p, r); m.t = t * m.t; return m
	em.call(Vector3(0, -0.146, -0.075)).prisma([[-0.018, 0.092, 0.180, 0.055], [0.022, 0.097, 0.186, 0.058]], cor)
	em.call(Vector3(0, -0.085, -0.165), Vector3(-8, 0, 0)).prisma([[-0.05, 0.090, 0.024, 0.010], [0.022, 0.078, 0.024, 0.014]], tira)
	em.call(Vector3(0, -0.062, -0.085), Vector3(-14, 0, 0)).prisma([[-0.07, 0.092, 0.024, 0.010], [0.045, 0.078, 0.024, 0.016]], tira)
	em.call(Vector3(0, 0.075, 0.0)).prisma([[-0.024, 0.082, 0.092, 0.030], [0.024, 0.084, 0.094, 0.030]], tira)
	em.call(Vector3(0, -0.02, 0.078), Vector3(6, 0, 0)).prisma([[-0.10, 0.030, 0.014, 0.006], [0.08, 0.026, 0.014, 0.006]], tira)
	return m

static func asa_do_pe(s: float) -> Malha:
	var m := Malha.new(); m.varia = 0.02
	_penas(m, s)
	return m

static func _penas(m: Malha, s: float) -> void:
	m.em(Vector3(0.100 * s, 0.075, 0.0), Vector3(0, 0, -90 * s)).cilindro(0.032, 0.026, 0.016, 8, Color("#d8a83a"))
	for i in 4:   # penas em leque, da maior para a menor
		m.em(Vector3(0.116 * s, 0.085 - i * 0.012, 0.012 + i * 0.012), Vector3(20 + i * 17, 0, -13 * s)).prisma([[0.0, 0.007, 0.018, 0.005], [0.12 - i * 0.012, 0.008, 0.036, 0.006], [0.24 - i * 0.034, 0.004, 0.006, 0.002]], Color("#fff6e4").darkened(0.05 * i))

static func _empunhadura(a: Dictionary) -> String:
	if a.is_empty(): return ""
	match str(a.tipo):
		"martelo", "machado", "picareta": return "martelo"
		"lanca", "cajado": return "haste"
		"arco", "besta": return "arco"
	return "lamina"

func _pisou(_lado: String) -> void:
	if not is_on_floor() or estado != "livre": return
	Som.tocar(piso(), 1.0, 0.55 if agachado else 0.85)
	if Vector2(velocity.x, velocity.z).length() > 5.5: Efeitos.estouro(global_position, Color(Jogo.mundo.def.chao[1]).lightened(0.2), 3, 1.4, 0.09)

## De que é feito o chão sob o pé: decide o som do passo.
func piso() -> String:
	if imerso > 0.04: return "passo_agua"
	if Jogo.mundo.sala: return "passo_madeira"
	if Ambiente.na_caverna > 0.0: return "passo_pedra"
	var p: Vector3 = Jogo.mundo.daqui(global_position)
	if p.y > Jogo.mundo.altura(p.x, p.z) + 0.25: return "passo_madeira" if Jogo.mundo.id == "gaia" else "passo_pedra"      # em cima de telhado, ponte ou degrau
	if Jogo.mundo._na_estrada(Vector2(p.x, p.z)): return "passo_grama" if Jogo.mundo.id == "gaia" else "passo_pedra"
	return "passo_pedra" if Jogo.mundo.id == "mercurio" else "passo_grama"

static func _veste(modelo: ModeloHumano, m: Malha, junta: String) -> void:
	var mi := m.no(modelo.j[junta])
	mi.set_meta("veste", true)

func defesa() -> float:
	var s := 0.0
	for e: String in ["peito", "pes", "cabeca", "anel"]:
		var it := Jogo.equipado(e)
		if not it.is_empty() and not FabricaItem.quebrado(it): s += float(it.atributos.defesa)
	return s

func _efeito(id: String) -> float:
	var s := 0.0
	for e: String in Jogo.d.equipado: s += FabricaItem.efeito(Jogo.equipado(e), id)
	return s

## Preso na teia: qualquer botão de ação rasga um pedaço. O corpo não sai do lugar até soltar.
var _teia: Node3D
var _folga_teia := 0      ## quem acabou de se soltar não gruda de novo na hora
func _ver_teia() -> void:
	var presa := estados.tem("teia") and not morto
	if presa and _teia == null:
		_teia = Espinho.laco() if estados.tem("espinho") else Teia.casulo(); add_child(_teia)
		if estado in ["rolar", "deslizar"]: _ir("livre")
		Som.tocar("vento", 0.6, 0.8)
		if estados.tem("espinho"): Jogo.avisar("Preso na roseira! Aperte os botões de ação para rasgar.", Color("#ff9ab0"))
		elif not Jogo.d.marcas.has("dica_teia"): Jogo.d.marcas.dica_teia = 1; Jogo.avisar("Preso na teia! Aperte os botões de ação para rasgar.", Color("#e8e0ff"))
	elif not presa and _teia: _teia.queue_free(); _teia = null; _folga_teia = Time.get_ticks_msec() + 2500
	if not presa: return
	if _t_buffer > 0.0 and _buffer in ["pular", "desviar", "atacar", "atacar_forte"]:
		_buffer = ""; estados.ativos.teia.tempo -= 0.5
		_teia.rotation.y += 0.7; _teia.scale *= 0.93
		Efeitos.estouro(global_position + Vector3.UP, Color("#efeaff"), 6, 3.0, 0.05, 3.0); Som.tocar("corte", 1.6, 0.5); Acoes.vibrar(0.3, 0.05)

func _resistencias() -> Dictionary:
	var r := {}
	for e: String in Jogo.d.equipado:
		for x: Dictionary in Jogo.equipado(e).get("efeitos", []):
			if x.id == "resiste": r[x.nat] = float(r.get(x.nat, 0.0)) + float(x.forca) * 0.6
	for n: String in ["fogo", "gelo"]:
		if estados.tem("resistir_" + n): r[n] = float(r.get(n, 0.0)) + 0.7
	return r

## Quanto da vista dos bichos este passo gasta: agachado some, devagar passa quase batido.
func discreto() -> float: return 0.38 if agachado else 0.6 if velocity.length() < 2.0 else 1.0

## Encolhe a cápsula junto com o corpo. Só levanta se couber de pé.
func _abaixar(quer: bool) -> void:
	if quer == _baixo: return
	if not quer and test_move(global_transform, Vector3.UP * 0.55):
		if estado == "livre": agachado = true
		return
	_baixo = quer
	(_corpo.shape as CapsuleShape3D).height = 1.05 if quer else 1.6
	_corpo.position.y = 0.525 if quer else 0.8

func _agachar(dir: Vector3) -> void:
	if agachado: agachado = false; return
	if Vector2(velocity.x, velocity.z).length() > 4.6 and dir.length() > 0.3: _deslizar(dir); return
	agachado = true
	Som.tocar(piso(), 0.8, 0.7)

func _deslizar(dir: Vector3) -> void:
	if folego < 8.0: Som.tocar("nao", 0.7, 0.5); return
	_dir_rolar = dir.normalized()
	rotation.y = atan2(-_dir_rolar.x, -_dir_rolar.z)
	_gastar(14.0 * ArmaViva.folego(Jogo.equipado("arma")))
	_iframes = maxf(_iframes, 0.22)
	_ir("deslizar", TEMPO_DESLIZAR)
	Som.tocar("deslizar")
	Evolucao.praticar("desvio", 0.4)
	_poeira(8, 3.4)

func invulneravel() -> bool:
	return _iframes > 0.0 or congelado or morto

## Direção de mira: alvo travado, alvo perto da frente, ou para onde a câmera olha.
func mira() -> Vector3:
	var d := _mira()
	if not estados.tem("zonzo"): return d
	var t := Time.get_ticks_msec() * 0.001       # a mira treme em volta do alvo, até uns 5 graus
	return d.rotated(Vector3.UP, 0.085 * sin(t * 9.0) + 0.03 * sin(t * 23.0)).normalized()

func _mira() -> Vector3:
	var f := camera.frente()
	if mirando > 0.25 and not is_instance_valid(alvo_travado): return _mira_livre()
	var a: Node3D = alvo_travado if is_instance_valid(alvo_travado) else Combate.mais_perto(global_position, f, 28.0, 26.0)
	if a:
		var d := a.global_position + Vector3.UP * minf(float(a.altura) * 0.5, 0.8) - (global_position + Vector3.UP * 1.2)
		if a is CabecaSerpente: d = a.global_position - (global_position + Vector3.UP * 1.2)
		return d.normalized()
	return f

## Corda puxada: a flecha vai para onde o meio da tela aponta, com um empurrão leve para o bicho que estiver ali.
func _mira_livre() -> Vector3:
	var de := camera.cam.global_position; var d := -camera.cam.global_basis.z
	var melhor := cos(deg_to_rad(5.0)); var alvo: Node3D = null
	for a: Node3D in get_tree().get_nodes_in_group("alvo"):
		if not a.vivo(): continue
		var v := a.global_position + Vector3.UP * minf(float(a.altura) * 0.5, 0.9) - de
		if v.length() < 60.0 and v.normalized().dot(d) > melhor: melhor = v.normalized().dot(d); alvo = a
	var boca := _arma_no.global_position if de_longe() else global_position + Vector3.UP * 1.35
	if alvo: return (alvo.global_position + Vector3.UP * minf(float(alvo.altura) * 0.5, 0.9) - boca).normalized()
	var q := PhysicsRayQueryParameters3D.create(de + d * 3.0, de + d * 60.0, 1); q.exclude = [get_rid()]
	var b := get_world_3d().direct_space_state.intersect_ray(q)
	return ((b.position if not b.is_empty() else de + d * 45.0) - boca).normalized()

func de_longe() -> bool: return Jogo.equipado("arma").get("tipo", "") in ["arco", "besta"]

## Tensão da corda no quadro: sobe com a carga, cai no tiro; a besta se rearma no fim do golpe.
func _esticar_corda(delta: float) -> void:
	var a := Jogo.equipado("arma")
	var puxa: bool = estado == "carregar" and de_longe()
	var atira: bool = estado == "golpe" and de_longe()
	mirando = move_toward(mirando, 1.0 if puxa or estado == "mirar" or atira and mirando > 0.3 and (_t < 0.35 or Input.is_action_pressed("aparar")) else 0.0, delta * (5.0 if puxa or estado == "mirar" else 3.0))
	var b := bracos
	b.quer_mirar = puxa or atira or estado == "mirar"
	if b.quer_mirar: b.angulo = lerp_angle(b.angulo, clampf(asin(clampf(mira().y, -1.0, 1.0)), -0.9, 1.0), 1.0 - exp(-16.0 * delta))
	b.recarga = 0.0
	if corda == null or not corda.visible: return
	if a.get("tipo", "") == "arco":
		if puxa: corda.tensao = lerpf(corda.tensao, 0.30 + 0.70 * clampf(_carga / CARGA_CHEIA, 0.0, 1.0), 1.0 - exp(-14.0 * delta))
		elif atira and not _saiu: corda.tensao = lerpf(corda.tensao, 0.85, 1.0 - exp(-16.0 * delta))
		elif corda.tensao > 0.0: corda.tensao = 0.0
		corda.armada = b.quer_mirar and b.mira > 0.35 and b.solta < 0.25
	elif atira and _saiu:
		var p := clampf(_t * _vel_ataque() / float(_golpe.dur), 0.0, 1.0)
		corda.tensao = smoothstep(0.52, 0.80, p)
		b.recarga = clampf((p - 0.30) / 0.68, 0.0, 1.0)
		if p > 0.86 and not corda.armada and not _flecha().is_empty(): corda.armada = true; Som.tocar("metal", 1.7, 0.4)
	elif estado != "golpe": corda.tensao = 1.0; corda.armada = not _flecha().is_empty()
	b.tensao = corda.tensao; b.corda_y = corda.nock_y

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
	_t_contra -= delta
	_pos_rolar -= delta
	espera_amizade -= delta
	_t_desvio -= delta
	_t_coracao -= delta
	_ar = 0.0 if is_on_floor() else _ar + delta
	exaustao = maxf(0.0, exaustao - float(Dados.magia.limites.exaustao_queda) * delta)
	var fmax := Evolucao.folego_max()
	if _folego_pausa <= 0.0 and not _voando: folego = minf(fmax, folego + 34.0 * delta)
	Jogo.d.mana = minf(Evolucao.mana_max(), float(Jogo.d.mana) + float(Dados.magia.limites.mana_regen) * delta)
	var dc := estados.passar(delta)
	if dc > 0.0 and not congelado: sofrer(dc, false)
	_passar_escudo(delta)
	if not congelado: vampiro.passar(delta)
	if congelado:
		velocity.x = 0; velocity.z = 0
		if estado == "nadar": velocity.y = 0.0
		elif not is_on_floor(): velocity.y -= GRAVIDADE * delta
		move_and_slide()
		if estado != "caido": modelo.animar("parado", 0, delta)
		return
	if not morto and estado != "dormindo": _ler_acoes(); _atender()
	_reparar(delta)
	_ver_teia()
	var dir := _direcao()
	var vel_alvo := Vector3.ZERO
	var anim := "parado"
	var prog := clampf(_t / maxf(_dur, 0.001), 0.0, 1.0)
	var nome_golpe := ""
	var agil := 1.0
	var acel := 30.0 if is_on_floor() else Evolucao.controle_ar()
	_ver_agua()
	for e: String in ["peito", "pes", "cabeca"]:
		agil *= float(Jogo.equipado(e).get("atributos", {}).get("agilidade", 1.0))
	agil *= estados.lentidao() * vampiro.vel() * (1.0 - 0.42 * clampf(imerso, 0.0, 1.0))
	match estado:
		"livre":
			if dir.length() < 0.3 or folego <= 1.0: Acoes.parar_corrida()
			var correndo := Acoes.correndo() and folego > 1.0 and dir.length() > 0.3
			if correndo: agachado = false
			var v := (Evolucao.vel_correr() if correndo else VEL_AGACHADO if agachado else VEL_ANDAR) * agil
			vel_alvo = dir * v
			if correndo and is_on_floor():
				_gastar(Evolucao.gasto_correr() * delta, 0.3)
				_corridos += delta
				if _corridos > 0.5: _corridos = 0.0; Evolucao.praticar("corrida", 3.0)
			var anda := Vector3(velocity.x, 0, velocity.z)
			if is_on_floor() and _pulo <= 0.0 and anda.length() > PASSO_FREIA and (dir.length() < 0.15 or anda.normalized().dot(dir.normalized()) < -0.45): _frear(dir.length() >= 0.15)
			if dir.length() > 0.1: _virar(dir, delta, 12.0)
			elif is_instance_valid(alvo_travado): _virar(alvo_travado.global_position - global_position, delta, 10.0)
			anim = "agachado" if agachado else "andar" if Vector2(velocity.x, velocity.z).length() > 0.4 else "parado"
			_agir()
		"nadar":
			anim = "nadar"
			vel_alvo = _nadar(dir, delta)
			acel = 7.5
		"deslizar":
			# Joga as pernas na frente: sai no embalo da corrida, raspa o chão e levanta andando.
			anim = "deslizar"
			vel_alvo = _dir_rolar * lerpf(Evolucao.vel_correr() * 1.28, 2.6, prog * prog) * agil
			if fmod(_t, 0.09) < delta and prog < 0.75: _poeira(3, 2.2)
			if _t > 0.14 and _t_buffer > 0.0 and _buffer in ["atacar", "atacar_forte"]: _investir(_buffer == "atacar_forte")
			elif _t > 0.22 and _t_buffer > 0.0 and _buffer in ["pular", "desviar"]: _ir("livre"); _agir()
			elif _t >= _dur:
				_ir("livre")
				agachado = Input.is_action_pressed("agachar")
		"freio":
			# Derrapa um passo: o corpo senta para trás, levanta poeira e só então para ou vira.
			anim = "freio"
			acel = 25.0
			if dir.length() > 0.15 and prog > 0.35: _virar(dir, delta, 16.0)
			if _t_buffer > 0.0 and _buffer != "": _ir("livre"); _agir()
			elif _t >= _dur or dir.length() > 0.15 and Vector2(velocity.x, velocity.z).length() < 1.5: _ir("livre")
		"pouso":
			anim = "pouso"
			vel_alvo = dir * 1.6
			if _t_buffer > 0.0 and _buffer != "": _ir("livre"); _agir()
			elif _t >= _dur or dir.length() > 0.3 and prog > 0.35: _ir("livre")
		"aereo":
			# Segura um instante no alto e despenca com a arma. A chegada é que machuca de verdade.
			anim = "golpe"
			nome_golpe = _golpe.anim
			modelo.animador.janela = Vector2(1.0, 2.0) / 3.0
			var sobe := float(_golpe.ativo[0])
			prog = _t / sobe / 3.0 if _t < sobe else minf(1.0, 1.0 / 3.0 + (_t - sobe) / 0.5)
			vel_alvo = dir * 3.0 * agil
			_virar(_dir_golpe(dir), delta, 8.0)
			if _t < sobe:
				velocity.y = maxf(velocity.y, 1.2) if _pesado else maxf(velocity.y, 0.0)
				# Continuar segurando transforma o corte em mergulho.
				if not _pesado and _t > 0.10 and Input.is_action_pressed("atacar") and _t + delta >= sobe: _aereo(true)
			else:
				if not _saiu: velocity.y = -20.0 if _pesado else -13.0
				_acertar(_golpe)
			if _t > 2.4: _ir("livre")
		"cravar":
			anim = "cravar"
			if prog > 0.45 and _t_buffer > 0.0 and _buffer != "": _ir("livre"); _agir()
			elif _t >= _dur: _ir("livre")
		"golpe":
			var g := _golpe
			var vm := _vel_ataque()
			prog = clampf(_t * vm / float(g.dur), 0.0, 1.0)
			nome_golpe = g.anim
			modelo.animador.janela = Vector2(float(g.ativo[0]), float(g.ativo[1])) / float(g.dur)
			anim = "golpe"
			var a0 := float(g.ativo[0]); var a1 := float(g.ativo[1])
			var tt := _t * vm
			if tt < a0: _virar(mira() if g.get("projetil", false) else _dir_golpe(dir), delta, 14.0)
			# Quem anda é o clipe: o pé que pisa no golpe é o pé que leva o corpo.
			if modelo.animador.passo >= 0.0: vel_alvo = -global_basis.z * clampf(modelo.animador.passo / delta, 0.0, 17.0)
			elif tt > a0 * 0.6 and tt < a1: vel_alvo = -global_basis.z * float(g.avanco)
			vel_alvo = _ate_o_alvo(vel_alvo, delta)
			if tt >= a0 and tt <= a1: _acertar(g)
			if tt > a1 and g.has("onda") and not _onda_saiu: _onda_saiu = true; _onda_no_chao(ponta_arma(), float(g.onda), 0.45)
			# Janela de encadear: depois do golpe ativo, atacar/rolar/aparar cancelam o resto.
			if tt > a1 + 0.02 and not _pesado and _buffer == "" and Input.is_action_pressed("atacar"): _carregar("atacar")
			elif tt > a1 + 0.04:
				if _buffer in ["atacar", "atacar_forte"] and _t_buffer > 0.0:
					var forte := _buffer == "atacar_forte"
					_buffer = ""
					if forte: _carregar("atacar_forte")
					else: _atacar(false)
				elif _buffer in ["desviar", "aparar"] and _t_buffer > 0.0:
					_ir("livre"); _agir()
			if tt >= float(g.dur) and estado == "golpe":
				_t_combo = 0.55
				_ir("mirar" if de_longe() and Input.is_action_pressed("aparar") else "livre")
		"carregar":
			# Prepara o golpe pesado: anda devagar, a arma sobe, o som também.
			anim = "golpe"
			var antes := _carga
			_carga += delta
			vel_alvo = dir * 1.7 * agil
			_virar(mira() if de_longe() else _dir_golpe(dir), delta, 9.0)
			nome_golpe = _golpe.anim
			modelo.animador.janela = Vector2(float(_golpe.ativo[0]), float(_golpe.ativo[1])) / float(_golpe.dur)
			prog = modelo.animador.janela.x * (0.94 * (1.0 - exp(-_carga * 7.0)) + 0.012 * sin(_t * 46.0) * minf(_carga, 1.0))
			_brilhar(clampf(_carga / CARGA_CHEIA, 0.0, 1.0))
			if antes < CARGA_CHEIA and _carga >= CARGA_CHEIA:
				Som.tocar("carga_cheia")
				Acoes.vibrar(0.5, 0.06)
				Efeitos.clarao(ponta_arma(), RastroLamina.cores_de(Jogo.equipado("arma"), untado)[0], 0.16 if de_longe() else 0.45 if Jogo.equipado("arma").get("tipo", "") == "bumerangue" else 1.3, 0.14 if de_longe() else 0.25)
			if _buffer in ["desviar", "aparar", "pular"] and _t_buffer > 0.0: _soltar_carga(); _ir("livre"); _agir()
			elif not Input.is_action_pressed(_segura_carga) and _carga >= CARGA_MINIMA: _descarregar()
		"mirar":
			# Arma erguida sem gastar fôlego: câmera no ombro, anda devagar em volta e atira quando quiser.
			anim = "andar" if Vector2(velocity.x, velocity.z).length() > 0.4 else "parado"
			vel_alvo = dir * 1.9 * agil
			_virar(mira(), delta, 12.0)
			if _t_buffer > 0.0 and _buffer in ["atacar", "atacar_forte"]: _buffer = ""; _carregar("atacar")
			elif _t_buffer > 0.0 and _buffer in ["desviar", "pular"]: _ir("livre"); _agir()
			elif not Input.is_action_pressed("aparar") or not de_longe(): _ir("livre")
		"rolar":
			anim = "rolar"
			vel_alvo = _dir_rolar * clampf(modelo.animador.passo / delta, 0.0, 14.0) * 1.15 * agil * Evolucao.dist_rolar()
			if _t > 0.12 and _t_buffer > 0.0 and _buffer in ["atacar", "atacar_forte"]: _investir(_buffer == "atacar_forte")
			elif _t >= _dur:
				_pos_rolar = 0.16
				_ir("livre")
		"aparar":
			anim = "aparar"
			vel_alvo = dir * 1.4
			if is_instance_valid(alvo_travado): _virar(alvo_travado.global_position - global_position, delta, 12.0)
			if (not Input.is_action_pressed("aparar") and _t > 0.32) or folego <= 0.0: _ir("livre")
			elif _consome("desviar"): _rolar(dir)
			elif _t_contra > 0.0 and _consome("atacar"): _contra_atacar()
		"dano":
			anim = "dano"
			if _t >= _dur: _ir("livre")
		"derrubado":
			# Golpe pesado joga longe; no chão ninguém bate de novo, e dá para sair rolando.
			anim = "derrubado"
			_iframes = maxf(_iframes, 0.15)
			var voa: float = modelo.animador.passo
			if voa > -0.9: vel_alvo = -global_basis.z * clampf(voa / delta, -9.0, 0.0) * 0.85
			if _t > 0.95 and _consome("desviar"): _rolar(dir)
			elif _t >= _dur: _ir("livre")
		"coletar":
			anim = "coletar" if _no_coleta and _no_coleta.def.ferramenta != "" else "pegar"
			prog = clampf(_t / _dur, 0, 1)
			if not _saiu and prog > 0.55:
				_saiu = true
				_bater_coleta()
			if _buffer == "desviar" and _t_buffer > 0: _ir("livre"); _agir()
			elif _t >= _dur:
				if is_instance_valid(_no_coleta) and _no_coleta.vivo() and (Input.is_action_pressed("interagir") or Input.is_action_pressed("atacar")) or _buffer in ["interagir", "atacar"] and _t_buffer > 0.0 and is_instance_valid(_no_coleta) and _no_coleta.vivo(): _buffer = ""; coletar(_no_coleta)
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
		"morcego":
			# Pular sobe, aparar desce; atacar despenca com a arma; a habilidade volta ao chão.
			vel_alvo = dir * 10.5
			acel = 26.0
			if dir.length() > 0.1: _virar(dir, delta, 7.0)
			vampiro.bater_asas(delta, v2_de(velocity))
			if _consome("habilidade") or vampiro.voando <= 0.002 or is_on_floor() and _t > 0.6: _ir("livre")
			elif (_buffer == "atacar" or _buffer == "atacar_forte") and _t_buffer > 0.0: vampiro.pousar(); _ir("livre"); _agir()
		"beber":
			anim = "aparar"
			if not _saiu and prog > 0.4: _saiu = true; vampiro.gole()
			if _t >= _dur: vampiro.bebeu(); _ir("livre")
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
	elif estado == "morcego":
		var teto: float = global_position.y - Jogo.mundo.altura(global_position.x, global_position.z)
		var sobe := 5.5 if Input.is_action_pressed("pular") and teto < 13.0 else -6.0 if Input.is_action_pressed("aparar") or teto > 13.5 else 0.0
		velocity.y = move_toward(velocity.y, sobe, 26.0 * delta)
	elif estado == "nadar": pass          # quem decide é o empuxo, em _nadar()
	elif estado == "coletar" and imerso > 1.0: velocity.y = 0.0
	elif not is_on_floor():
		# Soltar o pulo cedo dá um salto curto; cair é mais rápido que subir.
		var pesa := CAI_MAIS if velocity.y < 0.0 or velocity.y > 3.0 and not Input.is_action_pressed("pular") and forca_voo <= 0.0 else 1.0
		velocity.y -= GRAVIDADE * pesa * delta
		# Vampiro de noite: segurar o pulo na descida segura o corpo no ar um instante.
		if _flutua > 0.0 and velocity.y < -1.4 and estado == "livre" and Input.is_action_pressed("pular"):
			_flutua -= delta
			velocity.y = -1.4
			if randf() < delta * 14.0: Efeitos.estouro(global_position + Vector3.UP * 0.2, Color("#5a1a34"), 2, 0.8, 0.10, -1.0)
		if estado == "livre": anim = "ar"
	else: _flutua = 1.3 if Vampiro.forte() else 0.0
	if _pulo > 0.0:
		_pulo -= delta
		anim = "pular"
		if _pulo <= 0.0 and is_on_floor():
			velocity.y = Evolucao.forca_pulo()
			Som.tocar("pulo")
			Evolucao.praticar("salto")
			Conquistas.contar("saltos")
			_poeira(5, 2.4)
	if agachado and (estado != "livre" or not is_on_floor() or _pulo > 0.0): agachado = false
	_abaixar(agachado or estado == "deslizar")
	if estado in ["rolar", "golpe", "derrubado", "deslizar"]: acel = 160.0
	vel_alvo += _empurra
	velocity.x = move_toward(velocity.x, vel_alvo.x, acel * delta)
	velocity.z = move_toward(velocity.z, vel_alvo.z, acel * delta)
	_empurra = _empurra.move_toward(Vector3.ZERO, 30.0 * delta)
	var no_ar := not is_on_floor()
	var vy := velocity.y
	move_and_slide()
	if no_ar and is_on_floor():
		if estado == "aereo" and _t >= float(_golpe.ativo[0]): _cravar()
		else:
			modelo.animador.impacto(clampf(-vy * 0.55, 0.0, 6.0))
			if vy < -6.0 and imerso < 0.4:
				Som.tocar("queda", 1.0, clampf(-vy / 14.0, 0.5, 1.2)); Som.tocar(piso(), 0.85)
				_poeira(7, 2.6)
				modelo.animador.peso_pouso = clampf((-vy - 5.0) / 10.0, 0.0, 1.0)
				if estado == "livre" and (dir.length() < 0.3 or vy < -14.0): _ir("pouso", 0.20 + 0.18 * modelo.animador.peso_pouso)
	_limites()
	var v2 := Vector2(velocity.x, velocity.z).length()
	if is_on_floor() and v2 > 1.0 and estado in ["livre", "freio"]:
		_metros += v2 * delta
		if _metros > 2.3:
			_metros = 0.0
			Conquistas.contar("metros", 2.3)
	modelo.animador.vy = velocity.y
	modelo.animador.forte = _pesado
	if estado in ["golpe", "aereo", "carregar", "aparar", "dano", "derrubado"] or is_instance_valid(alvo_travado) or is_instance_valid(alvo_perto): modelo.animador.alerta = 2.5
	modelo.animar(anim, v2, delta, prog, nome_golpe)
	_esticar_corda(delta)
	var corta: bool = estado == "golpe" and not _golpe.get("projetil", false) and _t * _vel_ataque() > float(_golpe.ativo[0]) - 0.05 and _t * _vel_ataque() < float(_golpe.ativo[1]) + 0.03
	corta = corta or estado == "aereo" and _t > float(_golpe.ativo[0]) * 0.8
	corta = corta or estado == "coletar" and prog > 0.36 and prog < 0.58 and _no_coleta and _no_coleta.def.ferramenta != ""
	var so_e := _mao_e() and estado == "golpe"
	rastro.passar(delta, corta and not so_e, ponta_arma(), ponta_arma(0.42))
	rastro_e.passar(delta, corta and (so_e or (_as_duas() and estado in ["golpe", "aereo"])), ponta_esquerda(), ponta_esquerda(0.42))
	_t_pega = maxf(0.0, _t_pega - delta)
	_arma_malha.visible = not _fora.d and not _arma_no_ar
	if is_instance_valid(_malha_e): _malha_e.visible = _malha_e.mesh != null and not _fora.e and not estado in ["coletar", "pegar", "relogio"]
	_ambiente(delta)

static func v2_de(v: Vector3) -> float: return Vector2(v.x, v.z).length()

func _direcao() -> Vector3:
	var v := Acoes.direcao()
	if morto or estado == "dormindo": return Vector3.ZERO
	# Cabeça de cogumelo: o passo sai um pouco torto, ora para um lado, ora para o outro.
	var zonzo: float = Jogo.ui.tela.sonhando() * 0.24 * sin(Time.get_ticks_msec() * 0.0011)
	if estados.tem("zonzo"): v = -v
	if estados.tem("enamorado"): zonzo += 0.5 * sin(Time.get_ticks_msec() * 0.0036)
	return (Vector3(v.x, 0, v.y)).rotated(Vector3.UP, camera.rumo() + zonzo).limit_length(1.0)

## Perfume e esporo: entram uma vez, duram pouco e dão um respiro antes de poder pegar de novo.
const RESPIRO := 5000
var _folga_tonto := 0
func entontecer(nat: Dictionary) -> void:
	var t := Time.get_ticks_msec()
	if t < _folga_tonto or morto or invulneravel(): return
	estados.aplicar_golpe(nat, _resistencias())
	var qual := "zonzo" if nat.has("cogumelo") else "enamorado"
	if not estados.tem(qual): return
	_folga_tonto = t + int(float(estados.ativos[qual].tempo) * 1000.0) + RESPIRO
	Efeitos.fala(self, "Zonzo: tudo ao contrário" if qual == "zonzo" else "Enamorado: passo pesado", 2.3, 1.8, Color("#c9a0ff") if qual == "zonzo" else Color("#ff9ab8"))
	Som.tocar("sono" if qual == "zonzo" else "rosa", 1.1, 0.8)

## O golpe para na frente do bicho em vez de atravessá-lo.
func _ate_o_alvo(v: Vector3, delta: float) -> Vector3:
	if v.length_squared() < 0.01: return v
	var a := Combate.mais_perto(global_position, v, 4.5, 50.0)
	if a == null or absf(a.global_position.y - global_position.y) > 1.5: return v
	var d := Vector2(a.global_position.x - global_position.x, a.global_position.z - global_position.z).length()
	return v.limit_length(maxf(0.0, (d - float(a.raio) * 0.8 - 0.42) / delta))

func _virar(d: Vector3, delta: float, k: float) -> void:
	if Vector2(d.x, d.z).length() > 0.01: rotation.y = lerp_angle(rotation.y, atan2(-d.x, -d.z), 1.0 - exp(-k * delta))


func _ler_acoes() -> void:
	for a: String in ["pular", "desviar", "atacar", "atacar_forte", "aparar", "interagir", "ver_vida", "agachar"]:
		if Input.is_action_just_pressed(a): _guardar(a)
	_ler_poder()
	if Input.is_action_just_pressed("travar_mira"): _travar()
	if is_instance_valid(alvo_travado) and (not alvo_travado.vivo() or alvo_travado.global_position.distance_to(global_position) > 32.0):
		# Caiu? A mira passa para o mais perto que ainda está de pé.
		alvo_travado = Combate.mais_perto(global_position, camera.frente(), 11.0, 100.0)

## Um poder só sai na hora. Com dois ou mais, toque curto usa e segurar passa para o próximo.
func _ler_poder() -> void:
	if Input.is_action_just_pressed("habilidade"):
		if habilidades().size() < 2 or estado == "morcego": _guardar("habilidade")
		else: _t_poder = 0.0
	elif _t_poder >= 0.0:
		_t_poder += get_physics_process_delta_time()
		if not Input.is_action_pressed("habilidade"): _guardar("habilidade"); _t_poder = -1.0
		elif _t_poder > 0.38: _trocar_habilidade(); _t_poder = -1.0; Acoes.vibrar(0.2, 0.03)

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
		"atacar", "atacar_forte" when _pulo > 0.0 or not chao and _ar < 0.09: pass      # espera sair do chão
		"atacar", "atacar_forte" when not chao and _de_perto(): _aereo(_buffer == "atacar_forte"); _buffer = ""
		"atacar" when chao and _t_contra > 0.0: _buffer = ""; _contra_atacar()
		"atacar" when chao and _pos_rolar > 0.0 and _de_perto(): _buffer = ""; _investir(false)
		"atacar":
			_buffer = ""
			# Com um tronco ou veio na mira e nenhum bicho por perto, bater é trabalhar.
			if chao and is_instance_valid(recurso) and recurso.def.ferramenta != "" and recurso.inter == interagivel and not is_instance_valid(alvo_travado) and Combate.mais_perto(global_position, -global_basis.z, 5.0, 100.0) == null: coletar(recurso)
			else: _atacar(false)
		"atacar_forte": _buffer = ""; _carregar("atacar_forte")
		"aparar":
			_buffer = ""
			_ir("mirar" if de_longe() else "aparar")
		"interagir":
			if interagivel and chao: _buffer = ""; interagivel.usar()
		"habilidade": _buffer = ""; _habilidade()
		"ver_vida":
			if chao: _buffer = ""; ver_relogio(true)
		"agachar":
			if chao: _buffer = ""; _agachar(_direcao())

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
	_gastar(22.0 * ArmaViva.folego(Jogo.equipado("arma")))
	_iframes = 0.36
	_esquivou = false
	_ir("rolar", Evolucao.tempo_rolar())
	Som.tocar("rolar")
	Evolucao.praticar("desvio", 0.5)
	_poeira(6, 3.0)

func _poeira(n: int, vel: float) -> void:
	Efeitos.estouro(global_position + Vector3.UP * 0.06, Color(Jogo.mundo.def.chao[1]).lerp(Color("#8a7458"), 0.7), n, vel, 0.1, 3.0)

func _frear(vira: bool) -> void:
	_ir("freio", 0.20 if vira else 0.30)
	Som.tocar(piso(), 0.7, 1.2)
	Efeitos.estouro(global_position + velocity * 0.05, Color(Jogo.mundo.def.chao[1]).lightened(0.2), 8, 2.8, 0.1, 3.0)

## Arma que se bate com ela na mão. Arco e besta atiram em qualquer situação.
func _de_perto() -> bool: return not Combate.golpes_da_arma(Jogo.equipado("arma")).leves[0].get("projetil", false)

# ---- golpes de situação: no ar, saindo do desvio, depois do aparo
func _abrir_golpe(g: Dictionary, forte: bool, custo: float) -> bool:
	custo *= ArmaViva.folego(Jogo.equipado("arma"))
	if folego < custo * 0.5 or _adagas_fora >= 1:
		Som.tocar("nao", 0.7, 0.5)
		return false
	_golpe = g.duplicate()
	_pesado = forte
	_ja = []; _ja_e = []
	_saiu = false
	_onda_saiu = false
	_combo = 0
	_gastar(custo)
	return true

func _aereo(forte: bool) -> void:
	if not _abrir_golpe(Combate.golpes_da_arma(Jogo.equipado("arma")).mergulho if forte else Combate.golpes_da_arma(Jogo.equipado("arma")).aereo, forte, 16.0 if forte else 10.0): return
	if Duplas.ativa(): _golpe.as_duas = true      # no ar as duas descem juntas
	_riscar(true)
	if forte: velocity.y = maxf(velocity.y, 4.5)
	_ir("aereo", 2.5)
	Som.tocar("vento_forte" if forte else "vento", 0.9)

## A arma chega ao chão e ele explode (ver Explosao): racha, levanta terra e empurra quem está perto.
func _cravar() -> void:
	var onde := global_position - global_basis.z * minf(_comprimento, 1.1)
	_onda_no_chao(onde, float(_golpe.raio), 1.0, true)
	modelo.animador.impacto(4.0)
	_ir("cravar", 0.52 if _pesado else 0.32)

func _onda_no_chao(onde: Vector3, r: float, k: float, explode := false) -> void:
	var a := Jogo.equipado("arma")
	onde.y = Jogo.mundo.altura(onde.x, onde.z)
	var golpe := montar_golpe(a, float(_golpe.mult) * k, _pesado)
	golpe.origem = onde if onde.distance_to(global_position) < 0.4 else global_position
	golpe.quebra = _golpe.get("quebra", false)
	golpe.ergue = 3.4 if _pesado else 1.5
	if explode:
		golpe.empurra = float(golpe.empurra) + (3.5 if _pesado else 2.6)
		Explosao.no_chao(onde, r, _pesado, a, untado)
	else:
		Efeitos.onda(onde, r, Color(Jogo.mundo.def.chao[1]).lightened(0.25))
		Efeitos.estouro(onde + Vector3.UP * 0.1, Color(Jogo.mundo.def.chao[1]).darkened(0.1), 14 if _pesado else 8, 5.0 if _pesado else 3.4, 0.13)
		Efeitos.natureza(onde + Vector3.UP * 0.3, golpe.naturezas, untado, _pesado)
		Som.tocar("acerto_forte", 0.75, 0.8)
	if _as_duas(): _segunda(golpe, func(outro: Dictionary, ja: Array) -> int:
		Efeitos.natureza(onde + Vector3.UP * 0.3, outro.naturezas, untado_e, _pesado)
		return Combate.roda(self, onde, r, outro, ja))
	var n := Combate.roda(self, onde, r, golpe, _ja)
	if n > 0: _acertou(a, golpe, n)

## Do desvio direto para o corte: atravessa o alvo e termina nas costas dele.
func _investir(forte: bool) -> void:
	_buffer = ""
	if not _de_perto(): _ir("livre"); _atacar(false); return
	if not _abrir_golpe(Combate.golpes_da_arma(Jogo.equipado("arma")).investida, false, 12.0): return
	_golpe.mult = float(_golpe.mult) * (1.35 if forte else 1.0) * (1.0 + Conquistas.bonus("investida"))
	var d := _dir_golpe(_dir_rolar)
	rotation.y = atan2(-d.x, -d.z)
	_iframes = maxf(_iframes, 0.22)
	_ir("golpe", float(_golpe.dur))
	if Duplas.ativa(): _golpe.as_duas = true
	_riscar(true)
	rastro.vida = 0.42; rastro_e.vida = 0.42
	Som.tocar("vento_forte", 1.35)
	_poeira(8, 3.6)

func _contra_atacar() -> void:
	_t_contra = 0.0
	if not _de_perto(): _ir("livre"); _atacar(false); return
	if not _abrir_golpe(Combate.golpes_da_arma(Jogo.equipado("arma")).contra, true, 4.0): return
	if is_instance_valid(_alvo_contra):
		var d := _alvo_contra.global_position - global_position
		rotation.y = atan2(-d.x, -d.z)
	_golpe.contra = true
	_iframes = maxf(_iframes, 0.5)
	_ir("golpe", float(_golpe.dur))
	rastro.comecar([Color("#fff4cf"), Color("#ffb43a")], true)
	Som.tocar("vento_forte", 1.15)

func _dir_golpe(dir: Vector3) -> Vector3:
	if is_instance_valid(alvo_travado): return alvo_travado.global_position - global_position
	var base := dir if dir.length() > 0.2 else -global_basis.z
	# Ajuda leve de mira para o polegar no vidro.
	var a := Combate.mais_perto(global_position, base.normalized(), 5.0, 60.0)
	return a.global_position - global_position if a else base

func _vel_ataque() -> float:
	var a := Jogo.equipado("arma")
	if Duplas.ativa(): return (float(a.atributos.get("vel", 1.0)) + float(Duplas.esquerda().atributos.get("vel", 1.0))) * 0.5 * Duplas.ritmo()
	return float(a.atributos.get("vel", 1.0)) if not a.is_empty() else 1.2

## Ponta de verdade da arma na mão (k = 1) ou um ponto no meio do cabo para a ponta.
func ponta_arma(k := 1.0) -> Vector3:
	if _mao_e() and estado == "golpe": return ponta_esquerda(k)
	return _arma_no.global_transform * Vector3(0, _comprimento * k, 0)

func ponta_esquerda(k := 1.0) -> Vector3:
	if is_instance_valid(_malha_e) and _malha_e.mesh: return _malha_e.global_transform * Vector3(0, _malha_e.mesh.get_aabb().end.y * k, 0)
	return modelo.mao_e.global_position

func _carregar(acao: String) -> void:
	var a := Jogo.equipado("arma")
	if folego < 10.0 or _adagas_fora >= 1: _atacar(false); return
	_segura_carga = acao
	_carga = 0.0
	_golpe = Combate.golpes_da_arma(a).pesado
	_ir("carregar")
	Som.tocar("carga")

func _descarregar() -> void:
	var k := clampf(_carga / CARGA_CHEIA, 0.0, 1.0)
	var no_ponto := _carga >= CARGA_CHEIA and _carga <= CARGA_CHEIA + CARGA_NO_PONTO
	_soltar_carga()
	_atacar(true, no_ponto)
	if estado != "golpe": _ir("livre"); return
	_golpe = _golpe.duplicate()
	_golpe.mult = float(_golpe.mult) * lerpf(0.75, 1.25, k)
	_golpe.cheio = k >= 1.0
	_golpe.no_ponto = no_ponto
	if no_ponto:
		Som.tocar("carga_cheia", 1.35)
		Efeitos.clarao(ponta_arma(), Color("#fff6da"), 0.16 if de_longe() else 1.9, 0.14 if de_longe() else 0.22)
		if Caderno.anotar("forja", "no_ponto", "Quando a arma brilha de repente, é a hora de soltar. O golpe sai outro."): Som.tocar("conquista", 1.3, 0.6)
	_t = float(_golpe.ativo[0]) * (0.97 if de_longe() else 0.72) / _vel_ataque()     # a preparação já aconteceu enquanto segurava

func _soltar_carga() -> void:
	_carga = 0.0
	_brilhar(0.0)

## Luz que sobe na lâmina ou no martelo enquanto carrega.
func _brilhar(k: float) -> void:
	if k <= 0.0:
		_arma_malha.material_overlay = null
		return
	if _luz_arma == null:
		_luz_arma = StandardMaterial3D.new()
		_luz_arma.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_luz_arma.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_luz_arma.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	var c: Color = RastroLamina.cores_de(Jogo.equipado("arma"), untado)[0]
	_luz_arma.albedo_color = Color(c, k * (0.55 + 0.12 * sin(_t * 30.0)) * (0.28 if de_longe() else 1.0))
	_arma_malha.material_overlay = _luz_arma

func _atacar(forte: bool, no_ponto := false) -> void:
	var custo := (20.0 if forte else 9.0) * ArmaViva.folego(Jogo.equipado("arma"))
	if folego < custo * 0.5:
		Som.tocar("nao", 0.7, 0.5)
		return
	var a := Jogo.equipado("arma")
	if _adagas_fora >= 1: return
	var mov := Combate.golpes_da_arma(a)
	if forte:
		_golpe = mov.perfeito if no_ponto and mov.has("perfeito") else mov.pesado
		_combo = 0
	else:
		if _t_combo <= 0.0 and estado != "golpe": _combo = 0
		var i := _combo % (mov.leves as Array).size()
		# Uma pausa curta entre os toques troca o final: em vez de fechar o combo, a lâmina sobe e ergue o alvo.
		if estado != "golpe" and i > 0 and mov.has("ritmo"): _golpe = mov.ritmo; _combo = 0
		else: _golpe = mov.leves[i]; _combo += 1
	_pesado = forte
	_onda_saiu = false
	if a.get("tipo", "") == "bumerangue":
		if bumes_na_mao().is_empty(): return
	elif _golpe.get("projetil", false) and _flecha().is_empty():
		Jogo.avisar("A corda está vazia. Falta o que atirar.")
		Som.tocar("nao")
		return
	_ja = []; _ja_e = []
	_saiu = false
	_gastar(custo)
	_riscar(forte)
	_ir("golpe", float(_golpe.dur))

## Começa o rastro de quem vai cortar: uma mão, a outra, ou as duas com cores próprias.
func _riscar(forte: bool) -> void:
	var e := Duplas.esquerda()
	if not _mao_e(): rastro.comecar(RastroLamina.cores_de(Jogo.equipado("arma"), untado), forte)
	if _mao_e() or _as_duas(): rastro_e.comecar(RastroLamina.cores_de(e, untado_e), forte)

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
	for esp: String in ["anel", "peito", "pes", "cabeca"]:
		for e: Dictionary in Jogo.equipado(esp).get("efeitos", []):
			if e.id == "aura": nat[e.nat] = float(nat.get(e.nat, 0.0)) + float(e.forca) * 0.4
	var ol := oleo(a)
	if int(ol.get("golpes", 0)) > 0 and ol.nat != "": nat[ol.nat] = float(nat.get(ol.nat, 0.0)) + float(ol.forca)
	if a.get("maldito", false): dano *= 1.3
	dano *= vampiro.dano()
	if Criativo.tem("dano"): dano = 9999.0
	return {"chipre": FabricaItem.efeito(a, "amizade"), "dano": dano * mult * Evolucao.mult_dano(), "naturezas": nat, "origem": global_position, "autor": self, "empurra": (7.0 if forte else 2.2) + (6.0 if int(ol.get("golpes", 0)) > 0 and ol.get("slime", false) else 0.0), "cor": RastroLamina.cores_de(a, ol)[0], "pesado": forte, "estilo": Combate.familia(a), "untado": ol, "angulo": randf_range(-0.5, 0.5)}

## Cada arma corta o ar do seu jeito.
static func som_do_golpe(a: Dictionary, forte: bool) -> String:
	match str(a.get("tipo", "")):
		"adaga": return "adaga_ar"
		"lanca": return "lanca_ar"
		"machado", "martelo", "picareta": return "corte_pesado" if forte else "machado_ar"
		"espadao": return "corte_pesado"
	return "corte_pesado" if forte else "corte_leve"

func _acertar(g: Dictionary) -> void:
	var a := _da_vez()
	if g.get("projetil", false):
		if not _saiu:
			_saiu = true
			_atirar(a, float(g.mult))
		return
	if not _saiu:
		_saiu = true
		if _pesado and a.has("lenda"): Lendas.ao_descer(self, a)
		Som.tocar(som_do_golpe(a, _pesado), clampf(float(a.get("atributos", {}).get("vel", 1.2)), 0.8, 1.25))
	var golpe := montar_golpe(a, float(g.mult), _pesado)
	if _mao_e(): golpe.dano = float(golpe.dano) * Duplas.ESQUERDA
	golpe.quebra = g.get("quebra", false)
	golpe.ergue = g.get("ergue", 0.0)
	if g.get("atravessa", false): golpe.empurra = 0.6
	if _as_duas(): _segunda(golpe, func(outro: Dictionary, ja: Array) -> int: return Combate.leque(self, float(Dados.tipos[Duplas.esquerda().tipo].alcance), float(g.arco), outro, ja))
	if randf() < Evolucao.chance_critico() + float(a.get("atributos", {}).get("critico", 0.0)) or g.get("contra", false): golpe.dano = float(golpe.dano) * 1.6; golpe.critico = true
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

## A lâmina da esquerda no golpe das duas: dano, natureza, óleo, sede e desgaste são os dela, não os da direita.
var _ja_e: Array = []
func _segunda(molde: Dictionary, bate: Callable) -> void:
	var e := Duplas.esquerda()
	var outro := montar_golpe(e, float(_golpe.mult) * JUNTAS, _pesado)
	for k: String in ["quebra", "ergue", "empurra", "origem"]: outro[k] = molde.get(k, outro.get(k, 0.0))
	var guarda := _ja; _ja = _ja_e
	var n: int = bate.call(outro, _ja_e)
	if n > 0: _acertou(e, outro, n)
	_ja = guarda
const JUNTAS := 0.5      ## na batida das duas, a segunda lâmina soma metade: é a mesma conta de antes, agora com efeito

func _acertou(a: Dictionary, golpe: Dictionary, n: int) -> void:
	Evolucao.praticar("lutador", 1.5 * n)
	if _golpe.get("contra", false) and not _golpe.has("contou"):
		_golpe.contou = true
		Evolucao.praticar("contra", 1.5)
		Conquistas.contar("contras")
	Acoes.vibrar(0.7 if _pesado else 0.35, 0.09)
	Jogo.principal.congelar_impacto((0.12 if _golpe.get("cheio", false) or _golpe.get("contra", false) else 0.09) if _pesado else 0.045 if not golpe.get("critico", false) else 0.075)
	if _pesado: Jogo.principal.tremer(0.30 if _golpe.get("cheio", false) else 0.22)
	acumulo = mini(acumulo + 1, 5)
	var ol := oleo(a)
	if int(ol.get("golpes", 0)) > 0: ol.golpes -= 1
	var dreno := float(golpe.naturezas.get("demoniaco", 0.0))
	if dreno > 0.1: curar(dreno * 2.0, false)
	var ferido: Node3D = _ja.back() if not _ja.is_empty() and is_instance_valid(_ja.back()) and _ja.back() is Node3D else self
	if ferido != self: beber(float(golpe.dano), ferido.global_position + Vector3.UP * 0.8, a)
	if a.has("lenda") and ferido != self: Lendas.ao_acertar(self, a, ferido, _pesado)
	ArmaViva.ao_acertar(self, a, golpe, ferido if ferido != self else null, _pesado)
	if a.is_empty(): return
	for e: Dictionary in a.efeitos:
		if e.id == "fere_dono" and Jogo.rng.randf() < 0.3: sofrer(float(e.forca) * 1.6, false)
	if a.maldito: sofrer(0.8, false)
	if Jogo.rng.randf() < float(a.atributos.revide) * 0.5:
		sofrer(3.0)
		Efeitos.estouro(global_position + Vector3.UP, Color("#ffb070"), 10)
		Jogo.avisar("A arma cuspiu a própria força na sua mão.", Color("#ff9a70"))
	_gastar_arma(a, 1.0 + (0.6 if _pesado else 0.0))

## Vampirismo do dente de morcego: parte do dano volta em vida, com teto por golpe e intervalo entre goles.
var _t_sede := 0.0
func beber(dano: float, ferida: Vector3, a := Jogo.equipado("arma")) -> bool:
	var sede := FabricaItem.efeito(a, "vampiro")
	if sede <= 0.0 or morto or Time.get_ticks_msec() * 0.001 < _t_sede: return false
	_t_sede = Time.get_ticks_msec() * 0.001 + FabricaItem.FOLEGO_SEDE
	var q := minf(dano * 0.25 * sede + 0.5, FabricaItem.gole(a))
	curar(q, false)
	Efeitos.fio(ferida, self, 1.15)
	Efeitos.numero(global_position + Vector3.UP * 2.0, maxf(1.0, q), false, Color("#ff7a8a"))
	Som.tocar("succao")
	Conquistas.contar("goles")
	if Caderno.anotar("forja", "vampirismo", "Dente de morcego na lâmina, na ponta ou no núcleo: a arma bebe do que fere e me devolve um pouco. Um gole por vez, e nunca muito."): Jogo.avisar("A arma bebeu. E o corte que você tinha fechou.", Color("#ff9aa8"))
	return true

func cansar(q: float) -> void: _gastar(q, 1.2)

func _gastar_arma(a: Dictionary, q: float) -> void:
	if not a.is_empty() and FabricaItem.gastar(a, q):
		Som.tocar("racha")
		Jogo.avisar("%s quebrou. O resto ainda serve: remende ou troque a parte na bancada." % a.nome, Color("#ff9a70"))
		Caderno.anotar("erro", "quebrou", "Arma gasta quebra, mas não some. Uma parte nova e ela volta.")
	elif not a.is_empty() and ArmaViva.descuido(a): Som.tocar("racha", 0.8); Jogo.avisar("%s está se acabando. Pare e cuide dela." % a.nome, Color("#ff7a60"))

func _atirar(a: Dictionary, mult: float) -> void:
	if a.tipo == "bumerangue": _lancar_bumerangue(a, mult); return
	var fl := _flecha()
	if fl.is_empty(): return
	fl.municao = int(fl.municao) - 1
	var g := montar_golpe(a, mult, _pesado)
	g.dano = float(g.dano) + float(fl.atributos.dano) * mult * 0.8
	g.chipre = float(g.chipre) + FabricaItem.efeito(fl, "amizade")
	var fn := FabricaItem.naturezas_golpe(fl)
	for n: String in fn: g.naturezas[n] = float(g.naturezas.get(n, 0.0)) + float(fn[n])
	var d := mira()
	var pena: Dictionary = fl.partes.get("pena", {})
	var estavel := 0.02 if not pena.is_empty() else 0.09
	d = d.rotated(Vector3.UP, randfn(0.0, estavel) + float(a.atributos.desvio) * 0.35)
	if corda: corda.soltar(); corda.por_flecha(_flecha())
	bracos.solta = 1.0
	# A flecha sobe o tanto que vai cair: chega onde a mira apontou. O virote da besta sai mais rápido e mais reto.
	var besta: bool = a.tipo == "besta"
	var rapidez := (46.0 if besta else 38.0 if _pesado else 29.0) * (1.0 + 0.4 * minf(float(g.naturezas.get("vento", 0.0)), 1.0))
	var leve: bool = str(pena.get("props", {}).get("principal", "")) == "pena_mensageira"
	var grav := 1.5 if besta else 3.0 if leve else 6.0
	var ate := 22.0
	if mirando > 0.25:
		var q := PhysicsRayQueryParameters3D.create(_arma_no.global_position, _arma_no.global_position + d * 60.0, 1); q.exclude = [get_rid()]
		var b := get_world_3d().direct_space_state.intersect_ray(q)
		ate = clampf(global_position.distance_to(b.position), 3.0, 45.0) if not b.is_empty() else 30.0
	var p := Projetil.criar(CordaDoArco.malha_flecha(Color(fl.cor)), _arma_no.global_position + d * 0.25, d * rapidez + Vector3.UP * grav * ate / rapidez * 0.5)
	p.modo = "flecha"; p.item_voo = fl
	p.gravidade = grav
	g.volta_leve = leve
	p.golpe = g
	Flechas.vestir(p, fl, g)
	Som.tocar("besta" if besta else "arco"); Som.tocar("flecha_voa", 1.0, 0.5)
	if a.tipo == "besta": Jogo.principal.tremer(0.12)
	Evolucao.praticar("lutador", 1.0)
	_gastar_arma(a, 0.7)

const MAX_BUMES := 5
var _bumes: Array = []      ## [uid, Projetil] de cada bumerangue no ar

## Bumerangues do dono que ainda estão com ele, o equipado primeiro; o de banana conta como um.
func bumes_na_mao() -> Array:
	_bumes = _bumes.filter(func(x: Array) -> bool: return is_instance_valid(x[1]))
	var fora := _bumes.map(func(x: Array) -> int: return x[0])
	var r: Array = []
	if _bumes.size() >= MAX_BUMES: return r
	var na := Jogo.equipado("arma")
	if na.get("tipo", "") == "bumerangue": r.append(na)
	for it: Dictionary in Jogo.d.itens:
		if it.tipo == "bumerangue" and not r.has(it) and not FabricaItem.quebrado(it): r.append(it)
	return r.filter(func(it: Dictionary) -> bool: return not fora.has(int(it.uid))).slice(0, MAX_BUMES - _bumes.size())

func _bume(malha: Mesh, uid: int, golpe: Dictionary, d: Vector3, i: int, n: int, ao: Callable) -> void:
	var a: Node3D = alvo_travado if is_instance_valid(alvo_travado) else Combate.mais_perto(global_position, d, 16.0, 14.0)
	var longe := clampf(global_position.distance_to(a.global_position), 4.0, 15.0) if a else 11.0
	var leque := (i - (n - 1) * 0.5) * 0.20
	var no := ArrayMesh.new() if malha == null else malha
	var p := Projetil.criar(no, mao_que_pega(), d)
	var mi := p.get_child(0) as MeshInstance3D
	mi.scale = Vector3.ONE * 1.75; mi.position = -no.get_aabb().get_center() * 1.75       # gira pelo meio, não pelo cabo
	p.curvar(d.rotated(Vector3.UP, leque), longe * (1.0 + 0.10 * (i % 3)), 1.0 if (_bumes.size() % 2) == 0 else -1.0, 1.0 + 0.18 * i)
	p.raio = 0.7; p.volta = self; p.atravessa = true; p.golpe = golpe
	p.ao_acertar = ao
	p.add_child(_risco_giro(golpe.get("cor", Color.WHITE)))
	p.add_child(FitaDeVoo.nova(golpe.get("cor", Color.WHITE)))
	_bumes.append([uid, p])
	p.tree_exited.connect(func() -> void:
		if is_inside_tree(): _pegou())

## Halo do giro: disco fino e quase transparente que faz a pá parecer rápida.
func _risco_giro(c: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = Malha.guardada("halo_bume", func() -> Mesh:
		var v := PackedVector3Array(); var cs := PackedColorArray()
		for k in 24:
			var a := k / 24.0 * TAU; var b := (k + 1) / 24.0 * TAU
			var f := 0.5 + 0.5 * sin(a * 2.0)
			for q: Array in [[a, 0.30, 0.0], [b, 0.62, f], [a, 0.62, f], [a, 0.30, 0.0], [b, 0.30, 0.0], [b, 0.62, f]]: v.append(Vector3(cos(q[0]), sin(q[0]), 0) * float(q[1])); cs.append(Color(1, 1, 1, float(q[2]) * 0.8))
		var arr := []; arr.resize(Mesh.ARRAY_MAX); arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_COLOR] = cs
		var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr); return m)
	var mt := StandardMaterial3D.new(); mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mt.cull_mode = BaseMaterial3D.CULL_DISABLED; mt.vertex_color_use_as_albedo = true; mt.albedo_color = c.lightened(0.3)
	mi.material_override = mt; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

## Um toque lança o próximo; o golpe carregado lança todos os que estiverem na mão, em leque.
func _lancar_bumerangue(_a: Dictionary, mult: float) -> void:
	var lista := bumes_na_mao()
	if lista.is_empty(): return
	if not _pesado: lista = lista.slice(0, 1)
	var d := mira()
	for i in lista.size():
		var it: Dictionary = lista[i]
		var g := montar_golpe(it, mult if lista.size() == 1 else mult * 0.6, _pesado)
		_bume(ModeloArma.malha(it), int(it.uid), g, d, i, lista.size(), func(_pos: Vector3, alvo: Node) -> void:
			if alvo: _acertou(it, g, 1))
		_gastar_arma(it, 0.5)
	Som.tocar("bume_vai", 0.85 if _pesado else 1.0)
	Evolucao.praticar("lutador", 1.0)
	_mostrar_bume()

## Na mão aparece o próximo que dá para lançar; sem nenhum, a mão fica vazia.
func _mostrar_bume() -> void:
	if Jogo.equipado("arma").get("tipo", "") != "bumerangue": return
	var l := bumes_na_mao()
	_arma_no_ar = l.is_empty()
	if not l.is_empty(): _arma_malha.mesh = ModeloArma.malha(l[0]); _arma_malha.transform = ModeloArma.assento(l[0])

## Onde a mão direita está agora: é para lá que adaga e bumerangue voltam.
func mao_que_pega(esq := false) -> Vector3: return (modelo.mao_e if esq else modelo.mao_d).global_position

func _pegou(esq := false) -> void:
	_mostrar_bume()
	Som.tocar("bume_pega"); Acoes.vibrar(0.2, 0.05)
	Efeitos.clarao(mao_que_pega(esq), Color("#fff0c8"), 0.5, 0.12)
	_t_pega = 0.22
var _t_pega := 0.0
var _arma_no_ar := false

# ---------------------------------------------------------------- poderes
func habilidades() -> Array:
	var a := Jogo.equipado("arma")
	var r: Array = []
	if Vampiro.ativo(): r.append({"id": "morcego", "nome": "Virar morcego"})
	if Jogo.d.marcas.has("lanca_teias"): r.append({"id": "teia", "nome": "Lança-teias"})
	if a.is_empty(): return r
	if _voa(a) or _voa(Duplas.esquerda()): r.append({"id": "arremesso", "nome": "Arremessar"})
	if FabricaItem.efeito(a, "caduceu") > 0:
		r.append({"id": "tregua", "nome": "Trégua"})
		r.append({"id": "sono", "nome": "Sono"})
	if Dados.tipos[a.tipo].get("magico", false):
		for m: Dictionary in Jogo.d.magias: r.append({"id": "magia", "nome": Magia.nome_magia(m), "magia": m})
	return r

static func _voa(a: Dictionary) -> bool: return not a.is_empty() and (a.tipo == "adaga" or FabricaItem.efeito(a, "arremesso") > 0)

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
		"morcego":
			if vampiro.virar_morcego(): _ir("morcego")
		"teia":
			if folego < 12.0: return
			_gastar(12.0); _ir("lancar", 0.22)
			var perto := Combate.mais_perto(global_position, -global_basis.z, 14.0, 70.0)
			Teia.cuspir(self, (perto.global_position + Vector3.UP * 0.5) if perto else global_position - global_basis.z * 9.0 + Vector3.UP * 0.4, 20.0, 1.0, 1.0)
		"arremesso":
			if _adagas_fora >= 1 or folego < 6.0: return
			_gastar(10.0)
			# Uma em cada mão: saem juntas, cada uma da sua, e cada uma volta para a sua.
			if _voa(a): _arremessar(a, false)
			if _voa(Duplas.esquerda()): _arremessar(Duplas.esquerda(), true)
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

func _arremessar(a: Dictionary, esq: bool) -> void:
	var mao := "e" if esq else "d"; var d := mira()
	_fora[mao] = true
	# Vai de ponta para a frente, sem girar; bate, e volta reto para a mão com o cabo na frente.
	var malha := ModeloArma.malha(a)
	var p := Projetil.criar(malha, mao_que_pega(esq) + d * 0.3, d * 27.0)
	var mi := p.get_child(0) as MeshInstance3D
	mi.basis = Basis(Vector3.RIGHT, -PI / 2); mi.position = Vector3(0, 0, (malha.get_aabb().end.y if esq else _comprimento) * 0.4)
	p.modo = "adaga"
	p.mao_esquerda = esq
	p.raio = 0.4
	p.vida = 0.62
	p.volta = self
	p.golpe = montar_golpe(a, 1.25, false)
	p.golpe.naturezas.erase("vento")
	p.add_child(_fita_adaga(p.golpe.cor))
	p.ao_acertar = func(_pos: Vector3, alvo: Node) -> void:
		if alvo: Som.em("acerto", p.global_position, 1.4); _acertou(a, p.golpe, 1)
	p.tree_exited.connect(func() -> void:
		_fora[mao] = false
		if is_inside_tree(): _pegou(esq))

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
	if invulneravel():
		if estado == "rolar" and not _esquivou:
			_esquivou = true
			Evolucao.praticar("desvio", 2.0)
			Conquistas.contar("desvios_certos")
			Som.tocar("vento", 1.6, 0.8)
		return "esquivou"
	var autor: Node = g.get("autor") if is_instance_valid(g.get("autor")) else null
	_quem = autor
	if _desvia(g): return "esquivou"
	_bater_do_coracao.call_deferred(autor)
	var de: Vector3 = g.origem - global_position
	de.y = 0
	var frente := rad_to_deg((-global_basis.z).angle_to(de)) < 100.0 or de.length() < 0.6
	var esc := Jogo.equipado("escudo")
	if estado == "aparar" and frente and not g.get("inaparavel", false):
		if _t <= Evolucao.janela_aparar():
			# No instante certo: nega o dano e abre o inimigo.
			Som.tocar("aparar")
			var choque := global_position + Vector3.UP * 1.2 - global_basis.z * 0.6
			Efeitos.estouro(choque, Color("#fff2c0"), 18, 7.5, 0.07)
			Efeitos.clarao(choque, Color("#eef4ff"), 2.6, 0.20)
			Efeitos.clarao(choque, Color("#ffd98a"), 1.3, 0.32)
			Jogo.principal.congelar_impacto(0.11)
			Jogo.principal.tremer(0.2)
			Acoes.vibrar(1.0, 0.14)
			folego = minf(Evolucao.folego_max(), folego + 18.0)
			Conquistas.contar("aparadas")
			Evolucao.praticar("aparo", 1.5)
			_t_contra = Evolucao.janela_contra()
			_alvo_contra = autor as Node3D
			if Conquistas.bonus("contra_auto") > 0.0: _guardar("atacar")      # o corpo já responde sozinho
			_revidar(autor, 1.0)
			if is_instance_valid(autor) and autor.has_method("aparado"): autor.aparado()
			_iframes = 0.3
			return "aparou"
		var seg := 0.5
		if not esc.is_empty() and not FabricaItem.quebrado(esc): seg = clampf(0.6 + float(esc.atributos.defesa) * 0.03, 0.6, 0.95)
		_gastar(float(g.dano) * (1.4 - seg))
		_empurra = -de.normalized() * float(g.get("empurra", 3.0)) * 0.5
		Som.tocar("bloqueio" if esc.is_empty() else "escudo")
		FabricaItem.gastar(esc, 1.5)
		_revidar(autor, 0.6)
		_tomar(float(g.dano) * (1.0 - seg), {})
		return "bloqueou"
	_empurra = -de.normalized() * float(g.get("empurra", 3.0))
	if estado == "carregar": _soltar_carga()
	_revidar(autor, 0.35, true)
	_tomar(float(g.dano), g.get("naturezas", {}))
	relogio_cinto.apanhou()
	if not morto:
		relogio.visible = false; relogio.largar()
		camera.no_relogio = false
		vestir_ferramenta("")
		if float(g.get("empurra", 3.0)) >= 8.0:
			if de.length() > 0.1: rotation.y = atan2(-de.x, -de.z)
			_empurra = Vector3.ZERO      # quem leva o corpo é o tombo
			_ir("derrubado", 1.85)
		else: _ir("dano", 0.40)
		_iframes = 0.65
	return "acertou"

## O corpo sai sozinho do caminho. Só de mãos livres, nunca duas vezes seguidas.
func _desvia(g: Dictionary) -> bool:
	if _t_desvio > 0.0 or not estado in ["livre", "freio", "pouso"] or not is_on_floor() or _quem == null or randf() >= Sorte.desvio_do_jogador(): return false
	_t_desvio = Sorte.PAUSA_JOGADOR
	_iframes = maxf(_iframes, 0.32)
	Sorte.mostrar(self, 2.25)
	var de: Vector3 = (global_position - g.origem) * Vector3(1, 0, 1)
	var lado := de.normalized().cross(Vector3.UP) * (1.0 if randf() < 0.5 else -1.0) if de.length() > 0.05 else global_basis.x
	_empurra = (lado + de.normalized() * 0.4).normalized() * 9.0
	_poeira(5, 2.6)
	Evolucao.praticar("desvio", 1.0)
	Conquistas.contar("desvios_da_sorte")
	return true

## Armadura de Chipre: quando um bicho ataca, o metal bate feito coração e devolve um pouco de vida.
func _bater_do_coracao(autor: Variant) -> void:
	if morto or _t_coracao > 0.0 or not (is_instance_valid(autor) and (autor is Mob or autor is CabecaSerpente)): return
	var f := 0.0
	for e: String in Jogo.d.equipado: f += FabricaItem.efeito(Jogo.equipado(e), "coracao")
	if f <= 0.0: return
	_t_coracao = 8.0
	curar(2.5 + 2.0 * minf(f, 3.0), false)
	Som.tocar("cura", 1.3, 0.6)
	Efeitos.coracoes(global_position + Vector3.UP * 1.3, 9)
	Efeitos.estouro(global_position + Vector3.UP * 1.0, Color("#ffb4cc"), 14, 2.6, 0.09, 1.2)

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
	if nat.has("romance") or nat.has("cogumelo"):
		entontecer(nat); nat = nat.duplicate(); nat.erase("romance"); nat.erase("cogumelo")
	if (nat.has("teia") or nat.has("espinho")) and Time.get_ticks_msec() < _folga_teia: nat = nat.duplicate(); nat.erase("teia"); nat.erase("espinho")
	estados.aplicar_golpe(nat, _resistencias())
	if estados.tem("dormir"):
		estados.tirar("dormir")
		if d > 0.0: call_deferred("adormecer", 1.2)
	var final := d * (1.0 - Evolucao.reducao_dano()) * 100.0 / (100.0 + defesa() * 6.0)
	Evolucao.praticar("resistencia", d)
	Conquistas.contar("dano_sofrido", d)
	for e: String in ["peito", "pes", "cabeca"]:
		var it := Jogo.equipado(e)
		if FabricaItem.gastar(it, d * 0.12): Jogo.avisar("%s se partiu." % it.nome, Color("#ff9a70"))
	final *= Vampiro.fraqueza(nat)
	if final > 0.0: sofrer(final)

func sofrer(d: float, barulho := true) -> void:
	if morto: return
	if not Criativo.tem("vida"): Jogo.d.vida = float(Jogo.d.vida) - d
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
	if is_instance_valid(_quem) and _quem is Goblin: _quem.roubar()
	await get_tree().create_timer(2.0).timeout
	Jogo.principal.escurecer(func() -> void:
		Jogo.ganhar_ouro(-perde)
		Jogo.d.vida = Evolucao.vida_max() * 0.6
		estados.ativos.clear()
		morto = false
		_ir("livre")
		for gb: Node in get_tree().get_nodes_in_group("alvo"): if gb is Goblin: gb.esconder()
		if Jogo.mundo.sala: Jogo.mundo.sala.fechar()
		if Vampiro.ativo(): Jogo.d.sede = minf(float(Jogo.d.get("sede", 0.0)), Vampiro.SEDE * 0.8)
		global_position = Jogo.mundo.no_chao(Dados.v2(Jogo.mundo.def.nascer), 0.3)
		Jogo.avisar("Alguém te arrastou de volta." + (" A bolsa está %d mais leve." % perde if perde > 0 else ""))
		if is_instance_valid(_quem) and _quem is Goblin and not _quem.furto.is_empty(): Jogo.avisar("O goblin fugiu com: %s. A cara verde no mapa é ele." % Goblin.nomes(_quem.furto), Color("#d8ff7a")))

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
	modelo.animador.ferramenta = n.def.ferramenta
	rastro.comecar(RastroLamina.cores_de(_ferramenta(n.def.ferramenta), {}), false)

func _ferramenta(tipo: String) -> Dictionary:
	var melhor := {}
	for it: Dictionary in Jogo.d.itens:
		if Dados.tipos[it.tipo].get("ferramenta", "") == tipo and not FabricaItem.quebrado(it):
			if melhor.is_empty() or float(it.atributos.dano) > float(melhor.atributos.dano): melhor = it
	return melhor

## Põe o suporte da arma na mão certa, no quadro certo. Serve para o jogo e para o boneco da bolsa.
static func encaixar(corpo: ModeloHumano, no: Node3D, it: Dictionary) -> String:
	var tp: String = it.get("tipo", "") if it.get("tipo", "") in ["arco", "besta"] else ""
	var mao: Node3D = corpo.mao_e if tp == "arco" else corpo.mao_d
	if no.get_parent() != mao: no.reparent(mao, false)
	var qb: Basis = AnimadorClipes.PEGADA.inverse() * (BracosDeArma.ARCO if tp == "arco" else BracosDeArma.BESTA)
	no.transform = Transform3D.IDENTITY if tp == "" else Transform3D(qb, -(qb * BracosDeArma.PUNHO_BESTA) if tp == "besta" else Vector3.ZERO)
	corpo.animador.bracos.tipo = tp
	guardar_escudo(corpo)
	return tp

## Arco e besta pedem as duas mãos: o escudo vai para as costas e volta ao braço quando a arma muda.
static func guardar_escudo(corpo: ModeloHumano) -> void:
	if not corpo.animador is AnimadorClipes: return
	var b: BracosDeArma = (corpo.animador as AnimadorClipes).bracos; b.escudo = false
	for f: Node in corpo.j.ante_e.get_children() + corpo.j.peito.get_children():
		if not f.has_meta("escudo"): continue
		var costas := b.tipo != ""; var no: Node3D = corpo.j.peito if costas else corpo.j.ante_e
		if f.get_parent() != no: f.reparent(no, false)
		var osso: Vector3 = corpo._esq.get_bone_global_rest(corpo._esq.find_bone("peito")).origin
		(f as Node3D).transform = Transform3D(Basis(Vector3.BACK, 0.16) * Basis.from_scale(Vector3.ONE * 0.92), Vector3(0, 1.20, 0.235) - osso) if costas else ModeloArma.no_braco()
		b.escudo = not costas

func _por_na_mao(it: Dictionary) -> void:
	_arma_malha.mesh = ModeloArma.malha(it, not it.get("tipo", "") in ["arco", "besta"]) if not it.is_empty() else null
	_arma_malha.transform = ModeloArma.assento(it)
	# Arco na esquerda, besta com a direita no punho e o resto na direita, cada um no seu quadro da mão.
	var tp := encaixar(modelo, _arma_no, it)
	for velho: Node in _arma_no.get_children(): if velho.has_meta("faisca"): velho.queue_free()
	if it.get("tipo", "") == "cajado" and not it.has("lenda"):
		var f := Efeitos.rastro_continuo((RastroLamina.cores_de(it, {})[0] as Color).lightened(0.2), 9, 0.9, 0.35, 0.030, -0.5)
		f.set_meta("faisca", true); f.position = Vector3(0, 0.86, 0); _arma_no.add_child(f)
	if tp == "arco": bracos.corda_z = ModeloArma.ponta_corda(ModeloArma.comprimento(it), ModeloArma.recurvo(it)).z
	if corda == null: corda = CordaDoArco.new(); _arma_no.add_child(corda)
	corda.montar(it, _arma_malha)
	corda.por_flecha(_flecha())
	modelo.animador.assento = _arma_malha.basis
	_comprimento = (_arma_malha.transform * _arma_malha.mesh.get_aabb()).end.y if _arma_malha.mesh else 0.25
	modelo.animador.comp = _comprimento if _arma_malha.mesh else 0.0
	modelo.animador.folga = clampf(_arma_malha.mesh.get_aabb().size.x * 0.45, 0.02, 0.15) if _arma_malha.mesh else 0.03
	modelo.animador.empunha = _empunhadura(it)
	# O martelo da cintura faz parte do aprendiz: sai de lá quando vai para a mão.
	if modelo.martelo_cinto: modelo.martelo_cinto.visible = it.get("tipo", "") != "martelo" and Jogo.d.itens.any(func(q: Dictionary) -> bool: return q.tipo == "martelo")

## Mostra a ferramenta na mão durante a coleta, sem trocar a arma equipada.
func vestir_ferramenta(tipo: String) -> void:
	var it := _ferramenta(tipo) if tipo != "" else {}
	if it.is_empty(): it = Jogo.equipado("arma")
	_por_na_mao(it)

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
	Jogo.principal.congelar_impacto(0.035)

## O que o botão único de consumível usa agora; "" se não houver nenhum.
func frasco() -> String:
	var k: String = Jogo.d.get("na_mao", "")
	if int(Jogo.d.consumiveis.get(k, 0)) > 0: return k
	for q: String in Jogo.d.consumiveis: if q.begins_with("cura"): return q
	for q: String in Jogo.d.consumiveis: if int(Jogo.d.consumiveis[q]) > 0: return q
	return ""

## A roda pede; o corpo atende assim que as mãos estiverem livres.
func pedir(p: Dictionary) -> void: _pedido = p

func _atender() -> void:
	if _pedido.is_empty() or not estado in ["livre", "coletar"]: return
	var p := _pedido
	_pedido = {}
	if p.has("arma"): empunhar(int(p.arma))
	elif str(p.usar).begins_with("cura") and float(Jogo.d.vida) >= Evolucao.vida_max(): Jogo.avisar("À mão para quando doer.")
	else: usar_consumivel(p.usar)

func empunhar(uid: int) -> void:
	var it := Jogo.item(uid)
	if it.is_empty(): return
	var antes: Variant = Jogo.d.equipado.get("arma")
	Jogo.d.equipado["arma"] = uid
	Duplas.conferir(antes)
	_hab = 0
	Jogo.equipamento_mudou.emit()
	Jogo.avisar(it.nome)
	Som.tocar("montagem", 1.3, 0.6)

func progresso_no() -> float:
	return clampf(1.0 - recurso.vida / float(recurso.def.vida), 0.0, 1.0) if is_instance_valid(recurso) and recurso.vida > 0.0 else 0.0

## Quanto do golpe forte já está carregado, de 0 a 1.
func carga_visivel() -> float: return snappedf(clampf(_carga / CARGA_CHEIA, 0.0, 1.0), 0.04) if estado == "carregar" else 0.0

func trocar_arma() -> void:
	var armas: Array = Jogo.d.itens.filter(func(i: Dictionary) -> bool: return Dados.tipos[i.tipo].espaco == "arma" and int(i.uid) != int(Jogo.d.equipado.get("arma2", -1)))
	if armas.size() < 2 or estado != "livre": return
	var i := 0
	for k in armas.size():
		if int(armas[k].uid) == int(Jogo.d.equipado.get("arma", -1)): i = k + 1
	empunhar(int(armas[i % armas.size()].uid))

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
	if Alquimia.gasta(chave): Jogo.d.consumiveis[chave] = int(Jogo.d.consumiveis[chave]) - 1
	if Jogo.d.consumiveis[chave] <= 0: Jogo.d.consumiveis.erase(chave)
	match str(Dados.alquimia.resultados[par[0]].uso):
		"cura": curar(14.0 + 14.0 * pot); estados.tirar("envenenar")
		"mana":
			Jogo.d.mana = minf(Evolucao.mana_max(), float(Jogo.d.mana) + 14.0 * pot)
			exaustao = 0.0
			Som.tocar("magia")
		"untar_veneno": untar({"nat": "veneno", "forca": 0.4 + 0.3 * pot, "golpes": 12}); Jogo.avisar("A lâmina ficou brilhando de roxo.")
		"untar_fogo": untar({"nat": "fogo", "forca": 0.4 + 0.3 * pot, "golpes": 12}); Jogo.avisar("A lâmina pega fogo sem se consumir.")
		"resistir_gelo": estados.por("resistir_gelo", 60.0 * pot); Som.tocar("cura")
		"resistir_fogo": estados.por("resistir_fogo", 60.0 * pot); Som.tocar("cura")
		"explodir": _jogar_frasco(pot)
		"bumerangue": _jogar_bumerangue()
		"mel":
			curar(10.0 + 10.0 * pot); estados.tirar("envenenar"); folego = Evolucao.folego_max(); exaustao = 0.0; Jogo.dar("frasco_vazio", 1, true)
		"fada": FadaSolta.alternar()
		"duende": Duende.usar()
		"back": fumar()
		"untar_slime":
			untar({"nat": "", "forca": 0.0, "golpes": 14, "slime": true})
			Som.tocar("respingo")
			Jogo.avisar("A lâmina ficou grudenta. Agora ela empurra.")
		"sonho":
			Jogo.d.mana = minf(Evolucao.mana_max(), float(Jogo.d.mana) + 22.0 * pot)
			exaustao = 0.0
			_sonhar(9.0 + 3.0 * pot)
			Jogo.avisar("O elixir é o cogumelo sem o susto: a magia volta e o mundo só ondula.", Color("#d0a8ff"))
		_:
			estados.por("envenenar", 3.0)
			Jogo.avisar("Era só lodo. E agora está no seu estômago.")

## O back: só cor, luz e ouvido, por pouco mais de um minuto. Não mexe em dano, defesa, fôlego nem passo.
func fumar() -> void:
	Som.tocar("isqueiro"); Brisa.acender()
	Jogo.avisar("As cores chegam mais perto. O resto continua do mesmo tamanho.", Color("#c8f0a0"))
	Caderno.anotar("alquimia", "back", "Back de erva-risonha: por um minuto as cores vivem mais, os bichos cantam mais e o olho acha o que estava no mato. Não ajuda em briga nenhuma.")
	for i in 3:
		await get_tree().create_timer(0.5 if i == 0 else 1.5, false).timeout
		if not is_inside_tree() or morto: return
		Som.tocar("tragada" if i % 2 == 0 else "fumaca", 1.0, 0.8)
		var boca := global_position + Vector3.UP * 1.55 - global_basis.z * 0.28
		for k in 3: Efeitos.estouro(boca + Vector3.UP * 0.08 * k, Color("#d8e0d0").lerp(Color("#c0a8e0"), k * 0.3), 6, 0.7, 0.10, -0.9)

## Enquanto a brisa dura, o que dá para colher por perto solta um brilho de vez em quando.
var _t_brisa := 0.0
func _reparar(delta: float) -> void:
	if Brisa.forca() < 0.2 or Jogo.mundo.sala: return
	_t_brisa -= delta
	if _t_brisa > 0.0: return
	_t_brisa = 1.3; var n := 0
	for c: NoColeta in get_tree().get_nodes_in_group("coleta"):
		if n >= 4: return
		if c.def.ferramenta != "" or not c.vivo() or c.global_position.distance_to(global_position) > 14.0: continue
		Efeitos.estouro(c.global_position + Vector3.UP * 0.5, Color("#ffe9a0"), 4, 0.9, 0.045, -0.9); n += 1

func _sonhar(segundos: float) -> void:
	Jogo.ui.tela.sonhar(segundos)
	Som.tocar("sono", 0.7, 0.8)
	Efeitos.estouro(global_position + Vector3.UP * 1.6, Color("#b070ff"), 16, 2.2, 0.06, -1.5)

## Come algo do bolso que não é comida. É fantasia, e cobra: pode devolver magia ou virar o estômago.
func comer(id: String) -> void:
	if morto or not Jogo.tirar(id): return
	_sonhar(20.0)
	_gastar(30.0, 1.6)
	if Jogo.rng.randf() < 0.45:
		sofrer(6.0, false)
		estados.por("envenenar", 4.0)
		Jogo.avisar("O estômago vira do avesso. As cores não pedem desculpa.", Color("#d0a8ff"))
	else:
		Jogo.d.mana = minf(Evolucao.mana_max(), float(Jogo.d.mana) + 26.0)
		Jogo.avisar("O chão respira. Alguma coisa na sua mão lembra como se faz magia.", Color("#d0a8ff"))
	Caderno.anotar("alquimia", id, "Cogumelo-do-Sonho: comido cru, entorta as cores, o som e o passo por vinte segundos. Às vezes devolve magia, às vezes envenena. No frasco, com outros, vira elixir e não faz mal. Numa lâmina, dá sono em quem ela corta.")

## Rastro reto da adaga: uma fita fina atrás do cabo.
func _fita_adaga(c: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = Malha.guardada("fita_adaga", func() -> Mesh:
		var v := PackedVector3Array(); var cs := PackedColorArray()
		for l: Vector3 in [Vector3(0.022, 0, 0), Vector3(0, 0.022, 0)]:
			for q: Array in [[l, 0.6], [-l, 0.6], [Vector3(0, 0, 1.7), 0.0]]: v.append(q[0] as Vector3); cs.append(Color(1, 1, 1, float(q[1])))
		var arr := []; arr.resize(Mesh.ARRAY_MAX); arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_COLOR] = cs
		var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr); return m)
	var mt := StandardMaterial3D.new(); mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; mt.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mt.cull_mode = BaseMaterial3D.CULL_DISABLED; mt.vertex_color_use_as_albedo = true; mt.albedo_color = c.lightened(0.25)
	mi.material_override = mt; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

func _jogar_bumerangue() -> void:
	bumes_na_mao()
	if _bumes.any(func(x: Array) -> bool: return x[0] == -7) or _bumes.size() >= MAX_BUMES:
		Jogo.avisar("Ele ainda não voltou.")
		return
	_ir("lancar", 0.3)
	_bume(Bananarangue.banana(), -7, {"dano": 9.0, "naturezas": {}, "origem": global_position, "autor": self, "empurra": 5.0, "cor": Color("#ffe27a")}, mira(), 0, 1, Callable())
	Som.tocar("vento", 1.3)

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

## Com a mira presa, empurrar a câmera para um lado passa para o próximo alvo daquele lado.
func empurrar_mira(g: float, delta: float) -> void:
	_troca = move_toward(_troca + g, 0.0, delta * 0.9)
	if absf(_troca) < 0.30: return
	var outro := Combate.ao_lado(alvo_travado, camera.global_position, camera.frente(), _troca)
	_troca = 0.0
	if outro: alvo_travado = outro; Som.tocar("menu", 1.2)

# ---------------------------------------------------------------- mundo
## A Terra se deslocou debaixo dos pés: corpo, câmera e tudo que lembra um lugar andam junto.
func deslocar(d: Vector3) -> void:
	global_position += d
	camera.global_position += d
	camera.cam.global_position += d
	get_tree().call_group("lembra_lugar", "deslocar", d)

# ---------------------------------------------------------------- água funda
const BOIA := 1.18              ## quanto do corpo fica embaixo quando boia
var imerso := 0.0               ## metros de água acima do pé
var _lamina := 0.0              ## altura da água aqui
var _t_onda := 0.0

## Quanto há de água neste ponto. Funda demais para o pé: passa a nadar, venha andando, caindo ou de um golpe.
func _ver_agua() -> void:
	var antes := imerso
	_lamina = Jogo.mundo.nivel_agua(global_position.x, global_position.z)
	imerso = maxf(0.0, _lamina - global_position.y)
	if imerso <= 0.0: return
	var prof: float = _lamina - Jogo.mundo.altura(global_position.x, global_position.z)
	if antes <= 0.05 and velocity.y < -4.0: _respingo(18, 5.0, 1.0)
	if estado in ["nadar", "morcego", "coletar", "dormindo"] or morto or velocity.y > 1.0 and estado == "livre": return
	if imerso > 1.10 and prof > Agua.FUNDA:
		_soltar_carga()
		agachado = false; _pulo = 0.0
		velocity.y *= 0.45
		_ir("nadar")
		Caderno.anotar("lugar", "nadar", "Água funda não machuca. Boio sozinho; segurando %s eu mergulho, com %s eu subo ou salto para fora. O fôlego só conta debaixo d’água." % [Acoes.icone("desviar"), Acoes.icone("pular")])

func submerso() -> bool: return estado == "nadar" and imerso > 1.85

func _respingo(n: int, vel: float, som := 0.6) -> void:
	Efeitos.estouro(Vector3(global_position.x, _lamina + 0.05, global_position.z), Color("#d6efe9"), n, vel, 0.055, 6.0)
	Som.tocar("nadar" if estado == "nadar" and som < 0.6 else "respingo", randf_range(0.9, 1.15), som)

## Braçada, mergulho e empuxo. Em cima o fôlego volta; embaixo ele escorre devagar e, no fim, só traz para cima.
func _nadar(dir: Vector3, delta: float) -> Vector3:
	var prof: float = _lamina - Jogo.mundo.altura(global_position.x, global_position.z)
	if imerso <= 0.0 or prof < Agua.FUNDA - 0.22 and imerso < 1.3:      # deu pé
		_ir("livre")
		return dir * VEL_ANDAR * 0.7
	var fundo := imerso > BOIA + 0.30
	var desce := (Input.is_action_pressed("desviar") or Input.is_action_pressed("agachar")) and folego > 1.0 and _t > 0.15
	var quer := 0.0
	if desce: quer = -2.7; _folego_pausa = maxf(_folego_pausa, 0.25)
	elif fundo: quer = 3.2 if Input.is_action_pressed("pular") or folego <= 1.0 else 0.9
	else: quer = clampf((imerso - BOIA) * 3.4, -1.6, 1.6) + 0.10 * sin(_t * 1.9)
	velocity.y = move_toward(velocity.y, quer, 13.0 * delta)
	if fundo: _gastar(6.5 * delta, 0.25)
	if not fundo and _t_buffer > 0.0 and _buffer == "pular" and folego > 5.0:
		# Salto de golfinho: alcança o trapiche e a pedra da margem.
		_buffer = ""; _gastar(6.0, 0.3); _respingo(14, 4.0, 0.8)
		velocity.y = 9.2; _ir("livre")
		return dir * 4.4
	if _t_buffer > 0.0 and _buffer == "interagir" and interagivel: _buffer = ""; interagivel.usar(); return Vector3.ZERO
	var rapido := Acoes.correndo() and folego > 1.0 and dir.length() > 0.3
	if dir.length() < 0.3: Acoes.parar_corrida()
	if rapido and not fundo: _gastar(Evolucao.gasto_correr() * 0.5 * delta, 0.2)
	if dir.length() > 0.1: _virar(dir, delta, 5.0)
	_t_onda -= delta * (0.4 + velocity.length() * 0.35)
	if _t_onda <= 0.0 and not fundo and velocity.length() > 1.0: _t_onda = 0.55; _respingo(4, 1.6, 0.22)
	modelo.animador.mergulho = lerpf(modelo.animador.mergulho, clampf(velocity.y / 3.0, -1.0, 1.0) if fundo or desce else 0.0, 1.0 - exp(-5.0 * delta))
	return dir * (4.5 if rapido else 3.1)

func _limites() -> void:
	var p := Vector2(global_position.x, global_position.z)
	var q: Vector2 = Jogo.terra.limitar(p, 0.475)
	if q != p:
		p = q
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
		if estado in ["livre", "coletar", "nadar"]:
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
		_escolher_recurso()
		alvo_perto = Combate.mais_perto(global_position, camera.frente(), 13.0, 32.0)

## O que está na mira: primeiro o que a mão alcança; senão, a árvore ou o veio para onde a câmera olha.
func _escolher_recurso() -> void:
	var novo: NoColeta = null
	if interagivel and interagivel.get_parent() is NoColeta: novo = interagivel.get_parent()
	elif estado in ["golpe", "coletar", "carregar"] and is_instance_valid(recurso) and recurso.vivo(): novo = recurso
	elif interagivel == null and estado == "livre":
		var nota := 1e9
		var f := camera.frente()
		for n: NoColeta in get_tree().get_nodes_in_group("coleta"):
			if n.def.ferramenta == "" or not n.vivo(): continue
			var d := n.global_position - global_position
			if absf(d.x) > 7.0 or absf(d.z) > 7.0: continue
			d.y = 0.0
			var ang := rad_to_deg(f.angle_to(d))
			if d.length() - n.raio < 5.0 and ang < 22.0 and d.length() + ang * 0.1 < nota: nota = d.length() + ang * 0.1; novo = n
	if novo != recurso:
		if is_instance_valid(recurso): recurso.realcar(false)
		recurso = novo
		if recurso: recurso.realcar(true)
