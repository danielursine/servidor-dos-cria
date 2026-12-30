class_name Nivel
extends RefCounted
## Nível do bicho: o mundo dá o piso, a distância da vila sobe até três. Vida, dano, defesa, ritmo, treino e queda saem daqui.
##   vida   = base × (casca + 0,5 × (nível − 1))       casca 3,4 no bicho de briga, 1 na caça miúda
##   dano   = base × (1 + 0,10 × (nível − 1))
##   defesa = golpe ÷ (1 + 0,04 × (nível − 1))
## Veterano: dois níveis a mais, 2,2 vezes a vida, 1,3 o dano, o dobro da queda. Chefe tem casca própria.

const PISO := {"gaia": 1, "mercurio": 5, "venus": 9}
const PASSO := 24.0
const CASCA := 3.4
const LONGE := 34.0            ## daqui para fora pode aparecer veterano

static func em(mundo: String, dist: float) -> int: return int(PISO.get(mundo, 1)) + clampi(int(dist / PASSO), 0, 3)
static func casca(def: Dictionary) -> float: return float(def.get("casca", 1.0 if def.get("comportamento", "") == "medroso" else CASCA))
static func mult_vida(def: Dictionary, n: int) -> float: return casca(def) + (0.0 if def.get("chefe", false) or def.get("boss", false) else 0.5 * casca(def) / CASCA * (n - 1))
static func mult_dano(n: int) -> float: return 1.0 + 0.10 * (n - 1)
static func defesa(n: int) -> float: return 1.0 / (1.0 + 0.04 * (n - 1))
static func treino(n: int, veterano := false) -> float: return 4.0 * (1.0 + 0.25 * (n - 1)) * (2.5 if veterano else 1.0)
static func brinde(n: int, veterano := false) -> int: return n / 5 + (1 if veterano else 0)
## Pancadas leves que o bicho engole antes de responder por cima delas.
static func paciencia(n: int) -> int: return 3 if n < 6 else 2

static func vestir(def: Dictionary, n: int, veterano := false) -> Dictionary:
	var d := def.duplicate()
	d.vida = roundf(float(def.vida) * mult_vida(def, n) * (2.2 if veterano else 1.0))
	d.dano = roundf(float(def.dano) * mult_dano(n) * (1.3 if veterano else 1.0) * 10.0) / 10.0
	d.aviso = float(def.aviso) * maxf(0.78, 1.0 - 0.02 * (n - 1))
	d.recupera = float(def.recupera) * maxf(0.7, 1.0 - 0.03 * (n - 1))
	if veterano: d.escala = float(def.escala) * 1.16; d.peso = float(def.get("peso", 1.0)) * 1.6
	return d
