class_name ForjaCasa
extends Node3D
## A forja do jogador. Começa barraco, vira oficina e termina lendária:
## a aparência e as estações são refeitas toda vez que um upgrade é comprado.

var _nivel := 0
var luz: OmniLight3D
var _expostos: Node3D
var _secando: Node3D
var _t_cliente := 4.0
var _luz_t := 0.0
var _brasa: StandardMaterial3D

func _ready() -> void:
	Jogo.upgrades_mudaram.connect(refazer)
	Jogo.vitrine_mudou.connect(_por_expostos)
	refazer()

func refazer() -> void:
	Jogo.mundo.ambiente.esquecer(self)
	for f in get_children():
		f.remove_from_group("interagivel")
		f.queue_free()
	var n: int = Jogo.d.upgrades.size()
	_nivel = 0 if n < 2 else 1 if n < 5 else 2
	_predio()
	_estacoes()
	_por_expostos()
	_por_secando()

func _predio() -> void:
	var o := Obra.new()
	var m := o.m; var d := o.d
	o.viga = [Color("#7a5236"), Color("#6b4630"), Color("#5a3a2a")][_nivel]
	var mad := o.viga
	var clara := Color("#a87448")
	var pedra := Color("#a89d90")
	var ferro := Color("#666b78") if Jogo.tem_upgrade("bigorna") else Color("#585c68")
	const MAD := "gaia_madeira_casa"
	const PEDRA := "gaia_pedra_cinza-quente"
	const FERRO := "comum_metal_ferro"
	# Piso: laje de pedra com borda; chão batido só no meio enquanto a forja é simples.
	m.tex(PEDRA, 0.35)
	Obra.bloco(m, Vector3(0, -0.5, -0.35), Vector3(9.6, 0.6, 7.5), pedra, 0.08)
	if _nivel == 0: m.tex("gaia_chao_terra-batida", 0.35).em(Vector3(0, 0.103, -0.1)).caixa(Vector3(8.2, 0.012, 6.0), Color("#a9835a"))
	# Seis esteios com sapata de pedra e mão-francesa.
	var y := 0.1; var h := 3.1; var alt := 2.35
	for x: float in [-4.4, 4.4]:
		for z: float in [-3.7, 3.0]:
			m.tex(PEDRA, 0.4)
			Obra.bloco(m, Vector3(x, y, z), Vector3(0.52, 0.34, 0.52), pedra.lightened(0.08), 0.06)
			m.tex(MAD, 0.8)
			Obra.bloco(m, Vector3(x, y + 0.34, z), Vector3(0.3, h - 0.34, 0.3), mad, 0.045)
			var s := -signf(x)
			Obra.viga_de(m, Vector3(x, y + 2.3, z), Vector3(x + s * 0.75, y + h - 0.1, z), 0.16, mad)
			Obra.viga_de(m, Vector3(x, y + 2.3, z), Vector3(x, y + h - 0.1, z + (0.75 if z < 0 else -0.75)), 0.16, mad)
	m.tex(MAD, 0.8)
	for z: float in [-3.7, 3.0]: m.em(Vector3(0, y + h - 0.02, z)).caixa(Vector3(9.3, 0.26, 0.28), mad)
	for x: float in [-4.4, 4.4]: m.em(Vector3(x, y + h - 0.02, -0.35)).caixa(Vector3(0.28, 0.26, 7.1), mad)
	# Empenas fechadas de tábua e tesoura no meio do vão.
	var topo := y + h + 0.1
	for x: float in [-4.36, 4.36]:
		m.em(Vector3.ZERO).tex(MAD, 0.7)
		var a := Vector3(x, topo, -3.85); var b := Vector3(x, topo, 3.15); var c := Vector3(x, topo + alt, -0.35)
		for q: float in [-1.0, 1.0]: m.tri(a, b, c, clara.darkened(0.12), Vector3(x + q, topo + 0.8, -0.35))
	Obra.viga_de(m, Vector3(0, topo - 0.05, -3.7), Vector3(0, topo - 0.05, 3.0), 0.22, mad)
	Obra.viga_de(m, Vector3(0, topo, -0.35), Vector3(0, topo + alt - 0.1, -0.35), 0.18, mad)
	for z: float in [-1.0, 1.0]: Obra.viga_de(m, Vector3(0, topo, -0.35 + 1.9 * z), Vector3(0, topo + 1.4, -0.35 + 0.95 * z), 0.14, mad)
	o.em(Vector3(0, 0, -0.35))
	o.duas_aguas(8.9, 7.0, topo, alt, "gaia_telhado_telha-barro", [Color("#b8674a"), Color("#c9583c"), Color("#c24a30")][_nivel], Obra.cor("#7a2a1e"), 0.5, 0.55, Obra.cor("#c2553a") if _nivel < 2 else Obra.cor("#d8a030"))
	o.em()
	# Fundo: tábuas de pé; com melhorias, meia parede de pedra e reboco.
	if _nivel == 0:
		m.tex(MAD, 0.7)
		for i in 14: m.em(Vector3(-3.92 + i * 0.603, y + 1.42, -3.72)).caixa(Vector3(0.61, 2.84, 0.11 + 0.02 * (i % 2)), clara.darkened(0.06 * (i % 3)))
		for yy: float in [0.75, 2.2]: m.em(Vector3(0, y + yy, -3.64)).caixa(Vector3(8.5, 0.16, 0.1), mad)
	else:
		m.tex(PEDRA, 0.4)
		Obra.bloco(m, Vector3(0, y, -3.72), Vector3(8.5, 1.2, 0.3), pedra, 0.05)
		for x: float in [-4.4, 4.4]: Obra.bloco(m, Vector3(x, y, -2.0), Vector3(0.3, 0.9, 3.0), pedra, 0.05)
		m.tex("gaia_parede_reboco-creme", 0.3).em(Vector3(0, y + 2.05, -3.72)).caixa(Vector3(8.5, 1.8, 0.2), Casas.CREME)
		m.tex(MAD, 0.8).em(Vector3(0, y + 1.24, -3.7)).caixa(Vector3(8.6, 0.14, 0.38), mad)
	if _nivel >= 2:
		for x: float in [-3.3, 3.3]:
			d.em(Vector3.ZERO).tex()
			d.pano2(Vector3(x - 0.4, 3.0, 3.2), Vector3(x + 0.4, 3.0, 3.2), Vector3(x + 0.4, 1.95, 3.2), Vector3(x - 0.4, 1.95, 3.2), Obra.cor("#c8372a"))
			d.pano2(Vector3(x - 0.4, 1.95, 3.2), Vector3(x + 0.4, 1.95, 3.2), Vector3(x + 0.02, 1.65, 3.2), Vector3(x - 0.02, 1.65, 3.2), Obra.cor("#c8372a"))
			d.em(Vector3(x, 2.42, 3.22), Vector3(0, 0, 45)).caixa(Vector3(0.34, 0.34, 0.03), Obra.cor("#e8b83c"))
	# Letreiro: bigorna numa tábua, sobre a entrada.
	m.tex(MAD, 0.7)
	Obra.bloco(m, Vector3(0, 2.42, 3.16), Vector3(1.7, 0.62, 0.09), clara, 0.03)
	m.tex()
	for q: Array in [[0.52, 0.12, 0.30], [0.22, 0.12, 0.20], [0.40, 0.08, 0.10]]: m.em(Vector3(0, 2.44 + q[2] + 0.02, 3.22)).caixa(Vector3(q[0], q[1], 0.05), Obra.cor("#2e3038"))
	m.em(Vector3(-0.26, 2.76, 3.22), Vector3(0, 0, 90)).cilindro(0.06, 0.0, 0.2, 6, Obra.cor("#2e3038"))
	for x: float in [-0.6, 0.6]: d.tex().em(Vector3(x, 3.0, 3.14)).caixa(Vector3(0.04, 0.24, 0.04), Obra.cor("#2e3038"))
	for x: float in [-4.4, 4.4]: o.lampiao(Vector3(x, 2.15, 3.15))
	_fornalha(o, pedra, ferro)
	_fole(o, mad, clara)
	# Bigorna no toco.
	m.tex("gaia_arvore_tronco", 0.4).em(Vector3(-0.8, y, -0.9)).cilindro(0.40, 0.35, 0.5, 10, Color("#8a6040"), Obra.cor("#c99a62"))
	m.tex(FERRO, 0.7).em(Vector3(-0.8, y + 0.32, -0.9)).cilindro(0.385, 0.38, 0.07, 10, ferro.darkened(0.2))
	m.em(Vector3(-0.8, y + 0.5, -0.9)).prisma([[0.0, 0.29, 0.19, 0.03], [0.07, 0.29, 0.19, 0.03], [0.14, 0.17, 0.11, 0.03], [0.22, 0.17, 0.11, 0.03], [0.29, 0.34, 0.17, 0.03], [0.40, 0.36, 0.18, 0.02]], ferro)
	m.em(Vector3(-1.14, y + 0.83, -0.9), Vector3(0, 0, 84), Vector3(0.72, 1, 1.15)).cilindro(0.115, 0.012, 0.42, 8, ferro.lightened(0.08))
	if Jogo.tem_upgrade("bigorna"): m.em(Vector3(-0.46, y + 0.83, -0.9), Vector3(0, 0, -84), Vector3(0.72, 1, 1.15)).cilindro(0.115, 0.012, 0.42, 8, ferro.lightened(0.08))
	else: m.em(Vector3(-0.36, y + 0.83, -0.9)).caixa(Vector3(0.2, 0.12, 0.26), ferro)
	# Barril de têmpera, cheio d'água.
	Casas._barril(m, Vector3(1.0, y, -1.5), 0.46, 0.88, MAD, clara, Obra.cor("#4a9cc4"))
	# Bancada com ferramentas penduradas.
	m.tex(MAD, 0.75)
	Obra.bloco(m, Vector3(3.0, y + 0.76, -3.05), Vector3(2.5, 0.12, 1.0), clara.lightened(0.08), 0.025)
	for x: float in [1.95, 4.05]:
		for z: float in [-3.42, -2.68]: Obra.bloco(m, Vector3(x, y, z), Vector3(0.14, 0.76, 0.14), mad, 0.02)
	m.em(Vector3(3.0, y + 0.28, -3.05)).caixa(Vector3(2.1, 0.06, 0.8), mad.lightened(0.1))
	m.em(Vector3(3.0, 1.95, -3.58)).caixa(Vector3(2.1, 0.62, 0.05), clara.darkened(0.1))
	for i in 4:   # martelo, tenaz, lima, serra
		var x := 2.25 + i * 0.5
		d.tex(MAD, 0.6).em(Vector3(x, 1.84, -3.52)).caixa(Vector3(0.05, 0.36, 0.05), clara.lightened(0.1))
		d.tex(FERRO, 0.6).em(Vector3(x, 2.05, -3.51)).caixa([Vector3(0.24, 0.1, 0.1), Vector3(0.08, 0.22, 0.05), Vector3(0.05, 0.2, 0.05), Vector3(0.18, 0.16, 0.03)][i], ferro.lightened(0.15))
	d.tex(FERRO, 0.6).em(Vector3(2.4, 1.01, -2.95), Vector3(0, 30, 0)).caixa(Vector3(0.5, 0.05, 0.1), ferro.lightened(0.1))
	d.tex().em(Vector3(3.1, 0.995, -2.85), Vector3(0, -20, 0)).caixa(Vector3(0.42, 0.012, 0.56), Obra.cor("#f0e2c0"))
	for i in 3: d.em(Vector3(3.1, 1.003, -2.75 - i * 0.1), Vector3(0, -20, 0)).caixa(Vector3(0.28, 0.004, 0.02), Obra.cor("#8a5a34"))
	if Jogo.tem_upgrade("bancada"):   # torno de bancada
		m.tex(FERRO, 0.6)
		Obra.bloco(m, Vector3(3.85, y + 0.88, -2.85), Vector3(0.28, 0.24, 0.3), ferro, 0.03)
		for z: float in [-2.72, -2.54]: m.em(Vector3(3.85, y + 1.18, z)).caixa(Vector3(0.36, 0.16, 0.09), ferro.lightened(0.12))
		m.em(Vector3(3.85, y + 1.0, -2.46), Vector3(90, 0, 0)).cilindro(0.03, 0.03, 0.2, 6, ferro.lightened(0.2))
	_bau_modelo(o, Vector3(3.6, y, 0.3), ferro)
	_mesa_de_madeira(o, MESA, mad, clara, ferro)
	# Cama(s): estrado, cabeceira, colchão, manta dobrada e travesseiro.
	for i in (2 if Jogo.tem_upgrade("quartos") else 1):
		var c := Vector3(3.6, y, 2.0) if i == 0 else Vector3(-3.6, y, 1.9)
		m.tex(MAD, 0.75)
		Obra.bloco(m, c + Vector3(0, 0.14, 0), Vector3(1.06, 0.2, 1.9), mad.lightened(0.08), 0.03)
		Obra.bloco(m, c + Vector3(0, 0, -0.93), Vector3(1.12, 0.92, 0.1), mad.lightened(0.14), 0.04)
		Obra.bloco(m, c + Vector3(0, 0, 0.93), Vector3(1.12, 0.52, 0.1), mad.lightened(0.14), 0.04)
		m.tex()
		Obra.bloco(m, c + Vector3(0, 0.34, 0), Vector3(0.94, 0.15, 1.74), Obra.cor("#f0e4cc"), 0.05)
		Obra.bloco(m, c + Vector3(0, 0.36, 0.24), Vector3(1.02, 0.17, 1.24), Obra.cor("#2f6fc0") if i == 0 else Obra.cor("#b0503a"), 0.06)
		Obra.bloco(m, c + Vector3(0, 0.38, -0.32), Vector3(1.03, 0.18, 0.18), Obra.cor("#f4ead4"), 0.05)
		Obra.bloco(m, c + Vector3(0, 0.47, -0.66), Vector3(0.66, 0.13, 0.34), Obra.cor("#fff8ea"), 0.06)
	# Secador de couro.
	m.tex(MAD, 0.75)
	for x: float in [-7.45, -5.75]:
		for z: float in [-0.35, 0.35]: Obra.viga_de(m, Vector3(x, -0.3, -0.6 + z), Vector3(x, 2.05, -0.6), 0.1, mad)
		m.em(Vector3(x, 0.7, -0.6)).caixa(Vector3(0.08, 0.08, 0.5), mad)
	for yy: float in [0.72, 1.98]: m.em(Vector3(-6.6, yy, -0.6)).caixa(Vector3(2.1, 0.09, 0.09), clara)
	# Vitrine: balcão com toldo.
	var lv := 3.0 if Jogo.tem_upgrade("vitrine") else 2.0
	m.tex(MAD, 0.75)
	Obra.bloco(m, Vector3(7.0, -0.3, 1.0), Vector3(0.9, 1.3, lv), clara, 0.04)
	for z: float in [-1.0, 1.0]: Obra.bloco(m, Vector3(7.45, -0.3, 1.0 + z * (lv * 0.5 - 0.08)), Vector3(0.12, 1.3, 0.16), mad, 0.02)
	if lv < 3: Obra.bloco(m, Vector3(7.0, 1.0, 1.0), Vector3(1.12, 0.09, lv + 0.2), clara.lightened(0.12), 0.03)
	else:
		m.tex("comum_metal_latao", 0.5)
		Obra.bloco(m, Vector3(7.0, 1.0, 1.0), Vector3(1.12, 0.09, lv + 0.2), Color("#c9983c"), 0.03)
		m.tex(MAD, 0.75)
	for z: float in [1.0 - lv * 0.5 - 0.06, 1.0 + lv * 0.5 + 0.06]:
		Obra.bloco(m, Vector3(6.5, -0.3, z), Vector3(0.11, 2.95, 0.11), mad, 0.02)
		Obra.viga_de(m, Vector3(6.5, 1.8, z), Vector3(7.5, 2.36, z), 0.08, mad)
	o.toldo(Vector3(6.42, 2.68, 1.0), 90.0, lv + 0.5, 1.45, 0.42, Obra.cor("#c0392b"), Obra.cor(Casas.MARFIM))
	if Jogo.tem_upgrade("encantamento"):
		m.tex(PEDRA, 0.4).em(Vector3(-6.6, -0.2, -3.6)).cilindro(1.15, 1.05, 0.36, 12, Color("#9aa0b0"))
		m.tex().em(Vector3(-6.6, 0.16, -3.6)).cilindro(0.24, 0.3, 0.62, 8, Obra.cor("#6a5a9a"))
		m.em(Vector3(-6.6, 0.78, -3.6)).cilindro(0.3, 0.52, 0.16, 8, Obra.cor("#7a6ab0"), Obra.cor("#c9d2dc"))
		m.brasa()
		for i in 6: m.em(Vector3(-6.6, 0.95, -3.6) + Vector3(cos(i * TAU / 6), 0, sin(i * TAU / 6)) * 0.3).caixa(Vector3(0.07, 0.015, 0.07), Obra.cor("#9ae0ff"))
		for i in 4: m.em(Vector3(-6.6 + cos(i * PI / 2 + 0.785) * 0.9, 0.16, -3.6 + sin(i * PI / 2 + 0.785) * 0.9)).prisma([[0.0, 0.06, 0.06, 0.02], [0.32, 0.09, 0.09, 0.03], [0.52, 0.0, 0.0, 0.0]], Obra.cor("#7ad0ee"))
	if Jogo.tem_upgrade("laboratorio"):
		m.tex(FERRO, 0.6)
		for i in 3: Obra.viga_de(m, Vector3(6.6 + cos(i * TAU / 3) * 0.62, -0.2, -3.0 + sin(i * TAU / 3) * 0.62), Vector3(6.6 + cos(i * TAU / 3) * 0.4, 0.45, -3.0 + sin(i * TAU / 3) * 0.4), 0.09, Color("#4a4d58"))
		m.em(Vector3(6.6, 0.28, -3.0)).cilindro(0.34, 0.64, 0.3, 10, Color("#4a4d58"))
		m.em(Vector3(6.6, 0.58, -3.0)).cilindro(0.64, 0.56, 0.36, 10, Color("#4a4d58"), Color("#22242c"))
		m.em(Vector3(6.6, 0.92, -3.0)).cilindro(0.62, 0.64, 0.07, 10, Color("#5a5e6a"))
		m.brasa().em(Vector3(6.6, 0.985, -3.0)).cilindro(0.5, 0.5, 0.015, 10, Obra.cor("#5fbf4a"))
		for i in 5: m.em(Vector3(6.6 + cos(i * 1.26) * 0.2, -0.02, -3.0 + sin(i * 1.26) * 0.2)).bola(0.1, 5, 3, Obra.cor("#ff7a2a"))
		m.tex(MAD, 0.75)
		for x: float in [7.6, 8.4]: Obra.bloco(m, Vector3(x, -0.3, -3.4), Vector3(0.08, 1.9, 0.44), mad, 0.02)
		for yy: float in [0.35, 0.9, 1.45]: m.em(Vector3(8.0, yy, -3.4)).caixa(Vector3(0.8, 0.06, 0.44), clara)
		for i in 6: Casas._pote(d, Vector3(7.77 + (i % 3) * 0.23, 0.93 if i < 3 else 1.48, -3.36), 0.085, [Obra.cor("#d84a4a"), Obra.cor("#5a7ae0"), Obra.cor("#8a4fc0"), Obra.cor("#e8b83c"), Obra.cor("#4aa860"), Obra.cor("#e07ab0")][i])
	o.erguer(self)
	var brasa := MeshInstance3D.new()
	var boca := QuadMesh.new()
	boca.size = Vector2(1.0, 0.9)
	brasa.mesh = boca
	brasa.position = Vector3(-2.7, 1.0, -2.55)
	brasa.material_override = Malha.brilhante(Color.WHITE).duplicate()
	brasa.material_override.albedo_texture = load("res://recursos/texturas/gaia/gaia_forja_fogo_01.png")
	brasa.material_override.uv1_scale = Vector3(1.1, 0.8, 1)
	_brasa = brasa.material_override
	add_child(brasa)
	luz = OmniLight3D.new()
	luz.light_color = Color("#ff9a4a")
	luz.light_energy = 2.0
	luz.omni_range = 8.5
	luz.position = Vector3(-2.5, 1.2, -1.2)
	add_child(luz)
	var fogo := Efeitos.rastro_continuo(Color("#ffb040"), 10, 0.6, 1.4, 0.13)
	fogo.position = Vector3(-2.7, 0.75, -2.1)
	add_child(fogo)
	Jogo.mundo.ambiente.acender(self, Vector3(-2.7, 1.0, -2.2), Color("#ff8a3a"), 0.0, 0.0, 1.0, 1.0, 2.6)
	Obra.fumaca(self, Vector3(-2.7, 6.95, -3.05), Color("#b4aca4"))
	Estruturas.parede(self, Vector3(0, 1.5, -3.8), Vector3(9.4, 3, 0.3))
	Estruturas.parede(self, Vector3(-2.7, 1, -2.7), Vector3(2.0, 2, 1.7))
	Estruturas.parede(self, Vector3(3.0, 0.5, -3.0), Vector3(2.4, 1, 1.0))
	Estruturas.parede(self, Vector3(-0.8, 0.5, -0.9), Vector3(0.9, 1, 0.5))
	Estruturas.parede(self, Vector3(1.0, 0.5, -1.5), Vector3(0.8, 1, 0.8))
	Estruturas.parede(self, Vector3(3.6, 0.4, 0.3), Vector3(0.8, 0.8, 1.2))
	Estruturas.parede(self, Vector3(3.6, 0.3, 2.1), Vector3(1.0, 0.6, 1.9))
	Estruturas.parede(self, Vector3(7.0, 0.6, 1.0), Vector3(0.9, 1.2, lv))
	for x: float in [-4.4, 4.4]: Estruturas.parede(self, Vector3(x, 1.5, 3.0), Vector3(0.5, 3, 0.5))

