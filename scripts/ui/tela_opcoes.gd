class_name TelaOpcoes
extends Painel

func _init() -> void:
	titulo = "Opções"
	largura = 860

func atualizar() -> void:
	_barra("Volume", "volume", 0.0, 1.0)
	_barra("Giro da câmera", "sensibilidade", 0.3, 2.5)
	_barra("Nitidez 3D (menos = mais leve)", "escala_3d", 0.5, 1.0)
	_barra("Tamanho dos botões de toque", "tamanho_toque", 0.7, 1.4)
	_barra("Atraso do ritmo na forja (%d ms)" % int(Jogo.opcoes.atraso_ritmo), "atraso_ritmo", -100.0, 200.0, 10.0)
	_liga("Inverter câmera vertical", "inverter_y")
	_escolha("Sombras", "sombras", ["desligadas", "leves", "bonitas"])
	_escolha("Efeitos e grama", "efeitos", ["leve", "média", "alta"])
	_liga("Vibração", "vibrar")
	_liga("Forja em modo leve", "forja_leve")
	botao(esq, "Relatório de falhas", func() -> void:
		var q := TelaQueda.new()
		get_parent().add_child(q), true, Callable(), "diario")
	cabeca(dir, "Controles")
	var l := PackedStringArray()
	for a: String in Acoes.MAPA:
		var n: Array = Acoes.MAPA[a].get("nome", [])
		if n.size() == 3: l.append("%s: %s  /  %s" % [n[2], n[0], n[1]])
	texto(dir, "\n".join(l), 20)

func _barra(t: String, chave: String, a: float, b: float, passo := 0.05) -> void:
	var nome := texto(esq, t, 22)
	var s := HSlider.new()
	s.min_value = a; s.max_value = b; s.step = passo
	s.value = Jogo.opcoes[chave]
	s.custom_minimum_size.y = 44
	s.value_changed.connect(func(v: float) -> void:
		Jogo.opcoes[chave] = v
		if chave == "atraso_ritmo": nome.text = "Atraso do ritmo na forja (%d ms)" % int(v)
		Jogo.gravar_opcoes()
		if is_instance_valid(Jogo.ui): Jogo.ui.toque._arrumar())
	esq.add_child(s)

func _liga(t: String, chave: String) -> void:
	botao(esq, "%s: %s" % [t, "sim" if Jogo.opcoes[chave] else "não"], func() -> void:
		Jogo.opcoes[chave] = not Jogo.opcoes[chave]
		Jogo.gravar_opcoes()
		refazer())

func _escolha(t: String, chave: String, nomes: Array) -> void:
	botao(esq, "%s: %s" % [t, nomes[int(Jogo.opcoes[chave])]], func() -> void:
		Jogo.opcoes[chave] = (int(Jogo.opcoes[chave]) + 1) % nomes.size()
		Jogo.gravar_opcoes()
		refazer())
