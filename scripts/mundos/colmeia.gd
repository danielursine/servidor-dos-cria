class_name Colmeia
extends Node3D
## Colmeia num galho seco. O mel se engarrafa (frasco vazio); o favo se arranca na pancada.
## De dia as abelhas defendem; agachado ou de noite, ninguém acorda. Enche de novo no dia seguinte.

const MEL := 3
const FAVOS := 2
var raio := 0.6
var altura := 2.1
var estados := Estados.new()
var qual := ""
var _dano := 0.0
var _treme := 0.0
var _zanga := 0.0
var _bola: MeshInstance3D
var _voo: MultiMeshInstance3D

static func erguer(n: Node3D) -> void:
	var c := Colmeia.new(); n.add_child(c)
	c.qual = "%d_%d" % [roundi(n.position.x), roundi(n.position.z)]
	c._erguer()

static func galho() -> Mesh:
	return Malha.guardada("colmeia_galho", func() -> Mesh:
		var m := Malha.new(); m.varia = 0.05; m.tex("gaia_arvore_tronco", 0.6)
		var c := Color("#7d5c4c")
		for q: Array in [[Vector3(0.95, -0.2, 0.1), Vector3(0.85, 1.5, 0.05), 0.62], [Vector3(0.85, 1.4, 0.05), Vector3(0.45, 2.7, -0.05), 0.46], [Vector3(0.45, 2.6, -0.05), Vector3(-0.35, 3.05, 0.0), 0.32], [Vector3(-0.3, 3.03, 0.0), Vector3(-1.0, 2.75, 0.1), 0.18],
			[Vector3(0.62, 2.2, 0), Vector3(1.35, 3.3, 0.25), 0.26], [Vector3(1.3, 3.2, 0.25), Vector3(1.15, 4.0, 0.0), 0.15]]: Obra.viga_de(m.em(Vector3.ZERO), q[0], q[1], q[2], c)
		for i in 5: Obra.viga_de(m.em(Vector3.ZERO), Vector3(0.95, 0.25, 0.1), Vector3(0.95 + cos(i * 1.3) * 0.75, -0.15, 0.1 + sin(i * 1.3) * 0.75), 0.24, c.darkened(0.1))
		return m.pronta())

static func malha() -> Mesh:
	return Malha.guardada("colmeia", func() -> Mesh:
		var m := Malha.new(); m.varia = 0.05
		var rs := [0.13, 0.24, 0.32, 0.36, 0.36, 0.31, 0.22, 0.11]
		for i in rs.size():
			var y := 0.46 - i * 0.125
			m.em(Vector3(0, y, 0), Vector3(0, i * 21, 0)).cilindro(rs[i] * 0.90, rs[i], 0.07, 11, Color("#c98a34").darkened(0.10 * (i % 2))); m.em(Vector3(0, y + 0.07, 0), Vector3(0, i * 21, 0)).cilindro(rs[i], rs[i] * 0.86, 0.06, 11, Color("#e0a848").darkened(0.08 * (i % 2)))
		m.em(Vector3(0, 0.0, -0.33), Vector3(-90, 0, 0)).cilindro(0.09, 0.10, 0.04, 9, Color("#3a2010"))
		m.brasa()
		# Favo à mostra e mel escorrendo.
		for i in 7:
			var p := Vector2.from_angle(i * TAU / 6.0) * 0.062 if i < 6 else Vector2.ZERO
			m.em(Vector3(0.20 + p.x * 0.75, -0.20 + p.y, -0.27 + p.x * 0.5), Vector3(-90, -36, 0)).cilindro(0.029, 0.026, 0.05, 6, Color("#ffc23a"))
		for q: Array in [[-0.16, 0.24, 0.26], [0.02, 0.30, 0.17], [0.24, 0.18, 0.30]]:
			m.em(Vector3(q[0], -0.36 - q[2], -q[1] * 0.7)).cilindro(0.028, 0.012, q[2], 6, Color("#ffb52a")); m.em(Vector3(q[0], -0.36 - q[2], -q[1] * 0.7)).bola(0.034, 6, 4, Color("#ffcf55"))
		return m.pronta())

