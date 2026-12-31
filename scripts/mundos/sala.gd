class_name Sala
extends Node3D
## O lado de dentro de uma casa ou taverna: uma malha só, três luzes sem sombra e a gente que está ali agora.
## Fica 200 m abaixo da rua. Enquanto o jogador está dentro, a rua inteira para de ser desenhada.

const FUNDO := -200.0

var porta: PortaCasa
var id := ""
var def := {}
var aberta := false
var alarme := false             ## alguém viu roubo ou briga: o guarda espera na rua
var piso := FUNDO
var meia := Vector2(4.2, 3.6)
var alto := 3.3
var postos: Array = []          ## {p, olha, gesto, y}: onde cada um fica
var fixos := {}                 ## morador -> índice do posto
var camas: Array = []
var _onde := {}                 ## quem já escolheu um posto
var _fila: Array[Callable] = []
var _m := Malha.new()
var _casca: Node3D
var _vidro: StandardMaterial3D
var _luzes: Array = []
var _some: Array = []
var _dormem: Array = []         ## bichos da rua, parados enquanto ninguém os vê
var _entrada := Vector3.ZERO    ## chão logo depois da porta
var _t := 0.0
var _papo := 4.0
var _porta_livre := 1.2
var _prata := false
var _mad := Color("#8f5f3a")
var _tab := "gaia_madeira_casa"

## Chão e limite: numa casa é tudo plano; a caverna tem relevo e parede torta.
func chao(_x: float, _z: float) -> float: return piso
func fora_dela(_p: Vector3) -> bool: return false
func falta() -> bool: return not _fila.is_empty()
func adiantar() -> void: if not _fila.is_empty(): (_fila.pop_front() as Callable).call()
func ponto(p: Vector3) -> Vector3: return _casca.transform * p

func preparar() -> void:
	visible = false
	_prata = Jogo.mundo.id == "mercurio"
	if _prata: _mad = Color("#a08f86"); _tab = "mercurio_madeira_meio-prateada"
	var taverna: bool = def.tipo == "taverna"
	if taverna: meia = Vector2(6.2, 5.0); alto = 4.0
	_entrada = Vector3(-2.2 if taverna else 1.3, 0, meia.y)
	_casca = Node3D.new(); add_child(_casca)
	var g := porta.global_transform
	_casca.position = Vector3(g.origin.x, FUNDO, g.origin.z)
	_casca.rotation.y = g.basis.get_euler().y
	_fila = [_paredes, _teto_e_porta]
	_fila.append_array([_balcao, _mesas, _palco, _lareira.bind(Vector3(0.6, 0, -meia.y), 0.0), _lustre.bind(Vector3(0.8, alto - 0.95, 0.4), 0.75)] if taverna else [_quarto, _cozinha, _lareira.bind(Vector3(-meia.x, 0, -0.5), 90.0), _lustre.bind(Vector3(-0.6, alto - 0.8, 0.3), 0.42)])
	_fila.append_array([_furtos, func() -> void: _m.no(_casca).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _m = null])

