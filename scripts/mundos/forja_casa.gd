class_name ForjaCasa
extends Node3D
## A forja do jogador em três tamanhos: barraco, oficina e grande forja. Cada obra comprada na bancada alarga o
## terreno, ergue o telhado, põe mais baús e traz para dentro o que ficava no sereno. Móveis em recursos/moveis.
## A frente fica sempre em z = 3: a casa cresce para os lados e para trás.

## Por nível: [meia largura, fundo, pé-direito, altura do telhado, baús]
const PLANTA := [[4.4, -3.7, 3.1, 2.35, 1], [5.7, -5.2, 3.3, 2.9, 2], [7.3, -6.6, 3.9, 3.5, 3]]
const NOMES := ["Barraco do ferreiro", "Oficina", "Grande forja"]
const FRENTE := 3.0
const Y := 0.1                 ## altura do piso
const MAD := "gaia_madeira_casa"
const PEDRA := "gaia_pedra_cinza-quente"
const FERRO := "comum_metal_ferro"

var _nivel := 0
var fundo := -3.7
var hx := 4.4
var luz: OmniLight3D
var _expostos: Node3D
var _secando: Node3D
var _t_cliente := 4.0
var _luz_t := 0.0
var _sombra: Malha
## Móvel miúdo que também barra: [onde, tamanho]. A varredura c_colisao19 do roteiro acusa o que faltar.
const AVULSOS := [
	[[Vector3(2.35, Y, -1.0), Vector3(0.42, 0.6, 0.42)], [Vector3(-0.95, Y, -3.1), Vector3(0.55, 0.8, 0.55)]],
	[[Vector3(0.05, Y, 1.05), Vector3(0.5, 1.0, 0.5)], [Vector3(1.4, Y, 1.7), Vector3(0.5, 1.0, 0.5)], [Vector3(3.0, Y, -2.7), Vector3(0.6, 0.7, 0.6)], [Vector3(3.3, Y, -3.45), Vector3(0.42, 0.6, 0.42)], [Vector3(5.1, Y, -2.15), Vector3(0.55, 0.8, 0.55)], [Vector3(4.25, Y, 0.95), Vector3(0.35, 1.7, 0.35)]],
	[[Vector3(1.6, Y, -0.45), Vector3(0.5, 1.0, 0.5)], [Vector3(2.6, Y, -0.45), Vector3(0.5, 1.0, 0.5)], [Vector3(1.6, Y, 1.08), Vector3(0.5, 1.0, 0.5)], [Vector3(2.6, Y, 1.08), Vector3(0.5, 1.0, 0.5)], [Vector3(0.95, Y, -4.6), Vector3(0.6, 0.7, 0.6)], [Vector3(3.0, Y, -4.75), Vector3(0.42, 0.6, 0.42)],
		[Vector3(-5.0, Y, 2.5), Vector3(0.6, 1.2, 0.6)], [Vector3(3.9, Y, 2.55), Vector3(0.6, 1.2, 0.6)], [Vector3(6.75, Y, 0.95), Vector3(0.35, 1.7, 0.35)]]]
var _brasa: StandardMaterial3D
var _tampas: Array[Node3D] = []

static func nivel() -> int: return 2 if Jogo.tem_upgrade("grande_forja") else 1 if Jogo.tem_upgrade("oficina") else 0
static func n_baus() -> int: return PLANTA[nivel()][4]
## Quanto a casa cresceu para cada lado: o que fica do lado de fora anda junto.
static func folga() -> float: return float(PLANTA[nivel()][0]) - 4.4
## Carpintaria: no barraco fica ao relento; depois entra e encosta na parede da esquerda. [lugar, giro]
static func mesa() -> Array:
	return [[Vector3(-6.7, 0, 3.4), 0.0], [Vector3(-4.75, Y + 0.25, 0.9), 90.0], [Vector3(-6.35, Y + 0.25, 0.7), 90.0]][nivel()]
static func fogo() -> Vector3: return [Vector3(-2.7, Y, -2.75), Vector3(-2.6, Y, -4.15), Vector3(-2.0, Y, -5.45)][nivel()]
static func bigorna() -> Vector3: return [Vector3(-0.8, Y, -0.9), Vector3(-0.7, Y, -1.9), Vector3(-0.2, Y, -2.6)][nivel()]
static func bancada() -> Vector3: return [Vector3(3.0, Y, -3.05), Vector3(3.3, Y, -4.5), Vector3(3.0, Y, -5.9)][nivel()]
## Lugar e giro de cada baú, todos de costas para uma parede.
static func baus() -> Array:
	return [[[Vector3(3.75, Y, 0.2), -90.0]], [[Vector3(5.05, Y, -1.0), -90.0], [Vector3(5.05, Y, 0.45), -90.0]], [[Vector3(6.6, Y, -2.7), -90.0], [Vector3(6.6, Y, -1.25), -90.0], [Vector3(6.6, Y, 0.2), -90.0]]][nivel()]
static func camas() -> Array:
	var r: Array = [[Vector3(3.6, Y, 1.95), Vector3(-3.6, Y, 1.9)], [Vector3(4.95, Y, 2.05), Vector3(3.55, Y, 2.05)], [Vector3(6.45, Y, 2.0), Vector3(5.0, Y, 2.0)]][nivel()]
	return r if Jogo.tem_upgrade("quartos") else [r[0]]
static func encantamento() -> Vector3: return [Vector3(-6.6, -0.2, -3.6), Vector3(-7.9, -0.2, -3.9), Vector3(-5.7, Y - 0.06, -4.9)][nivel()]
static func caldeirao() -> Vector3: return [Vector3(6.6, -0.3, -3.0), Vector3(7.9, -0.3, -3.2), Vector3(5.6, Y, -5.0)][nivel()]

func _ready() -> void:
	Jogo.upgrades_mudaram.connect(refazer)
	Jogo.vitrine_mudou.connect(_por_expostos)
	Jogo.forja_mudou.connect(_por_placa)
	refazer()

func refazer() -> void:
	Jogo.mundo.ambiente.esquecer(self)
	for f in get_children():
		f.remove_from_group("interagivel")
		f.queue_free()
	_tampas.clear()
	var antes := _nivel if luz else -1
	_nivel = nivel(); hx = PLANTA[_nivel][0]; fundo = PLANTA[_nivel][1]
	_predio()
	_estacoes()
	_por_expostos()
	_por_secando()
	_por_placa()
	_limpar_piso.call_deferred()
	if antes >= 0 and antes != _nivel: _inaugurar()

func _limpar_piso() -> void:
	if not is_inside_tree() or not Jogo.mundo.chao: return
	var c := to_global(Vector3(0, 0, (fundo + FRENTE) * 0.5))
	Jogo.mundo.chao.piso(Vector4(c.x, c.z, hx + 0.45, (FRENTE - fundo) * 0.5 + 0.45))

## A obra acabou: poeira, clarão e ninguém preso dentro da parede nova.
func _inaugurar() -> void:
	for x: float in [-hx, 0.0, hx]: Efeitos.estouro(to_global(Vector3(x, 1.2, FRENTE)), Color("#d8c8a8"), 16, 5.0, 0.16)
	Efeitos.clarao(to_global(Vector3(0, 2.4, 1.0)), Color("#ffd98a"), 3.0, 0.5)
	if is_instance_valid(Jogo.jogador):
		var p := to_local(Jogo.jogador.global_position)
		if absf(p.x) < hx + 2.5 and p.z < 4.5 and p.z > fundo - 1.5: Jogo.jogador.global_position = to_global(Vector3(0.9, Y + 0.05, 1.4))

