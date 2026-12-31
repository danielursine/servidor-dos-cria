class_name TelaForja
extends Node3D
## A forja vista de perto. Não há menu de itens: põe-se matéria na bigorna, esquenta-se pedaço por
## pedaço, bate-se, banha-se, passa-se no rebolo e monta-se. As regras moram em metal_vivo e leitura;
## aqui só se mostra e se recebe a mão do jogador. O compasso ficou só para a música.

signal terminou

enum F {MONTAR, LEMBRAR, FOGO, BIGORNA, TEMPERA, REFINO, ACABAR, REVELAR}
const PASSOS := ["escolhendo material", "lembrando receita", "no fogo", "na bigorna", "na têmpera", "no rebolo", "acabamento", "peça pronta"]

const AZUL := Color("#8fe6ff")   ## cor do compasso: lê bem tanto no ferro escuro quanto na peça em brasa
const LEVE := 0.42
const PESADA := 0.95
const VULTO := Vector3(1.08, 0.22, -0.04)   ## onde paira a peça pronta, à direita da bigorna
const VIRA := PI        ## as peças olham para -Z; a câmera está em +Z
const COCHO := Vector3(2.5, -0.12, 0.1)
const REBOLO := Vector3(-3.0, -0.42, 0.0)
const RODA := 0.46
const ERGUER := 0.7              ## segundos para o martelo chegar no alto

var fase := F.MONTAR
var s: SessaoForja
var mv: MetalVivo:
	get: return s as MetalVivo
var tipo := ""
var parte := ""
var esc := 0.02                  ## cm -> metros na bigorna
var _cam: Camera3D
var _cam_de := Vector3(0, 1.95, 1.25)
var _cam_para := Vector3(0, 0, 0.06)
var _olho := Vector3(0, 0, 0.06)
var _abalo := 0.0
var _ui: CanvasLayer
var _raiz: Control
var _lista: VBoxContainer
var _rol: ScrollContainer
var _dica: Label
var _canto: DicasForja
var _alvo: AlvoForja
var _combo: Label
var _barra: HBoxContainer
var _silhueta: MeshInstance3D
var _fio: MeshInstance3D           ## contorno do desenho lembrado
var _aviso: MeshInstance3D         ## contorno vivo: azul aguenta, vermelho vai ceder
var _pecas: Node3D
var _peca: MeshInstance3D
var _mat_peca: ShaderMaterial
var _fagulha: CPUParticles3D
var _fumaca: CPUParticles3D
var _fogo: StandardMaterial3D
var _brasas: CPUParticles3D
var _luz: OmniLight3D
var _chave: OmniLight3D          ## a lamparina acompanha quem trabalha
var _liquido: MeshInstance3D
var _cursor := Vector2.ZERO      ## em cm
var leve := false                ## modo leve: sem partículas nem camadas de música
var _martelo: Node3D
var _queda := 9.0                ## segundos desde a última pancada
var _segura := -1                ## índice do material sendo posicionado
var _arrasta := false
var _folego := 0.0               ## o fole acabou de soprar
var _mao := {}                   ## materiais ainda na mão durante a montagem
var _com := {}                   ## martelo escolhido
var _musica: MusicaForja
var _liq := ""
var _mergulho := -1.0            ## batida em que a peça entrou no líquido
var _bafos := 0
var _bafo: Array[CPUParticles3D] = []
var _bafo_i := 0
var _palpite := ""
var _resultado := {}
var _encaixe := {}
var _t := 0.0
var _seq := 0
var _papel: Control
var _primeiro: Button
var _molde := {}                 ## molde da parede em uso (dados/forja.json), ou {}
var _medida: MedidaDeMateria
var _fantasma: MeshInstance3D    ## a peça pronta, em vulto, ao lado da bigorna
var _dica_t := 0.0
var _ergue := -1.0               ## há quanto tempo a mão segura o martelo no alto
var _sopra := false
var _foco := 0.0                 ## fogo e rebolo: que pedaço da peça está no lugar, de -1 a 1
var _dedo_x := 0.0
var _seguidas := 0               ## pancadas boas em sequência
var _brasa_peca: ShaderMaterial  ## calor, trinca e brilho por pedaço
var _img: Image
var _tex: ImageTexture
var _roda: MeshInstance3D
var _lixando := false
var _pronta: MeshInstance3D      ## a arma tomando corpo durante a montagem
var _revela: Revelacao

func _ready() -> void:
	Vigia.passo("forja: abrindo")
	leve = Jogo.opcoes.forja_leve
	Efeitos.quietos = leve
	Ambiente.na_forja = true
	_com = Martelo.na_mao()
	_cena()
	_interface()
	_musica = MusicaForja.new()
	_musica.leve = leve
	add_child(_musica)
	_nova_peca()
	Vigia.passo("forja: aberta")

func _exit_tree() -> void:
	Vigia.passo("forja: fechada")
	Efeitos.quietos = false
	Ambiente.na_forja = false
	Som.laco("fogo", 0.0)

# ---------------------------------------------------------------- cenário
func _cena() -> void:
	_cam = Camera3D.new()
	add_child(_cam)
	_cam.fov = 40
	_cam.near = 0.05
	_cam.far = 14.0
	var amb := Environment.new()
	amb.background_mode = Environment.BG_COLOR
	amb.background_color = Color("#0d0a12")
	amb.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	amb.ambient_light_color = Color("#4a4270")
	amb.ambient_light_energy = 0.12
	_cam.environment = amb
	_cam.position = _cam_de
	_cam.look_at_from_position(global_position + _cam_de, global_position + _olho)
	_cam.make_current()
	var m := Malha.new()
	var ferro := Color("#565a64")
	# Bigorna: mesa lisa de tanto uso, cintura, pé e chifre.
	var aco := Color("#5e6c86")
	m.tex().em(Vector3(0, -0.012, 0)).caixa(Vector3(1.9, 0.024, 1.06), aco)
	for l: float in [-0.522, 0.522]: m.em(Vector3(0, 0.001, l)).caixa(Vector3(1.9, 0.012, 0.016), Color("#a8b8d0"))
	for l: float in [-0.942, 0.942]: m.em(Vector3(l, 0.001, 0)).caixa(Vector3(0.016, 0.012, 1.06), Color("#8698b4"))
	# Marcas de anos de martelo.
	for i in 11: m.em(Vector3(-0.8 + i * 0.16, 0.001, 0.36 * sin(i * 2.4)), Vector3(0, i * 47, 0)).caixa(Vector3(0.10 + 0.03 * (i % 3), 0.004, 0.012), aco.darkened(0.16))
	m.tex("gaia_forja_bigorna-ferro", 0.55)
	m.em(Vector3(0, -0.15, 0)).caixa(Vector3(1.86, 0.25, 1.02), ferro)
	m.em(Vector3(0, -0.42, 0)).caixa(Vector3(1.0, 0.32, 0.6), ferro.darkened(0.2))
	m.em(Vector3(0, -0.72, 0)).caixa(Vector3(1.5, 0.3, 0.86), ferro.darkened(0.1), 0.8)
	m.em(Vector3(-1.26, -0.13, 0), Vector3(0, 0, 90)).cilindro(0.3, 0.05, 0.68, 8, ferro)
	m.tex("gaia_madeira_casa", 0.6).em(Vector3(0, -1.0, 0)).caixa(Vector3(11, 0.1, 7), Color("#3a2618"))
	# Fornalha: boca alta para o fogo aparecer por cima da bigorna, coifa e chaminé.
	m.tex("gaia_forja_fornalha-pedra", 0.3)
	for i in 44: m.em(Vector3(-5.4 + (i % 11) * 1.1 + (0.5 if (i / 11) % 2 == 1 else 0.0), -0.68 + (i / 11) * 0.64, -1.95)).caixa(Vector3(1.05, 0.6, 0.4), Color("#5a5260"))
	m.tex().em(Vector3(0, 0.6, -2.2)).caixa(Vector3(13, 4.4, 0.1), Color("#1c1418"))
	m.tex("gaia_forja_fornalha-pedra", 0.3)
	var tij := Color("#8a4a38")
	m.em(Vector3(0, -0.6, -1.45)).caixa(Vector3(2.0, 0.76, 0.6), tij)
	for l: float in [-0.86, 0.86]: m.em(Vector3(l, 0.12, -1.45)).caixa(Vector3(0.3, 0.72, 0.6), tij)
	m.em(Vector3(0, 0.6, -1.45)).caixa(Vector3(2.12, 0.26, 0.68), tij.lightened(0.08))
	m.em(Vector3(0, 1.3, -1.5)).caixa(Vector3(1.6, 1.2, 0.56), tij.darkened(0.15), 0.62)
	m.tex().em(Vector3(0, 0.12, -1.6)).caixa(Vector3(1.44, 0.72, 0.1), Color("#160c0a"))
	for i in 9: m.em(Vector3(-0.58 + i * 0.145, -0.2 + (i % 3) * 0.02, -1.3 + (i % 2) * 0.12), Vector3(i * 31, i * 57, i * 13)).caixa(Vector3(0.18, 0.12, 0.16), Color("#2a1814") if i % 3 else Color("#5a2210"))
	# Cocho da têmpera.
	var mad := Color("#6a4326")
	m.tex("gaia_madeira_casa", 0.6)
	for l: float in [-0.5, 0.5]:
		m.em(COCHO + Vector3(0, -0.2, l)).caixa(Vector3(2.1, 0.5, 0.09), mad)
		m.em(COCHO + Vector3(l * 2.1, -0.2, 0)).caixa(Vector3(0.09, 0.5, 1.09), mad.darkened(0.1))
	m.em(COCHO + Vector3(0, -0.6, 0)).caixa(Vector3(1.7, 0.5, 0.8), mad.darkened(0.35))
	m.tex()
	for l: float in [-0.72, 0.72]: m.em(COCHO + Vector3(l, -0.2, 0)).caixa(Vector3(0.07, 0.52, 1.14), ferro.darkened(0.3))
	m.no(self)
	_montar_rebolo(mad, ferro)
	_liquido = MeshInstance3D.new()
	var ql := QuadMesh.new()
	ql.size = Vector2(2.0, 0.94)
	ql.orientation = PlaneMesh.FACE_Y
	_liquido.mesh = ql
	_liquido.position = COCHO + Vector3(0, -0.06, 0)
	_liquido.material_override = Malha.material_novo()
	_liquido.material_override.set_shader_parameter("tom", Color("#1c2c40"))
	add_child(_liquido)
	var br := MeshInstance3D.new()
	var boca := QuadMesh.new()
	boca.size = Vector2(1.42, 0.62)
	br.mesh = boca
	br.position = Vector3(0, 0.1, -1.5)
	_fogo = Malha.brilhante(Color.WHITE).duplicate()
	_fogo.albedo_texture = load("res://recursos/texturas/gaia/gaia_forja_fogo_01.png")
	_fogo.albedo_color = Color("#a88478")
	_fogo.uv1_scale = Vector3(1.5, 0.6, 1)
	br.material_override = _fogo
	add_child(br)
	_brasas = Efeitos.rastro_continuo(Color("#ffb040"), 16, 0.8, 1.0, 0.05)
	_brasas.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_brasas.emission_box_extents = Vector3(0.6, 0.05, 0.05)
	_brasas.position = Vector3(0, 0.0, -1.2)
	_brasas.emitting = not leve
	add_child(_brasas)
	_luz = OmniLight3D.new()
	_luz.light_color = Color("#ff8a3a")
	_luz.omni_range = 5.5
	_luz.position = Vector3(0, 0.75, -0.75)
	add_child(_luz)
	# Lamparina atrás de quem forja: o bastante para ver a mesa.
	_chave = OmniLight3D.new()
	var chave := _chave
	chave.light_color = Color("#dfe4ff")
	chave.light_energy = 0.7
	chave.omni_range = 6.5
	chave.position = Vector3(1.0, 1.9, 1.3)
	add_child(chave)
	_silhueta = MeshInstance3D.new()
	_silhueta.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_silhueta)
	_pecas = Node3D.new()
	add_child(_pecas)
	_peca = MeshInstance3D.new()
	add_child(_peca)
	_mat_peca = Malha.material_novo()
	_brasa_peca = ShaderMaterial.new()
	_brasa_peca.shader = load("res://recursos/sombreadores/metal_vivo.gdshader")
	_brasa_peca.set_shader_parameter("colunas", float(SessaoForja.N))
	_img = Image.create(SessaoForja.N, 1, false, Image.FORMAT_RGB8)
	_tex = ImageTexture.create_from_image(_img)
	_brasa_peca.set_shader_parameter("dados", _tex)
	_brasa_peca.set_shader_parameter("cru", _tex)
	_aviso = MeshInstance3D.new()
	_aviso.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_aviso.material_override = _luminoso(4)
	_peca.add_child(_aviso)
	_fagulha = Efeitos.rastro_continuo(Color("#ffe9a0"), 14, 0.7, 0.5, 0.012)
	_fagulha.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_fagulha.emitting = false
	add_child(_fagulha)
	_fumaca = Efeitos.rastro_continuo(Color("#3a3432"), 16, 1.3, 0.7, 0.11)
	_fumaca.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_fumaca.emitting = false
	add_child(_fumaca)
	_fazer_vapor()
	_martelo = Node3D.new()
	add_child(_martelo)
	_vestir_martelo()

