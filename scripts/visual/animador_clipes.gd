class_name AnimadorClipes
extends Animador
## Animação do aprendiz com os clipes do Quaternius (UAL1/UAL2) já passados para o corpo dele.
## O estado do jogo escolhe o clipe e o instante; o pé acompanha a ladeira por IK.
## O que não tem clipe (arco, relógio, bigorna, voo) usa a pose do Animador num corpo invisível.

## Golpe: [clipe, início, começo do dano, fim do dano, fim], em segundos do clipe.
const GOLPES := {
	"corte_d": ["Sword_Regular_Combo", 0.0, 0.18, 0.29, 0.50],
	"corte_e": ["Sword_Regular_Combo", 0.47, 0.65, 0.77, 1.02],
	"vertical": ["Sword_Regular_Combo", 1.15, 1.45, 1.62, 2.05],
	"estocada": ["Sword_Dash", 0.0, 0.20, 0.36, 0.80],
	"ascendente": ["Sword_Heavy_Combo", 0.0, 0.33, 0.52, 0.85],
	"giro": ["Sword_Heavy_Combo", 1.35, 1.70, 1.92, 2.30],
	"redemoinho": ["Sword_Heavy_Combo", 1.12, 1.62, 1.95, 2.50],
	"pesado": ["Sword_Attack", 0.0, 0.35, 0.50, 1.05],
	"investida": ["Sword_Dash", 0.0, 0.20, 0.36, 1.10],
	"contra": ["Sword_Heavy_Combo", 0.75, 1.05, 1.22, 1.60],
	"aereo": ["Sword_Attack", 0.05, 0.35, 0.50, 0.60],
}
const PASSOS := [["Walk_Loop", 0.84], ["Jog_Fwd_Loop", 4.60], ["Sprint_Loop", 7.08]]   ## clipe e velocidade natural, m/s
const PEGADA := Basis(Vector3(0, -1, 0), Vector3(0, 0, -1), Vector3(1, 0, 0))   ## arma no quadro da mão: +Y sai pelo polegar, o fio segue os nós dos dedos
const SOLTO_NO_AR := ["ar", "pular", "voar", "rolar", "caido", "derrubado", "dormir", "deslizar", "nadar"]   ## no resto os pés pisam

var mov: Movimentos
var escala := 1.0                  ## tamanho da pessoa em relação ao aprendiz
var vis := {}                      ## juntas de verdade (as do ModeloHumano)
var pega := [0.0, 0.0]             ## dedos: 0 solta, 1 fechada (direita, esquerda)

var _ix := {}
var _nos: Array[Node3D] = []
var _loc: Array[Vector3] = []
var _alvo: Array[Quaternion] = []
var _aux: Array[Quaternion] = []
var _at: Array[Quaternion] = []
var _ini: Array[Quaternion] = []
var _h := Vector3.ZERO
var _h_ini := Vector3.ZERO
var _te := 0.0                     ## tempo dentro do estado
var _tc := -1.0                    ## instante do clipe no quadro anterior, para medir o avanço
var _clipe := ""
var _k := 1.0
var _dur_k := 0.1
var _chave := ""
var _anim_arma := ""
var _p_ant := 0.0
var comp_e := 0.0                  ## arma na mão esquerda: do punho à ponta; 0 sem arma
const NADO_Y := Vector2(0.56, 0.74)   ## o clipe nada rente ao chão; aqui o corpo sobe até a lâmina
var _pulso := 0.0                  ## suaviza a mão da arma entre guarda e descanso

func ligar(m: Movimentos, juntas: Dictionary) -> void:
	mov = m; vis = juntas
	for i in mov.ossos.size():
		_ix[mov.ossos[i]] = i
		_nos.append(juntas[mov.ossos[i]])
		_loc.append((juntas[mov.ossos[i]] as Node3D).position)
	for l: Array in [_alvo, _aux, _at, _ini]: l.resize(mov.ossos.size()); l.fill(Quaternion.IDENTITY)