func _predio() -> void:
	_sombra = Malha.new()
	var o := Obra.new(); o.oco = true
	var m := o.m; var d := o.d
	var i := Malha.new(); i.varia = 0.02          # móveis: malha à parte, com sombra, que some de longe
	o.viga = [Color("#7a5236"), Color("#6b4630"), Color("#5a3a2a")][_nivel]
	var mad := o.viga
	var clara := Color("#a87448")
	var pedra := Color("#a89d90")
	var ferro := Color("#666b78") if Jogo.tem_upgrade("bigorna") else Color("#585c68")
	var y := Y; var h: float = PLANTA[_nivel][2]; var alt: float = PLANTA[_nivel][3]
	var zc := (fundo + FRENTE) * 0.5; var prof := FRENTE - fundo; var topo := y + h + 0.1
	# Piso: laje de pedra com borda; chão batido no barraco, tábua corrida em volta do tapete na grande forja.
	m.tex(PEDRA, 0.35)
	Obra.bloco(m, Vector3(0, -0.5, zc), Vector3(hx * 2 + 0.8, 0.6, prof + 0.8), pedra, 0.08)
	if _nivel == 0: m.tex("gaia_chao_terra-batida", 0.35).em(Vector3(0, 0.103, -0.1)).caixa(Vector3(8.2, 0.012, 6.0), Color("#a9835a"))
	if _nivel == 2:
		Obra.bloco(m, Vector3(0, -0.42, FRENTE + 0.75), Vector3(4.2, 0.4, 0.8), pedra.lightened(0.06), 0.06)
	# Esteios com sapata de pedra e mão-francesa; mais um par no meio do vão quando a casa alarga.
	var cols: Array = [-hx, hx] if _nivel == 0 else [-hx, -hx * 0.42, hx * 0.42, hx]
	for x: float in cols:
		for z: float in [fundo, FRENTE]:
			var gr := 0.30 + 0.05 * _nivel
			m.tex(PEDRA, 0.4)
			Obra.bloco(m, Vector3(x, y, z), Vector3(gr + 0.22, 0.34 + 0.2 * _nivel, gr + 0.22), pedra.lightened(0.08), 0.06)
			m.tex(MAD, 0.8)
			Obra.bloco(m, Vector3(x, y + 0.34, z), Vector3(gr, h - 0.34, gr), mad, 0.045)
			for s: float in [-1.0, 1.0]:
				if absf(x + s * 0.75) < hx: Obra.viga_de(m, Vector3(x, y + h - 0.85, z), Vector3(x + s * 0.75, y + h - 0.1, z), 0.16, mad)
			if absf(x) == hx: Obra.viga_de(m, Vector3(x, y + h - 0.85, z), Vector3(x, y + h - 0.1, z + (0.75 if z < 0 else -0.75)), 0.16, mad)
	m.tex(MAD, 0.8)
	for z: float in [fundo, FRENTE]: m.em(Vector3(0, y + h - 0.02, z)).caixa(Vector3(hx * 2 + 0.5, 0.26, 0.28), mad)
	for x: float in [-hx, hx]: m.em(Vector3(x, y + h - 0.02, zc)).caixa(Vector3(0.28, 0.26, prof + 0.4), mad)
	# Empenas de tábua e tesouras no vão.
	for x: float in [-hx + 0.04, hx - 0.04]:
		m.em(Vector3.ZERO).tex(MAD, 0.7)
		var a := Vector3(x, topo, fundo - 0.15); var b := Vector3(x, topo, FRENTE + 0.15); var c := Vector3(x, topo + alt, zc)
		for q: float in [-1.0, 1.0]: m.tri(a, b, c, clara.darkened(0.12), Vector3(x + q, topo + 0.8, zc))
	for x: float in ([0.0] if _nivel == 0 else [-hx * 0.42, hx * 0.42]):
		m.tex(MAD, 0.8)
		Obra.viga_de(m, Vector3(x, topo - 0.05, fundo), Vector3(x, topo - 0.05, FRENTE), 0.22, mad)
		Obra.viga_de(m, Vector3(x, topo, zc), Vector3(x, topo + alt - 0.1, zc), 0.18, mad)
		for z: float in [-1.0, 1.0]: Obra.viga_de(m, Vector3(x, topo, zc + prof * 0.27 * z), Vector3(x, topo + alt * 0.6, zc + prof * 0.14 * z), 0.14, mad)
	o.em(Vector3(0, 0, zc))
	if _nivel == 0:      # telhado de tábua remendada
		o.duas_aguas(hx * 2 + 0.1, prof + 0.3, topo, alt, MAD, Color("#8a6a48"), Color("#5a3e2a"), 0.5, 0.55, Color("#6e5238"))
	else:
		o.duas_aguas(hx * 2 + 0.1, prof + 0.3, topo, alt, "gaia_telhado_telha-barro", [Color.WHITE, Color("#c9583c"), Color("#c24a30")][_nivel], Obra.cor("#7a2a1e"), 0.5, 0.55, Obra.cor("#c2553a") if _nivel < 2 else Obra.cor("#d8a030"))
	o.em()
	if _nivel == 0:      # remendos pregados tortos: chapa, tábua clara, pano
		var incl := rad_to_deg(atan2(alt, (prof + 0.3) * 0.5))
		for q: Array in [[-2.6, 1.9, 1.3, 0.8, 7, "#a8804e"], [1.8, 2.6, 1.0, 1.1, -11, "#7d828c"], [3.4, 1.2, 0.9, 0.7, 5, "#b08a5a"], [-0.4, 1.0, 1.1, 0.6, -4, "#9a4a34"]]:
			var zz: float = q[1]; var yy: float = topo + alt * (1.0 - zz / ((prof + 0.3) * 0.5)) + 0.235
			d.tex(MAD if q[5] != "#7d828c" else FERRO, 0.8).em(Vector3(q[0], yy, zc + zz), Vector3(incl, 0, 0)); d.t = d.t * Transform3D(Basis(Vector3.UP, deg_to_rad(q[4])), Vector3.ZERO); d.caixa(Vector3(q[2], 0.04, q[3]), Obra.cor(q[5]))
	if _nivel == 2: _portal(o, topo, mad, clara, pedra)
	# Paredes do fundo e dos lados.
	if _nivel == 0:
		m.tex(MAD, 0.7)
		for k in 14: m.em(Vector3(-3.92 + k * 0.603, y + 1.42, fundo - 0.02)).caixa(Vector3(0.61, 2.84, 0.11 + 0.02 * (k % 2)), clara.darkened(0.06 * (k % 3)))
		for yy: float in [0.75, 2.2]: m.em(Vector3(0, y + yy, fundo + 0.06)).caixa(Vector3(8.5, 0.16, 0.1), mad)
	else:
		m.tex(PEDRA, 0.4)
		Obra.bloco(m, Vector3(0, y, fundo), Vector3(hx * 2 - 0.3, 1.2, 0.3), pedra, 0.05)
		var meio := FRENTE - 0.6 if _nivel == 2 else 0.6
		for x: float in [-hx, hx]: Obra.bloco(m, Vector3(x, y, (fundo + meio) * 0.5), Vector3(0.3, 0.95, meio - fundo - 0.3), pedra, 0.05)
		m.tex("gaia_parede_reboco-creme", 0.3).em(Vector3(0, y + (1.2 + h) * 0.5 - 0.07, fundo)).caixa(Vector3(hx * 2 - 0.3, h - 1.3, 0.2), Casas.CREME)
		m.tex(MAD, 0.8).em(Vector3(0, y + 1.24, fundo + 0.02)).caixa(Vector3(hx * 2 - 0.2, 0.14, 0.38), mad)
		for x: float in cols: Obra.bloco(m, Vector3(x * 0.98, y + 1.3, fundo + 0.05), Vector3(0.2, h - 1.4, 0.24), mad, 0.03)
		for x: float in [-hx, hx]:
			m.em(Vector3(x, y + 1.0, (fundo + meio) * 0.5)).caixa(Vector3(0.38, 0.12, meio - fundo - 0.2), mad)
			# O canto do fundo é fechado até em cima; o resto fica aberto para a luz e a câmera.
			m.tex("gaia_parede_reboco-creme", 0.3).em(Vector3(x, y + (1.05 + h) * 0.5 - 0.05, fundo + 1.05)).caixa(Vector3(0.18, h - 1.15, 1.9), Casas.CREME)
			m.tex(MAD, 0.8); Obra.bloco(m, Vector3(x, y + 1.05, fundo + 2.05), Vector3(0.24, h - 1.15, 0.2), mad, 0.03)
	if _nivel >= 2:
		for x: float in [-hx * 0.72, hx * 0.72]:
			d.em(Vector3.ZERO).tex()
			var q := func(a: float, b: float) -> Vector3: return Vector3(x + a, b + h - 3.1, FRENTE + 0.2)
			d.pano2(q.call(-0.4, 3.0), q.call(0.4, 3.0), q.call(0.4, 1.95), q.call(-0.4, 1.95), Obra.cor("#a83024"))
			d.pano2(q.call(-0.4, 1.95), q.call(0.4, 1.95), q.call(0.02, 1.65), q.call(-0.02, 1.65), Obra.cor("#a83024"))
			d.em(q.call(0.0, 2.42) + Vector3(0, 0, 0.02), Vector3(0, 0, 45)).caixa(Vector3(0.34, 0.34, 0.03), Obra.cor("#e8b83c"))
	for x: float in cols: o.lampiao(Vector3(x, 2.15, FRENTE + 0.15 + 0.02 * _nivel))
	_fornalha(o, pedra, ferro, topo + alt + 1.2)
	_fole(o, mad, clara)
	_bigorna(o, ferro)
	_moveis(o, i, mad, clara, ferro)
	var me := mesa(); m.base = Transform3D(Basis(Vector3.UP, deg_to_rad(me[1])), me[0]); d.base = m.base
	_mesa_de_madeira(o, Vector3.ZERO, mad, clara, ferro); o.em()
	# Secador de couro.
	var fx := -6.6 - folga()
	m.tex(MAD, 0.75)
	for x: float in [fx - 0.85, fx + 0.85]:
		for z: float in [-0.35, 0.35]: Obra.viga_de(m, Vector3(x, -0.3, -0.6 + z), Vector3(x, 2.05, -0.6), 0.1, mad)
		m.em(Vector3(x, 0.7, -0.6)).caixa(Vector3(0.08, 0.08, 0.5), mad)
	for yy: float in [0.72, 1.98]: m.em(Vector3(fx, yy, -0.6)).caixa(Vector3(2.1, 0.09, 0.09), clara)
	# Vitrine: balcão com toldo.
	var lv := 3.0 if Jogo.tem_upgrade("vitrine") else 2.0
	var vx := folga()
	m.tex(MAD, 0.75)
	Obra.bloco(m, Vector3(7.0 + vx, -0.3, 1.0), Vector3(0.9, 1.3, lv), clara, 0.04)
	for z: float in [-1.0, 1.0]: Obra.bloco(m, Vector3(7.45 + vx, -0.3, 1.0 + z * (lv * 0.5 - 0.08)), Vector3(0.12, 1.3, 0.16), mad, 0.02)
	if lv < 3: Obra.bloco(m, Vector3(7.0 + vx, 1.0, 1.0), Vector3(1.12, 0.09, lv + 0.2), clara.lightened(0.12), 0.03)
	else:
		m.tex("comum_metal_latao", 0.5)
		Obra.bloco(m, Vector3(7.0 + vx, 1.0, 1.0), Vector3(1.12, 0.09, lv + 0.2), Color("#c9983c"), 0.03)
		m.tex(MAD, 0.75)
	for z: float in [1.0 - lv * 0.5 - 0.06, 1.0 + lv * 0.5 + 0.06]:
		Obra.bloco(m, Vector3(6.5 + vx, -0.3, z), Vector3(0.11, 2.95, 0.11), mad, 0.02)
		Obra.viga_de(m, Vector3(6.5 + vx, 1.8, z), Vector3(7.5 + vx, 2.36, z), 0.08, mad)
	o.toldo(Vector3(6.42 + vx, 2.68, 1.0), 90.0, lv + 0.5, 1.45, 0.42, Obra.cor("#c0392b"), Obra.cor(Casas.MARFIM))
	if Jogo.tem_upgrade("encantamento"):
		m.base = Transform3D(Basis.IDENTITY, encantamento())
		m.tex(PEDRA, 0.4).em(Vector3.ZERO).cilindro(1.15, 1.05, 0.36 if _nivel < 2 else 0.14, 12, Color("#9aa0b0"))
		if _nivel == 2: m.base.origin.y -= 0.22
		m.tex().em(Vector3(0, 0.36, 0)).cilindro(0.24, 0.3, 0.62, 8, Obra.cor("#6a5a9a"))
		m.em(Vector3(0, 0.98, 0)).cilindro(0.3, 0.52, 0.16, 8, Obra.cor("#7a6ab0"), Obra.cor("#c9d2dc"))
		m.brasa()
		for k in 6: m.em(Vector3(0, 1.15, 0) + Vector3(cos(k * TAU / 6), 0, sin(k * TAU / 6)) * 0.3).caixa(Vector3(0.07, 0.015, 0.07), Obra.cor("#9ae0ff"))
		for k in 4: m.em(Vector3(cos(k * PI / 2 + 0.785) * 0.9, 0.36, sin(k * PI / 2 + 0.785) * 0.9)).prisma([[0.0, 0.06, 0.06, 0.02], [0.32, 0.09, 0.09, 0.03], [0.52, 0.0, 0.0, 0.0]], Obra.cor("#7ad0ee"))
		m.base = Transform3D.IDENTITY
	if Jogo.tem_upgrade("laboratorio"):
		var c := caldeirao()
		Moveis.por(m, "caldeirao", c, 0.0, Vector3.ONE * 1.75)
		m.brasa().em(c + Vector3(0, 0.70, 0)).cilindro(0.33, 0.33, 0.015, 10, Obra.cor("#5fbf4a"))
		for k in 5: m.em(c + Vector3(cos(k * 1.26) * 0.2, 0.1, sin(k * 1.26) * 0.2)).bola(0.09, 5, 3, Obra.cor("#ff7a2a"))
		m.tex()
		var e := c + (Vector3(1.4, 0, -0.4) if _nivel < 2 else Vector3(0.4, 0, -1.25))
		Moveis.por(i, "estante", e, 0.0, Vector3(0.95, 1, 1), clara)
		for k in 9: Casas._pote(d, e + Vector3(-0.36 + (k % 3) * 0.34, [0.47, 0.90, 1.32][k / 3] + 0.0, 0.03), 0.085, [Obra.cor("#d84a4a"), Obra.cor("#5a7ae0"), Obra.cor("#8a4fc0"), Obra.cor("#e8b83c"), Obra.cor("#4aa860"), Obra.cor("#e07ab0")][k % 6])
	_por_baus()
	o.erguer(self)
	var mi := i.no(self); mi.visibility_range_end = 34.0; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Quem faz a sombra dos móveis são caixas invisíveis um pouco menores do que eles: custa quase nada.
	var so := _sombra.no(self); so.visibility_range_end = 34.0; so.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	_por_fogo()
	# Colisão: parede, estações e móveis.
	Estruturas.parede(self, Vector3(0, 1.5, fundo - 0.1), Vector3(hx * 2 + 0.6, 3, 0.3))
	var f := fogo(); var ef := _porte()
	Estruturas.parede(self, f + Vector3(0, 0.9, 0.05) * ef, Vector3(2.0, 2, 1.7) * ef)
	if _nivel == 2: Estruturas.parede(self, f + Vector3(0, 0.9, 1.35), Vector3(2.7, 2, 0.5))
	Estruturas.parede(self, bancada() + Vector3(0, 0.4, 0.05), Vector3(2.4, 1, 1.0))
	Estruturas.parede(self, bigorna() + Vector3(0, 0.4, 0), Vector3(0.9, 1, 0.5))
	Estruturas.parede(self, Vector3(7.0 + vx, 0.6, 1.0), Vector3(0.9, 1.2, lv))
	for x: float in cols: Estruturas.parede(self, Vector3(x, 1.5, FRENTE), Vector3(0.5, 3, 0.5))
	if _nivel > 0:
		var meio := FRENTE - 0.6 if _nivel == 2 else 0.6
		for x: float in [-hx, hx]: Estruturas.parede(self, Vector3(x, 0.8, (fundo + meio) * 0.5), Vector3(0.34, 1.7, meio - fundo))
	# Carpintaria: tampo, painel dos arcos, cavalete com a tora e as tábuas em pé, cada um com o seu corpo.
	var bm := Basis(Vector3.UP, deg_to_rad(me[1]))
	for q: Array in [[Vector3(0, 0.45, 0.04), Vector3(2.55, 1.05, 1.05)], [Vector3(0, 1.0, -0.62), Vector3(2.7, 2.4, 0.18)], [Vector3(2.35, 0.45, 0), Vector3(1.65, 1.15, 0.95)], [Vector3(-1.62, 0.7, -0.2), Vector3(0.35, 1.7, 0.75)], [Vector3(-0.92, 0.45, 0.72), Vector3(0.45, 1.05, 0.4)]]:
		Estruturas.parede(self, (me[0] as Vector3) + bm * (q[0] as Vector3), q[1], me[1])
	Estruturas.parede(self, fogo() + Vector3(-1.3, 0.6, 1.4) + Vector3(-0.35, 0, 0.1) * _nivel, Vector3(0.8, 1.3, 1.25), 28)      # fole
	Estruturas.parede(self, Vector3(-6.6 - folga(), 0.9, -0.6), Vector3(2.2, 2.3, 0.8))        # secador
	for q: Array in AVULSOS[_nivel]: Estruturas.parede(self, (q[0] as Vector3) + Vector3(0, (q[1] as Vector3).y * 0.5, 0), q[1])
	if Jogo.tem_upgrade("laboratorio"): Estruturas.parede(self, caldeirao() + Vector3(0, 0.5, 0), Vector3(0.95, 1.0, 0.95)); Estruturas.parede(self, caldeirao() + (Vector3(1.4, 0.85, -0.4) if _nivel < 2 else Vector3(0.4, 0.85, -1.25)), Vector3(1.05, 1.8, 0.5))
	if Jogo.tem_upgrade("encantamento"): Estruturas.parede(self, encantamento() + Vector3(0, 0.6, 0), Vector3(0.7, 1.2, 0.7))

