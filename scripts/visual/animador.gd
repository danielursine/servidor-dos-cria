class_name Animador
extends RefCounted
## Anima qualquer corpo com as juntas do ModeloHumano (jogador, moradores, clientes).
##
## Uma POSE é uma lista de 44 números (ver as constantes). Cada estado calcula a sua e o
## animador passa de uma para outra com curva suave. As pernas nunca recebem ângulo: a pose
## diz onde a sola pisa e a IK dobra quadril e joelho. Por isso o pé não desliza nem afunda.
##
## Golpe ou ação nova: acrescente uma entrada em ACOES. O tempo vai de 0 a 3:
## 0 começo, 1 início do dano, 2 fim do dano, 3 recolhido.

signal pisou(lado: String)

# Onde cada grupo começa dentro da pose. Ângulos em graus.
const Q := 0     ## quadril: desvio x, y, z (metros)
const QR := 3    ## giro do quadril: inclina à frente, vira à esquerda, tomba à direita
const T := 6     ## cintura, idem
const P := 9     ## peito, idem
const H := 12    ## cabeça, idem
const D := 15    ## braço direito: frente, abre, torce para dentro, cotovelo, punho, dedos (0 a 1)
const E := 21    ## braço esquerdo, idem
const PD := 27   ## sola direita: para fora, altura, à frente (metros), ponta para baixo, ponta para fora
const PE := 32   ## sola esquerda, idem
const A := 37    ## arma: ergue a ponta (0 = perpendicular ao antebraço, -90 = continua o braço), para dentro, rola
const ROLA := 40 ## cambalhota do corpo todo
const SOLTO := 41 ## 0 = pés presos ao chão, 1 = pés acompanham o quadril (ar, voo, cambalhota)
const DUAS := 42 ## mão esquerda agarra a arma
const PIAO := 43 ## giro do corpo todo, pés inclusive
const N := 44
const GRUPOS := {"Q": Q, "QR": QR, "T": T, "P": P, "H": H, "D": D, "E": E, "PD": PD, "PE": PE, "A": A, "ROLA": ROLA, "SOLTO": SOLTO, "DUAS": DUAS, "PIAO": PIAO}

## Base de luta: pé esquerdo à frente, joelhos soltos, guarda alta.
const GUARDA := {"Q": [0, -0.05, 0], "T": [4, -8, 0], "P": [4, -8, 0], "H": [-3, 14, 0], "D": [22, 16, 8, 60, 0, 1], "E": [28, 14, 22, 70, 0, 0.6],
	"PD": [0.05, 0, -0.17, 0, 24], "PE": [0.03, 0, 0.17, 0, 6], "A": [-15, 0, 90]}

