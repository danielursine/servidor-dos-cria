class_name Fofuo
## Bicho de Vênus. O 1 (orelha caída, cor de pêssego) é o comum; 0 e 2 aparecem de vez em quando.

## Fofúo em três silhuetas: 0 pompom de orelha de gato, 1 gota de orelha comprida caída, 2 urso baixo de topete.
## longe: a mesma forma com um terço dos triângulos, para a distância e para a sombra.
static func malha(v: int, longe := false) -> Malha:
	var m := Malha.new(); m.varia = 0.02
	if longe: m.grosso = 0.5
	var cima: Color = [Color("#ff9cc4"), Color("#ffb79f"), Color("#e889d8")][v]
	var baixo: Color = [Color("#fff1ea"), Color("#fff3df"), Color("#ffe9f6")][v]
	var fundo: Color = [Color("#d65f94"), Color("#d9775f"), Color("#a94fa0")][v]
	var eixo: Vector3 = [Vector3(0.47, 0.45, 0.45), Vector3(0.43, 0.52, 0.42), Vector3(0.52, 0.40, 0.46)][v]
	var meio := Vector3(0, eixo.y + 0.05, 0)
	# Superfície do corpo na direção d; a gota afina em cima.
	var pele := func(d: Vector3) -> Vector3:
		var k := 1.0 - (0.26 * smoothstep(-0.2, 1.0, d.y) if v == 1 else 0.0)
		return meio + Vector3(d.x * eixo.x * k, d.y * eixo.y, d.z * eixo.z * k)
	var cor_em := func(y: float) -> Color: return fundo.lerp(cima, smoothstep(-1.0, 0.1, y)).lerp(cima.lightened(0.25), smoothstep(0.5, 1.0, y))
	var ini := m._v.size()
	m.em(meio, Vector3.ZERO, eixo * 0.97 * (Vector3(0.93, 1, 0.93) if v == 1 else Vector3.ONE)).bola(1.0, 18, 12, cima.darkened(0.08))
	m.em(Vector3.ZERO)
	# Pelo deitado, em fileiras que se cobrem: a de cima tampa a raiz da de baixo.
	var fil := 8 if longe else 15
	for j in fil:
		var y := 0.97 - 1.80 * j / (fil - 1.0); var h := sqrt(maxf(0.0, 1.0 - y * y)); var q := maxi(5, int((20 if longe else 40) * h))
		for i in q:
			var a := TAU * (i + 0.5 * (j % 2)) / q + sin(i * 7.1 + j) * 0.04
			var d := Vector3(sin(a) * h, y, -cos(a) * h)
			if d.z < 0.0 and Vector2(d.x / 0.76, (d.y - 0.08) / (0.62 if v == 2 else 0.54)).length() < 1.0: continue
			var o: Vector3 = pele.call(d); var fora := (d / eixo).normalized()
			var desce := (Vector3.DOWN - fora * Vector3.DOWN.dot(fora)); desce = desce.normalized() if desce.length() > 0.05 else Vector3(sin(a), 0, -cos(a))
			var comp := (0.155 + 0.035 * sin(i * 5.7 + j * 2.0)) * (1.75 if longe else 1.0); var u := fora.cross(desce).normalized() * (0.056 + 0.010 * sin(i * 3.3 + j)) * (1.9 if longe else 1.0)
			var p1 := o + desce * comp * 0.55 + fora * 0.045; var p2 := o + desce * comp + fora * (0.050 + 0.02 * sin(i * 2.1 + j))
			var c: Color = cor_em.call(y); c = c.lightened(0.10 * (0.5 + 0.5 * sin(i * 2.7 + j * 1.9)))
			o -= fora * 0.02
			m.quad(o - u, o + u, p1 + u * 0.92, p1 - u * 0.92, c, meio)
			m.tri(p1 - u * 0.92, p1 + u * 0.92, p2, c.lightened(0.12), meio)
	# Pelo recebe luz como uma bola só, não como mil placas.
	for i in range(ini, m._v.size()): m._n[i] = ((m._v[i] - meio) / (eixo * eixo)).normalized()
	var rosto: Vector3 = pele.call(Vector3(0, 0.06, -0.998)); var ry := rosto.y; var rz := rosto.z
	ini = m._v.size()
	var cr := Vector3(0, ry, rz + 0.155)
	m.em(cr, Vector3.ZERO, Vector3(0.335, 0.235, 0.185)).bola(1.0, 18, 10, baixo)
	for i in range(ini, m._v.size()): m._n[i] = ((m._v[i] - cr) / Vector3(0.112, 0.055, 0.034)).normalized()
	for s: float in [-1.0, 1.0]:
		m.em(Vector3(0.150 * s, ry + 0.030, rz - 0.010), Vector3(0, -20 * s, 0), Vector3(0.80, 1.05, 0.35)).bola(0.082, 14, 8, Color("#2a1430"))
		m.em(Vector3(0.150 * s - 0.024, ry + 0.062, rz - 0.040)).bola(0.024, 8, 5, Color("#ffffff"))
		m.em(Vector3(0.150 * s + 0.022, ry - 0.004, rz - 0.040)).bola(0.012, 6, 4, Color("#ffc4e4"))
		m.em(Vector3(0.232 * s, ry - 0.070, rz + 0.022), Vector3(0, -42 * s, 0), Vector3(1.0, 0.6, 0.3)).bola(0.045, 10, 5, Color("#ff86ab"))
		m.em(Vector3(0.18 * s, 0.05, -0.27), Vector3.ZERO, Vector3(1.0, 0.62, 1.3)).bola(0.105, 10, 6, fundo.lightened(0.15))
		m.em(Vector3(0.016 * s, ry - 0.036, rz - 0.032)).bola(0.021, 8, 5, Color("#d93a68"))
		# Sorriso
		for i in 0 if longe else 5:
			var a := lerpf(0.15, 2.4, i / 4.0); m.em(Vector3((0.020 + 0.020 * (1.0 - cos(a))) * s, ry - 0.082 - 0.016 * sin(a), rz - 0.024)).bola(0.0065, 5, 3, Color("#7a2848"))
		if v == 0:
			var b: Vector3 = pele.call(Vector3(0.55 * s, 0.80, 0.0))
			m.em(b - Vector3(0, 0.05, 0), Vector3(0, 0, -26 * s), Vector3(1, 1, 0.5)).cilindro(0.135, 0.02, 0.27, 9, cima)
			m.em(b + Vector3(0, -0.03, -0.045), Vector3(0, 0, -26 * s), Vector3(1, 1, 0.35)).cilindro(0.085, 0.012, 0.19, 7, baixo)
		elif v == 1:
			var x: Vector3 = pele.call(Vector3(0.62 * s, 0.76, 0.0)) - Vector3(0.04 * s, 0, 0)
			for i in 4:
				m.em(x, Vector3(0, 0, -[98.0, 146.0, 168.0, 176.0][i] * s), Vector3(1, 1, 0.42)).cilindro([0.075, 0.095, 0.125, 0.125][i], [0.095, 0.125, 0.125, 0.03][i], 0.17, 10, cima.lerp(baixo, i * 0.22))
				x = m.t * Vector3(0, 0.15, 0)
		else:
			var b: Vector3 = pele.call(Vector3(0.70 * s, 0.68, 0.0))
			m.em(b, Vector3.ZERO, Vector3(1, 1, 0.55)).bola(0.125, 12, 7, cima)
			m.em(b + Vector3(0, 0.0, -0.045), Vector3.ZERO, Vector3(1, 1, 0.4)).bola(0.078, 10, 6, baixo)
	m.em(Vector3(0, ry - 0.058, rz - 0.030), Vector3.ZERO, Vector3(1, 1, 0.6)).cilindro(0.0, 0.033, 0.030, 8, Color("#d93a68"))
	# Rabo e topete
	var tras: Vector3 = pele.call(Vector3(0, -0.25, 0.97))
	for i in 3: m.em(tras + Vector3([0.0, 0.07, -0.05][i], 0.05 * i, 0.05 + 0.02 * i)).bola(0.11, 10, 6, cima.lerp(baixo, 0.4 + 0.2 * i))
	if v != 1:
		var topo: Vector3 = pele.call(Vector3(0, 1, 0))
		for i in 5: m.em(topo + Vector3((i - 2) * 0.030, -0.03, -0.03), Vector3(-28 - i * 3, 0, (2 - i) * 21), Vector3(1, 1, 0.6)).cilindro(0.05, 0.0, 0.20 + (0.05 if i == 2 else 0.0), 6, cima.lerp(baixo, 0.55))
	else:   # florzinha na testa
		var o: Vector3 = pele.call(Vector3(0.18, 0.80, -0.57))
		for i in 5: m.em(o + Vector3(cos(i * 1.257), sin(i * 1.257), -0.25) * 0.045, Vector3.ZERO, Vector3(1, 1, 0.5)).bola(0.036, 7, 4, Color("#ffffff"))
		m.em(o + Vector3(0, 0, -0.030)).bola(0.024, 7, 4, Color("#ffcf5a"))
	return m
