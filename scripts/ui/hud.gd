class_name Hud
extends Control
## A HUD: mapa e hora no alto à esquerda, relógio da vida no alto à direita, arco do fôlego, mira e a placa do que dá para fazer.
## Consumível mora na GavetaDeFrascos e a vida do chefe na BarraDeChefe.
## Botões, inclusive os do toque, moram em ControlesToque. O que não muda não é redesenhado.

var _avisos: VBoxContainer
var _conq: VBoxContainer
var _fila: Array = []
var _conq_t := 0.0
var _dano := 0.0
var _fol := 1.0            ## fôlego desenhado, o que acabou de ser gasto, e os clarões de cheio e de vazio
var _gasto := 1.0
var _cheio_t := 0.0
var _vazio_t := 0.0
var _sobe := false
var _mana_a := 0.0
var _mapa: Minimapa
var _hora: FolhaSolta
var _vida: FolhaSolta
var _brilho: FolhaSolta
var _coracao: FolhaSolta
var _luz := 1.0
var _bate := 0.0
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
	_placa = Arte.caixa("r_placa", 20, 8)
	_moldura = FolhaSolta.nova(self, _pintar_dor)
	_mapa = Minimapa.new()
	add_child(_mapa)
	_hora = FolhaSolta.nova(self, _pintar_hora)
	_vida = FolhaSolta.nova(self, _pintar_caixa)
	_brilho = FolhaSolta.nova(self, _pintar_brilho)
	_coracao = FolhaSolta.nova(self, _pintar_coracao)
	for f: FolhaSolta in [_brilho, _coracao]: f.set_anchors_preset(PRESET_TOP_LEFT)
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
	_avisos.position = Vector2(34 + _borda.x, 214 + _borda.y)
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
	if _avisos.get_child_count() > 3: _avisos.get_child(0).free()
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

func _process(delta: float) -> void:
	_dano = maxf(0.0, _dano - delta * 2.2)
	var j: Jogador = Jogo.jogador if is_instance_valid(Jogo.jogador) else null
	if j == null: return
	_andar_folego(j, delta)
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
	_vida.conferir([Acoes.dispositivo])
	_bater_coracao(j, delta)
	_sangue.conferir([Vampiro.ativo(), int(Vampiro.sede() * 40.0), j.vampiro.ao_sol > 0.0, int(j.vampiro.voando * 4.0), Vampiro.forte(), Acoes.dispositivo])
	_barras.conferir([roundi(_fol * 240.0), roundi(_gasto * 240.0), roundi(_cheio_t * 20.0), roundi(_vazio_t * 20.0), int(Time.get_ticks_msec() / 40) if _fol < 0.25 else 0, _sobe, j.estado == "rolar" or Input.is_action_pressed("correr"), int(Jogo.d.mana), _mana_a, Acoes.dispositivo])
	_mirar(j)
	var ini := _inimigo(j)
	_alvo.conferir([ini, Vector2i(_tela(ini.global_position)) if ini else Vector2i.ZERO, int(ini.vida) if ini else 0, Vector2i(mira_em) if mira_em != Vector2.INF else Vector2i.ZERO, _rotulo(j), Acoes.dispositivo, j.progresso_no(), placa_em.position])
	var fraco: bool = Jogo.d.vida < Evolucao.vida_max() * 0.25 and not j.morto
	_moldura.conferir(maxf(_dano * 0.5, (0.16 + 0.10 * Ajustes.tela("flash") * snappedf(sin(Time.get_ticks_msec() * 0.005), 0.1)) if fraco else 0.0))

# ---------------------------------------------------------------- relógio, clima e estação
const ESTACAO_COR := {"primavera": Color("#8fd06a"), "verao": Color("#4fa04a"), "outono": Color("#e0903a"), "inverno": Color("#b8dcec")}

func _pintar_hora(f: FolhaSolta) -> void:
	# Pequeno, junto do mapa e do menu: o disco do dia gira e o que está em cima é a hora.
	var c := Vector2(26 + Minimapa.LADO + 25 + _borda.x, 101 + _borda.y)
	f.draw_set_transform(c, (float(Jogo.d.hora) - 12.0) / 24.0 * TAU)
	Arte.em(f, "r_tempo", Vector2.ZERO, 52)
	f.draw_set_transform(Vector2.ZERO)
	f.draw_colored_polygon(PackedVector2Array([c + Vector2(-6, -31), c + Vector2(6, -31), c + Vector2(0, -21)]), Color(0.05, 0.03, 0.05)); f.draw_colored_polygon(PackedVector2Array([c + Vector2(-3.6, -29.5), c + Vector2(3.6, -29.5), c + Vector2(0, -23)]), Color("#ffe2a0"))
	var cl := Jogo.clima()
	Arte.em(f, "s_" + ("noite" if cl[0] == "limpo" and Jogo.de_noite() else str(cl[0])), c + Vector2(48, -9), 32)
	Arte.peca(f, "r_ramo", Rect2(c + Vector2(28, 4), Vector2(40, 19)), ESTACAO_COR.get(Jogo.estacao()[0], Color.WHITE))
	Arte.escrever(f, "Dia %d" % int(Jogo.d.dia), c + Vector2(4, 39), 18, Arte.CREME)

