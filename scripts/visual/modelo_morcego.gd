class_name ModeloMorcego
extends ModeloBicho
## Morcego gigante: gola de pelo, orelha enorme, asa em duas partes com dedo aparente.
## Na asa, "asa" é o braço (do ombro ao punho) e "mao" é a palma (do punho às pontas).

const PUNHO := Vector3(0.92, 0.06, -0.34)

func _morcego(c: Array) -> void:
	var pelo: Color = c[0]; var escuro: Color = c[1]; var pele: Color = c[2]; var gola: Color = c[3]
	var corpo := _junta("corpo", self, Vector3.ZERO)
	var m := Malha.new()
	m.em(Vector3(0, 0, 0.02), Vector3(6, 0, 0), Vector3(0.88, 0.86, 1.35)).bola(0.34, 9, 6, pelo, 0.05, 2)
	m.em(Vector3(0, 0.02, 0.42), Vector3(8, 0, 0), Vector3(0.7, 0.66, 1.0)).bola(0.27, 8, 5, escuro, 0.05, 4)
	m.em(Vector3(0, -0.13, -0.10), Vector3.ZERO, Vector3(0.78, 0.6, 1.1)).bola(0.28, 8, 4, gola.darkened(0.18))
	# Gola: duas voltas de mecha, a de fora mais curta e mais escura.
	for v in 2:
		for i in 11:
			var a := TAU * (i + v * 0.5) / 11.0
			var r := 0.24 + 0.05 * v
			var d := Vector3(cos(a), sin(a), 0)
			var pta := d * (r + 0.20 - 0.03 * v) + Vector3(0, 0.0, 0.14)
			var lad := d.cross(Vector3.BACK) * 0.085
			var o := d * r + Vector3(0, 0.02, -0.34 + 0.13 * v)
			var tom := gola.lightened(0.08 * (i % 2)) if v == 0 else gola.lerp(pelo, 0.6)
			m.em(Vector3.ZERO)
			m.tri(o - lad, o + lad, pta + Vector3(0, 0.02, -0.2 + 0.13 * v), tom, Vector3.ZERO)
			m.tri(o - lad, o + lad, pta + Vector3(0, 0.02, -0.2 + 0.13 * v), tom.darkened(0.3), pta * 3.0)
	_por(m, corpo)
	# Pés: canela curta e três garras em gancho.
	var pes := _junta("pes", corpo, Vector3(0, -0.02, 0.62))
	m = Malha.new()
	for s: float in [-1.0, 1.0]:
		Obra.viga_de(m.em(Vector3.ZERO), Vector3(0.11 * s, 0, -0.04), Vector3(0.14 * s, 0.0, 0.22), 0.028, escuro)
		for k in 3:
			var x := 0.14 * s + (k - 1) * 0.045
			Obra.viga_de(m.em(Vector3.ZERO), Vector3(x, 0, 0.20), Vector3(x + (k - 1) * 0.02, 0.05, 0.30), 0.016, escuro.lightened(0.1))
			m.em(Vector3(x + (k - 1) * 0.02, 0.05, 0.295), Vector3(20, 0, 0)).tubo(0.017, 0.0, 0.10, 4, Color("#e8dcc4"))
	_por(m, pes)
	var cab := _junta("pescoco", corpo, Vector3(0, 0.08, -0.46))
	m = Malha.new()
	m.em(Vector3(0, 0.02, -0.04), Vector3.ZERO, Vector3(1.0, 0.92, 0.95)).bola(0.255, 10, 7, pelo.lightened(0.05), 0.03, 7)
	m.em(Vector3(0, -0.055, -0.20), Vector3.ZERO, Vector3(1.05, 0.72, 0.95)).bola(0.135, 8, 5, gola.lerp(pelo, 0.35))
	for s: float in [-1.0, 1.0]:      # bochecha em tufo
		m.em(Vector3(0.16 * s, -0.08, -0.08), Vector3(20, 0, -118 * s)).tubo(0.10, 0.0, 0.21, 5, gola)
	# Focinho: folha do nariz, narina, boca aberta com presa comprida.
	m.em(Vector3(0, 0.005, -0.325), Vector3(-16, 0, 0), Vector3(1.0, 1.0, 0.45)).tubo(0.062, 0.0, 0.15, 5, pele.lightened(0.18))
	m.em(Vector3(0, -0.02, -0.325), Vector3.ZERO, Vector3(1.25, 0.6, 0.7)).bola(0.055, 6, 4, pele)
	m.em(Vector3(0, -0.125, -0.235), Vector3(14, 0, 0), Vector3(1.0, 0.55, 1.0)).bola(0.105, 8, 4, Color("#3a0d18"))
	m.em(Vector3(0, -0.175, -0.21), Vector3(24, 0, 0), Vector3(1.0, 0.36, 1.05)).bola(0.10, 8, 4, pelo.lerp(gola, 0.3))
	for s: float in [-1.0, 1.0]:
		m.em(Vector3(0.062 * s, -0.095, -0.312), Vector3(188, 0, 6 * s)).tubo(0.024, 0.0, 0.135, 5, Color("#fff6e0"))
		m.em(Vector3(0.042 * s, -0.165, -0.300), Vector3(-8, 0, 0)).tubo(0.013, 0.0, 0.055, 4, Color("#fff6e0"))
		# Olho grande, pálpebra caída para dentro: bravo sem ser caveira.
		m.em(Vector3(0.115 * s, 0.045, -0.225), Vector3.ZERO, Vector3(1, 1.05, 0.7)).bola(0.066, 8, 6, Color("#241018"))
		m.brasa().em(Vector3(0.118 * s, 0.042, -0.252), Vector3.ZERO, Vector3(1, 1.05, 0.6)).bola(0.050, 8, 5, c[4])
		m.tex().em(Vector3(0.116 * s, 0.038, -0.282), Vector3.ZERO, Vector3(0.45, 1.2, 0.4)).bola(0.026, 6, 4, Color("#1a0a10"))
		m.em(Vector3(0.118 * s, 0.098, -0.245), Vector3(-14, 12 * -s, 24 * s)).caixa(Vector3(0.155, 0.045, 0.09), pelo.darkened(0.12))
		# Orelha em lança, com miolo rosado virado para a frente.
		var raiz := Vector3(0.13 * s, 0.16, 0.0)
		var pt := Vector3(0.31 * s, 0.66, 0.02)
		var fo := Vector3(0.285 * s, 0.22, 0.05); var de := Vector3(0.045 * s, 0.25, 0.03)
		var mf := Vector3(0.345 * s, 0.42, 0.06); var md := Vector3(0.13 * s, 0.46, 0.04)
		var fundo := Vector3(0.20 * s, 0.34, 0.12)
		m.em(Vector3.ZERO)
		var volta := [de, md, pt, mf, fo, raiz]
		for i in 6:
			var a: Vector3 = volta[i]; var b: Vector3 = volta[(i + 1) % 6]
			m.tri(a, b, fundo, pelo.lightened(0.06 * (i % 2)), Vector3(0.2 * s, 0.4, -3))
			m.tri(a.lerp(fundo, 0.16), b.lerp(fundo, 0.16), fundo + Vector3(0, 0, -0.025), pele.darkened(0.08 + 0.10 * (i % 2)), Vector3(0.2 * s, 0.4, 3))
	for i in 3: m.em(Vector3((i - 1) * 0.055, 0.21, -0.07), Vector3(-26, 0, (1 - i) * 16)).tubo(0.045, 0.0, 0.17 - 0.03 * absi(i - 1), 4, escuro)
	_por(m, cab)
	for s: float in [-1.0, 1.0]:
		var l := "e" if s < 0 else "d"
		var asa := _junta("asa" + l, corpo, Vector3(0.20 * s, 0.10, -0.16))
		var e := func(v: Vector3) -> Vector3: return Vector3(v.x * s, v.y, v.z)
		var pano := func(mm: Malha, a: Vector3, b: Vector3, d: Vector3, cor: Color) -> void:
			mm.tri(a, b, d, cor, Vector3.DOWN * 9.0)
			mm.tri(a, b, d, cor.lightened(0.10), Vector3.UP * 9.0)
		var cot: Vector3 = e.call(Vector3(0.40, 0.04, 0.18)); var pun: Vector3 = e.call(PUNHO)
		var t5: Vector3 = e.call(PUNHO + Vector3(0.06, -0.08, 0.92))
		var bai: Vector3 = e.call(Vector3(-0.04, -0.06, 0.70)); var mei: Vector3 = e.call(Vector3(0.44, -0.04, 0.54))
		m = Malha.new()
		m.em(Vector3.ZERO)
		pano.call(m, Vector3.ZERO, cot, bai, pele.darkened(0.30))
		pano.call(m, cot, mei, bai, pele.darkened(0.18))
		pano.call(m, cot, t5, mei, pele.darkened(0.06))
		pano.call(m, cot, pun, t5, pele)
		pano.call(m, Vector3.ZERO, pun, cot, pele.darkened(0.22))
		Obra.viga_de(m, Vector3.ZERO, cot, 0.055, pelo)
		Obra.viga_de(m, cot, pun, 0.040, escuro.lightened(0.06))
		Obra.viga_de(m, pun, t5, 0.020, escuro)
		m.em(cot).bola(0.052, 6, 4, pelo)
		_por(m, asa)
		var mao := _junta("mao" + l, asa, pun)
		m = Malha.new()
		m.em(Vector3.ZERO).bola(0.055, 6, 4, escuro.lightened(0.06))
		m.em(Vector3(0, 0.02, -0.02), Vector3(-70, 0, -30 * s)).tubo(0.028, 0.0, 0.17, 5, Color("#e8dcc4"))
		var frente: Vector3 = e.call(Vector3(0.62, 0.05, -0.14))
		var dedos: Array = [e.call(Vector3(1.28, 0.0, 0.16)), e.call(Vector3(1.02, -0.03, 0.66)), e.call(Vector3(0.55, -0.05, 0.92)), t5 - pun]
		m.em(Vector3.ZERO)
		pano.call(m, Vector3.ZERO, frente, dedos[0], pele.darkened(0.12))
		for k in 3:
			var a: Vector3 = dedos[k]; var b: Vector3 = dedos[k + 1]
			var vao := (a + b) * 0.5 * 0.80
			pano.call(m, Vector3.ZERO, a, vao, pele.lightened(0.04 * k))
			pano.call(m, Vector3.ZERO, vao, b, pele.darkened(0.10))
		Obra.viga_de(m, Vector3.ZERO, frente, 0.030, escuro)
		Obra.viga_de(m, frente, dedos[0], 0.018, escuro)
		for k: int in [1, 2]: Obra.viga_de(m, Vector3.ZERO, dedos[k], 0.017, escuro)
		_por(m, mao)

