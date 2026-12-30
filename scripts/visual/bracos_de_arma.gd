class_name BracosDeArma
extends RefCounted
## Põe os braços do aprendiz na arma, por cima do clipe: a esquerda segura o arco e a direita puxa a corda até
## o rosto; a besta fica nas duas mãos; o escudo vai preso no antebraço e sobe na frente para aparar.
## Tudo no espaço do corpo: ele olha para -Z e a esquerda dele é -X.

## Arma no quadro da mão (a mão em descanso aponta os dedos para -Y e o polegar para -Z).
const ARCO := Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0))
const BESTA := Basis(Vector3(-1, 0, 0), Vector3(0, -0.77, -0.64), Vector3(0, -0.64, 0.77))
const PUNHO_BESTA := Vector3(0, -0.055, 0.080)      ## onde a palma direita fica, na besta
const APOIO_BESTA := Vector3(0, 0.21, 0.040)        ## onde a palma esquerda apoia
const LIVRES := ["parado", "andar", "golpe", "aparar", "freio", "pouso", "conversar", "ar", "pular", "dano"]

var tipo := ""             ## "arco", "besta" ou ""
var escudo := false
var mira := 0.0            ## quanto a arma está erguida
var quer_mirar := false
var angulo := 0.0          ## para cima (+) ou para baixo, em radianos
var tensao := 0.0
var corda_z := 0.13        ## corda em descanso, atrás do punho do arco
var recarga := 0.0         ## besta: a esquerda larga o apoio e puxa a corda
var corda_y := 0.3         ## besta: onde a corda está no trilho
var solta := 0.0           ## a mão direita recua depois do tiro

var _a: AnimadorClipes
var _w := 0.0              ## besta nas mãos
var _we := 0.0             ## escudo no braço
var _bloq := 0.0
var alcance := 0.0        ## o quanto o braço do arco está esticado, de 0 a 1
var _no_chao := 1.0
var _segura := 0.0         ## quanto tempo a arma ainda fica erguida depois do tiro

func _init(a: AnimadorClipes) -> void: _a = a

## Onde a flecha encaixa, atrás do punho do arco.
static func nock(z: float, k: float) -> float: return z + 0.53 * k

func passar(estado: String, delta: float) -> void:
	var pode := estado in LIVRES
	_segura = 0.45 if quer_mirar else maxf(0.0, _segura - delta)
	_no_chao = move_toward(_no_chao, 0.0 if estado in ["ar", "pular", "dano"] else 1.0, delta * 8.0)
	mira = move_toward(mira, 1.0 if tipo != "" and pode and _segura > 0.0 else 0.0, delta * (7.0 if quer_mirar else 3.5))
	_w = move_toward(_w, 1.0 if tipo == "besta" and pode else 0.0, delta * 6.0)
	_we = move_toward(_we, 1.0 if escudo and pode and tipo == "" else 0.0, delta * 6.0)
	_bloq = move_toward(_bloq, 1.0 if escudo and estado == "aparar" else 0.0, delta * 9.0)
	solta = maxf(0.0, solta - delta * 3.0)
	if _we > 0.0: _escudo()
	if tipo == "arco": _arco()
	elif _w > 0.0: _besta()

# ------------------------------------------------------------ arco
func _arco() -> void:
	var m := smoothstep(0.0, 1.0, mira)
	if m < 1.0:
		# Baixo, o arco vai deitado ao lado da perna, a ponta da frente um pouco caída.
		var mao: Node3D = _a.vis.mao_e
		mao.quaternion = mao.quaternion.slerp(Quaternion.from_euler(Vector3(deg_to_rad(-16.0), deg_to_rad(10.0), deg_to_rad(-7.0))), 1.0 - m)
	if m <= 0.0: return
	var k := smoothstep(0.0, 0.5, tensao)
	_postura(lerpf(-30.0, -40.0, k), lerpf(-44.0, -58.0, k), m)
	var a := Vector3(0, sin(angulo), -cos(angulo)); var cima := Vector3(0, cos(angulo), sin(angulo))
	cima = cima.rotated(a, deg_to_rad(9.0))                      # leve queda para a direita, como quem mira de olho aberto
	var w := Basis(cima.cross(-a).normalized(), cima, -a)
	var cab := _a._no_corpo_vis(_a.vis.cabeca)
	var ancora := cab.origin + Vector3(0.098, 0.012, -0.062)
	var pega := ancora + a * nock(corda_z, 1.0)
	var mao_e := w * ARCO.inverse()
	_ik("e", pega - mao_e * (_a.vis.punho_e as Node3D).position, Vector3(-0.55, -0.75, 0.1), mao_e, m)
	alcance = (pega - mao_e * (_a.vis.punho_e as Node3D).position).distance_to(_a._no_corpo_vis(_a.vis.braco_e).origin) / ((_a.vis.ante_e as Node3D).position.length() + (_a.vis.mao_e as Node3D).position.length())
	# O arco de verdade está onde a mão alcançou; a direita procura a corda dele.
	var t := _a._no_corpo_vis(_a.vis.punho_e)
	var we := (t.basis.orthonormalized() * AnimadorClipes.PEGADA.inverse()) * ARCO
	var atras := we.z
	var n := t.origin + atras * (nock(corda_z, tensao) + 0.045 + 0.10 * solta)
	var mao_d := Basis(we.y.cross(atras).normalized(), atras, -we.y)
	_ik("d", n - mao_d * (_a.vis.punho_d as Node3D).position, Vector3(0.50, 0.05, 1.0), mao_d, m)