# ---------------------------------------------------------------- o relógio da vida: o brilho do coração é a vida
const LADO_VIDA := 148.0
func centro_vida() -> Vector2: return Vector2(size.x - 84.0 - _borda.z, 84.0 + _borda.y)

func _pintar_caixa(f: FolhaSolta) -> void:
	Arte.em(f, "r_vida_caixa", centro_vida(), LADO_VIDA)
	if Acoes.dispositivo != "toque": Arte.escrever(f, Acoes.icone("ver_vida"), centro_vida() + Vector2(0, 84), 18, Color("#ffe2a0"))

func _pintar_brilho(f: FolhaSolta) -> void: Arte.em(f, "brilho", f.size * 0.5, f.size.x, Color(1.0, 0.24, 0.18))
func _pintar_coracao(f: FolhaSolta) -> void: Arte.em(f, "r_coracao", f.size * 0.5, f.size.x)

## Redesenhar custa; mudar tamanho e luz de uma folha pronta, não. O coração bate assim a cada quadro.
func _bater_coracao(j: Jogador, delta: float) -> void:
	var q := clampf(float(Jogo.d.vida) / Evolucao.vida_max(), 0.0, 1.0)
	_luz = lerpf(_luz, q, 1.0 - exp(-6.0 * delta))
	var fraco: bool = q < 0.25
	_bate = fposmod(_bate + delta * (0.85 if fraco else 1.0), 1.0) if not j.morto else 0.5
	# Duas pancadas curtas e um descanso, como coração de verdade.
	var b := exp(-pow((_bate - 0.12) * 13.0, 2.0)) + 0.55 * exp(-pow((_bate - 0.34) * 13.0, 2.0))
	var luz := _luz * (1.0 + 0.06 * b) if not fraco else 0.10 + _luz * 0.6 + 0.34 * b
	var c := centro_vida() + Vector2(0, 5)
	for x: Array in [[_brilho, 128.0, 1.0 + 0.10 * b], [_coracao, 62.0, 1.0 + (0.12 if fraco else 0.055) * b]]:
		var f: FolhaSolta = x[0]
		f.size = Vector2.ONE * float(x[1]); f.position = c - f.size * 0.5; f.pivot_offset = f.size * 0.5; f.scale = Vector2.ONE * float(x[2])
	_brilho.modulate.a = clampf(luz * 1.05, 0.0, 1.0)
	_coracao.modulate = Color(0.30, 0.22, 0.27).lerp(Color(1.12, 1.08, 1.05), clampf(luz * 0.95 + 0.05, 0.0, 1.0))

## Gota do colar vampírico, ao lado do frasco: esvazia com a sede, vira brasa no Sol, vira asa no voo.
func _pintar_sangue(f: FolhaSolta) -> void:
	if not Vampiro.ativo() or not is_instance_valid(Jogo.jogador): return
	var j: Jogador = Jogo.jogador
	var c := Vector2(184 + _borda.x, size.y - _borda.w - (330.0 if Acoes.dispositivo == "toque" else 84.0))
	Arte.em(f, "r_disco", c, 58)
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
	if j.vampiro.voando > 0.0: f.draw_rect(Rect2(c + Vector2(-26, 34), Vector2(52 * j.vampiro.voando / Vampiro.VOO, 4)), Color("#ff6a7a"))

# ---------------------------------------------------------------- fôlego: um arco de dez gomos numa canaleta de latão
const VERDE := Color("#58d67c")
const AMBAR := Color("#f2b844")
const BRASA := Color("#ee4f34")

