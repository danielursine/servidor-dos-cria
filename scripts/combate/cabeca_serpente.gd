class_name CabecaSerpente
extends Node3D
## Uma das cabeças da Anfisbena. É um alvo por si só, com vida, parte quebrável e ataques.

const SEG := 11

enum E {TOCA, SURGINDO, RONDA, AVISO, BOTE, BAIXA, CUSPE, HIPNOSE, MERGULHO, EMERGE, TONTA, MORTA}

var dona: Serpente
var tipo := ""
var def := {}
var vida := 1.0
var vida_max := 1.0
var raio := 1.0
var altura := 1.4
var lado := 1.0
var estados := Estados.new()
var estado := E.TOCA
var furia := false
var parte := ""
var parte_vida := 0.0
var parte_quebrada := false

var _t := 0.0
var _alvo := Vector3.ZERO      ## para onde a cabeça quer ir
var _marca := Vector3.ZERO     ## onde o ataque cai
var _segs: Array[Node3D] = []
var _cabeca: Node3D
var _boca: Node3D
var _olho: MeshInstance3D
var _mat: ShaderMaterial
var _cor := Color.WHITE
var _acertou := false
var _repete := 0
var _fase_osc := 0.0
var _lampejo := 0.0
var _cuspes := 0
var _olhares := 0
var _raiz := Vector3.ZERO

func montar(d: Serpente, t: String, cfg: Dictionary, c1: Color, c2: Color, l: float) -> void:
	dona = d
	tipo = t
	def = cfg
	lado = l
	vida = cfg.vida
	vida_max = vida
	_cor = c1
	parte = cfg.partes.keys()[0]
	parte_vida = cfg.partes[parte].vida
	_raiz = d.centro + Vector3(l * 1.3, -1.2, 0)
	_mat = Malha.material_novo(0.035)
	for i in SEG:
		var s := Node3D.new()
		d.add_child(s)
		var r := lerpf(0.95, 0.62, float(i) / SEG)
		var m := Malha.new()
		m.em(Vector3.ZERO, Vector3.ZERO, Vector3(1, 1, 1.25)).bola(r, 7, 4, c1 if i % 2 == 0 else c2)
		m.no(s).material_override = _mat
		_segs.append(s)
	_cabeca = Node3D.new()
	add_child(_cabeca)
	var m := Malha.new()
	m.em(Vector3(0, 0.12, 0.05), Vector3.ZERO, Vector3(1.05, 0.62, 1.3)).bola(0.95, 8, 5, c1)
	m.em(Vector3(0, 0.1, -1.05)).caixa(Vector3(0.95, 0.42, 0.9), c1.lightened(0.06), 0.8)
	for s: float in [-1, 1]:
		m.em(Vector3(0.5 * s, 0.62, 0.1), Vector3(35, 0, -18 * s)).cilindro(0.2, 0.0, 0.95, 5, c2)
		m.em(Vector3(0.75 * s, 0.1, 0.5), Vector3(0, -30 * s, 0)).caixa(Vector3(0.1, 0.85, 1.0), c2, 0.5)
	m.no(_cabeca).material_override = _mat
	m = Malha.new()
	for s: float in [-1, 1]:
		m.em(Vector3(0.58 * s, 0.42, -0.6)).bola(0.2, 7, 4, Color("#ffe04a") if t == "veloz" else Color("#d9a7ff"))
		m.em(Vector3(0.68 * s, 0.44, -0.72)).caixa(Vector3(0.05, 0.24, 0.05), Color("#1a0f14"))
	_olho = m.no(_cabeca)
	_olho.material_override = Malha.material_novo(0.0, {"cor_brilho": Color("#d9a7ff") if t == "hipnotica" else Color("#ffd04a")})
	_boca = Node3D.new()
	_boca.position = Vector3(0, -0.12, -0.3)
	_cabeca.add_child(_boca)
	m = Malha.new()
	m.em(Vector3(0, -0.1, -0.6)).caixa(Vector3(0.85, 0.2, 1.3), c2, 0.9)
	m.em(Vector3(0, 0.02, -0.55)).caixa(Vector3(0.6, 0.06, 1.1), Color("#c0384a"))
	m.no(_boca).material_override = _mat
	m = Malha.new()
	for s: float in [-1, 1]:
		m.em(Vector3(0.3 * s, -0.05, -1.3), Vector3(180, 0, 0)).cilindro(0.1, 0.0, 0.62 if t == "veloz" else 0.4, 5, Color("#fffbe8"))
	var pr := m.no(_cabeca)
	pr.name = "Presas"
	pr.material_override = _mat
	global_position = _raiz
	_alvo = _raiz
	visible = false
	for s in _segs: s.visible = false