## Fornalha de pedra com a boca aberta: brasa, labareda, coifa e chaminé larga.
func _fornalha(o: Obra, pedra: Color, ferro: Color) -> void:
	var m := o.m
	var c := Vector3(-2.7, 0.1, -2.75)
	var tij := Color("#a8644e") if Jogo.tem_upgrade("fornalha") else pedra.darkened(0.06)
	m.tex("gaia_forja_fornalha-pedra", 0.6)
	Obra.bloco(m, c, Vector3(2.2, 0.55, 1.75), tij, 0.06)
	for s: float in [-1.0, 1.0]: Obra.bloco(m, c + Vector3(0.8 * s, 0.55, 0.0), Vector3(0.6, 0.95, 1.7), tij, 0.05)
	Obra.bloco(m, c + Vector3(0, 0.55, -0.6), Vector3(1.2, 0.95, 0.5), tij.darkened(0.5), 0.02)
	Obra.bloco(m, c + Vector3(0, 1.5, 0), Vector3(2.2, 0.32, 1.75), tij, 0.05)
	m.em(c + Vector3(0, 1.82, -0.05)).prisma([[0.0, 1.05, 0.82, 0.05], [0.75, 0.58, 0.52, 0.05]], tij.darkened(0.04))
	Obra.bloco(m, c + Vector3(0, 2.55, -0.25), Vector3(1.12, 3.95, 0.95), tij, 0.05)
	m.tex("gaia_pedra_cinza-quente", 0.4)
	Obra.bloco(m, c + Vector3(0, 6.4, -0.25), Vector3(1.4, 0.2, 1.22), pedra.lightened(0.1), 0.06)
	Obra.bloco(m, c + Vector3(0, 6.6, -0.25), Vector3(0.9, 0.24, 0.72), pedra, 0.05)
	m.tex().em(c + Vector3(0, 6.85, -0.25)).caixa(Vector3(0.62, 0.01, 0.46), Obra.cor("#1a1412"))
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

