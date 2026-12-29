class_name FolhaSolta
extends Control
## Pedaço de tela desenhado por quem o criou. Separar o parado do que se mexe evita redesenhar tudo a cada quadro.

var pinta: Callable
var _antes: Variant

static func nova(pai: Node, f: Callable) -> FolhaSolta:
	var s := FolhaSolta.new()
	s.pinta = f
	s.mouse_filter = MOUSE_FILTER_IGNORE
	s.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	pai.add_child(s)
	s.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	return s

## Redesenha só quando o que está escrito aqui muda.
func conferir(estado: Variant) -> void:
	if estado != _antes:
		_antes = estado
		queue_redraw()

func _draw() -> void: pinta.call(self)