func _andar_folego(j: Jogador, delta: float) -> void:
	var q := clampf(j.folego / Evolucao.folego_max(), 0.0, 1.0)
	_sobe = q > _fol + 0.001
	if q >= 0.999 and _fol < 0.999 and _fol > 0.0: _cheio_t = 1.0
	if q <= 0.01 and _fol > 0.01: _vazio_t = 1.0
	_fol = move_toward(q, _fol, 0.0) if absf(q - _fol) < 0.004 else lerpf(_fol, q, minf(1.0, delta * 18.0))
	if q >= 0.999 and _fol > 0.99: _fol = 1.0
	# O que se gastou fica aceso um instante e escorre atrás.
	_gasto = maxf(_fol, _gasto - delta * (0.55 if _gasto - _fol > 0.02 else 2.0))
	_cheio_t = maxf(0.0, _cheio_t - delta * 1.2)
	_vazio_t = maxf(0.0, _vazio_t - delta * 0.9)

static func cor_folego(q: float) -> Color: return BRASA.lerp(AMBAR, smoothstep(0.16, 0.34, q)).lerp(VERDE, smoothstep(0.42, 0.62, q))

func _pintar_barras(f: FolhaSolta) -> void:
	if not is_instance_valid(Jogo.jogador): return
	var larg := 320.0; var x0 := size.x * 0.5 - larg * 0.5 - 6.0; var y0 := size.y - _borda.w - 66.0
	var em := func(u: float, v: float) -> Vector2: return Vector2(x0 + u * larg, y0 + 25.0 * (1.0 - pow(2.0 * u - 1.0, 2.0)) + v)
	var t := Tracado.new()           # o arco inteiro sai numa chamada; as peças pintadas vêm por cima, noutra
	var faixa := func(a: float, b: float, v0: float, v1: float, alto: Color, baixo: Color) -> void:
		var n := maxi(1, ceili((b - a) * 40.0)); var p := PackedVector2Array(); var c := PackedVector2Array()
		for i in n + 1: p.append(em.call(lerpf(a, b, float(i) / n), v0)); c.append(em.call(lerpf(a, b, float(i) / n), v1))
		t.fita(p, c, alto, baixo)
	var pulso := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.011)
	var cor := cor_folego(_fol)
	var alerta := maxf(_vazio_t, pulso * 0.8 if _fol < 0.25 else 0.0)
	var latao := Arte.LATAO.lerp(BRASA, alerta * 0.85)
	# Clarão por baixo: verde quando enche, vermelho quando falta.
	if _cheio_t > 0.0: faixa.call(0.0, 1.0, -13.0, 22.0, Color(VERDE, 0.0), Color(VERDE, 0.32 * _cheio_t)); faixa.call(0.0, 1.0, -14.0, 5.0, Color(VERDE, 0.0), Color(VERDE, 0.45 * _cheio_t))
	elif alerta > 0.0: faixa.call(0.0, 1.0, -12.0, 5.0, Color(BRASA, 0.0), Color(BRASA, 0.40 * alerta)); faixa.call(0.0, 1.0, 5.0, 22.0, Color(BRASA, 0.40 * alerta), Color(BRASA, 0.0))
	faixa.call(-0.006, 1.006, -3.0, 13.0, Color(0.06, 0.05, 0.07, 0.86), Color(0.03, 0.03, 0.05, 0.86))
	for i in 10:
		var a := i / 10.0 + 0.005; var b := (i + 1) / 10.0 - 0.005
		faixa.call(a, b, 0.5, 9.5, Color("#2a2a34"), Color("#191a22"))
		var g0 := maxf(a, _fol); var g1 := minf(b, _gasto)
		if g1 > g0 + 0.0005: faixa.call(g0, g1, 0.5, 9.5, Color("#ffe6a0"), Color("#d8923a"))
		if _fol > a + 0.001:
			var fim := minf(b, _fol)
			var claro := cor.lightened(0.42).lerp(Color.WHITE, 0.35 * _cheio_t)
			faixa.call(a, fim, 0.5, 4.6, claro, cor); faixa.call(a, fim, 4.6, 9.5, cor, cor.darkened(0.32))
	if _sobe and _fol < 0.99:            # a ponta que volta vem acesa
		t.fio(PackedVector2Array([em.call(_fol, 0.0), em.call(_fol, 10.0)]), 2.0, Color(1, 1, 0.9, 0.95))
	# Canaleta: fio em cima e embaixo, travessas entre os gomos, pingente no meio.
	for v: float in [-2.2, 12.2]:
		var l := PackedVector2Array()
		for i in 33: l.append(em.call(i / 32.0, v))
		t.fio(l, 3.6, Color(0.10, 0.06, 0.04, 0.9)); t.fio(l, 1.7, latao)
	for i in range(1, 10): t.fio(PackedVector2Array([em.call(i / 10.0, -1.0), em.call(i / 10.0, 11.0)]), 1.4, Color(latao.darkened(0.25), 0.9))
	if _mana_a > 0.01:
		faixa.call(0.12, 0.88, 19.0, 24.5, Color(0.04, 0.05, 0.10, 0.8 * _mana_a), Color(0.04, 0.05, 0.10, 0.8 * _mana_a))
		var m := clampf(float(Jogo.d.mana) / Evolucao.mana_max(), 0.0, 1.0)
		if m > 0.01: faixa.call(0.125, lerpf(0.125, 0.875, m), 20.0, 23.5, Color(0.65, 0.76, 1.0, _mana_a), Color(0.36, 0.46, 0.92, _mana_a))
	t.soltar(f)
	if _sobe and _fol < 0.99: Arte.em(f, "brilho", em.call(_fol, 5.0), 34, Color(cor.lightened(0.4), 0.8))
	Arte.em(f, "losango_p", em.call(0.5, 15.0), 13, latao.lightened(0.2))
	# Vento à esquerda, gema à direita.
	var j: Jogador = Jogo.jogador
	var corre: bool = j.estado == "rolar" or Input.is_action_pressed("correr") and _fol > 0.01
	var w: Vector2 = em.call(0.0, 3.0) + Vector2(-17, -4)
	if corre: Arte.em(f, "brilho", w, 58, Color(cor.lightened(0.3), 0.55))
	Arte.em(f, "r_disco_p", w, 32); Arte.em(f, "r_correr", w, 21, Color.WHITE.lerp(cor.lightened(0.35), 0.55 if corre else 0.0))
	var g: Vector2 = em.call(1.0, 3.0) + Vector2(17, -4)
	Arte.em(f, "r_gema" if _fol > 0.5 else "r_gema_a" if _fol > 0.25 else "r_gema_r", g, 47 + 8 * _cheio_t + (4.0 * pulso if _fol < 0.25 else 0.0), Color.WHITE if _fol > 0.01 else Color(0.45, 0.40, 0.42))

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