# ---------------------------------------------------------------- casca
func _paredes() -> void:
	var m := _m; var x := meia.x; var z := meia.y; m.varia = 0.03
	m.tex(_tab, 0.7)
	var n := int(x * 2.0 / 0.42)
	for i in n:
		var l := x * 2.0 / n
		m.em(Vector3(-x + l * (i + 0.5), -0.05, 0)).caixa(Vector3(l - 0.012, 0.1, z * 2.0), _mad.darkened(0.12 + 0.10 * absf(sin(i * 2.7))))
	Estruturas.parede(_casca, Vector3(0, -0.5, 0), Vector3(x * 2 + 2, 1.0, z * 2 + 2))
	Estruturas.parede(_casca, Vector3(0, alto + 0.5, 0), Vector3(x * 2 + 2, 1.0, z * 2 + 2))
	m.sombras = [[0.0, 1.3, 0.34], [alto, alto - 1.1, 0.38]]
	for q: Array in [[Vector3(0, 0, -z), Vector3(x * 2, alto, 0.3), Vector3(0, 0, -0.15)], [Vector3(0, 0, z), Vector3(x * 2, alto, 0.3), Vector3(0, 0, 0.15)], [Vector3(-x, 0, 0), Vector3(0.3, alto, z * 2), Vector3(-0.15, 0, 0)], [Vector3(x, 0, 0), Vector3(0.3, alto, z * 2), Vector3(0.15, 0, 0)]]:
		m.tex(Casas.CLARA if _prata else Casas.REBOCO, 0.4)
		m.em(q[0] + q[2] + Vector3(0, alto * 0.5, 0)).caixa(q[1], Color("#e6dcc8") if _prata else Color("#e2cda2"))
		Estruturas.parede(_casca, q[0] + q[2] + Vector3(0, alto * 0.5, 0), q[1])
		# Lambri de tábua até a altura do peito e a régua por cima.
		var de_lado: bool = q[1].x < 1.0
		m.tex(_tab, 0.7)
		m.em(q[0] + Vector3(0, 0.5, 0)).caixa(Vector3(0.06 if de_lado else q[1].x, 1.0, q[1].z if de_lado else 0.06), _mad.darkened(0.22))
		m.em(q[0] + Vector3(0, 1.03, 0)).caixa(Vector3(0.13 if de_lado else q[1].x, 0.08, q[1].z if de_lado else 0.13), _mad.darkened(0.05))
	m.sombras = []
	m.tex(_tab, 0.7)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 0.0, 1.0]: Obra.bloco(m, Vector3(x * sx, 0, z * sz), Vector3(0.28, alto, 0.28), _mad.darkened(0.3), 0.04)

func _teto_e_porta() -> void:
	var m := _m; var x := meia.x; var z := meia.y
	m.tex(_tab, 0.7).em(Vector3(0, alto + 0.05, 0)).caixa(Vector3(x * 2, 0.1, z * 2), _mad.darkened(0.45))
	var n := 4 if def.tipo == "taverna" else 3
	for i in n:
		var zz := lerpf(-z, z, (i + 0.5) / n)
		m.em(Vector3(0, alto - 0.13, zz)).caixa(Vector3(x * 2, 0.24, 0.22), _mad.darkened(0.28))
		for s: float in [-1.0, 1.0]: Obra.viga_de(m, Vector3(x * s, alto - 0.95, zz), Vector3((x - 0.75) * s, alto - 0.2, zz), 0.14, _mad.darkened(0.25))
	# A porta por dentro: batente, tábuas, ferragem.
	var p := _entrada + Vector3(0, 0, -0.03)
	m.em(p + Vector3(0, 1.08, 0)).caixa(Vector3(1.36, 2.3, 0.10), _mad.darkened(0.35))
	for i in 4: m.em(p + Vector3(-0.42 + 0.28 * i, 1.04, -0.05)).caixa(Vector3(0.265, 2.08, 0.07), Color("#c8743a").darkened(0.12 * (i % 2)) if _prata else Color("#7d4a2a").darkened(0.12 * (i % 2)))
	m.tex("comum_metal_ferro", 0.5)
	for y: float in [0.45, 1.65]: m.em(p + Vector3(-0.1, y, -0.095)).caixa(Vector3(0.95, 0.08, 0.02), Color("#5a5f6a"))
	m.em(p + Vector3(0.42, 1.05, -0.11)).bola(0.05, 7, 5, Color("#d8a83a"))
	Moveis.por(m, "tapete", _entrada + Vector3(0, 0.01, -0.95), 0.0, Vector3(0.8, 1, 0.6), _mad, Color(def.pano))
	var inter := Interagivel.criar(_casca, _entrada + Vector3(0, 1.0, -0.3), "Sair para a rua", sair, 1.7); inter.prioridade = 1.0
	# Janelas: o vidro muda com a hora, por isso é malha à parte.
	var v := Malha.new()
	for q: Array in ([[Vector3(x, 1.75, 1.6), -90.0], [Vector3(x, 1.75, -1.0), -90.0], [Vector3(2.6, 1.75, z), 180.0]] if def.tipo == "taverna" else [[Vector3(x, 1.7, 0.6), -90.0], [Vector3(-2.2, 1.7, z), 180.0]]):
		var b := Basis(Vector3.UP, deg_to_rad(q[1])); var c: Vector3 = q[0]; var r := Vector3(0, q[1], 0)
		v.em(c + b * Vector3(0, 0, 0.012), r).caixa(Vector3(0.96, 1.06, 0.02), Color.WHITE)
		m.tex(_tab, 0.7)
		for s: float in [-1.0, 1.0]:
			m.em(c + b * Vector3(0.52 * s, 0, 0.05), r).caixa(Vector3(0.10, 1.26, 0.12), _mad.darkened(0.15)); m.em(c + b * Vector3(0, 0.58 * s, 0.05), r).caixa(Vector3(1.14, 0.10, 0.14), _mad.darkened(0.15))
		m.em(c + b * Vector3(0, 0, 0.03), r).caixa(Vector3(0.05, 1.1, 0.05), _mad.darkened(0.2)); m.em(c + b * Vector3(0, 0, 0.03), r).caixa(Vector3(1.0, 0.05, 0.05), _mad.darkened(0.2))
		_movel("cortina", c + b * Vector3(0, 0.02, 0.14), q[1], Vector3(1.05, 1.1, 1.0), false)
	_vidro = StandardMaterial3D.new(); _vidro.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var mv := v.no(_casca); mv.material_override = _vidro; mv.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _movel(nome: String, p: Vector3, giro := 0.0, esc := Vector3.ONE, solido := true) -> void:
	Moveis.por(_m, nome, p, giro, esc, _mad, Color(def.pano))
	if not solido: return
	var t := Moveis.tamanho(nome) * esc
	Estruturas.parede(_casca, p + Vector3(0, t.y * 0.5, 0), t * Vector3(0.94, 1, 0.94), giro)

