class_name CoracaoRaiz
extends Node3D
## O ponto fraco da Sombra Romântica na última fase: o coração petrificado, preso ao chão pela roseira.
## Enquanto ele bate, o corpo quase não sente a lâmina. Partido, o dono cai; depois as raízes puxam outro.

const FORCA := 55.0
var raio := 0.75
var altura := 1.5
var dono: Romantico
var vida := FORCA
var _t := 0.0
var _bate := 0.0
var _nasce := 0.0
var _peca: MeshInstance3D
var _lampejo := 0.0

static func brotar(d: Romantico, p: Vector3) -> CoracaoRaiz:
	var c := CoracaoRaiz.new(); c.dono = d; Jogo.mundo.add_child(c); c.global_position = Jogo.mundo.no_chao(Vector2(p.x, p.z))
	return c

## Raízes que saem do chão, sobem torcidas e seguram a pedra.
static func raizes() -> Mesh:
	return Malha.guardada("coracao_raizes", func() -> Mesh:
		var m := Malha.new(); m.varia = 0.06
		for i in 7:
			var g := i * TAU / 7.0; var fora := Vector3(cos(g), 0, sin(g))
			var a := fora * 1.35 + Vector3.DOWN * 0.15; var b := fora.rotated(Vector3.UP, 0.4) * 0.72 + Vector3.UP * 0.34; var c := fora.rotated(Vector3.UP, 0.9) * 0.36 + Vector3.UP * 1.02
			var cor := Color("#4a2a34") if i % 2 else Color("#33402e")
			Obra.viga_de(m.em(Vector3.ZERO), a, b, 0.17, cor); Obra.viga_de(m.em(Vector3.ZERO), b, c, 0.11, cor.lightened(0.07))
			for k in 3: m.em(a.lerp(b, 0.3 + k * 0.3), Vector3(58, i * 60 + k * 100, 0)).cilindro(0.045, 0.002, 0.24, 3, Color("#c8a890"))
			if i % 3 == 0: Espinho.rosa(m, b + fora * 0.1, 0.17, Color("#a81a3c"))
		return m.pronta())

## Coração de pedra rachada, com brasa por dentro: dois lobos e uma ponta.
static func pedra() -> Mesh:
	return Malha.guardada("coracao_grande", func() -> Mesh:
		var m := Malha.new(); m.varia = 0.10; var c := Color("#7a4a58")
		for s: float in [-1.0, 1.0]: m.em(Vector3(0.165 * s, 0.13, 0), Vector3(0, 0, -24 * s), Vector3(1.0, 1.12, 0.82)).bola(0.225, 9, 7, c.lightened(0.05 * s), 0.05, 4)
		m.em(Vector3.ZERO).prisma([[-0.44, 0.015, 0.015, 0.004], [-0.22, 0.17, 0.11, 0.04], [0.02, 0.335, 0.165, 0.06], [0.14, 0.33, 0.15, 0.06]], c.darkened(0.08))
		m.brasa()
		for z: float in [-0.195, 0.195]:
			m.risco([Vector2(-0.20, 0.24), Vector2(-0.07, 0.08), Vector2(-0.12, -0.05), Vector2(0.03, -0.20)], 0.032, z, 0.05, Color("#ff3a5a")); m.risco([Vector2(-0.07, 0.08), Vector2(0.11, 0.14), Vector2(0.24, 0.06)], 0.026, z, 0.05, Color("#ff7a8a"))
		return m.pronta())

func _ready() -> void:
	add_to_group("alvo")
	var r := MeshInstance3D.new(); r.mesh = raizes(); r.material_override = Malha.material(); add_child(r)
	_peca = MeshInstance3D.new(); _peca.mesh = pedra(); _peca.material_override = Malha.material_novo(0.008, {"aceso": 0.9}); add_child(_peca); _peca.position.y = 1.32
	Efeitos.aureola(_peca, Color("#ff2a4a", 0.35), 1.7)
	scale = Vector3.ONE * 0.05
	Som.em("espinho", global_position, 0.7); Efeitos.anel(global_position + Vector3.UP * 0.2, 2.2, Color("#ff3a6a"), 0.5); Efeitos.estouro(global_position + Vector3.UP * 0.4, Color("#8a1432"), 16, 4.0, 0.12, 7.0)

func vivo() -> bool: return vida > 0.0

func _physics_process(delta: float) -> void:
	if not is_instance_valid(dono) or not dono.vivo() or dono.modo != "luta": queue_free(); return
	_t += delta; _nasce = minf(1.0, _nasce + delta * 2.6); scale = Vector3.ONE * lerpf(0.05, 1.0, _nasce * (2.0 - _nasce))
	_bate -= delta
	var ritmo := lerpf(0.55, 1.05, vida / FORCA)
	if _bate <= 0.0: _bate = ritmo; Som.em("coracao", global_position, 1.0)
	var u := 1.0 - _bate / ritmo
	_peca.scale = Vector3.ONE * 1.25 * (1.0 + 0.13 * maxf(0.0, sin(u * PI * 2.4)) * (1.0 - u))
	_peca.rotation.y = sin(_t * 0.7) * 0.5
	if _lampejo > 0.0: _lampejo = maxf(0.0, _lampejo - delta * 6.0); (_peca.material_override as ShaderMaterial).set_shader_parameter("lampejo", _lampejo)

func levar_golpe(g: Dictionary) -> void:
	if not vivo() or not is_instance_valid(dono): return
	var d := float(g.dano)
	vida -= d; _lampejo = 0.8
	var meio := global_position + Vector3.UP * 1.1
	Som.em("trinca", global_position, 0.9); Efeitos.golpe(meio, g); Efeitos.estouro(meio, Color("#ff3a5a"), 8, 4.0, 0.08)
	Efeitos.numero(meio + Vector3.UP * 0.6, d, true, Color("#ff7a9a"))
	dono.sentir(d)
	if vivo(): return
	remove_from_group("alvo"); Som.em("rosa", global_position, 0.8); Som.em("trinca", global_position, 0.6)
	Efeitos.clarao(meio, Color("#ff5a7a"), 4.0, 0.4); Efeitos.estouro(meio, Color("#6a4a52"), 26, 6.0, 0.14, 8.0); Efeitos.coracoes(meio, 8, Color("#c81e4a"))
	if is_instance_valid(dono): dono.coracao_partiu()
	queue_free()
func aparado() -> void: pass
