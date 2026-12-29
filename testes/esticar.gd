class_name Esticar
extends Node
## Mede o quanto a pele do ferreiro estica em cada ação, vértice por vértice.
##   godot --headless --fixed-fps 60 res://testes/esticar.tscn

func _ready() -> void:
	var b := ModeloHumano.new()
	add_child(b)
	b.montar({"cabelo": 0, "faixa": "#223566", "roupa": "#4b423e", "pele": "#d8a47c", "cor_cabelo": "#111111"})
	var pl := MedirCorpo.pele(b)
	print("vertices ", pl.v.size(), " arestas ", pl.comp.size())
	for a: Array in lista():
		var pior := medir(b, pl, a)
		print("%-22s +%.1f cm  %.1fx  %s  arestas>6cm: %d  %s" % [a[0] + " " + a[2] + (" %.1f" % a[1] if a[1] > 0.0 else ""), pior[0] * 100.0, pior[1], pior[2], pior[3], pior[4]])
	get_tree().quit()

static func lista() -> Array:
	var l := [["parado", 0.0, ""], ["andar", 1.7, ""], ["andar", 3.6, ""], ["andar", 6.6, ""]]
	for e: String in ["freio", "pular", "ar", "pouso", "rolar", "aparar", "dano", "caido", "derrubado", "coletar", "pegar", "lancar", "relogio", "cravar", "voar"]: l.append([e, 0.0, ""])
	for g: String in ["corte_d", "corte_e", "vertical", "estocada", "giro", "redemoinho", "ascendente", "investida", "contra", "aereo", "mergulho", "disparo"]: l.append(["golpe", 0.0, g])
	return l

static func medir(b: ModeloHumano, pl: Dictionary, a: Array) -> Array:
	var pior: Array = [0.0, 0.0, "", 0, Vector3.ZERO]
	for i in 13:
		for q in 3: b.animar(a[0], a[1], 1 / 60.0, i / 12.0, a[2])
		var e := MedirCorpo.estica(pl)
		if e[0] > pior[0]: pior = e
	return pior