func _luz(p: Vector3, c: Color, e: float, alcance: float, treme: float) -> void:
	var l := OmniLight3D.new(); l.position = p; l.light_color = c; l.light_energy = e; l.omni_range = alcance; l.omni_attenuation = 0.9; l.shadow_enabled = false
	_casca.add_child(l); _luzes.append([l, e, treme])

func _lareira(p: Vector3, giro: float) -> void:
	var m := _m; var b := Basis(Vector3.UP, deg_to_rad(giro)); var r := Vector3(0, giro, 0); var c := Color("#8b8178")
	var k := 1.35 if def.tipo == "taverna" else 1.0
	m.tex(Casas.PEDRA, 0.5)
	for s: float in [-1.0, 1.0]: Obra.bloco(m, p + b * Vector3(0.68 * k * s, 0, 0.36), Vector3(0.36, 1.25 * k, 0.72) if giro == 0.0 else Vector3(0.72, 1.25 * k, 0.36), c, 0.04)
	m.em(p + b * Vector3(0, 0.05, 0.42), r).caixa(Vector3(1.75 * k, 0.12, 0.95), c.darkened(0.15))
	m.em(p + b * Vector3(0, 0.62 * k, 0.05), r).caixa(Vector3(1.1 * k, 1.25 * k, 0.1), Color("#2a2220"))
	m.em(p + b * Vector3(0, alto * 0.5 + 0.7 * k, 0.30), r).caixa(Vector3(1.35 * k, alto - 1.4 * k, 0.60), c.lightened(0.04))
	m.tex(_tab, 0.7).em(p + b * Vector3(0, 1.32 * k, 0.42), r).caixa(Vector3(1.95 * k, 0.15, 0.92), _mad.darkened(0.2))
	for i in 3: m.em(p + b * Vector3(-0.16 + 0.16 * i, 0.18, 0.38), r + Vector3(0, 24 * (i - 1), 0)).caixa(Vector3(0.13, 0.13, 0.6), Color("#4a2e1e"))
	m.brasa()
	for i in 7: m.em(p + b * Vector3((-0.30 + 0.10 * i) * k, 0.22, 0.36 + 0.06 * sin(i * 2.4)), Vector3(8 * sin(i * 1.7), giro + 40 * i, 9 * cos(i * 2.2))).prisma([[0.0, 0.09, 0.07, 0.02], [0.16, 0.07, 0.06, 0.02], [(0.34 + 0.16 * absf(sin(i * 1.9))) * k, 0.004, 0.004, 0.001]], Color("#ffb23a") if i % 2 else Color("#ff7420"))
	m.tex()
	for q: Array in [["vela", -0.6], ["frasco", 0.2], ["vela", 0.62]]: Moveis.por(m, q[0], p + b * Vector3(float(q[1]) * k, 1.40 * k, 0.45), giro, Vector3.ONE, _mad)
	Estruturas.parede(_casca, p + b * Vector3(0, 1.2, 0.36), Vector3(1.8 * k, 2.4, 0.9), giro)
	_luz(p + b * Vector3(0, 0.85, 1.0), Color("#ff9a4a"), 1.5 * k, 6.5 * k, 1.0)