## Roda de pedra num cavalete, à esquerda da bigorna.
func _montar_rebolo(mad: Color, ferro: Color) -> void:
	var m := Malha.new()
	m.tex("gaia_madeira_casa", 0.6)
	for l: float in [-0.2, 0.2]:
		for q: float in [-0.34, 0.34]: m.em(REBOLO + Vector3(q, -0.24, l), Vector3(0, 0, q * 40.0)).caixa(Vector3(0.09, 0.72, 0.07), mad)
	m.tex().em(REBOLO + Vector3(0, 0, 0), Vector3(90, 0, 0)).cilindro(0.04, 0.04, 0.6, 8, ferro)
	m.no(self)
	var r := Malha.new()
	r.varia = 0.05
	r.em(Vector3.ZERO, Vector3(90, 0, 0)).cilindro(RODA, RODA, 0.2, 18, Color("#a39a8c"))
	r.em(Vector3(0, 0, 0.012), Vector3(90, 0, 0)).cilindro(RODA * 0.78, RODA * 0.78, 0.2, 18, Color("#8a8074"))
	r.em(Vector3(0, 0, 0.03), Vector3(90, 0, 0)).cilindro(0.11, 0.11, 0.2, 10, Color("#4c4a52"))
	for i in 6: r.em(Vector3(cos(TAU * i / 6.0), sin(TAU * i / 6.0), 0) * RODA * 0.6 + Vector3(0, 0, 0.11), Vector3(0, 0, i * 60)).caixa(Vector3(0.14, 0.03, 0.01), Color("#5c554c"))
	_roda = r.no(self, REBOLO)

func _luminoso(prioridade: int) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	if prioridade > 0:
		m.no_depth_test = true
		m.render_priority = prioridade
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

func _vestir_martelo() -> void:
	for f in _martelo.get_children(): f.queue_free()
	var mi := MeshInstance3D.new()
	if _com.is_empty(): mi.mesh = Malha.new().em(Vector3(0, 0.14, 0)).cilindro(0.028, 0.03, 0.62, 6, Color("#6a4326")).em(Vector3(0, 0.5, 0)).caixa(Vector3(0.3, 0.17, 0.17), Color("#6c6a70")).pronta()
	else: mi.mesh = ModeloArma.malha(_com)
	mi.material_override = Malha.material()
	# O modelo aponta para cima; aqui a face bate para baixo e o cabo vem para quem forja.
	mi.transform = Transform3D(Basis(Vector3.UP, Vector3.FORWARD, Vector3.LEFT) * 0.8, Vector3(0, 0.03, 0.4))
	_martelo.add_child(mi)

func _trocar_martelo() -> void:
	var l := Martelo.disponiveis()
	if l.size() < 2 and not (_com.is_empty() and l.size() == 1):
		_dizer("Só tem este martelo.")
		return
	_com = l[(l.find(_com) + 1) % l.size()]
	_vestir_martelo()
	var p := Martelo.perfil(_com)
	if s: s.martelo = p
	if s and s.compasso: s.compasso.empunhar(p)
	_musica.tom = p.tom
	Som.nota("forja_malho", 1.0 / p.ritmo, 0.6)
	_dizer("%s: %s." % [_com.nome, Martelo.sentir(p)] if Martelo.sentir(p) != "" else _com.nome)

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
	_alvo = AlvoForja.new()
	_raiz.add_child(_alvo)
	_raiz.move_child(_alvo, 0)
	var faixa := CenterContainer.new()
	faixa.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	faixa.offset_left = 380; faixa.offset_right = -30; faixa.offset_top = 42; faixa.offset_bottom = 100
	faixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_raiz.add_child(faixa)
	_dica = Tema.rotulo("", 25, Tema.CLARO)
	_dica.add_theme_stylebox_override("normal", Arte.caixa("placa", 14.0, 12.0))
	_dica.add_theme_color_override("font_outline_color", Color(0.1, 0.06, 0.04, 0.95))
	_dica.add_theme_constant_override("outline_size", 4)
	_dica.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dica.mouse_filter = Control.MOUSE_FILTER_IGNORE
	faixa.add_child(_dica)
	_medida = MedidaDeMateria.new(460.0)
	_medida.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_medida.offset_left = -60; _medida.offset_right = 400; _medida.offset_top = 104; _medida.offset_bottom = 160
	_medida.visible = false
	_raiz.add_child(_medida)
	_canto = DicasForja.new()
	_raiz.add_child(_canto)
	_combo = Tema.rotulo("", 58, Tema.CLARO, Tema.titulo())
	_combo.add_theme_color_override("font_outline_color", Color(0.1, 0.06, 0.04, 0.95))
	_combo.add_theme_constant_override("outline_size", 12)
	_combo.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_combo.offset_left = -190; _combo.offset_right = -40; _combo.offset_top = 106; _combo.offset_bottom = 190
	_combo.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_combo.pivot_offset = Vector2(110, 42)
	_combo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_raiz.add_child(_combo)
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
	b.pressed.connect(func() -> void: Som.tocar("menu"); f.call_deferred())
	pai.add_child(b)
	if foco and _primeiro == null: _primeiro = b
	return b

const FALA := ["montar", "", "fogo", "bigorna", "tempera", "refino", "acabar", ""]
func _na_mao() -> Dictionary:
	if not s.mats.is_empty(): return s.mats
	var r := {}
	for c: Dictionary in s.colocados: r[c.mat] = 1.0
	return r

func _dizer(t: String, tempo := 4.0) -> void:
	_dica.text = t
	_dica.visible = t != ""
	_dica.modulate.a = 1.0
	_dica_t = tempo

# ---------------------------------------------------------------- fases
func _nova_peca() -> void:
	s = MetalVivo.nova()
	_molde = {}
	tipo = ""
	parte = ""
	esc = 1.62 / SessaoForja.LIVRE_CM
	_mao = Jogo.d.materiais.duplicate()
	_resultado = {}
	_encaixe = {}
	_limpar_peca()
	if _pronta: _pronta.visible = false
	_silhueta.visible = false
	_ir(F.MONTAR)

