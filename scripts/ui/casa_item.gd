class_name CasaItem
extends Button
## Uma casa da bolsa. Desenha a peça, a raridade, as estrelas e a quantidade; o foco acende os cantos.

var ficha := {}
var lado := 104.0

func _ready() -> void:
	custom_minimum_size = Vector2.ONE * lado
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for e: String in ["normal", "hover", "pressed", "disabled", "focus", "hover_pressed"]: add_theme_stylebox_override(e, StyleBoxEmpty.new())
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)
	set_process(not ficha.is_empty())
var _v := -1

func _process(_d: float) -> void:
	if _v != Retrato.versao: _v = Retrato.versao; queue_redraw()

func _draw() -> void:
	var c := size * 0.5
	if ficha.is_empty(): Arte.em(self, "casa", c, lado, Color(1, 1, 1, 0.35)); return
	Arte.casa(self, ficha, c, lado * (0.96 if button_pressed else 1.0), has_focus(), Color(1.18, 1.15, 1.1) if is_hovered() and not has_focus() else Color.WHITE)
