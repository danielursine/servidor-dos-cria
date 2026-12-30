class_name NoColeta
extends Node3D
## Árvore, veio, planta... tudo descrito em dados/coleta.json.
## Apanha com a ferramenta certa, ou devagar com qualquer coisa que bata.

var id := ""
var def := {}
var vida := 1.0
var raio := 0.7
var altura := 2.0
var _corpo: StaticBody3D
var _malha: MeshInstance3D
var _renasce := 0.0
var _longe: MeshInstance3D
var _escala := Vector3.ONE
var _cantos: PackedVector3Array
var variante := 0
var tamanho := 1.0
var no_bosque := -1            ## qual imagem de longe é esta árvore

const PERTO := 20.0
var perto := 0.0               ## de onde até onde o Canteiro desenha este nó
var longe := 45.0
var inter: Interagivel
var _giro := 0.0
var _tw: Tween
var _traco: MeshInstance3D
var _ferida: MeshInstance3D
var _toco: MeshInstance3D
var _fendas: Array[MeshInstance3D] = []

func montar(tipo: String, semente: int) -> void:
	id = tipo
	def = Dados.coleta[tipo]
	vida = def.vida
	var v := semente % (Natureza.VARIANTES if def.forma == "arvore" else 2)
	variante = v
	var prata: bool = Jogo.mundo.id == "mercurio"
	var arvore: bool = def.forma == "arvore"
	var solido: bool = def.ferramenta != ""
	var tam := (0.88 + (semente % 7) * 0.07) if arvore else (0.72 + (semente * 13 % 11) * 0.07 if solido else 0.9 + (semente % 5) * 0.08)
	_malha = MeshInstance3D.new()
	_giro = fposmod(semente * 1.7, TAU)
	var coracao: bool = def.get("coracao", false)
	# A murta mostra o coração para quem vem do meio do mapa.
	if coracao: _giro = atan2(-position.x, -position.z) + (semente % 40 - 20) * 0.017
	_malha.rotation.y = _giro
	_malha.scale = Vector3.ONE * tam
	_escala = _malha.scale
	tamanho = tam
	add_child(_malha)
	var chave := "coleta_%s_%d" % [tipo, v]
	var tx: Array = def.get("pinturas", ["", ""])
	if arvore:
		_malha.mesh = Malha.guardada(chave, func() -> Mesh: return Natureza.arvore_coracao(v) if coracao else Natureza.arvore(v, prata, tx[0], tx[1]))
		_malha.material_override = Malha.guardado("vento_copa", func() -> Material: return Malha.material_novo(0.0, {"vento": 0.016}))
		# De perto a árvore inteira; no meio a simples; longe, uma imagem (ver Bosque).
		_longe = MeshInstance3D.new()
		_longe.mesh = Malha.guardada(chave + "l", func() -> Mesh: return Natureza.arvore_coracao(v, true) if coracao else Natureza.arvore(v, prata, tx[0], tx[1], true))
		_longe.material_override = _malha.material_override
		_longe.visibility_range_end = Bosque.LONGE
		_malha.add_child(_longe)
		raio = 0.42 * tam
	elif solido:
		var par: Array = Malha.guardado(chave + "p", func() -> Array: return Natureza.rocha(v, def.forma, def.cores.map(func(x: String) -> Color: return Color(x)), prata))
		_malha.mesh = par[0]
		raio = 0.9 * tam
		_cantos = par[1]
	else:
		_malha.mesh = Malha.guardada(chave, func() -> Mesh: return Natureza.planta(v, def.forma, def.cores))
		_malha.material_override = Malha.guardado("vento_planta", func() -> Material: return Malha.material_novo(0.0, {"vento": 0.12}))
		_malha.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		raio = 0.3
	if solido:
		_corpo = StaticBody3D.new()
		_corpo.rotation.y = _malha.rotation.y
		var cs := CollisionShape3D.new()
		if arvore:
			var cil := CylinderShape3D.new()
			cil.radius = raio
			cil.height = 4.0
			cs.shape = cil
			cs.position.y = 2.0
			var copa := StaticBody3D.new()     # a copa segura a câmera, não o jogador
			copa.collision_layer = 8
			var cc := CollisionShape3D.new()
			var esf := SphereShape3D.new()
			esf.radius = 2.0 * tam
			cc.shape = esf
			cc.position.y = (3.25 + v * 0.22) * tam
			copa.add_child(cc)
			if coracao:
				# Duas bolas, uma em cada asa do coração: a câmera não entra na flor.
				esf.radius = 1.45 * tam
				cc.position = Vector3(1.05, 3.9, 0) * tam
				var c2 := CollisionShape3D.new()
				c2.shape = esf; c2.position = Vector3(-1.05, 3.9, 0) * tam
				copa.add_child(c2)
			_corpo.add_child(copa)
		else:                                  # a pedra bloqueia com a própria forma
			var cv := ConvexPolygonShape3D.new()
			var pts := PackedVector3Array()
			for q: Vector3 in _cantos: pts.append(q * tam)
			cv.points = pts
			cs.shape = cv
		_corpo.add_child(cs)
		add_child(_corpo)
	_acender()
	inter = Interagivel.criar(self, Vector3.ZERO, _rotulo, _usar, raio + 1.5)
	add_to_group("coleta")
	alcance(int(Jogo.grafico.grama))