## Placa entalhada com o nome da forja: em pé no beiral da frente; na grande forja, pendurada no pórtico.
## A cada nível de fama ganha um enfeite: cantoneira de ferro, moldura de latão, flâmulas, louro dourado.
var _placa: Node3D
func _por_placa() -> void:
	if is_instance_valid(_placa): _placa.free()
	_placa = Node3D.new(); _placa.name = "Placa"; add_child(_placa)
	var fama := FamaForja.nivel()
	var topo: float = Y + float(PLANTA[_nivel][2]) + 0.1; var p: float = float(PLANTA[_nivel][3]) / ((FRENTE - fundo + 0.3) * 0.5)
	_placa.position = Vector3(0, topo - p * 0.55 + 0.82, FRENTE + 0.76) if _nivel < 2 else Vector3(0, topo - 0.62, FRENTE + 1.86)
	var l := Label3D.new()
	l.text = FamaForja.nome(); l.font = Tema.titulo(); l.font_size = 64; l.outline_size = 14; l.double_sided = false
	l.modulate = Color("#ffe6b0"); l.outline_modulate = Color("#2a150b"); l.position = Vector3(0.24, 0.0, 0.085)
	var larg := l.font.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.font_size).x
	l.pixel_size = minf(0.0099, 3.3 / maxf(larg, 1.0))
	var w := maxf(2.2, larg * l.pixel_size + 1.15); var h := 0.92
	_placa.add_child(l)
	var m := Malha.new(); m.varia = 0.03
	var clara := Color("#7a4c2c"); var ferro := Color("#4a4d58"); var latao := Color("#d8a63e")
	m.tex(MAD, 0.7)
	for i in 3: Obra.bloco(m, Vector3((0.05 if i == 1 else -0.03) * (1.0 if fama < 2 else 0.0), -h * 0.5 + i * h / 3.0, 0), Vector3(w, h / 3.0 - 0.012, 0.10), clara.darkened(0.05 * (i % 2)), 0.015, Vector3.ZERO)
	if _nivel < 2:
		for x: float in [-w * 0.36, w * 0.36]: Obra.viga_de(m, Vector3(x, -h * 0.5 - 0.45, -0.12), Vector3(x, h * 0.4, -0.06), 0.11, Color("#6b4630")); Obra.viga_de(m, Vector3(x, h * 0.2, -0.08), Vector3(x, 0.05, -0.95), 0.08, Color("#6b4630"))
	else:
		m.tex(FERRO, 0.7)
		for x: float in [-w * 0.36, w * 0.36]: m.em(Vector3(x, h * 0.5 + 0.10, 0)).caixa(Vector3(0.05, 0.24, 0.05), ferro)
	# Bigorna de ferro no canto.
	var bx := Vector3(-w * 0.5 + 0.44, -0.24, 0.07)
	m.tex()
	for q: Array in [[0.40, 0.09, 0.05], [0.17, 0.13, 0.15], [0.34, 0.13, 0.27]]: m.em(bx + Vector3(0, q[2], 0)).caixa(Vector3(q[0], q[1], 0.05), Obra.cor("#aeb4c2") if fama < 4 else Obra.cor("#e8b83c"))
	m.em(bx + Vector3(-0.17, 0.28, 0), Vector3(0, 0, 90)).cilindro(0.06, 0.0, 0.16, 6, Obra.cor("#aeb4c2") if fama < 4 else Obra.cor("#e8b83c"))
	if fama >= 1:
		m.tex(FERRO, 0.7)
		for x: float in [-1.0, 1.0]: for y: float in [-1.0, 1.0]:
			m.em(Vector3((w * 0.5 - 0.10) * x, (h * 0.5 - 0.03) * y, 0.02)).caixa(Vector3(0.24, 0.08, 0.13), ferro); m.em(Vector3((w * 0.5 - 0.02) * x, (h * 0.5 - 0.10) * y, 0.02)).caixa(Vector3(0.08, 0.22, 0.13), ferro)
	if fama >= 2:
		m.tex("comum_metal_latao", 0.5)
		for y: float in [-1.0, 1.0]: m.em(Vector3(0, (h * 0.5 + 0.02) * y, 0.03)).caixa(Vector3(w - 0.4, 0.055, 0.11), latao)
		for x: float in [-1.0, 1.0]: m.em(Vector3((w * 0.5 + 0.02) * x, 0, 0.03)).caixa(Vector3(0.055, h - 0.36, 0.11), latao)
	if fama >= 3:
		m.tex()
		for x: float in [-1.0, 1.0]:
			var c := Vector3(x * (w * 0.5 + 0.30), h * 0.5, 0.02)
			m.em(c + Vector3(0, 0.02, 0)).caixa(Vector3(0.46, 0.05, 0.05), latao)
			m.em(Vector3.ZERO)
			m.pano2(c + Vector3(-0.19, 0, 0), c + Vector3(0.19, 0, 0), c + Vector3(0.19, -0.70, 0), c + Vector3(-0.19, -0.70, 0), Obra.cor("#a83024"))
			m.pano2(c + Vector3(-0.19, -0.70, 0), c + Vector3(0.19, -0.70, 0), c + Vector3(0.02, -0.98, 0), c + Vector3(-0.02, -0.98, 0), Obra.cor("#a83024"))
			m.em(c + Vector3(0, -0.36, 0.02), Vector3(0, 0, 45)).caixa(Vector3(0.18, 0.18, 0.03), Obra.cor("#e8b83c"))
	if fama >= 4:
		m.tex()
		for x: float in [-1.0, 1.0]: for i in 7:
			var a := deg_to_rad(-80.0 + i * 24.0)
			m.em(Vector3(x * cos(a) * 0.34, h * 0.5 + 0.40 + sin(a) * 0.30, 0.04), Vector3(0, 0, x * (rad_to_deg(a) + 25.0) - (0.0 if x > 0 else 0.0)), Vector3(0.45, 1.0, 0.3)).bola(0.11, 6, 4, Obra.cor("#f0c850"))
		m.em(Vector3(0, h * 0.5 + 0.42, 0.05), Vector3(0, 0, 45)).caixa(Vector3(0.20, 0.20, 0.08), Obra.cor("#ffdf80"))
	m.no(_placa)
	Interagivel.criar(_placa, Vector3(hx * 0.5, 0, FRENTE + 1.35) - _placa.position, "Ver a placa da forja", func() -> void: Jogo.ui.abrir(TelaPlaca.new()), 1.0)

