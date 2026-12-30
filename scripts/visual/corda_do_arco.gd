class_name CordaDoArco
extends Node3D
## Corda viva do arco e da besta: vai com a mão que puxa, dobra os braços da madeira e vibra ao soltar.
## A flecha aparece encaixada enquanto há tensão. Três malhas pequenas, sem sombra.

var tensao := 0.0              ## 0 solta, 1 no máximo
var armada := false            ## besta: já tem virote no trilho
var _malha: MeshInstance3D     ## a arma, que se dobra junto
var _base := Transform3D.IDENTITY
var _c := 1.0
var _rec := 1.0
var _besta := false
var _fios: Array[MeshInstance3D] = []
var _flecha: MeshInstance3D
var _treme := 0.0
var _antes := 0.0
var _mao: Node3D

static func malha_flecha(cor: Color) -> Mesh:
	return Malha.guardada("flecha_" + cor.to_html(), func() -> Mesh:
		var m := Malha.new()
		m.em(Vector3(0, 0, 0.4), Vector3(-90, 0, 0)).cilindro(0.011, 0.011, 0.8, 5, Color("#b08a5a"))
		m.em(Vector3(0, 0, -0.40), Vector3(-90, 0, 0)).cilindro(0.034, 0.0, 0.13, 4, cor.lightened(0.1))
		m.em(Vector3(0, 0, -0.395), Vector3(-90, 0, 0)).cilindro(0.018, 0.018, 0.05, 5, Color("#c89a48"))
		for i in 3: m.em(Vector3(0, 0, 0.33), Vector3(0, 0, i * 120)).caixa(Vector3(0.006, 0.075, 0.13), Color("#d8472e") if i == 0 else Color("#efe6d0"))
		return m.pronta())

func montar(it: Dictionary, malha: MeshInstance3D, mao: Node3D) -> void:
	_malha = malha; _base = malha.transform; _mao = mao
	visible = it.get("tipo", "") in ["arco", "besta"] and not it.has("lenda")
	set_process(visible)
	if not visible: return
	_besta = it.tipo == "besta"
	var pr: Dictionary = it.partes[FabricaItem.id_principal(it.tipo)]
	_c = ModeloArma.comprimento(it)
	_rec = 0.6 if _besta else ModeloArma.recurvo(it)
	if _fios.is_empty():
		var cx := BoxMesh.new(); cx.size = Vector3(1, 1, 1)
		var mt := StandardMaterial3D.new(); mt.albedo_color = Color("#efe6d0"); mt.roughness = 1.0
		for i in 2:
			var f := MeshInstance3D.new(); f.mesh = cx; f.material_override = mt
			f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(f); _fios.append(f)
		_flecha = MeshInstance3D.new(); _flecha.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_flecha)
	var cor := Color(it.partes.corda.props.cor) if it.partes.has("corda") else Color("#efe6d0")
	(_fios[0].material_override as StandardMaterial3D).albedo_color = cor.lightened(0.45)
	tensao = 1.0 if _besta else 0.0
	armada = _besta

func por_flecha(fl: Dictionary) -> void:
	if _flecha: _flecha.mesh = malha_flecha(Color(fl.cor)) if not fl.is_empty() else null

func soltar() -> void: _treme = 1.0; tensao = 0.0; armada = false

func _process(delta: float) -> void:
	_treme = maxf(0.0, _treme - delta * 3.2)
	var k := tensao
	var treme := sin(Time.get_ticks_msec() * 0.19) * 0.035 * _treme * _treme
	var nock: Vector3; var p0: Vector3; var p1: Vector3
	if _besta:
		# O arco da besta fica deitado no trilho; a corda corre para a coronha.
		var q := ModeloArma.ponta_corda(_c, _rec)
		var y := 0.385 - q.z * (1.0 + 0.5 * k)
		p0 = Vector3(-_c * 0.5 * (1.0 - 0.05 * k), y, -0.045); p1 = Vector3(_c * 0.5 * (1.0 - 0.05 * k), y, -0.045)
		nock = Vector3(0, lerpf(y, 0.10, k) + treme, -0.045)
		_flecha.visible = armada and _flecha.mesh != null
		_flecha.transform = _base * Transform3D(Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, -1, 0)).scaled(Vector3.ONE * 0.52), Vector3(0, 0.32, -0.055))
	else:
		_malha.transform = _base * Transform3D(Basis.from_scale(Vector3(1, 1.0 - 0.05 * k, 1.0 + 0.55 * k)), Vector3.ZERO)
		var q := ModeloArma.ponta_corda(_c, _rec)
		p0 = Vector3(0, -q.y * (1.0 - 0.05 * k), q.z * (1.0 + 0.55 * k)); p1 = Vector3(0, -p0.y, p0.z)
		nock = Vector3(treme, 0, q.z + 0.50 * k)
		if k > 0.05 and is_instance_valid(_mao):
			# A corda está nos dedos: segue a mão esquerda, sem fugir do plano do arco.
			var m := (global_transform * _base).affine_inverse() * _mao.global_position
			nock = nock.lerp(Vector3(clampf(m.x, -0.10, 0.10), clampf(m.y, -0.12, 0.16), clampf(m.z, q.z, q.z + 0.62)), smoothstep(0.05, 0.35, k))
		_flecha.visible = k > 0.08 and _flecha.mesh != null
		var mira := (Vector3(0.0, 0.035, -0.02) - nock).normalized()
		if mira.length() > 0.5: _flecha.transform = _base * Transform3D(Basis.looking_at(mira, Vector3.UP), nock + mira * 0.40)
	_esticar(_fios[0], p0, nock); _esticar(_fios[1], nock, p1)

func _esticar(f: MeshInstance3D, a: Vector3, b: Vector3) -> void:
	var d := b - a
	if d.length() < 0.001: return
	f.transform = _base * Transform3D(Basis(Quaternion(Vector3.UP, d.normalized())) * Basis.from_scale(Vector3(0.008, d.length(), 0.008)), (a + b) * 0.5)