func passar(estado: String, vel: float, delta: float, prog: float, anim: String) -> void:
	alerta -= delta
	_vel_l(vel, delta)
	_golpe_no_ar = anim in ["aereo", "mergulho"]
	_anim_arma = anim
	var ch := estado + anim if estado == "golpe" else ("livre" if estado in ["parado", "andar"] else estado)
	if ch != _chave or estado == "golpe" and prog < _p_ant - 0.3:
		if _chave != "":
			_ini = _at.duplicate(); _h_ini = _h; _k = 0.0
			_marcar_pes(estado)
			_dur_k = float(PASSAGEM.get(estado, 0.18 if _chave != "rolar" else 0.16))
			if estado == "golpe": _dur_k = 0.07
			elif estado == "livre" or ch == "livre": _dur_k = 0.20
		_chave = ch; _te = 0.0; _clipe = ""; _tc = -1.0
	_p_ant = prog
	_te += delta
	passo = -1.0
	var h := _h
	var com_clipe := _escolher(estado, delta, prog, anim)
	if com_clipe:
		# Com cesta, caixa ou haste as mãos já têm serviço: os braços vêm da pose que as segura.
		if (segura != "" or empunha == "haste") and estado in ["parado", "andar", "conversar"] and _vel < 2.6:
			var corpo := _alvo.duplicate(); var hc := _hq; var tp := tempo; var fa := fase; var ve := _vel
			_emprestar(estado, vel, delta, prog, anim)
			for n: String in ["braco_e", "ante_e", "mao_e", "braco_d", "ante_d", "mao_d"]: corpo[_ix[n]] = _alvo[_ix[n]]
			_alvo.assign(corpo); _hq = hc; tempo = tp; fase = fa; _vel = ve
		tempo += delta
		h = _hq * escala
		if curvado > 0.0 and estado != "caido" and estado != "derrubado":
			_alvo[_ix.tronco] = _alvo[_ix.tronco] * Quaternion(Vector3.RIGHT, deg_to_rad(-curvado))
			_alvo[_ix.pescoco] = _alvo[_ix.pescoco] * Quaternion(Vector3.RIGHT, deg_to_rad(curvado * 0.8))
	else: h = _emprestar(estado, vel, delta, prog, anim)
	# Passagem: parte da pose exata em que estava.
	_k = minf(1.0, _k + delta / maxf(_dur_k, 0.01))
	var k := _k * _k * (3.0 - 2.0 * _k)
	for i in _at.size(): _at[i] = _ini[i].slerp(_alvo[i], k) if k < 1.0 else _alvo[i]
	_h = _h_ini.lerp(h, k) if k < 1.0 else h
	_h_alvo = h
	_molas(estado, delta)
	_escrever(estado, delta)

var _hq := Vector3.ZERO
var _h_alvo := Vector3.ZERO
var _golpe_no_ar := false
var _trava: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]      ## correção do pé de apoio, no mundo
var _sola_ant: Array[Vector3] = [Vector3.INF, Vector3.INF]     ## onde a sola estava apoiada, sem a correção
var _sola_qual: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]  ## que ponto da sola era, no quadro do pé
var _passo_troca: Array[Vector3] = [Vector3.INF, Vector3.INF]  ## tornozelos no começo da passagem, no mundo

func _vel_l(vel: float, delta: float) -> void: _vel = lerpf(_vel, vel, 1.0 - exp(-14.0 * delta))

func _toca(nome: String, t: float) -> void:
	_hq = mov.ler(nome, t, _alvo)
	if _clipe == nome and _tc >= 0.0 and t >= _tc: passo = mov.avanco(nome, _tc, t) * escala
	elif _clipe != nome: passo = 0.0
	_clipe = nome; _tc = t

func _mistura(nome: String, t: float, k: float, de := 0, ate := 99) -> void:
	if k <= 0.001: return
	var h := mov.ler(nome, t, _aux)
	for i in _alvo.size():
		if i >= de and i < ate: _alvo[i] = _alvo[i].slerp(_aux[i], k)
	if de == 0: _hq = _hq.lerp(h, k)

func _pisa(estado: String) -> bool: return not (estado in SOLTO_NO_AR or estado == "golpe" and _golpe_no_ar)

func deslocar(d: Vector3) -> void:
	super(d)
	for i in 2: _sola_ant[i] += d; _passo_troca[i] += d      # INF continua INF