## Pórtico da grande forja: água menor de frente para a rua, com dois esteios e degrau.
func _portal(o: Obra, topo: float, mad: Color, clara: Color, pedra: Color) -> void:
	var m := o.m; var w := 4.4; var z1 := FRENTE + 1.6; var t0 := topo - 0.35
	for x: float in [-w * 0.5, w * 0.5]:
		m.tex(PEDRA, 0.4); Obra.bloco(m, Vector3(x, -0.4, z1), Vector3(0.6, 1.0, 0.6), pedra.lightened(0.08), 0.06)
		m.tex(MAD, 0.8); Obra.bloco(m, Vector3(x, 0.5, z1), Vector3(0.34, t0 - 0.6, 0.34), mad, 0.045)
		Obra.viga_de(m, Vector3(x, t0 - 0.05, FRENTE - 0.2), Vector3(x, t0 - 0.05, z1 + 0.3), 0.24, mad)
		Obra.viga_de(m, Vector3(x, t0 - 0.9, z1), Vector3(x - signf(x) * 0.75, t0 - 0.12, z1), 0.15, mad)
		Estruturas.parede(self, Vector3(x, 1.4, z1), Vector3(0.5, 3, 0.5))
	m.em(Vector3(0, t0 - 0.02, z1)).caixa(Vector3(w + 0.4, 0.26, 0.28), mad)
	# Fundo entra no telhado grande até encontrar a mesma altura.
	o.em(Vector3(0, 0, FRENTE - 0.2), 90.0)
	o.duas_aguas(4.0, w + 0.2, t0 + 0.08, 1.75, "gaia_telhado_telha-barro", Color("#c24a30"), Obra.cor("#7a2a1e"), 0.35, 0.40, Obra.cor("#d8a030"))
	o.em()
	m.em(Vector3.ZERO).tex(MAD, 0.7); m.tri(Vector3(-w * 0.5, t0 + 0.1, z1 + 0.02), Vector3(w * 0.5, t0 + 0.1, z1 + 0.02), Vector3(0, t0 + 1.78, z1 + 0.02), clara.darkened(0.08), Vector3(0, t0 + 0.7, z1 - 1.0))
	m.tex("comum_metal_latao", 0.5).em(Vector3(0, t0 + 0.85, z1 + 0.05), Vector3(90, 0, 0)).cilindro(0.34, 0.34, 0.05, 14, Color("#c9983c"))
	m.tex().em(Vector3(0, t0 + 0.80, z1 + 0.12)).caixa(Vector3(0.07, 0.34, 0.05), Obra.cor("#2e3038")); m.em(Vector3(0, t0 + 0.97, z1 + 0.12)).caixa(Vector3(0.30, 0.13, 0.06), Obra.cor("#2e3038"))

## Bigorna no toco.
func _bigorna(o: Obra, ferro: Color) -> void:
	var m := o.m; var b := bigorna()
	m.tex("gaia_arvore_tronco", 0.4).em(b).cilindro(0.40, 0.35, 0.5, 10, Color("#8a6040"), Obra.cor("#c99a62"))
	m.tex(FERRO, 0.7).em(b + Vector3(0, 0.32, 0)).cilindro(0.385, 0.38, 0.07, 10, ferro.darkened(0.2))
	m.em(b + Vector3(0, 0.5, 0)).prisma([[0.0, 0.29, 0.19, 0.03], [0.07, 0.29, 0.19, 0.03], [0.14, 0.17, 0.11, 0.03], [0.22, 0.17, 0.11, 0.03], [0.29, 0.34, 0.17, 0.03], [0.40, 0.36, 0.18, 0.02]], ferro)
	m.em(b + Vector3(-0.34, 0.83, 0), Vector3(0, 0, 84), Vector3(0.72, 1, 1.15)).cilindro(0.115, 0.012, 0.42, 8, ferro.lightened(0.08))
	if Jogo.tem_upgrade("bigorna"): m.em(b + Vector3(0.34, 0.83, 0), Vector3(0, 0, -84), Vector3(0.72, 1, 1.15)).cilindro(0.115, 0.012, 0.42, 8, ferro.lightened(0.08))
	else: m.em(b + Vector3(0.44, 0.83, 0)).caixa(Vector3(0.2, 0.12, 0.26), ferro)