func _ir(f: F) -> void:
	# Botão tocado no mesmo instante em que a peça rachou: ela já acabou, não volta ao trabalho.
	if f in [F.FOGO, F.BIGORNA, F.TEMPERA, F.REFINO] and (s.compasso == null or not _resultado.is_empty()): return
	fase = f
	Vigia.passo("forja: " + PASSOS[f])
	_t = 0.0
	_primeiro = null
	_canto.canto(f in [F.FOGO, F.BIGORNA, F.REFINO])
	_canto.mudou_de_fase()
	if is_instance_valid(_papel): _papel.queue_free()
	if is_instance_valid(_revela): _revela.queue_free()
	_limpar(_lista)
	_limpar(_barra)
	_rol.visible = f in [F.MONTAR, F.LEMBRAR, F.TEMPERA, F.ACABAR]
	_ergue = -1.0; _sopra = false; _lixando = false; _foco = 0.0
	_alvo.regua = {}; _alvo.vivo = {}; _alvo.celulas = []; _alvo.notas = []
	_alvo.ligado = f in [F.FOGO, F.BIGORNA]
	_alvo.passo = {F.MONTAR: 0, F.LEMBRAR: 0, F.FOGO: 1, F.BIGORNA: 2, F.TEMPERA: 3, F.REFINO: 4, F.ACABAR: 5}.get(f, -1)
	_martelo.visible = f == F.BIGORNA
	_chave.position = Vector3(1.0, 1.9, 1.3) + (REBOLO + Vector3(-0.2, -0.4, 0.1) if f == F.REFINO else Vector3.ZERO)
	_aviso.visible = f == F.BIGORNA
	_combo.visible = f == F.BIGORNA
	if _pronta: _pronta.visible = false
	_liq = ""
	_mergulho = -1.0
	_medida.visible = f == F.MONTAR and s.molde
	if _fantasma: _fantasma.visible = f in [F.MONTAR, F.BIGORNA] and s.molde
	_cam_de = Vector3(0, 1.95, 1.25)
	_cam_para = Vector3(0, 0, 0.06)
	match f:
		F.MONTAR:
			_dizer(("Ponha na bigorna o que quiser. Quanto e como, é com você." if mv.giz == "" else "No giz: %s. Ponha matéria que chegue." % str(Dados.tipos[mv.giz].nome).to_lower()) if s.livre else str(_molde.texto) if s.molde else Dados.parte(tipo, parte).nome, 99)
			if s.molde: _medir()
			_listar_materiais()
			_bt(_barra, "⟲ %s" % _so_pag(-1), func() -> void: _girar(-1), false)
			_bt(_barra, "⟳ %s" % _so_pag(1), func() -> void: _girar(1), false)
			_bt(_barra, "Tirar %s" % _so_ctrl("atacar_forte"), _tirar, false)
			_bt(_barra, "Levar ao fogo %s" % _so_ctrl("interagir"), _ao_fogo, false)
			_bt(_barra, "Riscar %s" % _so_ctrl("usar_pocao"), _lembrar, false)
			_bt(_barra, "Sair %s" % _so_ctrl("desviar"), sair, false)
		F.LEMBRAR:
			_dizer("Risque no giz o que a mão já sabe fazer, ou use um molde de vestir." if not Jogo.d.receitas.is_empty() else "O giz só risca o que você já fez. Por ora, há os moldes de vestir.", 99)
			if tipo == "":
				for m: Dictionary in Dados.forja.moldes:
					var b := _bt(_lista, nome_molde(m), _usar_molde.bind(m))
					b.alignment = HORIZONTAL_ALIGNMENT_LEFT
					b.clip_text = true
					b.focus_entered.connect(_mostrar_molde.bind(m))
				_mostrar_molde(Dados.forja.moldes[0])
				for t: String in Jogo.d.receitas: _bt(_lista, Dados.tipos[t].nome, func() -> void: tipo = t; _ir(F.LEMBRAR))
			else:
				_lista.add_child(_letra(Dados.tipos[tipo].nome, 36))
				var ps: Array = Dados.tipos[tipo].partes
				for i in ps.size():
					if i >= FabricaItem.partes_liberadas(): continue
					_bt(_lista, ps[i].nome, _escolher_parte.bind(ps[i].id)).focus_entered.connect(_mostrar_silhueta.bind(ps[i].id))
				_mostrar_silhueta(ps[0].id)
			_bt(_barra, "Voltar %s" % _so_ctrl("desviar"), _voltar, false)
		F.FOGO:
			_cam_de = Vector3(0, 1.2, 1.5)
			_cam_para = Vector3(0, 0.46, -1.4)
			_pecas.visible = false
			_silhueta.visible = false
			_mostrar_combo(false)
			_dizer("Segure para soprar e %s. Só esquenta o que está na brasa." % ("arraste" if Acoes.dispositivo == "toque" else "mova a peça"), 8)
			var fl := _bt(_barra, "Fole (segure) %s" % _so_ctrl("atacar"), func() -> void: pass, false, 300)
			fl.button_down.connect(func() -> void: _sopra = true)
			fl.button_up.connect(func() -> void: _sopra = false)
			_bt(_barra, "À bigorna %s" % _so_ctrl("interagir"), func() -> void: _ir(F.BIGORNA), false)
		F.BIGORNA:
			_silhueta.visible = not s.livre
			_mostrar_combo(false)
			_contorno()
			var e := Leitura.extremos(s)
			if s.golpes == 0 and e.x >= 0: _cursor = Vector2(s.x_de((e.x + e.y) / 2), s.c[(e.x + e.y) / 2])
			_bt(_barra, "Ao fogo %s" % _so_ctrl("aparar"), func() -> void: _ir(F.FOGO), false)
			if Martelo.disponiveis().size() > 1: _bt(_barra, "Martelo %s" % _so_ctrl("trocar_arma"), _trocar_martelo, false)
			_bt(_barra, "Têmpera %s" % _so_ctrl("interagir"), func() -> void: _ir(F.TEMPERA), false)
			if s.golpes == 0: _dizer("Segure e solte para bater. %s" % ("Encha o molde." if s.molde else "Insistir estica, espalhar engrossa."), 9)
		F.TEMPERA:
			_cam_de = COCHO + Vector3(0, 1.5, 1.6)
			_cam_para = COCHO + Vector3(0, -0.05, 0.0)
			_silhueta.visible = false
			_dizer("Rápido endurece e morde. Devagar fica flexível e ligeira." if s.estado_calor() > -0.6 else "Esfriou demais para o banho pegar. Volte e esquente.", 99)
			for l: String in Dados.forja.liquidos:
				var q: Dictionary = Dados.forja.liquidos[l]
				if q.material == "" or Jogo.qtd(q.material) > 0:
					var b := _bt(_lista, q.nome + ("" if q.material == "" else "  (%d)" % Jogo.qtd(q.material)), _escolher_liquido.bind(l))
					b.focus_entered.connect(_tingir.bind(l))
					b.alignment = HORIZONTAL_ALIGNMENT_LEFT
					var r := s.risco(l)
					var g := 0 if r > 0.55 or float(q.severidade) > 0.6 else 1 if r > 0.25 or float(q.severidade) > 0.4 else 2      # banho bravo tem faixa estreita
					var risco := Tema.rotulo(["risco alto", "risco médio", "risco baixo"][g], 20, AlvoForja.CORES[g])
					risco.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
					risco.offset_right = -16
					risco.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
					risco.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
					risco.mouse_filter = Control.MOUSE_FILTER_IGNORE
					b.add_child(risco)
					var como := _letra(str(q.jeito), 20)
					como.add_theme_font_override("font", Tema.negrito())
					como.add_theme_constant_override("outline_size", 5)
					_lista.add_child(como)
			_bt(_lista, "Esfriar ao ar (fica mole)", func() -> void: mv.ao_ar(); _ir(F.REFINO))
			_bt(_barra, "Voltar à bigorna %s" % _so_ctrl("desviar"), func() -> void: _ir(F.BIGORNA), false)
		F.REFINO:
			_cam_de = REBOLO + Vector3(0, 1.05, 1.45)
			_cam_para = REBOLO + Vector3(0, 0.24, 0.0)
			_silhueta.visible = false
			_foco = -0.9
			_dizer("Segure no rebolo e corra o gume de ponta a ponta. Brilhou, mude de lugar.", 9)
			var rb := _bt(_barra, "Encostar (segure) %s" % _so_ctrl("atacar"), func() -> void: pass, false, 320)
			rb.button_down.connect(func() -> void: _lixando = true)
			rb.button_up.connect(func() -> void: _lixando = false)
			_bt(_barra, "Montar %s" % _so_ctrl("interagir"), _concluir, false)
		F.ACABAR:
			_desenhar_peca()
			_acabamento()
		F.REVELAR: _revelar()
	if _primeiro: _primeiro.grab_focus.call_deferred()

func _lembrar() -> void:
	_segura = -1
	tipo = ""
	_ir(F.LEMBRAR)

func _voltar() -> void:
	if fase == F.LEMBRAR and tipo != "":
		tipo = ""
		_silhueta.visible = false
		_ir(F.LEMBRAR)
	else: _nova_peca()

func _letra(t: String, tam: int) -> Label:
	var l := Tema.rotulo(t, tam, Tema.CLARO, Tema.titulo())
	l.add_theme_color_override("font_outline_color", Color(0.1, 0.06, 0.04))
	l.add_theme_constant_override("outline_size", 8)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l

func _ic(a: String) -> String: return Acoes.icone(a)

func _so_pag(l: int) -> String: return "" if Acoes.dispositivo == "toque" else "(%s)" % Acoes.nome_pagina(l)
func _so_ctrl(a: String) -> String: return "" if Acoes.dispositivo == "toque" else "(%s)" % Acoes.icone(a)

func sair() -> void:
	if fase == F.MONTAR: s = null
	_musica.calar()
	terminou.emit()

## Antes da primeira vez o molde diz só de que tamanho é; depois, o nome da peça.
static func nome_molde(m: Dictionary) -> String:
	if m.parte == "reforco": return "Reforço de botas" if Caderno.conhece("projeto", "reforco") else str(m.nome)
	return str(Dados.tipos[m.tipo].nome) if Jogo.d.receitas.has(m.tipo) else str(m.nome)

func _mostrar_molde(m: Dictionary) -> void:
	_molde = m
	tipo = m.tipo
	_mostrar_silhueta(m.parte)
	tipo = ""
	s.molde = true
	_dizer(str(m.texto), 99)
	if _fantasma == null:
		_fantasma = MeshInstance3D.new()
		_fantasma.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mt := StandardMaterial3D.new()
		mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mt.albedo_color = Color("#6d9fd6", 0.9)
		mt.roughness = 1.0
		_fantasma.material_override = mt
		add_child(_fantasma)
	var mats := {"placas": "minerio_ferro", "casco": "minerio_ferro", "cano": "couro_javali", "reforco": "minerio_ferro", "correias": "couro_javali"}
	for k: String in mats.keys(): if Dados.parte(m.tipo, k).is_empty(): mats.erase(k)
	_fantasma.mesh = ModeloArma.vitrine(Criativo.monta(m.tipo, mats, 3))
	var cx := _fantasma.mesh.get_aabb()
	var k := 0.46 / maxf(cx.size[cx.size.max_axis_index()], 0.01)
	_fantasma.scale = Vector3.ONE * k
	_fantasma.position = VULTO - cx.get_center() * k
	_fantasma.visible = true

## O vulto balança devagar em volta do próprio meio, para se ver frente e lado.
func _girar_vulto() -> void:
	var cx := _fantasma.mesh.get_aabb(); var k := _fantasma.scale.x
	_fantasma.basis = Basis(Vector3.RIGHT, -0.7) * Basis(Vector3.UP, 0.7 * sin(_t * 0.9) + VIRA).scaled(Vector3.ONE * k)
	_fantasma.position = VULTO - _fantasma.basis * cx.get_center()

func _usar_molde(m: Dictionary) -> void:
	_limpar_peca()
	_mostrar_molde(m)
	tipo = m.tipo
	_mao = Jogo.d.materiais.duplicate()
	_ir(F.MONTAR)

## Metal da canela pronto: serve em alguma bota de couro que ele já tem?
func _bota_esperando() -> Dictionary:
	for it: Dictionary in Jogo.d.itens: if it.tipo == "botas" and not it.partes.has("reforco"): return it
	return {}

