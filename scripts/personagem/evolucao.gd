class_name Evolucao
## Evolução escondida por uso. Nada disso aparece na tela: o jogador só sente.

const ESCALA := {"forja": 260.0, "lenhador": 160.0, "minerador": 160.0, "lutador": 420.0, "resistencia": 380.0, "magia": 260.0,
	"corrida": 2600.0, "salto": 110.0, "desvio": 80.0, "aparo": 45.0, "contra": 40.0}

static func praticar(hab: String, quanto := 1.0) -> void:
	Jogo.d.uso[hab] = float(Jogo.d.uso.get(hab, 0.0)) + quanto

## 0 a 1, crescendo cada vez mais devagar.
static func nivel(hab: String) -> float:
	return 1.0 - exp(-float(Jogo.d.uso.get(hab, 0.0)) / ESCALA[hab])

static func mult_dano() -> float:
	return (1.0 + nivel("lutador") * 0.5) * (1.0 + Conquistas.bonus("dano"))

static func reducao_dano() -> float:
	return clampf(nivel("resistencia") * 0.25 + Conquistas.bonus("resistencia"), 0.0, 0.6)

static func vida_max() -> float:
	return 60.0 + floorf(nivel("resistencia") * 4.0) * 10.0

static func folego_max() -> float:
	return 100.0 * (1.0 + Conquistas.bonus("folego"))

static func mana_max() -> float:
	return float(Dados.magia.limites.mana_base) + nivel("magia") * 40.0

# O corpo aprende o que repete. Os números crescem devagar e nunca aparecem na tela.
static func vel_correr() -> float: return (6.6 + nivel("corrida") * 0.7) * (1.0 + Conquistas.bonus("correr"))
static func gasto_correr() -> float: return 9.0 * (1.0 - nivel("corrida") * 0.35)
static func forca_pulo() -> float: return (8.2 + nivel("salto") * 0.9) * (1.0 + Conquistas.bonus("pulo"))
static func controle_ar() -> float: return 16.0 + nivel("salto") * 12.0
static func tempo_rolar() -> float: return 0.56 - nivel("desvio") * 0.09
static func dist_rolar() -> float: return 1.0 + nivel("desvio") * 0.15
static func janela_aparar() -> float: return 0.20 + nivel("aparo") * 0.07 + Conquistas.bonus("janela_aparar")
static func janela_contra() -> float: return 0.95 + nivel("aparo") * 0.35
static func chance_critico() -> float: return 0.06 + nivel("lutador") * 0.08 + nivel("contra") * 0.06
