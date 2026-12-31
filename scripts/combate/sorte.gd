class_name Sorte
## Desvio e sorte. Todo golpe de perto ou de longe pode ser evitado sozinho: depende da agilidade de quem
## leva, com pausa entre dois desvios para ninguém ficar intocável. A Sorte (pé de coelho) entra em tudo.

const BONUS := 0.20          ## +20% de desvio e +20% de acerto
const TETO := 0.40           ## o máximo que o jogador chega, com tudo somado
const PAUSA_JOGADOR := 2.4
const PAUSA_BICHO := 1.8

static func tem() -> bool: return Marcenaria.sorte() > 0.0

## Corpo treinado em rolar, roupa leve, colar da sorte e noite de vampiro somam.
static func desvio_do_jogador() -> float:
	var agil := 1.0
	for e: String in ["peito", "pes", "cabeca"]: agil *= float(Jogo.equipado(e).get("atributos", {}).get("agilidade", 1.0))
	return clampf(0.04 + Evolucao.nivel("desvio") * 0.10 + (agil - 1.0) * 0.4 + (BONUS if tem() else 0.0) + (0.05 if Vampiro.forte() else 0.0) + (Duende.SORTE_DESVIO if Duende.ativo() else 0.0), 0.0, TETO)

## Quem ataca com sorte acerta mais; golpe pesado é mais lento, mas varre: o bicho foge menos dele.
static func desvio_do_bicho(def: Dictionary, g: Dictionary) -> float:
	var c := float(def.get("desvio", 0.0))
	if c <= 0.0: return 0.0
	return clampf((c - (BONUS if tem() else 0.0)) * (0.6 if g.get("pesado", false) else 1.0), 0.0, 0.5)

## Chance de cada queda e mais um de brinde.
static func queda(chance: float) -> float: return minf(1.0, chance * (1.3 if tem() else 1.0) * (Duende.SORTE_QUEDA if Duende.ativo() else 1.0))
static func brinde() -> int: return 1 if tem() and Jogo.rng.randf() < 0.25 or Duende.ativo() and Jogo.rng.randf() < Duende.SORTE_BRINDE else 0

## O salto de lado que os dois usam: vulto no lugar de antes, vento e a palavra.
static func mostrar(n: Node3D, alto: float, cor := Color("#cfe4ff")) -> void:
	Efeitos.fantasma(n, cor)
	Efeitos.fala(n, "Desviou", alto, 0.75, cor)
	Som.em("vento", n.global_position, 1.7)