## Fole de couro em sanfona, com bico para a fornalha e alavanca.
func _fole(o: Obra, mad: Color, clara: Color) -> void:
	var m := o.m
	m.base = Transform3D(Basis(Vector3.UP, deg_to_rad(28)), Vector3(-4.0, 0.1, -1.35))
	m.tex("gaia_madeira_casa", 0.75)
	for x: float in [-0.3, 0.3]: Obra.bloco(m, Vector3(x, 0, 0.1), Vector3(0.1, 0.55, 0.6), mad, 0.02)
	m.em(Vector3(0, 0.55, 0)).prisma([[0.0, 0.36, 0.55, 0.2], [0.07, 0.36, 0.55, 0.2]], clara)
	m.tex("comum_couro_marrom", 0.4)
	for i in 4: m.em(Vector3(0, 0.62 + i * 0.09, 0), Vector3(i * 1.5, 0, 0)).prisma([[0.0, 0.27, 0.45, 0.17], [0.045, 0.34, 0.53, 0.2], [0.09, 0.27, 0.45, 0.17]], Color("#8a4a30"))
	m.tex("gaia_madeira_casa", 0.75).em(Vector3(0, 0.99, 0), Vector3(6, 0, 0)).prisma([[0.0, 0.36, 0.55, 0.2], [0.07, 0.36, 0.55, 0.2]], clara)
	m.em(Vector3(0, 1.1, 0.62), Vector3(6, 0, 0)).caixa(Vector3(0.09, 0.09, 0.7), mad)
	m.tex("comum_metal_ferro", 0.6).em(Vector3(0, 0.62, -0.5), Vector3(-90, 0, 0)).cilindro(0.09, 0.05, 0.4, 8, Color("#5a5e6a"))
	m.base = Transform3D.IDENTITY