func vivo() -> bool:
	return estado != E.MORTA and estado != E.TOCA and estado != E.MERGULHO and vida > 0.0

func livre() -> bool:
	return estado == E.RONDA and not estados.parado()

func _mudar(e: E, t: float) -> void:
	estado = e
	_t = t

func surgir() -> void:
	if vida <= 0.0: return
	visible = true
	for s in _segs: s.visible = true
	_mudar(E.SURGINDO, 1.4)

## Volta para a toca. Se o jogador fugiu ou caiu, a luta recomeça do zero.
func recolher(cura := false) -> void:
	if cura and not dona.derrotada:
		vida = vida_max
		furia = false
		estados.ativos.clear()
		_mat.set_shader_parameter("brilho", 0.0)
		_mat.set_shader_parameter("tom", Color.WHITE)
		if not is_in_group("alvo"): add_to_group("alvo")
		visible = true
	_mudar(E.TOCA, 0)

func enfurecer() -> void:
	furia = true
	_mudar(E.TONTA, 0.9)
	Som.tocar("rugido", 1.3)
	Jogo.principal.tremer(0.6)
	_mat.set_shader_parameter("cor_brilho", Color("#ff3a1a"))
	_mat.set_shader_parameter("brilho", 0.22)

func _ritmo() -> float:
	return 1.5 if furia else 1.15 if dona.fase() == 2 else 1.0

func atacar(j: Jogador) -> void:
	var r := Jogo.rng.randf()
	if tipo == "veloz":
		_repete = 0 if dona.fase() == 1 else 1 if not furia else 2
		if dona.fase() >= 2 and r < 0.3: _mergulhar(j)
		else: _avisar_bote(j)
	else:
		if (r < 0.42 or furia and r < 0.55) and not parte_quebrada:
			_mudar(E.HIPNOSE, 1.5 / _ritmo())
			Som.tocar("sono", 0.8)
			for i in 3:
				get_tree().create_timer(i * 0.4 / _ritmo()).timeout.connect(func() -> void:
					if is_inside_tree() and estado == E.HIPNOSE: Efeitos.anel(global_position + Vector3.DOWN * 1.4, 13.0, Color("#d9a7ff"), 0.9))
		else:
			_repete = 3 if not furia else 6
			_mudar(E.CUSPE, 0.75 / _ritmo())
			Som.tocar("aviso", 0.7)

func _avisar_bote(j: Jogador) -> void:
	_marca = j.global_position
	var d := _marca - dona.centro
	d.y = 0
	_marca = dona.centro + d.limit_length(14.0)
	_marca.y = Jogo.mundo.altura(_marca.x, _marca.z)
	var t := 0.8 / _ritmo()
	_mudar(E.AVISO, t)
	Efeitos.zona(_marca, 1.9, Color("#ff4a2a"), t)
	Som.tocar("aviso", 1.0 if not furia else 1.25)

func _mergulhar(_j: Jogador) -> void:
	_mudar(E.MERGULHO, 1.5)
	Som.tocar("rugido", 1.6, 0.6)

func _ronda(delta: float) -> Vector3:
	_fase_osc += delta * _ritmo()
	var j: Jogador = Jogo.jogador
	var d := j.global_position - dona.centro
	d.y = 0
	d = d.normalized() if d.length() > 0.5 else Vector3.BACK
	var lateral := d.cross(Vector3.UP) * lado * (2.6 + sin(_fase_osc * 1.1) * 0.9)
	return dona.centro + d * (4.2 + sin(_fase_osc * 0.8 + lado) * 0.8) + lateral + Vector3.UP * (3.1 + sin(_fase_osc * 1.7) * 0.4)