## Planta que brilha: auréola fraca, luz curta e esporo subindo. Apaga ao ser colhida.
func _acender() -> void:
	if not def.get("brilha", false): return
	var cor := Color(def.cores[1 + variante % 2])
	Jogo.mundo.ambiente.acender(self, Vector3.UP * 0.4, cor, 0.0, 0.55, 3.6, 0.0, 1.5)
	Jogo.mundo.ambiente.esporear(self, Vector3.ZERO, cor.lightened(0.25))

## Até onde o detalhe aparece, pela qualidade: árvore inteira de perto, pedra e planta miúda.
func alcance(q: int) -> void:
	if is_instance_valid(_longe):
		var p: float = PERTO * [0.55, 0.8, 1.0][q]
		_malha.visibility_range_end = p
		_longe.visibility_range_begin = p
		perto = p
		longe = Bosque.LONGE
	else:
		longe = ([55.0, 70.0, 85.0] if def.ferramenta != "" else [26.0, 36.0, 45.0])[q]
		_malha.visibility_range_end = longe

## Quem o Canteiro desenha em grupo enquanto ninguém mexe: a malha simples da árvore, ou o nó todo.
func em_grupo() -> MeshInstance3D: return _longe if is_instance_valid(_longe) else _malha
func sossegada() -> bool: return _renasce <= 0.0 and vida >= float(def.vida) and not (_tw and _tw.is_running())

func _rotulo() -> String:
	if vida <= 0.0: return ""
	return {"machado": "Cortar", "picareta": "Minerar"}.get(def.ferramenta, "Colher") + " " + str(def.nome)

func _usar() -> void:
	Jogo.jogador.coletar(self)

func vivo() -> bool:
	return vida > 0.0

## Onde a mira pousa: no tronco, à altura do peito, do lado de quem olha; no veio, no meio da pedra.
func ponto_mira() -> Vector3:
	var alto := 1.25 if def.forma == "arvore" else (0.55 * tamanho if def.ferramenta != "" else 0.35)
	var p := global_position + Vector3.UP * alto
	if is_instance_valid(Jogo.jogador):
		var d: Vector3 = Jogo.jogador.global_position - global_position
		d.y = 0.0
		p += d.normalized() * raio * (0.8 if def.forma == "arvore" else 0.7)
	return p

## Contorno dourado de quem está na mira.
func realcar(sim: bool) -> void:
	if not sim or vida <= 0.0:
		if is_instance_valid(_traco): _traco.visible = false
		return
	if not is_instance_valid(_traco):
		_traco = MeshInstance3D.new()
		var arvore: bool = def.forma == "arvore"
		_traco.mesh = Malha.guardada("traco_murta", func() -> Mesh: return Natureza.traco_murta(0.045)) if def.get("coracao", false) else Malha.guardada("traco_%d" % variante, func() -> Mesh: return Natureza.traco_tronco(variante, 0.045)) if arvore else Malha.guardada("traco_m%d" % _malha.mesh.get_instance_id(), func() -> Mesh: return Natureza.engordar(_malha.mesh, 0.045))
		_traco.material_override = Malha.guardado("traco_ouro", func() -> Material:
			var m := ShaderMaterial.new()
			m.shader = load("res://recursos/sombreadores/traco.gdshader")
			m.set_shader_parameter("cor", Color("#ffd257"))
			return m)
		_traco.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_malha.add_child(_traco)
	_traco.visible = true