func _lustre(p: Vector3, r: float) -> void:
	var m := _m; m.tex("comum_metal_ferro", 0.5)
	m.em(p + Vector3(0, 0.45, 0)).caixa(Vector3(0.03, 0.95, 0.03), Color("#4a4e58"))
	m.tex(_tab, 0.7)
	for i in 10:
		var a := TAU * i / 10.0
		m.em(p + Vector3(cos(a) * r, 0, sin(a) * r), Vector3(0, -rad_to_deg(a), 0)).caixa(Vector3(0.09, 0.09, r * 0.68), _mad.darkened(0.2))
	for i in 2: m.em(p, Vector3(0, 90 * i, 0)).caixa(Vector3(r * 2, 0.06, 0.06), _mad.darkened(0.3))
	for i in 5:
		var a := TAU * i / 5.0; var q := p + Vector3(cos(a) * r, 0.05, sin(a) * r)
		m.tex().em(q).cilindro(0.035, 0.032, 0.12, 6, Color("#f4e8cc")); m.brasa().em(q + Vector3(0, 0.12, 0)).prisma([[0.0, 0.016, 0.016, 0.004], [0.04, 0.02, 0.02, 0.005], [0.11, 0.002, 0.002, 0.0005]], Color("#ffd27a")); m.tex()
	_luz(p - Vector3(0, 0.25, 0), Color("#ffd9a0"), 1.15 if r < 0.6 else 1.5, 8.0 if r < 0.6 else 11.0, 0.25)

# ---------------------------------------------------------------- casa
func _quarto() -> void:
	var q: Array = [[Vector3(2.95, 0, -3.0), 0.0], [Vector3(0.55, 0, -3.0), 0.0], [Vector3(3.6, 0, -0.95), 90.0]]
	for i in int(def.get("camas", 1)):
		_movel("cama", q[i][0], q[i][1])
		var deita: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, deg_to_rad(q[i][1]))
		camas.append({"p": q[i][0], "olha": q[i][0] + deita, "gesto": "dormir", "y": 0.0})
	_movel("bau", Vector3(2.0, 0, -1.7), 0.0); Moveis.por(_m, "bau_tampa", Vector3(2.0, 0.34, -1.93), 0.0, Vector3.ONE, _mad)
	_movel("tapete_redondo", Vector3(1.6, 0.01, -0.9), 0.0, Vector3.ONE, false)
	_movel("quadro", Vector3(1.8, 1.55, -meia.y + 0.05), 0.0, Vector3.ONE, false)
	_movel("armario", Vector3(meia.x - 0.32, 0, 2.3), -90.0)
	_movel("cabideiro", Vector3(2.5, 0, 3.15), 180.0)

