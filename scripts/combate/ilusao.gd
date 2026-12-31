class_name Ilusao
extends Node3D
## Reflexo do Narciso. Dança junto, avança uma vez e vira pétala. Qualquer golpe desfaz. Brilha mais pálido que ele.

var raio := 0.5
var altura := 1.9
var modelo: ModeloRomantico
var dono: Romantico
var _t := 0.0
var _dir := Vector3.FORWARD
var _acertou := false

func montar(d: Romantico) -> void:
	dono = d; modelo = ModeloRomantico.new(); add_child(modelo); modelo.montar({"ilusao": true}); esconder()
func vivo() -> bool: return visible
func esconder() -> void: visible = false; set_physics_process(false); remove_from_group("alvo")

func dancar(p: Vector3) -> void:
	global_position = p; visible = true; _t = 0.0; _acertou = false; set_physics_process(true); add_to_group("alvo")
	modelo.material.set_shader_parameter("lampejo", 0.22)
	Efeitos.estouro(p + Vector3.UP, Color("#ff9ab8"), 12, 2.6, 0.10, -0.5)

func levar_golpe(g: Dictionary) -> void:
	if visible: Efeitos.golpe(global_position + Vector3.UP, g); desfazer()
func desfazer() -> void:
	Efeitos.estouro(global_position + Vector3.UP, Color("#d0204a"), 20, 3.4, 0.12, 1.5); Som.em("vento", global_position, 1.6); esconder()

func _physics_process(delta: float) -> void:
	_t += delta
	var j: Jogador = Jogo.jogador
	if not is_instance_valid(j) or not is_instance_valid(dono) or not dono.vivo(): esconder(); return
	var d := (j.global_position - global_position) * Vector3(1, 0, 1)
	if _t < 1.0:
		if d.length() > 0.2: _dir = d.normalized()
		var lado := _dir.cross(Vector3.UP)
		global_position += lado * 2.4 * delta; modelo.gesto("andar", 2.4, delta)
	elif _t < 1.35: modelo.gesto("golpe", 0.0, delta, (_t - 1.0) / 0.35 * 0.34, "estocada")
	elif _t < 1.75:
		global_position += _dir * 17.0 * delta; modelo.gesto("golpe", 0.0, delta, 0.36 + (_t - 1.35) / 0.4 * 0.3, "estocada")
		if not _acertou and d.length() < 1.3:
			_acertou = true; j.levar_golpe({"dano": float(dono.def.dano) * 0.35, "naturezas": {}, "origem": global_position, "autor": self, "empurra": 2.0, "cor": Color("#ff9ab8")})
	else: desfazer(); return
	rotation.y = atan2(-_dir.x, -_dir.z); global_position.y = Jogo.mundo.altura(global_position.x, global_position.z)
func aparado() -> void: desfazer()
