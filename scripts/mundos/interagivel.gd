class_name Interagivel
extends Node3D
## Qualquer coisa que responde ao botão de usar.

var texto: Variant = "Usar"     ## String ou Callable que devolve String ("" = indisponível)
var raio := 1.9
var acao := Callable()
var prioridade := 0.0

static func criar(pai: Node, pos: Vector3, t: Variant, f: Callable, r := 1.9) -> Interagivel:
	var i := Interagivel.new()
	i.texto = t
	i.acao = f
	i.raio = r
	i.position = pos
	i.add_to_group("interagivel")
	pai.add_child(i)
	return i

func rotulo() -> String:
	return str(texto.call()) if texto is Callable else str(texto)

func usar() -> void:
	acao.call()