## [instante, curva até aqui, pose]. Curvas: "sai" freia no fim, "entra" acelera, "vai" as duas.
const ACOES := {
	"corte_d": [
		[1.0, "sai", {"Q": [0.02, -0.07, -0.05], "QR": [0, -16, 0], "T": [2, -20, 0], "P": [0, -30, 4], "H": [0, 46, 0], "D": [62, 78, -10, 78, 0, 1], "E": [48, 0, 30, 50, 0, 0.5], "A": [-10, 0, 10]}],
		[2.0, "entra", {"Q": [-0.02, -0.10, 0.10], "QR": [4, 14, 0], "T": [8, 20, 0], "P": [8, 30, 0], "H": [-6, -44, 0], "D": [80, -22, 0, 14, 0, 1], "E": [-28, 24, 0, 48, 0, 0.5], "PE": [0.03, 0, 0.30, 0, 4], "PD": [0.05, 0, -0.24, 28, 26], "A": [-58, 0, 10]}],
		[2.35, "sai", {"Q": [-0.02, -0.10, 0.09], "QR": [4, 18, 0], "T": [8, 26, 0], "P": [10, 36, 0], "H": [-6, -52, 0], "D": [70, -46, 10, 44, 0, 1], "E": [-34, 26, 0, 50, 0, 0.5], "PE": [0.03, 0, 0.30, 0, 4], "PD": [0.05, 0, -0.24, 34, 26], "A": [-50, 0, 10]}],
		[3.0, "vai", {}]],
	"corte_e": [
		[1.0, "sai", {"Q": [-0.02, -0.08, 0], "QR": [2, 16, 0], "T": [4, 24, 0], "P": [4, 34, -4], "H": [-2, -52, 0], "D": [72, -44, 20, 84, 0, 1], "E": [-20, 26, 0, 50, 0, 0.5], "A": [-15, 0, 10]}],
		[2.0, "entra", {"Q": [0.02, -0.10, 0.09], "QR": [4, -14, 0], "T": [8, -18, 0], "P": [6, -24, 0], "H": [-6, 38, 0], "D": [78, 62, 0, 10, 0, 1], "E": [42, 8, 20, 58, 0, 0.5], "PE": [0.03, 0, 0.28, 0, 4], "PD": [0.05, 0, -0.22, 26, 26], "A": [-58, 0, 10]}],
		[2.35, "sai", {"Q": [0.02, -0.10, 0.08], "QR": [4, -18, 0], "T": [6, -24, 0], "P": [4, -32, 0], "H": [-4, 48, 0], "D": [66, 86, -10, 30, 0, 1], "E": [46, 8, 20, 62, 0, 0.5], "PE": [0.03, 0, 0.28, 0, 4], "PD": [0.05, 0, -0.22, 30, 26], "A": [-45, 0, 10]}],
		[3.0, "vai", {}]],
	"vertical": [
		[1.0, "sai", {"Q": [0, -0.01, -0.08], "QR": [-6, -6, 0], "T": [-10, -8, 0], "P": [-12, -8, 0], "H": [14, 12, 0], "D": [148, 4, 0, 74, 0, 1], "E": [140, -8, 0, 80, 0, 1], "DUAS": 1, "PE": [0.03, 0, 0.16, -8, 4], "PD": [0.05, 0, -0.2, 0, 26], "A": [-15, 0, 90]}],
		[1.8, "entra", {"Q": [0, -0.20, 0.14], "QR": [16, 4, 0], "T": [22, 4, 0], "P": [18, 4, 0], "H": [-28, -6, 0], "D": [66, -8, 0, 8, 0, 1], "E": [60, -16, 0, 20, 0, 1], "DUAS": 1, "PE": [0.05, 0, 0.36, 0, 6], "PD": [0.05, 0, -0.28, 40, 24], "A": [-42, 0, 90]}],
		[2.4, "sai", {"Q": [0, -0.24, 0.14], "QR": [18, 4, 0], "T": [26, 4, 0], "P": [20, 4, 0], "H": [-32, -6, 0], "D": [62, -8, 0, 12, 0, 1], "E": [58, -16, 0, 24, 0, 1], "DUAS": 1, "PE": [0.05, 0, 0.36, 0, 6], "PD": [0.05, 0, -0.28, 44, 24], "A": [-34, 0, 90]}],
		[3.0, "vai", {}]],
	"estocada": [
		[1.0, "sai", {"Q": [0, -0.10, -0.10], "QR": [0, -20, 0], "T": [2, -18, 0], "P": [2, -18, 0], "H": [-2, 50, 0], "D": [-38, 18, 0, 104, 0, 1], "E": [70, 4, 0, 30, 0, 0.4], "PE": [0.03, 0, 0.12, -6, 4], "PD": [0.05, 0, -0.24, 0, 30], "A": [-68, 0, 90]}],
		[1.7, "entra", {"Q": [0, -0.16, 0.22], "QR": [8, 20, 0], "T": [10, 18, 0], "P": [8, 20, 0], "H": [-12, -52, 0], "D": [96, -8, 0, 4, 0, 1], "E": [-46, 22, 0, 30, 0, 0.4], "PE": [0.04, 0, 0.42, 0, 4], "PD": [0.05, 0, -0.26, 44, 26], "A": [-88, 0, 90]}],
		[2.2, "sai", {"Q": [0, -0.16, 0.22], "QR": [8, 20, 0], "T": [10, 18, 0], "P": [8, 22, 0], "H": [-12, -54, 0], "D": [94, -8, 0, 8, 0, 1], "E": [-48, 22, 0, 30, 0, 0.4], "PE": [0.04, 0, 0.42, 0, 4], "PD": [0.05, 0, -0.26, 44, 26], "A": [-88, 0, 90]}],
		[3.0, "vai", {}]],
	"giro": [
		[1.0, "sai", {"Q": [0, -0.14, 0], "QR": [4, -14, 0], "T": [6, -26, 0], "P": [4, -30, 0], "H": [0, 50, 0], "D": [66, 80, 0, 50, 0, 1], "E": [50, -10, 30, 60, 0, 0.5], "PIAO": -20, "A": [-40, 0, 10]}],
		[2.0, "vai", {"Q": [0, -0.10, 0], "QR": [2, 0, 0], "T": [4, 8, 0], "P": [2, 10, 0], "H": [0, -10, 0], "D": [82, 74, 0, 6, 0, 1], "E": [40, 66, 0, 24, 0, 0.5], "PIAO": 330, "PD": [0.06, 0.02, -0.12, 20, 10], "PE": [0.06, 0, 0.10, 12, 10], "A": [-64, 0, 10]}],
		[2.4, "sai", {"Q": [0, -0.12, 0.02], "QR": [2, 10, 0], "T": [6, 18, 0], "P": [6, 22, 0], "H": [0, -36, 0], "D": [76, -20, 0, 34, 0, 1], "E": [-20, 40, 0, 40, 0, 0.5], "PIAO": 360, "A": [-56, 0, 10]}],
		[3.0, "vai", {"PIAO": 360}]],
	"disparo": [
		[1.0, "sai", {"QR": [0, 30, 0], "T": [0, 20, 0], "P": [-2, 24, 0], "H": [0, -66, 0], "D": [88, 74, 0, 2, 0, 1], "E": [84, 56, 0, 132, 0, 1], "A": [0, 0, 90]}],
		[1.4, "sai", {"QR": [0, 30, 0], "T": [0, 20, 0], "P": [-2, 28, 0], "H": [0, -68, 0], "D": [86, 76, 0, 4, 0, 1], "E": [80, 88, 0, 96, 0, 0.2], "A": [0, 0, 90]}],
		[3.0, "vai", {}]],
	# O estalo destas três acontece em 1.65, que é 0.55 do progresso.
	"coletar": [
		[0.95, "sai", {"Q": [0, 0.0, -0.05], "T": [-8, -8, 0], "P": [-10, -10, 0], "H": [6, 14, 0], "D": [138, 10, 0, 78, 0, 1], "E": [120, -6, 0, 80, 0, 1], "DUAS": 1, "A": [-15, 0, 90]}],
		[1.65, "entra", {"Q": [0, -0.14, 0.05], "QR": [12, 2, 0], "T": [20, 4, 0], "P": [14, 4, 0], "H": [-14, -4, 0], "D": [62, -8, 0, 14, 0, 1], "E": [58, -14, 0, 24, 0, 1], "DUAS": 1, "PE": [0.05, 0, 0.24, 0, 6], "PD": [0.05, 0, -0.22, 20, 22], "A": [-40, 0, 90]}],
		[2.1, "sai", {"Q": [0, -0.13, 0.03], "QR": [10, 2, 0], "T": [16, 2, 0], "P": [12, 2, 0], "H": [-10, -4, 0], "D": [70, -8, 0, 26, 0, 1], "E": [66, -14, 0, 34, 0, 1], "DUAS": 1, "PE": [0.05, 0, 0.24, 0, 6], "PD": [0.05, 0, -0.22, 16, 22], "A": [-36, 0, 90]}],
		[3.0, "vai", {}]],
	# Ofícios dos moradores: repetem em laço (ver LACO).
	"martelar": [
		[1.1, "sai", {"Q": [0, -0.03, -0.02], "T": [2, -8, 0], "P": [0, -12, 0], "H": [6, 16, 0], "D": [112, 12, 0, 92, 0, 1], "E": [34, 8, 24, 74, 0, 1], "A": [-10, 0, 90]}],
		[1.7, "entra", {"Q": [0, -0.07, 0.03], "QR": [6, 2, 0], "T": [12, 4, 0], "P": [10, 6, 0], "H": [4, -8, 0], "D": [44, -4, 0, 32, 0, 1], "E": [36, 8, 24, 70, 0, 1], "A": [-14, 0, 90]}],
		[1.95, "sai", {"Q": [0, -0.06, 0.02], "QR": [5, 2, 0], "T": [10, 2, 0], "P": [8, 4, 0], "H": [4, -6, 0], "D": [52, -2, 0, 48, 0, 1], "E": [36, 8, 24, 70, 0, 1], "A": [-12, 0, 90]}],
		[3.0, "vai", {}]],
	"garimpar": [
		[1.1, "sai", {"Q": [0, 0, -0.05], "T": [-6, -8, 0], "P": [-8, -10, 0], "H": [6, 14, 0], "D": [128, 10, 0, 78, 0, 1], "E": [112, -6, 0, 80, 0, 1], "DUAS": 1, "A": [-15, 0, 90]}],
		[1.7, "entra", {"Q": [0, -0.16, 0.05], "QR": [14, 2, 0], "T": [22, 4, 0], "P": [16, 4, 0], "H": [-14, -4, 0], "D": [66, -8, 0, 14, 0, 1], "E": [62, -14, 0, 24, 0, 1], "DUAS": 1, "PE": [0.05, 0, 0.24, 0, 6], "PD": [0.05, 0, -0.22, 20, 22], "A": [-40, 0, 90]}],
		[2.2, "sai", {"Q": [0, -0.15, 0.03], "QR": [12, 2, 0], "T": [18, 2, 0], "P": [14, 2, 0], "H": [-10, -4, 0], "D": [72, -8, 0, 24, 0, 1], "E": [68, -14, 0, 34, 0, 1], "DUAS": 1, "PE": [0.05, 0, 0.24, 0, 6], "PD": [0.05, 0, -0.22, 16, 22], "A": [-36, 0, 90]}],
		[3.0, "vai", {}]],
	"colher": [
		[1.0, "vai", {"Q": [0, -0.34, 0.02], "QR": [18, 0, 0], "T": [22, -6, 0], "P": [12, -8, 0], "H": [-4, 4, 0], "D": [52, 4, 0, 14, 0, 0.5], "PE": [0.05, 0, 0.20, 0, 10], "PD": [0.05, 0, -0.22, 48, 10]}],
		[1.6, "vai", {"Q": [0, -0.33, 0.02], "QR": [18, 0, 0], "T": [20, 2, 0], "P": [10, 4, 0], "H": [-4, 4, 0], "D": [58, 0, 0, 22, 0, 1], "PE": [0.05, 0, 0.20, 0, 10], "PD": [0.05, 0, -0.22, 48, 10]}],
		[2.4, "vai", {"Q": [0, -0.06, 0], "T": [6, 12, 0], "P": [4, 12, 0], "H": [6, 0, 0], "D": [56, -22, 0, 60, 0, 0.6]}],
		[3.0, "vai", {}]],
	"pegar": [
		[1.65, "vai", {"Q": [0, -0.40, 0.02], "QR": [22, 0, 0], "T": [22, 6, 0], "P": [12, 8, 0], "H": [-10, -6, 0], "D": [40, 6, 0, 30, 0, 1], "E": [66, 0, 10, 18, 0, 0.2], "PE": [0.05, 0, 0.20, 0, 10], "PD": [0.05, 0, -0.22, 48, 10], "A": [30, 0, 90]}],
		[3.0, "vai", {}]],
	"lancar": [
		[0.7, "sai", {"QR": [0, -14, 0], "T": [-2, -16, 0], "P": [-4, -22, 0], "H": [0, 42, 0], "D": [96, 70, 0, 96, 0, 1], "E": [80, 0, 0, 20, 0, 0.3], "A": [0, 0, 90]}],
		[1.6, "entra", {"Q": [0, -0.09, 0.10], "QR": [4, 12, 0], "T": [8, 14, 0], "P": [8, 18, 0], "H": [-8, -36, 0], "D": [94, -6, 0, 6, 0, 0.5], "E": [-28, 22, 0, 36, 0, 0.4], "PE": [0.03, 0, 0.30, 0, 4], "PD": [0.05, 0, -0.22, 32, 24], "A": [-30, 0, 90]}],
		[3.0, "vai", {}]],
}
## Duração de uma volta dos gestos que repetem, em segundos.
const LACO := {"martelar": 1.15, "garimpar": 1.9, "colher": 4.2}
## Tempo de passagem ao entrar em cada estado, em segundos.
const PASSAGEM := {"golpe": 0.07, "aparar": 0.07, "rolar": 0.06, "dano": 0.05, "pular": 0.05, "coletar": 0.10, "lancar": 0.06, "ar": 0.14, "voar": 0.22, "caido": 0.35, "dormir": 0.35, "sentado": 0.3, "relogio": 0.24, "pegar": 0.14,
	"conversar": 0.35, "cintura": 0.45, "cruzados": 0.45, "cocar": 0.4, "varrer": 0.4, "martelar": 0.35, "garimpar": 0.35, "colher": 0.5, "acenar": 0.3, "brincar": 0.25}

