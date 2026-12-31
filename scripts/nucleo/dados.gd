extends Node
## Carrega todos os arquivos de res://dados. Nenhum sistema guarda valor próprio:
## material, arma, mob ou bioma novo entra por JSON.

var materiais: Dictionary
var tipos: Dictionary
var forja: Dictionary
var naturezas: Dictionary
var mundos: Dictionary
var mobs: Dictionary
var npcs: Dictionary
var marcenaria: Dictionary   ## projetos da mesa de madeira e os traços que o dado sorteia
var gente: Dictionary        ## personalidade, desejo, medo, relações e reação de cada morador
var coleta: Dictionary
var magia: Dictionary
var movimentos: Dictionary
var pedidos: Dictionary
var upgrades: Dictionary
var alquimia: Dictionary
var conquistas: Dictionary
var texturas: Dictionary
var dicas: Dictionary
var terra: Dictionary        ## o que liga um mundo ao outro, a pé
var casas: Dictionary       ## casas e tavernas em que se entra
var fama: Dictionary         ## níveis da forja e o que dizem dela

func _init() -> void:
	materiais = ler("materiais")
	tipos = ler("tipos_item")
	forja = ler("forja")
	naturezas = ler("naturezas")
	mundos = ler("mundos")
	mobs = ler("mobs")
	npcs = ler("npcs")
	gente = ler("gente")
	marcenaria = ler("marcenaria")
	coleta = ler("coleta")
	magia = ler("magia")
	movimentos = ler("movimentos")
	pedidos = ler("pedidos")
	upgrades = ler("upgrades")
	alquimia = ler("alquimia")
	conquistas = ler("conquistas")
	texturas = ler("texturas")
	dicas = ler("dicas")
	fama = ler("fama")
	terra = ler("terra")
	casas = ler("casas")

func ler(nome: String) -> Dictionary:
	var texto := FileAccess.get_file_as_string("res://dados/%s.json" % nome)
	var r: Variant = JSON.parse_string(texto)
	if not r is Dictionary:
		push_error("dados/%s.json inválido" % nome)
		return {}
	return r

## Material por id. Escórias são materiais únicos guardados no save.
func material(id: String) -> Dictionary:
	if materiais.has(id):
		return materiais[id]
	return Jogo.d.get("escorias", {}).get(id, materiais["pedra"])

func parte(tipo: String, id: String) -> Dictionary:
	for p: Dictionary in tipos[tipo].partes:
		if p.id == id:
			return p
	return {}

func qualidade(q: int) -> Dictionary:
	return forja.qualidades[clampi(q, 0, 5)]

func v2(a: Array) -> Vector2:
	return Vector2(a[0], a[1])
