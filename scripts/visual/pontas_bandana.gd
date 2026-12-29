class_name PontasBandana
extends Node3D
## As duas pontas soltas do nó da bandana. Balançam com o movimento, como o relógio do cinto.

var dobra := 0.0      ## 0 solta, 1 encostada na nuca
var _giro := Vector2.ZERO
var _v := Vector2.ZERO
var _antes := Vector3.INF
var _pontas: Array[MeshInstance3D] = []

func montar(cor: Color) -> void:
	for lado: float in [-1.0, 1.0]:
		var m := Malha.new()
		m.varia = 0.05
		# Três gomos que descem e abrem: pano grosso, ponta cortada em bico.
		var y := 0.0
		for q: Array in [[0.052, 0.060, 0.0], [0.060, 0.062, 0.010], [0.044, 0.050, 0.024]]:
			m.em(Vector3(lado * (0.016 + q[2] * 0.9), y - q[1] * 0.5, q[2]), Vector3(-10 - q[2] * 500, 0, lado * (10 + q[2] * 300))).caixa(Vector3(q[0], q[1] * 1.08, 0.011), cor, 0.92)
			y -= q[1] * 0.93
		var n := m.no(self)
		n.material_override = Malha.material_novo(0.006)
		n.position = Vector3(lado * 0.012, -0.008, 0.012)
		n.rotation_degrees = Vector3(-14, 0, lado * (16.0 if lado > 0 else 9.0))
		n.set_meta("r", n.rotation)
		_pontas.append(n)

func _process(delta: float) -> void:
	if _antes != Vector3.INF and delta > 0.0:
		var v := (global_position - _antes) / delta
		if v.length() > 25.0: v = Vector3.ZERO
		var b := (get_parent() as Node3D).global_basis
		# Correndo para a frente o pano voa para trás; caindo, sobe.
		var puxa := Vector2(clampf(-v.dot(b.z) * 0.16 - v.y * 0.10, -0.15, 1.15), clampf(v.dot(b.x) * 0.10, -0.5, 0.5))
		_v += ((puxa - _giro) * 70.0 - _v * 7.5) * minf(delta, 0.033)
		_giro = (_giro + _v * minf(delta, 0.033)).clamp(Vector2(-0.15, -0.7), Vector2(1.4, 0.7))
	_antes = global_position
	pousar()

func pousar() -> void:
	var t := Time.get_ticks_msec() * 0.001
	for i in _pontas.size():
		var r: Vector3 = _pontas[i].get_meta("r")
		var onda := sin(t * (7.0 + i) + i * 1.7) * 0.10 * minf(_giro.length() * 1.5, 1.0)
		var solta := r + Vector3(-_giro.x + onda, 0, _giro.y)
		_pontas[i].rotation = solta.lerp(Vector3(0.28, 0, r.z * 0.6), dobra)
