extends Node
## A forja sozinha, sem mundo: roda depressa até dentro de um detector de erro de memória.
## uso: godot --headless res://testes/forja_so.tscn -- voltas=6
var _v := 6

func _ready() -> void:
	for a: String in OS.get_cmdline_user_args(): if a.begins_with("voltas="): _v = int(a.get_slice("=", 1))
	seed(3)
	Jogo.d = Jogo.estado_novo()
	var mats: Array = Dados.materiais.keys().filter(func(m: String) -> bool: return Dados.material(m).tipo != "liquido")
	for m: String in Dados.materiais: Jogo.dar(m, 90, true)
	for v in _v:
		var f: TelaForja = load("res://cenas/tela_forja.tscn").instantiate()
		add_child(f)
		await _seg(0.1)
		for k in 1 + randi() % 4: f._pegar(mats[randi() % mats.size()] if v % 3 == 2 else "minerio_ferro")
		f._soltar_material()
		f._ao_fogo()
		for k in 12:
			f._foco = randf_range(-1, 1)
			f._soprar()
			await _seg(0.05)
		if f.fase == TelaForja.F.FOGO: f._ir(TelaForja.F.BIGORNA)
		for k in 34:
			if f.fase != TelaForja.F.BIGORNA: break
			f._queda = 1.0
			f._cursor = f.sugestao() if k % 5 else f._dentro(Vector2(randf_range(-60, 60), randf_range(-30, 30)))
			f._bater(TelaForja.PESADA if k % 3 == 0 else TelaForja.LEVE)
			await _seg(0.05)
		if f.fase == TelaForja.F.BIGORNA:
			f._ir(TelaForja.F.TEMPERA)
			await _seg(0.2)
			f._escolher_liquido(Dados.forja.liquidos.keys()[randi() % Dados.forja.liquidos.size()])
			f._entrar()
			await _seg(randf_range(0.2, 1.5))
			f._sair_do_liquido()
			await _seg(1.7)
			if f.fase == TelaForja.F.REFINO: f._concluir()
		if f.fase == TelaForja.F.ACABAR:
			f._montar_final()
			await _seg(0.2)
		f.sair()
		f.queue_free()
		await _seg(0.1)
		print("volta ", v)
	print("FIM forja_so")
	get_tree().quit()

func _seg(t: float) -> void: await get_tree().create_timer(t).timeout
