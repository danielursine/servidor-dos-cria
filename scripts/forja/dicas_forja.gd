class_name DicasForja
extends PanelContainer
## Lembrete de canto durante a forja. Só fala do que a mão já praticou e do que o jogador já achou.
## Não pega toque, não para o compasso e some sozinho. As ouvidas ficam no Diário.

const VEZES := 2             ## quantas vezes a mesma dica volta sem ser pedida
const INTERVALO := 11.0
const LARG := 320.0

var _texto: Label
var _resta := 0.0
var _espera := 0.0
var _folga := 0.0            ## tempo desde a última
var _ditas := {}             ## já ditas nesta visita à forja

static func ouvidas() -> Array: return Jogo.d.dicas.keys().filter(func(id: String) -> bool: return Dados.dicas.has(id))

## Serve agora? mats: o que está na bigorna {id: quanto}.
static func serve(d: Dictionary, fase: String, mats: Dictionary) -> bool:
	if not fase in d.fase or float(Jogo.d.uso.get("forja", 0.0)) < float(d.xp): return false
	for k: String in d.get("sabe", []): if not Caderno.conhece(k.get_slice(":", 0), k.get_slice(":", 1)): return false
	for k: String in d.get("ignora", []): if Caderno.conhece(k.get_slice(":", 0), k.get_slice(":", 1)): return false
	# "falta": vale enquanto alguma dessas peças ainda não saiu da mão dele.
	if d.has("falta") and d.falta.all(func(t: String) -> bool: return Jogo.d.receitas.has(t)): return false
	var perto: Array = mats.keys() + Jogo.d.materiais.keys()
	if d.has("tem") and not d.tem.any(func(m: String) -> bool: return m in perto): return false
	if d.has("tipo") and not perto.any(func(m: String) -> bool: return Dados.material(m).tipo in d.tipo): return false
	if d.has("peca") and not mats.keys().any(func(m: String) -> bool: return Dados.material(m).tipo in d.peca): return false
	return true

## A próxima a dizer: nova antes de repetida, específica antes de geral.
static func escolher(fase: String, mats: Dictionary, menos := {}) -> String:
	var melhor := ""
	var nota := -1.0
	for id: String in Dados.dicas:
		var d: Dictionary = Dados.dicas[id]
		var n := int(Jogo.d.dicas.get(id, 0))
		if menos.has(id) or n >= VEZES or not serve(d, fase, mats): continue
		var v := (0.0 if n > 0 else 100.0) + (10.0 if d.has("tem") or d.has("peca") else 5.0 if d.has("tipo") or d.has("sabe") else 0.0) - float(d.xp) * 0.01
		if v > nota: nota = v; melhor = id
	return melhor

func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	visible = false
	custom_minimum_size = Vector2(LARG, 0)
	add_theme_stylebox_override("panel", Arte.caixa("placa", 16.0, 12.0))
	var h := HBoxContainer.new()
	h.mouse_filter = MOUSE_FILTER_IGNORE
	h.add_theme_constant_override("separation", 12)
	add_child(h)
	var i := TextureRect.new()
	i.texture = Arte.tex("i_diario")
	i.custom_minimum_size = Vector2(34, 34)
	i.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	i.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	i.size_flags_vertical = SIZE_SHRINK_CENTER
	i.mouse_filter = MOUSE_FILTER_IGNORE
	h.add_child(i)
	_texto = Tema.rotulo("", 21, Tema.CLARO)
	_texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_texto.custom_minimum_size.x = LARG - 80.0      # sem largura, a primeira quebra sai uma letra por linha
	_texto.size_flags_horizontal = SIZE_EXPAND_FILL
	_texto.mouse_filter = MOUSE_FILTER_IGNORE
	h.add_child(_texto)

## Fogo e bigorna deixam livre a esquerda; nas outras a lista mora ali, então vai para a direita.
func canto(esquerda: bool) -> void:
	set_anchors_preset(PRESET_BOTTOM_LEFT if esquerda else PRESET_BOTTOM_RIGHT)
	grow_vertical = GROW_DIRECTION_BEGIN
	grow_horizontal = GROW_DIRECTION_END if esquerda else GROW_DIRECTION_BEGIN
	offset_left = 26.0 if esquerda else -26.0 - LARG
	offset_right = 26.0 + LARG if esquerda else -26.0
	offset_top = -26.0 if esquerda else -108.0
	offset_bottom = offset_top

func mudou_de_fase() -> void:
	_resta = minf(_resta, 0.25)
	_espera = 1.6

func dizer(id: String) -> void:
	_ditas[id] = true
	Jogo.d.dicas[id] = int(Jogo.d.dicas.get(id, 0)) + 1
	_texto.text = Dados.dicas[id].texto
	_resta = 3.0 + _texto.text.length() * 0.065
	_folga = 0.0
	modulate.a = 0.0
	visible = true
	reset_size()

## Chamado a cada quadro pela forja. pode: falso quando a mão está num momento que pede o olho inteiro.
func andar(delta: float, fase: String, mats: Dictionary, pode: bool) -> void:
	_folga += delta
	if visible:
		_resta -= delta
		modulate.a = move_toward(modulate.a, 1.0 if _resta > 0.0 else 0.0, delta * 4.0)
		if _resta <= 0.0 and modulate.a <= 0.0: visible = false
		return
	if not Jogo.opcoes.dicas or not pode: return
	_espera -= delta
	if _espera > 0.0 or _folga < INTERVALO and not _ditas.is_empty(): return
	_espera = 1.0
	var id := escolher(fase, mats, _ditas)
	if id != "": dizer(id)
