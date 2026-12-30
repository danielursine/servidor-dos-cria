class_name Hud
extends Control
## A HUD: mapa, hora, corações, frasco à mão, mira e a placa do que dá para fazer.
## Botões, inclusive os do toque, moram em ControlesToque. O que não muda não é redesenhado.

const VIDA_POR_CORACAO := 10.0

var _avisos: VBoxContainer
var _conq: VBoxContainer
var _fila: Array = []
var _conq_t := 0.0
var _dano := 0.0
var _folego_a := 0.0
var _mana_a := 0.0
var _mapa: Minimapa
var _hora: FolhaSolta
var _vida: FolhaSolta
var _barras: FolhaSolta
var _sangue: FolhaSolta
var _alvo: FolhaSolta
var _moldura: FolhaSolta
var _placa: StyleBoxTexture
var _borda := Vector4.ZERO
var mira_em := Vector2.INF       ## onde a mira está na tela; INF = sem mira
var placa_em := Rect2()

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	theme = Tema.pegar()
	_placa = Arte.caixa("placa", 20, 8)
	_moldura = FolhaSolta.nova(self, _pintar_dor)
	_mapa = Minimapa.new()
	add_child(_mapa)
	_hora = FolhaSolta.nova(self, _pintar_hora)
	_vida = FolhaSolta.nova(self, _pintar_vida)
	_sangue = FolhaSolta.nova(self, _pintar_sangue)
	_barras = FolhaSolta.nova(self, _pintar_barras)
	_alvo = FolhaSolta.nova(self, _pintar_alvo)
	_avisos = VBoxContainer.new()
	_avisos.custom_minimum_size.x = 340
	_avisos.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_avisos)
	_conq = VBoxContainer.new()
	_conq.set_anchors_and_offsets_preset(PRESET_CENTER_TOP)
	_conq.grow_horizontal = GROW_DIRECTION_BOTH
	_conq.position.y = 70
	_conq.modulate.a = 0.0
	_conq.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_conq)
	Jogo.aviso.connect(avisar)
	Jogo.conquista.connect(func(c: Dictionary) -> void: _fila.append(["Conquista", c.nome, c.texto + "\n" + Conquistas.descrever(c.efeito)]))
	Jogo.caderno_novo.connect(func(_t: String) -> void: avisar("O diário ganhou uma linha.", Color("#e8c88a")))
	resized.connect(arrumar)
	arrumar()

func arrumar() -> void:
	if not is_node_ready() or _moldura == null: return
	_borda = Arte.seguro(self)
	_mapa.position = Vector2(26 + _borda.x, 12 + _borda.y)
	_avisos.position = Vector2(34 + _borda.x, 232 + _borda.y)
	for f: FolhaSolta in [_hora, _vida, _barras, _alvo, _moldura]: f.queue_redraw()

func _sombra(l: Label) -> Label:
	l.add_theme_color_override("font_outline_color", Color(0.06, 0.04, 0.03, 0.92))
	l.add_theme_constant_override("outline_size", 6)
	l.mouse_filter = MOUSE_FILTER_IGNORE
	return l

func avisar(t: String, cor := Tema.CLARO) -> void:
	if not is_inside_tree(): return
	for f in _avisos.get_children():
		if f.text == t: return
	if _avisos.get_child_count() > 4: _avisos.get_child(0).free()
	var l := _sombra(Tema.rotulo(t, 23, cor))
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 340
	_avisos.add_child(l)
	var dur := 2.4 + t.length() * 0.045
	var tw := l.create_tween()
	l.modulate.a = 0.0
	tw.tween_property(l, "modulate:a", 1.0, 0.15)
	tw.tween_interval(dur)
	tw.tween_property(l, "modulate:a", 0.0, 0.5)
	tw.tween_callback(l.queue_free)

func piscar() -> void: _dano = Ajustes.tela("flash")