## Guarda onde os pés estão, para a passagem dar um passo em vez de arrastar.
func _marcar_pes(estado: String) -> void:
	_passo_troca = [Vector3.INF, Vector3.INF]
	var corpo: Node3D = vis.quadril.get_parent()
	if not corpo.is_inside_tree() or not _pisa(estado) or estado == "pouso" or _vel > 2.2: return
	for i in 2:
		var t := _no_corpo_vis(vis["pe_d" if i == 0 else "pe_e"])
		if t.origin.y + _sola(t.basis.orthonormalized()).y < 0.05: _passo_troca[i] = corpo.global_transform * (t.origin - Vector3.UP * _ladeira[i])

## Escolhe clipe e instante. Falso quando não há clipe para este estado.
func _escolher(estado: String, delta: float, prog: float, anim: String) -> bool:
	var luta := empunha in ["martelo", "lamina"]
	match estado:
		"parado", "andar":
			var a := smoothstep(0.15, 0.9, _vel)
			_toca("Idle_Loop", tempo)
			_pulso = move_toward(_pulso, 1.0 if alerta > 0.0 and luta else 0.0, delta * 4.0)
			_mistura("Sword_Idle", tempo, smoothstep(0.0, 1.0, _pulso))
			if a > 0.0: _andar(delta, a)
			passo = -1.0
			return true
		"golpe" when bracos.tipo != "" and anim in ["disparo", "besta"]:
			# Quem atira é o tronco e os braços (BracosDeArma); as pernas seguem andando ou paradas em guarda.
			_toca("Idle_Loop", tempo); _mistura("Sword_Idle", tempo, 0.35)
			var a := smoothstep(0.15, 0.9, _vel)
			if a > 0.0: _andar(delta, a)
			passo = -1.0
			return true
		"golpe":
			var esquerda := anim.ends_with("~")      # o mesmo golpe, dado pela outra mão
			anim = anim.trim_suffix("~")
			if not GOLPES.has(anim) or not luta and anim != "corte_d" and anim != "corte_e": return false
			var g: Array = GOLPES["pesado" if forte and anim == "vertical" else anim]
			var t: float
			if prog < janela.x: t = lerpf(g[1], g[2], prog / maxf(janela.x, 0.01))
			elif prog < janela.y: t = lerpf(g[2], g[3], (prog - janela.x) / maxf(janela.y - janela.x, 0.01))
			else: t = lerpf(g[3], g[4], (prog - janela.y) / maxf(1.0 - janela.y, 0.01))
			_toca(g[0], t)
			if esquerda: _espelhar()
			if anim == "aereo":   # pernas no salto, tronco no golpe
				var h := mov.ler("Jump_Start", 0.80, _aux); _hq = h
				for i in _alvo.size():
					if i == 0 or mov.ossos[i].begins_with("coxa") or mov.ossos[i].begins_with("canela") or mov.ossos[i].begins_with("pe_") or mov.ossos[i].begins_with("ponta"): _alvo[i] = _aux[i]
				passo = -1.0
			return true
		"agachado":
			_toca("Crouch_Idle_Loop", fposmod(tempo, 2.93))
			var a := smoothstep(0.10, 0.7, _vel)
			var metros := mov.avanco("Crouch_Fwd_Loop", 0.0, 1.9999) * escala
			fase = fposmod(fase + _vel * delta / metros, 1.0)
			_mistura("Crouch_Fwd_Loop", fase * 2.0, a)
			passo = -1.0
			return true
		"deslizar":
			if prog < 0.58: _toca("Slide_Start", lerpf(0.06, 0.83, prog / 0.58))
			elif prog < 0.72: _toca("Slide_Loop", (prog - 0.58) * 2.0)
			else: _toca("Slide_Exit", lerpf(0.0, 0.42, (prog - 0.72) / 0.28))
			passo = -1.0
			return true
		"nadar":
			var a := smoothstep(0.25, 1.6, _vel)
			_toca("Swim_Idle_Loop", tempo)
			fase = fposmod(fase + delta * (0.55 + _vel * 0.10), 1.0)
			_mistura("Swim_Fwd_Loop", fase * mov.duracao("Swim_Fwd_Loop"), a)
			_hq.y += lerpf(NADO_Y.x, NADO_Y.y, a)
			if absf(mergulho) > 0.02: _alvo[0] = Quaternion(Vector3.RIGHT, mergulho * 0.75 * a) * _alvo[0]
			passo = -1.0
			return true
		"cravar": _toca("Sword_Attack", lerpf(0.50, 1.15, prog)); passo = 0.0; return true
		"rolar": _toca("Roll", lerpf(0.16, 1.08, prog)); return true
		"pular": _toca("Jump_Start", minf(0.28 + _te * 2.4, 0.42)); passo = -1.0; return true
		"ar":
			var sobe := clampf(1.0 - vy / 8.2, 0.0, 1.0)
			var cai := clampf(-vy / 9.0, 0.0, 1.0)
			_toca("Jump_Start", 0.42 + 0.38 * sobe + 0.50 * cai)
			_mistura("Jump_Loop", tempo, smoothstep(7.0, 13.0, -vy))
			passo = -1.0
			return true
		"pouso": _toca("Jump_Land", lerpf(0.08, 0.62 + 0.25 * peso_pouso, prog)); passo = -1.0; return true
		"aparar":
			var t := minf(_te * 1.5, 0.30) + 0.10 * (0.5 - 0.5 * cos(maxf(_te - 0.2, 0.0) * 2.6))
			_toca("Sword_Block", t); passo = -1.0; return luta or bracos.tipo != "" or bracos.escudo
		"correr_medo":
			_mistura("Idle_Loop", tempo, 1.0); _toca("Idle_Loop", tempo); _andar(delta, 1.0); passo = -1.0
			# Mãos para cima, correndo sem olhar para trás.
			for l: Array in [["braco_d", 1.0], ["braco_e", -1.0]]: _alvo[_ix[l[0]]] = Quaternion.from_euler(Vector3(deg_to_rad(148.0 + 10.0 * sin(tempo * 13.0 + float(l[1]))), 0, deg_to_rad(18.0 * float(l[1])))) 
			return true
		"dano":
			_toca("Hit_Chest", minf(_te * 0.85, 0.33)); passo = -1.0
			# O clipe é discreto demais para a câmera do jogo: o tranco dobra o tronco para trás e afunda o joelho.
			var tranco := smoothstep(0.0, 0.07, _te) * (1.0 - smoothstep(0.12, 0.40, _te))
			for x: Array in [["tronco", 17.0], ["peito", 15.0], ["pescoco", -14.0]]:
				_alvo[_ix[x[0]]] = _alvo[_ix[x[0]]] * Quaternion(Vector3.RIGHT, deg_to_rad(float(x[1]) * tranco))
			_alvo[_ix.braco_e] = _alvo[_ix.braco_e] * Quaternion(Vector3.FORWARD, deg_to_rad(28.0 * tranco))
			_hq.y -= 0.07 * tranco; _hq.z += 0.05 * tranco
			return true
		"derrubado":
			if _te < 0.83: _toca("Hit_Knockback", _te)
			else: _toca("LayToIdle", minf((_te - 0.83) * 1.5, 1.53)); passo = 0.0
			return true
		"caido": _toca("Death01", minf(_te * 1.1, 2.4)); return true
		"coletar":
			if ferramenta != "machado": return false
			# O golpe pega em 0,55 do progresso; antes disso a arma recua.
			var t := lerpf(0.30, 0.967, smoothstep(0.0, 0.42, prog)) if prog < 0.42 else (lerpf(0.0, 0.15, (prog - 0.42) / 0.13) if prog < 0.55 else lerpf(0.15, 0.36, (prog - 0.55) / 0.45))
			_toca("TreeChopping_Loop", t); passo = -1.0; return true
		"pegar": _toca("PickUp_Table", prog * 0.83); passo = -1.0; return true
		"lancar": _toca("OverhandThrow", lerpf(0.12, 0.75, prog)); passo = -1.0; return true
		"sentado": _toca("Sitting_Idle_Loop", tempo); passo = -1.0; return true
		"conversar": _toca("Idle_Talking_Loop", tempo); passo = -1.0; return true
	return false

