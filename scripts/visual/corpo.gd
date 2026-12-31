class_name Corpo
extends RefCounted
## Escultor dos moradores e fregueses. Recebe o dicionário "visual" (dados/npcs.json) e devolve
## uma malha só, com esqueleto: um personagem, uma chamada de desenho.
##
## Tudo é feito de anéis empilhados e costurados, espelhados em X. As medidas abaixo são de um
## adulto de 1,80; altura, sexo, idade e peso mudam os anéis e as juntas juntos.
## Chaves do visual (todas opcionais):
##   sexo m|f, idade crianca|jovem|adulto|velho, altura (m), peso (1 = médio), pele, olhos, cor_cabelo
##   cabelo: curto topete cacheado longo coque tranca rabo calvo raspado | barba: curta cheia longa bigode cavanhaque
##   traje: camisa colete tunica vestido manto couraca | roupa, roupa2 (detalhe), calca, bota (cores), manga: longa curta larga
##   avental, capa, cachecol (cores) | chapeu: palha mago capuz elmo boina lenco mineiro pena coroa
##   itens: bolsa cesta lanca picareta martelo vassoura caixa arco aljava mochila cajado cinto_ferramentas colar livro

const LADOS := 12
var longe := false           ## versão simples, para quem está a mais de PERTO metros e para a sombra
var ap: Dictionary
var jp := {}                 ## junta -> posição de repouso
var pais := {}
var esc := 1.0
var _ix := {}                ## osso -> índice
var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _c := PackedColorArray()
var _uv := PackedVector2Array()
var _t := PackedFloat32Array()
var _o := PackedInt32Array()
var _w := PackedFloat32Array()
var _i := PackedInt32Array()
var _perf: Array = []        ## contorno de fora do tronco: [y, rx, rz, cz], de baixo para cima
var _ruido := 0
var _tec := 40                ## pintura das próximas peças: 40 pano, 41 saia, 42 cabelo, 43 pele, 44 couro, 255 lisa
const REPETE := {40: 0.40, 41: 0.55, 42: 0.15, 43: 0.5, 44: 0.30, 25: 0.7}
var _cb := 1.0               ## escala da cabeça
var _cabeca0 := Vector3.ZERO
var pele: Color; var roupa: Color; var roupa2: Color; var calca: Color; var bota: Color; var cab: Color
var fem := false; var velho := false; var cri := false; var peso := 1.0

func _init(visual: Dictionary) -> void:
	ap = visual
	pele = Color(ap.get("pele", "#d8a47c")); roupa = Color(ap.get("roupa", "#8a6a4a"))
	roupa2 = Color(ap.get("roupa2", "#f0e2c4")); calca = Color(ap.get("calca", "#5a4636")); bota = Color(ap.get("bota", "#6a4228"))
	cab = Color(ap.get("cor_cabelo", "#3a2418"))
	fem = ap.get("sexo", "m") == "f"
	cri = ap.get("idade", "adulto") == "crianca"; velho = ap.get("idade", "adulto") == "velho"
	peso = float(ap.get("peso", 1.0))
	esc = float(ap.get("altura", 1.18 if cri else (1.68 if fem else 1.78))) / 1.80
	_cb = 1.25 * pow(esc, 0.42)
	_ler()

## O esqueleto é o do aprendiz (mesmos movimentos); as mãos e as botas também são as dele.
const CRANIO := Vector3(0, -0.047, -0.030)     ## da junta da cabeça dele à base do nosso crânio
static var INFO := {}
static var PECAS := {}
static var REPOUSO := {}
static func _ler() -> void:
	if not INFO.is_empty(): return
	INFO = JSON.parse_string(FileAccess.get_file_as_string("res://recursos/personagem/aprendiz_juntas.json"))
	PECAS = JSON.parse_string(FileAccess.get_file_as_string("res://recursos/personagem/aldeao_pecas.json"))
	for n: String in INFO.juntas: REPOUSO[n] = ModeloHumano._v(INFO.juntas[n]) + (REPOUSO[INFO.pai[n]] if INFO.pai[n] != "" else Vector3.ZERO)

## Posição das juntas em relação à junta mãe, já na escala da pessoa.
func juntas() -> Dictionary:
	var d := {}
	for n: String in INFO.juntas: d[n] = ModeloHumano._v(INFO.juntas[n])
	var est := 0.020 if fem else 0.026 if cri else 0.0          # ombro mais estreito
	d.braco_d.x -= est; d.braco_e.x += est
	for k: String in d: d[k] *= esc
	d.palpebra = CRANIO * esc + Vector3(0, OLHO_Y + 0.0155, 0) * _cb
	d.boca = CRANIO * esc + Vector3(0, BOCA_Y - 0.001, 0) * _cb
	for l: Array in [["sob_e", -1.0], ["sob_d", 1.0]]: d[l[0]] = CRANIO * esc + Vector3(0.037 * l[1], OLHO_Y + 0.030, -0.10) * _cb
	return d

## Peça do aprendiz (mão, bota) assentada na junta desta pessoa.
func _do_aprendiz(nome: String, junta: String, tam: Vector3, cor_pele: Color, cor_couro: Color) -> void:
	var q: Dictionary = PECAS[nome]
	var o: Vector3 = jp[junta] / esc; var r: Vector3 = REPOUSO[junta]
	var um := _v.size()
	for i in q.pele.size():
		var p := Vector3(q.v[i * 3], q.v[i * 3 + 1], q.v[i * 3 + 2]) - r
		var n := Vector3(q.n[i * 3], q.n[i * 3 + 1], q.n[i * 3 + 2])
		var w: Array = []
		for k in 4:
			if q.w[i * 4 + k] > 0.0: w.append([q.ossos[int(q.o[i * 4 + k])], q.w[i * 4 + k]])
		var eh: bool = int(q.pele[i]) == 1
		var c := cor_pele if eh else cor_couro
		_vert(o + p * tam, n, Color(c, (50.0 if eh else 51.0) / 255.0), n, w, Vector2(q.uv[i * 2], q.uv[i * 2 + 1]))
	for i in range(0, q.i.size(), 3):       # o glTF enrola ao contrário
		for k: int in [0, 2, 1]: _i.append(um + int(q.i[i + k]))

# ---------------------------------------------------------------- costura
## Malha de pontos em linhas. cores: uma por faixa entre linhas. pesos: por linha (lista de [osso, peso])
## ou Callable(ponto). meio: centro de cada linha, para saber o lado de fora.
func grade(linhas: Array, cores: Array, pesos: Variant, meio: Array, fecha := true, avesso := false) -> void:
	var nl := linhas.size(); var nc: int = linhas[0].size()
	var faces := nc if fecha else nc - 1
	var fn: Array = []
	var fora := 0.0
	for r in nl - 1:
		var f: Array[Vector3] = []
		for i in faces:
			var k := (i + 1) % nc
			var a: Vector3 = linhas[r][i]; var b: Vector3 = linhas[r][k]; var d: Vector3 = linhas[r + 1][i]; var e: Vector3 = linhas[r + 1][k]
			var nn := (e - a).cross(d - b)
			nn = nn.normalized() if nn.length_squared() > 1e-14 else Vector3.ZERO
			f.append(nn)
			fora += nn.dot((a + b + d + e) * 0.25 - (meio[r] + meio[r + 1]) * 0.5)
		fn.append(f)
	var sinal := 1.0 if fora >= 0.0 else -1.0
	if avesso: sinal = -sinal
	var passo := 0.0; var u0 := fposmod(_ruido * 0.37, 1.0); var alto := 0.0
	for i in faces: passo += ((linhas[nl / 2][(i + 1) % nc] - linhas[nl / 2][i]) as Vector3).length()
	passo /= faces
	for r in nl - 1:
		var desce := 0.0
		for i in nc: desce += ((linhas[r + 1][i] - linhas[r][i]) as Vector3).length() / nc
		for i in faces:
			var k := (i + 1) % nc
			var nf: Vector3 = fn[r][i]
			if nf == Vector3.ZERO: continue
			_ruido += 1
			var cor: Color = cores[mini(r, cores.size() - 1)]
			var tec: int = 43 if cor == pele else _tec
			var rep: float = REPETE.get(tec, 1.0)
			if tec == 255: cor = cor.lightened(0.05 * fposmod(sin(_ruido * 12.9) * 437.5, 1.0))
			cor.a = tec / 255.0
			var ps: Array = []; var ns: Array = []; var ts: Array = []; var ws: Array = []
			for q: Array in [[r, i], [r, k], [r + 1, k], [r + 1, i]]:
				var p: Vector3 = linhas[q[0]][q[1]]
				var s := Vector3.ZERO; var tudo := Vector3.ZERO
				for rr: int in [q[0] - 1, q[0]]:
					for ii: int in [q[1] - 1, q[1]]:
						if rr < 0 or rr >= nl - 1: continue
						if not fecha and (ii < 0 or ii >= faces): continue
						var v: Vector3 = fn[rr][posmod(ii, nc)]
						tudo += v
						if v.dot(nf) > 0.45: s += v
				ps.append(p); ns.append(s.normalized() * sinal); ts.append((tudo.normalized() if tudo.length() > 0.01 else nf) * sinal)
				ws.append(pesos.call(p) if pesos is Callable else pesos[q[0]])
			var um := _v.size()
			for x in 4: _vert(ps[x], ns[x], cor, ts[x], ws[x], Vector2(u0 + (i + (1 if x in [1, 2] else 0)) * passo / rep, (alto + (desce if x > 1 else 0.0)) / rep))
			for tri: Array in [[0, 1, 2], [0, 2, 3]]:
				var a: Vector3 = ps[tri[0]]; var b: Vector3 = ps[tri[1]]; var d: Vector3 = ps[tri[2]]
				var g := (b - a).cross(d - a)
				if g.length_squared() < 1e-14: continue
				var ordem: Array = tri if g.dot(nf * sinal) < 0.0 else [tri[0], tri[2], tri[1]]
				for x: int in ordem: _i.append(um + x)
		alto += desce

func _vert(p: Vector3, n: Vector3, cor: Color, t: Vector3, w: Array, uv := Vector2.ZERO) -> void:
	_v.append(p * esc); _n.append(n); _c.append(cor); _uv.append(uv)
	_t.append_array([t.x, t.y, t.z, 1.0])
	var soma := 0.0
	for q: Array in w: soma += float(q[1])
	for i in 4:
		_o.append(int(_ix[w[i][0]]) if i < w.size() else 0)
		_w.append(float(w[i][1]) / soma if i < w.size() else 0.0)

static func _anel(c: Vector3, rx: float, rz: float, lados: int, q := 2.3, de := -PI, ate := PI, eixo := 0) -> Array:
	var r: Array = []
	var fecha := ate - de > TAU - 0.01
	for i in lados + (0 if fecha else 1):
		var a := de + (ate - de) * i / lados
		var s := sin(a); var k := cos(a)
		var x := signf(s) * pow(absf(s), 2.0 / q) * rx; var z := signf(k) * pow(absf(k), 2.0 / q) * rz
		r.append(c + (Vector3(x, 0, -z) if eixo == 0 else Vector3(x, z, 0)))
	return r

## aneis: [centro, rx, rz, cor, pesos]. A cor vale do anel até o próximo.
func tubo(aneis: Array, lados := LADOS, op := {}) -> void:
	if longe: lados = maxi(5, int(lados * 0.45))
	var ls: Array = []; var cs: Array = []; var ws: Array = []; var ms: Array = []
	for a: Array in aneis:
		var l := _anel(a[0], a[1], a[2], lados, op.get("q", 2.3), op.get("de", -PI), op.get("ate", PI), op.get("eixo", 0))
		if op.get("piso", false):
			for i in l.size(): l[i].y = maxf(l[i].y, 0.0)
		ls.append(l); cs.append(a[3]); ws.append(a[4]); ms.append(a[0])
	var fecha: bool = not op.has("de")
	grade(ls, cs, op.get("pesos", ws), ms, fecha)
	if op.get("dupla", false):
		# O avesso fica 8 mm para dentro: pano com espessura, sem brigar com o traço.
		for i in ls.size():
			for k in ls[i].size(): ls[i][k] -= ((ls[i][k] - ms[i]) as Vector3).normalized() * 0.008
		grade(ls, cs.map(func(c: Color) -> Color: return c.darkened(0.25)), op.get("pesos", ws), ms, fecha, true)

