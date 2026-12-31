class_name ModeloRomantico
extends ModeloBicho
## Narciso, o Romântico Sombrio: corpo de gente com camisa preta aberta, venda vermelha, rosas no cabelo e dois
## floretes de guarda em rosa. O segundo corpo, tomado pela roseira, só aparece na fase 3.

const AP := {"sexo": "m", "idade": "jovem", "altura": 1.92, "peso": 0.90, "pele": "#f6dccb", "olhos": "#d8c070", "cor_cabelo": "#e8c874", "cabelo": "longo", "traje": "camisa",
	"roupa": "#1d1822", "roupa2": "#3a2430", "calca": "#2a2230", "bota": "#3a2226", "bota_alta": true, "manga": "larga", "aberta": true, "elfo": true, "venda": "#d0162e", "rosas": "#c81e3e"}
var h: ModeloHumano
var bravo: ModeloHumano
var _agora: ModeloHumano
var _peito: MeshInstance3D
var _pulsa := 0.0
var _armas: Array[Node3D] = []

func montar(def: Dictionary) -> void:
	tipo = "romantico"
	h = _corpo(AP)
	if def.get("ilusao", false): material = h.material; _agora = h; return
	var ap := AP.duplicate(); ap.raizes = true; ap.pele = "#cfc0c4"; ap.cor_cabelo = "#b8a884"; ap.roupa = "#241620"
	bravo = _corpo(ap); bravo.visible = false
	# O coração fica à mostra: pedra rachada com brasa dentro.
	_peito = MeshInstance3D.new(); _peito.mesh = coracao(); _peito.material_override = Malha.material(); bravo.j.peito.add_child(_peito)
	var c := Corpo.new(ap); _peito.position = Vector3(0.045, 1.245, -0.118) * c.esc - bravo._esq.get_bone_global_rest(bravo._esq.find_bone("peito")).origin
	Efeitos.aureola(_peito, Color("#ff2a4a", 0.6), 0.55)
	trocar(false)

func _corpo(ap: Dictionary) -> ModeloHumano:
	var x := ModeloHumano.new(); add_child(x); x.montar(ap, 0.006, true)
	x.animador.empunha = "lamina"; x.animador.comp = 0.9
	for m: Node3D in [x.mao_d, x.mao_e]:
		var mi := MeshInstance3D.new(); mi.mesh = florete(); mi.material_override = Malha.material(); m.add_child(mi); _armas.append(mi)
	return x

func trocar(raiz: bool) -> void:
	_agora = bravo if raiz else h
	h.visible = not raiz; bravo.visible = raiz; material = _agora.material; _agora.animo = "raiva" if raiz else ""

func armas(sim: bool) -> void: for a in _armas: a.visible = sim

func gesto(estado: String, vel: float, delta: float, prog := 0.0, anim := "") -> void:
	if _peito: _pulsa += delta * 5.0; _peito.scale = Vector3.ONE * (1.0 + 0.10 * maxf(0.0, sin(_pulsa)) + 0.06 * maxf(0.0, sin(_pulsa * 2.0 + 0.8)))
	_agora.animar(estado, vel, delta, prog, anim)

func animar(estado: String, vel: float, delta: float) -> void: gesto("caido" if estado == "morto" else "dano" if estado == "tonto" else "parado", vel, delta, 1.0 if estado == "tonto" else 0.0)

static func coracao() -> Mesh:
	return Malha.guardada("coracao_petreo", func() -> Mesh:
		var m := Malha.new(); m.varia = 0.08
		for q: Array in [[Vector3(-0.020, 0.014, 0), 0.034], [Vector3(0.022, 0.012, 0), 0.031], [Vector3(0, -0.018, 0), 0.034], [Vector3(0.002, -0.044, 0), 0.020]]: m.em(q[0]).bola(q[1], 7, 5, Color("#6a4a52"), 0.10, 2)
		m.brasa()
		m.risco([Vector2(-0.030, 0.030), Vector2(-0.008, 0.006), Vector2(-0.016, -0.012), Vector2(0.006, -0.046)], 0.009, -0.038, 0.012, Color("#ff3a5a")); m.risco([Vector2(-0.008, 0.006), Vector2(0.024, 0.022)], 0.007, -0.038, 0.012, Color("#ff7a7a"))
		return m.pronta())

