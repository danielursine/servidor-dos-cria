class_name Tema
## Visual da interface: pergaminho com moldura de latão, placas de couro e cobre aceso no foco.

const TINTA := Color("#2a1c14")
const PAPEL := Color("#efe0bd")
const BRASA := Color("#d9641a")
const CLARO := Color("#f7ecd2")

static var _t: Theme

static func titulo() -> Font: return load("res://recursos/fontes/titulo.woff2")
static var _negrito: FontVariation
## Negrito com algarismos da altura das maiúsculas: "0" não vira bolinha.
static func negrito() -> Font:
	if _negrito == null:
		_negrito = FontVariation.new()
		_negrito.base_font = load("res://recursos/fontes/alegreya-latin-700-normal.woff2")
		_negrito.opentype_features = {"lnum": 1}
	return _negrito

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
	# Botão é placa de couro com fio de latão; o escolhido acende em cobre.
	for e: String in ["font_color", "font_hover_color", "icon_normal_color"]: _t.set_color(e, "Button", Arte.CREME if e != "icon_normal_color" else Color.WHITE)
	for e: String in ["font_pressed_color", "font_focus_color", "font_hover_pressed_color"]: _t.set_color(e, "Button", Color("#fff3d0"))
	_t.set_color("font_disabled_color", "Button", Color(Arte.CREME, 0.42))
	_t.set_constant("icon_max_width", "Button", 34)
	_t.set_constant("h_separation", "Button", 10)
	_t.set_font("font", "Button", negrito())
	var pl := func(n: String, cor := Color.WHITE) -> StyleBoxTexture:
		var b := Arte.caixa(n, 13, 9, cor)
		b.content_margin_left = 16; b.content_margin_right = 14
		return b
	_t.set_stylebox("normal", "Button", pl.call("placa"))
	_t.set_stylebox("hover", "Button", pl.call("placa", Color(1.3, 1.2, 1.1)))
	_t.set_stylebox("pressed", "Button", pl.call("placa_sel", Color(1.15, 1.1, 1.0)))
	_t.set_stylebox("disabled", "Button", pl.call("placa_off", Color(1, 1, 1, 0.75)))
	_t.set_stylebox("focus", "Button", Foco.new())
	var f := caixa(Color.TRANSPARENT, BRASA, 3, 5, 10)
	f.draw_center = false
	_t.set_stylebox("focus", "HSlider", f)
	_t.set_stylebox("focus", "LineEdit", f)
	_t.set_stylebox("normal", "LineEdit", pl.call("folha"))
	_t.set_color("font_color", "LineEdit", TINTA)
	_t.set_color("caret_color", "LineEdit", BRASA)
	_t.set_stylebox("slider", "HSlider", caixa(Color("#2a1c14"), Color("#a87f42"), 1, 4, 5))
	_t.set_stylebox("grabber_area", "HSlider", caixa(Color("#c8791e"), Color("#a87f42"), 1, 4, 5))
	_t.set_stylebox("grabber_area_highlight", "HSlider", caixa(Color("#e8952a"), Color("#a87f42"), 1, 4, 5))
	for e: String in ["grabber", "grabber_highlight", "grabber_disabled"]: _t.set_icon(e, "HSlider", _pino())
	_t.set_stylebox("panel", "PanelContainer", Arte.caixa("painel", 40, 34))
	_t.set_stylebox("scroll", "VScrollBar", caixa(Color(TINTA, 0.12), Color.TRANSPARENT, 0, 4, 3))
	for e: String in ["grabber", "grabber_highlight", "grabber_pressed"]:
		_t.set_stylebox(e, "VScrollBar", caixa(Color("#8a642f"), Color("#4a3218"), 1, 4, 3))
	return _t

static func rotulo(texto: String, tam := 24, cor := TINTA, fonte: Font = null) -> Label:
	var l := Label.new()
	l.text = texto
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", cor)
	if fonte: l.add_theme_font_override("font", fonte)
	return l

## Pino redondo da barra, tirado da folha no tamanho certo.
static func _pino() -> Texture2D:
	var im := Arte.folha().get_image()
	if im == null: return Arte.tex("pino")
	im = im.get_region(Rect2i(Arte.regiao("pino")))
	if im.is_compressed(): im.decompress()
	im.clear_mipmaps()
	im.resize(34, 34, Image.INTERPOLATE_LANCZOS)
	return ImageTexture.create_from_image(im)

## Seleção: moldura de cobre aceso e dois losangos nas pontas. Lê-se sem depender da cor.
class Foco extends StyleBox:
	func _draw(ci: RID, r: Rect2) -> void:
		var f := StyleBoxFlat.new()
		f.draw_center = false
		f.border_color = Color("#ffb648")
		f.set_border_width_all(3)
		f.set_corner_radius_all(4)
		f.set_expand_margin_all(1.0)
		f.shadow_color = Color(1.0, 0.55, 0.12, 0.45)
		f.shadow_size = 7
		f.draw(ci, r)
		for x: float in [r.position.x, r.end.x]:
			for q: Array in [[11.0, Color("#3a2010")], [8.0, Color("#ffc862")]]:
				var c := Vector2(x, r.get_center().y); var k: float = q[0]
				RenderingServer.canvas_item_add_polygon(ci, PackedVector2Array([c + Vector2(0, -k), c + Vector2(k, 0), c + Vector2(0, k), c + Vector2(-k, 0)]), PackedColorArray([q[1]]))