func _bau_modelo(o: Obra, p: Vector3, ferro: Color) -> void:
	var m := o.m
	m.tex("gaia_madeira_casa", 0.75)
	Obra.bloco(m, p, Vector3(0.72, 0.46, 1.1), Color("#96643c"), 0.03)
	m.em(p + Vector3(0, 0.46, -0.55), Vector3(90, 0, 0), Vector3(1, 1, 0.75)).cilindro(0.36, 0.36, 1.1, 12, Color("#a87448"))
	m.tex("comum_metal_ferro", 0.6)
	for z: float in [-0.5, 0.0, 0.5]:
		Obra.bloco(m, p + Vector3(0, 0, z), Vector3(0.76, 0.46, 0.09), ferro, 0.03)
		m.em(p + Vector3(0, 0.46, z - 0.045), Vector3(90, 0, 0), Vector3(1, 1, 0.75)).cilindro(0.38, 0.38, 0.09, 12, ferro)
	m.em(p + Vector3(0, 0.46, 0)).caixa(Vector3(0.77, 0.05, 1.14), ferro.darkened(0.1))
	m.tex()
	Obra.bloco(m, p + Vector3(-0.4, 0.34, 0), Vector3(0.05, 0.2, 0.17), Obra.cor("#e0b040"), 0.015)
	m.em(p + Vector3(-0.43, 0.42, 0)).caixa(Vector3(0.012, 0.08, 0.03), Obra.cor("#2a1c14"))

