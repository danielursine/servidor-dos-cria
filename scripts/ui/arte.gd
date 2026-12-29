class_name Arte
## A folha pintada da interface (ferramentas/pintar_hud.py): latão, couro, pergaminho e ícones.
## Tudo que a HUD, a roda e os menus desenham sai daqui, para falar a mesma língua.

const LATAO := Color("#d8b068")
const CREME := Color("#f3e8cf")
const NOITE := Color("#17120f")
const AGUA := Color("#4fc3c0")

## Tipo de peça -> ícone.
const DE_TIPO := {"adaga": "adaga", "lanca": "lanca", "martelo": "martelo", "machado": "machado", "picareta": "picareta", "arco": "arco", "besta": "arco",
	"flecha": "flecha", "cajado": "cajado", "orbe": "cajado", "escudo": "aparar", "peitoral": "armadura", "manto": "armadura", "sandalias": "bota", "anel": "anel", "amuleto": "anel"}
const DE_FRASCO := {"sonho": "pocao_veneno", "cura": "pocao", "mana": "pocao_mana", "veneno": "pocao_veneno", "oleo_ardente": "pocao_fogo", "explosivo": "pocao_fogo", "bumerangue": "bumerangue", "glandula": "glandula"}
## Primeira palavra do que se pode fazer -> [ícone, palavra curta da placa].
const DE_VERBO := {"Cortar": ["machado", "Cortar"], "Minerar": ["picareta", "Minerar"], "Colher": ["colher", "Colher"], "Falar": ["falar", "Falar"], "Forjar": ["forjar", "Forjar"],
	"Abrir": ["abrir", "Abrir"], "Ler": ["diario", "Ler"], "Passar": ["diario", "Ler"], "Dormir": ["dormir", "Dormir"], "Atravessar": ["atravessar", "Atravessar"], "Tocar": ["atravessar", "Tocar"],
	"Cuidar": ["moeda", "Vitrine"], "Secador": ["material", "Secar"], "Mexer": ["pocao_outra", "Misturar"], "Mesa": ["grimorio", "Encantar"]}

static var _folha: Texture2D
static var _onde := {}
static var _tex := {}

static func folha() -> Texture2D:
	if _folha == null:
		_folha = load("res://recursos/texturas/hud/hud_folha.png")
		var d := Dados.ler("hud")
		for k: String in d: _onde[k] = Rect2(d[k][0], d[k][1], d[k][2], d[k][3])
	return _folha

static func tem(n: String) -> bool:
	folha()
	return _onde.has(n)

static func regiao(n: String) -> Rect2:
	folha()
	return _onde[n]

static func peca(ci: CanvasItem, n: String, r: Rect2, cor := Color.WHITE) -> void:
	ci.draw_texture_rect_region(folha(), r, regiao(n), cor)

## Peça quadrada centrada em c.
static func em(ci: CanvasItem, n: String, c: Vector2, lado: float, cor := Color.WHITE) -> void:
	peca(ci, n, Rect2(c - Vector2.ONE * lado * 0.5, Vector2.ONE * lado), cor)

static func icone(ci: CanvasItem, n: String, c: Vector2, lado: float, cor := Color.WHITE) -> void:
	em(ci, "i_" + n, c, lado, cor)

## Textura solta de uma peça, para botão e rótulo.
static func tex(n: String) -> AtlasTexture:
	if not _tex.has(n):
		var a := AtlasTexture.new()
		a.atlas = folha()
		a.region = regiao(n)
		_tex[n] = a
	return _tex[n]

## Moldura que estica o meio e guarda os cantos. canto em pontos da folha; escala não muda o canto.
static func caixa(n: String, canto := 14.0, folga := 12.0, cor := Color.WHITE) -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = folha()
	s.region_rect = regiao(n)
	s.set_texture_margin_all(canto)
	s.set_content_margin_all(folga)
	s.modulate_color = cor
	return s

static func escrever(ci: CanvasItem, t: String, c: Vector2, tam: int, cor := CREME, centro := true, fonte: Font = null, traco := 5) -> float:
	var f := fonte if fonte else Tema.negrito()
	var l := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	var p := c + Vector2(-l * 0.5 if centro else 0.0, tam * 0.34)
	if traco > 0: ci.draw_string_outline(f, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, traco, Color(0.05, 0.03, 0.02, 0.85 * cor.a))
	ci.draw_string(f, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, cor)
	return l

static func de_item(it: Dictionary) -> String: return DE_TIPO.get(str(it.tipo), "espada") if not it.is_empty() else "ataque"
static func de_frasco(chave: String) -> String: return DE_FRASCO.get(chave.get_slice(":", 0), "pocao_outra")
static func de_verbo(rotulo: String) -> Array: return DE_VERBO.get(rotulo.get_slice(" ", 0), ["usar", "Usar"])

## Recuo da tela por causa de furo de câmera e canto arredondado: esquerda, cima, direita, baixo.
static func seguro(ci: Control) -> Vector4:
	if not OS.has_feature("mobile"): return Vector4.ZERO
	var jan := Rect2(DisplayServer.window_get_position(), DisplayServer.window_get_size())
	return recuo(Rect2(DisplayServer.get_display_safe_area()), jan, ci.get_viewport_rect().size)

static func recuo(livre: Rect2, janela: Rect2, tela: Vector2) -> Vector4:
	if not janela.has_area(): return Vector4.ZERO
	var d := livre.intersection(janela)
	if not d.has_area(): return Vector4.ZERO
	var k := tela / janela.size
	var a := (d.position - janela.position) * k; var b := (janela.end - d.end) * k
	return Vector4(ceilf(a.x), ceilf(a.y), ceilf(b.x), ceilf(b.y))