## Tudo que se arrasta: cama, mesa, barril, estante, tapete. Só o que tem corpo barra o passo.
func _moveis(o: Obra, i: Malha, mad: Color, clara: Color, ferro: Color) -> void:
	var d := o.d; var b := bigorna(); var bc := bancada(); var ma := Color("#8f5f3a"); var esc := Color("#6e4630")
	var barra := func(p: Vector3, t: Vector3) -> void:
		Estruturas.parede(self, p + Vector3(0, t.y * 0.5, 0), t)
		_faz_sombra(p, t)
	# Têmpera ao lado da bigorna.
	var tp: Vector3 = b + Vector3(1.75, 0, -0.55)
	Moveis.por(i, "barril_agua", tp, 20.0, Vector3(1, 0.9, 1), ma); barra.call(tp, Vector3(0.85, 0.9, 0.85))
	# Bancada de trabalho e painel de ferramentas.
	Moveis.por(i, "bancada", bc, 0.0, Vector3(1.5, 0.98, 1.15), clara)
	o.m.tex(MAD, 0.75).em(bc + Vector3(0, 1.85, fundo - bc.z + 0.16)).caixa(Vector3(2.1, 0.62, 0.05), clara.darkened(0.1))
	for k in 4:   # martelo, tenaz, lima, serra
		var p := Vector3(bc.x - 0.75 + k * 0.5, 0, fundo + 0.22)
		d.tex(MAD, 0.6).em(p + Vector3(0, Y + 1.74, 0)).caixa(Vector3(0.05, 0.36, 0.05), clara.lightened(0.1))
		d.tex(FERRO, 0.6).em(p + Vector3(0, Y + 1.95, 0.01)).caixa([Vector3(0.24, 0.1, 0.1), Vector3(0.08, 0.22, 0.05), Vector3(0.05, 0.2, 0.05), Vector3(0.18, 0.16, 0.03)][k], ferro.lightened(0.15))
	if Jogo.tem_upgrade("bancada"):   # torno de bancada
		d.tex(FERRO, 0.6); var p := bc + Vector3(-0.85, 0.94, 0.2)
		Obra.bloco(d, p, Vector3(0.28, 0.16, 0.3), ferro, 0.03)
		for z: float in [0.13, 0.31]: d.em(p + Vector3(0, 0.24, z)).caixa(Vector3(0.36, 0.16, 0.09), ferro.lightened(0.12))
		d.em(p + Vector3(0, 0.12, 0.39), Vector3(90, 0, 0)).cilindro(0.03, 0.03, 0.2, 6, ferro.lightened(0.2))
	# Camas.
	var cm := camas()
	for k in cm.size():
		var nobre := _nivel == 2 and k == 0
		Moveis.por(i, "cama_nobre" if nobre else "cama", cm[k], -90.0, Vector3(1, 1, 0.92) if nobre else Vector3.ONE, esc if nobre else ma, [Color("#34507c"), Color("#7a3a30")][k])
		barra.call(cm[k], Vector3(1.1, 0.6, 2.0))
	match _nivel:
		0:      # pobre e apertado
			Moveis.por(i, "caixa", Vector3(3.85, Y, -1.15), 12.0, Vector3.ONE * 1.1, ma); barra.call(Vector3(3.85, Y, -1.15), Vector3(0.6, 0.6, 0.6))
			Moveis.por(i, "vela", Vector3(3.85, Y + 0.58, -1.15), 30.0, Vector3.ONE)
			Moveis.por(i, "saco", Vector3(-0.95, Y, -3.1), 40.0, Vector3.ONE, Color("#b09a70")); Moveis.por(i, "lenha", Vector3(-4.0, Y, 0.35), 90.0, Vector3(0.9, 0.8, 0.8), ma); barra.call(Vector3(-4.0, Y, 0.35), Vector3(0.8, 0.6, 0.9))
			Moveis.por(i, "banqueta", Vector3(2.35, Y, -1.0), 10.0); Moveis.por(i, "balde", Vector3(0.05, Y, -3.0), 60.0)
		1:
			var mz := Vector3(0.9, Y, 0.9)
			Moveis.por(i, "tapete_redondo", Vector3(3.6, Y, 0.1), 90.0, Vector3(0.95, 1, 0.95), ma, Color("#7a3a30"))
			Moveis.por(i, "mesa_redonda", mz, 15.0, Vector3.ONE, ma); barra.call(mz, Vector3(1.0, 0.8, 1.0))
			for k in 2: Moveis.por(i, "cadeira", mz + [Vector3(-0.85, 0, 0.15), Vector3(0.5, 0, 0.8)][k], [100.0, 215.0][k], Vector3.ONE, ma)
			_louca(d, mz + Vector3(0, 0.78, 0))
			Moveis.por(i, "estante", Vector3(1.05, Y, fundo + 0.42), 0.0, Vector3.ONE, ma); barra.call(Vector3(1.05, Y, fundo + 0.42), Vector3(1.1, 1.7, 0.4)); _tralha(d, Vector3(1.05, Y, fundo + 0.42))
			Moveis.por(i, "lenha", Vector3(-4.75, Y, fundo + 0.75), 0.0, Vector3.ONE, ma); barra.call(Vector3(-4.75, Y, fundo + 0.75), Vector3(1.0, 0.7, 0.9))
			Moveis.por(i, "armeiro", Vector3(5.2, Y, fundo + 1.6), -90.0, Vector3.ONE, ma); barra.call(Vector3(5.2, Y, fundo + 1.6), Vector3(0.45, 1.4, 1.2))
			Moveis.por(i, "saco", Vector3(5.1, Y, -2.15), 40.0, Vector3.ONE, Color("#b09a70")); Moveis.por(i, "caixa", Vector3(3.0, Y, -2.7), 20.0, Vector3.ONE, ma)
			Moveis.por(i, "cabideiro", Vector3(4.25, Y, 0.95), 0.0, Vector3.ONE, esc, Color("#3a5a48")); Moveis.por(i, "banqueta", Vector3(3.3, Y, -3.45), 10.0)
			Moveis.por(d, "quadro", Vector3(-0.35, 2.75, fundo + 0.13), 0.0, Vector3.ONE, esc)
		2:
			var mz := Vector3(2.1, Y, 0.3)
			Moveis.por(i, "tapete", Vector3(2.1, Y, 0.3), 90.0, Vector3(1.7, 1, 1.5), esc, Color("#7a3028"))
			Moveis.por(i, "mesa_longa", mz, 0.0, Vector3(1.05, 1, 1), esc); barra.call(mz, Vector3(2.0, 0.8, 0.9))
			for k in 4: Moveis.por(i, "cadeira", mz + Vector3(-0.5 + (k % 2) * 1.0, 0, -0.75 if k < 2 else 0.78), 0.0 if k < 2 else 180.0, Vector3.ONE, esc)
			_louca(d, mz + Vector3(0, 0.80, 0)); Moveis.por(d, "vela", mz + Vector3(0.55, 0.80, 0.1), 0.0, Vector3.ONE * 1.3)
			for k in 2:
				var p := Vector3(1.55 + 2.75 * k, Y, fundo + 0.42)
				if k == 0: p.x = 0.75
				Moveis.por(i, "armario" if k == 1 else "estante", p, 0.0, Vector3.ONE, esc); barra.call(p, Vector3(1.0, 1.7, 0.5))
				if k == 0: _tralha(d, p)
			Moveis.por(i, "armeiro", Vector3(6.85, Y, -4.2 + 0.3), -90.0, Vector3.ONE, esc); barra.call(Vector3(6.85, Y, -3.9), Vector3(0.45, 1.4, 1.2))
			Moveis.por(i, "lenha", Vector3(-4.0, Y, fundo + 0.75), 0.0, Vector3.ONE, ma); barra.call(Vector3(-4.0, Y, fundo + 0.75), Vector3(1.0, 0.7, 0.9))
			Moveis.por(i, "barril", Vector3(-6.7, Y, -2.45), 0.0, Vector3.ONE, ma); barra.call(Vector3(-6.7, Y, -2.45), Vector3(0.8, 1.0, 0.8))
			Moveis.por(i, "planta", Vector3(-5.0, Y, 2.5), 0.0, Vector3.ONE, ma); Moveis.por(i, "planta", Vector3(3.9, Y, 2.55), 70.0, Vector3.ONE, ma)
			Moveis.por(i, "cabideiro", Vector3(6.75, Y, 0.95), 0.0, Vector3.ONE, esc, Color("#3a5a48")); Moveis.por(i, "banqueta", Vector3(3.0, Y, -4.75), 10.0)
			Moveis.por(d, "quadro", Vector3(4.35, 3.0, fundo + 0.13), 0.0, Vector3.ONE * 1.2, esc); Moveis.por(i, "caixa", Vector3(0.95, Y, -4.6), 20.0, Vector3.ONE, ma)
			for x: float in [-3.0, 3.0]:       # braseiros na entrada
				Moveis.por(i, "braseiro", Vector3(x, 0.0, FRENTE + 1.35), 0.0, Vector3.ONE); o.luzes.append([Vector3(x, 1.3, FRENTE + 1.35), Color("#ff9a40"), 0.0, 1.2, 6.0, 1.0, 1.4])
				barra.call(Vector3(x, 0, FRENTE + 1.35), Vector3(0.6, 1.2, 0.6))