## Onde fica o canto dos corações: acima do analógico no toque, junto da borda nos outros.
func base_vida() -> Vector2:
	return Vector2(37 + _borda.x, size.y - _borda.w - (283.0 if Acoes.dispositivo == "toque" else 152.0))

func _process(delta: float) -> void:
	_dano = maxf(0.0, _dano - delta * 2.2)
	var j: Jogador = Jogo.jogador if is_instance_valid(Jogo.jogador) else null
	if j == null: return
	_folego_a = move_toward(_folego_a, 0.0 if j.folego >= Evolucao.folego_max() - 0.5 else 1.0, delta * 3.0)
	var magico: bool = not j.habilidades().is_empty() and Jogo.d.mana < Evolucao.mana_max() - 0.5
	_mana_a = move_toward(_mana_a, 1.0 if magico else 0.0, delta * 3.0)
	if _conq_t > 0.0:
		_conq_t -= delta
		_conq.modulate.a = clampf(minf(_conq_t, 6.0 - _conq_t) * 3.0, 0, 1)
	elif not _fila.is_empty():
		var c: Array = _fila.pop_front()
		for f in _conq.get_children(): f.queue_free()
		for q: Array in [[c[0], 22, Color("#ffd98a"), null], [c[1], 46, Tema.CLARO, Tema.titulo()], [c[2], 24, Tema.CLARO, null]]:
			var l := _sombra(Tema.rotulo(q[0], q[1], q[2], q[3]))
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			_conq.add_child(l)
		_conq_t = 6.0
		Som.tocar("conquista")
	_hora.conferir([int(float(Jogo.d.hora) * 12.0), int(Jogo.d.dia), Jogo.clima()])
	var na_mao := j.frasco()
	_vida.conferir([ceili(float(Jogo.d.vida)), Evolucao.vida_max(), na_mao, int(Jogo.d.consumiveis.get(na_mao, 0)), j.especial(), int(Jogo.d.consumiveis.get(j.especial(), 0)), Acoes.dispositivo])
	_sangue.conferir([Vampiro.ativo(), int(Vampiro.sede() * 40.0), j.vampiro.ao_sol > 0.0, int(j.vampiro.voando * 4.0), Vampiro.forte(), Acoes.dispositivo])
	_barras.conferir([int(j.folego), _folego_a, int(Jogo.d.mana), _mana_a, Acoes.dispositivo])
	_mirar(j)
	_alvo.conferir([Vector2i(mira_em) if mira_em != Vector2.INF else Vector2i.ZERO, _rotulo(j), Acoes.dispositivo, j.progresso_no(), placa_em.position])
	var fraco: bool = Jogo.d.vida < Evolucao.vida_max() * 0.25 and not j.morto
	_moldura.conferir(maxf(_dano * 0.5, (0.16 + 0.10 * Ajustes.tela("flash") * snappedf(sin(Time.get_ticks_msec() * 0.005), 0.1)) if fraco else 0.0))

# ---------------------------------------------------------------- hora, dia, estação e clima
func _pintar_hora(f: FolhaSolta) -> void:
	var d := size.x - 26.0 - _borda.z; var y := 18.0 + _borda.y
	var e := d - 318.0
	_placa.draw(f.get_canvas_item(), Rect2(e + 34, y, d - e - 34, 92))
	var c := Vector2(e + 44, y + 44)
	# O disco gira com o dia: sol em cima ao meio-dia, lua em cima à meia-noite.
	f.draw_set_transform(c, (18.0 - float(Jogo.d.hora)) / 24.0 * TAU)
	Arte.em(f, "mostrador", Vector2.ZERO, 94)
	f.draw_set_transform(Vector2.ZERO)
	Arte.em(f, "losango_p", c + Vector2(0, -44), 20)
	var m := int(float(Jogo.d.hora) * 60.0) / 5 * 5
	Arte.escrever(f, "%02d:%02d" % [m / 60 % 24, m % 60], Vector2(e + 136, y + 23), 37, Color("#ffe2a0"), true, null, 0)
	f.draw_rect(Rect2(e + 98, y + 41, 82, 2), Color(Arte.LATAO, 0.55))
	Arte.escrever(f, "Dia %d" % int(Jogo.d.dia), Vector2(e + 100, y + 54), 21, Arte.CREME, false, null, 0)
	var est := Jogo.estacao()
	Arte.icone(f, est[0], Vector2(e + 108, y + 74), 21)
	Arte.escrever(f, est[1], Vector2(e + 122, y + 74), 20, Color(Arte.CREME, 0.85), false, null, 0)
	f.draw_rect(Rect2(e + 200, y + 16, 2, 56), Color(Arte.LATAO, 0.45))
	var cl := Jogo.clima()
	var ic: String = "noite" if cl[0] == "limpo" and Jogo.de_noite() else cl[0]
	Arte.icone(f, ic, Vector2(e + 258, y + 32), 42)
	Arte.escrever(f, cl[1], Vector2(e + 258, y + 67), 21, Arte.CREME, true, null, 0)

