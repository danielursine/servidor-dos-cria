class_name Tema
## Visual da interface: papel envelhecido, tinta sépia e um laranja de brasa para o foco.

const TINTA := Color("#2a1c14")
const PAPEL := Color("#efe0bd")
const BRASA := Color("#d9641a")
const CLARO := Color("#f7ecd2")

static var _t: Theme

static func titulo() -> Font: return load("res://recursos/fontes/titulo.woff2")
static func negrito() -> Font: return load("res://recursos/fontes/alegreya-latin-700-normal.woff2")

static func caixa(cor: Color, borda := Color.TRANSPARENT, larg := 0, raio := 6, folga := 12) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = cor
	s.border_color = borda
	s.set_border_width_all(larg)
	s.set_corner_radius_all(raio)
	s.set_content_margin_all(folga)
	return s

static func pegar() -> Theme:
	if _t: return _t
	_t = Theme.new()
	_t.default_font = load("res://recursos/fontes/alegreya-latin-400-normal.woff2")
	_t.default_font_size = 24
	_t.set_color("font_color", "Label", TINTA)
	for e: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		_t.set_color(e, "Button", TINTA)
	_t.set_color("font_disabled_color", "Button", Color(TINTA, 0.4))
	_t.set_stylebox("normal", "Button", caixa(Color("#e2cd9e"), Color("#b59663"), 1, 5, 10))
	_t.set_stylebox("hover", "Button", caixa(Color("#eed9a9"), Color("#b59663"), 1, 5, 10))
	_t.set_stylebox("pressed", "Button", caixa(Color("#d6b576"), BRASA, 2, 5, 10))
	_t.set_stylebox("disabled", "Button", caixa(Color("#dccba4"), Color.TRANSPARENT, 0, 5, 10))
	var f := caixa(Color.TRANSPARENT, BRASA, 3, 5, 10)
	f.draw_center = false
	_t.set_stylebox("focus", "Button", f)
	_t.set_stylebox("focus", "HSlider", f)
	_t.set_stylebox("focus", "LineEdit", f)
	_t.set_stylebox("normal", "LineEdit", caixa(CLARO, Color("#b59663"), 1, 5, 10))
	_t.set_color("font_color", "LineEdit", TINTA)
	_t.set_color("caret_color", "LineEdit", BRASA)
	_t.set_stylebox("slider", "HSlider", caixa(Color("#b59663"), Color.TRANSPARENT, 0, 4, 4))
	_t.set_stylebox("grabber_area", "HSlider", caixa(BRASA, Color.TRANSPARENT, 0, 4, 4))
	_t.set_stylebox("grabber_area_highlight", "HSlider", caixa(BRASA, Color.TRANSPARENT, 0, 4, 4))
	_t.set_stylebox("panel", "PanelContainer", caixa(PAPEL, Color("#7a5a38"), 2, 10, 20))
	_t.set_stylebox("scroll", "VScrollBar", caixa(Color(TINTA, 0.08), Color.TRANSPARENT, 0, 4, 3))
	for e: String in ["grabber", "grabber_highlight", "grabber_pressed"]:
		_t.set_stylebox(e, "VScrollBar", caixa(Color(TINTA, 0.35), Color.TRANSPARENT, 0, 4, 3))
	return _t

static func rotulo(texto: String, tam := 24, cor := TINTA, fonte: Font = null) -> Label:
	var l := Label.new()
	l.text = texto
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", cor)
	if fonte: l.add_theme_font_override("font", fonte)
	return l