func _prender_reforco(it: Dictionary) -> void:
	var p: Dictionary = _resultado.parte
	Jogo.d.partes.erase(p)
	FabricaItem.trocar_parte(it, p)
	_encaixe = {parte: p}
	_resultado.item = it
	Caderno.anotar("projeto", "reforco", "Metal batido na forma da canela se prende na bota de couro. O par inteiro guarda mais.")
	Receitas.dar_pista()
	Jogo.equipamento_mudou.emit()
	Som.tocar("metal", 1.2, 0.5)
	_ir(F.REVELAR)

func _limpar_peca() -> void:
	_peca.mesh = null
	_peca.visible = true
	_aviso.mesh = null
	_peca.position = Vector3.ZERO
	_peca.scale = Vector3.ONE
	_peca.rotation = Vector3.ZERO
	for f in _pecas.get_children(): f.queue_free()
	_silhueta.visible = true
	_pecas.visible = true
	_fagulha.emitting = false
	_fumaca.emitting = false
	_segura = -1

func _mostrar_silhueta(pid: String) -> void:
	parte = pid
	s = MetalVivo.new(tipo, pid)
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
	if s.def.has("abertura"):             # o vão do rosto: riscado, para se ver que lado é a frente
		var ab: Array = s.def.abertura; var ant := Vector2.ZERO
		for i in 15:
			var a := PI * i / 14.0
			var p := Vector2(float(s.def.comp) * 0.5 - sin(a) * (float(s.def.comp) * 0.5 - float(ab[0])), -cos(a) * float(ab[1])) * esc
			if i > 0:
				var l := (p - ant).normalized().orthogonal() * 0.0045
				fio.quad(Vector3(ant.x - l.x, 0.01, ant.y - l.y), Vector3(p.x - l.x, 0.01, p.y - l.y), Vector3(p.x + l.x, 0.01, p.y + l.y), Vector3(ant.x + l.x, 0.01, ant.y + l.y), Color.WHITE, Vector3(0, -99, 0))
			ant = p
	if _fio == null:
		_fio = MeshInstance3D.new()
		_fio.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mf: StandardMaterial3D = Malha.brilhante(Color("#1c3a66"), 0.85).duplicate()
		mf.no_depth_test = true
		mf.render_priority = 5
		_fio.material_override = mf
		_silhueta.add_child(_fio)
	_fio.mesh = fio.pronta()
	_silhueta.visible = true
	_silhueta.position = Vector3(0, 0.004, 0)
	_dizer(Dados.parte(tipo, pid).nome, 99)

func _escolher_parte(pid: String) -> void:
	# A peça principal volta à bigorna livre, com o giz lembrando a silhueta; as outras têm risco de tamanho certo.
	if pid == FabricaItem.id_principal(tipo):
		var t := tipo
		_nova_peca()
		mv.giz = t
		_ir(F.MONTAR)
		return
	_limpar_peca()
	_mostrar_silhueta(pid)
	_mao = Jogo.d.materiais.duplicate()
	_ir(F.MONTAR)

# ---------------------------------------------------------------- 1. montagem
func _listar_materiais() -> void:
	_primeiro = null
	_limpar(_lista)
	for id: String in _mao:
		var m := Dados.material(id)
		if int(_mao[id]) <= 0 or m.tipo == "liquido": continue
		if s.molde and _molde.has("so") and not m.tipo in _molde.so: continue
		var b := _bt(_lista, "%s  ×%d" % [m.nome, int(_mao[id])], _pegar.bind(id))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.clip_text = true
		b.focus_entered.connect(func() -> void:
			if _segura < 0 and _t > 0.5 and not (s.molde and not s.colocados.is_empty()): _dizer(Materiais.sentir(m), 6))
	if _primeiro == null and s.molde: _dizer("Este molde pede metal. Couro e pano se cortam na mesa de madeira.", 99)
	elif _primeiro == null: _dizer("Bolsos vazios. Lá fora tem árvore, pedra e bicho.", 99)

func _pegar(id: String) -> void:
	Vigia.passo("forja: pegou " + id)
	if int(_mao.get(id, 0)) <= 0: return
	_soltar_material()
	_mao[id] = int(_mao[id]) - 1
	var pos := Vector2.ZERO
	if s.livre: pos = _ao_lado(id)
	else:
		# Cai no primeiro vão da silhueta que ainda está descoberto.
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

## Encosta o pedaço novo na ponta do anterior; quando acaba a mesa, começa outra fileira.
func _ao_lado(id: String) -> Vector2:
	if s.colocados.is_empty(): return Vector2(-18, 0)
	var u: Dictionary = s.colocados[-1]
	var fu: Dictionary = Dados.material(u.mat).forma
	var f: Dictionary = Dados.material(id).forma
	var p := Vector2(u.pos) + Vector2((float(fu.comp) + float(f.comp)) * 0.47, 0)
	if p.x + float(f.comp) * 0.5 > SessaoForja.LIVRE_CM * 0.5:
		p = Vector2(s.colocados[0].pos.x, u.pos.y + (float(fu.larg) + float(f.larg)) * 0.46)
	return p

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
	if s.livre:
		if s.mistura.is_empty(): _dizer("A bigorna está vazia.", 99)
		elif Leitura.sustento(s).motivo == "vao": _dizer("Tem um vão entre os pedaços.", 99)
		else: _dizer(Receitas.quanto(s.volume()).capitalize().left(1) + Receitas.quanto(s.volume()).substr(1) + ".", 99)
		return
	if s.molde:
		var r := s.materia() if not s.mistura.is_empty() else 0.0
		_medida.valor = r
		_medida.rotulo = nome_molde(_molde)
		if r <= 0.0: _dizer(str(_molde.texto), 99); return
		var g := SessaoForja.medida(r); var onde := s.descoberto()
		_dizer("É pouco para cobrir %s." % _molde.cobre if g == 0 else "Vai sobrar. Fica grosso e pesa." if g == 2 else "Chega. Falta espalhar %s." % _molde.lados[onde] if onde >= 0 else "Chega e cobre bem. Ao fogo.", 99)
		return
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
	_mao[s.colocados[i].mat] = int(_mao.get(s.colocados[i].mat, 0)) + 1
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
	s.firmar()
	s.medir()
	if s.mistura.is_empty():
		Som.tocar("nao")
		_dizer("É pouco para o fogo. Ponha mais.")
		return
	if s.molde and s.materia() < 0.6:
		Som.tocar("nao")
		_dizer("É pouco para cobrir %s. Ponha mais." % _molde.cobre)
		return
	for c: Dictionary in s.colocados: Jogo.tirar(c.mat)
	esc = minf(1.62 / (s.dx * SessaoForja.N), 0.86 / (2.0 * s.ymax))
	_cursor = Vector2.ZERO
	s.martelo = Martelo.perfil(_com)
	mv.acender()
	_seguidas = 0
	s.compasso = Compasso.new(s.martelo, "fole")
	_musica.tom = s.martelo.tom
	_musica.comecar(s.compasso)
	_palpite = ""
	_desenhar_peca()
	_ir(F.FOGO)

# ---------------------------------------------------------------- a peça em 3D
func _desenhar_peca() -> void:
	var m := Malha.new()
	m.varia = 0.02
	var cor := Color(s.mistura.cor)
	var ws := _alisar(s.w); var cs := _alisar(s.c)
	var pontas := Leitura.extremos(s)
	var lim := 2.6 + float(s.mistura.resistencia) * 3.2
	for i in SessaoForja.N - 1:
		if s.v[i] <= 0.0 or s.v[i + 1] <= 0.0:
			continue
		var x0 := s.x_de(i) * esc; var x1 := s.x_de(i + 1) * esc
		var w0 := ws[i] * esc; var w1 := ws[i + 1] * esc
		var c0 := cs[i] * esc; var c1 := cs[i + 1] * esc
		var h0 := clampf(s.v[i] / (2.0 * s.w[i] * s.dx) * esc, 0.008, 0.16)
		var h1 := clampf(s.v[i + 1] / (2.0 * s.w[i + 1] * s.dx) * esc, 0.008, 0.16)
		# Metal cansado fica azulado e opaco: o ponto fraco se vê antes de partir.
		var k := clampf((s.cansaco[i] / lim - 0.45) * 1.4, 0.0, 0.75)
		var cf := cor.lerp(Color("#28324a"), k)
		var o := Vector3((x0 + x1) * 0.5, minf(h0, h1) * 0.4, (c0 + c1) * 0.5)
		m.t = Transform3D.IDENTITY
		for l: float in [-1.0, 1.0]:
			# Do meio para fora: chapa, bisel, fio claro e a beirada que toca a bigorna.
			var antes0 := Vector3(x0, h0, c0); var antes1 := Vector3(x1, h1, c1)
			for q: Array in [[0.42, 1.0, 0.0], [0.80, 0.70, 0.10], [0.97, 0.42, 0.26], [1.0, 0.0, -0.25]]:
				var a := Vector3(x0, h0 * q[1], c0 + w0 * q[0] * l); var b := Vector3(x1, h1 * q[1], c1 + w1 * q[0] * l)
				m.quad(antes0, antes1, b, a, cf.lightened(q[2]) if q[2] >= 0.0 else cf.darkened(-q[2]), o)
				antes0 = a; antes1 = b
			if i == pontas.x or i + 1 == pontas.y:
				var d := i == pontas.x
				var x := x0 if d else x1; var h := h0 if d else h1; var cc := c0 if d else c1; var ww := w0 if d else w1
				m.quad(Vector3(x, h, cc), Vector3(x, h * 0.7, cc + ww * 0.8 * l), Vector3(x, 0, cc + ww * l), Vector3(x, 0, cc), cf.darkened(0.15), Vector3((x0 + x1) * 0.5, 0, cc))
	_peca.mesh = m.pronta()
	_peca.material_override = _mat_peca
	_peca.material_overlay = _brasa_peca
	_brasa_peca.set_shader_parameter("largura", s.dx * SessaoForja.N * esc)
	_pintar_peca()

## O estado de cada pedaço vai para uma tirinha de 40 pontos; a peça só é refeita quando apanha.
func _pintar_peca() -> void:
	if mv == null: return
	for i in SessaoForja.N:
		var est := mv.estado(i)
		var t := 0.44 * clampf(inverse_lerp(-1.6, 0.0, est), 0.0, 1.0) if est < 0.0 else 0.44 + est * 0.26
		if mv.calor[i] < 0.07: t = 0.0
		_img.set_pixel(i, 0, Color(clampf(t, 0.0, 1.0), mv.fenda[i], 0.0))
	if fase == F.REFINO or fase == F.ACABAR:
		var e := Leitura.extremos(s)
		for i in range(e.x, e.y + 1):
			var cor := _img.get_pixel(i, 0)
			cor.b = clampf(mv.lixa[clampi(int(float(i - e.x) / (e.y - e.x + 1) * MetalVivo.CELULAS), 0, MetalVivo.CELULAS - 1)] / 2.5, 0.0, 1.0)
			_img.set_pixel(i, 0, cor)
	_tex.update(_img)
	_brasa_peca.set_shader_parameter("pulso", 0.5 + 0.5 * sin(_t * 9.0))