## Troca a pose de lado: cada junta recebe a da outra mão, refletida no plano do meio do corpo.
func _espelhar() -> void:
	for i in _alvo.size(): _aux[i] = _alvo[i]
	for i in _alvo.size():
		var n: String = mov.ossos[i]
		var par: String = n.trim_suffix("_d") + "_e" if n.ends_with("_d") else n.trim_suffix("_e") + "_d" if n.ends_with("_e") else n
		var q := _aux[_ix[par]]
		_alvo[i] = Quaternion(q.x, -q.y, -q.z, q.w)
	_hq.x = -_hq.x

## Anda, trota e dispara com os pés no mesmo compasso; a passada segue a velocidade do corpo.
func _andar(delta: float, a: float) -> void:
	var i := 0 if _vel < PASSOS[1][1] * 0.72 else 1
	var k := smoothstep(1.0, 2.9, _vel) if i == 0 else smoothstep(PASSOS[1][1], PASSOS[2][1], _vel)
	var c0: String = PASSOS[i][0]; var c1: String = PASSOS[i + 1][0]
	var metros: float = lerpf(mov.avanco(c0, 0.0, mov.duracao(c0) * 0.9999), mov.avanco(c1, 0.0, mov.duracao(c1) * 0.9999), k) * escala
	var ant := fase
	fase = fposmod(fase + _vel * delta / metros, 1.0)
	if ant < 0.05 and fase >= 0.05: pisou.emit("e")
	elif ant < 0.55 and fase >= 0.55: pisou.emit("d")
	_mistura(c0, fase * mov.duracao(c0), a)
	_mistura(c1, fase * mov.duracao(c1), a * k)

