class_name Duende
extends Node3D
## Duende do campo de cogumelos. Conversa, foge rindo de quem corre e topa entrar numa garrafa se a pessoa chegar
## agachada com um frasco vazio. Carregado na bolsa, ou na prateleira ao lado da forja, dá uma sorte pequena.
## Corpo: base pronta CC0 do Quaternius com chapéu, orelha e barba (ferramentas/preparar_cc0.gd). Provisório até a palavra do Daniel.

const TODOS := [
	{"nome": "Pitoco", "cor": "#4f9a3a", "chapeu": "#c8402e", "pele": "#c8d08a", "falas": ["Você é muito alto. Já pensou em parar?", "Cogumelo não se pisa. Se pede licença e pisa.", "Guardei um segredo aqui. Esqueci qual."]},
	{"nome": "Borralha", "cor": "#7a4a9a", "chapeu": "#f0b030", "pele": "#d8b890", "falas": ["Sua forja ronca de noite. Eu escuto daqui.", "Ferro gosta de elogio. Tenta.", "Se a brasa piscar duas vezes, sou eu mexendo."]},
	{"nome": "Trevo", "cor": "#2e7a5a", "chapeu": "#3a5ac0", "pele": "#b8d8a0", "falas": ["Sorte é olhar duas vezes para o mesmo lugar.", "Perdi três dados. Achei quatro.", "Garrafa boa tem rolha frouxa."]},
	{"nome": "Musga", "cor": "#a85a2e", "chapeu": "#5aa04a", "pele": "#e0c8a0", "falas": ["O chão aqui respira. Encosta o ouvido.", "De noite os chapéus acendem para a gente achar a cama.", "Aquele com pernas é meu primo. Estourado, coitado."]}]
const SORTE_QUEDA := 1.15
const SORTE_BRINDE := 0.12
const SORTE_DESVIO := 0.05
const SORTE_FORJA := 0.07
const PERTO_DA_FORJA := 24.0

var qual := 0
var casa := Vector3.ZERO
var modelo: ModeloCC0
var raio := 0.35
var _dir := Vector3.FORWARD
var _t := 0.0
var _anda := false
var _foge := 0.0
var _n := 0
var _some := 0.0
var _pulo := 0.0
var _i: Interagivel

## O corpo de um deles, na cor certa e com esta altura.
static func corpo(k: int, alto: float) -> ModeloCC0:
	var d: Dictionary = TODOS[k % TODOS.size()] if k < TODOS.size() else Jambo.COR; var c := Color(d.cor)
	var m := ModeloCC0.new(); m.vestir("duende", [d.pele, d.cor, "#4a3a34", "#3a2620", d.chapeu, c.lightened(0.45), "#fff4d8", "#1c0f26", "#ffffff", "#ffffff", d.get("barba", "#efe6d4")], alto); return m

static func soltar(k: int, p: Vector3) -> Duende:
	var d := Duende.new(); d.qual = k; d.casa = p; Jogo.mundo.add_child(d); d.position = p
	return d

func _ready() -> void:
	modelo = corpo(qual, 1.05); add_child(modelo)
	_i = Interagivel.criar(self, Vector3.ZERO, _rotulo, _usar, 2.3); _t = randf() * 3.0

func _quer_garrafa() -> bool: return Jogo.jogador.agachado and Jogo.qtd("frasco_vazio") > 0 and Duende.na_bolsa() < 0
func _rotulo() -> String:
	if _some > 0.0 or _foge > 0.0: return ""
	return ("Engarrafar %s" if _quer_garrafa() else "Falar com %s") % TODOS[qual].nome

func _usar() -> void:
	if _quer_garrafa(): engarrafar(); return
	var f: Array = TODOS[qual].falas; var t: String = f[_n % f.size()]
	if _n % (f.size() + 1) == f.size(): t = "Quer me levar? Chega agachado e traz um frasco vazio. Eu gosto de viajar."
	_n += 1
	_virar(Jogo.jogador.global_position); _anda = false; _t = 3.0; _pulo = 0.35
	Efeitos.fala(self, t, 1.35, 3.2, Color("#dfffc0")); Som.em("duende_ri", global_position, 1.0 + 0.08 * qual)
	Caderno.anotar("gente", "duendes", "No campo de cogumelos moram duendes. Falam por enigma, riem de quem corre e gostam de garrafa com rolha frouxa.")