func _faz_sombra(p: Vector3, t: Vector3) -> void: _sombra.em(p + Vector3(0, t.y * 0.45, 0)).caixa(Vector3(t.x - 0.14, t.y * 0.8, t.z - 0.14), Color.BLACK)

func _louca(d: Malha, p: Vector3) -> void:
	Moveis.por(d, "pao", p + Vector3(-0.12, 0, 0.08), 30.0); Moveis.por(d, "queijo", p + Vector3(0.2, 0, -0.12), 80.0, Vector3.ONE * 0.8); Moveis.por(d, "caneca", p + Vector3(0.05, 0, 0.27), 140.0); Moveis.por(d, "caneca", p + Vector3(-0.3, 0, -0.14), 20.0)

func _tralha(d: Malha, p: Vector3) -> void:
	Moveis.por(d, "livros", p + Vector3(-0.28, 0.90, 0.02), 10.0); Moveis.por(d, "livros", p + Vector3(0.25, 1.32, 0.02), 100.0); Moveis.por(d, "cesto", p + Vector3(0.25, 0.47, 0.0), 0.0, Vector3.ONE * 0.55, Color("#b08a50"))
	Moveis.por(d, "lanterna", p + Vector3(-0.3, 1.32, 0.04), 0.0); Moveis.por(d, "moedas", p + Vector3(0.1, 0.90, 0.06), 0.0, Vector3.ONE * 2.2); Moveis.por(d, "corda", p + Vector3(-0.25, 0.47, 0.0), 90.0, Vector3.ONE * 0.7)

## Baús: o corpo é um só desenho; cada tampa gira na dobradiça de trás.
const BAU := 1.35
func _por_baus() -> void:
	var m := Malha.new(); var lst := baus()
	for q: Array in lst:
		Moveis.por(m, "bau", q[0], q[1], Vector3.ONE * BAU, Color("#96643c")); Estruturas.parede(self, (q[0] as Vector3) + Vector3(0, 0.35, 0), Vector3(0.72, 0.7, 1.15)); _faz_sombra(q[0], Vector3(0.72, 0.7, 1.15))
	m.no(self).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for q: Array in lst:
		var g := MeshInstance3D.new(); g.mesh = Moveis.solto("bau_tampa", Vector3.ONE * BAU, Color("#96643c"))
		var bs := Basis(Vector3.UP, deg_to_rad(q[1])); g.transform = Transform3D(bs, (q[0] as Vector3) + bs * (Vector3(0, 0.335, -0.235) * BAU)); g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(g); _tampas.append(g)

func mexer_tampa(i: int, aberta: bool) -> void:
	if i >= _tampas.size() or not is_instance_valid(_tampas[i]): return
	var g := _tampas[i]; var b := Basis(Vector3.UP, deg_to_rad(baus()[i][1]))
	var t := g.create_tween().set_trans(Tween.TRANS_BACK if aberta else Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT); t.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	t.tween_method(func(a: float) -> void: g.basis = b * Basis(Vector3.RIGHT, deg_to_rad(a)), rad_to_deg((b.inverse() * g.basis).get_euler().x), -105.0 if aberta else 0.0, 0.45 if aberta else 0.25)

func _porte() -> float: return [1.0, 1.12, 1.35][_nivel]

func _por_fogo() -> void:
	var f := fogo(); var e := _porte()
	var brasa := MeshInstance3D.new()
	var boca := QuadMesh.new()
	boca.size = Vector2(1.0, 0.9) * e
	brasa.mesh = boca
	brasa.position = f + Vector3(0, 0.9, 0.2) * e
	brasa.material_override = Malha.brilhante(Color.WHITE).duplicate()
	brasa.material_override.albedo_texture = load("res://recursos/texturas/gaia/gaia_forja_fogo_01.png")
	brasa.material_override.uv1_scale = Vector3(1.1, 0.8, 1)
	_brasa = brasa.material_override
	add_child(brasa)
	luz = OmniLight3D.new()
	luz.light_color = Color("#ff9a4a")
	luz.light_energy = 2.0
	luz.omni_range = 8.5 + 1.5 * _nivel
	luz.position = f + Vector3(0.2, 1.1, 1.55) * e
	add_child(luz)
	var fg := Efeitos.rastro_continuo(Color("#ffb040"), 10, 0.6, 1.4, 0.13)
	fg.position = f + Vector3(0, 0.65, 0.65) * e
	add_child(fg)
	Jogo.mundo.ambiente.acender(self, f + Vector3(0, 0.9, 0.55) * e, Color("#ff8a3a"), 0.0, 0.0, 1.0, 1.0, 2.6 * e)
	var topo: float = Y + float(PLANTA[_nivel][2]) + float(PLANTA[_nivel][3]) + 1.4
	Obra.fumaca(self, Vector3(f.x, topo, f.z - 0.3 * e), Color("#b4aca4"))

## Fornalha de pedra com a boca aberta: brasa, labareda, coifa e chaminé larga.
func _fornalha(o: Obra, pedra: Color, ferro: Color, topo: float) -> void:
	var m := o.m; var e := _porte(); var c := Vector3.ZERO
	m.base = Transform3D(Basis.from_scale(Vector3.ONE * e), fogo())
	var cano := (topo - Y) / e - 2.55
	var tij := Color("#a8644e") if Jogo.tem_upgrade("fornalha") else pedra.darkened(0.06)
	m.tex("gaia_forja_fornalha-pedra", 0.6)
	Obra.bloco(m, c, Vector3(2.2, 0.55, 1.75), tij, 0.06)
	for s: float in [-1.0, 1.0]: Obra.bloco(m, c + Vector3(0.8 * s, 0.55, 0.0), Vector3(0.6, 0.95, 1.7), tij, 0.05)
	Obra.bloco(m, c + Vector3(0, 0.55, -0.6), Vector3(1.2, 0.95, 0.5), tij.darkened(0.5), 0.02)
	Obra.bloco(m, c + Vector3(0, 1.5, 0), Vector3(2.2, 0.32, 1.75), tij, 0.05)
	m.em(c + Vector3(0, 1.82, -0.05)).prisma([[0.0, 1.05, 0.82, 0.05], [0.75, 0.58, 0.52, 0.05]], tij.darkened(0.04))
	Obra.bloco(m, c + Vector3(0, 2.55, -0.25), Vector3(1.12, cano, 0.95), tij, 0.05)
	m.tex("gaia_pedra_cinza-quente", 0.4)
	Obra.bloco(m, c + Vector3(0, 2.45 + cano, -0.25), Vector3(1.4, 0.2, 1.22), pedra.lightened(0.1), 0.06)
	Obra.bloco(m, c + Vector3(0, 2.65 + cano, -0.25), Vector3(0.9, 0.24, 0.72), pedra, 0.05)
	m.tex().em(c + Vector3(0, 2.90 + cano, -0.25)).caixa(Vector3(0.62, 0.01, 0.46), Obra.cor("#1a1412"))
	# Arco de aduelas em volta da boca.
	m.tex("gaia_pedra_cinza-quente", 0.5)
	for i in 7:
		var a := PI * (i + 0.5) / 7.0
		m.em(c + Vector3(cos(a) * 0.6, 1.02 + sin(a) * 0.42, 0.88), Vector3(0, 0, rad_to_deg(a) - 90)).caixa(Vector3(0.27, 0.24, 0.16), pedra.lightened(0.14 if i != 3 else 0.28))
	for s: float in [-1.0, 1.0]: Obra.bloco(m, c + Vector3(0.61 * s, 0.55, 0.88), Vector3(0.24, 0.46, 0.16), pedra.lightened(0.12), 0.02)
	Obra.bloco(m, c + Vector3(0, 0.46, 0.95), Vector3(1.6, 0.12, 0.36), pedra.lightened(0.16), 0.03)
	# Leito de carvão aceso e labaredas.
	m.tex()
	for i in 9: m.em(c + Vector3(-0.4 + (i % 5) * 0.2, 0.6, 0.55 - (i / 5) * 0.28), Vector3(0, i * 47, 0)).bola(0.13, 5, 3, Obra.cor("#2a1c18"))
	m.brasa()
	for i in 8: m.em(c + Vector3(-0.35 + (i % 4) * 0.23, 0.66, 0.46 - (i / 4) * 0.28), Vector3(0, i * 31, 0)).bola(0.1, 5, 3, Obra.cor(["#ff6a1c", "#ff9a2c", "#ffc24a"][i % 3]))
	for i in 5: m.em(c + Vector3((i - 2) * 0.19, 0.66, 0.16 + 0.1 * (i % 2)), Vector3(0, i * 20, (i - 2) * -7)).prisma([[0.0, 0.07, 0.05, 0.02], [0.14, 0.10, 0.07, 0.03], [0.42 - absf(i - 2) * 0.08, 0.0, 0.0, 0.0]], Obra.cor(["#ff8a24", "#ffb838", "#ffe07a", "#ffb838", "#ff8a24"][i]))
	if Jogo.tem_upgrade("fornalha"):
		m.tex("comum_metal_latao", 0.6)
		for yy: float in [1.56, 2.6]: Obra.bloco(m, c + Vector3(0, yy, 0.0 if yy < 2 else -0.25), Vector3(2.26, 0.1, 1.81) if yy < 2 else Vector3(1.2, 0.1, 1.03), Color("#c9983c"), 0.05)
	else:
		m.tex("comum_metal_ferro", 0.6)
		Obra.bloco(m, c + Vector3(0, 2.6, -0.25), Vector3(1.18, 0.09, 1.01), ferro, 0.05)
	m.base = Transform3D.IDENTITY

