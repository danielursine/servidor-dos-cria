class_name ModeloCogumelo
extends ModeloBicho
## Cogumelo com pernas: chapéu largo de pinta acesa, cara emburrada no talo e dois pés que batem no chão.
## Provisório até haver modelo pronto com licença: malha do projeto, animada por código como o slime.

func _cogumelo_vivo(c: Array) -> void:
	var corpo := _junta("corpo", self, Vector3(0, 0.26, 0))
	var m := Malha.new(); m.varia = 0.04
	m.em(Vector3(0, -0.04, 0)).tubo(0.17, 0.23, 0.16, 8, c[2].darkened(0.12), c[2]); m.em(Vector3(0, 0.12, 0)).tubo(0.23, 0.17, 0.34, 8, c[2], c[2].lightened(0.1))
	for s: float in [-1.0, 1.0]:
		m.em(Vector3(0.085 * s, 0.25, -0.195), Vector3.ZERO, Vector3(0.9, 1.0, 0.5)).bola(0.055, 7, 5, Color("#fffdf0")); m.em(Vector3(0.078 * s, 0.24, -0.224), Vector3.ZERO, Vector3(0.8, 1.1, 0.4)).bola(0.028, 6, 4, Color("#241034"))
		m.em(Vector3(0.090 * s, 0.325, -0.205), Vector3(0, 0, 24 * s)).caixa(Vector3(0.11, 0.026, 0.04), c[1].darkened(0.3))
	m.em(Vector3(0, 0.125, -0.222)).caixa(Vector3(0.10, 0.022, 0.03), c[1].darkened(0.45))
	_por(m, corpo)
	var ch := _junta("chapeu", corpo, Vector3(0, 0.42, 0)); var h := Malha.new(); h.varia = 0.04
	h.brasa().em(Vector3(0, -0.02, 0)).tubo(0.50, 0.16, 0.05, 11, c[0].lightened(0.25)); h.tex()
	h.em(Vector3(0, -0.02, 0)).tubo(0.52, 0.47, 0.11, 11, c[0].darkened(0.15)); h.em(Vector3(0, 0.09, 0)).tubo(0.47, 0.27, 0.18, 11, c[0]); h.em(Vector3(0, 0.27, 0)).tubo(0.27, 0.0, 0.10, 11, c[0].lightened(0.12))
	h.brasa()
	for i in 9:
		var a := i * 2.399; var u := 0.25 + 0.7 * (i % 3) / 2.0; var r := lerpf(0.20, 0.45, u)
		h.em(Vector3(cos(a) * r, lerpf(0.28, 0.12, u * u), sin(a) * r), Vector3(0, -rad_to_deg(a), -lerpf(18, 58, u)), Vector3(1, 0.4, 1)).bola(0.055 + 0.02 * (i % 2), 6, 3, c[1].lightened(0.45))
	_por(h, ch)
	for s: float in [-1.0, 1.0]:
		var p := _junta("pe_d" if s > 0 else "pe_e", self, Vector3(0.12 * s, 0.24, 0)); var q := Malha.new()
		q.em(Vector3(0, -0.18, 0)).tubo(0.05, 0.065, 0.20, 6, c[2].darkened(0.25)); q.em(Vector3(0, -0.195, -0.05), Vector3.ZERO, Vector3(1, 0.55, 1.5)).bola(0.085, 7, 4, c[1].darkened(0.25))
		_por(q, p)

func _mover(estado: String, vel: float, delta: float) -> void:
	fase += delta * (2.0 + vel * 3.2)
	var k := 1.0 - exp(-13.0 * delta); var s := sin(fase); var incha := 1.0; var alto := 0.26
	match estado:
		"aviso": incha = 1.35 + 0.08 * sin(fase * 11.0)          # enche o chapéu: dá para ver que vai estourar
		"ataque": incha = 0.62
		"tonto", "dormir": incha = 0.85; alto = 0.16
		"morto": incha = 0.25; alto = 0.05
	j.chapeu.scale = j.chapeu.scale.lerp(Vector3(incha, lerpf(1.0, incha, 0.7), incha), k)
	j.corpo.position.y = lerpf(j.corpo.position.y, alto + (0.045 * absf(s) if vel > 0.2 else 0.012 * s), k)
	j.corpo.rotation.z = lerpf(j.corpo.rotation.z, 0.13 * s if vel > 0.2 else 0.22 * sin(fase * 1.5) if estado == "tonto" else 0.0, k)
	j.chapeu.rotation.x = lerpf(j.chapeu.rotation.x, 0.20 if vel > 0.2 else 0.05 * s, k)
	for n: Array in [["pe_d", 1.0], ["pe_e", -1.0]]: j[n[0]].rotation.x = lerpf(j[n[0]].rotation.x, 0.75 * s * float(n[1]) if vel > 0.2 else 0.0, k); j[n[0]].scale = Vector3.ONE * (0.2 if estado == "morto" else 1.0)
