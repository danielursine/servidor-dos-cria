class_name TelaForja
extends Node3D
## O minigame visto de perto: bigorna 3D, silhueta fantasma, calor lido por cor, fumaça e som.
## Toda regra mora em sessao_forja.gd; aqui só se mostra e se recebe a mão do jogador.

signal terminou

enum F {INTENCAO, MONTAR, FOGO, BIGORNA, TEMPERA, ACABAR, REVELAR}

var fase := F.INTENCAO
var s: SessaoForja
var tipo := ""
var parte := ""
var esc := 0.02                  ## cm -> metros na bigorna
var _cam: Camera3D
var _ui: CanvasLayer
var _raiz: Control
var _lista: VBoxContainer
var _rol: ScrollContainer
var _dica: Label
var _barra: HBoxContainer
var _silhueta: MeshInstance3D
var _fio: MeshInstance3D           ## contorno do desenho
var _pecas: Node3D
var _peca: MeshInstance3D
var _mat_peca: ShaderMaterial
var _fagulha: CPUParticles3D
var _fumaca: CPUParticles3D
var _fogo: StandardMaterial3D
var _brasas: CPUParticles3D
var _luz: OmniLight3D
var _cursor := Vector2.ZERO      ## em cm
var _mira: MeshInstance3D
var _martelo: Node3D
var _segura := -1                ## índice do material sendo posicionado
var _arrasta := false
var _carga := -1.0
var _fole := false
var _fole_btn := false
var _livre := {}                 ## materiais ainda na mão durante a montagem
var _resultado := {}
var _encaixe := {}
var _t := 0.0
var _seq := 0
var _primeiro: Button
var _dica_t := 0.0

func _ready() -> void:
	_cena()
	_interface()
	_ir(F.INTENCAO)

func _exit_tree() -> void:
	Som.laco("fogo", 0.0)

# ---------------------------------------------------------------- cenário
func _cena() -> void:
	_cam = Camera3D.new()
	add_child(_cam)
	_cam.fov = 40
	_cam.near = 0.05
	_cam.position = Vector3(0.0, 1.95, 1.25)
	_cam.look_at_from_position(global_position + _cam.position, global_position + Vector3(0, 0, 0.06))
	_cam.make_current()
	var m := Malha.new()
	var ferro := Color("#565a64")
	m.tex("gaia_forja_bigorna-ferro", 0.55)
	m.em(Vector3(0, -0.13, 0)).caixa(Vector3(1.86, 0.26, 1.02), ferro)
	# Tampo liso de tanto uso: a peça em cima precisa ler melhor que a bigorna.
	m.tex().em(Vector3(0, -0.01, 0)).caixa(Vector3(1.9, 0.02, 1.06), ferro)
	m.tex("gaia_forja_bigorna-ferro", 0.55)
	m.em(Vector3(0, -0.6, 0)).caixa(Vector3(1.0, 0.7, 0.7), ferro.darkened(0.2))
	m.em(Vector3(-1.0, -0.13, 0), Vector3(0, 0, 90)).cilindro(0.3, 0.02, 0.8, 8, ferro)
	m.tex("gaia_madeira_casa", 0.6).em(Vector3(0, -1.0, 0)).caixa(Vector3(9, 0.1, 7), Color("#4a2e1c"))
	m.tex("gaia_forja_fornalha-pedra", 0.3)
	for i in 14: m.em(Vector3(-3.6 + (i % 7) * 1.2, -0.6 + int(i / 7) * 0.62, -1.75)).caixa(Vector3(1.14, 0.58, 0.4), Color("#7a6a5c"))
	m.em(Vector3(0.0, -0.35, -1.5)).caixa(Vector3(1.9, 1.1, 0.5), Color("#8a4a38"), 0.95)
	m.tex().em(Vector3(0.0, -0.25, -1.23)).caixa(Vector3(1.3, 0.6, 0.06), Color("#1c1210"))
	m.no(self)
	var br := MeshInstance3D.new()
	var boca := QuadMesh.new()
	boca.size = Vector2(1.24, 0.5)
	br.mesh = boca
	br.position = Vector3(0, -0.27, -1.18)
	_fogo = Malha.brilhante(Color.WHITE).duplicate()
	_fogo.albedo_texture = load("res://recursos/texturas/gaia/gaia_forja_fogo_01.png")
	_fogo.albedo_color = Color("#d8c0b8")
	_fogo.uv1_scale = Vector3(1.5, 0.6, 1)
	br.material_override = _fogo
	add_child(br)
	_brasas = Efeitos.rastro_continuo(Color("#ffb040"), 16, 0.8, 1.0, 0.06)
	_brasas.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_brasas.emission_box_extents = Vector3(0.6, 0.05, 0.05)
	_brasas.position = Vector3(0, -0.35, -1.15)
	add_child(_brasas)
	_luz = OmniLight3D.new()
	_luz.light_color = Color("#ff9a4a")
	_luz.omni_range = 4.0
	_luz.position = Vector3(0, 0.6, -0.8)
	add_child(_luz)
	var chave := OmniLight3D.new()
	chave.light_color = Color("#ffe8c8")
	chave.light_energy = 0.35
	chave.omni_range = 6.0
	chave.position = Vector3(-1.4, 2.2, 1.2)
	add_child(chave)
	_silhueta = MeshInstance3D.new()
	_silhueta.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_silhueta)
	_pecas = Node3D.new()
	add_child(_pecas)
	_peca = MeshInstance3D.new()
	add_child(_peca)
	_mat_peca = Malha.material_novo()
	_fagulha = Efeitos.rastro_continuo(Color("#ffe9a0"), 14, 0.7, 0.5, 0.012)
	_fagulha.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_fagulha.emitting = false
	add_child(_fagulha)
	_fumaca = Efeitos.rastro_continuo(Color("#3a3432"), 16, 1.3, 0.7, 0.11)
	_fumaca.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_fumaca.emitting = false
	add_child(_fumaca)
	_mira = MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 0.045; t.outer_radius = 0.056; t.rings = 18; t.ring_segments = 4
	_mira.mesh = t
	_mira.material_override = Malha.brilhante(Color("#ffe9a8"))
	_mira.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_mira)
	_martelo = Node3D.new()
	add_child(_martelo)
	var mm := Malha.new()
	ModeloArma._hefesto(mm)
	# O modelo aponta para cima; aqui a face bate para baixo e o cabo vem para quem forja.
	mm.no(_martelo).transform = Transform3D(Basis(Vector3.UP, Vector3.FORWARD, Vector3.LEFT) * 0.8, Vector3(0, 0.03, 0.4))