## Fole de couro em sanfona, com bico para a fornalha e alavanca.
func _fole(o: Obra, mad: Color, clara: Color) -> void:
	var m := o.m
	m.base = Transform3D(Basis(Vector3.UP, deg_to_rad(28)), fogo() + Vector3(-1.3, 0, 1.4) + Vector3(-0.35, 0, 0.1) * _nivel)
	m.tex("gaia_madeira_casa", 0.75)
	for x: float in [-0.3, 0.3]: Obra.bloco(m, Vector3(x, 0, 0.1), Vector3(0.1, 0.55, 0.6), mad, 0.02)
	m.em(Vector3(0, 0.55, 0)).prisma([[0.0, 0.36, 0.55, 0.2], [0.07, 0.36, 0.55, 0.2]], clara)
	m.tex("comum_couro_marrom", 0.4)
	for i in 4: m.em(Vector3(0, 0.62 + i * 0.09, 0), Vector3(i * 1.5, 0, 0)).prisma([[0.0, 0.27, 0.45, 0.17], [0.045, 0.34, 0.53, 0.2], [0.09, 0.27, 0.45, 0.17]], Color("#8a4a30"))
	m.tex("gaia_madeira_casa", 0.75).em(Vector3(0, 0.99, 0), Vector3(6, 0, 0)).prisma([[0.0, 0.36, 0.55, 0.2], [0.07, 0.36, 0.55, 0.2]], clara)
	m.em(Vector3(0, 1.1, 0.62), Vector3(6, 0, 0)).caixa(Vector3(0.09, 0.09, 0.7), mad)
	m.tex("comum_metal_ferro", 0.6).em(Vector3(0, 0.62, -0.5), Vector3(-90, 0, 0)).cilindro(0.09, 0.05, 0.4, 8, Color("#5a5e6a"))
	m.base = Transform3D.IDENTITY

## Carpintaria ao ar livre: cavalete com tora na serra, tampo grosso com torno, arcos pendurados e tábuas em pé.
func _mesa_de_madeira(o: Obra, c: Vector3, mad: Color, clara: Color, ferro: Color) -> void:
	var m := o.m; var d := o.d
	const MAD := "gaia_madeira_casa"
	m.tex(MAD, 0.75)
	Obra.bloco(m, c + Vector3(0, 0.74, 0), Vector3(2.5, 0.16, 0.95), Color("#b8834e"), 0.03)
	for x: float in [-1.05, 1.05]:
		for z: float in [-0.34, 0.34]: Obra.bloco(m, c + Vector3(x, -0.25, z), Vector3(0.17, 1.0, 0.17), clara, 0.025)
	m.em(c + Vector3(0, 0.22, 0)).caixa(Vector3(2.1, 0.07, 0.62), mad)
	# Morsa de madeira com fuso, e a peça presa nela.
	Obra.bloco(m, c + Vector3(-0.92, 0.62, 0.56), Vector3(0.44, 0.27, 0.10), clara.lightened(0.12), 0.02)
	m.tex("comum_metal_ferro", 0.6).em(c + Vector3(-0.92, 0.70, 0.70), Vector3(90, 0, 0)).cilindro(0.028, 0.028, 0.26, 6, ferro.lightened(0.2))
	m.em(c + Vector3(-0.92, 0.70, 0.82)).caixa(Vector3(0.28, 0.035, 0.035), ferro)
	# Cavalete em X com a tora e a serra no corte.
	for x: float in [1.95, 2.75]:
		for s: float in [-1.0, 1.0]: m.tex(MAD, 0.8); Obra.viga_de(m, c + Vector3(x, -0.25, 0.42 * s), c + Vector3(x, 0.92, -0.34 * s), 0.11, mad)
	m.tex("gaia_arvore_tronco", 0.5).em(c + Vector3(1.62, 0.62, 0), Vector3(0, 0, -90)).cilindro(0.17, 0.155, 1.6, 9, Color("#8a6040"), Obra.cor("#e0b478"))
	d.tex("comum_metal_ferro", 0.6).em(c + Vector3(2.35, 0.86, 0.04), Vector3(0, 90, -14)).caixa(Vector3(0.72, 0.13, 0.014), ferro.lightened(0.35))
	d.tex(MAD, 0.7).em(c + Vector3(2.42, 0.90, 0.46), Vector3(14, 0, 0)).caixa(Vector3(0.05, 0.24, 0.13), Color("#8a4a2a"))
	# Painel de fundo com o que já saiu dali: arco pendurado, escudo e feixe de flechas.
	m.tex(MAD, 0.8)
	for x: float in [-1.15, 1.15]: Obra.bloco(m, c + Vector3(x, -0.25, -0.62), Vector3(0.13, 2.45, 0.13), mad, 0.02)
	for yy: float in [1.22, 1.52, 1.82]: m.em(c + Vector3(0, yy, -0.62)).caixa(Vector3(2.42, 0.24, 0.05), clara.darkened(0.08))
	Obra.viga_de(m, c + Vector3(-1.35, 2.2, -0.62), c + Vector3(1.35, 2.2, -0.62), 0.12, mad)
	var tr := Transform3D(Basis.from_euler(Vector3(0, PI / 2, 0)), c + Vector3(-0.55, 1.52, -0.52))
	m.tex(); ModeloArma._bracos(m, 1.2, Color("#efe0bc"), m.base * tr, 1.4, 1.7); m.em(Vector3.ZERO)
	d.tex().em(c + Vector3(-0.55 + ModeloArma.ponta_corda(1.2, 1.4).z, 1.52, -0.52)).caixa(Vector3(0.012, 1.18, 0.012), Obra.cor("#f6f0e0"))
	d.tex().em(c + Vector3(0.35, 1.52, -0.52), Vector3(90, 0, 0)).cilindro(0.29, 0.27, 0.06, 12, Obra.cor("#8a5a34"), Obra.cor("#b87c46"))
	d.em(c + Vector3(0.35, 1.52, -0.47), Vector3(90, 0, 0)).cilindro(0.08, 0.05, 0.05, 8, Obra.cor("#c89a48"))
	for i in 5: d.em(c + Vector3(0.80 + i * 0.055, 1.44, -0.53), Vector3(0, 0, 3 - i * 1.5)).caixa(Vector3(0.016, 0.62, 0.016), Obra.cor("#c9a06a")); d.em(c + Vector3(0.785 + i * 0.058, 1.72, -0.53)).caixa(Vector3(0.05, 0.13, 0.01), Obra.cor("#d8472e" if i % 2 else "#efe6d0"))
	# Em cima do tampo: tábua riscada, plaina, aparas.
	d.tex(MAD, 0.5).em(c + Vector3(0.1, 0.935, 0.08), Vector3(0, 8, 0)).caixa(Vector3(1.0, 0.045, 0.24), Color("#dcb27c"))
	d.tex(MAD, 0.6).em(c + Vector3(0.62, 1.0, 0.14), Vector3(0, 8, 0)).caixa(Vector3(0.30, 0.09, 0.10), Color("#7a4426"))
	d.tex().em(c + Vector3(0.72, 1.075, 0.13), Vector3(0, 8, -18)).caixa(Vector3(0.03, 0.10, 0.05), Obra.cor("#c8ccd6"))
	for i in 9: d.em(c + Vector3(-0.55 + i * 0.17, 0.925 if i % 3 else -0.20, 0.30 - (i % 4) * 0.13 + (0.0 if i % 3 else 0.6)), Vector3(0, i * 47, 12)).caixa(Vector3(0.09, 0.012, 0.03), Obra.cor("#ecc48e"))
	# Tábuas em pé, encostadas.
	m.tex(MAD, 0.7)
	for i in 4: m.em(c + Vector3(-1.55 - i * 0.05, 0.62, -0.45 + i * 0.17), Vector3(0, 90, 0) + Vector3(-9, 0, 0)).caixa(Vector3(0.15, 1.75 - i * 0.17, 0.045), clara.lightened(0.10 * (i % 3)))