## Mecha, alça, tira: tubo que segue uma curva.
func mecha(a: Vector3, b: Vector3, c: Vector3, r: float, cor: Color, pesos: Variant = "cabeca", raios := [0.55, 1.0, 0.75, 0.08], chato := 1.0, lados := 5) -> void:
	var ls: Array = []; var ms: Array = []; var cs: Array = []
	if longe:
		lados = 3
		raios = [raios[0], raios[raios.size() / 2], raios[-1]]
	var n := raios.size()
	for i in n:
		var k := float(i) / (n - 1)
		var p := a.lerp(b, k).lerp(b.lerp(c, k), k)
		var d := ((b - a).lerp(c - b, k)).normalized()
		var x := d.cross(Vector3.BACK if absf(d.z) < 0.85 else Vector3.UP).normalized()
		var y := d.cross(x)
		var l: Array = []
		for q in lados:
			var g := TAU * q / lados
			l.append(p + (x * cos(g) + y * sin(g) * chato) * r * float(raios[i]))
		ls.append(l); ms.append(p); cs.append(cor.lightened(0.06 * i / n))
	var w: Array = []
	for i in n: w.append([[pesos, 1.0]] if pesos is String else pesos)
	grade(ls, cs, w, ms)

## Peça rígida feita com Malha, presa a um osso (coordenadas do osso).
func peca(m: Malha, osso: String, base := Transform3D.IDENTITY) -> void:
	var o: Vector3 = jp[osso]
	if osso == "cabeca": o += CRANIO * esc
	if osso.begins_with("punho"): base = Transform3D(AnimadorClipes.PEGADA) * base
	for i in m._v.size():
		var p: Vector3 = base * m._v[i]; var n: Vector3 = base.basis * m._n[i]
		_i.append(_v.size()); _vert((o + p) / esc, n, m._c[i], (n + p.normalized() * 0.4).normalized(), [[osso, 1.0]], m._uv[i])

func _nova() -> Malha:
	var m := Malha.new()
	if longe: m.grosso = 0.55
	return m

# ---------------------------------------------------------------- pesos
static func _rampa(a: float, b: float, x: float) -> float: return smoothstep(a, b, x)

func _w_tronco(y: float) -> Array:
	var a := _rampa(0.94, 1.05, y); var b := _rampa(1.10, 1.21, y)
	return [["quadril", 1.0 - a], ["tronco", a * (1.0 - b)], ["peito", a * b]]

## Saia: em cima anda com o quadril, embaixo com as duas coxas, sem rasgar no meio.
func _w_saia(p: Vector3) -> Array:
	if p.y > 0.9: return _w_tronco(p.y)
	var k := _rampa(-0.10, 0.10, p.x)
	var d := _rampa(0.90, 0.60, p.y) * 0.82
	return [["quadril", 1.0 - d], ["coxa_d", d * k], ["coxa_e", d * (1.0 - k)]]

func _w_capa(p: Vector3) -> Array:
	var a := _rampa(1.30, 0.85, p.y); var d := _rampa(0.9, 0.4, p.y) * 0.5; var k := _rampa(-0.15, 0.15, p.x)
	return [["peito", 1.0 - a], ["quadril", a * (1.0 - d)], ["coxa_d", a * d * k], ["coxa_e", a * d * (1.0 - k)]]

# ---------------------------------------------------------------- esculpir
## Só faz contas (nada de cena nem de placa de vídeo): pode rodar fora da linha principal.
func esculpir(ossos: Dictionary, repouso: Dictionary) -> Array:
	_ix = ossos; jp = repouso
	_cabeca0 = jp.cabeca / esc + CRANIO
	_tec = 40; _tronco(); _pernas(); _bracos()
	_tec = 43; _cabeca()
	_tec = 255; _rosto()
	_tec = 42; _penteado(); _barba()
	_tec = 40; _enfeites()
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = _v; arr[Mesh.ARRAY_NORMAL] = _n; arr[Mesh.ARRAY_COLOR] = _c; arr[Mesh.ARRAY_TEX_UV] = _uv
	arr[Mesh.ARRAY_TANGENT] = _t; arr[Mesh.ARRAY_BONES] = _o; arr[Mesh.ARRAY_WEIGHTS] = _w; arr[Mesh.ARRAY_INDEX] = _i
	return arr

func _raio(y: float) -> Array:
	for i in range(1, _perf.size()):
		if y <= _perf[i][0] or i == _perf.size() - 1:
			var a: Array = _perf[i - 1]; var b: Array = _perf[i]
			var k := clampf((y - a[0]) / maxf(b[0] - a[0], 0.0001), 0.0, 1.0)
			return [lerpf(a[1], b[1], k), lerpf(a[2], b[2], k), lerpf(a[3], b[3], k)]
	return [0.1, 0.1, 0.0]

func _tronco() -> void:
	var g := peso - 1.0
	var traje: String = ap.get("traje", "camisa")
	# y, meia largura, meia profundidade, recuo do centro
	var f: Array
	if fem: f = [[0.80, 0.140, 0.108, 0.0], [0.875, 0.166, 0.122, 0.0], [0.94, 0.150, 0.112, 0.0], [1.01, 0.121, 0.092, 0.0], [1.08, 0.124, 0.094, 0.0], [1.16, 0.140, 0.108, -0.006], [1.235, 0.150, 0.124, -0.014], [1.305, 0.152, 0.104, -0.002], [1.365, 0.142, 0.080, 0.006], [1.405, 0.095, 0.064, 0.010], [1.43, 0.058, 0.055, 0.010]]
	elif cri: f = [[0.80, 0.140, 0.112, 0.0], [0.875, 0.152, 0.118, 0.0], [0.94, 0.148, 0.116, -0.004], [1.01, 0.146, 0.116, -0.006], [1.08, 0.146, 0.114, -0.004], [1.16, 0.150, 0.110, 0.0], [1.235, 0.156, 0.106, 0.0], [1.305, 0.156, 0.098, 0.002], [1.365, 0.142, 0.080, 0.006], [1.405, 0.095, 0.064, 0.010], [1.43, 0.060, 0.056, 0.010]]
	else: f = [[0.80, 0.142, 0.110, 0.0], [0.875, 0.156, 0.120, 0.0], [0.94, 0.150, 0.114, 0.0], [1.01, 0.143, 0.106, 0.0], [1.08, 0.152, 0.110, 0.0], [1.16, 0.168, 0.118, -0.002], [1.235, 0.180, 0.122, -0.004], [1.305, 0.182, 0.112, 0.002], [1.365, 0.164, 0.090, 0.008], [1.405, 0.108, 0.070, 0.010], [1.43, 0.064, 0.060, 0.010]]
	for q: Array in f:
		var onde := exp(-pow((float(q[0]) - 1.0) / 0.17, 2.0))    # a barriga cresce mais que o ombro
		q[1] *= 1.0 + g * (0.35 + 0.65 * onde); q[2] *= 1.0 + g * (0.30 + 1.25 * onde); q[3] -= g * 0.075 * onde
		q[1] *= 1.07; q[2] *= 1.17
		q[3] += 0.012 * smoothstep(1.0, 1.18, float(q[0])) + 0.030 * smoothstep(1.16, 1.38, float(q[0]))
	_perf = f
	var corpo := roupa
	if traje == "colete": corpo = roupa2
	if traje == "couraca": corpo = roupa.darkened(0.1)
	var an: Array = []
	for q: Array in f:
		var cor := corpo
		if q[0] < 0.94 and not traje in ["camisa", "colete"]: cor = roupa.darkened(0.06)
		if q[0] < 0.94 and traje in ["camisa", "colete"]: cor = calca
		if q[0] < 0.88: cor = cor.darkened(0.06)
		if q[0] >= 1.40: cor = corpo.darkened(0.1)
		an.append([Vector3(0, q[0], q[3]), q[1], q[2], cor, _w_tronco(q[0])])
	an.insert(0, [Vector3(0, 0.775, 0), 0.05, 0.05, calca.darkened(0.12), _w_tronco(0.7)])
	tubo(an, 14)
	# Gola em pé e pescoço.
	var gola: Color = roupa2 if traje != "colete" else roupa2.darkened(0.12)
	var gz := 0.050
	tubo([[Vector3(0, 1.398, gz), 0.106, 0.088, gola, _w_tronco(1.5)], [Vector3(0, 1.440, gz), 0.088, 0.080, gola, _w_tronco(1.5)], [Vector3(0, 1.446, gz), 0.074, 0.068, gola.darkened(0.2), _w_tronco(1.5)], [Vector3(0, 1.428, gz), 0.060, 0.06, gola, _w_tronco(1.5)]])
	var pr := 0.053 if fem or cri else 0.066 * (1.0 + g * 0.4)
	_tec = 43
	tubo([[Vector3(0, 1.38, gz), pr * 1.1, pr * 1.1, pele.darkened(0.14), [["peito", 1.0]]], [Vector3(0, 1.46, gz - 0.004), pr, pr, pele.darkened(0.14), [["peito", 0.2], ["pescoco", 0.8]]], [Vector3(0, 1.56, gz - 0.018), pr, pr, pele.darkened(0.08), [["cabeca", 1.0]]]], 8)
	_tec = 40
	match traje:
		"camisa":
			_cinto(0.945, bota.darkened(0.2))
			_abertura(roupa.darkened(0.28))
		"colete":
			_casca(0.90, 1.375, -PI + 0.0, -0.42, 0.012, roupa, true); _casca(0.90, 1.375, 0.42, PI, 0.012, roupa, true)
			_cinto(0.945, bota.darkened(0.2), 0.016)
			for y: float in [1.02, 1.11, 1.20]:
				for s: float in [-1.0, 1.0]: _botao(0.50 * s, y, 0.018, Color("#e0b040"))
		"tunica": _saia(0.60, 0.185, 0.165, roupa, roupa2); _cinto(0.985, bota.darkened(0.2)); _abertura(roupa2)
		"vestido": _saia(0.17, 0.285, 0.265, roupa, roupa2); _cinto(1.0, roupa2, 0.006); _abertura(roupa2)
		"manto": _saia(0.07, 0.275, 0.265, roupa, roupa2); _cinto(0.99, roupa2, 0.010); _faixa_frente(roupa2)
		"couraca":
			_saia(0.62, 0.190, 0.170, roupa.darkened(0.1), roupa2)
			_tec = 25
			_casca(1.0, 1.385, -PI, PI, 0.016, Color(ap.get("metal", "#b4bcc8")), false)
			_tec = 40
			_cinto(0.985, bota.darkened(0.2), 0.02)
			for s: float in [-1.0, 1.0]:
				var m := _nova()
				m.varia = 0.02
				m.em(Vector3(0.012 * s, 0.005, 0) * esc, Vector3(0, 0, -s * 14), Vector3(1.0, 0.72, 1.05) * esc).bola(0.088, 10, 6, Color(ap.get("metal", "#b4bcc8")).lightened(0.06))
				peca(m, "braco_d" if s > 0 else "braco_e")

func _cinto(y: float, cor: Color, off := 0.010) -> void:
	_tec = 44
	var r := _raio(y); var a: Array = []
	for q: Array in [[-0.026, -0.004], [-0.022, off], [0.022, off], [0.026, -0.004]]:
		a.append([Vector3(0, y + q[0], r[2]), r[0] + q[1], r[1] + q[1], cor, _w_tronco(y)])
	tubo(a, 14)
	_tec = 40
	var m := _nova()
	m.varia = 0.0
	m.em(Vector3(0, 0, 0)).caixa(Vector3(0.056, 0.05, 0.014) * esc, Color("#d8a83a"))
	m.em(Vector3(0, 0, -0.005) * esc).caixa(Vector3(0.030, 0.026, 0.010) * esc, cor.darkened(0.2))
	peca(m, "tronco", Transform3D(Basis.IDENTITY, Vector3(0, y, r[2] - r[1] - off - 0.006) * esc - (jp.tronco as Vector3)))

## Casaca por cima do tronco: um setor de anéis afastado do corpo.
func _casca(y0: float, y1: float, de: float, ate: float, off: float, cor: Color, barra := false, pesos := Callable()) -> void:
	var a: Array = []
	var n := maxi(2, int((y1 - y0) / 0.16)) if longe else maxi(4, int((y1 - y0) / 0.07))
	for i in n + 1:
		var y := lerpf(y0, y1, float(i) / n)
		var r := _raio(y)
		a.append([Vector3(0, y, r[2]), r[0] + off, r[1] + off, cor.darkened(0.16) if barra and i == 0 else cor, _w_tronco(y)])
	var op := {}
	var lados := 14
	if ate - de < TAU - 0.01:
		op = {"de": de, "ate": ate, "dupla": not longe}; lados = maxi(4, int((ate - de) / TAU * 16.0))
	if pesos.is_valid(): op["pesos"] = pesos
	tubo(a, lados, op)

func _na_frente(ang: float, y: float, off: float) -> Vector3:
	var r := _raio(y)
	return _anel(Vector3(0, y, r[2]), r[0] + off, r[1] + off, 1, 2.3, ang, ang + 1.0)[0]

func _botao(ang: float, y: float, off: float, cor: Color) -> void:
	if longe: return
	var p := _na_frente(ang, y, off)
	var m := _nova()
	m.em(Vector3.ZERO).bola(0.010 * esc, 6, 3, cor)
	peca(m, "peito", Transform3D(Basis.IDENTITY, p * esc - (jp.peito as Vector3)))