## ferr: "machado", "picareta" ou "" (mão/arma). Devolve true se terminou.
## Flecha no tronco ou na pedra: cai folha ou farelo; não trabalha pelo machado.
func flechada(onde: Vector3, de: Vector3) -> void:
	if def.ferramenta == "machado":
		Som.em("folhas", onde)
		Efeitos.naco(_lasca(Color("#e6c48a")), onde, (de + Vector3.UP) * 1.6, 0.6, 0.8)
		Efeitos.estouro(global_position + Vector3.UP * 3.3 * tamanho, Color(def.cores[1]), 6, 1.6, 0.13, 2.4)
	else: Efeitos.naco(_lasca(Color(def.cores[0])), onde, (de + Vector3.UP) * 1.8, 0.7, 0.9)

func bater(ferr: String, forca: float) -> bool:
	if vida <= 0.0: return false
	var certa: bool = def.ferramenta == "" or def.ferramenta == ferr
	var k := forca * (1.0 if certa else 0.22)
	if def.has("habilidade"):
		k *= 1.0 + Evolucao.nivel(def.habilidade) * 0.9
		Evolucao.praticar(def.habilidade, 1.5 if certa else 0.5)
	# Nada cede de uma vez: sempre dá para ver o talho abrir.
	if def.ferramenta != "": k = minf(k, float(def.vida) * 0.34)
	vida -= k
	var onde := ponto_mira()
	var longe := _de_quem()
	match str(def.ferramenta):
		"machado":
			Som.tocar("machado" if certa else "errado", 1.0 - 0.18 * (1.0 - vida / float(def.vida)))
			Som.tocar("folhas")
			for i in 3: Efeitos.naco(_lasca(Color("#e6c48a")), onde, (longe * -1.0 + Vector3(randf_range(-0.9, 0.9), randf_range(0.8, 1.8), randf_range(-0.9, 0.9))) * 1.7, 0.6, randf_range(0.6, 1.1))
			var copa := global_position + Vector3.UP * 3.3 * tamanho
			for i in 2: Efeitos.estouro(copa + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)), Color(def.cores[1 + i]), 6 if certa else 3, 1.6, 0.13, 2.4)
			_talhar(onde, longe)
		"picareta":
			Som.tocar("picareta" if certa else "errado", 1.0 + 0.1 * (1.0 - vida / float(def.vida)))
			Som.tocar("pedra", 0.9)
			Efeitos.estouro(onde, Color("#ffd98a"), 9 if certa else 4, 5.5, 0.05, 8.0)
			for i in 3: Efeitos.naco(_lasca(Color(def.cores[i % 2])), onde, (longe * -1.0 + Vector3(randf_range(-1, 1), randf_range(0.8, 1.9), randf_range(-1, 1))) * 1.8, 0.7, randf_range(0.7, 1.3))
			_rachar(onde, longe)
		_: Efeitos.estouro(onde, Color(def.cores[1]), 6, 3.0, 0.08)
	if not certa and def.ferramenta != "" and not has_meta("avisou"):
		set_meta("avisou", true)
		Jogo.avisar("Assim demora. Isto pede %s." % {"machado": "um machado", "picareta": "uma picareta"}[def.ferramenta])
	# Balança no sentido da pancada e volta como mola.
	var eixo := longe.cross(Vector3.UP).normalized() * -1.0
	var amp := (0.045 if def.forma == "arvore" else 0.03) * (1.0 if certa else 0.4)
	if _tw and _tw.is_valid(): _tw.kill()
	var base := Basis.from_euler(Vector3(0, _giro, 0)).scaled(_escala)
	_tw = create_tween()
	_tw.tween_method(func(t: float) -> void: _malha.basis = Basis(eixo, amp * exp(-t * 5.0) * sin(t * 26.0)) * base, 0.0, 0.8, 0.8)
	if is_instance_valid(Jogo.mundo.canteiro): Jogo.mundo.canteiro.refazer()
	if vida <= 0.0:
		_colhido(certa)
		return true
	return false

func _de_quem() -> Vector3:
	var d: Vector3 = global_position - Jogo.jogador.global_position if is_instance_valid(Jogo.jogador) else Vector3.FORWARD
	d.y = 0.0
	return d.normalized() if d.length() > 0.05 else Vector3.FORWARD

static func _lasca(cor: Color) -> Mesh:
	return Malha.guardada("lasca" + cor.to_html(), func() -> Mesh: return Malha.new().caixa(Vector3(0.11, 0.045, 0.07), cor, 0.7).pronta())