## De quem é a placa: o travado, senão quem apanhou há pouco, senão quem está perto e na frente.
func _inimigo(j: Jogador) -> Mob:
	if j.congelado or j.morto: return null
	if is_instance_valid(j.alvo_travado) and j.alvo_travado is Mob: return j.alvo_travado
	if is_instance_valid(Mob.ultimo) and Mob.ultimo.vivo() and Time.get_ticks_msec() * 0.001 - Mob.ultimo.ferido_em < 4.0: return Mob.ultimo
	if is_instance_valid(j.alvo_perto) and j.alvo_perto is Mob and j.alvo_perto.global_position.distance_to(j.global_position) < 9.0: return j.alvo_perto
	return null

## Nome, nível e um fio de vida em cima da cabeça. Só de um bicho por vez.
func _pintar_nome(f: FolhaSolta, m: Mob) -> void:
	var p := _tela(m.global_position + Vector3.UP * (m.altura * float(m.def.get("escala", 1.0)) + 0.62))
	if p == Vector2.INF or m.amigo > 0.0: return
	p = p.clamp(Vector2(330, 60), size - Vector2(330, 200))
	var cor := Color("#ffcf5a") if m.veterano or m.def.get("chefe", false) else Arte.CREME
	Arte.escrever(f, "%s%s" % [str(m.def.nome).get_slice(" d", 0), " veterano" if m.veterano else ""], p + Vector2(0, -20), 19, cor)
	var r := Rect2(p + Vector2(-46, 0), Vector2(92, 5))
	f.draw_rect(r.grow(1.6), Color(Arte.NOITE, 0.88)); f.draw_rect(r.grow(1.6), Color(Arte.LATAO, 0.8), false, 1.0)
	f.draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(m.vida / float(m.def.vida), 0.0, 1.0), 5)), Color("#d8503c"))
	Arte.em(f, "losango_p", p + Vector2(-60, 1), 28)
	Arte.escrever(f, str(m.nivel), p + Vector2(-60, 1), 16, cor)

func _pintar_alvo(f: FolhaSolta) -> void:
	var j: Jogador = Jogo.jogador if is_instance_valid(Jogo.jogador) else null
	if j == null: return
	var ini := _inimigo(j)
	if ini and not ini.is_in_group("chefe"): _pintar_nome(f, ini)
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
		Arte.em(f, "r_disco_p", Vector2(x, y), 36)
		Arte.escrever(f, Acoes.icone("interagir"), Vector2(x, y), 18, Arte.LATAO, true, null, 0)
		x += 34
	Arte.em(f, "s_" + str(v[0]) if Arte.tem("s_" + str(v[0])) else "i_" + str(v[0]), Vector2(x, y), 36)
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
