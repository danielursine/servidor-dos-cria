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
var inter: Interagivel

func montar(tipo: String, semente: int) -> void:
	id = tipo
	def = Dados.coleta[tipo]
	vida = def.vida
	var variante := semente % 3
	_malha = MeshInstance3D.new()
	_malha.mesh = Malha.guardada("coleta_%s_%d" % [tipo, variante], func() -> Mesh: return _esculpir(variante))
	_malha.visibility_range_end = 85.0 if def.forma in ["arvore", "minerio", "cristal"] else 45.0
	_malha.rotation.y = semente * 1.7
	_malha.scale = Vector3.ONE * (0.85 + (semente % 7) * 0.06)
	add_child(_malha)
	var solido: bool = def.ferramenta != ""
	if solido:
		_corpo = StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var cil := CylinderShape3D.new()
		raio = 0.45 if def.forma == "arvore" else 0.95
		cil.radius = raio
		cil.height = 4.0 if def.forma == "arvore" else 1.6
		cs.shape = cil
		cs.position.y = cil.height * 0.5
		_corpo.add_child(cs)
		add_child(_corpo)
		if def.forma == "arvore":     # a copa segura a câmera, não o jogador
			var copa := StaticBody3D.new()
			copa.collision_layer = 8
			var cc := CollisionShape3D.new()
			var esf := SphereShape3D.new()
			esf.radius = 1.45
			cc.shape = esf
			cc.position.y = 3.3
			copa.add_child(cc)
			_malha.add_child(copa)
	else:
		raio = 0.3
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
			_malha.visible = true
			_malha.scale = Vector3.ONE * 0.1
			create_tween().tween_property(_malha, "scale", Vector3.ONE, 0.6).set_trans(Tween.TRANS_BACK)
			if _corpo: _corpo.process_mode = PROCESS_MODE_INHERIT

func _esculpir(v: int) -> Mesh:
	var m := Malha.new()
	var c: Array = def.cores.map(func(x: String) -> Color: return Color(x))
	# "pinturas": a primeira cobre a base (tronco, pedra), a segunda o resto (copa, veio).
	var tx: Array = def.get("pinturas", ["", ""])
	m.tex(tx[0], 0.3)
	match str(def.forma):
		"arvore":
			m.em(Vector3(0, -0.2, 0), Vector3(0, v * 40, 3)).cilindro(0.34, 0.2, 2.6, 6, c[0])
			m.em(Vector3(0.1, 1.7, 0), Vector3(0, v * 100, -48)).cilindro(0.11, 0.06, 1.1, 5, c[0])
			m.em(Vector3(-0.1, 1.9, 0.1), Vector3(30, v * 60, 42)).cilindro(0.1, 0.05, 1.0, 5, c[0])
			m.tex(tx[1], 0.3)
			var copa2: Color = c[2] if c.size() > 2 else c[1]
			m.em(Vector3(0, 3.3 + v * 0.2, 0), Vector3.ZERO, Vector3(1, 0.85, 1)).bola(1.35, 7, 5, c[1], 0.16, v)
			m.em(Vector3(0.95, 2.7, 0.2)).bola(0.85, 6, 4, copa2, 0.18, v + 4)
			m.em(Vector3(-0.85, 2.85, -0.35)).bola(0.9, 6, 4, c[1].darkened(0.08), 0.18, v + 8)
			m.em(Vector3(0.1, 4.1 + v * 0.2, -0.3)).bola(0.75, 6, 4, copa2, 0.2, v + 2)
		"rocha":
			m.em(Vector3(0, 0.45, 0), Vector3(0, v * 50, 0), Vector3(1.15, 0.85, 1)).bola(0.9, 7, 5, c[0], 0.24, v)
			m.em(Vector3(0.75, 0.2, 0.45)).bola(0.45, 6, 4, c[1], 0.25, v + 3)
			m.em(Vector3(-0.7, 0.15, 0.3)).bola(0.35, 6, 4, c[1], 0.25, v + 5)
		"minerio":
			m.em(Vector3(0, 0.55, 0), Vector3(0, v * 70, 0), Vector3(1, 1.1, 0.9)).bola(0.95, 7, 5, c[0], 0.24, v)
			m.tex()
			for i in 7:
				var a := i * 0.95 + v
				m.em(Vector3(cos(a) * 0.72, 0.35 + (i % 3) * 0.36, sin(a) * 0.68), Vector3(i * 40, i * 70, 0)).bola(0.2, 5, 3, c[1], 0.2, i)
		"cristal":
			m.em(Vector3(0, 0.1, 0), Vector3.ZERO, Vector3(1.2, 0.4, 1.1)).bola(0.8, 7, 4, c[0], 0.2, v)
			for i in 5:
				var a := i * TAU / 5 + v
				m.em(Vector3(cos(a) * 0.3, 0.2, sin(a) * 0.3), Vector3(sin(a) * 28, 0, -cos(a) * 28)).cilindro(0.16, 0.13, 0.7 + (i % 3) * 0.3, 5, c[1])
				m.t = m.t * Transform3D(Basis.IDENTITY, Vector3(0, 0.7 + (i % 3) * 0.3, 0))
				m.cilindro(0.13, 0.0, 0.22, 5, c[1].lightened(0.2))
		"planta":
			for i in 5:
				var a := i * TAU / 5 + v
				m.em(Vector3(cos(a) * 0.12, 0, sin(a) * 0.12), Vector3(sin(a) * 25, 0, -cos(a) * 25)).cilindro(0.03, 0.015, 0.5, 3, c[0])
				m.em(Vector3(cos(a) * 0.32, 0.52, sin(a) * 0.32)).bola(0.11, 5, 3, c[1])
			m.em(Vector3(0, 0, 0)).cilindro(0.035, 0.02, 0.68, 4, c[0])
			m.em(Vector3(0, 0.72, 0)).bola(0.15, 6, 3, c[1].lightened(0.1))
		"cogumelo":
			for i in 3:
				var p := Vector3(cos(i * 2.2 + v) * 0.24, 0, sin(i * 2.2 + v) * 0.24)
				var h := 0.22 + i * 0.1
				m.em(p).cilindro(0.06, 0.045, h, 5, c[0])
				m.em(p + Vector3.UP * h).cilindro(0.2 + i * 0.03, 0.03, 0.16, 7, c[1])
	return m.pronta()