func engarrafar() -> void:
	if not Jogo.tirar("frasco_vazio"): return
	Jogo.dar_consumivel("duende", qual + 1)
	Som.tocar("rolha"); Som.tocar("garrafa"); Som.tocar("duende_ri", 1.2, 0.7)
	Efeitos.clarao(global_position + Vector3.UP * 0.5, Color("#c8ff8a"), 2.2, 0.4); Efeitos.estouro(global_position + Vector3.UP * 0.5, Color("#dfffb0"), 16, 2.4, 0.05, -1.0)
	Jogo.avisar("%s entrou na garrafa. Enquanto ele viaja com você, a sorte ajuda um pouco." % TODOS[qual].nome, Color("#c8ff8a"))
	Caderno.anotar("bicho", "duende", "Duende engarrafado, na bolsa ou ao lado da forja: um pouco mais de queda, de desvio e de raridade no martelo. Um por vez.")
	queue_free()

func _virar(p: Vector3) -> void:
	var d := (p - global_position) * Vector3(1, 0, 1)
	if d.length() > 0.1: _dir = d.normalized()

func _process(delta: float) -> void:
	var j: Jogador = Jogo.jogador
	if not is_instance_valid(j): return
	var dj := (global_position - j.global_position) * Vector3(1, 0, 1); var dist := dj.length()
	visible = dist < Ajustes.vista(46.0)
	if not visible: return
	delta = minf(delta, 0.1); _t -= delta; _foge = maxf(0.0, _foge - delta); _pulo = maxf(0.0, _pulo - delta)
	if dist < 3.2 and j.velocity.length() > 5.0 and _foge <= 0.0: _foge = 1.6; _dir = dj.normalized().rotated(Vector3.UP, randf_range(-0.6, 0.6)); Som.em("duende_ri", global_position, 1.2)
	if _t <= 0.0:
		_t = randf_range(1.4, 4.0); _anda = randf() < 0.55
		var volta := casa - global_position
		_dir = Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) if volta.length() < 5.0 else volta.normalized()
	var v := 3.6 if _foge > 0.0 else 0.9 if _anda else 0.0
	if v > 0.0:
		var p := global_position + _dir * v * delta
		if not Jogo.mundo.alaga(p) and p.distance_to(casa) < 13.0: global_position = p
		else: _dir = (casa - global_position).normalized()
	elif dist < 5.0: _virar(j.global_position)
	global_position.y = Jogo.mundo.altura(global_position.x, global_position.z) + sin(PI * clampf(_pulo / 0.35, 0.0, 1.0)) * 0.22
	rotation.y = lerp_angle(rotation.y, atan2(-_dir.x, -_dir.z), 1.0 - exp(-9.0 * delta))
	modelo.animar("rir" if _pulo > 0.0 or _foge > 1.2 else "parado", v, delta)

# ---------------------------------------------------------------- a sorte dele
## Que duende vai na bolsa: índice, ou -1.
static func na_bolsa() -> int:
	for k: String in Jogo.d.consumiveis: if k.begins_with("duende:") and int(Jogo.d.consumiveis[k]) > 0: return clampi(int(k.get_slice(":", 1)) - 1, 0, TODOS.size() - 1)
	return -1
## Já mora em algum lugar do jogador: não aparece solto no campo.
static func preso(k: int) -> bool: return k == na_bolsa() or k == na_forja() or Jogo.d.itens.any(func(i: Dictionary) -> bool: return ArmaViva.duende(i) == k)
static func na_forja() -> int: return int(Jogo.d.marcas.get("duende_forja", 0)) - 1
static func perto_da_forja() -> bool:
	if Ambiente.na_forja: return true
	if not is_instance_valid(Jogo.mundo) or not is_instance_valid(Jogo.jogador) or Jogo.mundo.id != "gaia": return false
	var p: Vector3 = Jogo.mundo.daqui(Jogo.jogador.global_position); return Vector2(p.x, p.z).length() < PERTO_DA_FORJA
static func ativo() -> bool: return na_bolsa() >= 0 or ArmaViva.duende(Jogo.equipado("arma")) >= 0 or na_forja() >= 0 and perto_da_forja()

## Usar a garrafa: perto da forja ela vai para o toco ao lado da porta; longe, ele só conversa de dentro.
static func usar() -> void:
	var k := na_bolsa()
	if k < 0: return
	if perto_da_forja() and na_forja() < 0:
		Jogo.d.consumiveis.erase("duende:%d" % (k + 1)); Jogo.d.marcas["duende_forja"] = k + 1
		GarrafaDeDuende.erguer(); Som.tocar("garrafa"); Jogo.avisar("%s ficou no toco da forja. A sorte vale para quem trabalha aqui." % TODOS[k].nome, Color("#c8ff8a")); Jogo.salvar(); return
	Som.tocar("duende_ri"); Efeitos.fala(Jogo.jogador, "%s: \"%s\"" % [TODOS[k].nome, TODOS[k].falas.pick_random()], 2.4, 3.0, Color("#dfffc0"))