## Só para os olhos: média com as vizinhas, sem mexer na peça de verdade.
func _alisar(a: PackedFloat32Array) -> PackedFloat32Array:
	var r := a.duplicate()
	for i in range(1, a.size() - 1):
		if s.v[i - 1] > 0.0 and s.v[i] > 0.0 and s.v[i + 1] > 0.0: r[i] = (a[i - 1] + a[i] * 2.0 + a[i + 1]) * 0.25
	return r

## O giz: a silhueta que a peça está perto de ser. Verde encostou, amarelo falta pouco, creme está longe;
## vermelho é onde ela está fina demais para se aguentar.
func _contorno() -> void:
	var u := Leitura.sustento(s)
	var e := Leitura.extremos(s)
	if e.x < 0: return
	var m := Malha.new()
	m.varia = 0.0
	var r := mv.risco_giz() if not s.molde else PackedFloat32Array(s.alvo_w)
	for i in range(e.x, e.y):
		var ra := r[i] if r[i] > 0.0 else s.w[i]; var rb := r[i + 1] if r[i + 1] > 0.0 else s.w[i + 1]
		var longe := absf(s.w[i] - ra) / maxf(ra, 0.8)
		var ruim := clampf((maxf(u.tensao[i], u.tensao[i + 1]) - 0.55) * 2.0, 0.0, 1.0)
		var cor := (AlvoForja.VERDE if longe < 0.14 else AlvoForja.AMARELO if longe < 0.32 else Color("#e8dcc0")).lerp(Color("#ff2818"), ruim)
		var g := 0.0045 + ruim * 0.008
		var sombra := Color(0.05, 0.03, 0.02)
		for l: float in [-1.0, 1.0]:
			var p := Vector3(s.x_de(i) * esc, 0.055, (s.c[i] + ra * l) * esc)
			var q := Vector3(s.x_de(i + 1) * esc, 0.055, (s.c[i + 1] + rb * l) * esc)
			m.quad(p + Vector3(0, -0.002, g * 2.0), q + Vector3(0, -0.002, g * 2.0), q - Vector3(0, 0.002, g * 2.0), p - Vector3(0, 0.002, g * 2.0), sombra, Vector3(0, -99, 0))
			if i % 3 != 2 or longe < 0.14: m.quad(p + Vector3(0, 0, g), q + Vector3(0, 0, g), q - Vector3(0, 0, g), p - Vector3(0, 0, g), cor, Vector3(0, -99, 0))
	_aviso.mesh = _plana(m)
	if s.golpes > 3 and u.valor < 0.45 and u.valor < float(_aviso.get_meta("antes", 1.0)) - 0.04:
		Som.nota("forja_gemido", lerpf(0.8, 1.25, u.valor), 0.55)
		_dizer({"fina": "Ela geme onde está fina.", "peso": "Pende demais. A mão não vai aguentar.", "torta": "Está ondulada. Endireite batendo do outro lado.", "vao": "Abriu um vão."}.get(u.motivo, ""), 4)
	_aviso.set_meta("antes", u.valor)

## Malha com a cor pura no vértice, para material sem luz.
func _plana(m: Malha) -> ArrayMesh:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = m._v
	var cores := PackedColorArray()
	for c in m._c: cores.append(Color(c.r * 2.0, c.g * 2.0, c.b * 2.0) if c.a < 0.9 else Color(c, 1.0))
	arr[Mesh.ARRAY_COLOR] = cores
	var r := ArrayMesh.new()
	r.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return r

func _calor_visual(resta := 1.0) -> void:
	var t := s.temp * resta
	_mat_peca.set_shader_parameter("brilho", 0.0)
	_mat_peca.set_shader_parameter("tom", Color.WHITE.lerp(Color(0.18, 0.15, 0.14), s.queima * 0.85))
	_pintar_peca()
	var e := s.estado_calor()
	var larg := s.dx * SessaoForja.N * esc * 0.36
	for p: CPUParticles3D in [_fagulha, _fumaca]:
		p.emission_box_extents = Vector3(larg, 0.02, s.ymax * esc * 0.5)
		p.position = _peca.position + Vector3.UP * 0.06
	# No ponto certo o material "acorda": solta centelhas finas. Passou, solta fumaça escura.
	_fagulha.emitting = not leve and e >= 0.0 and e <= 1.0 and resta == 1.0
	_fumaca.emitting = not leve and e > 1.05 and resta == 1.0
	_luz.light_energy = 0.7 + 0.9 * _folego + t * 0.5 + _pulso() * (0.12 + 0.3 * (s.compasso.embalo() if s.compasso else 0.0))
	_brasas.speed_scale = 0.8 + _folego * 2.0
	Som.laco("fogo", (0.2 + _folego * 0.25) if fase == F.FOGO else 0.08, 0.7 + clampf(e, -1, 2) * 0.35)

## 1 na batida, caindo até a próxima: tudo na forja respira junto.
func _pulso() -> float:
	return pow(1.0 - fposmod(s.compasso.batida, 1.0), 3.0) if s and s.compasso else 0.0

# ---------------------------------------------------------------- laço
func _process(delta: float) -> void:
	_fogo.uv1_offset.y = fposmod(_fogo.uv1_offset.y + delta * (0.3 + _folego * 0.6), 1.0)
	_t += delta
	_dica_t -= delta
	_folego = maxf(0.0, _folego - delta * 2.6)
	_queda += delta
	_abalo = maxf(0.0, _abalo - delta * 5.0)
	if _dica_t < 0.0: _dica.modulate.a = maxf(0.0, _dica.modulate.a - delta * 2.0)
	if s: _canto.andar(delta, FALA[fase], _na_mao(), _mergulho < 0.0)
	var k := 1.0 - exp(-7.0 * delta)
	_cam.position = _cam.position.lerp(_cam_de, k)
	_olho = _olho.lerp(_cam_para, k)
	_cam.look_at_from_position(global_position + _cam.position, global_position + _olho)
	_cam.v_offset = -_abalo * _abalo * 0.03
	if s == null or s.mistura.is_empty() and fase > F.LEMBRAR: return
	if _fantasma and _fantasma.visible: _girar_vulto()
	var ctrl := Acoes.direcao()
	if fase in [F.FOGO, F.BIGORNA, F.TEMPERA, F.REFINO]:
		s.compasso.avancar(delta)
		s.compasso.combo = _seguidas          # a música engrossa com as pancadas boas
	match fase:
		F.MONTAR:
			if _segura >= 0 and not _arrasta and ctrl != Vector2.ZERO:
				var c: Dictionary = s.colocados[_segura]
				c.pos = _dentro(c.pos + ctrl * delta * 0.55 / esc)
				_atualizar_material(_segura)
				_seq += 1
				if _seq % 6 == 0: _medir()
		F.FOGO:
			if ctrl.x != 0.0: _foco = clampf(_foco + ctrl.x * delta * 1.3, -1.0, 1.0)
			var col := _coluna_do_foco()
			_mover_peca(Vector3(-s.x_de(roundi(col)) * esc * 0.84, 0.0, -1.10), 0.84, 0.95, delta)
			_brasas.emitting = not leve
			if _sopra and _folego < 0.15: Som.tocar("fole", 1.0, 0.9)
			if _sopra: _folego = minf(1.0, _folego + delta * 5.0)
			_esquentar(delta, true, col)
			if fase != F.FOGO: return
			_alvo.centro = _na_tela(Vector3(0, 0.03, -1.05))
			var est := mv.estado(roundi(col))
			_alvo.vivo = {"est": est, "modo": "", "carga": _folego if _sopra else 0.0, "nome": "frio" if est < -0.6 else "esquentando" if est < 0.15 else "no ponto" if est < 0.95 else "muito quente" if est < 1.2 else "queimando!"}
		F.BIGORNA:
			_mover_peca(Vector3.ZERO, 1.0, 0.0, delta)
			_esquentar(delta, false)
			if fase != F.BIGORNA: return
			if ctrl != Vector2.ZERO and Acoes.dispositivo != "toque": _cursor = _dentro(_cursor + ctrl * delta * 0.62 / esc)
			var mira := Vector3(_cursor.x * esc, 0.05, _cursor.y * esc)
			if _ergue >= 0.0: _ergue += delta
			var carga := clampf(_ergue / ERGUER, 0.0, 1.0)
			# O martelo sobe com a mão: quanto mais alto, mais forte.
			var volta := smoothstep(0.05, 0.22, _queda)
			var alto := Vector3(0.10, 0.20 + 0.30 * carga, 0.10)
			_martelo.position = mira + alto * volta
			_martelo.rotation = Vector3((-0.35 - 0.6 * carga) * volta, 0.42, 0.0)
			_alvo.centro = _na_tela(mira)
			var pv := mv.previsao(_cursor.x, _cursor.y)
			var nome := ""
			if int(pv.col) < 0: nome = "fora da peça"
			elif pv.est < MetalVivo.CEDE: nome = "frio: resiste"
			elif pv.est > 1.15: nome = "quente demais"
			elif s.molde: nome = "assenta no molde"
			else: nome = {"alonga": "estica", "engrossa": "engrossa", "curva": "entorta", "solda": "leve: fecha a trinca"}[pv.modo]
			_alvo.vivo = {"est": pv.est, "modo": "" if s.molde or int(pv.col) < 0 else pv.modo, "carga": carga, "nome": nome, "lado": pv.lado}
		F.TEMPERA: _na_tempera(delta)
		F.REFINO: _no_rebolo(delta, ctrl.x)
		F.ACABAR: _mover_peca(Vector3(0.12, 0.02, 0.0), 1.0, 0.0, delta)

func _mover_peca(pos: Vector3, tam: float, tomba: float, delta: float) -> void:
	var k := 1.0 - exp(-9.0 * delta)
	_peca.position = _peca.position.lerp(pos, k)
	_peca.scale = _peca.scale.lerp(Vector3.ONE * tam, k)
	_peca.rotation.x = lerpf(_peca.rotation.x, tomba, k)

func _na_tela(onde: Vector3) -> Vector2:
	return _cam.unproject_position(global_position + onde) * _raiz.size / get_viewport().get_visible_rect().size