## Sem clipe: o Animador antigo posa o corpo invisível e a pose passa para as juntas de verdade.
func _emprestar(estado: String, vel: float, delta: float, prog: float, anim: String) -> Vector3:
	super.passar(estado, vel, delta, prog, anim)
	for n: String in ["quadril", "tronco", "peito", "braco_e", "ante_e", "mao_e", "coxa_e", "canela_e", "pe_e", "braco_d", "ante_d", "mao_d", "coxa_d", "canela_d", "pe_d"]:
		_alvo[_ix[n]] = (j[n].basis as Basis).get_rotation_quaternion()
	var c: Quaternion = (j.cabeca.basis as Basis).get_rotation_quaternion()
	var meio := Quaternion.IDENTITY.slerp(c, 0.4)
	_alvo[_ix.pescoco] = meio; _alvo[_ix.cabeca] = meio.inverse() * c
	for n: String in ["ombro_e", "ombro_d", "ponta_e", "ponta_d"]: _alvo[_ix[n]] = Quaternion.IDENTITY
	if empunha != "":
		# A arma manda na mão, até onde o punho dobra.
		var ante := _no_corpo(j.ante_d).basis.get_rotation_quaternion()
		var quer := ante.inverse() * (_no_corpo(punho_d).basis.orthonormalized() * assento.inverse() * PEGADA.inverse()).get_rotation_quaternion()
		var ang := quer.get_angle(); if ang > PI: ang = TAU - ang
		_alvo[_ix.mao_d] = Quaternion.IDENTITY.slerp(quer, minf(1.0, deg_to_rad(65.0) / maxf(ang, 0.01)))
	return j.quadril.position

## Aterrissagem, arrancada e curva pesam no corpo por cima do clipe.
func _molas(estado: String, delta: float) -> void:
	if estado in ["parado", "andar", "pouso", "golpe"]:
		_mola_v += (-_mola * 260.0 - _mola_v * 22.0) * delta
		_mola = clampf(_mola + _mola_v * delta, -0.26, 0.05)
	else: _mola = move_toward(_mola, 0.0, delta); _mola_v = 0.0
	var corpo: Node3D = vis.quadril.get_parent()
	var g := corpo.global_rotation.y if corpo.is_inside_tree() else 0.0
	var livre := estado in ["parado", "andar"]
	var quer := clampf(angle_difference(_rumo, g) / maxf(delta, 0.001) * _vel * 0.30, -12.0, 12.0) if livre else 0.0
	_rumo = g
	_curva = lerpf(_curva, quer, 1.0 - exp(-8.0 * delta))
	_estado = "livre" if livre else ""
	_sentir(corpo, delta)