# ---------------------------------------------------------------- vida e frasco
func _pintar_vida(f: FolhaSolta) -> void:
	# Sem coração solto na tela: a vida se lê no brilho do relógio às costas e no relógio aberto.
	var j: Jogador = Jogo.jogador
	var p := centro_frasco()
	Arte.em(f, "losango", p, 116)
	var k := j.frasco()
	var n := int(Jogo.d.consumiveis.get(k, 0))
	if k != "": Arte.icone(f, Arte.de_frasco(k), p + Vector2(-1, -5), 60, Color.WHITE if n > 0 else Color(1, 1, 1, 0.35))
	else: Arte.icone(f, "pocao", p + Vector2(-1, -5), 56, Color(0.30, 0.28, 0.28, 0.55))
	# Régua de frascos: seis casas, e o número certo ao lado.
	var r0 := p + Vector2(-32, 25)
	f.draw_rect(Rect2(r0 - Vector2.ONE * 4, Vector2(62, 14)), Color("#120c0c"))
	f.draw_rect(Rect2(r0 - Vector2.ONE * 2, Vector2(58, 10)), Arte.LATAO.darkened(0.25))
	for i in 6: f.draw_rect(Rect2(r0 + Vector2(i * 9.0, 0), Vector2(8, 6)), Arte.AGUA if i < n else Color("#15121a"))
	Arte.escrever(f, str(n), p + Vector2(37, 27), 27, Arte.AGUA.lightened(0.3), true)
	# Losango pequeno: item especial, quando existe.
	var e := j.especial()
	if e != "":
		var q := centro_especial()
		Arte.em(f, "losango_p", q, 72)
		Arte.icone(f, Arte.de_frasco(e), q, 38)
		var ne := int(Jogo.d.consumiveis.get(e, 0))
		if Alquimia.gasta(e): Arte.escrever(f, str(ne), q + Vector2(22, 17), 22, Arte.AGUA.lightened(0.25), true)
	if Acoes.dispositivo != "toque":
		Arte.escrever(f, Acoes.icone("usar_pocao"), p + Vector2(0, -44), 18, Arte.LATAO)
		if e != "": Arte.escrever(f, Acoes.icone("trocar_magia"), centro_especial() + Vector2(0, -28), 16, Arte.LATAO)