const MESA := Vector3(-6.7, 0.0, 3.4)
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
	Interagivel.criar(self, MESA + Vector3(0, 0, 1.0), "Trabalhar madeira", func() -> void: Jogo.ui.abrir_marcenaria(), 1.9)
	Interagivel.criar(self, Vector3(-0.8, 0, -0.5), "Forjar", func() -> void: Jogo.principal.abrir_forja(), 1.6)
	Interagivel.criar(self, Vector3(-2.6, 0, -1.5), "Forjar", func() -> void: Jogo.principal.abrir_forja(), 1.4)
	Interagivel.criar(self, Vector3(3.0, 0, -2.2), "Usar a bancada", func() -> void: Jogo.ui.abrir_bancada(), 1.7)
	Interagivel.criar(self, Vector3(3.0, 0, 0.3), "Abrir o baú", _bau, 1.4)
	Interagivel.criar(self, Vector3(2.9, 0, 2.1), func() -> String: return "Dormir até de manhã", _dormir, 1.3)
	Interagivel.criar(self, Vector3(-6.6, 0, -0.2), "Secador de couro", func() -> void: Jogo.ui.abrir_secador(), 1.9)
	Interagivel.criar(self, Vector3(6.0, 0, 1.0), "Cuidar da vitrine", func() -> void: Jogo.ui.abrir_vitrine(), 1.8)
	if Jogo.tem_upgrade("encantamento"):
		Interagivel.criar(self, Vector3(-6.6, 0, -3.3), "Mesa de encantamento", func() -> void: Jogo.ui.abrir_encantamento(), 1.9)
	if Jogo.tem_upgrade("laboratorio"):
		Interagivel.criar(self, Vector3(6.6, 0, -2.7), "Mexer no caldeirão", func() -> void: Jogo.ui.abrir_alquimia(), 1.9)