func _physics_process(delta: float) -> void:
	if estado == E.TOCA:
		if visible:
			global_position = global_position.lerp(_raiz, delta * 3.0)
			_corpo()
			if global_position.distance_to(_raiz) < 0.4:
				visible = false
				for s in _segs: s.visible = false
		return
	var j: Jogador = Jogo.jogador
	if _lampejo > 0.0:
		_lampejo -= delta * 6.0
		_mat.set_shader_parameter("lampejo", maxf(0.0, _lampejo))
	if vida > 0.0:
		var dc := estados.passar(delta)
		if dc > 0.0: _ferir(dc)
	_t -= delta
	var rapidez := 4.0 * _ritmo()
	var boca := 8.0
	var olhar := j.global_position + Vector3.UP
	var brilho := 0.0
	if estados.parado() and estado in [E.RONDA, E.AVISO, E.CUSPE, E.HIPNOSE]: _mudar(E.TONTA, 1.2)
	match estado:
		E.SURGINDO:
			_alvo = _ronda(delta)
			boca = 40.0
			if _t <= 0.0: _mudar(E.RONDA, 0)
		E.RONDA:
			_alvo = _ronda(delta)
		E.AVISO:
			# Recua e arma o bote: a boca abre, o pescoço encolhe.
			_alvo = dona.centro + (_marca - dona.centro).normalized() * 2.0 + Vector3.UP * 4.0
			boca = 45.0
			olhar = _marca
			brilho = 1.0
			if _t <= 0.0:
				_acertou = false
				_mudar(E.BOTE, 0.24)
				Som.tocar("vento_forte")
		E.BOTE:
			_alvo = _marca + Vector3.UP * 0.9
			rapidez = 22.0
			boca = 30.0
			olhar = _marca
			if not _acertou and global_position.distance_to(_marca + Vector3.UP * 0.9) < 2.0:
				_acertou = true
				Efeitos.estouro(_marca, Color("#d9773a"), 14, 5.0, 0.16)
				Jogo.principal.tremer(0.25)
				if Vector2(j.global_position.x - _marca.x, j.global_position.z - _marca.z).length() < 1.9 and j.global_position.y < _marca.y + 1.6:
					j.levar_golpe({"dano": float(def.dano) * (1.25 if furia else 1.0) * (0.75 if parte_quebrada else 1.0), "naturezas": {} if parte_quebrada else {"veneno": 0.4}, "origem": global_position, "autor": self, "empurra": 8.0})
			if _t <= 0.0 and estado == E.BOTE:
				if _repete > 0:
					_repete -= 1
					_avisar_bote(j)
				else: _mudar(E.BAIXA, 1.7 / (1.25 if furia else 1.0))
		E.BAIXA:
			# Janela para punir: a cabeça fica no chão, ao alcance.
			_alvo = _marca + Vector3.UP * 0.7
			olhar = _marca + (_marca - dona.centro).normalized() * 3.0
			if _t <= 0.0: _mudar(E.RONDA, 0)
		E.CUSPE:
			_alvo = _ronda(delta * 0.3) + Vector3.UP * 0.5
			boca = 38.0
			brilho = 1.0
			if _t <= 0.0:
				_cuspir(j)
				_repete -= 1
				if _repete <= 0: _mudar(E.BAIXA if randf() < 0.5 else E.RONDA, 1.5); _marca = _no_chao(global_position + (j.global_position - global_position) * 0.35)
				else: _t = 0.42 / _ritmo()
		E.HIPNOSE:
			_alvo = _ronda(delta * 0.2) + Vector3.DOWN * 1.0
			brilho = 2.0 + sin(_t * 20.0)
			if _t <= 0.0:
				_hipnotizar(j)
				_marca = _no_chao(global_position + (j.global_position - global_position).limit_length(3.0))
				_mudar(E.BAIXA, 1.9)
		E.MERGULHO:
			_alvo = _raiz + Vector3.DOWN * 2.0
			rapidez = 6.0
			if _t <= 0.0:
				_marca = _no_chao(j.global_position)
				var t := 1.0 / _ritmo()
				_mudar(E.EMERGE, t + 0.5)
				Efeitos.zona(_marca, 2.6, Color("#ff4a2a"), t)
				Som.tocar("aviso", 0.6)
				_acertou = false
		E.EMERGE:
			boca = 45.0
			if _t > 0.5:
				_alvo = _marca + Vector3.DOWN * 3.0
				rapidez = 12.0
				Efeitos.estouro(_marca, Color("#8a4428"), 1, 2.5, 0.14)
			else:
				_alvo = _marca + Vector3.UP * 2.2
				rapidez = 16.0
				if not _acertou:
					_acertou = true
					Efeitos.estouro(_marca, Color("#b9532a"), 24, 8.0, 0.2)
					Som.tocar("explode", 1.2, 0.7)
					Jogo.principal.tremer(0.5)
					if Vector2(j.global_position.x - _marca.x, j.global_position.z - _marca.z).length() < 2.6:
						j.levar_golpe({"dano": float(def.dano) * 1.4, "origem": _marca, "autor": self, "empurra": 10.0, "inaparavel": true})
				if _t <= 0.0: _mudar(E.BAIXA, 1.9)
		E.TONTA:
			_alvo = _no_chao(global_position) + Vector3.UP * (0.8 + sin(_t * 9.0) * 0.15)
			olhar = global_position + Vector3(sin(_t * 5.0), -0.1, cos(_t * 5.0)) * 4.0
			if _t <= 0.0: _mudar(E.RONDA, 0)
		E.MORTA:
			_alvo = _no_chao(global_position) + Vector3.UP * 0.4
			boca = 25.0
			olhar = global_position + _cabeca.global_basis * Vector3.FORWARD * 3.0
	global_position = global_position.lerp(_alvo, 1.0 - exp(-rapidez * delta))
	if olhar.distance_to(global_position) > 0.5:
		var b := Basis.looking_at(olhar - global_position, Vector3.UP)
		_cabeca.global_basis = Basis(_cabeca.global_basis.get_rotation_quaternion().slerp(b.get_rotation_quaternion(), 1.0 - exp(-9.0 * delta)))
	_boca.rotation.x = lerpf(_boca.rotation.x, -deg_to_rad(boca), 1.0 - exp(-12.0 * delta))
	_olho.material_override.set_shader_parameter("brilho", brilho)
	_corpo()