func _interface() -> void:
	_ui = CanvasLayer.new()
	_ui.layer = 5
	add_child(_ui)
	_raiz = Control.new()
	_raiz.theme = Tema.pegar()
	_raiz.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_raiz)
	_rol = ScrollContainer.new()
	_rol.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	_rol.offset_left = 26; _rol.offset_top = 26; _rol.offset_right = 356; _rol.offset_bottom = -26
	_rol.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_rol.follow_focus = true
	_raiz.add_child(_rol)
	_lista = VBoxContainer.new()
	_lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lista.add_theme_constant_override("separation", 6)
	_rol.add_child(_lista)
	_dica = Tema.rotulo("", 27, Tema.CLARO)
	_dica.add_theme_color_override("font_outline_color", Color(0.1, 0.06, 0.04, 0.95))
	_dica.add_theme_constant_override("outline_size", 8)
	_dica.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_dica.offset_left = 380; _dica.offset_right = -30; _dica.offset_top = 26
	_dica.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dica.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dica.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_raiz.add_child(_dica)
	_barra = HBoxContainer.new()
	_barra.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_barra.offset_left = 380; _barra.offset_right = -26; _barra.offset_top = -92; _barra.offset_bottom = -26
	_barra.alignment = BoxContainer.ALIGNMENT_CENTER
	_barra.add_theme_constant_override("separation", 14)
	_raiz.add_child(_barra)

func _limpar(c: Container) -> void:
	for f in c.get_children():
		c.remove_child(f)
		f.queue_free()

func _bt(pai: Container, t: String, f: Callable, foco := true, larg := 0) -> Button:
	var b := Button.new()
	b.text = t
	b.custom_minimum_size = Vector2(larg, 54)
	b.focus_mode = Control.FOCUS_ALL if foco else Control.FOCUS_NONE
	b.mouse_filter = Control.MOUSE_FILTER_PASS if pai == _lista else Control.MOUSE_FILTER_STOP
	b.pressed.connect(func() -> void: Som.tocar("menu"); f.call())
	pai.add_child(b)
	if foco and _primeiro == null: _primeiro = b
	return b

func _dizer(t: String, tempo := 4.0) -> void:
	_dica.text = t
	_dica.modulate.a = 1.0
	_dica_t = tempo