func _cozinha() -> void:
	_movel("tapete", Vector3(-1.1, 0.01, 0.9), 0.0, Vector3(1.5, 1, 1.5), false)
	_movel("mesa", Vector3(-1.1, 0, 0.9), 0.0)
	for s: float in [-1.0, 1.0]:
		_movel("cadeira", Vector3(-1.1 + 0.72 * s, 0, 0.9), -90.0 * s, Vector3.ONE, false)
		postos.append({"p": Vector3(-1.1 + 0.70 * s, 0, 0.9), "olha": Vector3(-1.1, 0, 0.9), "gesto": "sentado", "y": 0.0})
	postos.append({"p": Vector3(-2.6, 0, -1.4), "olha": Vector3(-4, 0, -0.6), "gesto": "cintura", "y": 0.0})
	postos.append({"p": Vector3(0.6, 0, -0.6), "olha": Vector3(-1, 0, 0.9), "gesto": "cruzados", "y": 0.0})
	for q: Array in [["pao", 0.1, 0.55], ["caneca", 0.2, 0.95], ["caneca", -0.2, 1.2], ["queijo", -0.08, 0.9], ["vela", 0.05, 1.35]]: Moveis.por(_m, q[0], Vector3(-1.1 + float(q[1]), 0.76, q[2]), 40.0 * float(q[2]), Vector3.ONE, _mad)
	_movel("estante", Vector3(-1.4, 0, -meia.y + 0.24), 0.0)
	_movel("barril", Vector3(-3.6, 0, 3.0), 0.0, Vector3.ONE * 0.8); _movel("saco", Vector3(-2.75, 0, 3.15), 30.0)
	_movel("cesto", Vector3(-3.75, 0, 2.2), 0.0); _movel("lenha", Vector3(-3.6, 0, -2.35), 90.0, Vector3.ONE * 0.8)
	_movel("prateleira", Vector3(-3.0, 1.75, -meia.y + 0.12), 0.0, Vector3.ONE, false)
	for i in 3: Moveis.por(_m, ["frasco", "ervas", "livros"][i], Vector3(-3.3 + 0.3 * i, 2.02, -meia.y + 0.15), 0.0, Vector3.ONE * 0.9, _mad)
	_movel("planta", Vector3(0.0, 0, 3.1), 0.0)
	if def.get("loja", false):
		_movel("bancada", Vector3(0.9, 0, 0.7), 90.0); Moveis.por(_m, "balanca", Vector3(0.9, 1.01, 0.4), 90.0, Vector3.ONE, _mad); Moveis.por(_m, "moedas", Vector3(0.85, 1.01, 1.0), 0.0, Vector3.ONE * 1.6, _mad)

# ---------------------------------------------------------------- taverna
func _balcao() -> void:
	var m := _m; var x := -3.5
	m.tex(_tab, 0.7)
	m.em(Vector3(x, 0.5, -1.4)).caixa(Vector3(0.55, 1.0, 4.4), _mad.darkened(0.15)); m.em(Vector3(x, 1.05, -1.4)).caixa(Vector3(0.80, 0.1, 4.65), _mad.lightened(0.05))
	for i in 6: m.em(Vector3(x + 0.29, 0.5, -3.35 + 0.78 * i)).caixa(Vector3(0.05, 0.86, 0.09), _mad.darkened(0.35))
	Estruturas.parede(_casca, Vector3(x, 0.55, -1.4), Vector3(0.8, 1.1, 4.6))
	for i in 3: _movel("estante", Vector3(-meia.x + 0.24, 0, -3.6 + 1.3 * i), 90.0)
	for i in 3: _movel("barril", Vector3(-5.6 + 0.95 * i, 0, 2.05), 0.0)
	Moveis.por(m, "barril", Vector3(-5.1, 1.0, 2.05), 20.0, Vector3.ONE * 0.85, _mad)
	for i in 8: Moveis.por(m, ["caneca", "frasco", "caneca", "pao", "caneca", "queijo", "frasco", "caneca"][i], Vector3(x + 0.12 * sin(i * 2.1), 1.10, -3.3 + 0.52 * i), 50.0 * i, Vector3.ONE * 1.15, _mad)
	for i in 3: _movel("banqueta", Vector3(x + 0.85, 0, -2.9 + 1.25 * i), 0.0)
	fixos[def.dono] = postos.size()
	postos.append({"p": Vector3(-4.55, 0, -1.3), "olha": Vector3(0, 0, -1.0), "gesto": "cintura", "y": 0.0})
	Interagivel.criar(_casca, Vector3(x + 0.45, 1.0, -1.0), func() -> String: return "Comer e beber (6 ouro)" if aberta and not alarme else "", _comer, 1.5)
	Interagivel.criar(_casca, Vector3(x + 0.45, 1.0, 0.55), func() -> String: return "Pagar uma rodada para a casa (20 ouro)" if aberta and not alarme and gente().size() > 2 and int(Jogo.d.get("rodada", 0)) != int(Jogo.d.dia) else "", _rodada, 1.4)

