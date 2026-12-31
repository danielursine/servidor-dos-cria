class_name Estados
extends RefCounted
## Estados temporários (queimando, dormindo...) de qualquer criatura, inclusive o jogador.

var ativos := {}     ## nome -> {tempo, forca}

func por(nome: String, tempo: float, forca := 1.0) -> void:
	var e: Dictionary = ativos.get(nome, {"tempo": 0.0, "forca": 0.0})
	ativos[nome] = {"tempo": maxf(e.tempo, tempo), "forca": maxf(e.forca, forca)}

func tem(nome: String) -> bool:
	return ativos.has(nome)

func forca(nome: String) -> float:
	return float(ativos[nome].forca) if ativos.has(nome) else 0.0

func tirar(nome: String) -> void:
	ativos.erase(nome)

## Avança o tempo e devolve o dano contínuo deste quadro.
func passar(delta: float) -> float:
	var dano := 0.0
	for n: String in ativos.keys():
		var e: Dictionary = ativos[n]
		if n == "queimar": dano += 2.6 * e.forca * delta
		elif n == "envenenar": dano += 1.7 * e.forca * delta
		e.tempo -= delta
		if e.tempo <= 0.0:
			ativos.erase(n)
	return dano

func lentidao() -> float:
	if tem("teia"): return 0.0
	if tem("pegajoso"): return 0.45
	return (0.72 if tem("enamorado") else 1.0) * (1.0 - clampf(forca("congelar") * 0.45, 0.0, 0.7))

func parado() -> bool:
	return tem("dormir") or tem("atordoar")

## Traduz as naturezas de um golpe em estados. res: natureza -> resistência 0-1.
func aplicar_golpe(nat: Dictionary, res := {}) -> void:
	for n: String in nat:
		var f := float(nat[n]) * (1.0 - clampf(float(res.get(n, 0.0)), 0.0, 0.9)) * Jogo.mare_celeste(n)
		if f < 0.1:
			continue
		match n:
			"fogo":
				tirar("congelar")
				por("queimar", ArmaViva.dura("fogo", f), f)
			"gelo":
				tirar("queimar")
				por("congelar", ArmaViva.dura("gelo", f), f)
			"teia": por("teia", minf(2.6 * f, 3.0))
			"espinho": por("teia", minf(2.4 * f, 2.6)); por("espinho", minf(2.4 * f, 2.6))
			"romance": por("enamorado", minf(4.0 * f, 4.0))      # passo pesado e torto, sem dano
			"cogumelo": por("zonzo", minf(3.6 * f, 3.6))          # comando trocado, cor e som errados
			"veneno": por("envenenar", ArmaViva.dura("veneno", f), f)
			"eletrico":
				if Jogo.rng.randf() < f * 0.4: por("atordoar", ArmaViva.dura("eletrico", f))
			"sono":
				if Jogo.rng.randf() < f * 0.22: por("dormir", ArmaViva.dura("sono", f))