var j: Dictionary                 ## juntas do corpo
var punho_d: Node3D
var punho_e: Node3D
var pontas: PontasBandana    ## só o ferreiro tem
var med := {}                     ## medidas do corpo, vindas do ModeloHumano
var empunha := ""                 ## "", "martelo", "lamina", "haste", "arco": muda como carrega a arma
var segura := ""                  ## "", "caixa", "cesta", "ombro": o que as mãos levam enquanto anda, espera ou conversa
var curvado := 0.0                ## costas de velho, em graus
var janela := Vector2(0.36, 0.62) ## começo e fim do dano dentro do golpe, de 0 a 1
var vy := 0.0                     ## velocidade vertical (subindo ou caindo)
var chao := Callable()            ## func(x, z) -> float: altura do terreno, para o pé acompanhar a ladeira
var fase := 0.0                   ## ciclo da passada, 0 a 1
var tempo := 0.0

var _estado := ""
var _de := PackedFloat32Array()
var _pose := PackedFloat32Array()
var _t := 1.0
var _dura := 0.1
var _andando := 0.0
var _vel := 0.0
var _desce := 0.0
var _mola := 0.0
var _mola_v := 0.0
var _curva := 0.0
var _rumo := 0.0
var _incl := 0.0
var _contato := [1.0, 1.0]
var _ladeira := [0.0, 0.0]

static var _prontas := {}

static func pose(d: Dictionary, sobre := PackedFloat32Array()) -> PackedFloat32Array:
	var r := sobre.duplicate()
	if r.is_empty(): r.resize(N)
	for k: String in d:
		var i: int = GRUPOS[k]
		if d[k] is Array:
			for v: float in d[k]:
				r[i] = v
				i += 1
		else: r[i] = d[k]
	return r

static func _guarda() -> PackedFloat32Array:
	if not _prontas.has("guarda"): _prontas["guarda"] = pose(GUARDA)
	return _prontas["guarda"]

