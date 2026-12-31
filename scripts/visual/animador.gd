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

## Base de luta: pés abertos, joelhos soltos, guarda alta.
const GUARDA := {"Q": [0, -0.09, 0], "T": [6, -10, 0], "P": [5, -10, 0], "H": [-5, 18, 0], "D": [26, 18, 8, 64, 0, 1], "E": [30, 16, 24, 72, 0, 0.6],
	"PD": [0.08, 0, -0.24, 0, 28], "PE": [0.05, 0, 0.24, 0, 6], "A": [-15, 0, 90]}

## [instante, curva até aqui, pose]. Curvas: "sai" freia no fim, "entra" acelera, "vai" as duas.
## Todo golpe: o quadril arma antes do ombro, o ombro antes da mão; o corpo passa do ponto e volta.
const ACOES := {
	"corte_d": [
		[0.45, "sai", {"Q": [0.03, -0.12, -0.04], "QR": [0, -24, 0], "T": [4, -16, 0], "P": [2, -16, 2], "H": [0, 40, 0], "D": [44, 54, 0, 84, 0, 1], "E": [46, 6, 30, 56, 0, 0.5], "PE": [0.05, 0, 0.18, -4, 6], "PD": [0.09, 0, -0.32, 0, 34], "A": [-12, 0, 40]}],
		[1.0, "sai", {"Q": [0.05, -0.15, -0.12], "QR": [-2, -32, 0], "T": [0, -26, -4], "P": [-4, -34, 6], "H": [2, 70, 0], "D": [64, 88, -10, 86, 0, 1], "E": [62, -6, 30, 40, 0, 0.5], "PE": [0.05, 0, 0.18, -12, 6], "PD": [0.09, 0, -0.36, 0, 36], "A": [-6, 0, 10]}],
		[2.0, "entra", {"Q": [-0.04, -0.17, 0.17], "QR": [9, 24, 0], "T": [12, 26, 0], "P": [10, 34, -4], "H": [-10, -62, 0], "D": [82, -26, 0, 10, 0, 1], "E": [-38, 30, 0, 44, 0, 0.5], "PE": [0.04, 0, 0.46, 0, 4], "PD": [0.06, 0, -0.32, 38, 28], "A": [-60, 0, 10]}],
		[2.4, "sai", {"Q": [-0.05, -0.18, 0.17], "QR": [10, 32, 0], "T": [12, 34, 0], "P": [12, 42, -4], "H": [-10, -74, 0], "D": [70, -52, 10, 46, 0, 1], "E": [-46, 32, 0, 48, 0, 0.5], "PE": [0.04, 0, 0.46, 0, 4], "PD": [0.06, 0, -0.32, 46, 28], "A": [-48, 0, 10]}],
		[3.0, "vai", {}]],
	"corte_e": [
		[1.0, "sai", {"Q": [-0.05, -0.15, -0.02], "QR": [4, 26, 0], "T": [6, 30, 4], "P": [4, 40, -6], "H": [-4, -70, 0], "D": [74, -52, 20, 92, 0, 1], "E": [-34, 32, 0, 52, 0, 0.5], "PE": [0.05, 0, 0.26, 0, 6], "PD": [0.08, 0, -0.30, 14, 30], "A": [-10, 0, 10]}],
		[2.0, "entra", {"Q": [0.05, -0.17, 0.15], "QR": [8, -20, 0], "T": [10, -24, 0], "P": [6, -30, 4], "H": [-8, 50, 0], "D": [80, 66, 0, 8, 0, 1], "E": [54, 2, 24, 56, 0, 0.5], "PE": [0.05, 0, 0.42, 0, 2], "PD": [0.08, 0, -0.32, 34, 30], "A": [-60, 0, 10]}],
		[2.4, "sai", {"Q": [0.06, -0.17, 0.13], "QR": [6, -28, 0], "T": [8, -32, 0], "P": [4, -40, 4], "H": [-4, 64, 0], "D": [68, 94, -10, 32, 0, 1], "E": [60, 0, 24, 60, 0, 0.5], "PE": [0.05, 0, 0.42, 0, 2], "PD": [0.08, 0, -0.32, 38, 30], "A": [-44, 0, 10]}],
		[3.0, "vai", {}]],
	"vertical": [
		[0.4, "sai", {"Q": [0, -0.18, -0.06], "QR": [8, -10, 0], "T": [12, -10, 0], "P": [10, -10, 0], "H": [-10, 20, 0], "D": [40, 14, 0, 70, 0, 1], "E": [56, -4, 0, 70, 0, 1], "DUAS": 1, "PE": [0.05, 0, 0.20, 0, 6], "PD": [0.08, 0, -0.30, 0, 30], "A": [-15, 0, 90]}],
		[1.0, "sai", {"Q": [0, 0.02, -0.13], "QR": [-10, -8, 0], "T": [-14, -10, 0], "P": [-16, -10, 0], "H": [20, 18, 0], "D": [156, 6, 0, 78, 0, 1], "E": [148, -8, 0, 84, 0, 1], "DUAS": 1, "PE": [0.05, 0.10, 0.20, -20, 6], "PD": [0.08, 0, -0.26, 10, 30], "A": [-10, 0, 90]}],
		[1.95, "vai", {"Q": [0, -0.26, 0.20], "QR": [22, 6, 0], "T": [26, 6, 0], "P": [22, 6, 0], "H": [-36, -10, 0], "D": [68, -8, 0, 8, 0, 1], "E": [62, -16, 0, 20, 0, 1], "DUAS": 1, "PE": [0.07, 0, 0.52, 0, 6], "PD": [0.07, 0, -0.36, 46, 26], "A": [-46, 0, 90]}],
		[2.4, "sai", {"Q": [0, -0.33, 0.22], "QR": [24, 6, 0], "T": [31, 6, 0], "P": [25, 6, 0], "H": [-42, -10, 0], "D": [64, -8, 0, 14, 0, 1], "E": [58, -16, 0, 26, 0, 1], "DUAS": 1, "PE": [0.07, 0, 0.52, 0, 6], "PD": [0.07, 0, -0.36, 52, 26], "A": [-36, 0, 90]}],
		[3.0, "vai", {}]],
	"estocada": [
		[1.0, "sai", {"Q": [0, -0.17, -0.17], "QR": [0, -32, 0], "T": [4, -24, 0], "P": [2, -24, 0], "H": [-4, 74, 0], "D": [-46, 22, 0, 112, 0, 1], "E": [82, 2, 0, 16, 0, 0.4], "PE": [0.05, 0, 0.14, -10, 4], "PD": [0.08, 0, -0.38, 0, 38], "A": [-66, 0, 90]}],
		[1.7, "entra", {"Q": [0, -0.24, 0.31], "QR": [10, 26, 0], "T": [13, 22, 0], "P": [10, 26, 0], "H": [-16, -68, 0], "D": [100, -8, 0, 2, 0, 1], "E": [-62, 26, 0, 20, 0, 0.4], "PE": [0.06, 0, 0.62, 0, 4], "PD": [0.07, 0, -0.36, 52, 28], "A": [-88, 0, 90]}],
		[2.25, "sai", {"Q": [0, -0.25, 0.32], "QR": [11, 28, 0], "T": [14, 24, 0], "P": [11, 28, 0], "H": [-17, -72, 0], "D": [96, -8, 0, 8, 0, 1], "E": [-64, 26, 0, 24, 0, 0.4], "PE": [0.06, 0, 0.62, 0, 4], "PD": [0.07, 0, -0.36, 54, 28], "A": [-88, 0, 90]}],
		[3.0, "vai", {}]],
	"giro": [
		[1.0, "sai", {"Q": [0, -0.22, -0.04], "QR": [6, -26, 0], "T": [10, -32, 0], "P": [6, -36, 0], "H": [-4, 74, 0], "D": [62, 88, 0, 54, 0, 1], "E": [58, -14, 30, 62, 0, 0.5], "PE": [0.08, 0, 0.26, 0, 4], "PD": [0.10, 0, -0.32, 0, 34], "PIAO": -26, "A": [-36, 0, 10]}],
		[2.0, "vai", {"Q": [0, -0.15, 0.04], "QR": [6, 0, 0], "T": [6, 10, 0], "P": [4, 14, 0], "H": [-4, -14, 0], "D": [84, 78, 0, 4, 0, 1], "E": [46, 74, 0, 18, 0, 0.5], "PIAO": 332, "PD": [0.10, 0.03, -0.20, 24, 12], "PE": [0.10, 0, 0.18, 14, 12], "A": [-66, 0, 10]}],
		[2.4, "sai", {"Q": [0, -0.20, 0.06], "QR": [6, 16, 0], "T": [10, 24, 0], "P": [8, 28, 0], "H": [-6, -52, 0], "D": [76, -28, 0, 34, 0, 1], "E": [-30, 46, 0, 36, 0, 0.5], "PIAO": 360, "PE": [0.08, 0, 0.36, 0, 4], "PD": [0.09, 0, -0.30, 30, 30], "A": [-54, 0, 10]}],
		[3.0, "vai", {"PIAO": 360}]],
	# Duas voltas: só para quem solta a carga no instante certo.
	"redemoinho": [
		[1.0, "sai", {"Q": [0, -0.26, -0.04], "QR": [8, -30, 0], "T": [12, -34, 0], "P": [8, -38, 0], "H": [-6, 80, 0], "D": [60, 92, 0, 50, 0, 1], "E": [60, -14, 30, 62, 0, 0.5], "PIAO": -30, "A": [-36, 0, 10]}],
		[2.0, "vai", {"Q": [0, -0.10, 0.04], "QR": [8, 0, 0], "T": [4, 10, 0], "P": [2, 12, 0], "H": [-4, -14, 0], "D": [86, 82, 0, 2, 0, 1], "E": [60, 84, 0, 10, 0, 0.5], "PIAO": 694, "PD": [0.08, 0.05, -0.16, 34, 10], "PE": [0.08, 0.01, 0.14, 26, 10], "A": [-70, 0, 10]}],
		[2.4, "sai", {"Q": [0, -0.28, 0.08], "QR": [10, 18, 0], "T": [16, 26, 0], "P": [12, 30, 0], "H": [-12, -58, 0], "D": [74, -30, 0, 30, 0, 1], "E": [-40, 50, 0, 30, 0, 0.5], "PIAO": 720, "PE": [0.09, 0, 0.42, 0, 4], "PD": [0.10, 0, -0.36, 36, 30], "A": [-54, 0, 10]}],
		[3.0, "vai", {"PIAO": 720}]],
	# De baixo para cima, terminando na ponta dos pés: levanta o bicho.
	"ascendente": [
		[1.0, "sai", {"Q": [0.05, -0.32, -0.06], "QR": [20, -30, 0], "T": [22, -28, 6], "P": [12, -30, 8], "H": [-26, 70, 0], "D": [-6, 34, 0, 20, 0, 1], "E": [56, 0, 26, 60, 0, 0.5], "PE": [0.07, 0, 0.30, 0, 6], "PD": [0.10, 0, -0.32, 20, 34], "A": [-56, 0, 40]}],
		[2.0, "entra", {"Q": [-0.02, 0.05, 0.14], "QR": [-8, 22, 0], "T": [-12, 22, -4], "P": [-14, 26, -6], "H": [18, -48, 0], "D": [150, 4, 0, 10, 0, 1], "E": [-30, 40, 0, 34, 0, 0.4], "PE": [0.05, 0, 0.30, 22, 4], "PD": [0.06, 0.02, -0.18, 52, 20], "A": [-64, 0, 20]}],
		[2.4, "sai", {"Q": [-0.02, 0.03, 0.12], "QR": [-9, 26, 0], "T": [-14, 26, -4], "P": [-16, 30, -6], "H": [20, -54, 0], "D": [166, -14, 0, 30, 0, 1], "E": [-34, 44, 0, 36, 0, 0.4], "PE": [0.05, 0, 0.30, 16, 4], "PD": [0.06, 0, -0.18, 46, 20], "A": [-50, 0, 20]}],
		[3.0, "vai", {}]],
	# Ataque saindo do desvio: corpo baixo e esticado, a lâmina atravessa.
	"investida": [
		[1.0, "sai", {"Q": [0.02, -0.30, 0.02], "QR": [30, -26, 0], "T": [18, -26, 0], "P": [8, -30, 0], "H": [-44, 62, 0], "D": [20, 82, 0, 62, 0, 1], "E": [84, -4, 20, 40, 0, 0.6], "PE": [0.05, 0, 0.36, 0, 6], "PD": [0.07, 0, -0.36, 40, 26], "A": [-40, 0, 10]}],
		[2.0, "entra", {"Q": [-0.02, -0.30, 0.24], "QR": [30, 26, 0], "T": [12, 28, 0], "P": [6, 32, 0], "H": [-42, -66, 0], "D": [84, -30, 0, 2, 0, 1], "E": [-70, 34, 0, 14, 0, 0.4], "PE": [0.05, 0, 0.66, 0, 2], "PD": [0.05, 0.03, -0.52, 66, 18], "A": [-70, 0, 10]}],
		[2.5, "sai", {"Q": [-0.03, -0.32, 0.18], "QR": [22, 36, 0], "T": [14, 36, 0], "P": [10, 40, 0], "H": [-36, -80, 0], "D": [66, -58, 0, 40, 0, 1], "E": [-60, 38, 0, 24, 0, 0.4], "PE": [0.06, 0, 0.56, 0, 2], "PD": [0.06, 0, -0.44, 56, 22], "A": [-46, 0, 10]}],
		[3.0, "vai", {}]],
	# Resposta ao aparo: gira por dentro da guarda e rasga de volta.
	"contra": [
		[1.0, "sai", {"Q": [0, -0.16, -0.05], "QR": [2, 30, 0], "T": [4, 26, 0], "P": [0, 30, 0], "H": [0, -60, 0], "D": [110, -30, 20, 104, 0, 1], "E": [60, 10, 20, 90, 0, 0.8], "PIAO": 40, "A": [-10, 0, 10]}],
		[2.0, "vai", {"Q": [0.04, -0.20, 0.16], "QR": [10, -30, 0], "T": [16, -30, 0], "P": [12, -34, 4], "H": [-14, 66, 0], "D": [74, 84, 0, 2, 0, 1], "E": [70, -10, 0, 30, 0, 0.5], "PIAO": -344, "PE": [0.07, 0, 0.50, 0, 4], "PD": [0.09, 0, -0.38, 44, 30], "A": [-64, 0, 10]}],
		[2.5, "sai", {"Q": [0.05, -0.26, 0.22], "QR": [14, -36, 0], "T": [18, -36, 0], "P": [12, -42, 4], "H": [-14, 80, 0], "D": [60, 108, 0, 24, 0, 1], "E": [74, -12, 0, 36, 0, 0.5], "PIAO": -360, "PE": [0.07, 0, 0.50, 0, 4], "PD": [0.09, 0, -0.38, 48, 30], "A": [-50, 0, 10]}],
		[3.0, "vai", {"PIAO": -360}]],
	# No ar: arma lá em cima com as costas em arco, desce dobrando a cintura.
	"aereo": [
		[1.0, "sai", {"SOLTO": 1, "Q": [0, 0.04, 0], "QR": [-20, -8, 0], "T": [-18, -8, 0], "P": [-18, -10, 0], "H": [22, 14, 0], "D": [168, 8, 0, 70, 0, 1], "E": [160, -8, 0, 76, 0, 1], "DUAS": 1, "PD": [0.04, 0.30, -0.36, 60, 8], "PE": [0.04, 0.40, 0.06, 40, 8], "A": [-10, 0, 90]}],
		[2.0, "entra", {"SOLTO": 1, "Q": [0, 0, 0], "QR": [34, 0, 0], "T": [26, 0, 0], "P": [18, 0, 0], "H": [-44, 0, 0], "D": [74, -8, 0, 6, 0, 1], "E": [68, -14, 0, 18, 0, 1], "DUAS": 1, "PD": [0.05, 0.22, -0.30, 50, 8], "PE": [0.05, 0.18, 0.26, 10, 8], "A": [-62, 0, 90]}],
		[3.0, "vai", {"SOLTO": 1, "Q": [0, 0, 0], "QR": [30, 0, 0], "T": [26, 0, 0], "P": [18, 0, 0], "H": [-42, 0, 0], "D": [70, -8, 0, 8, 0, 1], "E": [64, -14, 0, 20, 0, 1], "DUAS": 1, "PD": [0.05, 0.14, -0.24, 40, 8], "PE": [0.05, 0.10, 0.28, 0, 8], "A": [-60, 0, 90]}]],
	# Forte no ar: uma volta inteira antes de despencar.
	"mergulho": [
		[1.0, "vai", {"SOLTO": 1, "Q": [0, 0.04, 0], "QR": [-10, 0, 0], "T": [20, 0, 0], "P": [16, 0, 0], "H": [20, 0, 0], "D": [150, 8, 0, 60, 0, 1], "E": [142, -8, 0, 70, 0, 1], "DUAS": 1, "PD": [0.02, 0.40, 0.10, 30, 8], "PE": [0.02, 0.42, 0.16, 30, 8], "ROLA": 340, "A": [-10, 0, 90]}],
		[2.0, "entra", {"SOLTO": 1, "Q": [0, 0, 0], "QR": [36, 0, 0], "T": [28, 0, 0], "P": [20, 0, 0], "H": [-46, 0, 0], "D": [80, -8, 0, 4, 0, 1], "E": [74, -14, 0, 14, 0, 1], "DUAS": 1, "PD": [0.05, 0.36, -0.40, 64, 8], "PE": [0.05, 0.30, 0.10, 40, 8], "ROLA": 360, "A": [-60, 0, 90]}],
		[3.0, "vai", {"SOLTO": 1, "Q": [0, 0, 0], "QR": [34, 0, 0], "T": [28, 0, 0], "P": [20, 0, 0], "H": [-46, 0, 0], "D": [78, -8, 0, 4, 0, 1], "E": [72, -14, 0, 14, 0, 1], "DUAS": 1, "PD": [0.05, 0.24, -0.34, 56, 8], "PE": [0.05, 0.18, 0.24, 20, 8], "ROLA": 360, "A": [-60, 0, 90]}]],
	# Chegada do golpe aéreo: afunda no joelho, segura o peso e levanta.
	"cravar": [
		[1.1, "sai", {"Q": [0, -0.38, 0.13], "QR": [30, 4, 0], "T": [30, 4, 0], "P": [20, 4, 0], "H": [-46, -6, 0], "D": [62, -8, 0, 12, 0, 1], "E": [58, -14, 0, 24, 0, 1], "DUAS": 1, "PE": [0.09, 0, 0.44, 0, 10], "PD": [0.08, 0, -0.34, 58, 20], "A": [-40, 0, 90]}],
		[1.6, "vai", {"Q": [0, -0.35, 0.13], "QR": [27, 4, 0], "T": [28, 4, 0], "P": [18, 4, 0], "H": [-40, -6, 0], "D": [62, -8, 0, 14, 0, 1], "E": [58, -14, 0, 26, 0, 1], "DUAS": 1, "PE": [0.09, 0, 0.44, 0, 10], "PD": [0.08, 0, -0.34, 56, 20], "A": [-38, 0, 90]}],
		[3.0, "vai", {}]],
	"disparo": [
		[1.0, "sai", {"QR": [0, 30, 0], "T": [0, 20, 0], "P": [-2, 24, 0], "H": [0, -66, 0], "D": [88, 74, 0, 2, 0, 1], "E": [84, 56, 0, 132, 0, 1], "A": [0, 0, 90]}],
		[1.4, "sai", {"QR": [0, 30, 0], "T": [0, 20, 0], "P": [-2, 28, 0], "H": [0, -68, 0], "D": [86, 76, 0, 4, 0, 1], "E": [80, 88, 0, 96, 0, 0.2], "A": [0, 0, 90]}],
		[3.0, "vai", {}]],
	# Besta: mira de frente com as duas mãos, coice, abaixa, a esquerda arma a corda e volta.
	"besta": [
		[1.0, "sai", {"Q": [0, -0.05, 0], "QR": [0, 22, 0], "T": [4, 14, 0], "P": [4, 14, 0], "H": [-2, -46, 0], "D": [66, 4, 0, 52, 0, 1], "E": [74, -16, 26, 26, 0, 0.8], "PE": [0.05, 0, 0.20, 0, 6], "PD": [0.06, 0, -0.20, 0, 24], "A": [-112, 0, 90]}],
		[1.35, "sai", {"Q": [0, -0.06, -0.05], "QR": [-3, 24, 0], "T": [-2, 16, 0], "P": [-2, 16, 0], "H": [4, -48, 0], "D": [72, 6, 0, 68, 0, 1], "E": [82, -12, 26, 40, 0, 0.8], "PE": [0.05, 0, 0.20, 0, 6], "PD": [0.06, 0, -0.24, 0, 26], "A": [-98, 0, 90]}],
		[2.05, "vai", {"Q": [0, -0.10, 0], "QR": [4, 14, 0], "T": [12, 8, 0], "P": [10, 6, 0], "H": [18, -16, 0], "D": [40, 4, 0, 56, 0, 1], "E": [58, -20, 30, 44, 0, 1], "PE": [0.06, 0, 0.18, 0, 6], "PD": [0.06, 0, -0.16, 0, 20], "A": [-128, 0, 90]}],
		[2.55, "entra", {"Q": [0, -0.12, 0], "QR": [2, 10, 0], "T": [6, 4, 0], "P": [4, 0, 0], "H": [22, -12, 0], "D": [44, 4, 0, 50, 0, 1], "E": [26, -8, 30, 96, 0, 1], "PE": [0.06, 0, 0.18, 0, 6], "PD": [0.06, 0, -0.16, 0, 20], "A": [-128, 0, 90]}],
		[3.0, "vai", {}]],
	# O estalo destas três acontece em 1.65, que é 0.55 do progresso.
	"coletar": [
		[0.35, "sai", {"Q": [0, -0.13, 0.0], "QR": [6, -10, 0], "T": [10, -10, 0], "P": [8, -10, 0], "H": [-6, 20, 0], "D": [44, 14, 0, 66, 0, 1], "E": [54, -4, 0, 66, 0, 1], "DUAS": 1, "PE": [0.07, 0, 0.26, 0, 6], "PD": [0.08, 0, -0.26, 0, 28], "A": [-15, 0, 90]}],
		[0.95, "sai", {"Q": [0.03, 0.0, -0.09], "QR": [-6, -14, 0], "T": [-10, -14, 0], "P": [-12, -18, 0], "H": [14, 34, 0], "D": [142, 22, 0, 82, 0, 1], "E": [128, -10, 0, 84, 0, 1], "DUAS": 1, "PE": [0.07, 0, 0.26, -10, 6], "PD": [0.08, 0, -0.28, 8, 28], "A": [-12, 0, 90]}],
		[1.65, "entra", {"Q": [-0.02, -0.20, 0.10], "QR": [14, 12, 0], "T": [20, 14, 0], "P": [14, 14, 0], "H": [-18, -26, 0], "D": [76, -10, 0, 12, 0, 1], "E": [70, -16, 0, 22, 0, 1], "DUAS": 1, "PE": [0.07, 0, 0.32, 0, 6], "PD": [0.08, 0, -0.30, 30, 26], "A": [-40, 0, 90]}],
		[1.95, "sai", {"Q": [-0.02, -0.19, 0.06], "QR": [11, 9, 0], "T": [15, 10, 0], "P": [10, 10, 0], "H": [-12, -18, 0], "D": [88, -8, 0, 26, 0, 1], "E": [82, -14, 0, 36, 0, 1], "DUAS": 1, "PE": [0.07, 0, 0.32, 0, 6], "PD": [0.08, 0, -0.30, 24, 26], "A": [-32, 0, 90]}],
		[2.3, "vai", {"Q": [-0.01, -0.18, 0.07], "QR": [12, 10, 0], "T": [17, 10, 0], "P": [11, 10, 0], "H": [-14, -18, 0], "D": [78, -8, 0, 22, 0, 1], "E": [72, -14, 0, 32, 0, 1], "DUAS": 1, "PE": [0.07, 0, 0.32, 0, 6], "PD": [0.08, 0, -0.30, 24, 26], "A": [-36, 0, 90]}],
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
const PASSAGEM := {"golpe": 0.08, "cravar": 0.09, "freio": 0.07, "pouso": 0.04, "aparar": 0.07, "rolar": 0.10, "dano": 0.05, "pular": 0.05, "coletar": 0.10, "lancar": 0.06, "ar": 0.12, "voar": 0.22, "caido": 0.35, "dormir": 0.35, "sentado": 0.3, "relogio": 0.24, "pegar": 0.14,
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
var comp := 0.0                   ## da mão à ponta da arma, em metros
var folga := 0.03                 ## meia largura da cabeça da arma: quanto a ponta para antes do chão
var eixo_rola := Vector3.RIGHT    ## RIGHT = cambalhota para a frente; BACK ou FORWARD = de lado
var peso_pouso := 0.0             ## 0 a 1: quanto a aterrissagem afunda
var vy := 0.0                     ## velocidade vertical (subindo ou caindo)
var chao := Callable()            ## func(x, z) -> float: altura do terreno, para o pé acompanhar a ladeira
var mergulho := 0.0               ## nado: -1 desce de cabeça, 1 sobe
var fase := 0.0                   ## ciclo da passada, 0 a 1
var tempo := 0.0
var passo := -1.0                  ## metros que o clipe andou neste quadro; -1 = quem manda é o jogo
var alerta := 0.0                  ## segundos em guarda depois de lutar ou com bicho perto
var assento := Basis.IDENTITY      ## giro da arma dentro da mão (o arco assenta de outro jeito)
var forte := false                 ## golpe segurado
var ferramenta := ""               ## o que está na mão durante a coleta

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
var _onde := Vector3.INF          ## onde o corpo estava, para sentir a própria aceleração
var _v_ant := Vector3.ZERO
func deslocar(d: Vector3) -> void: if _onde != Vector3.INF: _onde += d
var _inercia := Vector2.ZERO      ## x: à frente, y: de lado; em graus, com mola
var _inercia_v := Vector2.ZERO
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
		"cravar": return quadro("cravar", prog * 3.0)
		"freio":   # calcanhares travam, o corpo senta para trás e volta por cima
			var trava := pose({"Q": [0, -0.20, -0.16], "QR": [-12, -14, 0], "T": [-8, -8, 0], "P": [-4, -10, 0], "H": [8, 28, 0], "D": [-24, 46, 0, 40, 0, 1], "E": [66, 34, 10, 40, 0, 0.2], "PE": [0.06, 0, 0.36, -16, 10], "PD": [0.08, 0, -0.10, 4, 30], "A": [-30, 0, 90]})
			_carregar(trava)
			return misturar(trava, _parado(), smoothstep(0.45, 1.0, prog))
		"pouso":
			var k := peso_pouso
			var fundo := pose({"Q": [0, -0.10 - 0.24 * k, 0.02], "QR": [8 + 16 * k, 0, 0], "T": [12 + 14 * k, 0, 0], "P": [6 + 8 * k, 0, 0], "H": [-16 - 18 * k, 0, 0], "D": [20, 40 + 20 * k, 0, 46, 0, 1], "E": [24, 44 + 22 * k, 0, 40, 0, 0.2], "PD": [0.06, 0, -0.10, 0, 16], "PE": [0.06, 0, 0.12, 0, 14], "A": [-30, 0, 90]})
			_carregar(fundo)
			return misturar(fundo, _parado(), smoothstep(0.30, 1.0, prog))
		"pular":   # agacha antes de sair do chão
			return pose({"Q": [0, -0.20, 0], "QR": [10, 0, 0], "T": [14, 0, 0], "P": [8, 0, 0], "H": [-20, 0, 0], "D": [-38, 14, 0, 40, 0, 1], "E": [-38, 14, 0, 40, 0, 0.5], "PD": [0.03, 0, -0.04, 6, 8], "PE": [0.03, 0, 0.05, 6, 8], "A": [-20, 0, 90]})
		"ar":
			# Sobe esticado com um joelho à frente, recolhe no alto, abre os braços e procura o chão na queda.
			var sobe := pose({"SOLTO": 1, "Q": [0, 0.05, 0], "QR": [4, 0, 0], "T": [-4, 8, 0], "P": [-10, 10, 0], "H": [-4, -16, 0], "D": [30, 40, 0, 50, 0, 1], "E": [146, 20, 0, 30, 0, 0.3], "PD": [0.02, 0.02, -0.26, 58, 6], "PE": [0.02, 0.42, 0.24, 20, 6], "A": [-20, 0, 90]})
			var alto := pose({"SOLTO": 1, "Q": [0, 0.04, 0], "QR": [12, 0, 0], "T": [12, 0, 0], "P": [4, 0, 0], "H": [-10, 0, 0], "D": [44, 62, 0, 50, 0, 1], "E": [70, 64, 0, 40, 0, 0.3], "PD": [0.04, 0.34, -0.14, 44, 8], "PE": [0.04, 0.40, 0.16, 20, 8], "A": [-20, 0, 90]})
			var desce := pose({"SOLTO": 1, "Q": [0, 0, 0], "QR": [6, 0, 0], "T": [10, 0, 0], "P": [2, 0, 0], "H": [10, 0, 0], "D": [50, 88, 0, 34, 0, 1], "E": [54, 92, 0, 30, 0, 0.2], "PD": [0.07, 0.12, -0.08, 18, 10], "PE": [0.07, 0.05, 0.18, 4, 10], "A": [-30, 0, 90]})
			var r := misturar(sobe, alto, smoothstep(6.5, 1.0, vy))
			r = misturar(r, desce, smoothstep(0.5, -7.0, vy))
			_carregar(r)
			return r
		"voar":
			var o := sin(tempo * 3.4)
			return pose({"SOLTO": 1, "Q": [0, 0.04 + o * 0.03, 0], "QR": [34, 0, sin(tempo * 1.7) * 4], "T": [6, 0, 0], "P": [-6, 0, 0], "H": [-30, 0, 0], "D": [20, 74 + o * 6, 0, 14, 0, 1], "E": [20, 74 + o * 6, 0, 14, 0, 0.1],
				"PD": [0.0, 0.05, -0.10 + o * 0.05, 46, 4], "PE": [0.0, 0.12, -0.02 - o * 0.05, 40, 4], "A": [-60, 0, 90]})
		"aparar":
			var f := sin(tempo * 9.0) * 0.6
			return pose({"Q": [0, -0.12, -0.04], "QR": [2, -10, 0], "T": [8, -8, 0], "P": [6, -6 + f, 0], "H": [-6, 22, 0], "D": [64, 4, 26, 84, 0, 1], "E": [62, 0, 18, 88, 0, 0.9],
				"PD": [0.06, 0, -0.24, 10, 28], "PE": [0.04, 0, 0.20, 0, 6], "A": [-34, 62, 90]})
		"dano":
			return pose({"Q": [0, -0.16, -0.18], "QR": [-6, 20, 0], "T": [16, 16, 8], "P": [14, 16, 8], "H": [22, 20, 12], "D": [10, 46, 0, 60, 0, 1], "E": [36, 44, 0, 64, 0, 0.3], "PD": [0.08, 0, -0.42, 10, 28], "PE": [0.05, 0, 0.16, -18, 4], "A": [-10, 0, 90]})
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
		"tocar":      # alaúde: a direita dedilha, a esquerda corre no braço do instrumento
			var r := _parado(); var ded := sin(tempo * 15.7); var bate := sin(tempo * 5.24)
			r[Q + 1] += 0.012 * bate; r[T + 2] = 3.0 * sin(tempo * 1.31); r[P + 1] = 5.0 * sin(tempo * 1.31); r[H] = 10.0 + 3.0 * bate; r[H + 1] = 14.0 + 8.0 * sin(tempo * 0.65)
			for q: Array in [[D, [24 + 2.0 * ded, 24, 58, 84 + 5.0 * ded, 0, 0.45]], [E, [30, 30 + 3.0 * sin(tempo * 1.7), 12, 104 + 6.0 * sin(tempo * 2.6), 0, 0.7]]]:
				for i in q[1].size(): r[q[0] + i] = q[1][i]
			return r
		"implorar":   # encolhido, mãos na frente do rosto
			var tr := sin(tempo * 21.0) * 1.5
			return pose({"Q": [0, -0.15, 0.05], "QR": [6, 0, 0], "T": [16 + tr, 8, 0], "P": [12, 6, 0], "H": [-14, tr * 2.0, 0], "D": [70 + tr, -6, 20, 104, 0, 0.1], "E": [64 - tr, -4, 20, 112, 0, 0.1], "PD": [0.05, 0, -0.10, 6, 12], "PE": [0.05, 0, 0.12, 0, 12]})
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
## 0 = para cima, -90 = à frente, -180 = para baixo, -270 = para trás. `corre` leva a arma para trás do corpo.
func _carregar(r: PackedFloat32Array, corre := 0.0) -> void:
	var ponta := -140.0
	var fora := -10.0
	if empunha == "haste": ponta = -6.0; fora = 0.0
	elif empunha == "arco": ponta = -30.0; fora = 0.0
	else:
		# Quanto mais comprida, mais deitada: a ponta nunca risca o chão.
		var altura := float(med.quadril) + 0.02
		var t := rad_to_deg(acos(clampf((altura - 0.12 - folga) / maxf(comp, 0.05), 0.0, 0.98)))
		ponta = lerpf(-180.0 + maxf(t, 36.0), -180.0 - maxf(t, 48.0), corre)
		fora = lerpf(-10.0, -20.0, corre) - 22.0 * sin(PI * corre)   # no trote passa por fora da coxa
	if empunha == "haste": r[D + 3] = maxf(r[D + 3], 52.0)
	r[A] = ponta + 90.0 - (r[D] + r[D + 3] + r[D + 4])
	r[A + 1] = fora
	r[A + 2] = 90.0

func _passada(delta: float) -> PackedFloat32Array:
	var v := maxf(_vel, 0.3)
	var esc := float(med.quadril) / 0.843
	var ciclo := (0.58 + 0.38 * v) * esc                     # metros por ciclo de dois passos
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
	r[Q + 1] = lerpf(-0.030 + 0.020 * onda, -0.052 - 0.046 * onda, smoothstep(1.5, 3.6, v)) * esc
	var lado := sin((fase + 0.25 - pisa * 0.5) * TAU)       # +1 apoiado na direita
	r[Q] = lado * lerpf(0.034, 0.016, c)
	var perna := cos(fase * TAU)                            # +1 perna direita à frente
	r[QR] = lerpf(2.0, 11.0, c) - 2.5 * onda * c; r[QR + 1] = perna * lerpf(6.0, 13.0, c); r[QR + 2] = -lado * lerpf(4.0, 3.0, c)
	r[T] = lerpf(2.0, 11.0, c) + 3.0 * onda * c; r[T + 1] = -perna * lerpf(6.0, 12.0, c); r[T + 2] = lado * lerpf(3.4, 2.4, c)
	r[P] = lerpf(1.0, 6.0, c); r[P + 1] = -perna * lerpf(6.0, 16.0, c)
	r[H] = -lerpf(3.0, 22.0, c) - 2.0 * onda * c; r[H + 1] = perna * lerpf(6.0, 15.0, c)
	var amp := lerpf(22.0, 56.0, smoothstep(1.0, 6.0, v))
	var cot := lerpf(18.0, 92.0, smoothstep(1.5, 5.6, v))
	var peso := lerpf(0.55, 0.40, c) if empunha != "" else 1.0   # o braço da arma balança menos
	r[D] = lerpf(4.0, -6.0, c) - perna * amp * peso
	r[D + 3] = cot * (lerpf(0.75, 0.30, c) if empunha != "" else 1.0) - perna * 10.0 * c + 8.0
	if empunha in ["martelo", "lamina"]: r[D] -= 18.0 * c; r[D + 1] += 12.0 * c     # correndo, a arma vai atrás do corpo
	r[E] = lerpf(4.0, -4.0, c) + perna * amp
	r[E + 3] = cot + perna * 14.0 * c + 4.0
	r[D + 2] = 10.0 + 14.0 * c; r[E + 2] = 10.0 + 18.0 * c
	_carregar(r, c)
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
		r[i + 1] = sin(PI * pow(k, lerpf(0.9, 0.72, c))) * lerpf(0.11, 0.36, c)
		r[i + 3] = lerpf(sai + 16.0 * c * sin(minf(k * 2.0, 1.0) * PI), toca, smoothstep(0.25, 0.95, k))
		_contato[qual] = 0.0

## Joga o corpo com os braços à frente, vira bola sobre o ombro, sai num joelho e já levanta andando.
func _rolar(p: float) -> PackedFloat32Array:
	var joga := pose({"SOLTO": 0.9, "Q": [0, -0.10, 0.10], "QR": [58, 0, 0], "T": [14, 0, 0], "P": [4, 0, 0], "H": [-22, 0, 0], "D": [128, 10, 0, 24, 0, 1], "E": [138, 6, 0, 18, 0, 0.2], "PD": [0.0, 0.06, -0.34, 66, 4], "PE": [0.0, 0.16, -0.16, 58, 4], "A": [0, -80, 90]})
	var bola := pose({"SOLTO": 1, "T": [46, 0, 0], "P": [38, 0, 0], "H": [46, 0, 0], "D": [74, 6, 20, 96, 0, 1], "E": [74, 6, 20, 96, 0, 0.8], "PD": [0.0, 0.44, 0.24, 26, 4], "PE": [0.0, 0.46, 0.30, 26, 4], "A": [0, -80, 90]})
	var joelho := pose({"SOLTO": 0, "Q": [0, -0.40, 0.06], "QR": [26, 0, 0], "T": [24, 0, 0], "P": [14, 0, 0], "H": [-30, 0, 0], "D": [20, 24, 0, 60, 0, 1], "E": [58, 14, 0, 40, 0, 0.3], "PD": [0.05, 0, -0.26, 58, 10], "PE": [0.05, 0, 0.26, 0, 8]})
	var pe := pose({"Q": [0, -0.12, 0.04], "QR": [14, 0, 0], "T": [12, 0, 0], "P": [6, 0, 0], "H": [-14, 0, 0], "D": [-10, 20, 0, 40, 0, 1], "E": [40, 14, 0, 50, 0, 0.3], "PD": [0.05, 0, -0.26, 40, 10], "PE": [0.05, 0, 0.20, 0, 8]})
	_carregar(joelho); _carregar(pe)
	var r := misturar(joga, bola, smoothstep(0.12, 0.38, p))
	r = misturar(r, joelho, smoothstep(0.58, 0.86, p))
	r = misturar(r, pe, smoothstep(0.82, 1.0, p))
	r[ROLA] = 360.0 * smoothstep(0.06, 0.84, p)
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
	_sentir(corpo, delta)
	var solto := r[SOLTO]
	var piao := Basis(Vector3.UP, deg_to_rad(r[PIAO]))
	var bq := piao * _r(r[QR] + _inercia.x * 0.6, r[QR + 1], r[QR + 2] - _curva * 0.6 + _inercia.y * 0.6)
	var quad := float(med.quadril)
	var pq := piao * Vector3(r[Q], 0, -r[Q + 2]) + Vector3.UP * (quad + r[Q + 1] + _mola * (1.0 - solto))
	var tr := Transform3D(bq, pq)
	if absf(r[ROLA]) > 0.01:
		# Gira em volta do meio da "bola"; _assentar encosta o resultado no chão.
		var meio := Vector3(0, float(med.quadril) * 0.14, -float(med.quadril) * 0.17)
		tr = Transform3D(Basis.IDENTITY, Vector3(0, pq.y + meio.y, meio.z)) * Transform3D(Basis(eixo_rola, deg_to_rad(-r[ROLA])), Vector3.ZERO) * Transform3D(Basis.IDENTITY, -meio) * Transform3D(bq, Vector3.ZERO)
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
	j.tronco.basis = _r(r[T] + _inercia.x * 0.5, r[T + 1], r[T + 2] - _curva * 0.4 + _inercia.y * 0.4)
	j.peito.basis = _r(r[P], r[P + 1], r[P + 2])
	j.cabeca.basis = _r(r[H] - _inercia.x * 0.9, r[H + 1], r[H + 2] + _curva * 0.7 - _inercia.y * 0.7)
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
	if _estado == "rolar" or solto > 0.0 and (_estado in ["caido", "dormir"]): _assentar(solto)
	if comp > 0.0 and (solto < 0.95 or _estado == "rolar") and empunha != "": _erguer_arma()

## O corpo sente a própria aceleração: arranca inclinado à frente, freia sentando, pende na curva.
func _sentir(corpo: Node3D, delta: float) -> void:
	if not corpo.is_inside_tree() or delta <= 0.0: return
	var o := corpo.global_position
	var v := (o - _onde) / delta if _onde != Vector3.INF else Vector3.ZERO
	if v.length() > 25.0: v = Vector3.ZERO
	_onde = o
	var a := corpo.global_basis.inverse() * ((v - _v_ant) / delta)
	_v_ant = v
	var quer := Vector2.ZERO
	if _estado == "livre": quer = Vector2(clampf(-a.z * 0.42, -14.0, 16.0), clampf(a.x * 0.30, -10.0, 10.0))
	_inercia_v += ((quer - _inercia) * 140.0 - _inercia_v * 17.0) * minf(delta, 0.033)
	_inercia = (_inercia + _inercia_v * minf(delta, 0.033)).clamp(Vector2(-14, -10), Vector2(16, 10))

## Se a ponta da arma ia entrar no chão, a mão a deita até encostar.
func _erguer_arma() -> void:
	var t := _no_corpo(punho_d)
	var dir := t.basis.y.normalized()
	var piso := folga + 0.02
	if t.origin.y + dir.y * comp >= piso: return
	var y := clampf((piso - t.origin.y) / comp, -0.98, 0.98)
	var plano := Vector2(dir.x, dir.z)
	plano = (plano.normalized() if plano.length() > 0.05 else Vector2(0, -1)) * sqrt(1.0 - y * y)
	var novo := Vector3(plano.x, y, plano.y)
	var eixo := dir.cross(novo)
	if eixo.length() < 0.001: return
	var b := Basis(eixo.normalized(), dir.angle_to(novo)) * t.basis.orthonormalized()
	punho_d.basis = _no_corpo(punho_d.get_parent()).basis.orthonormalized().inverse() * b

## Corpo solto no chão (cambalhota, queda): mede o ponto mais baixo e o encosta no piso.
func _assentar(k: float) -> void:
	var baixo := 9.0
	var gordo: float = med.get("gordo", 0.0)     # o ferreiro é mais largo que os moradores
	for q: Array in [["cabeca", 0.17, med.cranio], ["peito", 0.10, 0.17 + gordo], ["tronco", 0.0, 0.16 + gordo], ["quadril", 0.0, 0.16 + gordo], ["ante_d", 0.0, 0.07], ["ante_e", 0.0, 0.07], ["mao_d", -0.10, 0.07], ["mao_e", -0.10, 0.07], ["canela_d", 0.0, 0.09], ["canela_e", 0.0, 0.09]]:
		baixo = minf(baixo, (_no_corpo(j[q[0]]) * Vector3(0, q[1], 0)).y - float(q[2]))
	for l: String in ["pe_d", "pe_e"]:
		var t := _no_corpo(j[l])
		for z: float in [-float(med.ponta), float(med.calcanhar)]: baixo = minf(baixo, (t * Vector3(0, -float(med.altura), z)).y)
	var sobra := baixo - gordo * 0.06
	j.quadril.position.y -= sobra if sobra < 0.0 else sobra * k      # nunca enterra; só desce o quanto está solto
	# De cabeça para baixo a ponta da bandana dobra em vez de furar o chão.
	if pontas:
		var cab := _no_corpo(j.cabeca).basis.orthonormalized()
		pontas.dobra = maxf(smoothstep(0.3, -0.4, cab.y.y), smoothstep(0.0, 0.5, -cab.z.y)) * k
		pontas.pousar()
	if _estado == "rolar" and eixo_rola == Vector3.RIGHT and absf(_pose[ROLA]) > 0.01 and _pose[ROLA] < 359.9:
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