func _mesas() -> void:
	for c: Vector2 in [Vector2(-0.6, -0.9), Vector2(2.6, 0.3), Vector2(-0.4, 2.3), Vector2(3.9, 3.1)]:
		_movel("mesa_redonda", Vector3(c.x, 0, c.y), 0.0)
		Moveis.por(_m, "vela", Vector3(c.x, 0.78, c.y), 0.0, Vector3.ONE, _mad)
		for i in 3:
			var a := TAU * i / 3.0 + c.x; var p := Vector3(c.x + cos(a) * 0.95, 0, c.y + sin(a) * 0.95)
			_movel("banqueta", p, 0.0, Vector3.ONE, false)
			Moveis.por(_m, "caneca" if i else "pao", Vector3(c.x + cos(a) * 0.36, 0.78, c.y + sin(a) * 0.36), 70.0 * i, Vector3.ONE, _mad)
			if i < 2: postos.append({"p": p, "olha": Vector3(c.x, 0, c.y), "gesto": "sentado", "y": 0.0})
	_movel("tapete", Vector3(0.8, 0.01, 0.9), 0.0, Vector3(2.2, 1, 2.0), false)
	_movel("cabideiro", Vector3(-3.7, 0, 4.4), 0.0); _movel("lenha", Vector3(2.3, 0, -4.4), 0.0)
	postos.append({"p": Vector3(-0.9, 0, 4.1), "olha": Vector3(3.5, 0, -3), "gesto": "cruzados", "y": 0.0})

func _palco() -> void:
	var c := Vector3(4.55, 0, -3.5)
	_m.tex(_tab, 0.7)
	for i in 7: _m.em(c + Vector3(-1.38 + 0.46 * i, 0.12, 0)).caixa(Vector3(0.45, 0.24, 2.7), _mad.darkened(0.06 * (i % 3)))
	Estruturas.parede(_casca, c + Vector3(0, 0.12, 0), Vector3(3.2, 0.24, 2.7))
	for i in 3: _movel("cortina", c + Vector3(-1.0 + 1.1 * i, 1.4, -1.38), 0.0, Vector3(1.0, 1.9, 1.0), false)
	_movel("barril", c + Vector3(1.15, 0.24, -0.6), 0.0, Vector3.ONE * 0.8); _movel("banqueta", c + Vector3(-0.95, 0.24, -0.4), 0.0)
	for q: float in [-1.4, 1.4]: _movel("braseiro", c + Vector3(q, 0.24, 1.05), 0.0, Vector3.ONE * 0.7, false)
	fixos["lino"] = postos.size(); fixos["melina"] = postos.size()
	postos.append({"p": c + Vector3(0, 0, 0.35), "olha": Vector3(1.5, 0, 2.0), "gesto": "tocar", "y": 0.24})
	_luz(c + Vector3(-0.2, 2.3, 1.7), Color("#ffb878"), 1.1, 5.5, 0.15)

func _comer() -> void:
	if int(Jogo.d.ouro) < 6: Som.tocar("nao"); Jogo.avisar("Faltam moedas."); return
	Jogo.ganhar_ouro(-6); Jogo.jogador.curar(Evolucao.vida_max() * 0.35); Jogo.jogador.folego = 100.0
	Jogo.avisar("Guisado quente e pão. O corpo agradece.")

func _rodada() -> void:
	if int(Jogo.d.ouro) < 20: Som.tocar("nao"); Jogo.avisar("Faltam moedas."); return
	Jogo.ganhar_ouro(-20); Jogo.d.rodada = int(Jogo.d.dia); Som.tocar("moeda")
	var i := 0
	for n: Npc in gente():
		Gente.lembrar(n.id, "rodada")
		if i < 3: n.dizer(["À sua saúde!", "Essa forja vai longe!", "Mais uma, Zefa!" if def.dono == "zefa" else "Mais uma, Ênio!"][i], "alegre")
		i += 1

# ---------------------------------------------------------------- furto
func _furtos() -> void:
	var onde: Array = [Vector3(-3.5, 1.0, 0.95), Vector3(-5.9, 1.2, -2.3)] if def.tipo == "taverna" else [Vector3(-1.4, 1.0, -3.2), Vector3(3.6, 1.0, 2.2), Vector3(2.0, 0.5, -1.6)]
	for i in def.furto.size(): Interagivel.criar(_casca, onde[i], _rotulo_furto.bind(i), roubar.bind(i), 1.35)

func _ja(i: int) -> bool: return int(Jogo.d.get("gavetas", {}).get("%s/%d" % [id, i], 0)) == int(Jogo.d.dia)