static func _chaves(nome: String) -> Array:
	if not _prontas.has(nome):
		var l: Array = [[0.0, "vai", _guarda()]]
		for c: Array in ACOES[nome]: l.append([c[0], c[1], pose(c[2], _guarda())])
		_prontas[nome] = l
	return _prontas[nome]

static func misturar(a: PackedFloat32Array, b: PackedFloat32Array, k: float) -> PackedFloat32Array:
	if k >= 1.0: return b.duplicate()
	var r := a.duplicate()
	for i in N: r[i] += (b[i] - r[i]) * k
	return r

static func _curvar(tipo: String, k: float) -> float:
	match tipo:
		"sai": return 1.0 - pow(1.0 - k, 3.0)
		"entra": return k * k * (1.6 - 0.6 * k)
	return k * k * (3.0 - 2.0 * k)

## Pose de uma ação no instante u (0 a 3).
static func quadro(nome: String, u: float) -> PackedFloat32Array:
	var l := _chaves(nome)
	for i in range(1, l.size()):
		if u <= float(l[i][0]):
			var a0 := float(l[i - 1][0])
			return misturar(l[i - 1][2], l[i][2], _curvar(l[i][1], clampf((u - a0) / (float(l[i][0]) - a0), 0.0, 1.0)))
	return (l[-1][2] as PackedFloat32Array).duplicate()

## Pancada no corpo: aterrissar comprime os joelhos e volta como mola.
func impacto(forca: float) -> void:
	_mola_v -= forca

func passar(estado: String, vel: float, delta: float, prog: float, anim: String) -> void:
	tempo += delta
	_vel = lerpf(_vel, vel, 1.0 - exp(-14.0 * delta))
	var chave := estado + anim if estado == "golpe" else ("livre" if estado in ["parado", "andar"] else estado)
	if chave != _estado or (estado == "golpe" and prog < _incl - 0.3):
		# Guarda a pose exata deste instante e parte dela: nunca há salto.
		if not _pose.is_empty():
			_de = _pose
			_de[PIAO] = wrapf(_de[PIAO], -180.0, 180.0)
			_de[ROLA] = wrapf(_de[ROLA], -180.0, 180.0)
			_t = 0.0
			_dura = float(PASSAGEM.get(estado, 0.16 if _estado != "rolar" else 0.10))
		_estado = chave
	_incl = prog
	_t += delta
	var alvo := _calcular(estado, delta, prog, anim)
	if curvado != 0.0 and estado != "rolar":
		alvo[T] += curvado * 0.45; alvo[P] += curvado * 0.75; alvo[H] -= curvado * 0.95
	if segura != "" and estado in ["parado", "andar", "conversar", "acenar", "colher"]: _segurar(alvo, estado)
	if not _de.is_empty() and _t < _dura: alvo = misturar(_de, alvo, _curvar("vai", _t / _dura))
	# Mola da aterrissagem: rigidez e amortecimento críticos o bastante para um só balanço.
	_mola_v += (-_mola * 260.0 - _mola_v * 22.0) * delta
	_mola = clampf(_mola + _mola_v * delta, -0.32, 0.05)
	_pose = alvo
	_aplicar(alvo, delta)

