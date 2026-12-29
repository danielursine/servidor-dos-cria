class_name ModeloPronto
extends ModeloBicho
## Bicho com malha e esqueleto de modelo pronto (goblin, javali, slime), no mesmo contrato do ModeloBicho.
## O que o modelo não traz em clipe (golpe do goblin, tranco, morte, fala) é torcido no osso por cima.

const JAVALI := [{"escura": "#23130c", "media": "#74503a", "clara": "#cfa477", "tinge": 0.95, "poupa": 0.8, "ganho": 1.9, "meio": 0.34}, {"escura": "#141826", "media": "#4d6a8e", "clara": "#b8dcea", "tinge": 0.55, "poupa": 0.8, "ganho": 2.3, "meio": 0.34}]
const CABECAO := {"goblin": {"Head": 1.22, "LeftHand": 1.25, "RightHand": 1.25, "LeftFoot": 1.15, "RightFoot": 1.15}, "javali": {"Head": 1.12}}
const COMPRIMENTO := {"javali": 2.0}
static var _medida := {}             ## espécie -> Transform que põe o modelo no chão, no tamanho e de frente para -Z

var variacao := 0
var na_mao: MeshInstance3D           ## faca do goblin
var _raiz: Node3D
var _ap: AnimationPlayer
var _clipe := ""
var _estado := ""
var _t := 0.0                        ## tempo no estado
var _mole: Node3D
var _golpe := 0.0
var _tranco := 0.0

static func serve(tipo_: String) -> bool: return Modelos.tem(tipo_ + "_0.res")

func montar(def: Dictionary) -> void:
	tipo = def.modelo
	fase = randf() * 9.0
	variacao = int(def.get("variacao", 0))
	scale = Vector3.ONE * float(def.escala)
	if tipo == "slime": _montar_slime(def); return
	_raiz = (Modelos.pegar(tipo + ".scn") as PackedScene).instantiate()
	add_child(_raiz)
	_esq = _raiz.find_children("*", "Skeleton3D", true, false)[0]
	_ap = _raiz.find_children("*", "AnimationPlayer", true, false)[0]
	_ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	var mi: MeshInstance3D = _esq.get_node("Corpo")
	mi.mesh = Modelos.pegar("%s_%d.res" % [tipo, variacao if tipo == "goblin" else 0])
	material = Modelos.tinta({"tem_pintura": 0.0}, 0.012) if tipo == "goblin" else Modelos.tinta(JAVALI[variacao].merged({"pintura": Modelos.pegar("javali_tinta.res")}))
	mi.material_override = material
	for o: String in CABECAO[tipo]: _esq.set_bone_pose_scale(_esq.find_bone(o), Vector3.ONE * float(CABECAO[tipo][o]))
	_tocar("idle", 0.0); _ap.advance(0.01)
	if not _medida.has(tipo): _medida[tipo] = _medir()
	_raiz.transform = _medida[tipo]
	mi.extra_cull_margin = 2.0 / _raiz.scale.x

## Tamanho, chão e frente, tirados dos ossos na pose parada.
func _medir() -> Transform3D:
	_esq.force_update_all_bone_transforms()
	var base := _raiz.transform.affine_inverse() * _para_raiz(_esq)
	var cx := AABB(); var cab := Vector3.ZERO; var bacia := Vector3.ZERO
	for i in _esq.get_bone_count():
		var o := base * _esq.get_bone_global_pose(i).origin
		cx = AABB(o, Vector3.ZERO) if i == 0 else cx.expand(o)
		if _esq.get_bone_name(i) == "Head": cab = o
		if i == 0: bacia = o
	if tipo == "goblin": return Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO) * _raiz.transform
	var e := float(COMPRIMENTO[tipo]) / maxf(cx.size.x, cx.size.z)
	var frente := cab - bacia
	var giro := Basis(Vector3.UP, atan2(frente.x, frente.z) * -1.0 + PI)
	return Transform3D(giro.scaled(Vector3.ONE * e), Vector3.ZERO) * Transform3D(Basis(), Vector3(-cx.get_center().x, -cx.position.y + 0.03 / e, -cx.get_center().z)) * _raiz.transform

