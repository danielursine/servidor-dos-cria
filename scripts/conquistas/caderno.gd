class_name Caderno
## Caderno do ferreiro: só registra o que o jogador já fez ou viu.

const CATEGORIAS := {"forja": "Forja", "material": "Materiais", "erro": "Erros que ensinam", "bicho": "Bichos",
	"alquimia": "Alquimia", "grimorio": "Grimório", "lugar": "Lugares", "conquista": "Conquistas", "gente": "Gente"}

## Devolve true se é novidade.
static func anotar(cat: String, chave: String, texto: String, avisar := true) -> bool:
	var k := cat + ":" + chave
	for e: Dictionary in Jogo.d.caderno:
		if e.chave == k:
			return false
	Jogo.d.caderno.append({"chave": k, "cat": cat, "texto": texto, "dia": int(Jogo.d.dia)})
	if avisar:
		Jogo.caderno_novo.emit(texto)
	return true

static func conhece(cat: String, chave: String) -> bool:
	var k := cat + ":" + chave
	for e: Dictionary in Jogo.d.caderno:
		if e.chave == k:
			return true
	return false

## Página que se reescreve: guarda só a versão mais nova.
static func reescrever(cat: String, chave: String, texto: String) -> void:
	var k := cat + ":" + chave
	Jogo.d.caderno = Jogo.d.caderno.filter(func(e: Dictionary) -> bool: return e.chave != k)
	Jogo.d.caderno.append({"chave": k, "cat": cat, "texto": texto, "dia": int(Jogo.d.dia)})