## Quem está acordado, de frente e perto o bastante para notar.
func olheiros() -> Array:
	var j: Jogador = Jogo.jogador
	return gente().filter(func(n: Npc) -> bool:
		var d := j.global_position - n.global_position
		return n.vivo() and not n.dormindo() and not Par.segue(n.id) and (n.angulo(d) < 1.25 or d.length() < 1.6) and d.length() < 9.0)

func _rotulo_furto(i: int) -> String:
	if not aberta or _ja(i): return ""
	var v := olheiros()
	return "Roubar: %s (%s)" % [def.furto[i][2], "ninguém vendo" if v.is_empty() else "%s está vendo" % v[0].def.nome]

func roubar(i: int) -> void:
	var v := olheiros(); var f: Array = def.furto[i]
	if not Jogo.d.has("gavetas"): Jogo.d.gavetas = {}
	Jogo.d.gavetas["%s/%d" % [id, i]] = int(Jogo.d.dia)
	if f[0] == "ouro": Jogo.ganhar_ouro(int(f[1]))
	else: Jogo.dar(f[0], int(f[1]))
	Som.tocar("pegar")
	if v.is_empty():
		Gente.lembrar(def.dono, "sumiu")
		Jogo.avisar("Ninguém viu. Mas vão dar falta."); return
	alarme = true
	Gente.lembrar(def.dono, "roubou")
	for n: Npc in v:
		if n.id != def.dono: Gente.lembrar(n.id, "viu_roubar")
		n.reacao.flagrou()
	for n: Npc in gente(): if n.id == def.dono and not n in v and n.vivo(): n.reacao.flagrou()

# ---------------------------------------------------------------- entrar e sair
func gente() -> Array: return get_children().filter(func(n: Node) -> bool: return n is Npc and not n.is_queued_for_deletion())

func abrir() -> void:
	aberta = true; alarme = false; visible = true; _porta_livre = _t + 1.2
	Jogo.mundo.sala = self
	_some.clear()
	# A rua some peça por peça, e não o mundo inteiro: efeito, número e queda novos nascem no mundo e têm de aparecer.
	for n in Jogo.terra.get_children() + Jogo.mundo.get_children():
		if n is Node3D and n != self and n != Jogo.jogador and n != Jogo.mundo and n.visible: _some.append(n); n.visible = false
	_dormem = get_tree().get_nodes_in_group("alvo").filter(func(n: Node) -> bool: return n is Mob and not is_ancestor_of(n))
	_dormem.append_array(get_tree().get_nodes_in_group("chefe").filter(func(n: Node) -> bool: return not is_ancestor_of(n)))
	for n: Node in _dormem: n.process_mode = Node.PROCESS_MODE_DISABLED
	Jogo.terra.set_process(false)
	Ambiente.na_sala = true
	Jogo.mundo.ambiente.pintar()
	_pintar()
	for n in Jogo.mundo.get_children():
		if n is Npc and not n.is_queued_for_deletion() and (n.lugar == id or Par.segue(n.id)): receber(n, not Par.segue(n.id))
	var j: Jogador = Jogo.jogador
	j.velocity = Vector3.ZERO
	_por_jogador(ponto(_entrada + Vector3(0, 0.05, -1.7)), _casca.rotation.y)
	Som.laco("fogo", 0.10)
	Caderno.anotar("lugar", "dentro_" + id, "Entrei: %s." % def.nome, false)
	Jogo.avisar(str(def.nome))

func _por_jogador(p: Vector3, gui: float) -> void:
	var j: Jogador = Jogo.jogador
	j.global_position = p; j.rotation.y = gui
	j.camera.guinada = gui; j.camera.inclina = -0.22; j.camera._fuga = Vector2.ZERO; j.camera._desv = Vector2.ZERO
	j.camera.global_position = p + Vector3.UP * CameraJogador.ALTURA
	j.alvo_travado = null

func sair() -> void:
	Som.tocar("madeira", 0.7)
	Jogo.principal.passar_porta(func() -> void:
		var briga := alarme
		fechar()
		_por_jogador(porta.fora() + Vector3.UP * 0.1, porta.global_transform.basis.get_euler().y + PI)
		if briga: _chamar_guarda()
		Jogo.salvar())