func _escrever(estado: String, delta: float) -> void:
	var q0 := _at[0]
	var inclina := Quaternion.from_euler(Vector3(deg_to_rad(-_inercia.x * 0.8), 0, deg_to_rad(_curva - _inercia.y)))
	var tr := _at[1]
	if inclina.get_angle() > 0.002: tr = q0.inverse() * inclina * q0 * tr
	for i in _nos.size(): _nos[i].quaternion = _at[i]
	_nos[1].quaternion = tr
	var hq := _h
	if _pisa(estado): hq = _plantar(estado, delta, q0, hq)
	else:
		_sola_ant = [Vector3.INF, Vector3.INF]; _trava = [Vector3.ZERO, Vector3.ZERO]; _passo_troca = [Vector3.INF, Vector3.INF]
		if _k < 1.0:   # na saída do chão a perna estica antes de o corpo subir: quem cede é o quadril
			var fundo := 0.0
			for l: String in ["_d", "_e"]:
				var pe := _pe_da(_at, hq, l)
				fundo = minf(fundo, pe.origin.y + _sola(pe.basis, _at[_ix["ponta" + l]]).y)
			hq.y -= fundo
	vis.quadril.position = hq
	var m := 1.0 - exp(-34.0 * delta)
	if escala != 1.0: _dedos_e_arma(estado, delta); return
	vis.martelo.quaternion = vis.martelo.quaternion.slerp(_martelo_livre(), m)
	var ce := _nos[_ix.coxa_e].quaternion * Vector3.DOWN
	vis.relogio.quaternion = vis.relogio.quaternion.slerp(Quaternion(Vector3.RIGHT, maxf(0.0, asin(clampf(-ce.z, -1.0, 1.0))) * 0.72), m)
	_dedos_e_arma(estado, delta)
	bracos.passar(estado, delta)

func _dedos_e_arma(estado: String, delta: float) -> void:
	var armado := empunha in ["martelo", "lamina", "haste", "arco"]
	pega[0] = lerpf(pega[0], 1.0 if armado else (0.55 if _vel > 2.0 or estado in ["golpe", "rolar"] else 0.0), 1.0 - exp(-20.0 * delta)) if not armado else 1.0
	pega[1] = lerpf(pega[1], 0.75 if _vel > 2.0 or estado in ["golpe", "aparar"] or alerta > 0.0 and luta_pronta() else 0.12, 1.0 - exp(-14.0 * delta))
	if bracos.escudo or bracos.tipo != "": pega[1] = 1.0
	if bracos.tipo == "arco": pega[0] = lerpf(0.25, 0.80, bracos.mira) * (1.0 - 0.6 * bracos.solta)
	elif armado: _mao_da_arma(estado, vis.mao_d, punho_vis, comp)
	if comp_e > 0.0 and bracos.tipo == "": pega[1] = 1.0; _mao_da_arma(estado, vis.mao_e, vis.punho_e, comp_e)

## O martelo da cintura acompanha a coxa que sobe e abre para fora até o cabo passar por ela.
const CABO := Vector3(0.091, -0.461, 0.086)   ## do gancho no cinto à ponta do cabo
func _martelo_livre() -> Quaternion:
	var qc := _nos[_ix.coxa_d].quaternion
	var a := _loc[_ix.coxa_d]
	var b := a + qc * _loc[_ix.canela_d] * 1.1
	var gancho: Vector3 = vis.martelo.position
	var sobe := asin(clampf(-(qc * Vector3.DOWN).z, -1.0, 1.0))
	var q := Quaternion(Vector3.RIGHT, sobe * (0.55 if sobe > 0.0 else 0.35))
	var tq: Transform3D = Transform3D(_nos[0].basis, vis.quadril.position)
	for i in 18:
		var livre := (tq * (gancho + q * CABO)).y > 0.04
		for t: float in [0.45, 0.72, 1.0]:
			var p := gancho + q * (CABO * t)
			if p.distance_to(Geometry3D.get_closest_point_to_segment(p, a, b)) < 0.158: livre = false; break
		if livre: break
		q = Quaternion(Vector3.BACK, deg_to_rad(5.0)) * q
	return q

func luta_pronta() -> bool: return empunha in ["martelo", "lamina"]

## Tornozelo e pé de uma pose, no espaço do corpo.
func _pe_da(pose: Array[Quaternion], h: Vector3, l: String) -> Transform3D:
	var g := pose[0] * pose[_ix["coxa" + l]]
	var o := h + pose[0] * _loc[_ix["coxa" + l]] + g * _loc[_ix["canela" + l]]
	g = g * pose[_ix["canela" + l]]
	o += g * _loc[_ix["pe" + l]]
	return Transform3D(Basis(g * pose[_ix["pe" + l]]), o)