func _coluna_do_foco() -> float:
	var e := Leitura.extremos(s)
	return clampf(lerpf(e.x, e.y, _foco * 0.5 + 0.5), e.x, e.y)

func _esquentar(delta: float, no_fogo: bool, col := 0.0) -> void:
	var q0 := s.queima
	var t0 := s.trinca
	mv.aquecer_em(delta, col, _sopra and no_fogo, no_fogo)
	_calor_visual()
	if s.queima > 0.08 and q0 <= 0.08: _dizer("Cheiro de coisa queimada. O que ele tinha de especial está indo embora.")
	if s.trinca > t0 and int(s.trinca * 14) > int(t0 * 14):
		Som.tocar("trinca", 1.2, 0.6)
		_dizer("Estalou. Está quente demais.")
	if s.quebrou(): _concluir()

## Do vermelho ao frio: cedo sai mole e entorta, no dourado trava, tarde trinca.
func _regua_banho(frieza: float) -> void:
	var g := mv.folga_banho(_liq)
	var m := MetalVivo.IDEAL
	_alvo.regua = {"y": 122.0, "pos": frieza, "zonas": [[m - g, Color("#ff9038"), "mole"], [m - g * 0.36, AlvoForja.VERDE, ""], [m + g * 0.36, Color("#ffe27a"), "no ponto"], [m + g, AlvoForja.VERDE, ""], [1.0, AlvoForja.VERMELHO, "trinca"]]}

## Onde um ferreiro bateria agora: estica pelo meio e afina a ponta pelos dois lados.
func sugestao() -> Vector2:
	var e := Leitura.extremos(s)
	if e.x < 0: return Vector2.ZERO
	var n := e.y - e.x + 1
	if s.molde:            # no molde, o alvo mostra onde falta espalhar ou onde sobra
		var melhor := -1; var pior := 0.0; var y := 0.0
		for i in range(e.x, e.y + 1):
			if s.v[i] <= 0.0: continue
			var sobra: float = s.w[i] - s.alvo_w[i]
			var peso := absf(sobra) - s.cansaco[i] * 0.4 * maxf(s.alvo_w[i], 1.0)
			if melhor < 0 or peso > pior:
				pior = peso; melhor = i
				y = s.c[i] + (s.w[i] * 0.9 * signf(s.c[i] - s.alvo_c[i] + 0.001) if sobra > 0.6 else 0.0)
		return Vector2(s.x_de(melhor), y)
	var g := s.golpes
	var pano := Leitura._parcela(s, ["couro", "pele", "fibra", "pena", "planta", "carne", "madeira", "cristal", "gema"]) > 0.5
	if pano or g % 3 == 0:
		var col := e.x + int(n * (0.5 + 0.42 * sin(g * 1.7)))
		return Vector2(s.x_de(col), s.c[col])
	var k := e.y - (g % maxi(2, n / 4))
	return Vector2(s.x_de(k), s.c[k] + s.w[k] * (0.9 if g % 2 == 0 else -0.9))

func _mostrar_combo(pula := true) -> void:
	var n := _seguidas
	_combo.text = str(n) if n >= 3 else ""
	_combo.add_theme_color_override("font_color", Color("#f7ecd2").lerp(Color("#ffb03a"), s.compasso.embalo()))
	if pula and n >= 3:
		_combo.scale = Vector2.ONE * (1.35 if n % 8 == 0 else 1.15)
		create_tween().tween_property(_combo, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

## Uma palavra nasce onde a mão bateu, sobe e some.
func _palavra(texto: String, cor: Color, tam: int, onde: Vector3) -> void:
	var l := _letra(texto, tam)
	l.add_theme_color_override("font_color", cor.lightened(0.15))
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_raiz.add_child(l)
	l.position = _na_tela(onde) + Vector2(62, -90)
	var tw := l.create_tween().set_parallel()
	tw.tween_property(l, "position:y", l.position.y - 34, 0.45).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "modulate:a", 0.0, 0.2).set_delay(0.28)
	tw.chain().tween_callback(l.queue_free)

func _dentro(p: Vector2) -> Vector2:
	var hx := s.dx * SessaoForja.N * 0.5
	return Vector2(clampf(p.x, -hx, hx), clampf(p.y, -s.ymax * 1.1, s.ymax * 1.1))

func _na_bigorna(tela: Vector2) -> Vector2:
	var o := _cam.project_ray_origin(tela)
	var d := _cam.project_ray_normal(tela)
	if absf(d.y) < 0.01: return Vector2.ZERO
	var p := o + d * ((global_position.y + 0.03 - o.y) / d.y) - global_position
	return Vector2(p.x, p.z) / esc

## Voltar do Android, dentro da forja: um passo atrás, nunca para fora do jogo.
func voltar_um_passo() -> void:
	match fase:
		F.MONTAR:
			if _segura >= 0: _tirar()
			elif s.livre: sair()
			else: _voltar()
		F.LEMBRAR: _voltar()
		F.TEMPERA: if _mergulho < 0.0: _ir(F.BIGORNA)
		F.BIGORNA: _ir(F.FOGO)
		F.REFINO: _dizer("Já está fria e dura. Agora é rebolo e montagem.")
		F.FOGO: _dizer("A peça está no fogo. Termine o que começou.")

func _unhandled_input(e: InputEvent) -> void:
	if s == null: return
	if e.is_action_pressed("desviar") and not (e is InputEventMouse):
		match fase:
			F.MONTAR:
				if _segura >= 0: _tirar()
				elif s.livre: sair()
				else: _voltar()
			F.LEMBRAR: _voltar()
			F.TEMPERA: if _mergulho < 0.0: _ir(F.BIGORNA)
	elif e.is_action_pressed("trocar_arma") and fase in [F.MONTAR, F.BIGORNA] and _segura < 0: _trocar_martelo()
	elif fase == F.MONTAR: _entrada_montar(e)
	elif fase == F.FOGO:
		if e.is_action_pressed("interagir"): _ir(F.BIGORNA)
		else: _sopra = _segurar(e, _sopra)
	elif fase == F.BIGORNA: _entrada_martelo(e)
	elif fase == F.TEMPERA and _liq != "":
		if _aperta(e): _entrar()
		elif _solta(e): _sair_do_liquido()
	elif fase == F.REFINO:
		if e.is_action_pressed("interagir"): _concluir()
		else: _lixando = _segurar(e, _lixando)

## Fole e rebolo: apertado trabalha; arrastar o dedo ou o mouse muda o pedaço.
func _segurar(e: InputEvent, antes: bool) -> bool:
	if e is InputEventMouseMotion:
		if antes or Acoes.dispositivo != "toque": _foco = clampf(_foco + e.relative.x / _raiz.size.x * (3.4 if fase == F.FOGO else 2.6), -1.0, 1.0)
		return antes
	if _aperta(e): return true
	if _solta(e): return false
	return antes

## No toque o dedo chega como botão esquerdo, que ali não é "atacar".
func _dedo(e: InputEvent) -> bool: return e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT
func _aperta(e: InputEvent) -> bool: return not e.is_echo() and (_dedo(e) and e.is_pressed() or Acoes.apertou(e, "atacar") or e.is_action_pressed("ui_accept") and not e is InputEventMouse)
func _solta(e: InputEvent) -> bool: return _dedo(e) and not e.is_pressed() or Acoes.soltou(e, "atacar") or e.is_action_released("ui_accept")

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
	elif Acoes.pagina(e) != 0: _girar(Acoes.pagina(e))
	elif e.is_action_pressed("atacar_forte") and not e is InputEventMouse: _tirar()
	elif e.is_action_pressed("interagir"): _ao_fogo()
	elif e.is_action_pressed("usar_pocao") and _segura < 0: _lembrar()
	elif _segura >= 0 and (e.is_action_pressed("ui_accept") or Acoes.apertou(e, "atacar")) and not e is InputEventMouse:
		get_viewport().set_input_as_handled()
		_soltar_material()

# ---------------------------------------------------------------- 2. fole
## Uma lufada curta no pedaço que está na brasa (os testes usam; a mão segura o fole).
func _soprar() -> void:
	if fase != F.FOGO: return
	for i in 12: mv.aquecer_em(1.0 / 30.0, _coluna_do_foco(), true, true)
	_folego = 1.0
	_calor_visual()

# ---------------------------------------------------------------- 3. martelo
func _entrada_martelo(e: InputEvent) -> void:
	if e is InputEventMouseMotion or e is InputEventMouseButton: _cursor = _dentro(_na_bigorna(e.position))
	if Acoes.apertou(e, "aparar"): _ir(F.FOGO); return
	if e.is_action_pressed("interagir"): _ir(F.TEMPERA); return
	if Acoes.apertou(e, "atacar_forte"): _ergue = -1.0; _bater(1.0)
	elif _aperta(e): _ergue = 0.0
	elif _solta(e) and _ergue >= 0.0:
		var f := lerpf(0.34, 1.0, clampf(_ergue / ERGUER, 0.0, 1.0))
		_ergue = -1.0
		_bater(f)