## Devolve a rua ao desenho sem mexer em quem joga: vale também para desmaio e troca de lugar.
func fechar() -> void:
	if not aberta: return
	aberta = false; visible = false
	Jogo.mundo.sala = null
	Ambiente.na_sala = false
	Som.laco("fogo", 0.0)
	for n: Npc in gente(): devolver(n)
	for n: Variant in _some: if is_instance_valid(n): n.visible = true
	for n: Variant in _dormem: if is_instance_valid(n): n.process_mode = Node.PROCESS_MODE_INHERIT
	_some.clear(); _onde.clear(); _dormem.clear()
	Jogo.terra.set_process(true)
	Jogo.mundo.ambiente.pintar()

## Alguém chega: entra pela porta, ou já estava no lugar dele quando o jogador abriu.
func receber(n: Npc, ja_estava := false) -> void:
	if n.get_parent() != self: n.get_parent().remove_child(n); add_child(n)
	n.lugar = id; n.visible = true
	var p: Vector3 = posto(n.id).p if ja_estava else _entrada + Vector3(0.3, 0, -0.7)
	n.position = ponto(p); n._vel = 0.0
	if ja_estava: n._no_posto(self, 99.0)

func devolver(n: Npc) -> void:
	remove_child(n); Jogo.mundo.add_child(n)
	var f := porta.fora(1.2)
	n.position = f + (Vector3(1.2, 0, 0.6) if Par.segue(n.id) else Vector3.ZERO)
	if Par.segue(n.id): n.lugar = ""
	n.visible = Par.segue(n.id)

## Um de cada vez pela porta.
func vaga() -> bool:
	if _t < _porta_livre: return false
	_porta_livre = _t + randf_range(2.2, 3.6)
	return true

func soleira() -> Vector3: return ponto(_entrada + Vector3(0, 0, -0.5))

## Cada um tem o seu canto; tarde da noite, quem mora aqui deita.
func posto(nid: String) -> Dictionary:
	if fixos.has(nid): return postos[fixos[nid]]
	if not _onde.has(nid):
		var livres: Array = range(postos.size()).filter(func(i: int) -> bool: return not i in _onde.values() and not i in fixos.values())
		_onde[nid] = livres[0] if not livres.is_empty() else postos.size() - 1
	if not camas.is_empty() and Sala.hora_de_deitar():
		var i: int = _onde.keys().filter(func(k: String) -> bool: return not fixos.has(k)).find(nid)
		if i < camas.size(): return camas[i]
	return postos[_onde[nid]]

static func hora_de_deitar() -> bool: return float(Jogo.d.hora) >= 22.5 or float(Jogo.d.hora) < 5.5

func _chamar_guarda() -> void:
	for n in Jogo.mundo.get_children():
		if n is Npc and str(Gente.perfil(n.id).get("reage", "")) == "guarda" and not n.contratado() and n.reacao.modo == "":
			n.lugar = ""; n._ausente = 40.0; n.visible = true
			n._por(porta.fora(6.0)); n.reacao.flagrou(); return

func _pintar() -> void:
	var dia := smoothstep(-0.12, 0.3, Jogo.forca_do_sol())
	if _vidro: _vidro.albedo_color = Color("#1c2450").lerp(Color("#ffe6b4") if not _prata else Color("#ffd09a"), dia)

func _process(delta: float) -> void:
	if not aberta: return
	_t += delta
	for l: Array in _luzes: l[0].light_energy = l[1] * (1.0 - l[2] * (0.09 + 0.07 * sin(_t * 9.0) + 0.05 * sin(_t * 23.0)))
	_papo -= delta
	if _papo > 0.0: return
	_papo = randf_range(6.0, 11.0); _pintar()
	if def.tipo != "taverna" or alarme: return
	var g := gente().filter(func(n: Npc) -> bool: return n.reacao.modo == "" and n._vel < 0.2 and not Par.segue(n.id) and n.def.papel != "bardo")
	if g.size() > 1: g.pick_random().dizer(["Toca aquela da cobra!", "Mais guisado aqui!", "Eu vi o lago brilhar. Juro.", "Quem mexeu no meu copo?", "Amanhã eu trabalho o dobro.", "Dizem que tem luz lá embaixo da cobra.", "Essa eu conheço!", "Shh, deixa o alaúde."].pick_random())