# ---------------------------------------------------------------- fases
func _ir(f: F) -> void:
	fase = f
	_t = 0.0
	_primeiro = null
	_limpar(_lista)
	_limpar(_barra)
	_rol.visible = f in [F.INTENCAO, F.MONTAR, F.TEMPERA, F.ACABAR]
	_mira.visible = f == F.BIGORNA
	_martelo.visible = f == F.BIGORNA
	_fole_btn = false
	_carga = -1.0
	match f:
		F.INTENCAO:
			_dizer("O que você quer tentar?", 99)
			_limpar_peca()
			if tipo == "":
				for t: String in Dados.tipos: _bt(_lista, Dados.tipos[t].nome, func() -> void: tipo = t; _ir(F.INTENCAO))
				_bt(_barra, "Sair da forja  (%s)" % _ic("desviar"), sair, false)
			else:
				_lista.add_child(_letra(Dados.tipos[tipo].nome, 36))
				var ps: Array = Dados.tipos[tipo].partes
				for i in ps.size():
					if i >= FabricaItem.partes_liberadas(): continue
					_bt(_lista, ps[i].nome, _escolher_parte.bind(ps[i].id)).focus_entered.connect(_mostrar_silhueta.bind(ps[i].id))
				_mostrar_silhueta(ps[0].id)
				_bt(_barra, "Outra ideia  (%s)" % _ic("desviar"), func() -> void: tipo = ""; _ir(F.INTENCAO), false)
		F.MONTAR:
			_dizer("Arraste para a bigorna.", 5)
			_listar_materiais()
			_bt(_barra, "⟲ %s" % _so_ctrl("aparar"), func() -> void: _girar(-1), false)
			_bt(_barra, "⟳ %s" % _so_ctrl("correr"), func() -> void: _girar(1), false)
			_bt(_barra, "Tirar %s" % _so_ctrl("atacar_forte"), _tirar, false)
			_bt(_barra, "Levar ao fogo %s" % _so_ctrl("interagir"), _ao_fogo, false)
			_bt(_barra, "Desistir %s" % _so_ctrl("desviar"), func() -> void: _ir(F.INTENCAO), false)
		F.FOGO:
			_pecas.visible = false
			_silhueta.visible = false
			var b := _bt(_barra, "Fole (segure) %s" % _so_ctrl("atacar"), func() -> void: pass, false, 260)
			b.button_down.connect(func() -> void: _fole_btn = true)
			b.button_up.connect(func() -> void: _fole_btn = false)
			_bt(_barra, "À bigorna %s" % _so_ctrl("interagir"), func() -> void: _ir(F.BIGORNA), false)
		F.BIGORNA:
			_silhueta.visible = true
			_bt(_barra, "De volta ao fogo %s" % _so_ctrl("aparar"), func() -> void: _ir(F.FOGO), false)
			_bt(_barra, "Chega. Têmpera %s" % _so_ctrl("interagir"), func() -> void: _ir(F.TEMPERA), false)
			if s.golpes == 0: _dizer("Segure para erguer o martelo. Solte para bater." if Acoes.dispositivo == "toque" else "")
		F.TEMPERA:
			_silhueta.visible = false
			_dizer("Mergulhar em quê?", 99)
			for l: String in Dados.forja.liquidos:
				var q: Dictionary = Dados.forja.liquidos[l]
				var tem: bool = q.material == "" or Jogo.qtd(q.material) > 0
				if tem: _bt(_lista, q.nome + ("" if q.material == "" else "  (%d)" % Jogo.qtd(q.material)), _mergulhar.bind(l))
			_bt(_lista, "Deixar esfriar sozinha", func() -> void: s.tempera = 0.3; _depois_tempera())
		F.ACABAR: _acabamento()
		F.REVELAR: _revelar()
	if _primeiro: _primeiro.grab_focus.call_deferred()

func _letra(t: String, tam: int) -> Label:
	var l := Tema.rotulo(t, tam, Tema.CLARO, Tema.titulo())
	l.add_theme_color_override("font_outline_color", Color(0.1, 0.06, 0.04))
	l.add_theme_constant_override("outline_size", 8)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l

func _ic(a: String) -> String: return Acoes.icone(a)
func _so_ctrl(a: String) -> String: return "" if Acoes.dispositivo == "toque" else "(%s)" % Acoes.icone(a)

func sair() -> void:
	if fase == F.MONTAR: s = null
	terminou.emit()

func _limpar_peca() -> void:
	_peca.mesh = null
	for f in _pecas.get_children(): f.queue_free()
	_silhueta.visible = true
	_pecas.visible = true
	_fagulha.emitting = false
	_fumaca.emitting = false
	_segura = -1

func _mostrar_silhueta(pid: String) -> void:
	parte = pid
	s = SessaoForja.new(tipo, pid)
	esc = minf(1.62 / (s.dx * SessaoForja.N), 0.86 / (2.0 * s.ymax))
	var cima := PackedVector2Array()
	var baixo := PackedVector2Array()
	for i in SessaoForja.N:
		if s.alvo_w[i] <= 0.0: continue
		cima.append(Vector2(s.x_de(i), s.alvo_c[i] - s.alvo_w[i]) * esc)
		baixo.append(Vector2(s.x_de(i), s.alvo_c[i] + s.alvo_w[i]) * esc)
	baixo.reverse()
	cima.append_array(baixo)
	_silhueta.mesh = Malha.new().chapa(cima, 0.004, Color.WHITE).pronta()
	_silhueta.material_override = Malha.brilhante(Color("#bfe0ff"), 0.42)
	# O contorno aparece mesmo debaixo da peça: é por ele que se martela.
	var fio := Malha.new()
	for i in cima.size():
		var a := cima[i]; var b := cima[(i + 1) % cima.size()]
		if a.distance_to(b) < 0.0005: continue
		var l := (b - a).normalized().orthogonal() * 0.0045
		fio.quad(Vector3(a.x - l.x, 0.01, a.y - l.y), Vector3(b.x - l.x, 0.01, b.y - l.y), Vector3(b.x + l.x, 0.01, b.y + l.y), Vector3(a.x + l.x, 0.01, a.y + l.y), Color.WHITE, Vector3(0, -99, 0))
	if _fio == null:
		_fio = MeshInstance3D.new()
		_fio.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mf: StandardMaterial3D = Malha.brilhante(Color("#1c3a66"), 0.85).duplicate()
		mf.no_depth_test = true
		mf.render_priority = 5
		_fio.material_override = mf
		_silhueta.add_child(_fio)
	_fio.mesh = fio.pronta()
	_silhueta.position = Vector3(0, 0.004, 0)
	_dizer(Dados.parte(tipo, pid).nome, 99)

