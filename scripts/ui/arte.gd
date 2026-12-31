class_name Arte
## A folha pintada da interface (ferramentas/pintar_hud.py): latão, couro, pergaminho e ícones.
## Tudo que a HUD, a roda e os menus desenham sai daqui, para falar a mesma língua.

const LATAO := Color("#d8b068")
const CREME := Color("#f3e8cf")
const NOITE := Color("#12121a")
const AGUA := Color("#4fc3c0")

## Tipo de peça -> ícone.
const DE_TIPO := {"bumerangue": "bumerangue", "adaga": "adaga", "lanca": "lanca", "martelo": "martelo", "machado": "machado", "picareta": "picareta", "arco": "arco", "besta": "arco",
	"flecha": "flecha", "cajado": "cajado", "orbe": "cajado", "escudo": "aparar", "peitoral": "armadura", "manto": "armadura", "sandalias": "bota", "botas": "bota", "elmo": "elmo", "capuz": "capuz", "anel": "anel", "amuleto": "anel"}
const DE_FRASCO := {"sonho": "pocao_veneno", "cura": "pocao", "mana": "pocao_mana", "veneno": "pocao_veneno", "oleo_ardente": "pocao_fogo", "explosivo": "pocao_fogo", "bumerangue": "bumerangue", "glandula": "glandula", "mel": "pocao_fogo", "fada": "pocao_mana", "duende": "pocao_outra", "back": "colher"}
## Primeira palavra do que se pode fazer -> [ícone, palavra curta da placa].
const DE_VERBO := {"Cortar": ["machado", "Cortar"], "Minerar": ["picareta", "Minerar"], "Colher": ["colher", "Colher"], "Falar": ["falar", "Falar"], "Forjar": ["forjar", "Forjar"],
	"Abrir": ["abrir", "Abrir"], "Ler": ["diario", "Ler"], "Passar": ["diario", "Ler"], "Dormir": ["dormir", "Dormir"], "Atravessar": ["atravessar", "Atravessar"], "Tocar": ["atravessar", "Tocar"],
	"Cuidar": ["moeda", "Vitrine"], "Secador": ["material", "Secar"], "Mexer": ["pocao_outra", "Misturar"], "Mesa": ["grimorio", "Encantar"], "Entrar:": ["abrir", "Entrar"],
	"Descer": ["abrir", "Descer"], "Subir": ["abrir", "Subir"], "Teia": ["travar", "Teia"], "Engarrafar": ["pocao_outra", "Engarrafar"], "Mel": ["pocao_outra", "Falta frasco"], "Prender": ["pocao_outra", "Prender"], "Fada": ["pocao_outra", "Fada"], "Chamar": ["pocao_outra", "Chamar"], "Entrar": ["abrir", "Entrar"], "Sair": ["abrir", "Sair"], "Trancada:": ["abrir", "Trancada"], "Comer": ["pocao_outra", "Comer (6 ouro)"], "Pagar": ["moeda", "Rodada (20 ouro)"]}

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
	if n == "mapa": s.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE; s.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	s.set_content_margin_all(folga)
	if n.begins_with("placa"): s.content_margin_left = maxf(folga, 18.0); s.content_margin_right = maxf(folga, 18.0)      # os dentes da moldura comem a ponta
	s.modulate_color = cor
	return s

static func escrever(ci: CanvasItem, t: String, c: Vector2, tam: int, cor := CREME, centro := true, fonte: Font = null, traco := 5) -> float:
	var f := fonte if fonte else Tema.negrito()
	var l := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	var p := c + Vector2(-l * 0.5 if centro else 0.0, tam * 0.34)
	if traco > 0: ci.draw_string_outline(f, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, traco, Color(0.05, 0.03, 0.02, 0.85 * cor.a))
	ci.draw_string(f, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, cor)
	return l

## Fileira de estrelas, meia estrela inclusive.
static func estrelas(ci: CanvasItem, n: float, c: Vector2, lado: float, cor := Color.WHITE, todas := 5) -> void:
	for i in todas: em(ci, "estrela" if n >= i + 1 else "estrela_meia" if n >= i + 0.5 else "estrela_vazia", c + Vector2((i - (todas - 1) * 0.5) * lado * 0.92, 0), lado, cor)