func _calcular(estado: String, delta: float, prog: float, anim: String) -> PackedFloat32Array:
	_contato = [1.0, 1.0]
	match estado:
		"parado", "andar":
			var k := smoothstep(0.15, 1.3, _vel)
			_andando = k
			if k <= 0.0: return _parado()
			var g := _passada(delta)
			return g if k >= 1.0 else misturar(_parado(), g, k)
		"golpe":
			var u := 0.0
			if prog < janela.x: u = prog / maxf(janela.x, 0.01)
			elif prog < janela.y: u = 1.0 + (prog - janela.x) / maxf(janela.y - janela.x, 0.01)
			else: u = 2.0 + (prog - janela.y) / maxf(1.0 - janela.y, 0.01)
			var r := quadro(anim if ACOES.has(anim) else "corte_d", u)
			if empunha not in ["martelo", "haste"]: r[DUAS] = 0.0
			return r
		"coletar", "pegar", "lancar": return quadro(estado, prog * 3.0)
		"rolar": return _rolar(prog)
		"pular":   # agacha antes de sair do chão
			return pose({"Q": [0, -0.20, 0], "QR": [10, 0, 0], "T": [14, 0, 0], "P": [8, 0, 0], "H": [-20, 0, 0], "D": [-38, 14, 0, 40, 0, 1], "E": [-38, 14, 0, 40, 0, 0.5], "PD": [0.03, 0, -0.04, 6, 8], "PE": [0.03, 0, 0.05, 6, 8], "A": [-20, 0, 90]})
		"ar":
			var sobe := pose({"SOLTO": 1, "Q": [0, 0.02, 0], "QR": [6, 0, 0], "T": [2, 4, 0], "P": [-6, 6, 0], "H": [-6, -8, 0], "D": [40, 34, 0, 50, 0, 1], "E": [120, 24, 0, 40, 0, 0.3], "PD": [0.02, 0.10, -0.22, 48, 6], "PE": [0.02, 0.36, 0.20, 14, 6], "A": [-20, 0, 90]})
			var desce := pose({"SOLTO": 1, "Q": [0, 0, 0], "QR": [4, 0, 0], "T": [10, 0, 0], "P": [4, 0, 0], "H": [8, 0, 0], "D": [26, 66, 0, 46, 0, 1], "E": [30, 70, 0, 44, 0, 0.2], "PD": [0.05, 0.12, -0.06, 16, 8], "PE": [0.05, 0.08, 0.14, 8, 8], "A": [-30, 0, 90]})
			return misturar(sobe, desce, smoothstep(3.0, -5.0, vy))
		"voar":
			var o := sin(tempo * 3.4)
			return pose({"SOLTO": 1, "Q": [0, 0.04 + o * 0.03, 0], "QR": [34, 0, sin(tempo * 1.7) * 4], "T": [6, 0, 0], "P": [-6, 0, 0], "H": [-30, 0, 0], "D": [20, 74 + o * 6, 0, 14, 0, 1], "E": [20, 74 + o * 6, 0, 14, 0, 0.1],
				"PD": [0.0, 0.05, -0.10 + o * 0.05, 46, 4], "PE": [0.0, 0.12, -0.02 - o * 0.05, 40, 4], "A": [-60, 0, 90]})
		"aparar":
			var f := sin(tempo * 9.0) * 0.6
			return pose({"Q": [0, -0.12, -0.04], "QR": [2, -10, 0], "T": [8, -8, 0], "P": [6, -6 + f, 0], "H": [-6, 22, 0], "D": [64, 4, 26, 84, 0, 1], "E": [62, 0, 18, 88, 0, 0.9],
				"PD": [0.06, 0, -0.24, 10, 28], "PE": [0.04, 0, 0.20, 0, 6], "A": [-34, 62, 90]})
		"dano":
			return pose({"Q": [0, -0.09, -0.12], "QR": [-8, 14, 0], "T": [-12, 10, 6], "P": [-14, 12, 6], "H": [16, 14, 8], "D": [10, 46, 0, 60, 0, 1], "E": [36, 44, 0, 64, 0, 0.3], "PD": [0.06, 0, -0.30, 0, 24], "PE": [0.03, 0, 0.12, -14, 4], "A": [-10, 0, 90]})
		"caido", "dormir":
			var r := pose({"SOLTO": 1, "Q": [0, 0, 0], "QR": [-90, 0, 0], "T": [4, 0, 0], "P": [2, 0, 0], "H": [6, 16, 0], "D": [6, 34, 0, 18, 0, 0.6], "E": [10, 26, 0, 40, 0, 0.3], "PD": [0.05, 0.02, 0.02, 24, 20], "PE": [0.03, 0.10, 0.10, 14, 16], "A": [-10, 0, 0]})
			# "dormir" é deitado numa cama; "caido", no chão.
			r[Q + 1] = float(med.costas) - float(med.quadril) + (0.24 if estado == "dormir" else 0.0)
			return r
		"relogio":
			var r := _parado()
			for q: Array in [[E, [66, -10, 34, 96, 0, 0.8]], [H, [22, 8, 0]], [T, [2, 6, 0]]]:
				for i in q[1].size(): r[q[0] + i] = q[1][i]
			return r
		"martelar", "garimpar", "colher": return quadro(estado, fposmod(tempo / float(LACO[estado]), 1.0) * 3.0)
		"varrer":
			var p := sin(tempo * 2.5); var q := cos(tempo * 2.5)
			var r := pose({"Q": [p * 0.02, -0.05, 0.02], "QR": [5, p * 5, 0], "T": [9, p * 9, 0], "P": [8, p * 11, 0], "H": [8, -p * 16, 0], "D": [36 + p * 8, 6, 0, 44 - p * 8, 0, 1], "E": [50, 0, 0, 40, 0, 1], "DUAS": 1, "PE": [0.05, 0, 0.12, 0, 10], "PD": [0.05, 0, -0.14, 8 + q * 4, 20]})
			r[A] = -148.0 + 90.0 - (r[D] + r[D + 3]); r[A + 1] = p * 16.0; r[A + 2] = 90.0
			return r
		"conversar":
			var a := sin(tempo * 2.1); var c := sin(tempo * 3.4 + 1.0)
			var r := _parado()
			r[H] += 4.0 * sin(tempo * 2.7); r[H + 1] = 7.0 * sin(tempo * 0.8); r[H + 2] = 3.0 * a
			r[T + 1] = 4.0 * a; r[P + 1] = 4.0 * a
			if empunha == "":
				for q: Array in [[D, [30 + 12 * a, 16 + 7 * c, 16, 76 + 16 * c, 0, 0.25]], [E, [16 - 8 * c, 15, 20, 58 - 14 * a, 0, 0.3]]]:
					for i in q[1].size(): r[q[0] + i] = q[1][i]
			else:
				for i in 6: r[E + i] = [26 + 12 * a, 18 + 7 * c, 16, 74 + 16 * c, 0, 0.25][i]
			return r
		"cintura", "cruzados", "cocar", "acenar":
			var r := _parado()
			var b := sin(tempo * 1.9)
			var g: Dictionary = {"cintura": {"D": [-16 + b, 46, 62, 92, 0, 0.7], "E": [-16 + b, 46, 62, 92, 0, 0.7]}, "cruzados": {"D": [32 + b, 10, 62, 92, 0, 0.6], "E": [24 + b, 12, 58, 100, 0, 0.6]},
				"cocar": {"D": [118, 34, 26, 128 + 6 * sin(tempo * 13.0), 0, 0.5], "H": [10, 10, 7]}, "acenar": {"D": [158, 26 + 16 * sin(tempo * 9.0), 0, 26, 0, 0.0], "H": [-6, 0, 3]}}[estado]
			for k: String in g:
				if k == "D" and empunha != "" : continue
				for i in g[k].size(): r[int(GRUPOS[k]) + i] = g[k][i]
			return r
		"brincar":   # criança: pulinhos com os braços soltos
			var u := fposmod(tempo * 1.7, 1.0)
			var alto := maxf(0.0, sin(u * TAU)) ; var baixo := maxf(0.0, -sin(u * TAU))
			return pose({"SOLTO": smoothstep(0.0, 0.3, alto), "Q": [0, alto * 0.16 - baixo * 0.09, 0], "T": [2 + baixo * 8, sin(tempo * 1.3) * 8, 0], "P": [baixo * 4, 0, 0], "H": [-6 * alto, sin(tempo * 1.1) * 14, 0], "D": [30 + alto * 90, 30 + alto * 24, 0, 40, 0, 0.3], "E": [30 + alto * 90, 30 + alto * 24, 0, 40, 0, 0.3],
				"PD": [0.02, 0.02 * alto, -0.02, 18 * alto, 8], "PE": [0.02, 0.02 * alto, 0.02, 18 * alto, 8]})
		"sentado":
			var b := sin(tempo * 1.6)
			return pose({"Q": [0, 0.5 - float(med.quadril), -0.05], "T": [2 + b, 0, 0], "P": [4 + b, 0, 0], "H": [0, sin(tempo * 0.4) * 10, 0], "D": [34, 8, 14, 46, 0, 0.4], "E": [34, 8, 14, 46, 0, 0.4], "PD": [0.04, 0, 0.36, 0, 8], "PE": [0.04, 0, 0.36, 0, 8]})
	return _parado()