func _escolher_parte(pid: String) -> void:
	_mostrar_silhueta(pid)
	_livre = Jogo.d.materiais.duplicate()
	_ir(F.MONTAR)

# ---------------------------------------------------------------- 1. montagem
func _listar_materiais() -> void:
	_primeiro = null
	_limpar(_lista)
	for id: String in _livre:
		var m := Dados.material(id)
		if int(_livre[id]) <= 0 or m.tipo == "liquido": continue
		var b := _bt(_lista, "%s  ×%d" % [m.nome, int(_livre[id])], _pegar.bind(id))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.clip_text = true
		b.focus_entered.connect(func() -> void:
			if _segura < 0: _dizer(Materiais.sentir(m), 6))
	if _primeiro == null: _dizer("Bolsos vazios. Lá fora tem árvore, pedra e bicho.", 99)

func _pegar(id: String) -> void:
	if int(_livre.get(id, 0)) <= 0: return
	_soltar_material()
	_livre[id] = int(_livre[id]) - 1
	# Cai no primeiro vão da silhueta que ainda está descoberto.
	var pos := Vector2.ZERO
	for i in range(SessaoForja.SOBRA, SessaoForja.N - SessaoForja.SOBRA):
		if s.v.size() == SessaoForja.N and s.v[i] <= 0.0:
			var comp := float(Dados.material(id).forma.comp)
			pos = Vector2(minf(s.x_de(i) + comp * 0.5, maxf(s.dx * SessaoForja.N * 0.5 - comp * 0.3, 0.0)), 0)
			break
	s.colocados.append({"mat": id, "pos": pos, "rot": 0.0})
	_segura = s.colocados.size() - 1
	var mi := MeshInstance3D.new()
	mi.mesh = _malha_material(id)
	_pecas.add_child(mi)
	_atualizar_material(_segura)
	_medir()
	if get_viewport().gui_get_focus_owner(): get_viewport().gui_get_focus_owner().release_focus()
	Som.tocar("madeira", 1.3, 0.5)

func _malha_material(id: String) -> Mesh:
	var m := Dados.material(id)
	var pol := Materiais.poligono(m, 10)
	for i in pol.size(): pol[i] *= esc
	return Malha.new().chapa(pol, clampf(float(m.forma.esp) * esc, 0.012, 0.09), Color(m.cor)).pronta()

func _atualizar_material(i: int) -> void:
	var c: Dictionary = s.colocados[i]
	var n: Node3D = _pecas.get_child(i)
	n.position = Vector3(c.pos.x * esc, 0.008 + i * 0.004 + (0.03 if i == _segura else 0.0), c.pos.y * esc)
	n.rotation.y = -c.rot

func _medir() -> void:
	s.medir()
	var c := s.cobertura
	_dizer("Cobre quase tudo." if c > 0.85 else "Cobre boa parte." if c > 0.6 else "Cobre metade." if c > 0.38 else "Um pedaço, só." if c > 0.12 else "Um risquinho no canto.", 99)

func _soltar_material() -> void:
	if _segura < 0: return
	var i := _segura
	_segura = -1
	_atualizar_material(i)
	_listar_materiais()
	_medir()
	if _primeiro and Acoes.dispositivo != "toque": _primeiro.grab_focus.call_deferred()

func _girar(q: float) -> void:
	if s == null or s.colocados.is_empty(): return
	var i := _segura if _segura >= 0 else s.colocados.size() - 1
	s.colocados[i].rot += q * PI / 12.0
	_atualizar_material(i)
	_medir()

func _tirar() -> void:
	if s.colocados.is_empty(): return
	var i := _segura if _segura >= 0 else s.colocados.size() - 1
	_livre[s.colocados[i].mat] = int(_livre.get(s.colocados[i].mat, 0)) + 1
	s.colocados.remove_at(i)
	var n := _pecas.get_child(i)
	_pecas.remove_child(n)
	n.queue_free()
	_segura = -1
	for k in s.colocados.size(): _atualizar_material(k)
	_listar_materiais()
	_medir()
	if _primeiro: _primeiro.grab_focus.call_deferred()

func _ao_fogo() -> void:
	if s.colocados.is_empty():
		Som.tocar("nao")
		return
	_segura = -1
	s.medir()
	if s.mistura.is_empty():
		Som.tocar("nao")
		_dizer("Está fora da bigorna.")
		return
	for c: Dictionary in s.colocados: Jogo.tirar(c.mat)
	_desenhar_peca()
	_ir(F.FOGO)