## Decote em V com cordão.
func _abertura(cor: Color) -> void:
	var ls: Array = []; var ws: Array = []; var ms: Array = []
	if ap.get("aberta", false):      # camisa aberta até a cintura
		for q: Array in [[0.985, 0.03], [1.06, 0.20], [1.14, 0.33], [1.22, 0.42], [1.30, 0.50], [1.36, 0.60], [1.405, 0.85]]:
			var l: Array = []
			for k: float in [-1.0, -0.5, 0.0, 0.5, 1.0]: l.append(_na_frente(q[1] * k, q[0], 0.006))
			ls.append(l); ws.append(_w_tronco(q[0])); ms.append(Vector3(0, q[0], 0.05))
		grade(ls, [pele.darkened(0.03)], ws, ms, false)
		for k: float in [-1.0, 1.0]:      # lapela, peitoral e o vinco do meio
			mecha(_na_frente(0.04 * k, 0.99, 0.008), _na_frente(0.40 * k, 1.18, 0.022), _na_frente(0.86 * k, 1.41, 0.008), 0.017, roupa2, [["peito", 0.7], ["tronco", 0.3]], [0.5, 1, 1, 0.8])
			mecha(_na_frente(0.05 * k, 1.232, 0.007), _na_frente(0.22 * k, 1.214, 0.010), _na_frente(0.42 * k, 1.245, 0.006), 0.005, pele.darkened(0.20), [["peito", 1.0]], [0.4, 1, 0.8, 0.2])
		mecha(_na_frente(0.0, 1.03, 0.006), _na_frente(0.0, 1.12, 0.009), _na_frente(0.0, 1.24, 0.007), 0.0045, pele.darkened(0.16), [["peito", 0.5], ["tronco", 0.5]], [0.4, 1, 0.8, 0.2])
		return
	for q: Array in [[1.25, 0.012], [1.31, 0.10], [1.36, 0.24], [1.405, 0.5]]:
		var l: Array = []
		for k: float in [-1.0, 0.0, 1.0]: l.append(_na_frente(q[1] * k, q[0], 0.006))
		ls.append(l); ws.append(_w_tronco(q[0])); ms.append(Vector3(0, q[0], 0.05))
	grade(ls, [pele.darkened(0.06)], ws, ms, false)
	for k: float in [-1.0, 1.0]: mecha(_na_frente(0.012 * k, 1.245, 0.006), _na_frente(0.16 * k, 1.33, 0.012), _na_frente(0.52 * k, 1.41, 0.006), 0.009, cor, [["peito", 1.0]], [0.8, 1, 1, 0.8])

func _faixa_frente(cor: Color) -> void:
	_casca(0.10, 1.39, -0.16, 0.16, 0.008, cor, false, _w_saia)

func _saia(y0: float, rx: float, rz: float, cor: Color, barra: Color) -> void:
	_tec = 41
	var cima := _raio(0.98); var a: Array = []
	var novo: Array = []
	var n := 7
	for i in n + 1:
		var k := float(i) / n
		var y := lerpf(y0, 0.98, k)
		var x := lerpf(rx * (1.0 + (peso - 1.0) * 0.6), cima[0] + 0.004, pow(k, 0.8)); var z := lerpf(rz * (1.0 + (peso - 1.0) * 0.6), cima[1] + 0.004, pow(k, 0.8))
		var cor_i := barra if i == 0 else cor.darkened(0.10 * (1.0 - k))
		var cz: float = cima[2] * k
		if y < 0.96:      # nunca mais justa que o quadril e as coxas
			var r := _raio(maxf(y, 0.86))
			var g := 1.0 + (peso - 1.0) * 0.55
			x = maxf(x, maxf(r[0] + 0.016, 0.192 * g if y < 0.84 else 0.0)); z = maxf(z, maxf(r[1] + 0.016, 0.125 * g))
		a.append([Vector3(0, y, cz), x, z, cor_i, []])
		novo.append([y, x, z, cz])
	a[0][0].y = y0
	a.insert(1, [Vector3(0, y0 + 0.05, 0), lerpf(a[0][1], a[1][1], 0.4), lerpf(a[0][2], a[1][2], 0.4), cor.darkened(0.10), []])
	tubo(a, 16, {"pesos": _w_saia, "q": 2.1})
	# Avesso, para a barra não ficar oca.
	tubo([[Vector3(0, y0, 0), a[0][1], a[0][2], cor.darkened(0.55), []], [Vector3(0, y0 + 0.06, 0), 0.02, 0.02, cor.darkened(0.6), []]], 16, {"pesos": _w_saia, "q": 2.1})
	for q: Array in _perf:
		if q[0] > 0.99: novo.append(q)
	_perf = novo
	_tec = 40

func _pernas() -> void:
	var g := 1.0 + (peso - 1.0) * 0.55
	var fina := 0.92 if fem else 1.0
	var cima := calca if ap.get("traje", "camisa") in ["camisa", "colete"] else roupa.darkened(0.06)   # sob a saia
	var alta: float = 0.37 if ap.get("bota_alta", not cri and not fem) else 0.19
	for s: float in [-1.0, 1.0]:
		var l := "d" if s > 0 else "e"
		var x: float = jp["coxa_" + l].x / esc
		var q := "quadril"; var c := "coxa_" + l; var k := "canela_" + l; var p := "pe_" + l
		var e := g * fina
		var perna := [[Vector3(x * 0.92, 0.87, 0), 0.084 * e, 0.106 * e, cima, [[q, 0.7], [c, 0.3]]], [Vector3(x, 0.79, 0), 0.099 * e, 0.116 * e, cima, [[q, 0.25], [c, 0.75]]], [Vector3(x, 0.68, 0), 0.097 * e, 0.110 * e, calca, [[c, 1.0]]],
			[Vector3(x, 0.57, 0), 0.087 * e, 0.095 * e, calca, [[c, 0.92], [k, 0.08]]], [Vector3(x, 0.492, -0.006), 0.079 * e, 0.086 * e, calca, [[c, 0.5], [k, 0.5]]], [Vector3(x, 0.42, 0.004), 0.081 * e, 0.090 * e, calca, [[c, 0.08], [k, 0.92]]],
			[Vector3(x, 0.365, 0.010), 0.088 * e, 0.098 * e, calca.darkened(0.05), [[k, 1.0]]], [Vector3(x, 0.335, 0.010), 0.080 * e, 0.088 * e, calca.darkened(0.2), [[k, 1.0]]], [Vector3(x, 0.325, 0.008), 0.045, 0.05, calca.darkened(0.4), [[k, 1.0]]]]
		# Saia comprida esconde a coxa: ela não é feita, senão fura o pano a cada passo.
		if ap.get("traje", "camisa") in ["vestido", "manto"]:
			perna = perna.slice(5)
			for an: Array in perna: an[1] *= 0.82; an[2] *= 0.82
		tubo(perna, 10)
		if not longe:
			_do_aprendiz("bota_" + l, "pe_" + l, Vector3(0.94 * fina, 1.0, 0.88 * fina if fem or cri else 0.94), bota.lightened(0.12), bota)
			continue
		# Bota: cano com dobra, tornozelo, sola.
		var w := [[k, 1.0]]
		var ba: Array = []
		if alta > 0.3: ba = [[Vector3(x, alta, 0.004), 0.060 * e, 0.064 * e, bota.lightened(0.16), w], [Vector3(x, alta - 0.004, 0.004), 0.074 * e, 0.079 * e, bota.lightened(0.16), w], [Vector3(x, alta - 0.062, 0.006), 0.073 * e, 0.079 * e, bota.lightened(0.10), w], [Vector3(x, alta - 0.064, 0.006), 0.064 * e, 0.070 * e, bota, w]]
		else: ba = [[Vector3(x, alta, 0.004), 0.048 * e, 0.052 * e, bota.lightened(0.14), w], [Vector3(x, alta - 0.002, 0.004), 0.060 * e, 0.064 * e, bota.lightened(0.14), w]]
		ba.append_array([[Vector3(x, 0.17, 0.004), 0.050, 0.056, bota, w], [Vector3(x, 0.11, 0.002), 0.046, 0.056, bota, [[k, 0.4], [p, 0.6]]], [Vector3(x, 0.05, -0.002), 0.046, 0.058, bota, [[p, 1.0]]]])
		tubo(ba, 10)
		var wp := [[p, 1.0]]
		var sola := bota.darkened(0.5)
		var pe: Array = []
		for z: Array in [[0.074, 0.030, 0.036], [0.068, 0.043, 0.074], [0.02, 0.048, 0.098], [-0.05, 0.052, 0.088], [-0.11, 0.055, 0.070], [-0.155, 0.047, 0.058], [-0.178, 0.026, 0.038]]:
			pe.append([Vector3(x + s * 0.004, 0.022 if z[2] < 0.05 else 0.024, z[0]), z[1], z[2] - 0.012, bota, wp])
		pe.insert(0, [pe[0][0], 0.004, 0.004, bota, wp]); pe.append([pe[-1][0] + Vector3(0, 0, -0.002), 0.004, 0.004, bota, wp])
		tubo(pe, 10, {"eixo": 1, "q": 2.6, "piso": true})
		tubo([[Vector3(x + s * 0.004, 0.0, -0.050), 0.052, 0.128, sola, wp], [Vector3(x + s * 0.004, 0.024, -0.050), 0.058, 0.134, sola, wp], [Vector3(x + s * 0.004, 0.026, -0.050), 0.03, 0.1, sola, wp]], 12, {"q": 2.8})

func _bracos() -> void:
	var manga: String = ap.get("manga", "longa")
	var traje: String = ap.get("traje", "camisa")
	var cor := roupa2 if traje == "colete" else roupa
	var e := (0.84 if fem or cri else 1.0) * (1.0 + (peso - 1.0) * 0.5) * float(ap.get("bracos", 1.0))
	for s: float in [-1.0, 1.0]:
		var l := "d" if s > 0 else "e"
		var x: float = jp["braco_" + l].x / esc; var y0: float = jp["braco_" + l].y / esc; var z: float = jp["braco_" + l].z / esc
		var b := [["braco_" + l, 1.0]]; var a := [["ante_" + l, 1.0]]; var m := [["mao_" + l, 1.0]]
		var meio := [["braco_" + l, 0.5], ["ante_" + l, 0.5]]
		var y1 := y0 - 0.255; var y2 := y1 - 0.215
		var curta := manga == "curta"
		var c2 := pele if curta else cor
		var an := [[Vector3(x - s * 0.060, y0 + 0.030, z - 0.012), 0.036, 0.046, cor, [["peito", 0.8], ["braco_" + l, 0.2]]], [Vector3(x - s * 0.018, y0 + 0.032, z - 0.008), 0.066 * e, 0.074 * e, cor, [["peito", 0.45], ["braco_" + l, 0.55]]],
			[Vector3(x + s * 0.004, y0 - 0.020, z), 0.078 * e, 0.086 * e, cor, [["peito", 0.12], ["braco_" + l, 0.88]]], [Vector3(x + s * 0.004, y0 - 0.085, z), 0.073 * e, 0.080 * e, cor, b]]
		if curta: an.append_array([[Vector3(x + s * 0.004, y0 - 0.128, z), 0.077 * e, 0.084 * e, cor.lightened(0.05), b], [Vector3(x + s * 0.004, y0 - 0.132, z), 0.084 * e, 0.090 * e, cor.lightened(0.05), b], [Vector3(x + s * 0.004, y0 - 0.168, z), 0.081 * e, 0.087 * e, cor.darkened(0.35), b], [Vector3(x + s * 0.004, y0 - 0.166, z), 0.056 * e, 0.062 * e, pele, b]])
		an.append_array([[Vector3(x + s * 0.002, y0 - 0.195, z), 0.059 * e, 0.065 * e, c2, b], [Vector3(x, y1, z), 0.053 * e, 0.057 * e, c2, meio], [Vector3(x, y1 - 0.055, z), 0.058 * e, 0.062 * e, c2, a]])
		if manga == "larga":
			an.append_array([[Vector3(x, y2 + 0.07, z), 0.078, 0.088, c2, a], [Vector3(x, y2 + 0.012, z), 0.092, 0.106, roupa2, a], [Vector3(x, y2 - 0.014, z), 0.095, 0.108, roupa2.darkened(0.5), a], [Vector3(x, y2 + 0.01, z), 0.034, 0.040, pele, a]])
		else:
			an.append([Vector3(x, y2 + 0.045, z), 0.044 * e, 0.050 * e, c2, a])
			if not curta: an.append_array([[Vector3(x, y2 + 0.044, z), 0.052 * e, 0.058 * e, roupa2 if traje != "colete" else cor.darkened(0.16), a], [Vector3(x, y2 - 0.006, z), 0.049 * e, 0.055 * e, cor.darkened(0.3), a], [Vector3(x, y2 - 0.008, z), 0.030, 0.038, pele, a]])
		# O pulso cobre a boca da mão, que é cortada em viés.
		var pu := [["ante_" + l, 0.25], ["mao_" + l, 0.75]]; var tm := 0.90 if fem or cri else 1.0
		for q: Array in [[0.016, 0.036, 0.047], [0.052, 0.031, 0.056], [0.084, 0.029, 0.060], [0.090, 0.012, 0.03]]: an.append([Vector3(x - s * 0.006, y2 - q[0] * tm, z), q[1] * tm, q[2] * tm, pele, pu])
		tubo(an, 10)
		if not longe:
			var gm := 0.90 if fem or cri else 1.0 + (e - 1.0) * 0.5
			_do_aprendiz("mao_" + l, "mao_" + l, Vector3.ONE * gm, pele, pele)
			continue
		# De longe, mão simples: palma, quatro dedos juntos que fecham, polegar à parte.
		var d := [["medio1_" + l, 1.0]]
		var h := 0.94 if fem or cri else 1.06
		tubo([[Vector3(x, y2 - 0.040, z), 0.021 * h, 0.026 * h, pele, m], [Vector3(x, y2 - 0.032, z - 0.002), 0.024 * h, 0.040 * h, pele, m], [Vector3(x, y2 - 0.075, z - 0.002), 0.023 * h, 0.043 * h, pele, [["mao_" + l, 0.75], ["medio1_" + l, 0.25]]], [Vector3(x, y2 - 0.092, z - 0.002), 0.020 * h, 0.042 * h, pele, [["mao_" + l, 0.3], ["medio1_" + l, 0.7]]],
			[Vector3(x, y2 - 0.128, z - 0.001), 0.018 * h, 0.038 * h, pele, d], [Vector3(x, y2 - 0.160, z), 0.013 * h, 0.030 * h, pele, d], [Vector3(x, y2 - 0.170, z), 0.004, 0.012, pele, d]], 8, {"q": 2.8})
		mecha(Vector3(x - s * 0.004, y2 - 0.022, z - 0.034 * h), Vector3(x - s * 0.014, y2 - 0.050, z - 0.066 * h), Vector3(x - s * 0.022, y2 - 0.092, z - 0.058 * h), 0.0145 * h, pele, m, [0.9, 1.05, 0.9, 0.35], 1.0, 6)