## A casa de um item, igual na bolsa, na roda, na loja e no catálogo.
## d: {cor, letra, estrelas, qtd, tex | icone | mat, nivel, uso}
static func casa(ci: CanvasItem, d: Dictionary, c: Vector2, lado: float, sel := false, cor := Color.WHITE) -> void:
	var tom: Color = d.get("cor", Color("#6d6a74"))
	em(ci, "casa", c, lado, cor * Color(1, 1, 1).lerp(tom.lightened(0.45), 0.35))
	em(ci, "casa_aro", c, lado, cor * tom)
	var tem_estrela: bool = d.has("estrelas")
	retrato(ci, d, c + Vector2(0, -lado * (0.05 if tem_estrela else 0.01)), lado * 0.76, cor)
	if d.has("letra"): escrever(ci, d.letra, c + Vector2(-lado * 0.40, -lado * 0.32), int(lado * 0.27), Color(tom.lightened(0.25), cor.a), false)
	if tem_estrela: estrelas(ci, d.estrelas, c + Vector2(-lado * 0.03, lado * 0.355), lado * 0.145, cor)
	if int(d.get("qtd", 1)) > 1:
		var t := "×%d" % int(d.qtd)
		escrever(ci, t, c + Vector2(lado * 0.41 - Tema.negrito().get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, int(lado * 0.24)).x, lado * (0.18 if tem_estrela else 0.31)), int(lado * 0.24), Color(CREME, cor.a), false)
	if d.get("uso", false):
		em(ci, "losango_p", c + Vector2(lado * 0.36, -lado * 0.36), lado * 0.32, cor)
		em(ci, "i_forjar", c + Vector2(lado * 0.36, -lado * 0.36), lado * 0.17, cor)
	if sel: em(ci, "casa_sel", c, lado * 1.14, cor)

static func retrato(ci: CanvasItem, d: Dictionary, c: Vector2, lado: float, cor := Color.WHITE) -> void:
	var t: Texture2D = Retrato.de(d.item) if d.has("item") else Retrato.de_vivo(d) if d.has("bicho") or d.has("gente") else null
	if t: ci.draw_texture_rect(t, Rect2(c - Vector2.ONE * lado * 0.5, Vector2.ONE * lado), false, cor)
	elif d.has("mat") and tem("m_" + str(d.mat)): em(ci, "m_" + str(d.mat), c, lado, cor)
	else: icone(ci, d.get("icone", "material"), c, lado * 0.92, cor)

## Ficha de casa a partir de uma peça forjada.
static func ficha(it: Dictionary, qtd := 1) -> Dictionary:
	var q := int(it.qualidade)
	return {"item": it, "nome": it.nome, "icone": de_item(it), "cor": Raridade.cor(q), "letra": Raridade.letra(q), "estrelas": Raridade.estrelas(it), "nivel": ArmaViva.nivel(it) if ArmaViva.eh_arma(it) else Raridade.nivel(it), "qtd": qtd, "uso": Jogo.esta_equipado(int(it.get("uid", -1)))}

static func ficha_frasco(k: String) -> Dictionary:
	var par := Alquimia.partir(k)
	var q := clampi(1 + int(par[1]), 1, 5)
	return {"chave": k, "nome": Alquimia.nome(par[0], par[1]), "icone": de_frasco(k), "cor": Raridade.cor(q), "letra": Raridade.letra(q), "estrelas": clampf(float(q), 1, 5), "qtd": int(Jogo.d.consumiveis.get(k, 1)) if Alquimia.gasta(k) else 1, "uso": k == Jogo.d.na_mao}

static func ficha_material(id: String) -> Dictionary:
	return {"mat": id, "nome": Dados.material(id).nome, "cor": Color(Dados.material(id).cor).lerp(Color("#8a8690"), 0.55), "qtd": Jogo.qtd(id)}

static func de_item(it: Dictionary) -> String: return DE_TIPO.get(str(it.tipo), "espada") if not it.is_empty() else "ataque"
static func de_frasco(chave: String) -> String: return DE_FRASCO.get(chave.get_slice(":", 0), "pocao_outra")
static func de_verbo(rotulo: String) -> Array:
	# Roubo mostra quem está olhando: é a informação que decide.
	if rotulo.begins_with("Roubar:"):
		var v := rotulo.get_slice("(", 1).trim_suffix(")")
		return ["usar", "Roubar" if v == "ninguém vendo" else "Roubar? %s vê" % v.trim_suffix(" está vendo")]
	return DE_VERBO.get(rotulo.get_slice(" ", 0), ["usar", "Usar"])

## Recuo da tela por causa de furo de câmera e canto arredondado: esquerda, cima, direita, baixo.
static var provar_recuo := Vector4.ZERO     ## só os testes mexem: finge um furo de câmera
static func seguro(ci: Control) -> Vector4:
	if provar_recuo != Vector4.ZERO: return provar_recuo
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