## Talho claro que abre no tronco conforme a árvore cede.
func _talhar(onde: Vector3, longe: Vector3) -> void:
	if not is_instance_valid(_ferida):
		_ferida = MeshInstance3D.new()
		_ferida.mesh = Malha.guardada("talho", func() -> Mesh: return Malha.new().bola(1.0, 8, 4, Color("#ecca90")).pronta())
		_ferida.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_ferida)
	_ferida.visible = true
	var k := clampf(1.0 - vida / float(def.vida), 0.15, 1.0)
	_ferida.global_position = Vector3(onde.x, global_position.y + 1.05, onde.z) + longe * 0.10
	_ferida.global_basis = Basis.looking_at(longe, Vector3.UP).scaled_local(Vector3(0.20, 0.05 + 0.13 * k, 0.05 + 0.10 * k) * tamanho)

## Fendas escuras na pedra e um naco que salta a cada terço.
func _rachar(onde: Vector3, longe: Vector3) -> void:
	var f := int((1.0 - clampf(vida / float(def.vida), 0.0, 1.0)) * 4.0)
	while _fendas.size() < mini(f + 1, 4):
		var mi := MeshInstance3D.new()
		mi.mesh = Malha.guardada("fenda", func() -> Mesh:
			var m := Malha.new()
			for i in 4: m.em(Vector3((i % 2) * 0.05 - 0.025, 0.12 * i - 0.2, 0), Vector3(0, 0, 28 if i % 2 else -28)).caixa(Vector3(0.035 - i * 0.006, 0.16, 0.05), Color("#1c1614"))
			return m.pronta())
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		var n := _fendas.size()
		var lado := longe.cross(Vector3.UP)
		mi.global_position = onde - longe * 0.06 * tamanho + lado * [0.0, 0.26, -0.24, 0.08][n] * tamanho + Vector3.UP * [0.05, 0.16, -0.02, 0.32][n] * tamanho
		mi.global_basis = (Basis.looking_at(longe, Vector3.UP) * Basis(Vector3.FORWARD, [0.3, -0.8, 1.0, -0.2][n])).scaled_local(Vector3.ONE * tamanho * 1.15)
		_fendas.append(mi)

func _limpar_marcas() -> void:
	if is_instance_valid(_ferida): _ferida.visible = false
	for f in _fendas: f.queue_free()
	_fendas.clear()

func _colhido(certa: bool) -> void:
	var extra := 0
	if def.ferramenta == "machado": extra = int(Conquistas.bonus("madeira_extra"))
	elif def.ferramenta == "picareta": extra = int(Conquistas.bonus("minerio_extra"))
	extra -= 0 if certa else 1
	realcar(false)
	if def.has("contador"): Conquistas.contar(def.contador)
	_renasce = float(def.renasce)
	if no_bosque >= 0: Jogo.mundo.bosque.mostrar(self, false)
	if _corpo: _corpo.process_mode = PROCESS_MODE_DISABLED
	if _tw and _tw.is_valid(): _tw.kill()
	if def.forma == "arvore": _tombar(extra)
	elif def.ferramenta == "":
		for d: Array in def.queda:
			if Jogo.rng.randf() < float(d[1]): Jogo.dar(d[0], Jogo.rng.randi_range(int(d[2]), int(d[3])))
		Som.tocar("pegar")
		if def.get("brilha", false): Jogo.mundo.ambiente.esquecer(self)
		Efeitos.estouro(global_position + Vector3.UP * 0.4, Color(def.cores[0]).lightened(0.2), 10, 2.6, 0.09, 4.0)
		_malha.visible = false
	else:
		Som.tocar("racha", 0.8)
		Som.tocar("pedra", 0.6, 1.4)
		Jogo.principal.tremer(0.16)
		Acoes.vibrar(0.7, 0.10)
		_limpar_marcas()
		_malha.visible = false
		var c := global_position + Vector3.UP * 0.5 * tamanho
		for i in 9:
			var a := i * 0.7
			Efeitos.naco(_naco_pedra(Color(def.cores[1 if i % 3 == 0 else 0])), c + Vector3(cos(a), 0.2 * (i % 3), sin(a)) * 0.35, Vector3(cos(a) * 2.6, 2.2 + (i % 3) * 0.9, sin(a) * 2.6), 0.9, tamanho * randf_range(0.7, 1.25))
		Efeitos.estouro(c, Color(def.cores[0]).lightened(0.25), 18, 4.0, 0.16, 5.0)
		Efeitos.estouro(c, Color("#ffd98a"), 14, 6.5, 0.06, 8.0)
		Queda.sortear(def.queda, global_position, extra)

static func _naco_pedra(cor: Color) -> Mesh:
	return Malha.guardada("naco" + cor.to_html(), func() -> Mesh:
		var m := Malha.new()
		Natureza.pedra(m, Vector3.ZERO, Vector3(0.17, 0.14, 0.15), cor, 5, 14, Color(0, 0, 0, 0))
		return m.pronta())