## Em pé: respira, muda o peso de perna devagar e olha em volta.
func _parado() -> PackedFloat32Array:
	var b := sin(tempo * 1.9)
	var peso := sin(tempo * 0.42)
	var olha := sin(tempo * 0.31) * sin(tempo * 0.13 + 1.0)
	var armado := empunha != ""
	var r := pose({"Q": [peso * 0.018, -0.022 + b * 0.004, 0], "QR": [0, 0, peso * 1.4], "T": [1.0 + b * 0.8, 0, -peso * 1.6], "P": [1.0 - b * 1.8, 0, -peso * 0.6], "H": [-1.0 + b * 0.8, olha * 20, 0],
		"D": [4 + b, 15 + b * 0.8, 10, 22 if not armado else 30, 0, 1.0 if armado else 0.35], "E": [3 - b, 13 + b * 0.8, 10, 20, 0, 0.35], "PD": [0.035, 0, -0.03, 0, 11], "PE": [0.035, 0, 0.03, 0, 11]})
	_carregar(r)
	return r

## O que ocupa as mãos manda no braço; o resto do corpo segue a pose.
func _segurar(r: PackedFloat32Array, estado: String) -> void:
	var g := {}
	match segura:
		"caixa": g = {"D": [36, -3, 0, 56, 0, 0.35], "E": [36, -3, 0, 56, 0, 0.35], "T": [-5, r[T + 1] * 0.3, r[T + 2]], "P": [-3, r[P + 1] * 0.3, 0]}
		"cesta": g = {"E": [8, 13, 8, 92, 0, 0.7]}
		"ombro":
			if estado == "conversar": return
			g = {"D": [26, 8, 10, 118, 0, 1]}
	for k: String in g:
		for i in g[k].size(): r[int(GRUPOS[k]) + i] = g[k][i]
	if segura == "ombro":
		r[A] = 52.0 + 90.0 - (r[D] + r[D + 3]); r[A + 1] = 0.0; r[A + 2] = 90.0

## A arma em repouso aponta sempre para o mesmo lado, seja qual for a dobra do braço.
func _carregar(r: PackedFloat32Array) -> void:
	var ponta := -112.0
	if empunha == "haste": ponta = -6.0
	elif empunha == "arco": ponta = -30.0
	elif empunha == "lamina": ponta = -118.0
	if empunha == "haste": r[D + 3] = maxf(r[D + 3], 52.0)
	r[A] = ponta + 90.0 - (r[D] + r[D + 3] + r[D + 4])
	r[A + 1] = 0.0
	r[A + 2] = 90.0

func _passada(delta: float) -> PackedFloat32Array:
	var v := maxf(_vel, 0.3)
	var esc := float(med.quadril) / 0.843
	var ciclo := (0.7 + 0.4 * v) * esc                     # metros por ciclo de dois passos
	var c := smoothstep(2.4, 5.8, v)                        # 0 anda, 1 corre
	var pisa := minf(lerpf(0.62, 0.40, smoothstep(0.8, 4.0, v)), 0.72 * esc / ciclo)   # fração do ciclo no chão
	var ant := fase
	fase = fposmod(fase + v * delta / ciclo, 1.0)
	if fase < ant: pisou.emit("d")
	elif ant < 0.5 and fase >= 0.5: pisou.emit("e")
	var r := pose({"D": [0, 13, 10, 0, 0, 1.0 if empunha != "" else 0.6], "E": [0, 13, 10, 0, 0, 0.6]})
	for i in 2:
		_pe(r, PD if i == 0 else PE, fposmod(fase + 0.5 * i, 1.0), ciclo, pisa, c, i)
	# Balanço: andando o corpo sobe na perna de apoio; correndo, no voo entre os passos.
	var onda := cos((fase - pisa * 0.5) * TAU * 2.0)
	r[Q + 1] = lerpf(-0.026 + 0.014 * onda, -0.034 - 0.026 * onda, smoothstep(1.5, 3.6, v)) * esc
	var lado := sin((fase + 0.25 - pisa * 0.5) * TAU)       # +1 apoiado na direita
	r[Q] = lado * lerpf(0.022, 0.010, c)
	var perna := cos(fase * TAU)                            # +1 perna direita à frente
	r[QR] = lerpf(2.0, 7.0, c); r[QR + 1] = perna * lerpf(5.0, 9.0, c); r[QR + 2] = -lado * 2.2
	r[T] = lerpf(2.0, 9.0, c); r[T + 1] = -perna * lerpf(5.0, 8.0, c); r[T + 2] = lado * 1.6
	r[P] = lerpf(1.0, 5.0, c); r[P + 1] = -perna * lerpf(5.0, 12.0, c)
	r[H] = -lerpf(3.0, 17.0, c); r[H + 1] = perna * lerpf(5.0, 11.0, c)
	var amp := lerpf(20.0, 46.0, smoothstep(1.0, 6.0, v))
	var cot := lerpf(18.0, 84.0, smoothstep(1.5, 5.6, v))
	var peso := 0.55 if empunha != "" else 1.0              # o braço da arma balança menos
	r[D] = lerpf(4.0, -6.0, c) - perna * amp * peso
	r[D + 3] = cot * (0.75 if empunha != "" else 1.0) - perna * 10.0 * c + 8.0
	r[E] = lerpf(4.0, -4.0, c) + perna * amp
	r[E + 3] = cot + perna * 14.0 * c + 4.0
	r[D + 2] = 10.0 + 14.0 * c; r[E + 2] = 10.0 + 18.0 * c
	_carregar(r)
	return r

## Um pé no instante p do seu ciclo (0 = calcanhar toca o chão à frente).
func _pe(r: PackedFloat32Array, i: int, p: float, ciclo: float, pisa: float, c: float, qual: int) -> void:
	var l := ciclo * pisa
	var centro := lerpf(0.0, -0.06, c)
	r[i] = lerpf(0.0, -0.045, c)
	r[i + 4] = lerpf(7.0, 2.0, c)
	var sai := lerpf(34.0, 52.0, c)
	var toca := lerpf(-16.0, -4.0, c)
	if p < pisa:
		var k := p / pisa
		r[i + 2] = centro + l * (0.5 - k)      # volta na velocidade exata do corpo: sola parada no mundo
		r[i + 3] = toca * (1.0 - smoothstep(0.0, 0.22, k)) + sai * smoothstep(0.55, 1.0, k)
	else:
		var k := (p - pisa) / (1.0 - pisa)
		var m := -l * (1.0 - pisa) / pisa * 0.55
		var k2 := k * k; var k3 := k2 * k
		r[i + 2] = centro + (2 * k3 - 3 * k2 + 1) * -l * 0.5 + (k3 - 2 * k2 + k) * m + (-2 * k3 + 3 * k2) * l * 0.5 + (k3 - k2) * m
		r[i + 1] = sin(PI * pow(k, lerpf(0.9, 0.72, c))) * lerpf(0.09, 0.30, c)
		r[i + 3] = lerpf(sai + 16.0 * c * sin(minf(k * 2.0, 1.0) * PI), toca, smoothstep(0.25, 0.95, k))
		_contato[qual] = 0.0

