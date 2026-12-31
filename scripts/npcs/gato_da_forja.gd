class_name GatoDaForja
extends Node3D
## O gato preto de olho demais que mora na forja. Anda pelo pátio, deixa fazer carinho e, quando tem coisa rondando,
## para e abre todos os olhos na direção dela.

const CASA := Vector2(5.0, 10.5)
const RAIO := 6.0
const FAREJA := 26.0
var modelo: ModeloCC0
var _dir := Vector3.FORWARD
var _t := 1.0
var _anda := false
var _ronda := 0.0
var _acha: Node3D
var _carinho := 0.0

static func erguer(m: Mundo) -> void:
	if m.id != "gaia": return
	var g := GatoDaForja.new(); m.add_child(g); g.position = m.no_chao(CASA)

func _ready() -> void:
	modelo = ModeloCC0.new(); add_child(modelo)
	modelo.vestir("gato", ["#1d1626", "#1d1626", "#1d1626", "#1d1626", "#1d1626", "#1d1626", "#ffe27a", "#0a0510", "#ffffff", "#ffd84a", "#1d1626"], 0.62)
	Interagivel.criar(self, Vector3.ZERO, "Fazer carinho", _usar, 1.7)

func _usar() -> void:
	_carinho = 2.2; _anda = false; _t = 2.4; Jogo.d.marcas["carinho_gato"] = int(Jogo.d.marcas.get("carinho_gato", 0)) + 1
	Efeitos.fala(self, ["Prrr.", "Prrr. Um dos olhos continua na estrada.", "Ele fecha seis olhos. O sétimo confia em você, mas só um pouco."][int(Jogo.d.marcas.carinho_gato) % 3], 1.0, 2.8, Color("#ffe9a0"))
	Caderno.anotar("gente", "gato_forja", "O gato da forja tem olho sobrando. Quando para e encara um lado, tem bicho rondando.")

func _process(delta: float) -> void:
	var j: Jogador = Jogo.jogador
	if not is_instance_valid(j): return
	visible = global_position.distance_to(j.global_position) < Ajustes.vista(40.0)
	if not visible: return
	delta = minf(delta, 0.1); _t -= delta; _ronda -= delta; _carinho = maxf(0.0, _carinho - delta)
	if _ronda <= 0.0:
		_ronda = 0.7; _acha = null; var perto := FAREJA
		for b in get_tree().get_nodes_in_group("mob"):
			if b is Mob and b.vivo() and b.def.comportamento != "medroso" and b.global_position.distance_to(global_position) < perto: perto = b.global_position.distance_to(global_position); _acha = b
	if _t <= 0.0:
		_t = randf_range(2.0, 5.0); _anda = randf() < 0.5; var volta: Vector3 = Jogo.mundo.no_chao(CASA) - position
		_dir = Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) if volta.length() < RAIO * 0.6 else (volta * Vector3(1, 0, 1)).normalized()
	var alerta := is_instance_valid(_acha) and _carinho <= 0.0; var v := 0.0
	if alerta: _dir = ((_acha.global_position - global_position) * Vector3(1, 0, 1)).normalized()
	elif _carinho > 0.0: _dir = ((j.global_position - global_position) * Vector3(1, 0, 1)).normalized()
	elif _anda:
		v = 0.8; var p := position + _dir * v * delta; var livre: bool = not Jogo.mundo.solidos.any(func(s: Array) -> bool: return Vector2(p.x, p.z).distance_to(s[0]) < float(s[1]) + 0.3)
		if livre and Vector2(p.x, p.z).distance_to(CASA) < RAIO: position = p
		else: _anda = false; v = 0.0
	position.y = Jogo.mundo.no_chao(Vector2(position.x, position.z)).y
	rotation.y = lerp_angle(rotation.y, atan2(-_dir.x, -_dir.z), 1.0 - exp(-7.0 * delta))
	modelo.material.set_shader_parameter("brasa", 3.2 if alerta else 0.5 if _carinho > 0.0 else 1.6 if Trilha.noite() else 0.8)
	modelo.animar("parado", v, delta)