func _bater(f: float) -> void:
	if fase != F.BIGORNA or _queda < 0.12: return
	Vigia.passo("forja: golpe %d" % s.golpes)
	var antes := s.trinca
	var dx0 := s.dx
	var ev := mv.martelar(_cursor.x, _cursor.y, f * float(s.martelo.get("deforma", 1.0)))
	_queda = 0.0
	_abalo = maxf(_abalo, f * 0.8)
	Acoes.vibrar(0.25 + f * 0.55, 0.05 + f * 0.05)
	var alvo := Vector3(_cursor.x * esc, 0.08, _cursor.y * esc)
	if not ev.acertou:
		_seguidas = 0
		_mostrar_combo(false)
		Som.tocar("metal_frio", 1.2, 0.35)
		_palavra("fora", AlvoForja.VERMELHO, 30, alvo)
		return
	var bom: bool = not ev.frio and not ev.quente and ev.trinca <= 0.0
	_seguidas = _seguidas + 1 if bom else 0
	_alvo.acusar(2 if bom else 1 if ev.quente else 0)
	_musica.golpe({"j": Compasso.ERRO if ev.frio else Compasso.PERFEITO if bom and f > 0.8 else Compasso.BOM, "nota": s.golpes % 16}, f)
	_mostrar_combo()
	# Metal mole engole a pancada; duro devolve. O tom desce com a força e com a altura do martelo.
	Som.tocar("martelo_duro" if ev.frio else "martelo_macio", lerpf(1.25, 0.85, f), 0.35 + 0.65 * f)
	_palavra({"solda": "soldou!", "alonga": "esticou", "engrossa": "engrossou", "curva": "entortou"}.get("solda" if ev.solda else str(ev.modo), "") if bom and not s.molde else "assentou" if bom else "frio!" if ev.frio else "mole demais" if ev.quente else "cansou", AlvoForja.VERDE if bom else AlvoForja.VERMELHO, 30 + int(f * 8), alvo)
	var quente := clampf(mv.estado(clampi(int(_cursor.x / s.dx + SessaoForja.N * 0.5), 0, SessaoForja.N - 1)) + 1.0, 0.0, 1.5)
	Efeitos.estouro(global_position + alvo, Color("#ffd070") if not ev.frio else Color("#d8d0c0"), int((5 + f * 16) * (0.4 + quente * 0.6)), 1.8 + f, 0.018, 6.0, self)
	if s.dx != dx0:                    # a peça cresceu para além da mesa: olha-se de mais longe
		var novo := minf(1.62 / (s.dx * SessaoForja.N), 0.86 / (2.0 * s.ymax))
		esc = novo
	_desenhar_peca()
	_contorno()
	var p := Leitura.palpite(s) if s.livre else ""
	if s.trinca - antes > 0.02:
		Som.tocar("trinca", 1.0, 0.8)
		_dizer("Vai partir! Esquente a trinca e bata de leve em cima." if s.trinca > 0.6 else "Trincou: estava frio. Quente e de leve, a trinca fecha." if ev.frio else "O metal cansou aí. Devolva ao fogo ou mude de lugar.", 5)
	elif p != _palpite and s.golpes > 3:
		_palpite = p
		_dizer(p, 5)
	if s.quebrou(): _concluir()

# ---------------------------------------------------------------- 4. têmpera
func _tingir(l: String) -> void:
	_liquido.material_override.set_shader_parameter("tom", Color(Dados.forja.liquidos[l].cor).darkened(0.45))

func _escolher_liquido(l: String) -> void:
	_liq = l
	_tingir(l)
	_rol.visible = false
	var f := get_viewport().gui_get_focus_owner()
	if f: f.release_focus()
	_limpar(_barra)
	var b := _bt(_barra, "Mergulhar (segure) %s" % _so_ctrl("atacar"), func() -> void: pass, false, 320)
	b.button_down.connect(_entrar)
	b.button_up.connect(_sair_do_liquido, CONNECT_DEFERRED)
	_bt(_barra, "Outro líquido %s" % _so_ctrl("desviar"), func() -> void: _ir(F.TEMPERA), false)
	_dizer("Segure para mergulhar. Solte no dourado.", 99)

func _entrar() -> void:
	Vigia.passo("forja: mergulhou em " + _liq)
	if _mergulho >= 0.0 or _liq == "" or _t < 0.15: return
	var q: Dictionary = Dados.forja.liquidos[_liq]
	if q.material != "": Jogo.tirar(q.material)
	_mergulho = 0.0
	_bafos = 0
	Som.tocar("tempera_oleo" if _liq.begins_with("oleo") or _liq in ["sangue_serpente"] else "tempera_agua", 1.15 - float(q.severidade) * 0.3, 0.45 + clampf(s.estado_calor(), 0, 1) * 0.6)
	_vapor(18, 1.8)

func _na_tempera(delta: float) -> void:
	_mover_peca(COCHO + Vector3(0, -0.10 if _mergulho >= 0.0 else 0.26, 0.0), 0.95, 0.15, delta)
	_liquido.material_override.set_shader_parameter("cor_brilho", Color("#ff7a30"))
	_liquido.material_override.set_shader_parameter("brilho", (0.10 + 0.22 * _pulso()) * clampf(s.temp * 1.6, 0.0, 1.0) if _mergulho >= 0.0 else 0.0)
	if _mergulho < 0.0:
		_calor_visual()
		return
	_mergulho += delta * mv.pressa(_liq)
	_regua_banho(minf(_mergulho, 1.0))
	for i in SessaoForja.N: mv.calor[i] = maxf(0.05, mv.calor[i] - delta * mv.pressa(_liq) * maxf(mv.calor[i], 0.2) * 1.5)
	_pintar_peca()
	# Um bafo a cada oitavo do caminho, cada um mais ralo e mais agudo que o anterior.
	var n := floori(_mergulho * 8.0)
	if n > _bafos:
		_bafos = n
		if n <= 5:
			_vapor(int(lerpf(16, 5, n / 5.0)), 1.5)
			Som.nota("forja_vapor", 1.0 + n * 0.09, 0.6)
			Som.nota("forja_bom", 0.5 * pow(2.0, MusicaForja.SUBIDA[mini(n, 7)] / 12.0), 0.45)
		else: Som.nota("forja_gemido", 1.2, 0.5)
	if _mergulho >= 1.1: _sair_do_liquido()

## Vapor de textura pequena, sem suavizar: névoa de jogo antigo, não cubinhos.
func _vapor(n: int, vel: float) -> void:
	if leve: return
	var p := _bafo[_bafo_i]
	_bafo_i = (_bafo_i + 1) % _bafo.size()
	p.amount = n
	p.initial_velocity_max = vel
	p.initial_velocity_min = vel * 0.4
	p.restart()

func _fazer_vapor() -> void:
	var im := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	for y in 16:
		for x in 16:
			var d := Vector2(x - 7.5, y - 7.5).length() / 8.0
			var a := clampf(1.0 - d, 0.0, 1.0)
			# Borda em xadrez, como as máquinas velhas faziam transparência.
			if a < 0.45 and (x + y) % 2 == 0: a *= 0.35
			im.set_pixel(x, y, Color(1, 1, 1, a * 0.5))
	var mt := StandardMaterial3D.new()
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mt.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mt.vertex_color_use_as_albedo = true
	mt.albedo_texture = ImageTexture.create_from_image(im)
	mt.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	var q := QuadMesh.new()
	q.size = Vector2(0.55, 0.55)
	q.material = mt
	var some := Gradient.new()
	some.set_color(0, Color(0.85, 0.88, 0.95, 0.9))
	some.set_color(1, Color(0.6, 0.6, 0.7, 0.0))
	var cresce := Curve.new()
	cresce.add_point(Vector2(0, 0.45))
	cresce.add_point(Vector2(1, 1.0))
	for i in 3:
		var p := CPUParticles3D.new()
		p.mesh = q
		p.emitting = false
		p.one_shot = true
		p.explosiveness = 0.85
		p.lifetime = 1.1
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		p.emission_box_extents = Vector3(0.7, 0.02, 0.3)
		p.direction = Vector3.UP
		p.spread = 22.0
		p.gravity = Vector3(0, 0.4, 0)
		p.damping_min = 0.8
		p.damping_max = 1.2
		p.color_ramp = some
		p.scale_amount_curve = cresce
		p.position = COCHO
		add_child(p)
		_bafo.append(p)

func _sair_do_liquido() -> void:
	if fase != F.TEMPERA or _mergulho < 0.0: return
	var l := _liq
	var frieza := _mergulho
	_liq = ""
	_mergulho = -1.0
	_alvo.regua = {}
	_liquido.material_override.set_shader_parameter("brilho", 0.0)
	_limpar(_barra)
	var ev := mv.banhar(l, frieza)
	Som.nota("forja_prato", 1.0, 0.8)
	var d := absf(mv.desvio_banho)
	if d <= 0.36: Som.nota("forja_perfeito", 1.0, 0.6)
	_musica.calar()
	_vapor(26, 2.2)
	_abalo = 0.6
	_palavra("no ponto!" if d <= 0.36 else "bom" if d <= 1.0 else "cedo" if mv.desvio_banho < 0.0 else "tarde", Color("#ffe27a") if d <= 0.36 else AlvoForja.VERDE if d <= 1.0 else AlvoForja.VERMELHO, 46, COCHO)
	_desenhar_peca()
	_dizer(ev.texto + (" Ouviu-se um estalo." if ev.trincou else ""), 5)
	if ev.efeito != "": Caderno.anotar("forja", "tempera_%s_%s" % [l, s.principal()], "%s mergulhado em %s: %s" % [Dados.material(s.principal()).curto, str(Dados.forja.liquidos[l].nome).to_lower(), ev.texto])
	Caderno.anotar("forja", "licao_banho", "Quente, a lâmina é mole e não segura fio. O banho trava a forma. Água é rápida: endurece, mas pode trincar. Óleo é devagar: fica flexível e ajuda lâmina curva. Tirar cedo entorta; tirar tarde trinca.")
	await get_tree().create_timer(1.6).timeout
	if not is_inside_tree() or fase != F.TEMPERA: return
	if s.quebrou(): _concluir()
	else: _ir(F.REFINO)

# ---------------------------------------------------------------- rebolo
func _no_rebolo(delta: float, x: float) -> void:
	if x != 0.0: _foco = clampf(_foco + x * delta * 0.9, -1.0, 1.0)
	_roda.rotation.z -= delta * (9.0 if _lixando else 4.0)
	var col := _coluna_do_foco()
	var topo := REBOLO + Vector3(0, RODA + (0.0 if _lixando else 0.05), 0.0)
	_mover_peca(topo - Vector3(s.x_de(roundi(col)) * esc * 0.8, 0, 0), 0.8, 0.55, delta)
	var u := clampf(_foco * 0.5 + 0.5, 0.0, 0.999)
	var i := int(u * MetalVivo.CELULAS)
	if _lixando:
		var antes := mv.lixa[i]
		mv.refinar(u, delta)
		_seq += 1
		if _seq % 5 == 0: Efeitos.estouro(global_position + topo + Vector3(0, 0, 0.1), Color("#fff0b0") if mv.lixa[i] < 1.7 else Color("#7aa0ff"), 4, 2.2, 0.014, 5.0, self)
		if _seq % 11 == 0: Som.tocar("rebolo", lerpf(0.9, 1.5, clampf(mv.lixa[i] / 1.7, 0.0, 1.0)), 0.7)
		Acoes.vibrar(0.12 if mv.lixa[i] < 1.7 else 0.4, 0.05)
		if antes < 0.8 and mv.lixa[i] >= 0.8: Som.nota("forja_bom", 1.0 + i * 0.06, 0.5)
		if antes < 1.75 and mv.lixa[i] >= 1.75: _dizer("Azulou: o rebolo esquentou o fio aí.", 4)
	_pintar_peca()
	_alvo.celulas = Array(mv.lixa)
	_alvo.foco = i