## Cambalhota sobre o ombro: o corpo vira bola e gira em volta do próprio centro.
func _rolar(p: float) -> PackedFloat32Array:
	var bola := pose({"SOLTO": 1, "QR": [0, 0, 0], "T": [44, 0, 0], "P": [38, 0, 0], "H": [44, 0, 0], "D": [74, 6, 20, 96, 0, 1], "E": [74, 6, 20, 96, 0, 0.8], "PD": [0.0, 0.40, 0.26, 26, 4], "PE": [0.0, 0.40, 0.30, 26, 4], "A": [0, -80, 90]})
	var ini := pose({"SOLTO": 0.6, "Q": [0, -0.24, 0.10], "QR": [24, 0, 0], "T": [34, 0, 0], "P": [24, 0, 0], "H": [22, 0, 0], "D": [86, 6, 0, 40, 0, 1], "E": [92, 6, 0, 40, 0, 0.3], "PD": [0.0, 0.10, -0.10, 40, 4], "PE": [0.0, 0.04, 0.10, 20, 4], "A": [0, -80, 90]})
	var fim := pose({"SOLTO": 0, "Q": [0, -0.30, 0.02], "QR": [18, 0, 0], "T": [22, 0, 0], "P": [14, 0, 0], "H": [-22, 0, 0], "D": [30, 16, 0, 60, 0, 1], "E": [46, 14, 0, 46, 0, 0.3], "PD": [0.04, 0, -0.16, 40, 10], "PE": [0.04, 0, 0.16, 0, 8]})
	var r := misturar(ini, bola, smoothstep(0.0, 0.26, p))
	r = misturar(r, fim, smoothstep(0.70, 1.0, p))
	r[ROLA] = 360.0 * smoothstep(0.04, 0.92, p)
	return r

# ---------------------------------------------------------------- da pose às juntas
static func _r(i: float, g: float, l: float) -> Basis:
	return Basis.from_euler(Vector3(deg_to_rad(-i), deg_to_rad(g), deg_to_rad(-l)))

func _aplicar(r: PackedFloat32Array, delta: float) -> void:
	var corpo: Node3D = j.quadril.get_parent()
	# Inclina para dentro da curva, como quem corre.
	var g := corpo.global_rotation.y if corpo.is_inside_tree() else 0.0
	var quer := clampf(angle_difference(_rumo, g) / maxf(delta, 0.001) * _vel * 0.32, -13.0, 13.0) if _estado == "livre" else 0.0
	_rumo = g
	_curva = lerpf(_curva, quer, 1.0 - exp(-8.0 * delta))
	var solto := r[SOLTO]
	var piao := Basis(Vector3.UP, deg_to_rad(r[PIAO]))
	var bq := piao * _r(r[QR], r[QR + 1], r[QR + 2] - _curva * 0.6)
	var quad := float(med.quadril)
	var pq := piao * Vector3(r[Q], 0, -r[Q + 2]) + Vector3.UP * (quad + r[Q + 1] + _mola * (1.0 - solto))
	var tr := Transform3D(bq, pq)
	if absf(r[ROLA]) > 0.01:
		# Gira em volta do meio da "bola"; _assentar encosta o resultado no chão.
		var meio := Vector3(0, float(med.quadril) * 0.14, -float(med.quadril) * 0.17)
		tr = Transform3D(Basis.IDENTITY, Vector3(0, pq.y + meio.y, meio.z)) * Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-r[ROLA])), Vector3.ZERO) * Transform3D(Basis.IDENTITY, -meio) * Transform3D(bq, Vector3.ZERO)
	# Pés: alvo em volta do chão, ou preso ao quadril quando solto.
	var repouso := Transform3D(Basis.IDENTITY, Vector3(0, quad, 0)).affine_inverse()
	var tornozelos: Array[Transform3D] = []
	var ancas: Array[Vector3] = []
	var perna := float(med.coxa) + float(med.canela)
	var baixa := 0.0
	for i in 2:
		var o := PD if i == 0 else PE
		var s := 1.0 if i == 0 else -1.0
		var guina := Basis(Vector3.UP, deg_to_rad(-r[o + 4] * s))
		var bp := guina * Basis(Vector3.RIGHT, deg_to_rad(-r[o + 3]))
		var sola := Vector3(s * (float(med.anca) + r[o]), r[o + 1], -r[o + 2])
		var eixo := -float(med.ponta) * 0.86 if r[o + 3] > 0.0 else float(med.calcanhar)
		var torn := sola + guina * Vector3(0, 0, eixo) + bp * Vector3(0, med.altura, -eixo)
		var preso := Transform3D(piao * bp, piao * torn)
		_ladeira[i] = lerpf(_ladeira[i], _desnivel(corpo, preso.origin) * (1.0 - solto), 1.0 - exp(-18.0 * delta))
		preso.origin.y += _ladeira[i]
		var t := preso
		if solto > 0.0: t = preso.interpolate_with(tr * repouso * Transform3D(bp, torn), solto)
		tornozelos.append(t)
		var anca := tr * Vector3(s * float(med.anca), float(med.anca_y), float(med.anca_z))
		ancas.append(anca)
		var plano := Vector2(t.origin.x - anca.x, t.origin.z - anca.z).length()
		var alcance := perna * 0.995
		if plano < alcance: baixa = maxf(baixa, (anca.y - t.origin.y - sqrt(alcance * alcance - plano * plano)) * float(_contato[i]) * (1.0 - solto))
	# Se a perna não alcança o chão, quem desce é o quadril.
	_desce = lerpf(_desce, clampf(baixa, 0.0, 0.3), 1.0 - exp(-24.0 * delta))
	tr.origin.y -= _desce
	j.quadril.transform = tr
	j.tronco.basis = _r(r[T], r[T + 1], r[T + 2] - _curva * 0.4)
	j.peito.basis = _r(r[P], r[P + 1], r[P + 2])
	j.cabeca.basis = _r(r[H], r[H + 1], r[H + 2] + _curva * 0.7)
	for i in 2:
		var l := "d" if i == 0 else "e"
		_perna(l, tr.basis, ancas[i] - Vector3.UP * _desce, tornozelos[i])
		var o := D if i == 0 else E
		var s := 1.0 if i == 0 else -1.0
		j["braco_" + l].basis = Basis(Vector3.RIGHT, deg_to_rad(r[o])) * Basis(Vector3.BACK, deg_to_rad(r[o + 1] * s)) * Basis(Vector3.UP, deg_to_rad(r[o + 2] * s))
		j["ante_" + l].basis = Basis(Vector3.RIGHT, deg_to_rad(r[o + 3]))
		j["mao_" + l].basis = Basis(Vector3.RIGHT, deg_to_rad(r[o + 4]))
		if j.has("dedos_" + l): j["dedos_" + l].basis = Basis(Vector3.BACK, deg_to_rad(-88.0 * r[o + 5] * s))
	punho_d.basis = Basis(Vector3.UP, deg_to_rad(r[A + 1])) * Basis(Vector3.RIGHT, deg_to_rad(r[A] - 90.0)) * Basis(Vector3.UP, deg_to_rad(r[A + 2]))
	if r[DUAS] > 0.01: _mao_na_arma(r[DUAS])
	if solto > 0.0 and (absf(r[ROLA]) > 0.01 or _estado in ["rolar", "caido"]): _assentar(solto)