func _para_raiz(n: Node3D) -> Transform3D:
	var t := Transform3D()
	while n != self: t = n.transform * t; n = n.get_parent()
	return t

func _montar_slime(def: Dictionary) -> void:
	_mole = Node3D.new(); add_child(_mole)
	var mi := MeshInstance3D.new()
	mi.mesh = Modelos.pegar("slime_0.res")
	var t: Resource = Modelos.pegar("slime_tinta.res")
	material = Modelos.tinta({"pintura": t, "acesa": t, "acende": 0.22, "ganho": 1.35}.merged(def.get("tinta", {}), true))
	mi.material_override = material
	mi.scale = Vector3.ONE * 0.95
	_mole.add_child(mi)

## Põe um objeto na mão direita: `ponta` é para onde a lâmina aponta com o braço caído, no espaço do modelo.
func empunhar(malha: Mesh, ponta := Vector3(0, 0.35, 1.0), tam := 1.0) -> void:
	var b := BoneAttachment3D.new(); _esq.add_child(b); b.bone_name = "RightHand"
	na_mao = MeshInstance3D.new(); na_mao.mesh = malha; b.add_child(na_mao)
	var m := _esq.get_bone_global_pose(_esq.find_bone("RightHand"))
	var y := ponta.normalized(); var x := y.cross(Vector3.UP).normalized()
	var ante := (m.origin - _esq.get_bone_global_pose(_esq.find_bone("RightForeArm")).origin).normalized()
	na_mao.transform = m.affine_inverse() * Transform3D(Basis(x, y, x.cross(y)).scaled(Vector3.ONE * tam), m.origin + ante * 0.075)

func _tocar(c: String, mistura := 0.18, ritmo := 1.0) -> void:
	for n: String in [c, c.capitalize()]: if _ap.has_animation(n): c = n; break
	if not _ap.has_animation(c): return
	if _clipe != c: _clipe = c; _ap.play(c, mistura, ritmo)
	_ap.speed_scale = 1.0
	_ap.set_speed_scale(ritmo)

func animar(estado: String, vel: float, delta: float) -> void:
	_mover(estado, vel, delta)

func tranco() -> void: _tranco = 1.0

func _mover(estado: String, vel: float, delta: float) -> void:
	if estado != _estado: _estado = estado; _t = 0.0
	_t += delta
	_tranco = move_toward(_tranco, 0.0, delta * 3.5)
	if tipo == "slime": _mover_slime(estado, vel, delta)
	elif tipo == "javali": _mover_javali(estado, vel, delta)
	else: _mover_goblin(estado, vel, delta)

func _mover_slime(estado: String, vel: float, delta: float) -> void:
	fase += delta * (2.0 + vel * 1.8)
	var k := 1.0 - exp(-14.0 * delta)
	var pulo := absf(sin(fase * 0.9)) if vel > 0.3 or estado == "ataque" else 0.0
	var e := 1.0 + 0.045 * sin(fase * 1.4) + pulo * 0.20 - (0.18 if vel > 0.3 and pulo < 0.25 else 0.0)
	var alto := pulo * 0.32
	match estado:
		"aviso": e = 0.64 + 0.05 * sin(fase * 9.0)
		"ataque": e = 1.32; alto = 0.40
		"tonto": e = 0.8 + 0.12 * sin(fase * 3.0)
		"dormir": e = 0.6
		"morto": e = 0.10
	var f := 1.0 / sqrt(maxf(e, 0.2))
	_mole.scale = _mole.scale.lerp(Vector3(f, e, f), k)
	_mole.position.y = lerpf(_mole.position.y, alto, k)
	_mole.rotation = Vector3(-0.35 if estado == "ataque" else 0.0, 0, sin(fase * 2.0) * 0.2 if estado == "tonto" else sin(fase * 0.7) * 0.04)

