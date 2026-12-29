class_name Raridade
## Letra, cor, estrelas e nível de uma peça. A letra vem da qualidade; as estrelas, da média das partes; o nível, da força.

const LETRAS := ["F", "F", "B", "A", "S", "SSR"]
const CORES := {"F": Color("#9a97a2"), "B": Color("#4f8fe6"), "A": Color("#48b98c"), "S": Color("#f4bd48"), "SSR": Color("#b45cff")}
const ORDEM := ["F", "B", "A", "S", "SSR"]

static func letra(q: int) -> String: return LETRAS[clampi(q, 0, 5)]
static func cor(q: int) -> Color: return CORES[letra(q)]

## De 0,5 a 5, em meias estrelas.
static func estrelas(it: Dictionary) -> float:
	var p: Dictionary = it.get("partes", {})
	var s := 0.0
	for k: String in p: s += float(p[k].get("qualidade", it.qualidade))
	var m := s / p.size() if not p.is_empty() else float(it.get("qualidade", 0))
	return clampf(roundf((m * 0.6 + float(it.get("qualidade", 0)) * 0.4) * 2.0) * 0.5, 0.5, 5.0)

static func nivel(it: Dictionary) -> int:
	var a: Dictionary = it.get("atributos", {})
	return maxi(1, roundi(float(a.get("dano", 0.0)) * 0.5 + float(a.get("defesa", 0.0)) * 1.2 + float(a.get("poder", 0.0)) * 0.4))