## Ponto mais baixo da sola, a partir do tornozelo: calcanhar, bola do pé ou ponta (que dobra).
func _sola(b: Basis, dobra := Quaternion.IDENTITY) -> Vector3:
	var calc := b * Vector3(0, -float(med.altura), float(med.calcanhar))
	var bola := b * Vector3(0, -float(med.altura), -0.145 * escala)
	var ponta := b * (Vector3(0, 0.035 * escala - float(med.altura), -0.145 * escala) + dobra * Vector3(0, -0.035 * escala, 0.145 * escala - float(med.ponta) * 0.96))
	var r := calc if calc.y < bola.y else bola
	return ponta if ponta.y < r.y else r

## Pé de apoio não desliza nem afunda. Parado, quem troca de base dá um passo; na ladeira o pé
## acompanha o terreno, e se a perna não alcança quem desce é o quadril.
func _plantar(estado: String, delta: float, q0: Quaternion, hq: Vector3) -> Vector3:
	var corpo: Node3D = vis.quadril.get_parent()
	var no_mundo := corpo.global_transform if corpo.is_inside_tree() else Transform3D.IDENTITY
	var para_mim := no_mundo.affine_inverse()
	var alvos: Array[Vector3] = []
	var baixa := 0.0
	var cmp := float(med.coxa) + float(med.canela)
	for i in 2:
		var l := "_d" if i == 0 else "_e"
		var pe := _pe_da(_at, hq, l)
		var dobra := _at[_ix["ponta" + l]]
		var torn := pe.origin
		if _k < 1.0 and _passo_troca[i] != Vector3.INF:
			# Um pé de cada vez sai de onde estava e pousa onde a pose nova pede.
			var quer := _pe_da(_alvo, _h_alvo, l).origin
			var de := para_mim * _passo_troca[i]
			var primeiro := (i == 0) == (_passo_troca[0].distance_to(no_mundo * _pe_da(_alvo, _h_alvo, "_d").origin) >= _passo_troca[1].distance_to(no_mundo * _pe_da(_alvo, _h_alvo, "_e").origin))
			var kf := clampf(_k / 0.62 if primeiro else (_k - 0.38) / 0.62, 0.0, 1.0)
			var plano := Vector2(quer.x - de.x, quer.z - de.z).length()
			torn = de.lerp(quer, smoothstep(0.0, 1.0, kf)) + Vector3.UP * sin(PI * kf) * minf(0.10, plano * 0.35)
			_trava[i] = Vector3.ZERO
			_sola_ant[i] = Vector3.INF
		else:
			# Trava: o que a sola andaria no chão neste quadro é devolvido ao pé.
			var sola := torn + _sola(pe.basis, dobra)
			var w := no_mundo * sola
			if sola.y < 0.028:
				if _sola_ant[i] != Vector3.INF:
					var d: Vector3 = w - (no_mundo * (torn + pe.basis * _sola_qual[i]))
					var antes: Vector3 = _sola_ant[i] + d      # se o apoio rolou do calcanhar para a ponta, segue a ponta
					var volta := antes - w; volta.y = 0.0
					if volta.length() < (0.16 if _vel < 2.5 else _vel * delta * 0.72): _trava[i] += volta      # mais que isso é o pé ainda chegando
				_trava[i] = _trava[i].limit_length(0.17)
			else: _trava[i] = _trava[i] * exp(-13.0 * delta)
			var ponta := _sola(pe.basis, dobra)
			_sola_qual[i] = pe.basis.inverse() * ponta
			_sola_ant[i] = w if sola.y < 0.028 else Vector3.INF
			torn += para_mim.basis * _trava[i]
		torn.y += maxf(0.0, 0.002 - (torn.y + _sola(pe.basis, dobra).y))
		_ladeira[i] = lerpf(_ladeira[i], _desnivel(corpo, torn), 1.0 - exp(-18.0 * delta))
		torn.y += _ladeira[i]
		alvos.append(torn)
		var a2 := hq + q0 * _loc[_ix["coxa" + l]] + Vector3.UP * _mola
		var plano2 := Vector2(torn.x - a2.x, torn.z - a2.z).length()
		var al := cmp * 0.998
		if plano2 < al and torn.y < _ladeira[i] + float(med.altura) + 0.05: baixa = maxf(baixa, a2.y - torn.y - sqrt(al * al - plano2 * plano2))
	_desce = lerpf(_desce, clampf(baixa, 0.0, 0.3), 1.0 - exp(-24.0 * delta))
	hq.y += _mola - _desce
	for i in 2: _perna_ik("_d" if i == 0 else "_e", q0, hq, alvos[i])
	return hq