# ------------------------------------------------------------ besta
func _besta() -> void:
	var w := smoothstep(0.0, 1.0, _w); var m := smoothstep(0.0, 1.0, mira) * (1.0 - 0.75 * smoothstep(0.0, 0.25, recarga) * (1.0 - smoothstep(0.85, 1.0, recarga)))
	_postura(-20.0, -30.0, m * w)
	var alvo := Vector3(0, sin(angulo), -cos(angulo))
	var b := Vector3(-0.42, -0.42, -0.80).normalized().slerp(alvo, m)
	var lado := b.cross(Vector3.UP).normalized(); var cima := lado.cross(b).normalized()
	var arma := Basis(b.cross(-cima), b, -cima)
	var ombro := _a._no_corpo_vis(_a.vis.braco_d).origin
	var coice := 0.05 * solta
	var coronha := (ombro + Vector3(-0.055, -0.045, -0.115)).lerp(ombro + Vector3(-0.030, 0.020, -0.105), m) - b * coice
	var o := coronha + b * 0.24
	var mao_d := arma * BESTA.inverse()
	_ik("d", o + arma * PUNHO_BESTA - mao_d * (_a.vis.punho_d as Node3D).position, Vector3(0.40, -1.0, 0.10), mao_d, w)
	var t := _a._no_corpo_vis(_a.vis.punho_d)
	var real := (t.basis.orthonormalized() * AnimadorClipes.PEGADA.inverse()) * BESTA
	var orig := t.origin - real * PUNHO_BESTA
	# Apoio: palma para cima por baixo do trilho. Recarregando, a mão vai à corda e a traz para trás.
	var r := smoothstep(0.08, 0.28, recarga) * (1.0 - smoothstep(0.84, 0.97, recarga))
	var lugar := APOIO_BESTA.lerp(Vector3(0.0, corda_y - 0.02, -0.075), r)
	var fr := real.y; var sobe := -real.z
	var mao_e := Basis(sobe, (-fr).cross(sobe), -fr)
	var antes := _a._no_corpo_vis(_a.vis.ante_e).basis.orthonormalized()
	mao_e = Basis(mao_e.get_rotation_quaternion().slerp(antes.get_rotation_quaternion(), 0.30 + 0.25 * r))
	_ik("e", orig + real * lugar - mao_e * (_a.vis.punho_e as Node3D).position, Vector3(-0.45, -1.0, 0.0), mao_e, w)

# ------------------------------------------------------------ escudo
func _escudo() -> void:
	var w := smoothstep(0.0, 1.0, _we); var k := smoothstep(0.0, 1.0, _bloq)
	var ombro := _a._no_corpo_vis(_a.vis.braco_e).origin
	var balanco := sin(_a.fase * TAU) * 0.035 * clampf(_a._vel / 4.0, 0.0, 1.0)
	var leva := ombro + Vector3(-0.055, -0.285, -0.205 + balanco); var apara := ombro + Vector3(0.155, -0.075, -0.335)
	var alvo := leva.lerp(apara, k)
	var fora := Vector3(-0.92, 0.0, -0.38).normalized().slerp(Vector3(-0.10, 0.03, -1.0).normalized(), k)
	_ik("e", alvo, Vector3(-0.45, -0.6, 0.65).lerp(Vector3(-0.9, -0.55, 0.0), k), Basis.IDENTITY, w, fora)

