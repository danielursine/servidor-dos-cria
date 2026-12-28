class_name TelaSecador
extends Painel
## Secador de couro. Qualquer coisa pode ser pendurada; nem tudo vira couro.

const TEMPO := 60.0

func _init() -> void: titulo = "Secador de couro"

func atualizar() -> void:
	for x: Dictionary in Jogo.d.secador.duplicate():
		var ok := float(x.falta) <= 0.0
		botao(esq, "Tirar: %s" % Dados.material(x.para if ok else x.de).nome, func() -> void:
			Jogo.dar(x.para if ok else x.de)
			if ok: Caderno.anotar("forja", "secar_" + str(x.de), "%s no secador = %s." % [Dados.material(x.de).nome, Dados.material(x.para).nome])
			Jogo.d.secador.erase(x)
			refazer())
		texto(dir, "%s: %s" % [Dados.material(x.de).nome, "endureceu" if ok else "quase seco" if float(x.falta) < 20 else "ainda úmido"], 22)
	if Jogo.d.secador.size() >= 3:
		texto(esq, "Os ganchos estão cheios.", 22)
		return
	texto(esq, "Pendurar", 22, Color(Tema.TINTA, 0.65))
	for id: String in Jogo.d.materiais:
		if Dados.material(id).tipo in ["carne", "pele", "planta", "fibra"]:
			botao(esq, "%s ×%d" % [Dados.material(id).nome, Jogo.qtd(id)], func() -> void:
				Jogo.tirar(id)
				Jogo.d.secador.append({"de": id, "para": Dados.material(id).get("seca_em", "carvao" if Dados.material(id).tipo == "planta" else id), "falta": TEMPO})
				Som.tocar("madeira")
				refazer(), true, ficha_material.bind(id))