## Florete da Floreio: lâmina fina, guarda em rosa aberta, cabo de couro escuro.
static func florete() -> Mesh:
	return Malha.guardada("florete_rosa", func() -> Mesh:
		var m := Malha.new(); m.varia = 0.02
		m.em(Vector3.ZERO).prisma([[-0.075, 0.013, 0.012, 0.004], [0.050, 0.015, 0.013, 0.004]], Color("#3a1c26"))
		for i in 5: m.em(Vector3(0, -0.060 + i * 0.024, 0), Vector3(0, 0, 12)).prisma([[-0.003, 0.016, 0.015, 0.005], [0.003, 0.016, 0.015, 0.005]], Color("#d8a848"))
		m.em(Vector3(0, -0.086, 0)).bola(0.019, 6, 4, Color("#d8a848"))
		Espinho.rosa(m, Vector3(0, 0.050, 0), 0.105, Color("#c81e3e"))
		for s: float in [-1.0, 1.0]: m.em(Vector3(0.055 * s, 0.045, 0), Vector3(0, 0, -s * 62)).chapa(PackedVector2Array([Vector2(-0.016, 0), Vector2(0, -0.012), Vector2(0.016, 0), Vector2(0.004, 0.085), Vector2(-0.004, 0.085)]), 0.010, Color("#4a7a48"))
		m.em(Vector3(0, 0.115, 0)).perfil([0.017, 0.015, 0.014, 0.013, 0.012, 0.009, 0.001], [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0], 0.86, 0.010, Color("#dfe4ee"), true)
		m.em(Vector3(0, 0.13, 0)).perfil([0.004, 0.004, 0.001], [0.0, 0.0, 0.0], 0.50, 0.014, Color("#e06a86"), false)
		return m.pronta())

static func petala() -> Mesh:
	return Malha.guardada("petala_faca", func() -> Mesh:
		var m := Malha.new(); m.varia = 0.04; m.brasa()
		m.em(Vector3.ZERO, Vector3(-90, 0, 0)).chapa(PackedVector2Array([Vector2(0, -0.16), Vector2(0.085, -0.04), Vector2(0.075, 0.10), Vector2(0, 0.30), Vector2(-0.075, 0.10), Vector2(-0.085, -0.04)]), 0.020, Color("#a8143a"))
		m.em(Vector3.ZERO, Vector3(-90, 0, 0)).chapa(PackedVector2Array([Vector2(0, -0.10), Vector2(0.022, 0.04), Vector2(0, 0.24), Vector2(-0.022, 0.04)]), 0.034, Color("#ff8aa8"))
		return m.pronta())

## Adaga-pétala do jogador: três pétalas afiadas saindo do botão.
static func faca() -> Mesh:
	return Malha.guardada("faca_petala", func() -> Mesh:
		var m := Malha.new(); m.varia = 0.03
		m.em(Vector3.ZERO).prisma([[-0.065, 0.012, 0.011, 0.004], [0.045, 0.014, 0.012, 0.004]], Color("#2e4a30"))
		for i in 3: m.em(Vector3(0, -0.05 + i * 0.035, 0), Vector3(60, i * 130, 0)).cilindro(0.007, 0.001, 0.035, 4, Color("#c8a890"))
		Espinho.rosa(m, Vector3(0, 0.040, 0), 0.055, Color("#8a1432"))
		m.em(Vector3(0, 0.060, 0)).perfil([0.014, 0.030, 0.038, 0.034, 0.022, 0.002], [0.0, 0.0, 0.003, 0.008, 0.014, 0.022], 0.27, 0.012, Color("#c81e4a"), true)
		m.em(Vector3(0, 0.075, 0)).perfil([0.004, 0.007, 0.002], [0.0, 0.003, 0.010], 0.17, 0.017, Color("#ffb0c4"), false)
		return m.pronta())