## Cai para longe de quem cortou, bate no chão e vira toras; o toco fica até ela voltar a crescer.
func _tombar(extra: int) -> void:
	Som.tocar("arvore_cai")
	Acoes.vibrar(0.5, 0.2)
	var longe := _de_quem()
	var eixo := longe.cross(Vector3.UP).normalized() * -1.0
	var prata: bool = Jogo.mundo.id == "mercurio"
	var tx: String = def.pinturas[0]
	_limpar_marcas()
	if not is_instance_valid(_toco):
		_toco = MeshInstance3D.new()
		_toco.mesh = Malha.guardada("toco%s" % prata, func() -> Mesh: return Natureza.toco(prata, tx))
		_toco.scale = Vector3.ONE * tamanho
		_toco.visibility_range_end = 60.0
		add_child(_toco)
	_toco.visible = true
	var base := Basis.from_euler(Vector3(0, _giro, 0)).scaled(_escala)
	_tw = create_tween()
	_tw.tween_method(func(k: float) -> void:
		_malha.basis = Basis(eixo, k * 1.48) * base
		_malha.position.y = 0.34 * tamanho * (1.0 - k * 0.4), 0.0, 1.0, 1.05).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
	_tw.tween_callback(func() -> void:
		Som.tocar("tronco_chao")
		Som.tocar("folhas", 0.8, 1.6)
		Jogo.principal.tremer(0.26)
		Acoes.vibrar(0.9, 0.14)
		_malha.visible = false
		_malha.basis = base
		_malha.position.y = 0.0
		var toras := 3
		var lista: Array = []
		for d: Array in def.queda:
			if Jogo.rng.randf() < float(d[1]):
				for i in Jogo.rng.randi_range(int(d[2]), int(d[3])) + (extra if d == def.queda[0] else 0): lista.append(d[0])
		for i in toras:
			var p := global_position + longe * (0.9 + i * 0.95) * tamanho
			p.y = Jogo.mundo.altura(p.x, p.z)
			_tora(p, longe, i, prata, tx)
			Efeitos.estouro(p + Vector3.UP * 0.3, Color(Jogo.mundo.def.chao[1]).lightened(0.25), 7, 2.6, 0.16, 3.0)
		for i in lista.size():
			var p := global_position + longe * (0.9 + (i % toras) * 0.95) * tamanho
			Queda.soltar(lista[i], 1, Vector3(p.x, Jogo.mundo.altura(p.x, p.z), p.z))
		for i in 4:
			var p := global_position + longe * (2.4 + 0.5 * i) * tamanho + Vector3(randf_range(-1, 1), 0.7, randf_range(-1, 1))
			Efeitos.estouro(p, Color(def.cores[1 + i % 2]), 14, 3.4, 0.17, 3.2))

func _tora(p: Vector3, longe: Vector3, i: int, prata: bool, tx: String) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = Malha.guardada("tora%s" % prata, func() -> Mesh: return Natureza.tora(prata, tx))
	Jogo.mundo.add_child(mi)
	mi.global_position = p + Vector3.UP * 0.25
	mi.basis = Basis(Vector3.UP, atan2(longe.x, longe.z) + randf_range(-0.3, 0.3)) * Basis(Vector3.RIGHT, PI / 2) * Basis.from_scale(Vector3.ONE * tamanho * (1.15 - i * 0.12))
	var tw := mi.create_tween()
	tw.tween_property(mi, "position:y", p.y + 0.62, 0.14).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(mi, "position:y", p.y + 0.17, 0.18).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_interval(1.6 + i * 0.12)
	tw.tween_property(mi, "scale", Vector3.ONE * 0.02, 0.22)
	tw.tween_callback(mi.queue_free)

func _process(delta: float) -> void:
	if _renasce > 0.0:
		_renasce -= delta
		if _renasce <= 0.0:
			vida = def.vida
			_acender()
			if no_bosque >= 0: Jogo.mundo.bosque.mostrar(self, true)
			_malha.visible = true
			_malha.basis = Basis.from_euler(Vector3(0, _giro, 0)).scaled(Vector3.ONE * 0.1)
			_malha.position.y = 0.0
			_limpar_marcas()
			if is_instance_valid(_toco): _toco.visible = false
			_tw = create_tween()
			_tw.tween_property(_malha, "scale", _escala, 0.6).set_trans(Tween.TRANS_BACK)
			if _corpo: _corpo.process_mode = PROCESS_MODE_INHERIT