# ------------------------------------------------------------ ossos
## Base de atirador: pés firmes na linha do alvo, quadril meio de lado, coluna reta que torce só o resto e
## cabeça no alvo. Andando, as pernas ficam com o clipe e só o tronco assume. Giro em graus, direita é negativo.
func _postura(quadril: float, ombros: float, w: float) -> void:
	var firme := w * _no_chao * (1.0 - smoothstep(0.25, 1.2, _a._vel))
	if firme > 0.0:
		var q: Node3D = _a.vis.quadril
		var pes := {"_e": [Vector3(-0.13, 0, -0.18), -18.0], "_d": [Vector3(0.13, 0, 0.16), -68.0]}
		var antes := {}
		for l: String in pes: antes[l] = [q.quaternion * _a._nos[_a._ix["coxa" + l]].quaternion, _a._pe_vis(l)]
		q.quaternion = q.quaternion.slerp(Quaternion(Vector3.UP, deg_to_rad(quadril)), firme)
		var alto: float = float(_a.med.altura); var perna := float(_a.med.coxa) + float(_a.med.canela)
		q.position = q.position.lerp(Vector3(0.0, minf(q.position.y, alto + perna * 0.965), 0.01), firme)
		for l: String in pes:
			var i := 0 if l == "_d" else 1
			var gira := Quaternion(Vector3.UP, deg_to_rad(pes[l][1]))
			var nc: Node3D = _a._nos[_a._ix["coxa" + l]]; var nn: Node3D = _a._nos[_a._ix["canela" + l]]; var np: Node3D = _a._nos[_a._ix["pe" + l]]
			var pe: Transform3D = antes[l][1]
			var alvo: Vector3 = pe.origin.lerp(pes[l][0] + Vector3.UP * (alto + _a._ladeira[i]), firme)
			var chao := pe.basis.get_rotation_quaternion().slerp(gira, firme)
			# A coxa parte apontada para o lado do pé, um pouco à frente: é o joelho que decide para onde dobra.
			var coxa := (antes[l][0] as Quaternion).slerp(gira * Quaternion(Vector3.RIGHT, 0.30), firme)
			nc.quaternion = (q.quaternion.inverse() * coxa).normalized()
			nn.quaternion = nn.quaternion.slerp(Quaternion(Vector3.RIGHT, -0.35), firme)
			_a._perna_ik(l, q.quaternion, q.position, alvo)
			np.quaternion = ((q.quaternion * nc.quaternion * nn.quaternion).inverse() * chao).normalized()
			var dedo: Node3D = _a._nos[_a._ix["ponta" + l]]; dedo.quaternion = dedo.quaternion.slerp(Quaternion.IDENTITY, firme)
	var base := quadril * firme / maxf(w, 0.001)
	for x: Array in [["tronco", lerpf(base, ombros, 0.5), 0.22], ["peito", ombros, 0.45], ["pescoco", ombros * 0.45, 0.45], ["cabeca", ombros * 0.06, 0.70]]:
		var n: Node3D = _a.vis[x[0]]
		var pai := _a._no_corpo_vis(n.get_parent()).basis.orthonormalized().get_rotation_quaternion()
		var quer := Quaternion(Vector3.RIGHT, angulo * float(x[2])) * Quaternion(Vector3.UP, deg_to_rad(x[1]))
		n.quaternion = n.quaternion.slerp((pai.inverse() * quer).normalized(), w * 0.94)

## Leva o punho ao alvo com o cotovelo para o lado do polo; a mão fica na base pedida até onde o punho dobra.
## Com "fora", quem manda é o antebraço: o lado de fora dele aponta para lá e a mão só acompanha.
func _ik(l: String, alvo: Vector3, polo: Vector3, mao: Basis, w: float, fora := Vector3.ZERO) -> void:
	var nb: Node3D = _a.vis["braco_" + l]; var na: Node3D = _a.vis["ante_" + l]; var nm: Node3D = _a.vis["mao_" + l]
	var pai := _a._no_corpo_vis(nb.get_parent()); var p := pai.basis.orthonormalized()
	var ombro := pai * nb.position
	var a := na.position.length(); var b := nm.position.length()
	var v := alvo - ombro; var d := clampf(v.length(), 0.10, (a + b) * 0.995); var n := v.normalized()
	polo -= n * polo.dot(n); polo = polo.normalized()
	var x := (a * a - b * b + d * d) / (2.0 * d)
	var cot := n * x + polo * sqrt(maxf(a * a - x * x, 0.0))
	# O braço dobra no plano do cotovelo: a frente dele (-Z) fica do lado de dentro da dobra.
	var gb := _osso(cot, (n * d - cot)); var ante := (n * d - cot).normalized()
	var ga: Basis
	if fora != Vector3.ZERO:
		var xx := -(fora - ante * fora.dot(ante)).normalized(); ga = Basis(xx, -ante, xx.cross(-ante))
	else:
		# O antebraço gira metade do caminho da mão, como o rádio em volta da ulna.
		ga = _osso(ante, -polo)
		var hx := mao.z - ante * mao.z.dot(ante)
		if hx.length() > 0.2:
			var g := ga.z.signed_angle_to(hx.normalized(), ante)
			ga = Basis(ante, clampf(g, -1.9, 1.9) * 0.72) * ga
	var qb := (p.inverse() * gb).get_rotation_quaternion()
	var qa := (gb.inverse() * ga).get_rotation_quaternion()
	var qm := (ga.inverse() * mao).get_rotation_quaternion() if fora == Vector3.ZERO else Quaternion.IDENTITY
	var ang := qm.get_angle(); if ang > PI: ang = TAU - ang
	qm = Quaternion.IDENTITY.slerp(qm, minf(1.0, deg_to_rad(100.0) / maxf(ang, 0.01)))
	nb.quaternion = nb.quaternion.slerp(qb, w); na.quaternion = na.quaternion.slerp(qa, w); nm.quaternion = nm.quaternion.slerp(qm, w)

## Osso que desce por -Y com a frente (-Z) o mais perto possível de "frente".
static func _osso(desce: Vector3, frente: Vector3) -> Basis:
	var y := -desce.normalized(); var z := -(frente - y * frente.dot(y)).normalized()
	return Basis(y.cross(z).normalized(), y, z)