# ---------------------------------------------------------------- a peça em 3D
func _desenhar_peca() -> void:
	var m := Malha.new()
	m.varia = 0.03
	var cor := Color(s.mistura.cor)
	var lim := 2.6 + float(s.mistura.resistencia) * 3.2
	for i in SessaoForja.N - 1:
		if s.v[i] <= 0.0 or s.v[i + 1] <= 0.0:
			continue
		var x0 := s.x_de(i) * esc; var x1 := s.x_de(i + 1) * esc
		var w0 := s.w[i] * esc; var w1 := s.w[i + 1] * esc
		var c0 := s.c[i] * esc; var c1 := s.c[i + 1] * esc
		var h0 := clampf(s.v[i] / (2.0 * s.w[i] * s.dx) * esc, 0.008, 0.16)
		var h1 := clampf(s.v[i + 1] / (2.0 * s.w[i + 1] * s.dx) * esc, 0.008, 0.16)
		# Metal cansado fica azulado e opaco: o ponto fraco se vê antes de partir.
		var k := clampf((s.cansaco[i] / lim - 0.45) * 1.4, 0.0, 0.75)
		var cf := cor.lerp(Color("#28324a"), k)
		var o := Vector3((x0 + x1) * 0.5, minf(h0, h1) * 0.4, (c0 + c1) * 0.5)
		m.t = Transform3D.IDENTITY
		for l: float in [-1.0, 1.0]:
			var a := Vector3(x0, h0, c0 + w0 * 0.55 * l); var b := Vector3(x1, h1, c1 + w1 * 0.55 * l)
			m.quad(Vector3(x0, h0, c0), Vector3(x1, h1, c1), b, a, cf.lightened(0.06), o)
			m.quad(a, b, Vector3(x1, 0, c1 + w1 * l), Vector3(x0, 0, c0 + w0 * l), cf.darkened(0.08), o)
	# Trincas à vista.
	var r := RandomNumberGenerator.new()
	r.seed = 7
	for q in int(s.trinca * 14.0):
		var i := r.randi_range(4, SessaoForja.N - 5)
		if s.v[i] <= 0.0: continue
		var h := clampf(s.v[i] / (2.0 * s.w[i] * s.dx) * esc, 0.008, 0.16)
		m.em(Vector3(s.x_de(i) * esc, h, (s.c[i] + r.randf_range(-0.6, 0.6) * s.w[i]) * esc), Vector3(0, r.randf_range(0, 180), 0)).caixa(Vector3(0.09 + 0.08 * s.trinca, 0.006, 0.008), Color("#120c0a"))
	_peca.mesh = m.pronta()
	_peca.material_override = _mat_peca

func _calor_visual() -> void:
	# Corpo negro estilizado: escuro, rubro, laranja, amarelo, branco.
	var t := s.temp
	var c := Color("#3a0804")
	var pts := [[0.10, "#000000"], [0.22, "#4a0a04"], [0.36, "#a81c08"], [0.50, "#e8480e"], [0.64, "#ff8a22"], [0.78, "#ffc850"], [0.95, "#fff2d0"]]
	for i in pts.size() - 1:
		if t >= pts[i][0]: c = Color(pts[i][1]).lerp(Color(pts[i + 1][1]), clampf(inverse_lerp(pts[i][0], pts[i + 1][0], t), 0, 1))
	_mat_peca.set_shader_parameter("cor_brilho", c)
	_mat_peca.set_shader_parameter("brilho", smoothstep(0.08, 0.5, t) * 0.95)
	_mat_peca.set_shader_parameter("tom", Color.WHITE.lerp(Color(0.18, 0.15, 0.14), s.queima * 0.85))
	var e := s.estado_calor()
	var larg := s.dx * SessaoForja.N * esc * 0.36
	for p: CPUParticles3D in [_fagulha, _fumaca]:
		p.emission_box_extents = Vector3(larg, 0.02, s.ymax * esc * 0.5)
		p.position = _peca.position + Vector3.UP * 0.06
	# No ponto certo o material "acorda": solta centelhas finas. Passou, solta fumaça escura.
	_fagulha.emitting = e >= 0.0 and e <= 1.0
	_fumaca.emitting = e > 1.05
	_luz.light_energy = 0.35 + (0.6 if _fole else 0.0) + t * 0.5
	_brasas.speed_scale = 2.2 if _fole else 0.8
	Som.laco("fogo", (0.5 if _fole else 0.22) if fase == F.FOGO else 0.08, 0.7 + clampf(e, -1, 2) * 0.35)