func _bau() -> void:
	if not Jogo.d.marcas.has("bau_bumerangue"):
		Jogo.d.marcas["bau_bumerangue"] = true
		Jogo.dar_consumivel("bumerangue", 1)
		Jogo.d.especial = "bumerangue:1"
		Jogo.avisar("Você pegou: Bumerangue de Banana", Color("#ffd98a"))
		if Jogo.d.marcas.has("bau_inicial"): Som.tocar("conquista", 1.4, 0.7); Jogo.salvar(); return
	if Jogo.d.marcas.has("bau_inicial"):
		Jogo.avisar("Só poeira e uma teia no fundo.")
		return
	Jogo.d.marcas["bau_inicial"] = true
	for id: String in ["machado", "picareta"]:
		var it := FabricaItem.inicial(id, Dados.forja.inicial[id])
		Jogo.d.itens.append(it)
		Jogo.avisar("Você pegou: %s" % it.nome, Color("#ffd98a"))
	Som.tocar("conquista", 1.4, 0.7)
	Jogo.salvar()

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
			mi.position = Vector3(7.3, 1.16, 0)
		else:
			mi.mesh = Malha.new().em(Vector3.ZERO).bola(0.14, 6, 4, Color(Dados.material(e.material).cor) if e.has("material") else Color(Dados.alquimia.resultados[Alquimia.partir(e.consumivel)[0]].cor)).pronta()
			mi.position = Vector3(7.0, 1.2, 0)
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
		Malha.new().em(Vector3(-7.2 + i * 0.6, 1.4, -0.6)).caixa(Vector3(0.5, 0.85, 0.05), Color(Dados.material(id).cor), 0.85).no(_secando)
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