# ---------------------------------------------------------------- cabeça
## Anéis da cabeça na junta do pescoço: y, meia largura, meia profundidade, recuo.
func _crânio() -> Array:
	var qx := 0.93 if fem else 1.0       # queixo
	var f := [[0.052, 0.022 * qx, 0.034, -0.044], [0.060, 0.044 * qx, 0.062, -0.034], [0.080, 0.064 * qx, 0.082, -0.022], [0.105, 0.077 * qx, 0.094, -0.012], [0.135, 0.085, 0.100, -0.006], [0.165, 0.088, 0.103, -0.002], [0.195, 0.089, 0.105, 0.002], [0.225, 0.084, 0.100, 0.006], [0.252, 0.070, 0.084, 0.008], [0.270, 0.048, 0.060, 0.008], [0.280, 0.016, 0.022, 0.008]]
	for q: Array in f:
		if q[0] < 0.16: q[1] *= 1.07 if cri else 1.05 if fem else 1.02
	if peso > 1.1:
		for q: Array in f:
			if q[0] < 0.15: q[1] *= 1.0 + (peso - 1.0) * 0.35
	return f

var _cr: Array = []

func _na_cabeca(p: Vector3) -> Vector3: return _cabeca0 + p * _cb / esc

func _raio_cab(y: float) -> Array:
	for i in range(1, _cr.size()):
		if y <= _cr[i][0] or i == _cr.size() - 1:
			var a: Array = _cr[i - 1]; var b: Array = _cr[i]
			var k := clampf((y - a[0]) / (b[0] - a[0]), 0.0, 1.0)
			return [lerpf(a[1], b[1], k), lerpf(a[2], b[2], k), lerpf(a[3], b[3], k)]
	return [0.08, 0.1, 0.0]

## Ponto da superfície do rosto, visto de frente.
func _face(x: float, y: float, alt: float) -> Vector3:
	var r := _raio_cab(y)
	return Vector3(x, y, r[2] - r[1] * pow(maxf(1.0 - pow(absf(x) / r[0], 2.3), 0.0), 1.0 / 2.3) - alt)

func _cabeca() -> void:
	_cr = _crânio()
	var w := [["cabeca", 1.0]]
	var a: Array = []
	var k := _cb / esc
	for q: Array in _cr:
		var c := pele
		if q[0] < 0.07: c = pele.darkened(0.12)
		a.append([_na_cabeca(Vector3(0, q[0], q[3])), q[1] * k, q[2] * k, c, w])
	a.insert(0, [_na_cabeca(Vector3(0, 0.050, -0.040)), 0.002, 0.002, pele.darkened(0.14), w])
	a.append([_na_cabeca(Vector3(0, 0.281, 0.008)), 0.001, 0.001, pele, w])
	tubo(a, 18)
	# Nariz: dorso que nasce entre os olhos e abre na ponta.
	var nz := float(ap.get("nariz", 0.88 if fem or cri else 1.08))
	var ls: Array = []; var ms: Array = []
	for q: Array in [[0.162, 0.006, 0.0015], [0.146, 0.008, 0.008], [0.128, 0.0115, 0.017], [0.117, 0.0145, 0.021], [0.110, 0.0125, 0.012], [0.106, 0.008, 0.0]]:
		var l: Array = []
		for s: Array in [[-1.0, 0.0], [-0.55, 0.75], [0.0, 1.0], [0.55, 0.75], [1.0, 0.0]]: l.append(_na_cabeca(_face(s[0] * q[1] * nz, q[0], -0.001 + q[2] * nz * s[1])))
		ls.append(l); ms.append(_na_cabeca(Vector3(0, q[0], -0.06)))
	grade(ls, [pele.lightened(0.04), pele.lightened(0.05), pele.lightened(0.02), pele.darkened(0.12), pele.darkened(0.18)], [w, w, w, w, w, w], ms, false)
	# Orelhas.
	for s: float in [-1.0, 1.0]:
		var m := _nova()
		m.varia = 0.01
		m.em(Vector3(0.088 * s, 0.143, 0.010) * _cb, Vector3(0, -s * 22, -s * 8), Vector3(0.42, 1.0, 0.68) * _cb).bola(0.030, 8, 5, pele.darkened(0.03))
		m.em(Vector3(0.096 * s, 0.143, 0.006) * _cb, Vector3(0, -s * 22, -s * 8), Vector3(0.30, 0.62, 0.42) * _cb).bola(0.026, 6, 4, pele.darkened(0.22))
		peca(m, "cabeca")

func _adesivo(pts: Array, cor: Color, alt: float, osso := "cabeca") -> void:
	var pol := PackedVector2Array(pts)
	var ix := Geometry2D.triangulate_polygon(pol)
	var w := [[osso, 1.0]]
	for i in range(0, ix.size(), 3):
		var ps: Array = []
		for k in 3: ps.append(_na_cabeca(_face(pol[ix[i + k]].x, pol[ix[i + k]].y, alt)))
		var g: Vector3 = (ps[1] - ps[0]).cross(ps[2] - ps[0])
		if g.z < 0.0: ps = [ps[0], ps[2], ps[1]]       # face virada para -Z
		for p: Vector3 in ps:
			var n := Vector3((p.x - _cabeca0.x) * 5.0, 0.05, -1).normalized()
			_i.append(_v.size()); _vert(p, n, cor, Vector3(0, 0, 1), w)         # traço para dentro: adesivo não ganha contorno

static func _oval(c: Vector2, rx: float, ry: float, n := 10, giro := 0.0) -> Array:
	var r: Array = []
	for i in n: r.append(c + Vector2(cos(TAU * i / n) * rx, sin(TAU * i / n) * ry).rotated(giro))
	return r