## Leva o tornozelo ao alvo guardando o joelho, a torção e o pé como o clipe deixou.
func _perna_ik(l: String, q0: Quaternion, hq: Vector3, alvo: Vector3) -> void:
	var nc := _nos[_ix["coxa" + l]]; var nn := _nos[_ix["canela" + l]]; var np := _nos[_ix["pe" + l]]
	var gc := q0 * nc.quaternion; var gn := gc * nn.quaternion; var gp := gn * np.quaternion
	var anca := hq + q0 * _loc[_ix["coxa" + l]]
	var a := float(med.coxa); var b := float(med.canela)
	var v := alvo - anca
	var d := clampf(v.length(), absf(a - b) + 0.03, (a + b) * 0.9995)
	var n := v.normalized()
	var polo := gc * Vector3.DOWN
	polo -= n * polo.dot(n)
	if polo.length() < 0.03: polo = gc * Vector3.FORWARD; polo -= n * polo.dot(n)
	polo = polo.normalized()
	var x := (a * a - b * b + d * d) / (2.0 * d)
	var joelho := n * x + polo * sqrt(maxf(a * a - x * x, 0.0))
	var gc2 := Quaternion(gc * Vector3.DOWN, joelho.normalized()) * gc
	var gn2 := Quaternion(gn * Vector3.DOWN, (n * d - joelho).normalized()) * gn
	nc.quaternion = (q0.inverse() * gc2).normalized()
	nn.quaternion = (gc2.inverse() * gn2).normalized()
	np.quaternion = (gn2.inverse() * gp).normalized()

## Em descanso a arma pende para o chão; nunca risca o piso.
func _mao_da_arma(estado: String, m: Node3D, punho: Node3D, tam: float) -> void:
	if empunha == "haste" and escala != 1.0 and estado in ["parado", "andar", "conversar"]:
		# Lança, vassoura e cajado em pé, com a ponta para fora do rosto.
		var gh := _no_corpo_vis(m).basis.orthonormalized()
		var reta := Quaternion((gh * PEGADA.y).normalized(), Vector3(0.13, 1.0, -0.05).normalized())
		m.quaternion = (m.quaternion * (gh.inverse() * Basis(reta) * gh).get_rotation_quaternion()).normalized()
	if bracos.tipo == "besta": return
	if estado in ["parado", "andar"] and empunha != "arco":
		# Correndo, a arma vai baixa e para trás; em guarda, fica como o clipe pede.
		var corre := smoothstep(1.2, 3.4, _vel)
		var giro := lerpf(34.0 * (1.0 - smoothstep(0.0, 1.0, _pulso)), 78.0, corre)
		if empunha != "haste": m.quaternion = m.quaternion * Quaternion(Vector3.RIGHT, deg_to_rad(-giro * _k))
	if tam <= 0.0 or estado in ["ar", "pular", "voar"]: return
	var t := _no_corpo_vis(m)
	var gb := t.basis.orthonormalized()
	var dir := gb * PEGADA.y
	var cabo := t * punho.position
	var piso := folga + 0.02
	if cabo.y + dir.y * tam >= piso: return
	var y := clampf((piso - cabo.y) / tam, -0.98, 0.98)
	var plano := Vector2(dir.x, dir.z)
	plano = (plano.normalized() if plano.length() > 0.05 else Vector2(0, -1)) * sqrt(1.0 - y * y)
	var giro := Quaternion(dir.normalized(), Vector3(plano.x, y, plano.y).normalized())
	m.quaternion = (m.quaternion * (gb.inverse() * Basis(giro) * gb).get_rotation_quaternion()).normalized()

var punho_vis: Node3D
var bracos := BracosDeArma.new(self)

## O pé como está desenhado agora, no espaço do corpo.
func _pe_vis(l: String) -> Transform3D: return _no_corpo_vis(_nos[_ix["pe" + l]])

func _no_corpo_vis(n: Node3D) -> Transform3D:
	var t := n.transform
	var p := n.get_parent()
	var corpo: Node = vis.quadril.get_parent()
	while p != corpo:
		t = p.transform * t
		p = p.get_parent()
	return t
