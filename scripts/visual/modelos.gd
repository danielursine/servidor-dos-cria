class_name Modelos
## Modelos de terceiros já preparados (ferramentas/preparar_modelos.gd). A pasta fica fora do Git:
## quem pergunta por um modelo tem de aceitar um "não tem" e usar o feito em código.

const PASTA := "res://recursos/modelos/"
const LIVRES := ["macaco", "cogumelo", "duende", "gato"]
static var _c := {}
static var desligado := false        ## os testes ligam para conferir que o jogo vive sem eles

static func tem(nome: String) -> bool:
	if desligado and not nome.get_slice("_", 0).get_slice(".", 0) in LIVRES: return false      # estes são CC0 e vão no Git
	var k := "?" + nome
	if not _c.has(k): _c[k] = ResourceLoader.exists(PASTA + nome)
	return _c[k]

static func pegar(nome: String) -> Resource:
	if not tem(nome): return null
	if not _c.has(nome): _c[nome] = load(PASTA + nome)
	return _c[nome]

## Material que veste um modelo pronto na nossa luz. Ver sombreadores/base.gdshader.
static func tinta(par: Dictionary, traco := 0.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://recursos/sombreadores/base.gdshader")
	for k: String in par: m.set_shader_parameter(k, Color(par[k]) if par[k] is String else par[k])
	if traco > 0.0:
		var o := ShaderMaterial.new()
		o.shader = load("res://recursos/sombreadores/contorno.gdshader")
		o.set_shader_parameter("espessura", traco); o.set_shader_parameter("por_normal", 1.0)
		m.next_pass = o
	return m