## Pescoço: curva de Bézier da toca até a nuca.
func _corpo() -> void:
	var a := _raiz
	var d := global_position + _cabeca.global_basis.z * 0.6
	var b := a + Vector3(lado * 1.5, 4.6, 0)
	var c := d + _cabeca.global_basis.z * 2.2 + Vector3.UP * 0.8
	if estado == E.EMERGE or (estado == E.BAIXA and _marca.distance_to(dona.centro) > 0.1 and _acertou and global_position.distance_to(dona.centro) > 15.0):
		a = _marca + Vector3.DOWN * 2.0; b = a + Vector3.UP * 2.0
	for i in SEG:
		var t := float(i) / SEG
		var p := a.bezier_interpolate(b, c, d, t)
		_segs[i].global_position = p
		var q := a.bezier_interpolate(b, c, d, t + 0.05)
		if q.distance_to(p) > 0.02 and absf((q - p).normalized().y) < 0.995: _segs[i].look_at(q)

func _no_chao(p: Vector3) -> Vector3:
	return Vector3(p.x, Jogo.mundo.altura(p.x, p.z), p.z)

func _cuspir(j: Jogador) -> void:
	_cuspes += 1
	Som.tocar("silvo", 1.4, 0.7)
	var de := global_position + _cabeca.global_basis * Vector3(0, 0, -1.4)
	var alvo := j.global_position + Vector3.UP * 0.6 + j.velocity * 0.35
	var v := (alvo - de).normalized() * 13.0
	if furia: v = v.rotated(Vector3.UP, randf_range(-0.3, 0.3))
	var malha := Malha.guardada("cuspe", func() -> Mesh: return Malha.new().bola(0.34, 6, 4, Color("#9a5fd0")).pronta())
	var p := Projetil.criar(malha, de, v)
	p.contra_jogador = true
	p.golpe = {"dano": float(def.dano) * 0.7, "naturezas": {"veneno": 0.7}, "origem": de, "autor": self, "empurra": 2.0}
	p.ao_acertar = func(pos: Vector3, _a: Node) -> void: Efeitos.estouro(pos, Color("#9a5fd0"), 12, 4.0)
	# Bosses ensinam formas ao usá-las: quem sobrevive ao veneno aprende a palavra.
	if _cuspes == 6 and not Magia.conhece("efeitos", "veneno"):
		Jogo.avisar(Magia.aprender("efeitos/veneno", 2), Color("#d9a7ff"))