## Gota do colar vampírico, ao lado do frasco: esvazia com a sede, vira brasa no Sol, vira asa no voo.
func _pintar_sangue(f: FolhaSolta) -> void:
	if not Vampiro.ativo() or not is_instance_valid(Jogo.jogador): return
	var j: Jogador = Jogo.jogador
	var c := centro_frasco() + Vector2(0, -92)
	Arte.em(f, "losango_p", c, 76)
	var cheio := 1.0 - Vampiro.sede()
	var gota := func(k: float, corta: float) -> PackedVector2Array:
		var r := PackedVector2Array()
		for i in 21:
			var a := TAU * i / 20.0
			var p := Vector2(sin(a) * 11.0 * (0.5 - 0.5 * cos(a)) * 1.25, -cos(a) * 15.0) * k
			p.y = maxf(p.y, corta)
			r.append(c + p)
		return r
	f.draw_colored_polygon(gota.call(1.22, -99.0), Color("#0e0a10"))
	f.draw_colored_polygon(gota.call(1.0, -99.0), Color("#3a1420"))
	if cheio > 0.04: f.draw_colored_polygon(gota.call(1.0, lerpf(14.0, -15.0, cheio)), Color("#ff8a2a") if j.vampiro.ao_sol > 0.0 else Color("#e8203c") if Vampiro.forte() else Color("#b01c34"))
	f.draw_rect(Rect2(c + Vector2(-5, 2), Vector2(3, 5)), Color(1, 0.8, 0.8, 0.75))
	if j.vampiro.voando > 0.0: f.draw_rect(Rect2(c + Vector2(-26, 32), Vector2(52 * j.vampiro.voando / Vampiro.VOO, 4)), Color("#ff6a7a"))

func centro_frasco() -> Vector2: return _movido("usar_pocao", base_vida() + (Vector2(209, 53) if Acoes.dispositivo == "toque" else Vector2(38, 84)))
func centro_especial() -> Vector2: return centro_frasco() + Vector2(73, -4)

func _movido(nome: String, p: Vector2) -> Vector2:
	var d: Variant = Jogo.opcoes.toque_pos.get(nome, null) if Acoes.dispositivo == "toque" else null
	return (p + d).clamp(Vector2(60, 60), (size - Vector2(140, 60)).max(Vector2(60, 60))) if d is Vector2 else p

func _pintar_barras(f: FolhaSolta) -> void:
	var j: Jogador = Jogo.jogador if is_instance_valid(Jogo.jogador) else null
	if j == null: return
	var b := base_vida() + Vector2(0, -14)
	for q: Array in [[_folego_a, j.folego / Evolucao.folego_max(), Color("#f0b040")], [_mana_a, float(Jogo.d.mana) / Evolucao.mana_max(), Color("#7d9cf4")]]:
		if q[0] <= 0.01: continue
		f.draw_rect(Rect2(b - Vector2.ONE * 2, Vector2(158, 9)), Color(0.10, 0.07, 0.05, 0.85 * q[0]))
		f.draw_rect(Rect2(b - Vector2.ONE * 2, Vector2(158, 9)), Color(Arte.LATAO, 0.9 * q[0]), false, 1.0)
		f.draw_rect(Rect2(b, Vector2(154 * clampf(q[1], 0, 1), 5)), Color(q[2] if q[1] > 0.25 else Color("#e05030"), q[0]))
		b.y -= 13

# ---------------------------------------------------------------- mira e placa
func _rotulo(j: Jogador) -> String:
	return j.interagivel.rotulo() if not j.congelado and is_instance_valid(j.interagivel) else ""

func _tela(p: Vector3) -> Vector2:
	var cam := get_viewport().get_camera_3d()
	if cam == null or cam.is_position_behind(p): return Vector2.INF
	return cam.unproject_position(p)

func _mirar(j: Jogador) -> void:
	mira_em = Vector2.INF
	if j.congelado or j.morto or j.estado in ["relogio", "dormindo"]: placa_em = Rect2(); return
	if is_instance_valid(j.alvo_travado): mira_em = _tela(j.alvo_travado.global_position + Vector3.UP * minf(float(j.alvo_travado.altura) * 0.6, 1.4))
	elif is_instance_valid(j.recurso): mira_em = _tela(j.recurso.ponto_mira())
	elif is_instance_valid(j.alvo_perto): mira_em = _tela(j.alvo_perto.global_position + Vector3.UP * minf(float(j.alvo_perto.altura) * 0.6, 1.4))
	var t := _rotulo(j)
	if t == "": placa_em = Rect2(); return
	var o := mira_em if is_instance_valid(j.recurso) and j.recurso.inter == j.interagivel and mira_em != Vector2.INF else _tela(j.interagivel.global_position + Vector3.UP * 1.25)
	if o == Vector2.INF: o = size * 0.5
	var curto: String = Arte.de_verbo(t)[1]
	var larg := 70.0 + Tema.negrito().get_string_size(curto, HORIZONTAL_ALIGNMENT_LEFT, -1, 29).x + (0.0 if Acoes.dispositivo == "toque" else 34.0)
	var p := o + Vector2(16, 26)
	p = p.clamp(Vector2(250, 120), size - Vector2(larg + (445.0 * float(Jogo.opcoes.tamanho_toque) if Acoes.dispositivo == "toque" else 330.0), 260))
	placa_em = Rect2(p.round(), Vector2(larg, 50))