## Ângulos em graus: [corpo x, corpo y, asa(x,y,z), mao(x,y,z), aperto da mao, cabeça x]
const POSES := {
	"planar": [0.0, 0.0, Vector3(0, 0, 10), Vector3(0, 0, -8), 1.0, -8.0],
	"rasante": [-10.0, 0.0, Vector3(0, -8, 16), Vector3(0, -14, -14), 1.0, 14.0],
	"mergulho": [-62.0, 0.0, Vector3(0, -48, 14), Vector3(0, -34, -6), 0.9, 42.0],
	"grito": [34.0, 0.0, Vector3(0, 14, 38), Vector3(0, 4, 18), 1.0, -18.0],
	"caido": [4.0, -0.18, Vector3(0, -22, -4), Vector3(0, -40, -4), 0.9, -22.0],
	"pendurado": [-90.0, 0.0, Vector3(0, 45, -86), Vector3(0, -128, -20), 0.74, -34.0],
}

func _mover(estado: String, vel: float, delta: float) -> void:
	fase += delta * (6.0 + vel * 0.55)
	var k := 1.0 - exp(-9.0 * delta)
	var bate := 0.0
	var pose: Array = POSES.get(estado, POSES.planar)
	match estado:
		"voar": bate = 1.0
		"grito": bate = 0.25
		"rasante": bate = 0.12
		"caido": bate = 0.10 if vel > 0.0 else 0.0
	var s := sin(fase); var s2 := sin(fase - 0.95)
	# A palma atrasa em relação ao braço, e o corpo sobe quando a asa desce.
	j.corpo.rotation.x = lerp_angle(j.corpo.rotation.x, deg_to_rad(pose[0]), k)
	j.corpo.position.y = lerpf(j.corpo.position.y, float(pose[1]) - s * 0.10 * bate, k)
	j.pescoco.rotation.x = lerp_angle(j.pescoco.rotation.x, deg_to_rad(float(pose[5]) + (8.0 * sin(fase * 5.0) if estado == "grito" else 0.0)), k)
	j.pescoco.rotation.y = lerp_angle(j.pescoco.rotation.y, 0.28 * sin(fase * 0.13) if estado == "pendurado" else 0.25 * sin(fase * 0.8) if estado == "caido" else 0.0, k)
	j.pes.rotation.x = lerp_angle(j.pes.rotation.x, 0.0 if estado in ["pendurado", "mergulho"] else 0.55, k)
	var asa: Vector3 = pose[2]; var mao: Vector3 = pose[3]
	for l: String in ["d", "e"]:
		var d := 1.0 if l == "d" else -1.0
		var a := Vector3(asa.x, asa.y * d, (asa.z + s * 42.0 * bate) * d) * (PI / 180.0)
		var b := Vector3(mao.x, mao.y * d, (mao.z + s2 * 36.0 * bate) * d) * (PI / 180.0)
		j["asa" + l].quaternion = j["asa" + l].quaternion.slerp(Quaternion.from_euler(a), k * (1.8 if bate > 0.5 else 1.0) if k < 0.5 else 1.0)
		j["mao" + l].quaternion = j["mao" + l].quaternion.slerp(Quaternion.from_euler(b), k * (1.8 if bate > 0.5 else 1.0) if k < 0.5 else 1.0)
		j["mao" + l].scale = Vector3.ONE * lerpf(j["mao" + l].scale.x, float(pose[4]), k)
