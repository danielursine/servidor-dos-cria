class_name Evolucao
## Evolução escondida por uso. Nada disso aparece na tela: o jogador só sente.

const ESCALA := {"forja": 260.0, "lenhador": 160.0, "minerador": 160.0, "lutador": 420.0, "resistencia": 380.0, "magia": 260.0}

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