# ---------------------------------------------------------------- laço
func _process(delta: float) -> void:
	_fogo.uv1_offset.y = fposmod(_fogo.uv1_offset.y + delta * 0.3, 1.0)
	_t += delta
	_dica_t -= delta
	if _dica_t < 0.0: _dica.modulate.a = maxf(0.0, _dica.modulate.a - delta * 2.0)
	if s == null or s.mistura.is_empty() and fase > F.MONTAR: return
	var ctrl := Acoes.direcao()
	match fase:
		F.MONTAR:
			_silhueta.position.y = 0.004 + (0.002 if fmod(_t, 1.2) < 0.6 else 0.0)
			if _segura >= 0 and not _arrasta and ctrl != Vector2.ZERO:
				var c: Dictionary = s.colocados[_segura]
				c.pos = _dentro(c.pos + ctrl * delta * 0.55 / esc)
				_atualizar_material(_segura)
				_seq += 1
				if _seq % 6 == 0: _medir()
		F.FOGO:
			_fole = _fole_btn or Input.is_action_pressed("atacar")
			_peca.position = _peca.position.lerp(Vector3(0, 0.02, -0.62), delta * 6.0)
			_brasas.emitting = true
			var q0 := s.queima
			var t0 := s.trinca
			s.aquecer(delta, _fole, true)
			_calor_visual()
			if s.queima > 0.08 and q0 <= 0.08: _dizer("Cheiro de coisa queimada. O que ele tinha de especial está indo embora.")
			if s.trinca > t0 and int(s.trinca * 14) > int(t0 * 14):
				_desenhar_peca()
				Som.tocar("racha", 1.4, 0.5)
				_dizer("Estalou. Está quente demais.")
			if s.quebrou(): _concluir()
		F.BIGORNA:
			_fole = false
			_peca.position = _peca.position.lerp(Vector3.ZERO, delta * 9.0)
			s.aquecer(delta, false, false)
			_calor_visual()
			if ctrl != Vector2.ZERO and Acoes.dispositivo != "toque":
				_cursor = _dentro(_cursor + ctrl * delta * 0.75 / esc)
			if _carga >= 0.0: _carga = minf(_carga + delta * 1.15, 1.0)
			var alt := 0.14 + maxf(_carga, 0.0) * 0.75
			_mira.position = Vector3(_cursor.x * esc, 0.17, _cursor.y * esc)
			_mira.scale = Vector3.ONE * (0.9 + maxf(_carga, 0.0) * 0.9)
			_martelo.position = _martelo.position.lerp(_mira.position + Vector3(0, alt, 0.0), 1.0 - exp(-22.0 * delta))
			_martelo.rotation.x = lerpf(_martelo.rotation.x, -maxf(_carga, 0.0) * 0.7, delta * 14.0)

func _dentro(p: Vector2) -> Vector2:
	var hx := s.dx * SessaoForja.N * 0.5
	return Vector2(clampf(p.x, -hx, hx), clampf(p.y, -s.ymax * 1.1, s.ymax * 1.1))

func _na_bigorna(tela: Vector2) -> Vector2:
	var o := _cam.project_ray_origin(tela)
	var d := _cam.project_ray_normal(tela)
	if absf(d.y) < 0.01: return Vector2.ZERO
	var p := o + d * ((global_position.y + 0.03 - o.y) / d.y) - global_position
	return Vector2(p.x, p.z) / esc

func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("desviar") and not (e is InputEventMouse):
		if fase == F.INTENCAO:
			if tipo == "": sair()
			else: tipo = ""; _ir(F.INTENCAO)
		elif fase == F.MONTAR:
			if _segura >= 0: _tirar()
			else: _ir(F.INTENCAO)
	if fase == F.MONTAR: _entrada_montar(e)
	elif fase == F.FOGO and e.is_action_pressed("interagir"): _ir(F.BIGORNA)
	elif fase == F.BIGORNA: _entrada_martelo(e)