func _estacoes() -> void:
	var me := mesa(); var vx := folga()
	Interagivel.criar(self, (me[0] as Vector3) * Vector3(1, 0, 1) + Basis(Vector3.UP, deg_to_rad(me[1])) * Vector3(0, 0, 1.0), "Trabalhar madeira", func() -> void: Jogo.ui.abrir_marcenaria(), 1.9 if _nivel == 0 else 1.6)
	Interagivel.criar(self, bigorna() * Vector3(1, 0, 1) + Vector3(0, 0, 0.4), "Forjar", func() -> void: Jogo.principal.abrir_forja(), 1.6)
	Interagivel.criar(self, fogo() * Vector3(1, 0, 1) + Vector3(0.1, 0, 1.25 * _porte()), "Forjar", func() -> void: Jogo.principal.abrir_forja(), 1.4)
	Interagivel.criar(self, bancada() * Vector3(1, 0, 1) + Vector3(0, 0, 0.85), "Usar a bancada", func() -> void: Jogo.ui.abrir_bancada(), 1.7)
	var lst := baus()
	for i in lst.size(): Interagivel.criar(self, (lst[i][0] as Vector3) * Vector3(1, 0, 1) + Vector3(-0.65, 0, 0), "Abrir o baú" if lst.size() == 1 else "Abrir o baú %d" % (i + 1), _bau.bind(i), 1.1)
	var cm: Vector3 = camas()[0]
	Interagivel.criar(self, cm * Vector3(1, 0, 1) + Vector3(-0.7, 0, 0.1), "Dormir até de manhã", _dormir, 1.8)
	Interagivel.criar(self, Vector3(-6.6 - vx, 0, -0.2), "Secador de couro", func() -> void: Jogo.ui.abrir_secador(), 1.9)
	Interagivel.criar(self, Vector3(6.0 + vx, 0, 1.0), "Cuidar da vitrine", func() -> void: Jogo.ui.abrir_vitrine(), 1.8)
	if Jogo.tem_upgrade("encantamento"):
		Interagivel.criar(self, encantamento() * Vector3(1, 0, 1) + Vector3(0, 0, 0.3), "Mesa de encantamento", func() -> void: Jogo.ui.abrir_encantamento(), 1.9)
	if Jogo.tem_upgrade("laboratorio"):
		Interagivel.criar(self, caldeirao() * Vector3(1, 0, 1) + Vector3(0, 0, 0.3), "Mexer no caldeirão", func() -> void: Jogo.ui.abrir_alquimia(), 1.9)
	_curiosidades()

## Coisas da casa que respondem quando cutucadas. Cada olhada conta outra bobagem.
const FALAS := {
	"cama": ["A palha está organizada por ordem de espeto.", "Alguém dormiu aqui de botas. Foi você."],
	"lenha": ["A lenha te julga em silêncio.", "Contei dezessete toras. Uma delas piscou."],
	"caixa": ["Caixa dentro de caixa dentro de caixa. No fundo, um bilhete: PAROU.", "Está escrito FRÁGIL. A letra é do goblin."],
	"quadro": ["Um castelo ao pôr do sol. O pintor esqueceu a porta.", "Os olhos do quadro te seguem. É um quadro de castelo."],
	"cabideiro": ["O casaco quer saber se você volta para o jantar.", "O chapéu serve no cabide melhor do que em você."],
	"mesa": ["O queijo tem mais buracos do que o seu telhado antigo.", "O pão está duro. Serve de bigorna reserva."],
	"planta": ["Ela se chama Marlene e já viu coisas.", "Você regou. Ela arrotou. Boa planta."],
	"armeiro": ["Vazio, mas com muita postura.", "Uma placa pequena: NÃO ALIMENTE AS ESPADAS."],
}
var _vez := 0

func _curiosidades() -> void:
	var l: Array = [["caixa", Vector3(3.2, 0, -1.3)], ["lenha", Vector3(-3.4, 0, 0.5)]]
	if _nivel == 1: l = [["mesa", Vector3(0.9, 0, 1.8)], ["quadro", Vector3(-0.35, 0, fundo + 1.1)], ["cabideiro", Vector3(3.75, 0, 1.15)], ["armeiro", Vector3(4.6, 0, fundo + 1.6)]]
	elif _nivel == 2: l = [["mesa", Vector3(0.75, 0, 0.3)], ["planta", Vector3(-5.0, 0, 1.85)], ["quadro", Vector3(4.35, 0, fundo + 1.3)], ["armeiro", Vector3(6.2, 0, -3.9)], ["cama", Vector3(4.2, 0, 1.6)]]
	for q: Array in l:
		var i := Interagivel.criar(self, q[1], "Olhar " + {"cama": "a cama", "lenha": "a lenha", "caixa": "a caixa", "quadro": "o quadro", "cabideiro": "o cabideiro", "mesa": "a mesa", "planta": "a planta", "armeiro": "o armeiro"}[q[0]], func() -> void:
			_vez += 1
			Som.tocar("menu", 0.9)
			Jogo.avisar(FALAS[q[0]][_vez % FALAS[q[0]].size()], Color("#e8d8ff")), 0.75)
		i.prioridade = -1.0

func _bau(i: int) -> void:
	mexer_tampa(i, true)
	Som.tocar("menu", 0.6, 0.8)
	if not Jogo.d.marcas.has("bau_inicial"):
		Jogo.d.marcas["bau_inicial"] = true
		for id: String in ["machado", "picareta"]:
			var it := FabricaItem.inicial(id, Dados.forja.inicial[id])
			Jogo.d.itens.append(it)
			Jogo.avisar("Você pegou: %s" % it.nome, Color("#ffd98a"))
		Som.tocar("conquista", 1.4, 0.7)
		Jogo.salvar()
	Jogo.ui.abrir_bau(i, mexer_tampa.bind(i, false))

func _dormir() -> void:
	Jogo.principal.escurecer(func() -> void:
		Jogo.dormir()
		Jogo.d.vida = Evolucao.vida_max()
		Jogo.d.mana = Evolucao.mana_max()
		Jogo.avisar("Dia %d." % int(Jogo.d.dia)))

func _por_expostos() -> void:
	if is_instance_valid(_expostos): _expostos.queue_free()
	_expostos = Node3D.new()
	add_child(_expostos)
	var lv := 3.0 if Jogo.tem_upgrade("vitrine") else 2.0
	var i := 0
	for e: Dictionary in Jogo.d.vitrine:
		var mi := MeshInstance3D.new()
		if e.has("item") and not Jogo.item(e.item).is_empty():
			mi.mesh = ModeloArma.malha(Jogo.item(e.item))
			mi.rotation_degrees = Vector3(0, 0, 90)
			mi.scale = Vector3.ONE * 0.6
			mi.position = Vector3(7.3 + folga(), 1.16, 0)
		else:
			mi.mesh = Malha.new().em(Vector3.ZERO).bola(0.14, 6, 4, Color(Dados.material(e.material).cor) if e.has("material") else Color(Dados.alquimia.resultados[Alquimia.partir(e.consumivel)[0]].cor)).pronta()
			mi.position = Vector3(7.0 + folga(), 1.2, 0)
		mi.position.z = 1.0 - lv * 0.5 + (i + 0.5) * lv / Loja.lugares()
		_expostos.add_child(mi)
		i += 1

func _por_secando() -> void:
	if is_instance_valid(_secando): _secando.queue_free()
	_secando = Node3D.new()
	add_child(_secando)
	var i := 0
	for s: Dictionary in Jogo.d.secador:
		var pronto := float(s.falta) <= 0.0
		var id: String = s.para if pronto else s.de
		Malha.new().em(Vector3(-7.2 - folga() + i * 0.6, 1.4, -0.6)).caixa(Vector3(0.5, 0.85, 0.05), Color(Dados.material(id).cor), 0.85).no(_secando)
		i += 1

func _process(delta: float) -> void:
	_luz_t += delta
	luz.light_energy = (1.7 if not Jogo.de_noite() else 2.1) + sin(_luz_t * 9.0) * 0.07 + sin(_luz_t * 23.0) * 0.05
	_brasa.uv1_offset.y = fposmod(_luz_t * 0.35, 1.0)
	var mudou := false
	for s: Dictionary in Jogo.d.secador:
		if float(s.falta) > 0.0:
			# Sol seca mais rápido.
			s.falta = float(s.falta) - delta * (1.0 + 0.4 * maxf(0.0, Jogo.forca_do_sol()))
			if float(s.falta) <= 0.0:
				mudou = true
				Jogo.avisar("Algo no secador endureceu e virou couro.", Color("#e0a060"))
	if mudou or _secando.get_child_count() != Jogo.d.secador.size(): _por_secando()
	if Jogo.d.loja_aberta and not Jogo.de_noite():
		_t_cliente -= delta
		if _t_cliente <= 0.0:
			_t_cliente = Jogo.rng.randf_range(11, 19) / (1.0 + 0.5 * Jogo.efeito_forja("clientes"))
			if get_tree().get_nodes_in_group("cliente").size() < 3:
				var c := Cliente.pegar()
				c.comecar(global_position)