func _pintar_alvo(f: FolhaSolta) -> void:
	var j: Jogador = Jogo.jogador if is_instance_valid(Jogo.jogador) else null
	if j == null: return
	if j.mirando > 0.05:
		# Mira da corda: quatro cunhas de latão que fecham conforme a tensão.
		var c := mira_em if is_instance_valid(j.alvo_travado) and mira_em != Vector2.INF else size * 0.5
		var puxou := clampf(j.corda.tensao, 0.0, 1.0) if j.corda else 1.0
		var vao := lerpf(44.0, 11.0, puxou)
		for i in 4:
			var d := Vector2.from_angle(i * PI / 2); var n := d.orthogonal()
			var cunha := PackedVector2Array([c + d * vao, c + d * (vao + 17) + n * 5, c + d * (vao + 17) - n * 5])
			f.draw_colored_polygon(PackedVector2Array([c + d * (vao - 4), c + d * (vao + 20) + n * 8.5, c + d * (vao + 20) - n * 8.5]), Color(Arte.NOITE, 0.85 * j.mirando))
			f.draw_colored_polygon(cunha, Color(Color("#fff0b8") if puxou > 0.97 else Arte.LATAO, j.mirando))
		f.draw_rect(Rect2(c - Vector2(2, 2), Vector2(4, 4)), Color(Arte.CREME, j.mirando))
	elif mira_em != Vector2.INF:
		var travado := is_instance_valid(j.alvo_travado)
		Arte.em(f, "mira", mira_em, 46 if travado else 38, Color("#ffd98a") if travado else Color.WHITE)
	if not placa_em.has_area(): return
	var v := Arte.de_verbo(_rotulo(j))
	_placa.draw(f.get_canvas_item(), placa_em)
	var x := placa_em.position.x + 28; var y := placa_em.get_center().y
	if Acoes.dispositivo != "toque":
		Arte.em(f, "botao_q", Vector2(x, y), 38)
		Arte.escrever(f, Acoes.icone("interagir"), Vector2(x, y), 18, Arte.LATAO, true, null, 0)
		x += 34
	Arte.icone(f, v[0], Vector2(x, y), 38)
	Arte.escrever(f, v[1], Vector2(x + 26, y), 29, Arte.CREME, false, null, 0)
	# Quanto falta para o recurso ceder.
	var q := j.progresso_no() if is_instance_valid(j.recurso) and j.recurso.inter == j.interagivel else 0.0
	if q > 0.0:
		var r := Rect2(placa_em.position + Vector2(6, 56), Vector2(placa_em.size.x - 12, 8))
		f.draw_rect(r.grow(2), Color(Arte.NOITE, 0.92))
		f.draw_rect(r.grow(2), Arte.LATAO, false, 1.2)
		f.draw_rect(Rect2(r.position, Vector2(r.size.x * q, r.size.y)), Color("#ffd36a"))

## Borda vermelha: a dor é lida na moldura.
func _pintar_dor(f: FolhaSolta) -> void:
	var a: Variant = f._antes
	if not a is float or a <= 0.0: return
	for i in 7: f.draw_rect(Rect2(Vector2.ONE * i * 9.0, size - Vector2.ONE * i * 18.0), Color(0.75, 0.08, 0.06, a * (1.0 - i / 7.0)), false, 9.0)