func _entrada_montar(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			var p := _na_bigorna(e.position)
			var melhor := -1
			var dist := 1e9
			for i in s.colocados.size():
				var c: Dictionary = s.colocados[i]
				var pol := Materiais.poligono(Dados.material(c.mat))
				var d: float = p.distance_to(c.pos)
				if (Geometry2D.is_point_in_polygon((p - c.pos).rotated(-c.rot), pol) or d < 0.09 / esc) and d < dist:
					dist = d
					melhor = i
			if melhor >= 0:
				_segura = melhor
				_arrasta = true
		elif _arrasta:
			_arrasta = false
			_soltar_material()
	elif e is InputEventMouseMotion and _arrasta and _segura >= 0:
		s.colocados[_segura].pos = _dentro(_na_bigorna(e.position))
		_atualizar_material(_segura)
		_seq += 1
		if _seq % 5 == 0: _medir()
	elif e.is_action_pressed("aparar"): _girar(-1)
	elif e.is_action_pressed("correr"): _girar(1)
	elif e.is_action_pressed("atacar_forte") and not e is InputEventMouse: _tirar()
	elif e.is_action_pressed("interagir"): _ao_fogo()
	elif _segura >= 0 and (e.is_action_pressed("ui_accept") or e.is_action_pressed("atacar")) and not e is InputEventMouse:
		get_viewport().set_input_as_handled()
		_soltar_material()

func _entrada_martelo(e: InputEvent) -> void:
	if e is InputEventMouse and (e is InputEventMouseMotion or e is InputEventMouseButton): _cursor = _dentro(_na_bigorna(e.position))
	if e.is_action_pressed("aparar"): _ir(F.FOGO); return
	if e.is_action_pressed("interagir"): _ir(F.TEMPERA); return
	var aperta: bool = e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT or not e is InputEventMouse and (e.is_action("atacar") or e.is_action("ui_accept"))
	if not aperta or e.is_echo(): return
	if e.is_pressed(): _carga = 0.0
	elif _carga >= 0.0:
		var f := 0.25 + _carga * 0.75
		_carga = -1.0
		_bater(f)

func _bater(f: float) -> void:
	# A mão do aprendiz ainda treme; a bigorna boa e a prática firmam.
	var tremor := s.dx * 1.1 * (1.0 - s.controle) * (1.0 - Evolucao.nivel("forja")) * f
	var ev := s.martelar(_cursor.x + randfn(0.0, tremor * 0.5), _cursor.y + randfn(0.0, tremor * 0.3), f)
	_martelo.position = _mira.position + Vector3(0, 0.02, 0)
	_martelo.rotation.x = 0.0
	Acoes.vibrar(0.3 + f * 0.7, 0.06 + f * 0.06)
	if not ev.acertou:
		Som.tocar("metal_frio", 1.2, 0.5)
		return
	var est := s.estado_calor()
	Som.tocar("metal_frio" if ev.frio else "metal_mole" if est > 0.9 else "metal", lerpf(1.2, 0.8, f), 0.5 + f * 0.5)
	var brasa := Color("#ffd070") if s.temp > 0.35 else Color("#d8d0c0")
	Efeitos.estouro(global_position + Vector3(_cursor.x * esc, 0.08, _cursor.y * esc), brasa, int(5 + f * 14 * clampf(s.temp * 1.5, 0.3, 1)), 2.2, 0.018, 6.0, self)
	_desenhar_peca()
	if ev.trinca > 0.02:
		Som.tocar("racha", 1.3, 0.6)
		_dizer("Rachou um pouco. O material estava frio." if ev.frio else "O metal cansou nesse ponto. Olhe a mancha azulada.")
	elif ev.torto: _dizer("Fugiu do martelo. Mole assim, ele entorta.")
	elif ev.frio: _dizer("O golpe voltou na mão. Frio.")
	elif s.golpes == 12 and s.forma() > 0.72: _dizer("Já está com cara de alguma coisa. Mais uma?")
	if s.quebrou(): _concluir()

# ---------------------------------------------------------------- 4. têmpera e 5. acabamento
func _mergulhar(l: String) -> void:
	var q: Dictionary = Dados.forja.liquidos[l]
	if q.material != "": Jogo.tirar(q.material)
	var est := s.estado_calor()
	var ev := s.temperar(l)
	Som.tocar("chiado", 1.2 - float(q.severidade) * 0.5, 0.4 + clampf(est, 0, 1) * 0.6)
	Efeitos.estouro(global_position + Vector3(0, 0.2, 0), Color("#e8e4dc"), 26, 1.8, 0.09, -1.5, self)
	_calor_visual()
	_desenhar_peca()
	_dizer(ev.texto + (" Ouviu-se um estalo." if ev.trincou else ""), 5)
	if ev.efeito != "": Caderno.anotar("forja", "tempera_%s_%s" % [l, s.principal()], "%s mergulhado em %s: %s" % [Dados.material(s.principal()).curto, str(q.nome).to_lower(), ev.texto])
	_limpar(_lista)
	_rol.visible = false
	await get_tree().create_timer(1.8).timeout
	if is_inside_tree(): _depois_tempera()

func _depois_tempera() -> void:
	_concluir()

func _concluir() -> void:
	_fagulha.emitting = false
	_fumaca.emitting = false
	Som.laco("fogo", 0.0)
	_resultado = s.concluir(melhor_martelo())
	Jogo.salvar()
	if not _resultado.ok: _ir(F.REVELAR)
	elif Dados.parte(tipo, parte).classe != "principal":
		Jogo.d.partes.append(_resultado.parte)
		_ir(F.REVELAR)
	else:
		_encaixe = {parte: _resultado.parte}
		_ir(F.ACABAR)

static func melhor_martelo() -> Dictionary:
	var m := {}
	for it: Dictionary in Jogo.d.itens:
		if it.has("forja_chance"):
			if m.is_empty() or float(it.forja_chance) * int(it.forja_estrelas) > float(m.forja_chance) * int(m.forja_estrelas): m = it
	return m

## Escolher o que prender em cada lugar: parte já forjada, material cru, ou nada.
func _acabamento() -> void:
	_dizer("A peça está pronta. Prende o quê nela?", 99)
	_lista.add_child(_letra("Acabamento", 34))
	var ps: Array = Dados.tipos[tipo].partes
	for i in ps.size():
		var d: Dictionary = ps[i]
		if d.id == parte or i >= FabricaItem.partes_liberadas(): continue
		var p: Dictionary = _encaixe.get(d.id, {})
		var b := _bt(_lista, "%s: %s" % [d.nome, "—" if p.is_empty() else Dados.material(p.props.principal).curto], _opcoes_encaixe.bind(d.id))
		b.clip_text = true
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_bt(_lista, "Revelar", _montar_final)
	_bt(_lista, "Guardar só esta parte", func() -> void:
		Jogo.d.partes.append(_resultado.parte)
		_ir(F.REVELAR))
	_primeiro = _lista.get_child(1) as Button

func _opcoes_encaixe(pid: String) -> void:
	_limpar(_lista)
	_primeiro = null
	_lista.add_child(_letra(Dados.parte(tipo, pid).nome, 34))
	_bt(_lista, "Nada", func() -> void: _devolver(pid); _ir(F.ACABAR))
	for p: Dictionary in Jogo.d.partes:
		if p.tipo == tipo and p.parte == pid:
			_bt(_lista, "%s (%s)" % [Dados.material(p.props.principal).curto, Dados.qualidade(p.qualidade).nome], func() -> void:
				_devolver(pid)
				Jogo.d.partes.erase(p)
				_encaixe[pid] = p
				_ir(F.ACABAR))
	for id: String in Jogo.d.materiais:
		if Dados.material(id).tipo in ["liquido", "carne"]: continue
		var b := _bt(_lista, "%s cru ×%d" % [Dados.material(id).curto, Jogo.qtd(id)], func() -> void:
			_devolver(pid)
			Jogo.tirar(id)
			_encaixe[pid] = FabricaItem.parte_crua(tipo, pid, id)
			_encaixe[pid].crua = id
			_ir(F.ACABAR))
		b.focus_entered.connect(func() -> void: _dizer(Materiais.sentir(Dados.material(id)), 9))
	_primeiro.grab_focus.call_deferred()

func _devolver(pid: String) -> void:
	if not _encaixe.has(pid): return
	var p: Dictionary = _encaixe[pid]
	if p.has("crua"): Jogo.dar(p.crua, 1, true)
	else: Jogo.d.partes.append(p)
	_encaixe.erase(pid)

func _montar_final() -> void:
	var it := FabricaItem.novo_item(tipo, _encaixe)
	Jogo.d.itens.append(it)
	_resultado.item = it
	_ir(F.REVELAR)

static func registrar(it: Dictionary) -> void:
	var mats := {}
	for p: String in it.partes:
		for id: String in it.partes[p].props.materiais:
			if Dados.materiais.has(id): mats[Dados.material(id).nome.to_lower()] = true
	var nomes: Array = mats.keys()
	nomes.sort()
	var ef := PackedStringArray()
	for e: Dictionary in it.efeitos: ef.append(str(e.texto))
	Caderno.anotar("forja", it.tipo + "|" + "|".join(nomes), "%s na forja = %s. %s" % [" + ".join(nomes), it.nome, " ".join(ef)])

func _revelar() -> void:
	_silhueta.visible = false
	var cx := PanelContainer.new()
	cx.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	cx.grow_horizontal = Control.GROW_DIRECTION_BOTH
	cx.grow_vertical = Control.GROW_DIRECTION_BOTH
	cx.custom_minimum_size = Vector2(720, 0)
	_raiz.add_child(cx)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	cx.add_child(v)
	_dizer("", 0)
	if not _resultado.ok:
		Som.tocar("racha")
		var e := Dados.material(_resultado.escoria)
		_rot(v, "Escória", 46, Tema.TINTA, Tema.titulo())
		_rot(v, _resultado.texto, 26)
		_rot(v, "Sobrou: %s. %s" % [e.nome, Materiais.sentir(e)], 23)
		Caderno.anotar("erro", "%s_%s" % [_resultado.causa, s.principal()], "%s para %s de %s: a peça %s" % [Dados.material(s.principal()).curto if s.principal() != "" else "?", Dados.parte(tipo, parte).nome.to_lower(), Dados.tipos[tipo].nome.to_lower(), Dados.forja.causas.get(_resultado.causa, "")])
	else:
		Som.tocar("revelar")
		var it: Dictionary = _resultado.get("item", {})
		var q: Dictionary = Dados.qualidade(int(it.qualidade) if not it.is_empty() else int(_resultado.parte.qualidade))
		if not it.is_empty():
			_rot(v, it.nome, 42, Tema.TINTA, Tema.titulo())
			var f := FotoItem.new()
			f.item = it
			f.tamanho = Vector2i(660, 200)
			v.add_child(f)
			_rot(v, FabricaItem.descrever(it), 23)
			registrar(it)
		else:
			var p: Dictionary = _resultado.parte
			_rot(v, FabricaItem.nome_parte(p), 40, Tema.TINTA, Tema.titulo())
			_rot(v, str(q.nome), 28, Color(q.cor).darkened(0.35))
			for d: String in p.defeitos: _rot(v, "✕ " + str(Dados.forja.defeitos[d].texto), 22)
			_rot(v, "Guardada com as outras partes. A bancada sabe o que fazer com ela.", 22)
		if _resultado.sorte: _rot(v, "O martelo cantou diferente no último golpe.", 24, Tema.BRASA)
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 14)
	v.add_child(h)
	var it2: Dictionary = _resultado.get("item", {})
	if not it2.is_empty() and Dados.tipos[it2.tipo].espaco != "":
		_bt(h, "Vestir agora", func() -> void:
			if not Jogo.esta_equipado(it2.uid): Jogo.equipar(it2)
			sair())
	_bt(h, "Forjar de novo", func() -> void: cx.queue_free(); tipo = ""; _resultado = {}; _encaixe = {}; _ir(F.INTENCAO))
	_bt(h, "Sair", sair)
	Jogo.salvar()

func _rot(v: Container, t: String, tam: int, cor := Tema.TINTA, f: Font = null) -> void:
	var l := Tema.rotulo(t, tam, cor, f)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l)
