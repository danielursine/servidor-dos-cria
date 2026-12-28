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
var inter: Interagivel

func montar(tipo: String, semente: int) -> void:
	id = tipo
	def = Dados.coleta[tipo]
	vida = def.vida
	var v := semente % Natureza.VARIANTES
	variante = v
	var prata: bool = Jogo.mundo.id == "mercurio"
	var arvore: bool = def.forma == "arvore"
	var solido: bool = def.ferramenta != ""
	var tam := (0.88 + (semente % 7) * 0.07) if arvore else (0.72 + (semente * 13 % 11) * 0.07 if solido else 0.9 + (semente % 5) * 0.08)
	_malha = MeshInstance3D.new()
	_malha.rotation.y = semente * 1.7
	_malha.scale = Vector3.ONE * tam
	_escala = _malha.scale
	tamanho = tam
	add_child(_malha)
	var chave := "coleta_%s_%d" % [tipo, v]
	var tx: Array = def.get("pinturas", ["", ""])
	if arvore:
		_malha.mesh = Malha.guardada(chave, func() -> Mesh: return Natureza.arvore(v, prata, tx[0], tx[1]))
		_malha.material_override = Malha.guardado("vento_copa", func() -> Material: return Malha.material_novo(0.0, {"vento": 0.016}))
		# De perto a árvore inteira; no meio a simples; longe, uma imagem (ver Bosque).
		_malha.visibility_range_end = PERTO
		_longe = MeshInstance3D.new()
		_longe.mesh = Malha.guardada(chave + "l", func() -> Mesh: return Natureza.arvore(v, prata, tx[0], tx[1], true))
		_longe.material_override = _malha.material_override
		_longe.visibility_range_begin = PERTO
		_longe.visibility_range_end = Bosque.LONGE
		_malha.add_child(_longe)
		raio = 0.42 * tam
	elif solido:
		var par: Array = Malha.guardado(chave + "p", func() -> Array: return Natureza.rocha(v, def.forma, def.cores.map(func(x: String) -> Color: return Color(x)), prata))
		_malha.mesh = par[0]
		_malha.visibility_range_end = 85.0
		raio = 0.9 * tam
		_cantos = par[1]
	else:
		_malha.mesh = Malha.guardada(chave, func() -> Mesh: return Natureza.planta(v, def.forma, def.cores))
		_malha.material_override = Malha.guardado("vento_planta", func() -> Material: return Malha.material_novo(0.0, {"vento": 0.12}))
		_malha.visibility_range_end = 45.0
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
			_corpo.add_child(copa)
		else:                                  # a pedra bloqueia com a própria forma
			var cv := ConvexPolygonShape3D.new()
			var pts := PackedVector3Array()
			for q: Vector3 in _cantos: pts.append(q * tam)
			cv.points = pts
			cs.shape = cv
		_corpo.add_child(cs)
		add_child(_corpo)
	inter = Interagivel.criar(self, Vector3.ZERO, _rotulo, _usar, raio + 1.5)
	add_to_group("coleta")

func _rotulo() -> String:
	if vida <= 0.0: return ""
	return {"machado": "Cortar", "picareta": "Minerar"}.get(def.ferramenta, "Colher") + " " + str(def.nome)

func _usar() -> void:
	Jogo.jogador.coletar(self)

func vivo() -> bool:
	return vida > 0.0

## ferr: "machado", "picareta" ou "" (mão/arma). Devolve true se terminou.
func bater(ferr: String, forca: float) -> bool:
	if vida <= 0.0: return false
	var certa: bool = def.ferramenta == "" or def.ferramenta == ferr
	var k := forca * (1.0 if certa else 0.22)
	if def.has("habilidade"):
		k *= 1.0 + Evolucao.nivel(def.habilidade) * 0.9
		Evolucao.praticar(def.habilidade, 1.5 if certa else 0.5)
	vida -= k
	var topo := global_position + Vector3.UP * 0.9
	Efeitos.estouro(topo, Color(def.cores[1]), 6, 3.0, 0.08)
	if def.ferramenta == "machado": Som.tocar("madeira")
	elif def.ferramenta == "picareta": Som.tocar("pedra", 1.0 if certa else 1.5)
	var tw := create_tween()
	tw.tween_property(_malha, "rotation:z", 0.06, 0.05)
	tw.tween_property(_malha, "rotation:z", 0.0, 0.12)
	if vida <= 0.0:
		_colhido(certa)
		return true
	return false

func _colhido(certa: bool) -> void:
	var extra := 0
	if def.ferramenta == "machado": extra = int(Conquistas.bonus("madeira_extra"))
	elif def.ferramenta == "picareta": extra = int(Conquistas.bonus("minerio_extra"))
	if def.ferramenta == "":
		for d: Array in def.queda:
			if Jogo.rng.randf() < float(d[1]): Jogo.dar(d[0], Jogo.rng.randi_range(int(d[2]), int(d[3])))
		Som.tocar("pegar")
	else:
		Queda.sortear(def.queda, global_position, extra - (0 if certa else 1))
	if def.has("contador"): Conquistas.contar(def.contador)
	_renasce = float(def.renasce)
	if no_bosque >= 0: Jogo.mundo.bosque.mostrar(self, false)
	if _corpo: _corpo.process_mode = PROCESS_MODE_DISABLED
	if def.forma == "arvore":
		Som.tocar("arvore_cai")
		var tw := create_tween()
		tw.tween_property(_malha, "rotation:z", 1.5, 0.8).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.tween_callback(func() -> void: _malha.visible = false; _malha.rotation.z = 0.0)
	else:
		_malha.visible = false

func _process(delta: float) -> void:
	if _renasce > 0.0:
		_renasce -= delta
		if _renasce <= 0.0:
			vida = def.vida
			if no_bosque >= 0: Jogo.mundo.bosque.mostrar(self, true)
			_malha.visible = true
			_malha.scale = Vector3.ONE * 0.1
			create_tween().tween_property(_malha, "scale", _escala, 0.6).set_trans(Tween.TRANS_BACK)
			if _corpo: _corpo.process_mode = PROCESS_MODE_INHERIT