# ---------------------------------------------------------------- 5. acabamento
func _concluir() -> void:
	Vigia.passo("forja: fim da têmpera")
	_fagulha.emitting = false
	_fumaca.emitting = false
	_musica.calar()
	Som.laco("fogo", 0.0)
	_resultado = s.concluir(_com)
	_anotar_forja()
	Jogo.salvar()
	if _resultado.ok and s.livre:
		tipo = s.tipo
		parte = str(s.def.id)
	if not _resultado.ok: _ir(F.REVELAR)
	elif Dados.parte(tipo, parte).classe != "principal":
		Jogo.d.partes.append(_resultado.parte)
		_ir(F.REVELAR)
	else:
		_encaixe = {parte: _resultado.parte}
		_ir(F.ACABAR)

## Escolher o que prender em cada lugar: parte já forjada, material cru, ou nada.
func _acabamento() -> void:
	_dizer("Saiu %s. O que vai preso junto?" % Leitura.nome_parte_um(tipo, _encaixe[parte]), 99)
	_lista.add_child(_letra("Montagem", 34))
	_mostrar_pronta()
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

## A arma tomando corpo: cabo, guarda e encaixe aparecem nela assim que são presos.
func _mostrar_pronta() -> void:
	if _pronta == null:
		_pronta = MeshInstance3D.new()
		add_child(_pronta)
	var previa := {"uid": -1, "tipo": tipo, "partes": _encaixe, "encantos": [], "maldito": false, "desgaste": 0.0}
	FabricaItem.recalcular(previa)
	previa.qualidade = mini(int(previa.qualidade), 3)      # a raridade só se conta na revelação
	_pronta.mesh = ModeloArma.vitrine(previa)
	_pronta.material_override = Malha.material()
	var cx := _pronta.mesh.get_aabb()
	var arma: bool = Dados.tipos[tipo].espaco == "arma"
	var k := (1.15 if arma else 0.62) / maxf(cx.size[cx.size.max_axis_index()], 0.01)
	var deita := Basis(Vector3.RIGHT, -0.5) * (Basis(Vector3.BACK, -PI * 0.5) if arma and cx.size.y > cx.size.x else Basis(Vector3.UP, PI if not arma else 0.0))
	_pronta.basis = deita.scaled(Vector3.ONE * k)
	_pronta.position = Vector3(0.32, 0.22, 0.0) - _pronta.basis * cx.get_center()
	_pronta.visible = true
	_peca.visible = false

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
	_resultado.nova = Receitas.lembrar(it)
	_ir(F.REVELAR)

static func registrar(it: Dictionary) -> void:
	Fama.peca(it)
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
	_dizer("", 0)
	if not _resultado.ok: _revelar_escoria(); return
	var it: Dictionary = _resultado.get("item", {}); var inteira := not it.is_empty()
	var q := int(it.qualidade) if inteira else int(_resultado.parte.qualidade)
	var p: Dictionary = _resultado.parte
	if inteira: registrar(it)
	elif p.parte == "reforco": Caderno.anotar("projeto", "reforco", "Metal batido na forma da canela se prende na bota de couro. O par inteiro guarda mais.")
	_revela = Revelacao.new(); _revela.q = q
	_revela.item = it if inteira else {"uid": -1, "tipo": p.tipo, "partes": {p.parte: p}, "encantos": [], "maldito": false, "desgaste": 0.0}
	_raiz.add_child(_revela); _revela.pronta.connect(_por_ficha.bind(it, p, q))
	Jogo.salvar()

## A ficha entra à direita depois da revelação; a peça escorrega para a esquerda e continua à vista.
func _por_ficha(it: Dictionary, p: Dictionary, nq: int) -> void:
	var tela := get_viewport().get_visible_rect().size; var q: Dictionary = Dados.qualidade(nq); var inteira := not it.is_empty()
	var cx := PanelContainer.new(); _raiz.add_child(cx); _papel = cx
	cx.position = Vector2(tela.x * 0.50, 22); cx.size = Vector2(tela.x * 0.48, tela.y - 44)
	cx.modulate.a = 0.0; cx.create_tween().tween_property(cx, "modulate:a", 1.0, 0.35)
	var fora := VBoxContainer.new(); fora.add_theme_constant_override("separation", 10); cx.add_child(fora)
	var rol := ScrollContainer.new(); rol.size_flags_vertical = Control.SIZE_EXPAND_FILL; rol.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; fora.add_child(rol)
	var v := VBoxContainer.new(); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; v.add_theme_constant_override("separation", 9); rol.add_child(v)
	if inteira:
		_rot(v, it.nome, 38, Tema.TINTA, Tema.titulo())
		_rot(v, "%s   %s   Nv. %d" % [Raridade.letra(nq), q.nome, ArmaViva.nivel(it) if ArmaViva.eh_arma(it) else Raridade.nivel(it)], 30, Color(q.cor).lightened(0.2), Tema.titulo())
		_rot(v, FabricaItem.descrever(it).substr(str(q.nome).length() + 1), 22)
		if int(_encaixe[parte].qualidade) > nq: _rot(v, "Melhor parte: %s. O resto à altura levantaria a peça." % str(Dados.parte(tipo, parte).nome).to_lower(), 20, Color(Tema.TINTA, 0.7))
		if "trincada" in _encaixe[parte].defeitos and s.causa != "": _rot(v, "Por que trincou: " + str(Dados.forja.causas.get(s.causa, "")), 22, Color("#ff8a74"))
	else:
		_rot(v, FabricaItem.nome_parte(p), 36, Tema.TINTA, Tema.titulo())
		_rot(v, "%s   %s" % [Raridade.letra(nq), q.nome], 28, Color(q.cor).lightened(0.2), Tema.titulo())
		for d: String in p.defeitos: _rot(v, "✕ " + str(Dados.forja.defeitos[d].texto), 22)
		_rot(v, "Guardada com as outras partes. A bancada sabe o que fazer com ela.", 22)
	if _resultado.get("nova", false): _rot(v, "Você nunca tinha feito %s. Agora está no Diário." % Leitura.nome_parte_um(tipo, _encaixe[parte]), 22, Tema.BRASA)
	if _resultado.sorte: _rot(v, "O martelo cantou diferente no último golpe.", 22, Tema.BRASA)
	if not mv.notas.is_empty(): _rot(v, "Como foi cada etapa", 24, Tema.BRASA, Tema.titulo()); v.add_child(_carimbos())
	_rot(v, "O Diário guardou o porquê.", 20, Color(Tema.TINTA, 0.7))
	var h := HFlowContainer.new(); h.alignment = FlowContainer.ALIGNMENT_CENTER; h.add_theme_constant_override("h_separation", 12); fora.add_child(h)
	if inteira and Dados.tipos[it.tipo].espaco != "":
		_bt(h, "Vestir agora", func() -> void:
			if not Jogo.esta_equipado(it.uid): Jogo.equipar(it)
			sair())
	if not inteira and p.parte == "reforco":
		var bota := _bota_esperando()
		if bota.is_empty(): _rot(v, "Falta a bota. Um par de couro se faz na mesa de madeira; depois isto se prende nele.", 22, Tema.BRASA)
		else: _bt(h, "Prender nas botas", _prender_reforco.bind(bota))
	_bt(h, "Forjar de novo", func() -> void: _nova_peca())
	_bt(h, "Sair", sair)
	if _primeiro: _primeiro.grab_focus.call_deferred()

func _revelar_escoria() -> void:
	var cx := PanelContainer.new(); cx.set_anchors_and_offsets_preset(Control.PRESET_CENTER); cx.grow_horizontal = Control.GROW_DIRECTION_BOTH; cx.grow_vertical = Control.GROW_DIRECTION_BOTH; cx.custom_minimum_size = Vector2(720, 0)
	_raiz.add_child(cx); _papel = cx
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 10); cx.add_child(v)
	Som.tocar("trinca", 0.8); var e := Dados.material(_resultado.escoria)
	_rot(v, "Escória", 46, Tema.TINTA, Tema.titulo()); _rot(v, _resultado.texto, 26); _rot(v, "Sobrou: %s. %s" % [e.nome, Materiais.sentir(e)], 23)
	var de: String = Dados.material(s.principal()).curto if s.principal() != "" else "?"
	Caderno.anotar("erro", "%s_%s" % [_resultado.causa, s.principal()], "%s na forja: a peça %s" % [de, Dados.forja.causas.get(_resultado.causa, "")])
	if not mv.notas.is_empty(): v.add_child(_carimbos())
	_rot(v, "O Diário guardou o porquê.", 21, Color(Tema.TINTA, 0.7))
	var h := HBoxContainer.new(); h.alignment = BoxContainer.ALIGNMENT_CENTER; h.add_theme_constant_override("separation", 14); v.add_child(h)
	_bt(h, "Forjar de novo", func() -> void: _nova_peca()); _bt(h, "Sair", sair); Jogo.salvar()

## Cada etapa carimba a peça: verde passou, amarelo raspou, vermelho falhou.
func _carimbos() -> Container:
	var h := HFlowContainer.new(); h.alignment = FlowContainer.ALIGNMENT_CENTER; h.add_theme_constant_override("h_separation", 20)
	for k: String in MetalVivo.ETAPAS:
		var n := float(mv.notas[k]); var firme := n >= MetalVivo.FIRME; var nome: String = {"fogo": "Fogo", "golpe": "Martelo", "forma": "Forma", "tempera": "Têmpera", "refino": "Rebolo"}[k]
		h.add_child(Tema.rotulo("%s %s: %s" % ["★" if firme else "◆" if n >= 0.5 else "✕", nome, "firme" if firme else "raspou" if n >= 0.5 else "falhou"], 21, AlvoForja.VERDE if firme else AlvoForja.AMARELO if n >= 0.5 else Color("#ff6a4a")))
	return h

## O Diário conta depois o que pesou, com uma dica que não entrega a conta.
func _anotar_forja() -> void:
	if mv == null: return
	var pq: Dictionary = Dados.forja.porques
	var txt := ""
	if _resultado.ok:
		var p: Dictionary = _resultado.parte
		var chave := mv.porque()
		txt = "Última forja: %s, %s. %s" % [FabricaItem.nome_parte(p), str(Dados.qualidade(int(p.qualidade)).nome).to_lower(), "Lendária. Mão, fogo e sorte no mesmo dia." if int(p.qualidade) == 5 else str(pq[chave])]
		if chave == "perfeita" and mv.teto < 0.6: txt += " " + str(pq.teto)
	else: txt = "Última forja: escória. A peça %s %s" % [Dados.forja.causas.get(_resultado.causa, ""), str(pq.escoria)]
	Caderno.reescrever("forja", "ultima", txt)

func _rot(v: Container, t: String, tam: int, cor := Tema.TINTA, f: Font = null) -> void:
	var l := Tema.rotulo(t, tam, cor, f)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l)