func _mover_javali(estado: String, vel: float, delta: float) -> void:
	match estado:
		"morto": _tocar("Death", 0.12, 2.0)
		"tonto", "dormir": _tocar("hit", 0.2, 0.8)
		"aviso": _tocar("Attack01", 0.12, 1.4)
		"ataque": _tocar("run", 0.10, 2.6)
		_:
			if vel > 2.4: _tocar("run", 0.2, vel * 0.42)
			elif vel > 0.15: _tocar("walk", 0.25, 0.5 + vel * 0.9)
			else: _tocar("idle", 0.3, 0.9)
	_ap.advance(delta)

func _mover_goblin(estado: String, vel: float, delta: float) -> void:
	if vel > 1.6: _tocar("Run", 0.15, clampf(vel / 4.0, 0.7, 1.9))
	elif vel > 0.15: _tocar("Walk", 0.2, clampf(vel / 1.1, 0.6, 1.8))
	else: _tocar("Idle", 0.2, 2.4 if estado == "tonto" else 1.0)
	_ap.advance(delta)
	# O modelo olha para +Z no espaço dele: X é a esquerda, giro negativo em X levanta o braço para a frente.
	var quer := 0.0
	match estado:
		"aviso": quer = 1.0
		"ataque": quer = -1.0
	_golpe = move_toward(_golpe, quer, delta * (6.0 if estado == "aviso" else 13.0 if estado == "ataque" else 5.0))
	var g := _golpe
	if absf(g) > 0.01:
		var arma := maxf(g, 0.0); var desce := maxf(-g, 0.0)
		_torcer("Spine1", Vector3(0.10 * arma * -1.0 + 0.55 * desce, -0.55 * arma + 0.65 * desce, 0))
		_torcer("RightArm", Vector3(-2.5 * arma - 1.15 * desce, 0, 0.25 * arma))
		_torcer("RightForeArm", Vector3(-1.0 * arma - 0.10 * desce, 0, 0))
		_torcer("LeftArm", Vector3(-0.5 * arma + 0.6 * desce, 0, 0.35 * arma))
		_torcer("Head", Vector3(-0.35 * desce + 0.1 * arma, 0.35 * arma - 0.4 * desce, 0))
	if _tranco > 0.0:
		_torcer("Spine1", Vector3(-0.55 * _tranco, 0.25 * _tranco, 0)); _torcer("Head", Vector3(-0.4 * _tranco, 0, 0.2 * _tranco))
	if estado in ["tonto", "dormir"]:
		_torcer("Spine", Vector3(0.45, 0, sin(_t * 4.0) * 0.18)); _torcer("Head", Vector3(0.3, 0, sin(_t * 4.0 + 1.0) * 0.35))
	if estado == "morto":
		var q := minf(1.0, _t / 0.45); q = q * q
		_raiz.transform = Transform3D(Basis(Vector3.RIGHT, 1.5 * q), Vector3(0, 0.14 * q, 0.3 * q)) * (_medida[tipo] as Transform3D)
		for l: String in ["Left", "Right"]: _torcer(l + "Arm", Vector3(-1.2 * q, 0, (1.0 if l == "Left" else -1.0) * 0.6 * q)); _torcer(l + "UpLeg", Vector3(-0.35 * q, 0, 0))

## Gira o osso em volta dos eixos do corpo (não dos dele), por cima do que o clipe pôs.
func _torcer(osso: String, giro: Vector3) -> void:
	var i := _esq.find_bone(osso); var p := _esq.get_bone_parent(i)
	var b := _esq.get_bone_global_pose(p).basis.get_rotation_quaternion() if p >= 0 else Quaternion.IDENTITY
	_esq.set_bone_pose_rotation(i, b.inverse() * Quaternion.from_euler(giro) * b * _esq.get_bone_pose_rotation(i))