## Corpo solto no chão (cambalhota, queda): mede o ponto mais baixo e o encosta no piso.
func _assentar(k: float) -> void:
	var baixo := 9.0
	var gordo: float = med.get("gordo", 0.0)     # o ferreiro é mais largo que os moradores
	for q: Array in [["cabeca", 0.17, med.cranio], ["peito", 0.10, 0.17 + gordo], ["tronco", 0.0, 0.16 + gordo], ["quadril", 0.0, 0.16 + gordo], ["ante_d", 0.0, 0.07], ["ante_e", 0.0, 0.07], ["mao_d", -0.10, 0.07], ["mao_e", -0.10, 0.07], ["canela_d", 0.0, 0.09], ["canela_e", 0.0, 0.09]]:
		baixo = minf(baixo, (_no_corpo(j[q[0]]) * Vector3(0, q[1], 0)).y - float(q[2]))
	for l: String in ["pe_d", "pe_e"]:
		var t := _no_corpo(j[l])
		for z: float in [-float(med.ponta), float(med.calcanhar)]: baixo = minf(baixo, (t * Vector3(0, -float(med.altura), z)).y)
	j.quadril.position.y -= (baixo - gordo * 0.06) * k
	# De cabeça para baixo a ponta da bandana dobra em vez de furar o chão.
	if pontas:
		var cab := _no_corpo(j.cabeca).basis.orthonormalized()
		pontas.dobra = maxf(smoothstep(0.3, -0.4, cab.y.y), smoothstep(0.0, 0.5, -cab.z.y)) * k
		pontas.pousar()
	if _estado == "rolar" and absf(_pose[ROLA]) > 0.01 and _pose[ROLA] < 359.9:
		# Na cambalhota a arma viaja deitada de lado, a cabeça um pouco para cima: não crava no chão.
		var mao := _no_corpo(j.mao_d).basis.orthonormalized()
		var y := Vector3(0.93, 0.37, 0.0)
		var quer := mao.inverse() * Basis(y.cross(Vector3.BACK), y, Vector3.BACK).orthonormalized()
		var m := smoothstep(0.0, 25.0, _pose[ROLA]) * (1.0 - smoothstep(335.0, 360.0, _pose[ROLA]))
		punho_d.basis = punho_d.basis.orthonormalized().slerp(quer, m)

func _desnivel(corpo: Node3D, p: Vector3) -> float:
	if not chao.is_valid(): return 0.0
	var o := corpo.global_position
	var base: float = chao.call(o.x, o.z)
	if absf(base - o.y) > 0.12: return 0.0     # está em cima de uma construção, não do terreno
	var w := corpo.global_transform * p
	return clampf(float(chao.call(w.x, w.z)) - base, -0.28, 0.28)

## IK de dois ossos com o joelho sempre para a frente.
func _perna(l: String, bq: Basis, anca: Vector3, torn: Transform3D) -> void:
	var frente := (-torn.basis.z * Vector3(1, 0, 1) - bq.z * 1.5).normalized()
	if frente.length_squared() < 0.1: frente = -bq.z
	var b := _dois_ossos(anca, torn.origin, float(med.coxa), float(med.canela), frente)
	j["coxa_" + l].basis = bq.inverse() * b[0]
	j["canela_" + l].basis = b[0].inverse() * b[1]
	j["pe_" + l].basis = (b[1].inverse() * torn.basis).orthonormalized()

## Devolve as bases do osso de cima e do de baixo (membro aponta para -Y).
static func _dois_ossos(de: Vector3, ate: Vector3, a: float, b: float, polo: Vector3) -> Array[Basis]:
	var v := ate - de
	var d := clampf(v.length(), absf(a - b) + 0.02, (a + b) * 0.9995)
	var n := v.normalized()
	var lado := (polo - n * polo.dot(n)).normalized()
	var x := (a * a - b * b + d * d) / (2.0 * d)
	var meio := n * x + lado * sqrt(maxf(a * a - x * x, 0.0))
	var bs: Array[Basis] = []
	for seg: Vector3 in [meio, n * d - meio]:
		var y := -seg.normalized()
		var ex := y.cross(-lado).normalized()
		bs.append(Basis(ex, y, ex.cross(y)))
	return bs

func _mao_na_arma(k: float) -> void:
	var peito: Transform3D = _no_corpo(j.peito)
	var arma: Transform3D = _no_corpo(punho_d)
	var alvo := arma * Vector3(0, 0.15, 0)
	var ombro := peito * (j.braco_e.position as Vector3)
	var polo := (peito.basis * Vector3(-0.7, -1.0, 0.1)).normalized()
	var b := _dois_ossos(ombro, alvo, float(med.braco), float(med.ante) + float(med.mao), polo)
	var bi := peito.basis.inverse()
	# No braço a dobra é ao contrário da perna: o cotovelo aponta para o polo, atrás.
	var meia := Basis(Vector3.UP, PI)
	j.braco_e.basis = (j.braco_e.basis as Basis).orthonormalized().slerp(bi * b[0] * meia, k)
	j.ante_e.basis = (j.ante_e.basis as Basis).orthonormalized().slerp(meia.inverse() * b[0].inverse() * b[1] * meia, k)

func _no_corpo(n: Node3D) -> Transform3D:
	var t := n.transform
	var p := n.get_parent()
	var corpo: Node = j.quadril.get_parent()
	while p != corpo:
		t = p.transform * t
		p = p.get_parent()
	return t