func _hipnotizar(j: Jogador) -> void:
	Efeitos.anel(global_position, 14.0, Color("#d9a7ff"), 0.4)
	var para := global_position - j.global_position
	para.y = 0
	# Só pega quem está olhando para ela.
	if para.length() < 15.0 and rad_to_deg((-j.global_basis.z).angle_to(para)) < 75.0 and not j.invulneravel():
		j.adormecer(1.8)
		Caderno.anotar("bicho", "serpente_olho", "O olho da cabeça laranja prende quem encara. Virar as costas quebra o feitiço.")
	_olhares += 1
	if _olhares == 3 and not Magia.conhece("formas", "feixe"): Jogo.avisar(Magia.aprender("formas/feixe", 2), Color("#d9a7ff"))

func aparado() -> void:
	_repete = 0
	_mudar(E.TONTA, 2.8)
	_marca = _no_chao(global_position)
	Caderno.anotar("bicho", "serpente_aparar", "Dá para aparar a mordida. A cabeça cai tonta no chão.")

func levar_golpe(g: Dictionary) -> void:
	if not vivo(): return
	var dano := float(g.dano)
	var exposta := estado in [E.BAIXA, E.TONTA]
	if exposta: dano *= 1.35
	if g.get("pesado", false) and estado == E.HIPNOSE:
		_mudar(E.TONTA, 2.0)
	estados.aplicar_golpe(g.get("naturezas", {}), {"veneno": 1.0, "sono": 0.6, "eletrico": 0.4})
	_lampejo = 0.7
	Som.em("acerto_forte" if g.get("pesado", false) else "acerto", global_position)
	Efeitos.estouro(global_position, _cor, 9, 5.0, 0.12)
	Efeitos.golpe(global_position + (Jogo.jogador.global_position + Vector3.UP - global_position).limit_length(0.8), g)
	if not parte_quebrada and (exposta or estado == E.HIPNOSE):
		parte_vida -= dano * (1.8 if g.get("quebra", false) else 1.0)
		if parte_vida <= 0.0:
			parte_quebrada = true
			var q: Array = def.partes[parte].queda
			var cx := Jogo.jogador.global_position.lerp(global_position, 0.4)
			Queda.soltar(q[0], int(q[1]), _no_chao(cx))
			Som.tocar("racha")
			Jogo.principal.tremer(0.4)
			if parte == "presa": _cabeca.get_node("Presas").scale = Vector3(1, 0.25, 1)
			else: _olho.scale = Vector3(1, 0.3, 1)
			_mudar(E.TONTA, 2.4)
			Caderno.anotar("bicho", "serpente_parte_" + parte, "A %s da serpente quebra se bater enquanto ela está no chão. O que cai é melhor que o resto." % ("presa" if parte == "presa" else "pálpebra"))
	_ferir(dano)

func _ferir(d: float) -> void:
	vida -= d
	# Sem barra de vida: a escama escurece conforme apanha.
	_mat.set_shader_parameter("tom", Color.WHITE.lerp(Color(0.5, 0.36, 0.36), 1.0 - clampf(vida / vida_max, 0, 1)))
	if vida <= 0.0 and estado != E.MORTA:
		_mudar(E.MORTA, 0)
		_mat.set_shader_parameter("brilho", 0.0)
		remove_from_group("alvo")
		Som.tocar("rugido", 0.8)
		dona.cabeca_morreu(self)

func _ready() -> void:
	add_to_group("alvo")