## Fita que engrossa no meio: sobrancelha, cílio, boca.
static func _traco(pts: Array, larg: Array) -> Array:
	var a: Array = []; var b: Array = []
	for i in pts.size():
		var d: Vector2 = (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var n := Vector2(-d.y, d.x) * float(larg[i]) * 0.5
		a.append(pts[i] + n); b.push_front(pts[i] - n)
	return a + b

## Olho, sobrancelha e boca grandes o bastante para ler a 6 m da câmera do jogo.
const OLHO_Y := 0.151
const BOCA_Y := 0.0835
func _rosto() -> void:
	var g := 1.34 if cri else 1.20 if fem else 1.08
	var iris := Color(ap.get("olhos", "#5a3a1c"))
	var escuro := Color("#1c110e")
	var sob: Color = cab.darkened(0.30) if not velho else cab.darkened(0.12)
	if cab.get_luminance() > 0.7 and not velho: sob = cab.darkened(0.45)
	for s: float in [-1.0, 1.0]:
		var c := Vector2(0.0375 * s, OLHO_Y)
		var by := OLHO_Y + (0.0300 if cri else 0.0265 if fem else 0.0230)
		var w := 0.0212 * g; var h := (0.0150 if cri else 0.0135 if fem else 0.0112) * g * (0.85 if velho else 1.0)
		var p := func(x: float, y: float) -> Vector2: return c + Vector2(x * w * s, y * h)       # x positivo = canto de fora
		var alto: Array = [p.call(-1.0, -0.20), p.call(-0.62, 0.62), p.call(0.0, 1.0), p.call(0.60, 0.86), p.call(1.06, 0.28 if not velho else -0.10)]
		_adesivo(alto + [p.call(0.70, -0.62), p.call(0.05, -0.92), p.call(-0.60, -0.70)], Color("#f4ece0"), 0.0030)
		var o: Vector2 = p.call(-0.02, 0.10)
		if longe:
			_adesivo(_oval(o, 0.0110 * g, h * 0.86, 6), iris.darkened(0.45), 0.0050)
			_adesivo([Vector2(0.0145 * s, by - 0.006), Vector2(0.0145 * s, by + 0.004), Vector2(0.050 * s, by + 0.008), Vector2(0.062 * s, by - 0.003), Vector2(0.050 * s, by - 0.003)], sob, 0.0050)
			continue
		# Sombra da pálpebra no branco do olho, íris em dois tons, pupila e um brilho só.
		_adesivo([p.call(-1.0, -0.20), p.call(-0.62, 0.62), p.call(0.0, 1.0), p.call(0.60, 0.86), p.call(1.06, 0.28), p.call(0.55, 0.42), p.call(0.0, 0.52), p.call(-0.55, 0.24)], Color("#b9a79c"), 0.0034)
		var ri := 0.0118 * g
		_adesivo(_oval(o, ri, h * 0.93, 12), iris.darkened(0.42), 0.0040)
		_adesivo(_oval(o - Vector2(0, h * 0.26), ri * 0.74, h * 0.56, 10), iris.lightened(0.12), 0.0045)
		_adesivo(_oval(o + Vector2(0, h * 0.10), ri * 0.46, h * 0.48, 10), escuro, 0.0050)
		_adesivo(_oval(o + Vector2(-0.30 * ri, h * 0.44), 0.0029 * g, 0.0032 * g, 7), Color.WHITE, 0.0058)
		var ci := 0.0074 if fem or cri else 0.0062
		var rabo := Vector2(0.30, 0.55) if fem else Vector2(0.14, 0.05)
		_adesivo(_traco([p.call(-1.10, -0.34), alto[1], alto[2], alto[3], (alto[4] as Vector2) + Vector2(rabo.x * w * s, rabo.y * h)], [0.0020, ci * 0.80, ci, ci, 0.0014]), escuro, 0.0062)
		_adesivo(_traco([p.call(-0.30, -0.93), p.call(0.35, -0.90), p.call(0.92, -0.30)], [0.0008, 0.0022, 0.0010]), escuro.lerp(pele, 0.35), 0.0036)
		# Sobrancelha presa ao próprio osso: raiva, medo e alegria saem dela.
		var hu: float = {"bravo": 0.005, "triste": -0.007, "alegre": -0.003}.get(ap.get("humor", ""), -0.0015)
		var gr := (0.0076 if fem or cri else 0.0122) * (1.25 if velho else 1.0)
		_adesivo(_traco([Vector2(0.0125 * s, by - 0.003 - hu), Vector2(0.030 * s, by + 0.0040 - hu * 0.2), Vector2(0.050 * s, by + 0.0050 + hu * 0.4), Vector2(0.066 * s, by - 0.0030 + hu * 0.6)], [gr * 0.80, gr, gr * 0.75, 0.0012]), sob, 0.0066, "sob_d" if s > 0 else "sob_e")
		# Pálpebra: pende do alto do olho; o osso a encolhe quando o olho está aberto.
		_adesivo([c + Vector2(-w * 1.05, h * 1.05), c + Vector2(w * 1.05, h * 1.05), c + Vector2(w * 1.05, -h * 0.35), c + Vector2(w * 0.5, -h * 0.95), c + Vector2(-w * 0.5, -h * 0.95), c + Vector2(-w * 1.05, -h * 0.35)], pele.darkened(0.07), 0.0072, "palpebra")
		_adesivo(_oval(Vector2(0.056 * s, 0.110), 0.0175, 0.0100, 10), pele.lerp(Color("#d8503a"), 0.20 if fem or cri else 0.08), 0.0032)
		if velho:
			_adesivo(_traco([Vector2(0.024 * s, 0.119), Vector2(0.036 * s, 0.106), Vector2(0.040 * s, 0.090)], [0.0012, 0.0030, 0.0012]), pele.darkened(0.24), 0.0026)
			_adesivo(_traco([Vector2(0.018 * s, 0.128), Vector2(0.034 * s, 0.124), Vector2(0.050 * s, 0.130)], [0.0008, 0.0022, 0.0008]), pele.darkened(0.22), 0.0026)
			_adesivo(_traco([Vector2(0.066 * s, 0.150), Vector2(0.075 * s, 0.144)], [0.0024, 0.001]), pele.darkened(0.24), 0.0026)
	# Boca: linha com os cantos marcados e lábio de baixo.
	var larg := 0.0225 if fem or cri else 0.0270
	var riso: float = {"bravo": -0.004, "triste": -0.004, "alegre": 0.0060}.get(ap.get("humor", ""), 0.0024)
	var labio := pele.lerp(Color("#b83c34"), 0.45) if fem else pele.darkened(0.16)
	_adesivo([Vector2(-larg * 0.66, BOCA_Y + riso * 0.2), Vector2(0, BOCA_Y - 0.001), Vector2(larg * 0.66, BOCA_Y + riso * 0.2), Vector2(larg * 0.38, BOCA_Y - 0.0075), Vector2(-larg * 0.38, BOCA_Y - 0.0075)], labio, 0.0026)
	if fem: _adesivo([Vector2(-larg * 0.75, BOCA_Y + riso * 0.4), Vector2(-larg * 0.22, BOCA_Y + 0.0052), Vector2(0, BOCA_Y + 0.0038), Vector2(larg * 0.22, BOCA_Y + 0.0052), Vector2(larg * 0.75, BOCA_Y + riso * 0.4), Vector2(0, BOCA_Y - 0.001)], labio.darkened(0.12), 0.0028)
	_adesivo(_traco([Vector2(-larg, BOCA_Y + riso), Vector2(-larg * 0.5, BOCA_Y - 0.0005), Vector2(0, BOCA_Y - 0.001), Vector2(larg * 0.5, BOCA_Y - 0.0005), Vector2(larg, BOCA_Y + riso)], [0.0026, 0.0044, 0.0040, 0.0044, 0.0026]), Color("#4a1c16"), 0.0036)
	if longe: return
	# Boca aberta: o osso "boca" a estica quando a pessoa fala.
	_adesivo(_oval(Vector2(0, BOCA_Y - 0.0045), larg * 0.62, 0.0105, 12), Color("#4a1614"), 0.0046, "boca")
	_adesivo(_oval(Vector2(0, BOCA_Y - 0.0100), larg * 0.36, 0.0040, 8), Color("#d0605a"), 0.0052, "boca")

# ---------------------------------------------------------------- cabelo
## Capa de cabelo colada ao crânio. borda(ang) dá a altura onde começa; ang 0 é a testa.
func _capa(borda: Callable, vol: float, cor: Color, fios := 0.07, ate := 0.281) -> void:
	if str(ap.get("chapeu", "")) in ["elmo", "mineiro"]: vol *= 0.25      # o fio não fura o elmo
	var cols := 12 if longe else 24; var ls: Array = []; var ms: Array = []; var ws: Array = []
	var n := 4 if longe else 7
	for r in n + 1:
		var k := float(r) / n
		var l: Array = []
		for i in cols:
			var a := -PI + TAU * i / cols
			var y := lerpf(borda.call(a), ate, 1.0 - pow(1.0 - k, 1.35))
			var q := _raio_cab(y)
			var e := vol * (0.12 if r == 0 else 0.75 if r == 1 else 1.0) * (1.0 + (0.10 if i % 2 == 0 else -0.06))
			var p: Vector3 = _anel(Vector3(0, y + (vol * smoothstep(0.55, 1.0, k)), q[2]), q[0] + e, q[1] + e, 1, 2.2, a, a + 1.0)[0]
			l.append(_na_cabeca(p if r < n else Vector3(0, ate + vol, 0.008)))
		ls.append(l); ms.append(_na_cabeca(Vector3(0, lerpf(0.13, 0.22, k), 0))); ws.append([["cabeca", 1.0]])
	# Fios: colunas alternam tom, por isso pinta coluna a coluna.
	for i in cols:
		var sub: Array = []
		for l: Array in ls: sub.append([l[i], l[(i + 1) % cols]])
		var c := cor.lightened(fios if i % 3 == 0 else 0.0).darkened(fios * 0.8 if i % 3 == 1 else 0.0)
		grade(sub, [c.darkened(0.12), c, c.lightened(0.05), c.lightened(0.07)] if longe else [c.darkened(0.15), c.darkened(0.05), c, c, c.lightened(0.04), c.lightened(0.07), c.lightened(0.08)], ws, ms, false)

static func _borda(testa: float, lado: float, nuca: float) -> Callable:
	return func(a: float) -> float:
		var g := absf(rad_to_deg(a))
		if g < 48.0: return lerpf(testa, testa - 0.012, g / 48.0)
		if g < 72.0: return lerpf(testa - 0.012, lado, (g - 48.0) / 24.0)
		if g < 112.0: return lado + 0.012 * sin((g - 72.0) / 40.0 * PI)
		return lerpf(lado, nuca, smoothstep(112.0, 150.0, g))

func _m(a: Vector3, b: Vector3, c: Vector3, r: float, cor: Color, raios := [0.6, 1.0, 0.7, 0.06], chato := 0.7) -> void:
	mecha(_na_cabeca(a), _na_cabeca(b), _na_cabeca(c), r * _cb / esc, cor, "cabeca", raios, chato, 6)

func _penteado() -> void:
	var chapeu: String = ap.get("chapeu", "")
	var alto := chapeu == ""          # com chapéu não há volume em cima
	var claro := cab.lightened(0.10)
	match str(ap.get("cabelo", "curto")):
		"calvo": _coroa_calva()
		"raspado": _capa(_borda(0.218, 0.140, 0.062), 0.005, cab.lerp(pele, 0.25), 0.02)
		"curto":
			_capa(_borda(0.217, 0.128, 0.055), 0.016, cab)
			if alto:
				for i in 6: _m(Vector3(-0.058 + i * 0.023, 0.268, -0.045), Vector3(-0.062 + i * 0.026, 0.292, -0.100), Vector3(-0.044 + i * 0.024, 0.222 + 0.006 * (i % 2), -0.112), 0.023, claro if i % 2 == 0 else cab)
		"topete":
			_capa(_borda(0.216, 0.128, 0.052), 0.020, cab)
			if alto:
				for i in 13:
					var a := i * 2.39996; var r := 0.012 + 0.0058 * i
					var d := Vector3(sin(a), 0, -cos(a))
					_m(Vector3(0, 0.270 - r * 0.5, 0.006) + d * r, Vector3(0, 0.330 - r * 0.4, -0.010) + d * r * 1.3, Vector3(0, 0.352 - r * 0.9, -0.030) + d * (r * 1.5 + 0.018), 0.028, claro if i % 3 == 0 else cab)
				for i in 5: _m(Vector3(-0.050 + i * 0.025, 0.250, -0.070), Vector3(-0.056 + i * 0.028, 0.300, -0.128), Vector3(-0.046 + i * 0.026, 0.312 + 0.010 * (i % 2), -0.090), 0.024, cab if i % 2 == 0 else claro)
		"bagunca":
			_capa(_borda(0.214, 0.122, 0.045), 0.020, cab)
			if alto:
				for i in 11:
					var a := i * 2.39996; var r := 0.018 + 0.0062 * i
					var d := Vector3(sin(a), 0, -cos(a))
					_m(Vector3(0, 0.272 - r * 0.5, 0.006) + d * r, Vector3(0, 0.322 - r * 0.35, 0.006) + d * r * 1.5, Vector3(0, 0.318 - r * 0.8, 0.006) + d * (r * 1.7 + 0.034), 0.027, claro if i % 3 == 0 else cab)
			for i in 5: _m(Vector3(-0.048 + i * 0.024, 0.262, -0.062), Vector3(-0.054 + i * 0.027, 0.262, -0.118), Vector3(-0.050 + i * 0.026, 0.196 + 0.008 * (i % 2), -0.112), 0.021, cab if i % 2 == 0 else claro)
		"cacheado":
			_capa(_borda(0.212, 0.118, 0.050), 0.018, cab)
			var m := _nova()
			m.varia = 0.02
			for i in 44:
				var y := 0.292 - 0.0049 * i; var a := i * 2.39996
				var q := _raio_cab(clampf(y, 0.06, 0.278))
				if absf(wrapf(a, -PI, PI)) < 1.05 and y < 0.212: continue
				if absf(wrapf(a, -PI, PI)) < 1.8 and y < 0.150: continue
				if not alto and y > 0.21: continue
				m.em(Vector3(sin(a) * (q[0] + 0.018), y, -cos(a) * (q[1] + 0.018) + q[2]) * _cb, Vector3(i * 40, i * 70, 0)).bola(0.0275 * _cb, 6, 4, claro if i % 3 == 0 else cab)
			peca(m, "cabeca")
		"longo":
			_capa(_borda(0.216, 0.100, 0.030), 0.017, cab)
			for i in 9:
				var a := deg_to_rad(94.0 + i * 21.5)
				var d := Vector3(sin(a) * 0.094, 0, -cos(a) * 0.106)
				_m(d + Vector3(0, 0.20, 0.004), d * 1.24 + Vector3(0, 0.06, 0.010), Vector3(d.x * 1.12, -0.105 + 0.022 * absf(i - 4) * 0.5, d.z * 0.82 + 0.052), 0.036, claro if i % 2 == 0 else cab, [0.7, 1.0, 1.0, 0.85, 0.12], 0.8)
			_risca()
		"tranca":
			_capa(_borda(0.216, 0.112, 0.045), 0.016, cab)
			_risca()
			var m := _nova()
			m.varia = 0.03
			for i in 8:
				var k := i / 7.0
				var p := Vector3(0.050 + 0.052 * k, 0.050 - 0.030 * i, 0.092 - 0.03 * sin(k * PI) - 0.10 * k)
				m.em(p * _cb, Vector3(0, i * 40, 18 if i % 2 == 0 else -18), Vector3(1, 0.78, 0.9)).bola((0.030 - 0.0017 * i) * _cb, 7, 4, claro if i % 2 == 0 else cab)
			m.em(Vector3(0.102, -0.182, -0.008) * _cb).cilindro(0.016 * _cb, 0.018 * _cb, 0.018 * _cb, 7, roupa)
			m.em(Vector3(0.102, -0.182, -0.008) * _cb, Vector3(180, 0, 0)).cilindro(0.016 * _cb, 0.003, 0.042 * _cb, 6, cab)
			peca(m, "cabeca")
		"coque":
			_capa(_borda(0.224, 0.122, 0.055), 0.013, cab, 0.09)
			if chapeu in ["", "lenco"]:
				var m := _nova()
				m.em(Vector3(0, 0.268, 0.088) * _cb, Vector3(-30, 0, 0), Vector3(1, 0.86, 1)).bola(0.046 * _cb, 10, 6, cab, 0.03, 3)
				m.em(Vector3(0, 0.246, 0.070) * _cb, Vector3(50, 0, 0)).cilindro(0.036 * _cb, 0.036 * _cb, 0.012 * _cb, 10, roupa)
				peca(m, "cabeca")
			for s: float in [-1.0, 1.0]: _m(Vector3(0.078 * s, 0.200, -0.052), Vector3(0.100 * s, 0.165, -0.060), Vector3(0.090 * s, 0.108, -0.050), 0.011, claro)
		"rabo":
			_capa(_borda(0.217, 0.124, 0.060), 0.014, cab)
			for i in 3: _m(Vector3((i - 1) * 0.022, 0.215, 0.098), Vector3((i - 1) * 0.050, 0.200, 0.205), Vector3((i - 1) * 0.030, 0.010 - 0.02 * (i % 2), 0.150), 0.034, claro if i == 1 else cab, [0.5, 1.0, 1.0, 0.7, 0.08], 0.9)
			var m := _nova()
			m.em(Vector3(0, 0.212, 0.092) * _cb, Vector3(70, 0, 0)).cilindro(0.027 * _cb, 0.027 * _cb, 0.022 * _cb, 8, roupa)
			peca(m, "cabeca")
			_risca()

func _risca() -> void:
	if not str(ap.get("chapeu", "")) in ["", "coroa"]: return     # a aba já esconde a testa
	for s: float in [-1.0, 1.0]:
		_m(Vector3(0.004 * s, 0.276, -0.030), Vector3(0.036 * s, 0.262, -0.128), Vector3(0.086 * s, 0.172, -0.070), 0.026, cab.lightened(0.08 if s > 0 else 0.03), [0.12, 1.0, 0.9, 0.5, 0.1])

func _coroa_calva() -> void:
	# Só a faixa dos lados e da nuca.
	for s: float in [-1.0, 1.0]:
		for i in 6:
			var a := deg_to_rad(84.0 + i * 18.0) * s
			var y := 0.200 - 0.004 * i
			var q := _raio_cab(y)
			var d := Vector3(sin(a) * (q[0] + 0.004), 0, -cos(a) * (q[1] + 0.004) + q[2])
			_m(d + Vector3(0, y, 0), d * 1.14 + Vector3(0, y - 0.045, 0), d * 1.02 + Vector3(0, 0.118 - 0.012 * i, 0), 0.024, cab.lightened(0.05 * (i % 2)), [0.4, 1.0, 0.9, 0.3], 0.8)

func _barba() -> void:
	var b: String = ap.get("barba", "")
	if b == "": return
	var cor := cab.darkened(0.06)
	if b in ["curta", "cheia", "longa"]:
		var vol: float = {"curta": 0.007, "cheia": 0.017, "longa": 0.018}[b]
		var ls: Array = []; var ms: Array = []; var ws: Array = []
		var cols := 14
		for r in 6:
			var l: Array = []
			for i in cols + 1:
				var a := deg_to_rad(-88.0 + 176.0 * i / cols)
				var g := absf(a)
				# Em cima contorna a boca; dos lados sobe até a costeleta.
				var topo := lerpf(BOCA_Y - 0.012, 0.150, smoothstep(0.30, 1.35, g))
				var y := lerpf(topo, 0.054, r / 5.0)
				var q := _raio_cab(y)
				var e := vol * (0.15 if r == 0 else 1.0) * (1.08 if i % 2 == 0 else 0.92)
				var p: Vector3 = _anel(Vector3(0, y - (0.010 if b != "curta" else 0.002) * r / 5.0, q[2]), q[0] + e, q[1] + e, 1, 2.3, a, a + 1.0)[0]
				l.append(_na_cabeca(p))
			ls.append(l); ms.append(_na_cabeca(Vector3(0, 0.10, 0.02))); ws.append([["cabeca", 1.0]])
		var fim: Array = []
		for i in cols + 1: fim.append(_na_cabeca(Vector3(0, 0.050, -0.030)))
		ls.append(fim); ms.append(_na_cabeca(Vector3(0, 0.10, 0.0))); ws.append([["cabeca", 1.0]])
		var liso := cor.lerp(pele, 0.35) if b == "curta" else cor
		grade(ls, [liso.darkened(0.10), liso, liso.lightened(0.05), liso.lightened(0.03), liso.darkened(0.06), liso.darkened(0.25)], ws, ms, false)
	if b == "cheia":
		for i in 5: _m(Vector3((i - 2) * 0.022, 0.066, -0.098 + absf(i - 2) * 0.010), Vector3((i - 2) * 0.026, 0.040, -0.132 + absf(i - 2) * 0.010), Vector3((i - 2) * 0.014, 0.008 + absf(i - 2) * 0.012, -0.100), 0.024, cor.lightened(0.07 * (i % 2)))
	if b == "longa":
		for i in 7: _m(Vector3((i - 3) * 0.018, 0.070, -0.100 + absf(i - 3) * 0.008), Vector3((i - 3) * 0.026, -0.030, -0.150 + absf(i - 3) * 0.006), Vector3((i - 3) * 0.010, -0.150 + absf(i - 3) * 0.028, -0.118), 0.028, cor.lightened(0.07 * (i % 2)), [0.5, 1.0, 1.0, 0.7, 0.08])
	if b == "cavanhaque":
		for i in 3: _m(Vector3((i - 1) * 0.012, BOCA_Y - 0.014, -0.112), Vector3((i - 1) * 0.014, 0.050, -0.128), Vector3(0, 0.020, -0.108), 0.015, cor)
	if b != "curta":
		for s: float in [-1.0, 1.0]: _m(Vector3(0.002 * s, 0.1005, -0.114), Vector3(0.026 * s, 0.104, -0.120), Vector3(0.046 * s, 0.072, -0.092), 0.0125, cor.lightened(0.05), [0.8, 1.0, 0.8, 0.1])

# ---------------------------------------------------------------- roupa de cima, chapéus e ofício
func _enfeites() -> void:
	if ap.has("avental"): _avental(Color(ap.avental))
	if ap.has("capa"): _capa_costas(Color(ap.capa))
	if ap.has("cachecol"): _cachecol(Color(ap.cachecol))
	if ap.has("chapeu"): _chapeu(str(ap.chapeu))
	for i: String in ap.get("itens", []): _item(i)
	if ap.get("elfo", false):
		for s: float in [-1.0, 1.0]: _m(Vector3(0.082 * s, 0.135, 0.004), Vector3(0.112 * s, 0.165, 0.018), Vector3(0.158 * s, 0.232, 0.050), 0.026, pele, [0.7, 1.0, 0.6, 0.05], 0.45)
	if ap.has("venda"): _venda(Color(ap.venda))
	if ap.has("rosas"):
		for q: Array in [[Vector3(0.082, 0.205, -0.045), 0.040, Vector3(-20, 0, -70)], [Vector3(0.094, 0.170, -0.005), 0.032, Vector3(0, 0, -85)], [Vector3(0.060, 0.246, -0.055), 0.030, Vector3(-40, 0, -45)], [Vector3(-0.092, 0.195, -0.010), 0.034, Vector3(0, 0, 80)], [Vector3(-0.072, 0.238, -0.025), 0.026, Vector3(-20, 0, 50)]]:
			var m := _nova(); m.varia = 0.03
			Espinho.rosa(m, (q[0] as Vector3) * _cb, float(q[1]) * _cb, Color(ap.rosas), q[2])
			m.em((q[0] as Vector3) * _cb, (q[2] as Vector3) + Vector3(0, 40, 0)).chapa(PackedVector2Array([Vector2(0, 0), Vector2(0.03, 0.006), Vector2(0.055, 0), Vector2(0.03, -0.012)]), 0.004, Color("#3a6a3c"))
			peca(m, "cabeca")
	if ap.get("raizes", false): _roseira()

## Faixa sobre os olhos, com o nó e as duas pontas atrás.
func _venda(cor: Color) -> void:
	var a: Array = []; var w := [["cabeca", 1.0]]; var k := _cb / esc
	for q: Array in [[0.118, 0.006], [0.122, 0.013], [0.150, 0.015], [0.178, 0.013], [0.182, 0.006]]:
		var r := _raio_cab(q[0])
		a.append([_na_cabeca(Vector3(0, q[0], r[2])), (r[0] + q[1]) * k, (r[1] + q[1]) * k, cor if q[0] < 0.17 else cor.lightened(0.08), w])
	tubo(a, 14)
	for s: float in [-1.0, 1.0]: _m(Vector3(0.006 * s, 0.150, 0.128), Vector3(0.040 * s, 0.09, 0.170), Vector3(0.055 * s, -0.08, 0.160), 0.020, cor.darkened(0.08 if s > 0 else 0.0), [0.6, 1.0, 1.0, 0.7], 0.35)

## Fase 3 do Romântico: raiz e espinho por fora, carne de cristal, buraco no peito.
func _roseira() -> void:
	var raiz := Color("#4a2c34"); var claro := Color("#6a4448"); var ponta := Color("#d0b098")
	for s: float in [-1.0, 1.0]:
		var l := "d" if s > 0 else "e"
		for i in 4:      # cinta de raiz no tronco
			var y := 1.00 + i * 0.095
			mecha(_na_frente(0.15 * s, y, 0.010), _na_frente(1.3 * s, y + 0.07, 0.045), _na_frente(2.9 * s, y + 0.02, 0.012), 0.022, raiz if i % 2 else claro, _w_tronco(y), [0.5, 1.0, 1.0, 0.4])
		for i in 3:      # galho saindo do ombro
			var o := Vector3((0.15 + 0.03 * i) * s, 1.37, 0.03 + 0.035 * i)
			mecha(o, o + Vector3((0.10 + 0.05 * i) * s, 0.13, 0.05), o + Vector3((0.13 + 0.10 * i) * s, 0.36 - 0.07 * i, 0.03 + 0.09 * i), 0.034, raiz, [["peito", 1.0]], [1.0, 0.9, 0.55, 0.05])
			mecha(o + Vector3((0.08 + 0.04 * i) * s, 0.12, 0.045), o + Vector3(0.12 * s, 0.17, 0.0), o + Vector3((0.20 + 0.03 * i) * s, 0.19, -0.04), 0.014, ponta, [["peito", 1.0]], [1.0, 0.8, 0.5, 0.05])
		for par: Array in [["braco_", "ante_", 0.075], ["ante_", "mao_", 0.066], ["coxa_", "canela_", 0.100], ["canela_", "pe_", 0.080]]:
			var a: Vector3 = jp[par[0] + l] / esc; var b: Vector3 = jp[par[1] + l] / esc; var r: float = par[2]; var w := [[par[0] + l, 1.0]]
			for i in 3:
				var g := i * 2.1 + s; var p := a.lerp(b, 0.10 + 0.28 * i); var q := a.lerp(b, 0.40 + 0.28 * i)
				var va := Vector3(cos(g), 0, sin(g)) * r; var vb := Vector3(cos(g + 1.6), 0, sin(g + 1.6)) * r * 1.35; var vc := Vector3(cos(g + 3.0), 0, sin(g + 3.0)) * r
				mecha(p + va, p.lerp(q, 0.5) + vb, q + vc, 0.017, raiz if i % 2 else claro, w, [0.4, 1.0, 1.0, 0.3])
				mecha(p.lerp(q, 0.5) + vb * 0.8, p.lerp(q, 0.5) + vb * 1.3, p.lerp(q, 0.5) + vb * 1.9 + Vector3(0, 0.03, 0), 0.012, ponta, w, [1.0, 0.7, 0.4, 0.05])
	for i in 9:      # coroa
		var g := TAU * i / 9.0; var d := Vector3(sin(g) * 0.100, 0, cos(g) * 0.116)
		_m(d + Vector3(0, 0.215, 0), d * 1.2 + Vector3(0, 0.27, 0), d * 1.65 + Vector3(0, 0.33 + 0.035 * (i % 2), 0), 0.017, raiz if i % 2 else ponta, [1.0, 0.9, 0.5, 0.05])
	var m := _nova(); m.varia = 0.04
	var o := Vector3(0.045, 1.245, -0.100)
	m.em(Vector3.ZERO, Vector3.ZERO, Vector3(1, 1.15, 0.35) * esc).bola(0.066, 9, 6, Color("#12060a"))
	for i in 9: m.em(Vector3(cos(i * 0.7) * 0.064, sin(i * 0.7) * 0.072, -0.010) * esc, Vector3(-62, 0, 0) + Vector3(0, 0, rad_to_deg(i * 0.7) - 90)).cilindro(0.016 * esc, 0.002, (0.045 + 0.02 * (i % 3)) * esc, 4, Color("#8a2a44") if i % 2 else Color("#e8a0b4"))
	peca(m, "peito", Transform3D(Basis.IDENTITY, o * esc - (jp.peito as Vector3)))
	for q: Array in [["braco_d", Vector3(0.05, -0.08, -0.03), 20], ["ante_e", Vector3(-0.04, -0.10, -0.03), -15], ["coxa_d", Vector3(0.06, -0.16, -0.07), 30], ["peito", Vector3(-0.12, 0.08, -0.06), -30]]:
		var c := _nova(); c.varia = 0.06
		for i in 4: c.em((q[1] as Vector3) * esc + Vector3(0.022 * (i - 1.5), 0.02 * (i % 2), 0), Vector3(-70 + i * 12, float(q[2]) * i * 0.6, 0)).prisma([[0.0, 0.016, 0.014, 0.004], [0.05 + 0.02 * (i % 2), 0.013, 0.011, 0.004], [0.085 + 0.02 * (i % 2), 0.001, 0.001, 0.0]], Color("#ffb0c8") if i % 2 else Color("#d86a90"))
		peca(c, q[0])

func _avental(cor: Color) -> void:
	_tec = 44 if cor.v < 0.62 else 41
	var baixo := 0.50
	if _perf[0][0] > 0.70:   # sem saia: o avental pende reto à frente das pernas
		var h := _raio(0.84)
		_perf.push_front([0.45, h[0] * 1.05, h[1] * 1.22, h[2]])
	_casca(baixo, 1.02, -1.15, 1.15, 0.022, cor, true, _w_saia)
	_casca(1.0, 1.29, -0.72, 0.72, 0.020, cor.lightened(0.03))
	var c := cor.darkened(0.3)
	_casca(0.975, 1.022, -PI, PI, 0.026, c)
	for s: float in [-1.0, 1.0]: mecha(_na_frente(0.62 * s, 1.28, 0.022), Vector3(0.11 * s, 1.45, -0.05), Vector3(0.055 * s, 1.425, 0.075), 0.012, c, [["peito", 1.0]], [1, 1, 1, 1])
	# Bolso.
	_casca(0.74, 0.88, -0.42, 0.42, 0.028, cor.darkened(0.12), false, _w_saia)
	_tec = 40

func _capa_costas(cor: Color) -> void:
	_tec = 41
	var a: Array = []
	for q: Array in [[0.30, 0.27, 0.27, 0.05], [0.33, 0.265, 0.265, 0.05], [0.60, 0.245, 0.235, 0.04], [0.90, 0.232, 0.205, 0.040], [1.15, 0.232, 0.180, 0.044], [1.30, 0.246, 0.158, 0.052], [1.375, 0.200, 0.128, 0.056], [1.425, 0.112, 0.100, 0.052], [1.452, 0.094, 0.086, 0.050]]:
		a.append([Vector3(0, q[0], q[3]), q[1] * (1.0 + (peso - 1.0) * 0.5), q[2] * (1.0 + (peso - 1.0) * 0.5), cor.darkened(0.12 * (1.4 - q[0])) if q[0] > 0.31 else Color(ap.get("roupa2", "#e8c060")), []])
	tubo(a, 13, {"de": 1.28, "ate": TAU - 1.28, "dupla": true, "pesos": _w_capa})
	for s: float in [-1.0, 1.0]: mecha(Vector3(0.12 * s, 1.41, 0.0), Vector3(0.06 * s, 1.40, -0.080), Vector3(0.0, 1.370, -0.092), 0.020, cor.lightened(0.05), [["peito", 1.0]], [0.8, 1, 0.9, 0.7])
	var m := _nova()
	m.em(Vector3(0, 0.212, -0.106) * esc).bola(0.022 * esc, 8, 5, Color("#e0b040"))
	peca(m, "peito")

func _cachecol(cor: Color) -> void:
	var w := [["peito", 1.0]]; var z := 0.044
	tubo([[Vector3(0, 1.398, z), 0.098, 0.088, cor.darkened(0.2), w], [Vector3(0, 1.410, z), 0.126, 0.112, cor, w], [Vector3(0, 1.448, z), 0.124, 0.110, cor.lightened(0.08), w], [Vector3(0, 1.482, z), 0.098, 0.090, cor.darkened(0.15), w], [Vector3(0, 1.472, z), 0.062, 0.060, cor.darkened(0.3), w]], 12)
	mecha(Vector3(0.05, 1.42, z - 0.10), Vector3(0.075, 1.34, -0.150), Vector3(0.070, 1.18, -0.142), 0.038, cor, w, [0.8, 1.0, 1.1, 1.15], 0.35, 6)

func _chapeu(q: String) -> void:
	var m := _nova()
	m.varia = 0.02
	var k := _cb
	var cor := Color(ap.get("cor_chapeu", roupa.darkened(0.15).to_html()))
	match q:
		"palha":
			cor = Color(ap.get("cor_chapeu", "#e0b85c"))
			m.em(Vector3(0, 0.226, 0.004) * k, Vector3(-4, 0, 0)).cilindro(0.205 * k, 0.195 * k, 0.012 * k, 16, cor.darkened(0.08))
			m.em(Vector3(0, 0.236, 0.004) * k, Vector3(-4, 0, 0), Vector3(0.94, 1, 1.05)).cilindro(0.110 * k, 0.088 * k, 0.082 * k, 14, cor, cor.lightened(0.1))
			m.em(Vector3(0, 0.238, 0.004) * k, Vector3(-4, 0, 0), Vector3(0.94, 1, 1.05)).cilindro(0.113 * k, 0.110 * k, 0.026 * k, 14, Color("#a8382a"))
		"mago":
			m.em(Vector3(0, 0.224, 0.004) * k, Vector3(-3, 0, 0)).cilindro(0.225 * k, 0.215 * k, 0.012 * k, 16, cor.darkened(0.15))
			m.em(Vector3(0, 0.234, 0.004) * k, Vector3(-3, 0, 0)).cilindro(0.116 * k, 0.082 * k, 0.12 * k, 12, cor)
			m.em(Vector3(0, 0.353, 0.008) * k, Vector3(10, 0, -5)).cilindro(0.082 * k, 0.045 * k, 0.12 * k, 12, cor.lightened(0.04))
			m.em(Vector3(0.010, 0.470, 0.030) * k, Vector3(38, 0, -14)).cilindro(0.045 * k, 0.004, 0.13 * k, 10, cor.lightened(0.08))
			m.em(Vector3(0, 0.238, 0.004) * k, Vector3(-3, 0, 0)).cilindro(0.119 * k, 0.112 * k, 0.026 * k, 12, Color("#e0b040"))
			m.em(Vector3(0, 0.255, -0.114) * k, Vector3(0, 0, 45)).caixa(Vector3(0.034, 0.034, 0.010) * k, Color("#fff0a8"))
		"elmo":
			var me := Color(ap.get("metal", "#b4bcc8"))
			for r: Array in [[0.176, 0.112, 0.112, 0.036], [0.212, 0.112, 0.108, 0.030], [0.242, 0.104, 0.082, 0.028], [0.270, 0.080, 0.034, 0.022]]: m.em(Vector3(0, r[0], 0.006) * k, Vector3.ZERO, Vector3(0.94, 1, 1.08)).cilindro(r[1] * k, r[2] * k, r[3] * k, 14, me)
			m.em(Vector3(0, 0.176, 0.006) * k, Vector3.ZERO, Vector3(0.94, 1, 1.08)).cilindro(0.117 * k, 0.117 * k, 0.022 * k, 14, Color("#d8a030"))
			m.em(Vector3(0, 0.158, -0.117) * k).caixa(Vector3(0.020, 0.062, 0.012) * k, Color("#d8a030"), 0.7)
			for s: float in [-1.0, 1.0]: m.em(Vector3(0.090 * s, 0.128, -0.006) * k, Vector3(0, 0, s * 4)).caixa(Vector3(0.012, 0.10, 0.075) * k, me.darkened(0.06))
			for i in 7: m.em(Vector3(0, 0.292 - absf(i - 2) * 0.010, -0.070 + i * 0.028) * k, Vector3(-30 + i * 18, 0, 0)).caixa(Vector3(0.022, 0.075, 0.034) * k, roupa.lightened(0.05 * (i % 2)))
		"capuz":
			_capa(func(a: float) -> float:
				var g := absf(rad_to_deg(a))
				return lerpf(0.236, 0.02, smoothstep(30.0, 78.0, g)) if g < 78.0 else 0.0, 0.034, cor, 0.03)
			_m(Vector3(0, 0.27, 0.075), Vector3(0, 0.26, 0.155), Vector3(0, 0.17, 0.175), 0.06, cor, [0.9, 1, 0.7, 0.1], 1.0)
			tubo([[Vector3(0, 1.34, 0.040), 0.205, 0.158, cor.darkened(0.1), [["peito", 1.0]]], [Vector3(0, 1.41, 0.046), 0.156, 0.128, cor, [["peito", 1.0]]], [Vector3(0, 1.47, 0.046), 0.110, 0.108, cor.darkened(0.05), [["peito", 0.4], ["cabeca", 0.6]]], [Vector3(0, 1.51, 0.040), 0.086, 0.088, cor.darkened(0.2), [["cabeca", 1.0]]]], 14)
			return
		"boina":
			m.em(Vector3(0.012, 0.246, 0.012) * k, Vector3(-6, 0, -10), Vector3(1, 0.42, 1.06)).bola(0.138 * k, 12, 6, cor)
			m.em(Vector3(0, 0.222, 0.004) * k, Vector3(-6, 0, 0), Vector3(0.94, 1, 1.05)).cilindro(0.106 * k, 0.110 * k, 0.026 * k, 14, cor.darkened(0.2))
			m.em(Vector3(0.022, 0.302, 0.012) * k).cilindro(0.008 * k, 0.005 * k, 0.018 * k, 6, cor.darkened(0.2))
		"lenco":
			_capa(_borda(0.226, 0.130, 0.055), 0.017, cor, 0.03)
			for s: float in [-1.0, 1.0]: _m(Vector3(0, 0.085, 0.112), Vector3(0.040 * s, 0.070, 0.150), Vector3(0.052 * s, -0.005, 0.128), 0.024, cor.lightened(0.06), [0.6, 1.0, 1.0, 0.5], 0.4)
			return
		"mineiro":
			var me := Color("#d8a030")
			for r: Array in [[0.222, 0.112, 0.104, 0.036], [0.257, 0.104, 0.070, 0.036], [0.292, 0.070, 0.02, 0.016]]: m.em(Vector3(0, r[0], 0.004) * k, Vector3.ZERO, Vector3(0.95, 1, 1.07)).cilindro(r[1] * k, r[2] * k, r[3] * k, 14, me)
			m.em(Vector3(0, 0.214, 0.000) * k).cilindro(0.140 * k, 0.134 * k, 0.010 * k, 14, me.darkened(0.2))
			m.em(Vector3(0, 0.258, -0.108) * k, Vector3(-90, 0, 0)).cilindro(0.026 * k, 0.030 * k, 0.026 * k, 9, Color("#5a5e6a"))
			m.brasa().em(Vector3(0, 0.258, -0.135) * k, Vector3(-90, 0, 0)).cilindro(0.022 * k, 0.022 * k, 0.003 * k, 9, Color("#ffe9a0"))
			m.tex()
		"pena":
			m.em(Vector3(0, 0.222, 0.0) * k, Vector3(-6, 0, 0), Vector3(0.90, 1, 1.25)).cilindro(0.150 * k, 0.156 * k, 0.014 * k, 14, cor.darkened(0.12))
			m.em(Vector3(0, 0.232, 0.006) * k, Vector3(-6, 0, 0), Vector3(0.94, 1, 1.08)).cilindro(0.110 * k, 0.070 * k, 0.082 * k, 12, cor)
			m.em(Vector3(0, 0.234, 0.006) * k, Vector3(-6, 0, 0), Vector3(0.94, 1, 1.08)).cilindro(0.113 * k, 0.106 * k, 0.022 * k, 12, bota)
			m.em(Vector3(0.100, 0.245, 0.012) * k, Vector3(38, 0, -16)).prisma([[0.0, 0.003, 0.006, 0.001], [0.05 * k, 0.005, 0.024 * k, 0.002], [0.13 * k, 0.005, 0.020 * k, 0.002], [0.20 * k, 0.002, 0.004, 0.001]], Color("#f2802a"))
		"coroa":
			m.em(Vector3(0, 0.226, 0.004) * k, Vector3(-5, 0, 0), Vector3(0.94, 1, 1.07)).cilindro(0.110 * k, 0.112 * k, 0.022 * k, 14, Color("#e8b83c"))
			for i in 5: m.em(Vector3(sin((i - 2) * 0.42) * 0.106, 0.248, -cos((i - 2) * 0.42) * 0.119) * k).prisma([[0.0, 0.011 * k, 0.005, 0.002], [(0.040 - absf(i - 2) * 0.008) * k, 0.001, 0.002, 0.0005]], Color("#f4cc58"))
	peca(m, "cabeca")

func _item(i: String) -> void:
	var m := _nova()
	m.varia = 0.03
	var e := esc
	match i:
		"bolsa":     # bolsa de moedas, cheia e aberta, no lado direito do cinto
			var c := Color("#a86a34")
			var r := _raio(0.95)
			m.em(Vector3(0, -0.150, 0)).cilindro(0.038, 0.064, 0.06, 9, c.darkened(0.1)); m.em(Vector3(0, -0.090, 0)).cilindro(0.064, 0.036, 0.055, 9, c)
			m.em(Vector3(0, -0.037, 0)).cilindro(0.037, 0.037, 0.012, 9, Color("#e0b040")); m.em(Vector3(0, -0.026, 0)).cilindro(0.036, 0.052, 0.026, 9, c.lightened(0.1), Color("#5a3418"))
			for k in 4: m.em(Vector3(cos(k * 1.6) * 0.022, 0.0, sin(k * 1.6) * 0.022), Vector3(70, k * 90, 0)).cilindro(0.019, 0.019, 0.006, 9, Color("#ffd04a"))
			peca(m, "quadril", Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * e), Vector3(r[0] * 0.72 + 0.028, 0.055, -r[1] * 0.72 - 0.040) * e))
		"cinto_ferramentas":
			var r := _raio(0.95)
			for s: float in [-1.0, 1.0]:
				m.em(Vector3((r[0] + 0.030) * s, 0.0, -0.01)).caixa(Vector3(0.036, 0.11, 0.09), Color("#6a4228"))
				m.em(Vector3((r[0] + 0.032) * s, 0.075, -0.01)).caixa(Vector3(0.016, 0.08, 0.018), Color("#b8834a"))
				m.em(Vector3((r[0] + 0.032) * s, 0.118, -0.01)).caixa(Vector3(0.026, 0.028, 0.07) if s > 0 else Vector3(0.016, 0.05, 0.03), Color("#8a909c"))
			peca(m, "quadril", Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * e), Vector3.ZERO))
		"cesta":     # pendurada no antebraço esquerdo dobrado (Animador.segura = "cesta")
			var c := Color("#c8964c")
			m.em(Vector3(0, -0.235, 0)).cilindro(0.105, 0.135, 0.075, 12, c.darkened(0.08)); m.em(Vector3(0, -0.160, 0)).cilindro(0.135, 0.148, 0.055, 12, c)
			m.em(Vector3(0, -0.108, 0)).cilindro(0.155, 0.152, 0.020, 12, c.lightened(0.14), Color("#5a3c1c"))
			for k in 9:
				var a := PI * k / 8.0
				m.em(Vector3(cos(a) * 0.146, -0.095 + sin(a) * 0.135, 0), Vector3(0, 0, rad_to_deg(a))).caixa(Vector3(0.016, 0.062, 0.022), c.lightened(0.06))
			for k in 9:
				var a := k * 2.4; var p := Vector3(cos(a) * 0.075, -0.09, sin(a) * 0.075)
				m.em(p, Vector3(sin(a) * 26, k * 40, -cos(a) * 26)).prisma([[0.0, 0.006, 0.004, 0.001], [0.05, 0.030, 0.006, 0.002], [0.12, 0.002, 0.002, 0.0005]], Color("#5aa83c").lightened(0.10 * (k % 3)))
				if k % 2 == 0: m.em(p + Vector3(0, 0.075, 0)).bola(0.022, 6, 4, [Color("#e84a5a"), Color("#a85ad0"), Color("#ffd23c"), Color("#fff0f0")][(k / 2) % 4])
			peca(m, "ante_e", Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-100)).scaled(Vector3.ONE * e), Vector3(0, -0.135, 0) * e))
		"lanca":
			m.tex("gaia_madeira_casa", 0.8).em(Vector3(0, -0.80, 0)).cilindro(0.017, 0.015, 1.92, 7, Color("#8a5a34"))
			m.tex("comum_metal_prata", 0.5).em(Vector3(0, 1.12, 0)).cilindro(0.026, 0.020, 0.07, 8, Color("#a8b0bc"))
			m.em(Vector3(0, 1.18, 0)).prisma([[0.0, 0.016, 0.010, 0.004], [0.06, 0.052, 0.012, 0.005], [0.28, 0.0, 0.0, 0.0]], Color("#d4dce6"))
			m.tex()
			for s: float in [-1.0, 1.0]: m.em(Vector3(0.012 * s, 1.12, 0), Vector3(0, 0, s * 24)).caixa(Vector3(0.028, 0.15, 0.010), roupa.lightened(0.05))
			peca(m, "punho_d")
		"picareta":
			m.tex("gaia_madeira_casa", 0.8).em(Vector3(0, -0.22, 0)).cilindro(0.020, 0.018, 0.86, 7, Color("#a06a3e"))
			m.tex("comum_metal_ferro", 0.6).em(Vector3(0, 0.60, 0)).caixa(Vector3(0.062, 0.076, 0.062), Color("#7a808c"))
			for s: float in [-1.0, 1.0]:
				m.em(Vector3(0.028 * s, 0.600, 0), Vector3(0, 0, -s * 98)).prisma([[0.0, 0.030, 0.022, 0.006], [0.14, 0.024, 0.018, 0.005], [0.16, 0.024, 0.018, 0.005]], Color("#8a909c"))
				m.em(Vector3(0.182 * s, 0.578, 0), Vector3(0, 0, -s * 116)).prisma([[0.0, 0.024, 0.018, 0.005], [0.15, 0.003, 0.003, 0.001]], Color("#a4aab6"))
			peca(m, "punho_d")
		"martelo":
			m.tex("gaia_madeira_casa", 0.8).em(Vector3(0, -0.10, 0)).cilindro(0.017, 0.015, 0.42, 7, Color("#a06a3e"))
			m.tex("comum_metal_ferro", 0.6).em(Vector3(0, 0.33, 0)).caixa(Vector3(0.066, 0.072, 0.19), Color("#7a808c"))
			for s: float in [-1.0, 1.0]: m.em(Vector3(0, 0.33, 0.10 * s)).caixa(Vector3(0.082, 0.088, 0.03), Color("#9aa0ac"))
			peca(m, "punho_d")
		"vassoura":  # a palha fica na ponta (+Y)
			m.tex("gaia_madeira_casa", 0.8).em(Vector3(0, -0.66, 0)).cilindro(0.016, 0.016, 1.16, 7, Color("#a87448"))
			m.tex().em(Vector3(0, 0.47, 0)).cilindro(0.030, 0.042, 0.06, 8, Color("#a8382a"))
			for k in 9: m.em(Vector3((k - 4) * 0.012, 0.52, 0), Vector3(0, 0, -(k - 4) * 5)).prisma([[0.0, 0.010, 0.022, 0.003], [0.25, 0.017, 0.030, 0.004]], Color("#e0b85c").darkened(0.10 * (k % 2)))
			peca(m, "punho_d")
		"cajado":
			m.tex("gaia_arvore_tronco", 0.6).em(Vector3(0, -0.80, 0)).cilindro(0.018, 0.022, 1.60, 7, Color("#8a6040"))
			m.tex()
			for k in 5: m.em(Vector3(0, 0.80, 0), Vector3(0, k * 72, 26)).prisma([[0.0, 0.010, 0.010, 0.003], [0.09, 0.012, 0.012, 0.003], [0.17, 0.004, 0.004, 0.001]], Color("#6a4a30"))
			m.brasa().em(Vector3(0, 0.90, 0)).bola(0.044, 9, 6, Color("#8ad8ff"))
			m.tex()
			peca(m, "punho_d")
		"caixa":     # nos dois braços (Animador.segura = "caixa")
			var tx := "mercurio_madeira_meio-prateada" if ap.get("mundo", "") == "mercurio" else "gaia_madeira_casa"
			Casas._caixote(m, Vector3(0, -0.20, -0.37), 0.36, 0.0, tx, Color("#b08a60"))
			m.tex()
			for k in 6: m.em(Vector3(cos(k * 1.05) * 0.095, 0.165, -0.37 + sin(k * 1.05) * 0.095)).bola(0.062, 7, 4, [Color("#d8362a"), Color("#ee8a22"), Color("#e8b83c")][k % 3])
			peca(m, "peito", Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * e), Vector3.ZERO))
		"arco":      # nas costas
			for s: float in [-1.0, 1.0]:
				m.tex("gaia_madeira_casa", 0.8).em(Vector3.ZERO, Vector3(0, 0, 0 if s > 0 else 180))
				Obra.viga_de(m, Vector3(0, 0, 0), Vector3(0.05, 0.24 * s, 0), 0.028, Color("#8a4a28")); Obra.viga_de(m, Vector3(0.05, 0.24 * s, 0), Vector3(-0.04, 0.50 * s, 0), 0.022, Color("#8a4a28"))
			m.tex()
			Obra.viga_de(m, Vector3(-0.04, -0.50, 0), Vector3(-0.04, 0.50, 0), 0.006, Color("#fff4dc"))
			peca(m, "peito", Transform3D(Basis(Vector3.BACK, deg_to_rad(-34)).scaled(Vector3.ONE * e), Vector3(0.02, 0.02, 0.185) * e))
		"aljava":
			m.em(Vector3(0, -0.22, 0)).cilindro(0.045, 0.056, 0.36, 9, Color("#7a4a2c"), Color("#2a1810")); m.em(Vector3(0, 0.10, 0)).cilindro(0.062, 0.062, 0.03, 9, Color("#d8a83a"))
			for k in 5:
				var p := Vector3(cos(k * 1.26) * 0.026, 0.12, sin(k * 1.26) * 0.026)
				m.em(p).cilindro(0.005, 0.005, 0.13, 4, Color("#c8a070"))
				for g in 2: m.em(p + Vector3(0, 0.10, 0), Vector3(0, g * 90, 0)).caixa(Vector3(0.034, 0.06, 0.004), Color("#f2802a") if k % 2 == 0 else Color("#fff4dc"))
			peca(m, "peito", Transform3D(Basis(Vector3.BACK, deg_to_rad(24)).scaled(Vector3.ONE * e), Vector3(-0.055, 0.02, 0.175) * e))
			_alca()
		"mochila":
			var c := Color("#9a5a34")
			m.em(Vector3(0, -0.20, 0)).prisma([[0.0, 0.125, 0.07, 0.03], [0.05, 0.145, 0.085, 0.035], [0.27, 0.135, 0.08, 0.035], [0.33, 0.105, 0.055, 0.03]], c)
			m.em(Vector3(0, 0.02, 0.012)).prisma([[0.0, 0.152, 0.092, 0.035], [0.10, 0.140, 0.080, 0.035], [0.13, 0.10, 0.05, 0.03]], c.darkened(0.18))
			for s: float in [-1.0, 1.0]: m.em(Vector3(0.07 * s, -0.045, 0.098)).caixa(Vector3(0.026, 0.15, 0.010), Color("#d8a83a"))
			m.em(Vector3(-0.17, 0.17, 0.0), Vector3(0, 0, -90)).cilindro(0.052, 0.052, 0.34, 9, Color("#5a8a9a"), Color("#e8dcc0"))
			peca(m, "peito", Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * e), Vector3(0, 0.02, 0.215) * e))
			for s: float in [-1.0, 1.0]: mecha(Vector3(0.105 * s, 1.395, 0.09), Vector3(0.118 * s, 1.47, -0.09), Vector3(0.125 * s, 1.14, -0.125), 0.016, c.darkened(0.2), [["peito", 1.0]], [1, 1, 1, 1], 0.6)
		"alaude":    # atravessado no peito, braço do instrumento para a esquerda de quem toca
			var c := Color("#b8743a")
			m.tex("gaia_madeira_casa", 0.8).em(Vector3(0, 0, 0), Vector3.ZERO, Vector3(1.0, 1.25, 0.42)).bola(0.150, 12, 8, c)
			m.em(Vector3(0, 0, -0.058), Vector3(90, 0, 0), Vector3(1, 1, 1.25)).cilindro(0.146, 0.146, 0.010, 14, c.lightened(0.28))
			m.tex().em(Vector3(0, 0.03, -0.069), Vector3(90, 0, 0)).cilindro(0.040, 0.040, 0.004, 12, Color("#3a2014"))
			m.em(Vector3(0, -0.10, -0.070)).caixa(Vector3(0.085, 0.016, 0.016), Color("#3a2014"))
			m.tex("gaia_madeira_casa", 0.8).em(Vector3(0, 0.34, -0.050)).caixa(Vector3(0.040, 0.36, 0.026), c.darkened(0.3))
			m.em(Vector3(0, 0.545, -0.030), Vector3(-38, 0, 0)).caixa(Vector3(0.050, 0.12, 0.020), c.darkened(0.4))
			m.tex()
			for q in 4: m.em(Vector3(-0.0135 + 0.009 * q, 0.20, -0.075)).caixa(Vector3(0.0022, 0.62, 0.0022), Color("#fff4dc"))
			for q in 4: m.em(Vector3(0.034 * (1 if q % 2 else -1), 0.53 + 0.022 * q, -0.030)).bola(0.010, 5, 4, Color("#fff0d0"))
			peca(m, "peito", Transform3D(Basis(Vector3.BACK, deg_to_rad(58)).scaled(Vector3.ONE * e), Vector3(0.05, -0.10, -0.235 - (peso - 1.0) * 0.1) * e))
			_alca()
		"colar":
			for k in 9:
				var a := (k - 4) * 0.26
				m.em(Vector3(sin(a) * 0.112, 0.155 - cos(a) * 0.052 + 0.02, -0.055 - cos(a) * 0.066)).bola(0.013, 6, 4, Color("#ffcf4a"))
			m.em(Vector3(0, 0.098, -0.130)).bola(0.024, 8, 5, Color("#4ab0d8"))
			peca(m, "peito", Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * e), Vector3.ZERO))
		"livro":
			var r := _raio(0.95)
			m.em(Vector3(-r[0] - 0.034, -0.02, -0.01)).caixa(Vector3(0.046, 0.17, 0.13), Color("#fff0d0")); 
			for s: float in [-1.0, 1.0]: m.em(Vector3(-r[0] - 0.034 + 0.026 * s, -0.02, -0.01)).caixa(Vector3(0.010, 0.185, 0.145), Color("#8a2f2a"))
			peca(m, "quadril", Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * e), Vector3.ZERO))

func _alca() -> void:
	mecha(_na_frente(-1.0, 1.02, 0.014), Vector3(-0.01, 1.22, -0.185 - (peso - 1.0) * 0.1), Vector3(0.115, 1.40, -0.03), 0.018, Color("#6a4228"), [["peito", 0.8], ["tronco", 0.2]], [1, 1, 1, 1, 1], 0.5)
