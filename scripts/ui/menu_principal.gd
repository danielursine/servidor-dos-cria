class_name MenuPrincipal
extends Control
## Título, slots e criação do aprendiz.

var _v: VBoxContainer
var _direita: VBoxContainer
var _slot := 0
var _ap := {}
var _nome := "Aprendiz"
var _forja := ""
var _boneco: ModeloHumano
var _t := 0.0
var _na_capa := false

const ROUPAS := ["#4b423e", "#5a6a4a", "#7a4a3a", "#4a5a6a"]
const CABELOS := ["#1a1620", "#4a2c1a", "#8a3a1a", "#c8b48a"]
const FAIXAS := ["#33496f", "#b03a2a", "#3a8a5a", "#d8a83a"]
const PELES := ["#d8a47c", "#b07850", "#8a5a3a", "#5e3c28", "#f0c8a4"]
const CORTES := ["Bagunçado", "Curto", "Preso"]

func _ready() -> void:
	theme = Tema.pegar()
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	_v = VBoxContainer.new()
	_v.set_anchors_and_offsets_preset(PRESET_LEFT_WIDE)
	_v.offset_left = 80; _v.offset_right = 500; _v.offset_top = 40; _v.offset_bottom = -40
	_v.alignment = BoxContainer.ALIGNMENT_CENTER
	_v.add_theme_constant_override("separation", 12)
	add_child(_v)
	inicio()

## Voltar do Android: da capa sai do jogo, do resto volta à capa.
func voltar_atras() -> void:
	if _na_capa: get_tree().quit()
	else: inicio()

func _limpar() -> void:
	_na_capa = false
	for f in _v.get_children():
		_v.remove_child(f)
		f.queue_free()

func _titulo(t: String, tam: int) -> void:
	var l := Tema.rotulo(t, tam, Tema.CLARO, Tema.titulo())
	l.add_theme_color_override("font_outline_color", Color(0.1, 0.06, 0.04))
	l.add_theme_constant_override("outline_size", 10)
	_v.add_child(l)

const ICONES := {"Continuar": "ataque", "Novo jogo": "forjar", "Carregar": "diario", "Opções": "opcoes", "Voltar": "sair", "Acender a forja": "poder"}

func _bt(t: String, f: Callable, ativo := true) -> Button:
	var b := Button.new()
	b.text = t
	if ICONES.has(t): b.icon = Arte.tex("i_" + ICONES[t])
	b.custom_minimum_size.y = 58
	b.disabled = not ativo
	b.pressed.connect(func() -> void: Som.tocar("menu"); f.call())
	_v.add_child(b)
	return b

func inicio() -> void:
	_limpar()
	_na_capa = true
	_titulo("Aprendiz\nde Hefesto", 74)
	var rec := SaveSistema.mais_recente()
	var c := _bt("Continuar", func() -> void: Jogo.principal.continuar(rec), rec >= 0)
	var n := _bt("Novo jogo", func() -> void: slots(true))
	_bt("Carregar", func() -> void: slots(false), rec >= 0)
	_bt("Opções", func() -> void: Jogo.principal.abrir_avulsa(TelaOpcoes.new(), n))
	(c if rec >= 0 else n).grab_focus.call_deferred()

func slots(novo: bool) -> void:
	_limpar()
	var cria: bool = Jogo.opcoes.criativo
	_titulo(("Mundo criativo" if cria else "Onde guardar?") if novo else "Qual vida?", 52)
	if novo and cria: _titulo("Guardado à parte do jogo normal.", 24)
	var primeiro: Button = null
	var l: Array = (Criativo.SLOTS if cria else range(SaveSistema.SLOTS)) if novo else range(SaveSistema.SLOTS) + Criativo.SLOTS.filter(SaveSistema.existe)
	for i: int in l:
		var d := SaveSistema.ler(i)
		var marca := "CRIATIVO" if i in Criativo.SLOTS else str(i + 1) + "."
		var t := "Vazio" if d.is_empty() else "%s, dia %d, %s" % [d.nome, int(d.dia), Dados.mundos[d.mundo].nome]
		var b := _bt("%s  %s" % [marca, t], func() -> void:
			if not novo: Jogo.principal.continuar(i)
			elif d.is_empty(): _slot = i; criar()
			else: _apagar(i, t), novo or not d.is_empty())
		if primeiro == null and not b.disabled: primeiro = b
	var v := _bt("Voltar", inicio)
	(primeiro if primeiro else v).grab_focus.call_deferred()

func _apagar(i: int, t: String) -> void:
	_limpar()
	_titulo("Apagar esta vida?", 48)
	_titulo(t, 28)
	_bt("Apagar e começar de novo", func() -> void: _slot = i; criar())
	_bt("Voltar", func() -> void: slots(true)).grab_focus.call_deferred()

func criar() -> void:
	if _ap.is_empty(): _ap = Jogo.estado_novo().aparencia
	_limpar()
	_titulo("Quem é você?", 48)
	var e := LineEdit.new()
	e.text = _nome
	e.max_length = 16
	e.custom_minimum_size.y = 54
	e.text_changed.connect(func(t: String) -> void: _nome = t)
	_v.add_child(e)
	_titulo("E a sua forja?", 26)
	var fj := LineEdit.new()
	fj.text = _forja
	fj.placeholder_text = Fama.padrao(_nome if _nome.strip_edges() != "" else "Aprendiz")
	fj.add_theme_color_override("font_placeholder_color", Color(Tema.NANQUIM, 0.55))
	fj.max_length = Fama.LETRAS
	fj.custom_minimum_size.y = 54
	fj.text_changed.connect(func(t: String) -> void: _forja = t)
	e.text_changed.connect(func(t: String) -> void: fj.placeholder_text = Fama.padrao(t if t.strip_edges() != "" else "Aprendiz"))
	_v.add_child(fj)
	var ciclo := func(rot: String, chave: String, l: Array) -> void:
		_bt(rot, func() -> void:
			_ap[chave] = l[(l.find(_ap[chave]) + 1) % l.size()]
			_mostrar())
	_bt("Corte de cabelo", func() -> void: _ap.cabelo = (int(_ap.cabelo) + 1) % CORTES.size(); _mostrar())
	ciclo.call("Cor do cabelo", "cor_cabelo", CABELOS)
	ciclo.call("Pele", "pele", PELES)
	ciclo.call("Faixa", "faixa", FAIXAS)
	ciclo.call("Roupa", "roupa", ROUPAS)
	# Os cinco ajustes em duas colunas, para a lista inteira caber na tela.
	var g := GridContainer.new(); g.columns = 2; g.add_theme_constant_override("h_separation", 10); g.add_theme_constant_override("v_separation", 10)
	var ajustes := _v.get_children().slice(-5)
	_v.add_child(g)
	for b: Control in ajustes: b.reparent(g, false); b.size_flags_horizontal = SIZE_EXPAND_FILL
	_bt("Acender a forja", func() -> void:
		Jogo.principal.comecar(_slot, _nome.strip_edges() if _nome.strip_edges() != "" else "Aprendiz", _ap, _slot in Criativo.SLOTS, _forja)).grab_focus.call_deferred()
	_bt("Voltar", func() -> void: slots(true))
	_mostrar()

func _mostrar() -> void:
	if is_instance_valid(_boneco): _boneco.montar(_ap)
	else:
		_boneco = Jogo.principal.boneco_menu()
		_boneco.montar(_ap)

func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel") and not Jogo.principal.tem_avulsa(): inicio()