func _erguer() -> void:
	var g := MeshInstance3D.new(); g.mesh = galho(); g.material_override = Malha.material(); g.visibility_range_end = 95.0; add_child(g)
	_bola = MeshInstance3D.new(); _bola.mesh = malha(); _bola.material_override = Malha.material(); _bola.position = Vector3(-0.45, 2.35, 0); _bola.visibility_range_end = 70.0; add_child(_bola)
	Estruturas.parede(self, Vector3(0.88, 1.0, 0.07), Vector3(0.6, 2.2, 0.6))
	_voo = MultiMeshInstance3D.new(); _voo.multimesh = MultiMesh.new(); _voo.multimesh.transform_format = MultiMesh.TRANSFORM_3D; _voo.multimesh.use_colors = true; _voo.multimesh.use_custom_data = true; _voo.multimesh.mesh = Bichinhos._borboleta(); _voo.multimesh.instance_count = 7
	var mt := ShaderMaterial.new(); mt.shader = load("res://recursos/sombreadores/bichinho.gdshader"); mt.set_shader_parameter("abre", 1.0); mt.set_shader_parameter("ritmo", 46.0); _voo.material_override = mt
	_voo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _voo.position = _bola.position; _voo.visibility_range_end = 26.0; add_child(_voo)
	for i in 7:
		var a := i * 2.4
		_voo.multimesh.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(0.2, -a + PI, 0)).scaled(Vector3(0.42, 0.42, 0.9)), Vector3(cos(a) * (0.55 + 0.05 * i), 0.35 - 0.13 * i, sin(a) * (0.55 + 0.05 * i))))
		_voo.multimesh.set_instance_color(i, Color("#ffd84a")); _voo.multimesh.set_instance_custom_data(i, Color(1, i / 7.0, 0, 0))
	Interagivel.criar(self, Vector3(-0.45, 0.4, 0), _rotulo, _colher, 2.2)
	add_to_group("alvo"); add_to_group("colmeia")

func _dado() -> Dictionary:
	if not Jogo.d.marcas.has("colmeias"): Jogo.d.marcas["colmeias"] = {}
	var t: Dictionary = Jogo.d.marcas.colmeias
	if not t.has(qual) or int(t[qual].dia) != int(Jogo.d.dia): t[qual] = {"dia": int(Jogo.d.dia), "mel": MEL, "favo": FAVOS}
	return t[qual]

func vivo() -> bool: return int(_dado().favo) > 0
func _dormem() -> bool: return Jogo.de_noite()

func _rotulo() -> String:
	if int(_dado().mel) <= 0: return ""
	return "Engarrafar mel" if Jogo.qtd("frasco_vazio") > 0 else "Mel (falta frasco vazio)"

func _colher() -> void:
	if not Jogo.tirar("frasco_vazio"): Jogo.avisar("Mel escorre. Falta um frasco vazio: Helena vende.", Color("#ffd98a")); return
	_dado().mel = int(_dado().mel) - 1
	Jogo.dar_consumivel("mel", 1); Som.tocar("respingo", 1.3, 0.7); Efeitos.estouro(_bola.global_position + Vector3.DOWN * 0.5, Color("#ffc23a"), 9, 1.6, 0.06, 5.0)
	Jogo.avisar("Você pegou: Mel de Vênus", Color("#ffd98a"))
	Caderno.anotar("alquimia", "mel", "Mel de Vênus: cura, devolve o fôlego e tira veneno. Fada gosta: um jarro de mel aberto de noite prende uma.")
	if Jogo.jogador.agachado or _dormem(): Caderno.anotar("bicho", "abelha_quieta", "Agachado, ou de noite, dá para tirar o mel sem acordar a colmeia.")
	else: _enxamear(2)

func levar_golpe(g: Dictionary) -> void:
	if not vivo(): return
	_dano += float(g.dano); _treme = 0.5
	var p := _bola.global_position
	Efeitos.golpe(p, g); Efeitos.estouro(p, Color("#ffc23a"), 8, 3.2, 0.08, 8.0); Som.em("respingo", p, 0.9)
	if _dano >= 22.0:
		_dano = 0.0; _dado().favo = int(_dado().favo) - 1
		Queda.soltar("favo_mel", 1, p - Vector3.UP * 0.6)
		if not vivo(): Jogo.avisar("Colmeia vazia. Amanhã tem mais.", Color("#ffd98a"))
	_enxamear(3)

func _enxamear(n: int) -> void:
	if _zanga > 0.0: return
	_zanga = 6.0; Som.em("asa", _bola.global_position, 2.0)
	for b in Abelha.chamar(_bola.global_position - Vector3.UP * 1.2, n, false): Efeitos.fala(b, "!", 0.9, 0.5, Color("#ffb02e"))

func _process(delta: float) -> void:
	_zanga -= delta
	_voo.visible = not _dormem()
	if _voo.visible: _voo.rotation.y += delta * 1.5
	if _treme > 0.0: _treme = maxf(0.0, _treme - delta); _bola.rotation.z = sin(_treme * 40.0) * _treme * 0.5
