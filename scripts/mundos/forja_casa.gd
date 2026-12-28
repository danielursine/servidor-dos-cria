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
	var m := Malha.new()
	var mad: Color = [Color("#8a6844"), Color("#7a4e2e"), Color("#5a3826")][_nivel]
	var pedra := Color("#a39c90")
	var teto: Color = [Color("#b09a5a"), Color("#a8503a"), Color("#2f5a8a")][_nivel]
	m.tex("gaia_chao_terra-batida" if _nivel == 0 else "gaia_pedra_cinza-quente", 0.35).em(Vector3(0, 0.03, -0.3)).caixa(Vector3(9.4, 0.14, 7.4), Color("#a08058") if _nivel == 0 else pedra)
	for x: float in [-4.4, 4.4]:
		for z: float in [-3.7, 3.0]:
			m.tex("gaia_madeira_casa", 0.35).em(Vector3(x, 0, z), Vector3(0, 0, 0 if _nivel > 0 else signf(x) * 2.5)).caixa(Vector3(0.28, 6.4, 0.28), mad)
	# Fundo: tábuas tortas no barraco, pedra depois.
	for i in 12:
		var torto := (i * 37 % 7 - 3) * 0.8 if _nivel == 0 else 0.0
		var h := 2.7 + (i * 13 % 5) * 0.1 if _nivel == 0 else 3.1
		m.tex("gaia_madeira_casa" if _nivel == 0 else "gaia_pedra_cinza-quente", 0.35).em(Vector3(-4.1 + i * 0.745, h * 0.5, -3.75), Vector3(0, 0, torto)).caixa(Vector3(0.7 if _nivel == 0 else 0.75, h, 0.16), mad.lightened(0.1) if _nivel == 0 else pedra)
	Estruturas._telhado(m, 3.15, 5.1, 4.3, 1.8, teto)
	m.tex()
	if _nivel >= 1:
		m.tex("gaia_madeira_casa", 0.35).em(Vector3(0, 1.0, -3.6)).caixa(Vector3(9.0, 0.16, 0.2), mad)
		for x: float in [-4.4, 4.4]: m.tex("gaia_pedra_cinza-quente", 0.35).em(Vector3(x, 0.45, -0.4)).caixa(Vector3(0.3, 0.9, 6.4), pedra)
	if _nivel >= 2:
		for x: float in [-3.4, 3.4]:
			m.tex().em(Vector3(x, 2.5, 3.2)).caixa(Vector3(0.8, 1.5, 0.05), Color("#d8a83a"), 0.8)
			m.tex().em(Vector3(x, 2.6, 3.24), Vector3(0, 0, 45)).caixa(Vector3(0.3, 0.3, 0.05), Color("#f58220"))
		m.em(Vector3(0, 5.0, 4.2)).bola(0.34, 6, 4, Color("#ffce4a"))
	# Fornalha
	var tij := Color("#8a4a38") if Jogo.tem_upgrade("fornalha") else Color("#8d867a")
	m.tex("gaia_forja_fornalha-pedra", 0.45).em(Vector3(-2.7, 0.75, -2.7)).caixa(Vector3(2.0, 1.5, 1.6), tij, 0.9)
	m.tex("gaia_forja_fornalha-pedra", 0.45).em(Vector3(-2.7, 1.9, -2.9)).caixa(Vector3(1.3, 1.0, 1.1), tij.darkened(0.08), 0.6)
	m.tex("gaia_forja_fornalha-pedra", 0.45).em(Vector3(-2.7, 2.2, -3.0)).cilindro(0.42, 0.34, 4.2, 6, tij.darkened(0.12))
	m.tex().em(Vector3(-2.7, 0.75, -1.93)).caixa(Vector3(1.0, 0.75, 0.1), Color("#1c1210"))
	# Fole
	m.tex("gaia_madeira_casa", 0.35).em(Vector3(-4.0, 0.7, -1.7), Vector3(0, 40, 0)).caixa(Vector3(0.7, 0.14, 1.0), mad)
	m.tex("comum_couro_marrom").em(Vector3(-4.0, 0.9, -1.7), Vector3(8, 40, 0)).caixa(Vector3(0.6, 0.3, 0.9), Color("#7a3a26"), 0.9)
	m.tex("gaia_madeira_casa", 0.35).em(Vector3(-4.0, 1.1, -1.7), Vector3(14, 40, 0)).caixa(Vector3(0.7, 0.1, 1.0), mad)
	# Bigorna sobre o toco
	var ferro := Color("#5a5f6a") if Jogo.tem_upgrade("bigorna") else Color("#4a4642")
	m.tex("gaia_madeira_casa", 0.35).em(Vector3(-0.8, 0.05, -0.9)).cilindro(0.42, 0.38, 0.5, 8, Color("#8a5a34"))
	m.tex("gaia_forja_bigorna-ferro", 0.3).em(Vector3(-0.8, 0.66, -0.9)).caixa(Vector3(0.5, 0.24, 0.32), ferro, 0.7)
	m.tex("gaia_forja_bigorna-ferro", 0.3).em(Vector3(-0.8, 0.86, -0.9)).caixa(Vector3(0.95, 0.2, 0.42), ferro.lightened(0.1))
	m.tex("gaia_forja_bigorna-ferro", 0.3).em(Vector3(-1.25, 0.88, -0.9), Vector3(0, 0, 90)).cilindro(0.13, 0.0, 0.5, 6, ferro.lightened(0.1))
	if Jogo.tem_upgrade("bigorna"): m.tex("gaia_forja_bigorna-ferro", 0.3).em(Vector3(-0.35, 0.88, -0.9), Vector3(0, 0, -90)).cilindro(0.13, 0.0, 0.5, 6, ferro.lightened(0.1))
	# Barril de têmpera
	m.tex("gaia_prop_barril", 0.15, Vector2(1.3, 0.85)).em(Vector3(1.0, 0.05, -1.5)).cilindro(0.42, 0.46, 0.85, 9, mad.lightened(0.1), Color("#4a90b8"))
	m.tex("gaia_forja_bigorna-ferro", 0.3).em(Vector3(1.0, 0.25, -1.5)).cilindro(0.47, 0.48, 0.08, 9, ferro)
	m.tex("gaia_forja_bigorna-ferro", 0.3).em(Vector3(1.0, 0.68, -1.5)).cilindro(0.48, 0.49, 0.08, 9, ferro)
	# Bancada
	m.tex("gaia_madeira_casa", 0.35).em(Vector3(3.0, 0.85, -3.0)).caixa(Vector3(2.4, 0.14, 1.0), mad.lightened(0.2))
	for x: float in [1.95, 4.05]: m.tex("gaia_madeira_casa", 0.35).em(Vector3(x, 0.42, -3.0)).caixa(Vector3(0.14, 0.84, 0.8), mad)
	m.tex("gaia_forja_bigorna-ferro", 0.3).em(Vector3(2.4, 0.98, -3.0), Vector3(0, 30, 0)).caixa(Vector3(0.5, 0.06, 0.12), ferro)
	m.tex().em(Vector3(3.3, 1.0, -2.9), Vector3(0, -20, 0)).caixa(Vector3(0.12, 0.1, 0.6), Color("#c9a060"))
	if Jogo.tem_upgrade("bancada"):
		m.tex("gaia_forja_bigorna-ferro", 0.3).em(Vector3(3.7, 1.15, -3.1)).caixa(Vector3(0.4, 0.5, 0.4), ferro)
		m.tex("gaia_forja_bigorna-ferro", 0.3).em(Vector3(3.7, 1.5, -3.1), Vector3(0, 0, 90)).cilindro(0.04, 0.04, 0.5, 5, ferro.lightened(0.2))
	# Baú
	m.tex("gaia_prop_bau", 0.0, Vector2(1.1, 0.55)).em(Vector3(3.6, 0.35, 0.3)).caixa(Vector3(0.7, 0.55, 1.1), Color("#8a5a34"))
	m.tex("gaia_prop_bau", 0.0, Vector2(2.2, 0.8)).em(Vector3(3.6, 0.7, 0.3)).caixa(Vector3(0.72, 0.2, 1.12), Color("#a06a3e"), 0.85)
	# Cama(s)
	for i in (2 if Jogo.tem_upgrade("quartos") else 1):
		m.tex("gaia_madeira_casa", 0.35).em(Vector3(3.6, 0.3, 2.1) if i == 0 else Vector3(-3.6, 0.3, 1.9)).caixa(Vector3(1.0, 0.3, 1.9), mad)
		m.tex().em(Vector3(3.6, 0.5, 2.2) if i == 0 else Vector3(-3.6, 0.5, 2.0)).caixa(Vector3(0.9, 0.14, 1.6), Color("#2f6fd0") if i == 0 else Color("#a05a3a"))
		m.tex().em(Vector3(3.6, 0.55, 1.35) if i == 0 else Vector3(-3.6, 0.55, 1.15)).caixa(Vector3(0.7, 0.16, 0.35), Color("#f4ead4"))
	# Secador de couro (do lado de fora)
	for x: float in [-7.4, -5.8]:
		m.tex("gaia_madeira_casa", 0.35).em(Vector3(x, 0, -0.6)).cilindro(0.06, 0.05, 2.0, 5, mad)
	for y: float in [1.0, 1.9]: m.tex("gaia_madeira_casa", 0.35).em(Vector3(-6.6, y, -0.6)).caixa(Vector3(1.8, 0.07, 0.07), mad)
	# Vitrine
	var lv := 3.0 if Jogo.tem_upgrade("vitrine") else 2.0
	m.tex("gaia_madeira_casa", 0.35).em(Vector3(7.0, 0.5, 1.0)).caixa(Vector3(0.9, 1.0, lv), mad.lightened(0.12))
	m.tex().em(Vector3(7.0, 1.04, 1.0)).caixa(Vector3(1.1, 0.08, lv + 0.2), Color("#c9a060") if lv < 3 else Color("#dfe6ee"))
	for z: float in [1.0 - lv * 0.5, 1.0 + lv * 0.5]: m.tex("gaia_madeira_casa", 0.35).em(Vector3(6.6, 0, z)).cilindro(0.05, 0.05, 2.5, 5, mad)
	for i in int(lv * 2): m.tex().em(Vector3(7.05, 2.5, 1.0 - lv * 0.5 + 0.25 + i * 0.5), Vector3(0, 0, -14)).caixa(Vector3(1.4, 0.05, 0.5), Color("#2f6fd0") if i % 2 == 0 else Color("#fff4e0"))
	if Jogo.tem_upgrade("encantamento"):
		m.tex("gaia_pedra_cinza-quente", 0.35).em(Vector3(-6.6, 0.05, -3.6)).cilindro(1.1, 1.0, 0.16, 9, Color("#8a90a0"))
		m.tex().em(Vector3(-6.6, 0.2, -3.6)).cilindro(0.3, 0.5, 0.8, 6, Color("#6a5a9a"), Color("#c9d2dc"))
		for i in 4: m.tex().em(Vector3(-6.6 + cos(i * PI / 2) * 0.9, 0.2, -3.6 + sin(i * PI / 2) * 0.9)).cilindro(0.08, 0.0, 0.5, 4, Color("#bfe7ee"))
	if Jogo.tem_upgrade("laboratorio"):
		m.tex().em(Vector3(6.6, 0.1, -3.0)).cilindro(0.35, 0.65, 0.35, 8, Color("#3a3634"))
		m.tex().em(Vector3(6.6, 0.4, -3.0)).cilindro(0.65, 0.6, 0.5, 8, Color("#4a4642"), Color("#6fbf5a"))
		m.tex("gaia_madeira_casa", 0.35).em(Vector3(8.0, 0.6, -3.4)).caixa(Vector3(0.9, 1.2, 0.5), mad)
		for i in 3: m.tex().em(Vector3(7.75 + i * 0.25, 1.2, -3.4)).cilindro(0.08, 0.04, 0.26, 6, [Color("#d84a4a"), Color("#5a7ae0"), Color("#8a4fc0")][i])
	m.no(self)
	Estruturas.barrar_camera(self)
	var brasa := MeshInstance3D.new()
	var boca := QuadMesh.new()
	boca.size = Vector2(0.86, 0.6)
	brasa.mesh = boca
	brasa.position = Vector3(-2.7, 0.72, -1.87)
	brasa.material_override = Malha.brilhante(Color.WHITE).duplicate()
	brasa.material_override.albedo_texture = load("res://recursos/texturas/gaia/gaia_forja_fogo_01.png")
	brasa.material_override.uv1_scale = Vector3(1.1, 0.8, 1)
	_brasa = brasa.material_override
	add_child(brasa)
	luz = OmniLight3D.new()
	luz.light_color = Color("#ff9a4a")
	luz.light_energy = 2.0
	luz.omni_range = 7.5
	luz.position = Vector3(-2.4, 1.2, -1.2)
	add_child(luz)
	var fogo := Efeitos.rastro_continuo(Color("#ffb040"), 10, 0.6, 1.4, 0.13)
	fogo.position = Vector3(-2.7, 0.6, -1.85)
	add_child(fogo)
	var fum := Efeitos.rastro_continuo(Color("#8a8078"), 14, 4.0, 1.5, 0.5, -0.4)
	fum.position = Vector3(-2.7, 6.4, -3.0)
	add_child(fum)
	Estruturas.parede(self, Vector3(0, 1.5, -3.8), Vector3(9.4, 3, 0.3))
	Estruturas.parede(self, Vector3(-2.7, 1, -2.7), Vector3(2.0, 2, 1.7))
	Estruturas.parede(self, Vector3(3.0, 0.5, -3.0), Vector3(2.4, 1, 1.0))
	Estruturas.parede(self, Vector3(-0.8, 0.5, -0.9), Vector3(0.9, 1, 0.5))
	Estruturas.parede(self, Vector3(1.0, 0.5, -1.5), Vector3(0.8, 1, 0.8))
	Estruturas.parede(self, Vector3(3.6, 0.4, 0.3), Vector3(0.8, 0.8, 1.2))
	Estruturas.parede(self, Vector3(3.6, 0.3, 2.1), Vector3(1.0, 0.6, 1.9))
	Estruturas.parede(self, Vector3(7.0, 0.6, 1.0), Vector3(0.9, 1.2, lv))
	for x: float in [-4.4, 4.4]: Estruturas.parede(self, Vector3(x, 1.5, 3.0), Vector3(0.3, 3, 0.3))

func _estacoes() -> void:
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
	luz.light_energy = (0.55 if not Jogo.de_noite() else 1.1) + sin(_luz_t * 9.0) * 0.07 + sin(_luz_t * 23.0) * 0.05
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
				var c: Cliente = load("res://cenas/cliente.tscn").instantiate()
				Jogo.mundo.add_child(c)
				c.comecar(global_position)
