extends Node
## Testes das regras (sem tela). Rodar:
##   godot --headless res://testes/testes.tscn
## Partes que podem rodar ao mesmo tempo:  -- menos=gente   e   -- so=gente fatia=0/3 (1/3, 2/3)
## Sai com código 1 se algo falhar.

var falhas := 0
var total := 0

func ok(cond: bool, nome: String, extra: Variant = "") -> void:
	total += 1
	if not cond:
		falhas += 1
		print("  FALHOU: ", nome, "  ", extra)

func _ready() -> void:
	Jogo.rng.seed = 42
	for f: String in ["revelacao", "arma_viva", "visual", "som", "romantica", "cogumelos", "terra", "agua", "casas", "toca", "venus_vivo", "regioes", "fama", "gaveta", "gatilho", "placa_chefe", "dados", "sombreadores", "relogio", "vigia", "serrilhado", "sono", "sons", "chifre", "forja_quebra", "metal_vivo", "forja_bot", "tempera", "compasso", "livre", "feitio", "sustento", "mergulho", "martelos", "receitas", "escoria", "identidades", "martelo", "partes", "encanto", "magia", "alquimia", "cogumelo", "vampiro", "sorte", "nivel", "furto", "colar", "loja", "pedidos", "contratos", "encomendas", "dicas", "conquistas", "tela", "ajustes", "orientacao", "moldes", "golpes", "pele", "corpo", "gente", "reacao", "marcenaria", "venus", "bau", "rocha", "casa", "telhado", "duplas", "controle_novo", "save", "prontos", "lendas", "criativo"]:
		if _arg("so") not in ["", f] or _arg("menos") == f: continue
		novo()
		print("- ", f)
		call("t_" + f)
	print("%d verificações, %d falhas" % [total, falhas])
	get_tree().quit(1 if falhas > 0 else 0)

func _arg(n: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(n + "="): return a.get_slice("=", 1)
	return ""

func novo() -> void:
	Jogo.d = Jogo.estado_novo()
	Jogo.slot = -1
	Jogo.d.hora = 12.0

func sessao(tipo: String, parte: String, mats: Array) -> SessaoForja:
	var s := SessaoForja.new(tipo, parte)
	s.colocados = mats
	s.medir()
	return s

## Enche a silhueta com N cópias do material, lado a lado.
func encher(tipo: String, parte: String, mat: String, n: int) -> SessaoForja:
	var s := SessaoForja.new(tipo, parte)
	var comp := float(s.def.comp)
	# Peça larga pede fileiras.
	var fil := maxi(1, int(s.ymax * 1.2 / float(Dados.material(mat).forma.larg)))
	for l in fil:
		for i in n: s.colocados.append({"mat": mat, "pos": Vector2((i + 0.5) / n * comp - comp * 0.5, (l - (fil - 1) * 0.5) * float(Dados.material(mat).forma.larg) * 0.9), "rot": 0.0})
	s.medir()
	return s

## Ferreiro competente: esquenta até o meio da faixa e bate onde sobra ou falta.
func forjar(s: SessaoForja, golpes := 14, liquido := "oleo") -> Dictionary:
	for g in golpes:
		var q := 0
		while s.estado_calor() < 0.55 and q < 2000:
			s.aquecer(0.02, true, true)
			q += 1
		var melhor := -1
		var pior := 0.0
		var y := 0.0
		for i in SessaoForja.N:
			if s.v[i] <= 0.0: continue
			var sobra: float = s.w[i] - s.alvo_w[i]
			if absf(sobra) - s.cansaco[i] * 0.15 * s.alvo_w[i] > pior:
				pior = absf(sobra) - s.cansaco[i] * 0.15 * s.alvo_w[i]
				melhor = i
				y = s.c[i] + (s.w[i] * 0.95 * signf(s.c[i] - s.alvo_c[i] + 0.001) if sobra > 0 else 0.0)
		if melhor < 0: break
		s.martelar(s.x_de(melhor), y, 0.7)
	if liquido != "": s.temperar(liquido)
	return s.concluir()

func t_dados() -> void:
	for id: String in Dados.materiais:
		var m: Dictionary = Dados.materiais[id]
		for n: String in m.natureza: ok(Dados.naturezas.has(n), "natureza de " + id, n)
		ok(float(m.calor[0]) < float(m.calor[1]), "faixa de calor " + id)
		ok(Materiais.poligono(m).size() > 4, "forma " + id)
	for g: Array in [["coleta", "queda"], ["mobs", "queda"]]:
		var t: Dictionary = Dados.get(g[0])
		for id: String in t:
			for q: Array in t[id][g[1]]: ok(Dados.materiais.has(q[0]), "queda de " + id, q[0])
	for id: String in Dados.npcs.moradores:
		for l: String in Dados.npcs.moradores[id].get("loja", []): ok(Dados.materiais.has(l), "loja de " + id, l)
	for id: String in Dados.upgrades:
		for l: String in Dados.upgrades[id].materiais: ok(Dados.materiais.has(l), "upgrade " + id, l)
	for id: String in Dados.mundos:
		if not Dados.mundos[id].implementado: continue
		for c: Dictionary in Dados.mundos[id].coleta: ok(Dados.coleta.has(c.id), "coleta em " + id, c.id)
		for c: Dictionary in Dados.mundos[id].mobs: ok(Dados.mobs.has(c.id), "mob em " + id, c.id)
		for r: Dictionary in Dados.mundos[id].runas:
			var p: PackedStringArray = r.runa.split("/")
			ok(Dados.magia[p[0]].has(p[1]), "runa em " + id, r.runa)
	for t: String in Dados.tipos:
		ok(Dados.tipos[t].partes[0].classe == "principal", "primeira parte é a principal: " + t)
		var mov: String = Dados.tipos[t].get("movimento", "")
		ok(mov == "" or Dados.movimentos.has(mov), "movimento " + t)
	ok(Dados.mobs.dodo.vida == 19 and Dados.mobs.javali.vida == 20, "vida de referência")

## A regra-exemplo do desenho: um chifre cobre a adaga e é um risquinho no peitoral.
func t_chifre() -> void:
	var a := sessao("adaga", "lamina", [{"mat": "chifre_demonio", "pos": Vector2.ZERO, "rot": 0.0}])
	ok(a.cobertura > 0.7, "chifre cobre a adaga", a.cobertura)
	var r := forjar(a, 10)
	ok(r.ok, "um chifre dá adaga", r.get("texto", ""))
	if r.ok:
		var it := FabricaItem.novo_item("adaga", {"lamina": r.parte})
		ok(FabricaItem.naturezas_golpe(it).has("fogo"), "adaga de chifre queima", it.nome)
		print("    ", it.nome, " | dano ", it.atributos.dano)
	var p := sessao("peitoral", "placas", [{"mat": "chifre_demonio", "pos": Vector2.ZERO, "rot": 0.0}])
	ok(p.cobertura < 0.12, "chifre é risquinho no peitoral", p.cobertura)
	var rp := forjar(p, 10)
	ok(not rp.ok and rp.causa == "falta", "peitoral de um chifre só falha por falta", rp)
	# Muitos chifres, em fileiras: armadura de espinhos.
	var muitos: Array = []
	for l in 9:
		for k in 3: muitos.append({"mat": "chifre_demonio", "pos": Vector2(-19 + k * 19, -20 + l * 5.0), "rot": 0.0})
	var m := sessao("peitoral", "placas", muitos)
	var rm := forjar(m, 12)
	ok(rm.ok, "muitos chifres dão armadura", [m.cobertura, rm.get("texto", "")])
	if rm.ok: print("    ", FabricaItem.novo_item("peitoral", {"placas": rm.parte}).nome)

func t_forja_quebra() -> void:
	var s := encher("espada", "lamina", "minerio_ferro", 4)
	for i in 30: s.martelar(0, 0, 1.0)   # frio, sempre no mesmo lugar
	ok(s.quebrou(), "martelar frio racha", s.trinca)
	var r := s.concluir()
	ok(not r.ok and r.causa == "frio", "causa explicada: frio", r)
	s = encher("espada", "lamina", "minerio_ferro", 4)
	for i in 3000: s.aquecer(0.02, true, true)
	ok(s.queima > 0.0 or s.temp > s.faixa.y, "passar do ponto queima", [s.temp, s.queima])
	s = encher("sandalias", "sola", "pena_dodo", 3)
	for i in 1500: s.aquecer(0.02, true, true)
	ok(s.quebrou() or s.queima > 0.9, "pena no fogo alto vira cinza", [s.trinca, s.queima])
	# Mesmo ponto demais, quente
	s = encher("espada", "lamina", "minerio_ferro", 4)
	for i in 40:
		while s.estado_calor() < 0.5: s.aquecer(0.02, true, true)
		s.martelar(0, 0, 1.0)
		if s.quebrou(): break
	ok(s.quebrou() and s.causa == "repetido", "bater demais no mesmo ponto parte", [s.trinca, s.causa])

func t_forja_bot() -> void:
	for q: Array in [["espada", "lamina", "minerio_ferro", 4], ["adaga", "lamina", "garra_dodo", 1], ["adaga", "lamina", "presa_javali", 2], ["sandalias", "sola", "pena_dodo", 3], ["martelo", "cabeca", "minerio_ferro", 2],
			["machado", "cabeca", "minerio_ferro", 2], ["lanca", "ponta", "minerio_ferro", 2], ["arco", "bracos", "madeira_prateada", 3], ["escudo", "placa", "couro_dodo", 2], ["peitoral", "placas", "couro_javali", 2], ["anel", "aro", "minerio_mercurio", 1], ["cajado", "nucleo", "cristal", 1], ["flecha", "ponta", "pedra", 1], ["besta", "bracos", "madeira_carvalho", 2]]:
		var notas := PackedStringArray()
		var bons := 0
		var antes := 0.0
		var depois := 0.0
		for k in 8:
			var s := encher(q[0], q[1], q[2], q[3])
			antes += s.forma() / 8.0
			var r := forjar(s, 12)
			depois += s.forma() / 8.0
			if r.ok: bons += 1; notas.append("%d" % r.parte.qualidade)
			else: notas.append("x:" + r.causa)
		print("    %-10s %-16s forma %.2f -> %.2f  qualidades %s" % [q[0], q[2], antes, depois, " ".join(notas)])
		ok(bons >= 7, "ferreiro atento consegue: %s de %s" % [q[0], q[2]], notas)
		ok(depois >= antes - 0.03, "martelar bem não piora a forma: " + q[0], [antes, depois])

func t_tempera() -> void:
	var s := encher("adaga", "lamina", "runa_geada", 4)
	while s.estado_calor() < 0.5: s.aquecer(0.02, true, true)
	var antes := s.trinca
	s.mistura.natureza = {"fogo": 0.8}
	var ev := s.temperar("neve")
	ok(s.trinca > antes and ev.efeito == "vapor", "fogo na neve estala em vapor", ev)
	s = encher("adaga", "lamina", "minerio_ferro", 2)
	while s.estado_calor() < 0.5: s.aquecer(0.02, true, true)
	s.temperar("sangue_serpente")
	ok(s.extra_nat.has("veneno"), "sangue deixa marca")

func t_compasso() -> void:
	var c := Compasso.new()
	ok(c.proximas(8.0).size() >= 6, "a frase tem notas", c.proximas(8.0))
	ok(c.tem_nota(0) and not c.tem_nota(6), "pausa no quarto tempo")
	# Mão perfeita: bate exatamente em cada nota.
	var bate := func(k: Compasso, seg: float, erro: float) -> void:
		var t := 0.0
		var alvo := -1.0
		while t < seg:
			k.avancar(1.0 / 120.0)
			t += 1.0 / 120.0
			var p: Array = k._entre(k.batida - erro / k.seg_batida() - (1.0 / 120.0) / k.seg_batida(), k.batida - erro / k.seg_batida())
			if not p.is_empty() and p[-1] != alvo:
				alvo = p[-1]
				k.bater()
	bate.call(c, 30.0, 0.0)
	ok(c.conta[0] == 0 and c.conta[2] > 30, "mão no tempo é toda perfeita", c.conta)
	ok(c.combo > 20 and c.grau == "festa", "combo longo muda a frase", [c.combo, c.grau])
	ok(c.bpm > c.base * 1.15, "a música acelera com o combo", c.bpm)
	ok(c.nota() > 0.95, "nota de quem acerta tudo", c.nota())
	c.batida = floorf(c.batida / 8.0) * 8.0 + 8.0 + 3.5
	c.bater()
	c.bater()
	ok(c.combo == 0 and c.conta[0] == 1, "bater na pausa quebra o combo, e dedo trêmulo conta uma vez", [c.combo, c.conta])
	var tarde := Compasso.new()
	bate.call(tarde, 15.0, 0.09)
	ok(tarde.conta[1] > 10 and tarde.conta[2] <= 3, "0,09 s atrasado é bom; só no comecinho passa por perfeito", tarde.conta)
	var novato := Compasso.new()
	ok(novato.folga() > 1.5 * novato.janela and novato.bpm < novato.base * 0.85, "começa devagar e perdoando", [novato.folga(), novato.bpm])
	novato.combo = 32
	ok(is_equal_approx(novato.folga(), novato.janela) and novato._andamento() > novato.base * 1.15, "com sequência aperta e corre", novato._andamento())
	Jogo.opcoes.atraso_ritmo = 90.0
	var ajustado := Compasso.new()
	bate.call(ajustado, 15.0, 0.09)
	Jogo.opcoes.atraso_ritmo = 0.0
	ok(ajustado.conta[2] > 10, "a opção de atraso compensa o aparelho", ajustado.conta)

## Bota n pedaços em fila, sem dizer o que se quer fazer.
func livre(mat: String, n: int, fila := 1, gira := 0.0) -> SessaoForja:
	var s := SessaoForja.nova_livre()
	var f: Dictionary = Dados.material(mat).forma
	for i in n:
		s.colocados.append({"mat": mat, "pos": Vector2((i / fila) * float(f.comp) * 0.96, (i % fila) * float(f.larg) * 0.92), "rot": gira})
	s.firmar()
	return s

## Ferreiro com música: estica pelo meio e afina a ponta direita. erro = segundos fora do tempo.
func tocar(s: SessaoForja, golpes: int, j := 2, liquido := "oleo", ponta := true, meio := true) -> Dictionary:
	s.compasso = Compasso.new()
	for g in golpes:
		var q := 0
		while s.estado_calor() < 0.35 and q < 60: s.soprar(1.0); q += 1
		var e := Leitura.extremos(s)
		var n := e.y - e.x + 1
		var col := e.x + int(n * (0.5 + 0.42 * sin(g * 1.7)))
		var y := s.c[col]
		if ponta and g % 3 != 0:
			col = e.y - (g % maxi(2, n / 4))
			y = s.c[col] + s.w[col] * (0.9 if g % 2 == 0 else -0.9)
		elif not meio: continue
		s.bater(s.x_de(col), y, 0.62, j)
		s.compasso.conta[j] += 1
	if liquido != "": s.temperar(liquido, 0.0)
	return s.concluir()

func t_livre() -> void:
	# A quantidade decide: mesmo ferro, mesma mão, lâminas diferentes.
	var saiu := {}
	for q: Array in [["garra_dodo", 1, 14, "adaga"], ["chifre_demonio", 1, 14, "adaga"], ["minerio_ferro", 1, 26, "adaga"], ["minerio_ferro", 2, 26, "espada_curta"], ["minerio_ferro", 4, 28, "espada"], ["minerio_ferro", 6, 30, "espadao"]]:
		var tipos := {}
		var qs := PackedStringArray()
		for k in 6:
			var s := livre(q[0], q[1])
			var r := tocar(s, q[2])
			var nome: String = r.parte.tipo if r.ok else "x:" + r.causa
			tipos[nome] = int(tipos.get(nome, 0)) + 1
			qs.append("%d" % r.parte.qualidade if r.ok else "x")
		print("    %d× %-14s -> %s  qualidades %s" % [q[1], q[0], tipos, " ".join(qs)])
		ok(int(tipos.get(q[3], 0)) >= 5, "%d de %s vira %s" % [q[1], q[0], q[3]], tipos)
		saiu[q[3]] = true
	# Outras formas, sem menu nenhum.
	for q: Array in [["minerio_ferro", 1, 1, 5, false, "martelo"], ["couro_javali", 1, 1, 8, false, "peitoral"], ["pena_dodo", 2, 1, 6, false, "sandalias"], ["madeira_prateada", 2, 1, 8, false, "arco"], ["cristal", 2, 2, 5, false, "orbe"], ["gema_sol", 1, 1, 3, false, "anel"], ["presa_cobrinha", 1, 1, 6, true, "flecha"], ["minerio_ferro", 8, 4, 10, false, "escudo"], ["minerio_ferro", 15, 5, 10, false, "peitoral"]]:
		var s := livre(q[0], q[1], q[2])
		var r := tocar(s, q[3], 2, "oleo", q[4])
		print("    %d× %-16s -> %s" % [q[1], q[0], r.parte.tipo if r.ok else "x " + r.causa])
		ok(r.ok and r.parte.tipo == q[5], "%s vira %s" % [q[0], q[5]], r.get("causa", r.get("tipo", "")))
	# Um chifre só nunca vira armadura.
	var ch := tocar(livre("chifre_demonio", 1), 12)
	ok(ch.ok and ch.parte.tipo != "peitoral", "um chifre não cobre um peito", ch.get("tipo", ""))
	# Ritmo pesa na qualidade.
	var bom := 0.0
	var ruim := 0.0
	for k in 12:
		var a := tocar(livre("minerio_ferro", 2), 26, 2)
		var b := tocar(livre("minerio_ferro", 2), 26, 0)
		bom += float(a.parte.qualidade) if a.ok else 0.0
		ruim += float(b.parte.qualidade) if b.ok else 0.0
	print("    qualidade média no tempo %.1f, fora do tempo %.1f" % [bom / 12.0, ruim / 12.0])
	ok(bom > ruim + 12.0, "bater no tempo faz peça melhor", [bom, ruim])

## A HUD em três formatos de tela: nada fora da borda, nenhum botão em cima do outro, roda e recuo certos.
func t_tela() -> void:
	for tam: Vector2 in [Vector2(1280, 720), Vector2(1600, 720), Vector2(960, 720)]:
		for disp: String in ["toque", "controle", "teclado"]:
			Acoes.dispositivo = disp
			var t := ControlesToque.new()
			var base := Control.new()
			add_child(base)
			base.size = tam
			base.add_child(t)
			t.size = tam
			t._arrumar()
			var fora := []; var juntos := []
			var bs: Array = t._botoes.filter(func(b: Array) -> bool: return b[3] != "" or b[0] == "ferramenta")
			for i in bs.size():
				var r := Rect2(bs[i][1] - Vector2.ONE * bs[i][2], Vector2.ONE * bs[i][2] * 2.0)
				if not Rect2(Vector2.ZERO, tam).encloses(r): fora.append(bs[i][0])
				for k in i: if bs[i][1].distance_to(bs[k][1]) < (bs[i][2] + bs[k][2]) * 0.93: juntos.append([bs[i][0], bs[k][0]])
			ok(fora.is_empty() and juntos.is_empty(), "botões cabem em %s no %s" % [tam, disp], [fora, juntos])
			base.free()
	Acoes.dispositivo = "teclado"
	ok(RodaDeItens.casa_de(Vector2(-3, -9)) == 0 and RodaDeItens.casa_de(Vector2(3, -9)) == 1 and RodaDeItens.casa_de(Vector2(9, 3)) == 3 and RodaDeItens.casa_de(Vector2(-9, -3)) == 7, "a roda gira a partir do alto")
	ok(RodaDeItens.casas().size() == 8, "oito casas")
	var r := Arte.recuo(Rect2(96, 0, 2204, 1080), Rect2(0, 0, 2400, 1080), Vector2(1600, 720))
	ok(r == Vector4(64, 0, 67, 0), "a HUD foge do furo da câmera", r)
	ok(Arte.recuo(Rect2(), Rect2(0, 0, 100, 100), Vector2(100, 100)) == Vector4.ZERO, "sem área segura, sem recuo")
	ok(Jogo.clima_em(1, 9.0) == 0 and Jogo.clima_em(7, 9.0) == Jogo.clima_em(7, 11.0), "o clima não muda ao recarregar")
	ok(AlvoForja.cor_de(0.01, 0.05, 0.12) == AlvoForja.VERDE and AlvoForja.cor_de(-0.1, 0.05, 0.12) == AlvoForja.AMARELO, "verde na hora, amarelo quase")
	ok(Jogador.CARGA_MINIMA < Jogador.CARGA_CHEIA, "segurar vira golpe forte")
	for v: Array in Arte.DE_VERBO.values(): ok(Arte.tem("i_" + v[0]), "ícone " + v[0])
	for v: String in Arte.DE_TIPO.values() + Arte.DE_FRASCO.values(): ok(Arte.tem("i_" + v), "ícone " + v)

## Configurações: níveis, remapear sem deixar ação órfã, automático que não oscila, restaurar.
func t_ajustes() -> void:
	var guarda: Dictionary = Jogo.opcoes.duplicate(true)
	var o: Dictionary = Ajustes.PADRAO.duplicate(true)
	for q in 3: ok(Ajustes.resolver(o.merged({"qualidade": q}, true)) == Ajustes.NIVEIS[q], "nível %d vale" % q)
	o.qualidade = Ajustes.MEDIO
	Ajustes.fino(o, "sombras", 2)
	ok(o.qualidade == Ajustes.PERSONALIZADO and o.sombras == 2 and o.grama == 1, "ajuste fino parte do nível que estava valendo", o)
	Ajustes.restaurar(o, Ajustes.DE_GRAFICO + Ajustes.DE_CONTROLES + Ajustes.DE_TOQUE + Ajustes.DE_TELA)
	ok(o == Ajustes.PADRAO, "restaurar volta ao de fábrica")
	o.mapa["x"] = 1
	ok(Ajustes.PADRAO.mapa.is_empty(), "o padrão não é estragado pelo uso")
	# Todo ajuste pertence a uma página ou é da página de som.
	for k: String in Ajustes.PADRAO: ok(k in Ajustes.DE_GRAFICO + Ajustes.DE_CONTROLES + Ajustes.DE_TOQUE + Ajustes.DE_TELA + Ajustes.DE_SOM + ["atraso_ritmo", "forja_leve", "dicas", "criativo"], "ajuste com página: " + k)
	# Remapear.
	Acoes.aplicar_mapa({})
	ok(Acoes.mapear("desviar", "pad", JOY_BUTTON_X) == "atacar_forte", "botão ocupado troca")
	ok(Acoes.entradas("desviar").pad == [JOY_BUTTON_X] and Acoes.entradas("atacar_forte").pad == [JOY_BUTTON_B], "os dois trocam de botão")
	ok(Acoes.nome_em("desviar", "controle") == "X" and Acoes.nome_em("atacar_forte", "controle") == "B", "o nome na tela acompanha")
	ok(Acoes.entradas("atacar").tecla == [KEY_J], "trocar o controle não mexe no teclado")
	ok(Acoes.mapear("pular", "eixo", [JOY_AXIS_TRIGGER_RIGHT, 1.0]) == "atacar" and Acoes.entradas("atacar").pad == [JOY_BUTTON_A], "gatilho e botão trocam entre si")
	var e := InputEventJoypadButton.new(); e.button_index = JOY_BUTTON_X; e.pressed = true
	ok(e.is_action("desviar") and not e.is_action("atacar_forte"), "a ação nova responde ao botão")
	var r := RandomNumberGenerator.new(); r.seed = 5
	for i in 300:
		var acoes: Array = Acoes.MAPA.keys().filter(func(a: String) -> bool: return not a.begins_with("mover") and not a.begins_with("camera"))
		var a: String = acoes[r.randi() % acoes.size()]
		if r.randf() < 0.5: Acoes.mapear(a, "pad", r.randi() % 15)
		elif r.randf() < 0.5: Acoes.mapear(a, "tecla", [KEY_A, KEY_E, KEY_J, KEY_K, KEY_Q, KEY_T, KEY_F, KEY_1, KEY_SPACE, KEY_TAB][r.randi() % 10])
		else: Acoes.mapear(a, "mouse", 1 + r.randi() % 3)
	var usados := {}; var ruim := []
	for a: String in Acoes.MAPA:
		var en := Acoes.entradas(a)
		if en.pad.is_empty() and en.eixo.is_empty() and not a.begins_with("camera"): ruim.append(a + " sem controle")
		if en.tecla.is_empty() and en.mouse.is_empty(): ruim.append(a + " sem teclado")
		for g: String in en:
			for x: Variant in en[g]:
				if usados.has([g, x]): ruim.append("%s repetido em %s e %s" % [x, a, usados[[g, x]]])
				usados[[g, x]] = a
	ok(ruim.is_empty(), "300 trocas ao acaso: ninguém órfão nem repetido", ruim)
	Acoes.aplicar_mapa({})
	ok(Acoes.nome_em("atacar", "controle") == "RT", "restaurar os botões")
	# Automático: aparelho que só aguenta o degrau 3.
	var m := Medidor.new()
	var d := 0; var trocas := 0; var caminho := []
	for i in 60 * 60 * 10:
		var n := m.passo(1.0 / 44.0 if d < 3 else 1.0 / 60.0, 60.0, d, true)
		if n != d: trocas += 1; caminho.append(n)
		d = n
	ok(d in [2, 3] and trocas <= 16, "dez minutos de Automático sem ficar trocando", [d, trocas, caminho])
	ok(caminho.slice(0, 3) == [1, 2, 3], "desce um degrau por vez", caminho)
	m.free()
	m = Medidor.new(); d = 0
	for i in 60 * 60: d = m.passo(0.02 if i % 40 == 0 else 1.0 / 60.0, 60.0, d, true)
	ok(d == 0, "um engasgo solto não baixa a qualidade")
	for i in 60 * 30: d = m.passo(1.0 / 30.0, 30.0, d, true)
	ok(d == 0, "com alvo de 30, 30 quadros bastam")
	m.free()
	# Editor de toque: largar em cima troca os lugares.
	Jogo.opcoes = Ajustes.PADRAO.duplicate(true)
	var base := Control.new(); add_child(base); base.size = Vector2(1600, 720)
	var ed := EditorToque.new(); base.add_child(ed); ed.size = base.size
	var onde := func(n: String) -> Vector2: return ed.pecas().filter(func(q: Array) -> bool: return q[0] == n)[0][1]
	var p1: Vector2 = onde.call("pular"); var p2: Vector2 = onde.call("desviar")
	var bot := func(pos: Vector2, ap: bool) -> void:
		var ev := InputEventMouseButton.new(); ev.button_index = MOUSE_BUTTON_LEFT; ev.pressed = ap; ev.position = pos; ed._gui_input(ev)
	var mexe := func(pos: Vector2) -> void:
		var ev := InputEventMouseMotion.new(); ev.position = pos; ed._gui_input(ev)
	bot.call(p1, true); mexe.call(p2 + Vector2(5, 3)); bot.call(p2, false)
	ok(onde.call("pular").distance_to(p2) < 1.0 and onde.call("desviar").distance_to(p1) < 1.0, "largar em cima troca os dois", [p1, p2, onde.call("pular"), onde.call("desviar")])
	bot.call(p2, true); mexe.call(Vector2(-300, 2000)); bot.call(Vector2.ZERO, false)
	ok(Rect2(Vector2.ZERO, base.size).has_point(onde.call("pular")), "botão nunca sai da tela", onde.call("pular"))
	base.free()
	ok(Acoes.dispositivo == "teclado", "o editor devolve o aparelho")
	Jogo.opcoes = guarda
	Jogo.aplicar_opcoes()

## Bater sempre na mesma quina curva; nas duas, não. E cada forma tem nome.
func t_feitio() -> void:
	var faz := func(uma_quina: bool, n: int, liq: String) -> Dictionary:
		var s := livre("minerio_ferro", n)
		s.compasso = Compasso.new()
		for g in 30:
			var q := 0
			while s.estado_calor() < 0.35 and q < 60: s.soprar(1.0); q += 1
			var e := Leitura.extremos(s)
			var tam := e.y - e.x + 1
			var col := e.x + int(tam * (0.5 + 0.40 * sin(g * 1.7)))
			var y := s.c[col]
			if g % 2 == 1: y += s.w[col] * (0.9 if uma_quina or g % 4 == 1 else -0.9)
			s.bater(s.x_de(col), y, 0.62, 2)
			s.compasso.conta[2] += 1
		s.temperar(liq, 0.0)
		return s.concluir()
	for n: int in [2, 3, 4]:
		var reta: Dictionary = faz.call(false, n, "agua")
		var curva: Dictionary = faz.call(true, n, "oleo")
		var ver := func(r: Dictionary) -> Array: return [r.parte.tipo, r.parte.get("feitio", ""), snappedf(Leitura.curvatura(r.parte.molde.c, r.parte.molde.w, r.parte.molde.comp), 0.001)] if r.ok else ["x", r.causa, s_nota(r)]
		print("    %d ferros: reta %s, uma quina só %s" % [n, ver.call(reta), ver.call(curva)])
		ok(reta.ok and str(reta.parte.get("feitio", "")) in ["", "larga"], "quinas alternadas saem retas", ver.call(reta))
		ok(curva.ok and str(curva.parte.get("feitio", "")) in ["katana", "cimitarra", "faca_curva"], "uma quina só curva a lâmina", ver.call(curva))
	var it := FabricaItem.novo_item("espada", {"lamina": FabricaItem.nova_parte("espada", "lamina", 3, FabricaItem.parte_crua("espada", "lamina", "minerio_ferro").props, [], {"w": [2, 2, 2, 1], "c": [0, 1, 1, 0], "comp": 70.0})})
	it.partes.lamina.feitio = "katana"
	FabricaItem.recalcular(it)
	ok(it.nome.begins_with("Katana de Ferro"), "o nome segue a forma", it.nome)
	var a := Leitura.afiar([0, 2, 2, 2.4, 2, 2, 2, 2, 2, 2, 0], [0, 0, 0.6, 0, 0.6, 0, 0, 0, 0, 0, 0], false)
	ok(a[0][9] < 0.3 and a[0][4] > 1.5, "a pedra fecha a ponta e não come o meio", a[0])

func s_nota(r: Dictionary) -> String: return str(r.get("texto", ""))

func t_sustento() -> void:
	var s := livre("minerio_ferro", 2)
	var antes: float = Leitura.sustento(s).valor
	ok(antes > 0.7, "barra grossa se sustenta", antes)
	# Tira matéria do meio: ali é que cede.
	for i in range(18, 22): s.v[i] *= 0.12
	var d := Leitura.sustento(s)
	ok(d.valor < antes - 0.3 and absi(d.pior - 20) < 5, "meio fino acusa o lugar certo", [d.valor, d.pior])
	s.v[20] = 0.0
	ok(Leitura.sustento(s).motivo == "vao", "vão no meio é vão")
	s.compasso = Compasso.new()
	var r := s.concluir()
	ok(not r.ok and r.causa == "vao", "peça partida em duas vira escória", r.get("causa", ""))
	var g := livre("minerio_ferro", 14, 2)
	print("    14 ferros: ", snappedf(Leitura.sustento(g).valor, 0.01), " ", Leitura.sustento(g).motivo)
	ok(Leitura.sustento(g).motivo == "peso", "matéria demais pende", Leitura.sustento(g).motivo)

func t_mergulho() -> void:
	var tr := []
	for erro: float in [-3.0, 0.0, 3.0]:
		var s := livre("minerio_ferro", 1)
		s.compasso = Compasso.new()
		while s.estado_calor() < 0.5: s.soprar(1.0)
		s.temperar("agua", erro)
		tr.append([s.tempera, s.torto, s.trinca])
	ok(tr[0][1] > tr[1][1] + 0.1, "tirar cedo entorta", tr)
	ok(tr[2][2] > tr[1][2] + 0.1, "tirar tarde trinca", tr)
	ok(tr[1][0] > tr[0][0] and tr[1][0] > tr[2][0], "no tempo é a melhor têmpera", tr)
	var q := livre("minerio_ferro", 1)
	while q.estado_calor() < 0.5: q.soprar(1.0)
	ok(q.mergulho_ideal("oleo") > q.mergulho_ideal("neve"), "óleo demora mais que neve", [q.mergulho_ideal("oleo"), q.mergulho_ideal("neve")])

func t_martelos() -> void:
	var h := Martelo.perfil(FabricaItem.inicial("martelo_hefesto", Dados.forja.inicial.martelo_hefesto))
	ok(h.chance == 0.10 and h.ritmo == 1.0, "Hefesto bate no tempo certo", h)
	var faz := func(mat: String) -> Dictionary: return Martelo.perfil(FabricaItem.novo_item("martelo", {"cabeca": FabricaItem.parte_crua("martelo", "cabeca", mat), "cabo": FabricaItem.parte_crua("martelo", "cabo", "madeira_carvalho")}))
	var ferro: Dictionary = faz.call("minerio_ferro")
	var leve: Dictionary = faz.call("madeira_carvalho")
	var hg: Dictionary = faz.call("minerio_mercurio")
	ok(ferro.deforma > leve.deforma and ferro.ritmo < leve.ritmo, "pesado amassa mais e canta devagar", [ferro, leve])
	ok(hg.tom != 0, "mercúrio muda a nota", hg)
	ok(hg.natureza.has("veneno"), "martelo de mercúrio deixa veneno na peça", hg)
	for p: Dictionary in [ferro, leve, hg]: print("    ", p.nome, ": ", Martelo.sentir(p))

func t_receitas() -> void:
	var it := FabricaItem.novo_item("adaga", {"lamina": FabricaItem.parte_crua("adaga", "lamina", "minerio_ferro")})
	ok(Receitas.lembrar(it) and not Receitas.lembrar(it), "a primeira vez é novidade, a segunda não")
	ok(Jogo.d.receitas.adaga.vezes == 2 and Receitas.pagina("adaga").contains("Adaga"), "a página guarda o que foi usado", Receitas.pagina("adaga"))
	var velho := Jogo.d.duplicate(true)
	velho.erase("receitas")
	velho.itens = [it]
	ok(SaveSistema.migrar(velho).receitas.has("adaga"), "save antigo ganha as receitas do que já foi feito")

func t_escoria() -> void:
	var s := encher("adaga", "lamina", "chifre_demonio", 1)
	s.trinca = 1.5
	var r := s.concluir()
	ok(not r.ok and Jogo.qtd(r.escoria) == 1, "falha total vira escória")
	var m := Dados.material(r.escoria)
	ok(m.natureza.get("fogo", 0) > 0.1 and m.natureza.fogo < 0.75, "escória guarda parte do fogo", m.natureza)
	var r2 := forjar(encher("adaga", "guarda", r.escoria, 1), 6)
	ok(r2.ok, "escória pode ser refundida", r2)

func t_identidades() -> void:
	# Adagas Voadoras: qualquer cabo + garra de dodô + pena de dodô
	var lam: Dictionary = forjar(encher("adaga", "lamina", "garra_dodo", 1), 8).parte
	for cabo: String in ["madeira_carvalho", "fibra", "couro_dodo"]:
		var it := FabricaItem.novo_item("adaga", {"lamina": lam, "guarda": FabricaItem.parte_crua("adaga", "guarda", "pena_dodo"), "cabo": FabricaItem.parte_crua("adaga", "cabo", cabo)})
		ok(it.identidade == "adagas_voadoras" and FabricaItem.efeito(it, "arremesso") > 0, "Adagas Voadoras com cabo de " + cabo, it.nome)
	print("    ", FabricaItem.novo_item("adaga", {"lamina": lam, "guarda": FabricaItem.parte_crua("adaga", "guarda", "pena_dodo")}).nome)
	var sola: Dictionary = forjar(encher("sandalias", "sola", "pena_dodo", 3), 8)
	ok(sola.ok, "sola de pena sai", sola)
	var sa := FabricaItem.novo_item("sandalias", {"sola": sola.parte})
	ok(FabricaItem.efeito(sa, "voar") > 0 and sa.identidade == "sandalias_aladas", "Sandálias Aladas voam", [sa.nome, sa.efeitos])
	# Couro comum com asa de pena também voa (solução que ninguém tabelou)
	var sc: Dictionary = forjar(encher("sandalias", "sola", "couro_javali", 1), 6).parte
	ok(FabricaItem.efeito(FabricaItem.novo_item("sandalias", {"sola": sc}), "voar") == 0, "couro puro não voa")
	ok(FabricaItem.efeito(FabricaItem.novo_item("sandalias", {"sola": sc, "tiras": FabricaItem.parte_crua("sandalias", "tiras", "pena_dodo")}), "voar") > 0, "couro com tiras de pena voa")
	var nuc: Dictionary = forjar(encher("cajado", "nucleo", "essencia_hermes", 2), 5)
	ok(nuc.ok, "núcleo de essência sai", nuc)
	if nuc.ok:
		var ce := FabricaItem.novo_item("cajado", {"nucleo": nuc.parte, "haste": FabricaItem.parte_crua("cajado", "haste", "madeira_prateada")})
		ok(ce.identidade == "cetro_hermes" and FabricaItem.efeito(ce, "caduceu") > 0, "Cetro de Hermes", ce.nome)
	# Encaixe da essência crua num cajado comum também é o cetro
	var nc: Dictionary = forjar(encher("cajado", "nucleo", "cristal", 1), 4).parte
	var c2 := FabricaItem.novo_item("cajado", {"nucleo": nc, "foco": FabricaItem.parte_crua("cajado", "foco", "essencia_hermes")})
	ok(FabricaItem.efeito(c2, "caduceu") > 0, "essência crua no foco também desperta o cetro", c2.nome)

func t_martelo() -> void:
	var m := FabricaItem.inicial("martelo_hefesto", Dados.forja.inicial.martelo_hefesto)
	ok(m.atributos.dano == 13.0, "Martelo de Hefesto: 13 de dano", m.atributos.dano)
	ok(m.forja_chance == 0.10 and m.forja_estrelas == 2, "10% de duas estrelas")
	var sorte := 0
	for i in 3000:
		var s := encher("anel", "aro", "minerio_ferro", 1)
		if s.concluir(m).get("sorte", false): sorte += 1
	ok(absf(sorte / 3000.0 - 0.10) < 0.02, "a chance é mesmo 10%", sorte / 3000.0)

func t_partes() -> void:
	ok(FabricaItem.partes_liberadas() == 3, "começa com 3 partes")
	Jogo.d.upgrades.append("bancada")
	ok(FabricaItem.partes_liberadas() == 4, "bancada libera a quarta")
	var lam := FabricaItem.parte_crua("adaga", "lamina", "minerio_ferro")
	var g := func(parte: String) -> Dictionary: return FabricaItem.novo_item("adaga", {"lamina": lam, parte: FabricaItem.parte_crua("adaga", parte, "chifre_demonio")})
	ok(FabricaItem.efeito(g.call("guarda"), "revida", "fogo") > 0, "chifre na guarda revida fogo")
	ok(FabricaItem.efeito(g.call("pomo"), "acumula", "fogo") > 0, "chifre no pomo esquenta aos poucos")
	ok(FabricaItem.efeito(g.call("cabo"), "fere_dono", "fogo") > 0, "chifre no cabo queima a mão")
	var gelo := FabricaItem.novo_item("espada", {"lamina": FabricaItem.parte_crua("espada", "lamina", "runa_geada"), "pomo": FabricaItem.parte_crua("espada", "pomo", "chifre_demonio")})
	var fogo := FabricaItem.novo_item("espada", {"lamina": FabricaItem.parte_crua("espada", "lamina", "runa_brasa"), "pomo": FabricaItem.parte_crua("espada", "pomo", "chifre_demonio")})
	ok(gelo.tensao > fogo.tensao and gelo.instabilidade > fogo.instabilidade, "gelo com fogo gera tensão", [gelo.tensao, fogo.tensao])
	ok(FabricaItem.efeito(fogo, "golpe", "fogo") > 0.6, "afins amplificam", fogo.efeitos)
	var it := FabricaItem.novo_item("espada", {"lamina": FabricaItem.parte_crua("espada", "lamina", "minerio_ferro")})
	ok(not FabricaItem.quebrado(it), "inteira")
	FabricaItem.gastar(it, 9999)
	ok(FabricaItem.quebrado(it), "quebra com uso")
	FabricaItem.trocar_parte(it, FabricaItem.parte_crua("espada", "cabo", "madeira_carvalho"))
	it.desgaste = 100.0
	var velha := FabricaItem.trocar_parte(it, FabricaItem.parte_crua("espada", "cabo", "couro_dodo"))
	ok(velha.props.principal == "madeira_carvalho" and it.desgaste < 40, "trocar parte devolve a velha e renova")

func t_encanto() -> void:
	var lam := FabricaItem.parte_crua("espada", "lamina", "minerio_mercurio")
	lam.qualidade = 4
	var it := FabricaItem.novo_item("espada", {"lamina": lam})
	ok(int(it.slots) == 2, "obra-prima tem 2 encaixes", it.slots)
	Jogo.dar("runa_brasa", 8, true)
	Encantamento.encaixar(it, "runa_brasa")
	ok(it.encantos.size() == 1 and FabricaItem.efeito(it, "golpe", "fogo") > 0, "runa entra e queima", it.efeitos)
	var ruim := false
	Jogo.rng.seed = 5
	for i in 7: ruim = ruim or Encantamento.encaixar(it, "runa_brasa").get("ruim", false)
	ok(ruim and it.maldito, "forçar amaldiçoa")

func t_magia() -> void:
	ok(not Magia.conhece("efeitos", "gelo"), "gelo não vem de graça")
	Magia.achar_metade("efeitos/gelo", "a")
	Magia.achar_metade("efeitos/gelo", "a")
	ok(not Magia.conhece("efeitos", "gelo"), "a mesma pedra não vale duas vezes")
	Magia.achar_metade("efeitos/gelo", "b")
	ok(Magia.conhece("efeitos", "gelo"), "duas metades formam a runa")
	var m := {"forma": "projetil", "efeitos": ["fogo"], "mods": []}
	var c0 := Magia.custo(m)
	for i in 60: Magia.praticar(m)
	ok(Magia.custo(m) < c0 and Magia.afinidade("gelo") < 0, "usar fogo barateia fogo e enfraquece gelo")
	ok(Magia.instabilidade({"forma": "area", "efeitos": ["fogo", "gelo"], "mods": ["explode"]}) > 0.2, "opostos são instáveis")
	for camada: String in ["formas", "efeitos", "modificadores"]:
		for id: String in Dados.magia[camada]:
			if not Dados.magia[camada][id].pronta: continue
			var chave := camada + "/" + id
			var fonte: bool = Dados.magia[camada][id].get("inicial", false) or chave in ["efeitos/veneno", "efeitos/luz", "formas/feixe"]
			var metades := 0
			for w: String in Dados.mundos:
				for r: Dictionary in Dados.mundos[w].get("runas", []):
					if r.runa == chave: metades += 1
			ok(fonte or metades >= 2, "existe como aprender " + chave, metades)

func t_alquimia() -> void:
	ok(Alquimia.analisar(["erva_verde", "erva_verde"]).resultado == "cura", "erva cura")
	ok(Alquimia.analisar(["flor_roxa", "flor_roxa"]).resultado == "mana", "flor dá mana")
	ok(Alquimia.analisar(["presa_cobrinha", "presa_cobrinha"]).resultado == "veneno", "presa envenena")
	ok(Alquimia.analisar(["cacto_acafrao", "cacto_acafrao"]).resultado == "tonico_calor", "açafrão aquece")
	ok(Alquimia.analisar(["resina", "resina"]).resultado == "oleo_ardente", "resina vira óleo")
	ok(Alquimia.analisar(["erva_verde", "presa_cobrinha"]).resultado in ["explosivo", "lodo"], "vida contra veneno dá errado", Alquimia.analisar(["erva_verde", "presa_cobrinha"]))
	ok(Alquimia.analisar(["erva_verde", "presa_cobrinha", "presa_cobrinha", "presa_cobrinha"]).resultado == "veneno", "errar a proporção vira veneno")
	ok(Alquimia.analisar(["neve", "neve"]).resultado == "tonico_frio", "neve")

## Cogumelo-do-Sonho: achado nos dois mundos, vira elixir, entra na forja e só conta o que faz depois de provado.
func t_cogumelo() -> void:
	ok(Alquimia.analisar(["cogumelo_sonho", "cogumelo_sonho"]).resultado == "sonho", "dois cogumelos viram elixir", Alquimia.analisar(["cogumelo_sonho", "cogumelo_sonho"]))
	ok(Dados.coleta.cogumelo_sonho.get("brilha", false) and float(Dados.material("cogumelo_sonho").natureza.sono) >= 0.4, "brilha no mato e dá sono na lâmina")
	for m: String in ["gaia", "mercurio", "venus"]:
		ok(Dados.mundos[m].estruturas.any(func(e: Dictionary) -> bool: return e.tipo == "gruta"), "gruta em " + m)
		ok(Dados.mundos[m].coleta.any(func(e: Dictionary) -> bool: return e.id == "cogumelo_sonho"), "cogumelo solto em " + m)
	ok(not Caderno.conhece("alquimia", "cogumelo_sonho"), "o diário não conta antes de provar")

func t_vampiro() -> void:
	for m: String in ["gaia", "mercurio", "venus"]:
		ok(Dados.mundos[m].mobs.any(func(g: Dictionary) -> bool: return g.id == "morcego" and g.has("gruta")), "morcego dorme na gruta de " + m)
	var dente := func(tipo: String, parte: String) -> Dictionary: return FabricaItem.novo_item(tipo, {parte: FabricaItem.parte_crua(tipo, parte, "dente_morcego")})
	for t: Array in [["adaga", "lamina"], ["espada", "lamina"], ["cajado", Dados.tipos.cajado.partes[0].id]]:
		ok(FabricaItem.efeito(dente.call(t[0], t[1]), "vampiro") > 0.1, "dente dá sede em " + t[0])
	for t: Dictionary in Dados.tipos.lanca.partes:
		if t.classe == "principal": ok(FabricaItem.efeito(dente.call("lanca", t.id), "vampiro") > 0.1, "dente dá sede na ponta da lança")
	ok(FabricaItem.efeito(FabricaItem.novo_item("adaga", {"lamina": FabricaItem.parte_crua("adaga", "lamina", "minerio_ferro")}), "vampiro") == 0.0, "ferro não bebe")
	ok(FabricaItem.efeito({}, "vampiro") == 0.0, "mão vazia não bebe")
	var a: Dictionary = dente.call("adaga", "lamina")
	ok(FabricaItem.gole(a) <= 8.0 and FabricaItem.FOLEGO_SEDE >= 1.0, "gole tem teto e intervalo", FabricaItem.gole(a))
	ok(not "Vampirismo" in FabricaItem.descrever(a), "a ficha não conta antes de provar")
	Caderno.anotar("forja", "vampirismo", "x")
	ok("Vampirismo" in FabricaItem.descrever(a), "depois de provar, a ficha explica")

func t_loja() -> void:
	var it := FabricaItem.novo_item("espada", {"lamina": FabricaItem.parte_crua("espada", "lamina", "minerio_ferro")})
	Jogo.d.itens.append(it)
	var v := FabricaItem.valor(it)
	ok(v > 5, "peça tem valor", v)
	var cl: Dictionary = Dados.pedidos.clientes[0]
	var conta := func(preco: int) -> int:
		var n := 0
		for i in 200: n += 1 if Loja.avaliar(cl, {"item": it.uid, "preco": preco}).compra else 0
		return n
	var barato: int = conta.call(int(v * 0.5))
	var caro: int = conta.call(int(v * 1.5))
	ok(barato > 190 and caro == 0, "barato vende, caro espanta", [barato, caro])
	it.defeitos = ["torta"]
	ok(not Loja.avaliar(Dados.pedidos.clientes[3], {"item": it.uid, "preco": 1}).compra, "viajante recusa defeito")
	ok(Loja.avaliar(cl, {"item": it.uid, "preco": 1}).compra, "camponês aceita defeito")
	var esc := Materiais.criar_escoria(Materiais.misturar([[Dados.material("minerio_ferro"), 1.0]]), 100, "Ferro")
	ok(Loja.avaliar(Dados.pedidos.clientes[2], {"material": esc, "preco": 5}).compra, "ferreiro compra escória")
	var e := {"item": it.uid, "preco": 20, "valor": v}
	Jogo.d.vitrine.append(e)
	var ouro: int = Jogo.d.ouro
	Loja.vender_exposto(e)
	ok(Jogo.d.ouro == ouro + 20 and Jogo.item(it.uid).is_empty() and Jogo.d.vitrine.is_empty(), "venda move ouro e peça")

func t_pedidos() -> void:
	Pedidos.garantir()
	ok(Jogo.d.pedidos.size() == 3, "mural começa com pedidos", Jogo.d.pedidos.size())
	var p := {"id": "quente", "quem": "x", "dias": 3, "aceito": true}
	Jogo.d.pedidos = [p]
	var frio := FabricaItem.novo_item("espada", {"lamina": FabricaItem.parte_crua("espada", "lamina", "minerio_ferro")})
	ok(Pedidos.motivo_recusa(p, frio) != "", "ferro comum não serve a quem quer calor")
	var q := FabricaItem.novo_item("espada", {"lamina": FabricaItem.parte_crua("espada", "lamina", "chifre_demonio")})
	Jogo.d.itens.append(q)
	ok(Pedidos.entregar(p, q) == "" and Jogo.d.ouro >= 60 and Fama.valor() == 2.0 and float(Jogo.d.reputacao) == 0.0, "entrega paga e dá fama à forja, não à pessoa", [Jogo.d.ouro, Fama.valor()])
	Jogo.d.pedidos = [{"id": "foice", "quem": "x", "dias": 0, "aceito": true}]
	Pedidos.novo_dia()
	ok(not Jogo.d.pedidos.any(func(x: Dictionary) -> bool: return x.id == "foice" and x.aceito), "prazo vencido some")

func t_contratos() -> void:
	Jogo.d.ouro = 100
	ok(Contratos.contratar("mineiro") == "", "contrata")
	ok(Contratos.contratar("herborista") != "", "sem cama não cabe outro")
	Contratos.novo_dia()
	ok(Jogo.qtd("minerio_ferro") >= 0 and Jogo.d.ouro == 48, "salário sai todo dia", Jogo.d.ouro)
	Jogo.d.ouro = 0
	for i in 3: Contratos.novo_dia()
	ok(Jogo.d.contratados.is_empty(), "sem salário vai embora")

## Golpes novos: todo movimento aponta para uma animação que existe, com tempos possíveis.
func t_encomendas() -> void:
	ok(Contratos.contratar("tales") != "" and Contratos.contratar("dora") != "", "sem fama não vem ferreiro bom")
	Jogo.d.ouro = 2000
	ok(Contratos.contratar("aprendiz") == "" and Contratos.onde("nilo") == "gaia", "aprendiz aceita sem fama")
	Jogo.d.forja.fama = 30.0
	ok(Contratos.contratar("dora") != "", "uma bigorna, um ferreiro")
	Contratos.dispensar("aprendiz")
	ok(Contratos.contratar("tales") == "" and Contratos.onde("tales") == "gaia", "contratado muda para perto da forja")
	var precos := []
	for id: String in ["aprendiz", "dora", "tales", "ismene"]: precos.append([Encomendas.ficha(id).nivel, Encomendas.ficha(id).salario, Encomendas.ficha(id).fama])
	ok(range(1, 4).all(func(i: int) -> bool: return precos[i][0] > precos[i - 1][0] and precos[i][1] > precos[i - 1][1] and precos[i][2] > precos[i - 1][2]), "melhor custa mais e pede mais fama", precos)
	# Matéria sai do estoque só quando começa, e o tempo do turno vale.
	Jogo.d.materiais = {"minerio_ferro": 1, "madeira_carvalho": 1}
	Jogo.d.hora = 8.0
	Encomendas.andar()
	ok(Encomendas.pedir("tales", "martelo", "minerio_ferro", "madeira_carvalho", {}, Encomendas.NORMAL) == "", "entra na fila")
	Jogo.d.hora = 9.0; Encomendas.andar()
	ok(Encomendas.falta(Jogo.d.encomendas[0]) != "" and Jogo.qtd("minerio_ferro") == 1, "sem matéria espera e não gasta", Encomendas.falta(Jogo.d.encomendas[0]))
	Jogo.d.materiais.minerio_ferro = 9
	Jogo.d.hora = 9.5; Encomendas.andar()
	ok(Jogo.qtd("minerio_ferro") == 9 - Encomendas.quantos("martelo", "minerio_ferro") and Jogo.qtd("madeira_carvalho") == 0, "ao começar gasta do estoque", Jogo.d.materiais)
	Jogo.d.hora = 12.0; Encomendas.andar()
	var antes: float = Jogo.d.encomendas[0].feitas if not Jogo.d.encomendas.is_empty() else -1.0
	Jogo.d.hora = 12.9; Encomendas.andar()
	ok(antes > 0.0 and is_equal_approx(antes, Jogo.d.encomendas[0].feitas if not Jogo.d.encomendas.is_empty() else -2.0), "no almoço não bate", antes)
	Jogo.dormir()
	ok(Jogo.d.encomendas.is_empty() and Jogo.d.entregas.size() == 1, "dormir conta o resto do turno", [Jogo.d.encomendas.size(), Jogo.d.entregas.size()])
	var it := Encomendas.receber(Jogo.d.entregas[0])
	ok(it.tipo == "martelo" and it.feito_por == "tales" and not Jogo.item(it.uid).is_empty(), "peça entregue vai para a bolsa")
	# Sorte: nunca lendária, mestre melhor que aprendiz, pressa erra mais.
	var media := func(id: String, tipo: String, jeito: int) -> Array:
		var soma := 0.0; var topo := 0; var ruins := 0
		for i in 400:
			var x := Encomendas.fazer(id, {"tipo": tipo, "mat": "minerio_ferro", "cabo": "", "modelo": {}, "jeito": jeito})
			soma += int(x.qualidade); topo = maxi(topo, int(x.qualidade))
			ruins += 0 if x.partes[FabricaItem.id_principal(tipo)].defeitos.is_empty() else 1
		return [soma / 400.0, topo, ruins]
	var a: Array = media.call("aprendiz", "adaga", 1); var b: Array = media.call("dora", "adaga", 1); var c: Array = media.call("ismene", "adaga", 1)
	ok(a[0] < b[0] and b[0] < c[0] and c[1] <= 4, "nível pesa e ninguém faz lenda", [a, b, c])
	var p: Array = media.call("dora", "adaga", 2); var q: Array = media.call("dora", "adaga", 0)
	ok(p[0] < q[0] and p[2] > q[2], "pressa piora, capricho melhora", [p, q])
	ok(not Encomendas.aguenta("aprendiz", "presa_serpente") and Encomendas.aguenta("ismene", "presa_serpente"), "matéria dura pede mão boa")
	# Cansaço rende menos; folga conserta.
	var e: Dictionary = Jogo.d.contratados.tales
	e.cansaco = 1.0; var lento := Encomendas.pique("tales")
	Encomendas.dar_folga("tales")
	ok(Encomendas.pique("tales") > lento and Encomendas.de_folga("tales"), "folga devolve o braço", [lento, Encomendas.pique("tales")])
	for i in 6: Encomendas.pedir("tales", "escudo", "madeira_carvalho", "", {}, 1)
	ok(Encomendas.fila("tales").size() == Encomendas.FILA_MAX, "fila tem limite")
	var u: Dictionary = Jogo.d.encomendas[-1]
	Encomendas.passar_na_frente(u)
	ok(is_same(Encomendas.fila("tales")[0], u), "dá para passar na frente")
	for id: String in Dados.npcs.contratados:
		if not Encomendas.eh_ferreiro(id): continue
		for t: String in Encomendas.ficha(id).sabe: ok(Dados.tipos.has(t) and Encomendas.SERVE.has(Dados.tipos[t].grupo), "%s sabe %s" % [id, t])
		for k: String in ["livre", "batendo", "pronto", "cansado", "triste", "folga", "falta"]: ok(Encomendas.ficha(id).falas.has(k), "%s fala %s" % [id, k])
	Jogo.d.materiais["minerio_ferro"] = 9
	for id: String in Dados.npcs.contratados:
		if Encomendas.eh_ferreiro(id):
			for t: String in Encomendas.ficha(id).sabe: ok(ModeloArma.malha(Encomendas.fazer(id, {"tipo": t, "mat": "minerio_ferro", "cabo": "madeira_carvalho", "modelo": {}, "jeito": 1})).get_surface_count() > 0, "malha de " + t)

func t_dicas() -> void:
	ok(DicasForja.escolher("montar", {"minerio_ferro": 1.0}) == "" and DicasForja.escolher("bigorna", {"minerio_ferro": 1.0}) == "", "no começo ninguém entrega nada")
	Jogo.d.materiais = {"dente_morcego": 3}
	Jogo.d.uso.forja = 45.0
	ok(DicasForja.escolher("montar", {}) == "dente_bastao", "dente na bolsa e prática lembram bastão", DicasForja.escolher("montar", {}))
	ok(not DicasForja.serve(Dados.dicas.dente_bebe, "montar", {}), "quem nunca caçou morcego não ouve do vampirismo")
	Caderno.anotar("bicho", "morcego", "x")
	ok(DicasForja.serve(Dados.dicas.dente_bebe, "montar", {}), "depois de caçar, ouve")
	Caderno.anotar("forja", "vampirismo", "x")
	ok(not DicasForja.serve(Dados.dicas.dente_bebe, "montar", {}), "quem já descobriu não precisa")
	Jogo.d.receitas = {"martelo": {}}
	ok(not DicasForja.serve(Dados.dicas.dente_bastao, "montar", {}), "já fez bastão, a dica cala")
	Jogo.d.materiais = {}
	ok(not DicasForja.serve(Dados.dicas.dente_no_miolo, "acabar", {}), "sem o material, nada")
	Jogo.d.uso.forja = 9999.0
	var x := DicasForja.new()
	add_child(x)
	x.canto(true)
	for i in 400: x.andar(0.05, "bigorna", {"minerio_ferro": 1.0}, true)
	ok(Jogo.d.dicas.size() in [1, 2] and Jogo.d.dicas.values().max() == 1, "uma de cada vez, sem repetir na visita", Jogo.d.dicas)
	x.mudou_de_fase()
	for i in 20: x.andar(0.05, "", {}, true)
	ok(not x.visible, "some sozinha")
	Jogo.opcoes.dicas = false
	var n: int = Jogo.d.dicas.size()
	for i in 600: x.andar(0.05, "tempera", {"minerio_ferro": 1.0}, true)
	ok(Jogo.d.dicas.size() == n and not x.visible, "desligada, cala")
	Jogo.opcoes.dicas = true
	x.queue_free()
	for id: String in Dados.dicas:
		var d: Dictionary = Dados.dicas[id]
		ok(d.texto.length() <= 72, "dica curta: " + id, d.texto.length())
		ok(d.fase.all(func(f: String) -> bool: return f in TelaForja.FALA) and float(d.xp) >= 20.0, "fase e prática: " + id)
		for m: String in d.get("tem", []): ok(Dados.materiais.has(m), "material existe: " + m)
		for t: String in d.get("falta", []): ok(Dados.tipos.has(t), "peça existe: " + t)

func t_golpes() -> void:
	for f: String in Dados.movimentos:
		var lista: Array = Dados.movimentos.comum.values() if f == "comum" else []
		if f != "comum":
			var b: Dictionary = Dados.movimentos[f].modos.base
			lista = b.leves + [b.pesado]
			for k: String in ["ritmo", "perfeito"]: if b.has(k): lista.append(b[k])
		for g: Dictionary in lista:
			ok(Animador.ACOES.has(str(g.anim).trim_suffix("~")) and float(g.ativo[0]) < float(g.ativo[1]) and float(g.ativo[1]) <= float(g.dur), "%s: golpe %s possível" % [f, g.anim])
	var it := FabricaItem.inicial("martelo_hefesto", Dados.forja.inicial.martelo_hefesto)
	ok(Combate.familia(it) == "martelo" and Combate.familia({}) == "adaga", "família pelo que está na mão")
	var m := Combate.golpes_da_arma(it)
	for k: String in ["leves", "ritmo", "pesado", "perfeito", "aereo", "mergulho", "investida", "contra"]: ok(m.has(k), "martelo tem " + k)
	ok(float(m.perfeito.mult) > float(m.pesado.mult) and float(m.mergulho.mult) > float(m.aereo.mult), "acertar o ponto e mergulhar valem mais")
	# A pancada do alto: o que a arma carrega decide a explosão.
	ok(Explosao.tipo({}, {}) == "terra" and Explosao.tipo(it, {"golpes": 3, "slime": true, "nat": "", "forca": 0.0}) == "slime", "sem natureza levanta terra; untada de slime espirra slime")
	for n: String in ["fogo", "veneno", "gelo", "eletrico", "sagrado", "demoniaco"]:
		ok(Explosao.tipo(it, {"golpes": 3, "slime": false, "nat": n, "forca": 0.8}) == n and Explosao.cores(n, it, {}).size() == 2, "explosão de " + n)
	ok(float(m.mergulho.raio) > float(m.aereo.raio) and float(m.aereo.raio) <= 2.5, "a explosão comum é pequena e a forte alcança mais")
	ok(Conquistas.bonus("contra_auto") == 0.0, "contra-ataque automático começa escondido")
	for i in 29: Conquistas.contar("contras")
	ok(Conquistas.bonus("contra_auto") == 0.0, "29 respostas ainda não")
	Conquistas.contar("contras")
	ok(Conquistas.bonus("contra_auto") == 1.0 and Caderno.conhece("conquista", "resposta"), "30 respostas: o corpo aprende e o diário conta")
	var v0 := Evolucao.vel_correr(); var p0 := Evolucao.janela_aparar(); var d0 := Evolucao.tempo_rolar()
	Evolucao.praticar("corrida", 900); Evolucao.praticar("aparo", 30); Evolucao.praticar("desvio", 60)
	ok(Evolucao.vel_correr() > v0 and Evolucao.janela_aparar() > p0 and Evolucao.tempo_rolar() < d0, "correr, aparar e desviar melhoram com o uso")

func t_conquistas() -> void:
	for i in 99: Conquistas.contar("mortes_dodo")
	ok(Conquistas.bonus("dano_contra_dodo") == 0.0, "99 dodôs ainda não")
	Conquistas.contar("mortes_dodo")
	ok(Conquistas.bonus("dano_contra_dodo") == 0.7, "100 dodôs: +70%")
	Conquistas.contar("dano_sofrido", 300)
	ok(Evolucao.reducao_dano() >= 0.15, "Pele de Couro protege de verdade")
	var a := Evolucao.nivel("forja")
	Evolucao.praticar("forja", 50)
	ok(Evolucao.nivel("forja") > a, "forjar melhora a mão")

## Corpo: simétrico, fora do chão em toda ação, pé de apoio parado e transições sem salto.
func t_corpo() -> void:
	var raiz := Node3D.new()
	add_child(raiz)
	var mart := FabricaItem.inicial("martelo_hefesto", Dados.forja.inicial.martelo_hefesto)
	for ap: Dictionary in [{"cabelo": 0, "faixa": "#223566", "roupa": "#4b423e", "pele": "#d8a47c", "cor_cabelo": "#111111"}, {"cabelo": 1, "roupa": "#4b423e", "pele": "#d8a47c", "cor_cabelo": "#111111"}]:
		var quem := "heroi" if ap.has("faixa") else "morador"
		var acoes := ["rolar", "aparar", "dano", "caido", "sentado"]
		if quem == "heroi": acoes.append("derrubado")
		acoes.append_array(Animador.ACOES.keys())
		for a: String in acoes:
			var b := ModeloHumano.new()
			raiz.add_child(b)
			b.montar(ap)
			for l: String in ["braco", "ante", "mao", "coxa", "canela", "pe"]:
				var d: Vector3 = b.j[l + "_d"].position; var e: Vector3 = b.j[l + "_e"].position
				if a == "rolar": ok(d.is_equal_approx(e * Vector3(-1, 1, 1)), "%s: %s simétrico" % [quem, l], [d, e])
			if a == "rolar":
				var mi := MeshInstance3D.new()
				mi.mesh = ModeloArma.malha(mart)
				b.mao_d.add_child(mi)
				b.animador.comp = mi.mesh.get_aabb().end.y; b.animador.folga = clampf(mi.mesh.get_aabb().size.x * 0.45, 0.02, 0.15)
			b.animador.empunha = "martelo"
			var golpe := a in ["corte_d", "corte_e", "vertical", "estocada", "giro", "disparo", "redemoinho", "ascendente", "investida", "contra", "aereo", "mergulho"]
			for i in 30: b.animar("parado", 0.0, 1 / 60.0)
			var baixo := 9.0; var salto := 0.0; var ant: Vector3 = b.j.cabeca.global_position
			for i in 45:
				if i < 36: b.animar("golpe" if golpe else a, 0.0, 1 / 60.0, i / 35.0, a)
				else: b.animar("parado", 0.0, 1 / 60.0)
				if i % 3 == 0: baixo = minf(baixo, MedirCorpo.mais_baixo(b))
				salto = maxf(salto, ant.distance_to(b.j.cabeca.global_position))
				ant = b.j.cabeca.global_position
			# No rolamento do herói a conta inclui o martelo na mão, que raspa a grama por 3 quadros (o corpo fica em 1 cm).
			# No ar o chão está longe; quem gira inteiro anda mais com a cabeça.
			if not a in ["aereo", "mergulho"]: ok(baixo > ((-0.05 if a == "rolar" else -0.03) if quem == "heroi" else -0.06), "%s: %s não entra no chão" % [quem, a], baixo)
			ok(salto < (0.50 if a == "mergulho" else 0.38 if a in ["rolar", "mergulho", "redemoinho", "contra"] else 0.24), "%s: %s sem tranco" % [quem, a], salto)
			b.free()
		for v: float in [1.2, 1.7, 3.6, 6.6]:
			var b := ModeloHumano.new()
			raiz.add_child(b)
			b.montar(ap)
			var pior := _escorrega(b, v)
			# Todos usam os mesmos clipes. Perna mais curta que a do herói, a 6,6 m/s, passa um pouco do limite dele.
			ok(pior < (0.016 if quem == "morador" and v > 6.0 else 0.010), "%s a %.1f m/s: pé de apoio não escorrega (média)" % [quem, v], pior)
			b.free()
	raiz.free()

## A pele do ferreiro não estica: vértice por vértice, em todas as ações. Limites: 9 cm e 3 vezes o tamanho.
func t_pele() -> void:
	var b := ModeloHumano.new()
	add_child(b)
	b.montar({"cabelo": 0, "faixa": "#223566", "roupa": "#4b423e", "pele": "#d8a47c", "cor_cabelo": "#111111"})
	var pl := MedirCorpo.pele(b)
	var esq: Skeleton3D = pl.mi.get_node(pl.mi.skeleton)
	var solto := []; var cabeca := []
	for i in pl.v.size():
		var ponto: Vector3 = pl.v[i]
		for k in 4:
			var w: float = pl.ps[i * 4 + k]
			if w < 0.02: continue
			var osso := esq.get_bone_name(pl.mi.skin.get_bind_bone(pl.os[i * 4 + k]) if pl.mi.skin.get_bind_bone(pl.os[i * 4 + k]) >= 0 else esq.find_bone(pl.mi.skin.get_bind_name(pl.os[i * 4 + k])))
			if osso.begins_with("mao") or osso.begins_with("dedos"):
				if absf(ponto.x) < 0.25: solto.append(ponto)
			if ponto.y > 1.56 and osso != "cabeca": cabeca.append(ponto)
	ok(solto.is_empty(), "camisa e avental não grudam na mão", solto.slice(0, 3))
	ok(cabeca.is_empty(), "bandana e cabelo só seguem a cabeça", cabeca.slice(0, 3))
	for a: Array in Esticar.lista():
		var pior: Array = Esticar.medir(b, pl, a)
		ok(pior[0] < 0.115 and (pior[1] < 3.0 or pior[0] < 0.06), "%s %s: pele não estica" % [a[0], a[2]], pior)
	# O medidor precisa acusar o defeito: aqui, a escultura presa aos ossos sem a pose de nascença.
	var ruim: Skin = pl.mi.skin.duplicate()
	for i in ruim.get_bind_count(): ruim.set_bind_pose(i, esq.get_bone_global_rest(ruim.get_bind_bone(i) if ruim.get_bind_bone(i) >= 0 else esq.find_bone(ruim.get_bind_name(i))).affine_inverse())
	pl.mi.skin = ruim
	var quebrada: Array = Esticar.medir(b, pl, ["parado", 0.0, ""])
	ok(quebrada[0] > 0.09, "o medidor acusa a pele quebrada", quebrada)
	b.free()

## Todos os moradores e três sorteios de cada tipo de freguês: peso, corpo inteiro, ofício e passada.
func t_gente() -> void:
	var raiz := Node3D.new()
	add_child(raiz)
	var lista: Array = []
	for id: String in Dados.npcs.moradores: lista.append([Dados.npcs.moradores[id].nome, Dados.npcs.moradores[id].visual, str(Dados.npcs.moradores[id].get("oficio", ""))])
	for t: Dictionary in Dados.pedidos.clientes:
		for s in 3: lista.append(["%s %d" % [t.nome, s], Cliente.visual_de(t, s * 7919 + 13), "conversar"])
	var fatia := _arg("fatia").split("/")
	for n in lista.size():
		if fatia.size() == 2 and n % int(fatia[1]) != int(fatia[0]): continue
		var q: Array = lista[n]
		var b := ModeloHumano.new()
		raiz.add_child(b)
		b.montar(q[1])
		Npc.preparar(b, q[1])
		var ms: Array = b.find_children("*", "MeshInstance3D", true, false)
		var perto: int = ms[0].mesh.surface_get_array_index_len(0) / 3; var longe: int = ms[1].mesh.surface_get_array_index_len(0) / 3
		ok(perto < 7500 and longe < 2600 and longe < perto * 0.52, "%s: peso perto e longe" % q[0], [perto, longe])
		var sao := true
		for p: Vector3 in ms[0].mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]: sao = sao and p.is_finite() and p.length() < 3.0
		ok(sao, "%s: malha sã" % q[0])
		var alt: float = float(q[1].get("altura", 1.75))
		var topo: float = b.j.cabeca.global_position.y + 0.28 * b.j.cabeca.scale.y
		ok(absf(topo - alt) < 0.14, "%s: altura pedida" % q[0], [topo, alt])
		for a: String in ("parado conversar " + q[2]).split(" ", false):
			var baixo := 9.0; var salto := 0.0
			b.animador.tempo = 0.0      # começo fixo: o pior instante do ciclo sempre entra na conta
			for i in 60: b.animar(a, 0.0, 1 / 60.0)
			var ant: Vector3 = b.j.cabeca.global_position
			for i in 120:
				b.animar(a, 0.0, 1 / 60.0)
				baixo = minf(baixo, MedirCorpo.mais_baixo(b, ms[0]))   # todo quadro: a ponta da ferramenta passa depressa
				salto = maxf(salto, ant.distance_to(b.j.cabeca.global_position)); ant = b.j.cabeca.global_position
			ok(baixo > -0.05, "%s: %s não entra no chão" % [q[0], a], baixo)
			ok(salto < 0.09, "%s: %s sem tranco" % [q[0], a], salto)
		var desliza := _escorrega(b, 1.5)
		ok(desliza < 0.010, "%s: anda sem deslizar" % q[0], desliza)
		b.free()
	raiz.free()

## Quanto o pé de apoio anda no chão, no pior quadro, em metros.
func _escorrega(b: ModeloHumano, v: float) -> float:
	if b.animador is AnimadorClipes: return _escorrega_clipe(b, v)
	var pior := 0.0; var ult := [Vector3.INF, Vector3.INF]
	for i in 200:
		b.position.z -= v / 60.0
		b.animar("andar", v, 1 / 60.0)
		if i < 80: continue
		for k in 2:
			var o := Animador.PD if k == 0 else Animador.PE
			var q: Vector3 = b.j["pe_d" if k == 0 else "pe_e"].global_transform * Vector3(0, -float(b.animador.med.altura), -float(b.animador.med.ponta) * 0.86)
			if b.animador._contato[k] > 0.5 and b.animador._pose[o + 3] > 0.0:
				if ult[k] != Vector3.INF: pior = maxf(pior, Vector2(q.x - ult[k].x, q.z - ult[k].z).length())
				ult[k] = q
			else: ult[k] = Vector3.INF
	return pior

## Nos clipes o apoio não está escrito na pose: é a sola encostada no chão. Devolve a média por quadro
## de apoio, porque o quadro em que o pé chega e o em que sai ainda andam.
func _escorrega_clipe(b: ModeloHumano, v: float) -> float:
	var ant := [Vector3.INF, Vector3.INF]; var soma := 0.0; var n := 0
	for i in 260:
		b.position.z -= v / 60.0
		b.animar("andar", v, 1 / 60.0)
		if i < 80: continue
		for k in 2:
			var t: Transform3D = b.j["pe_d" if k == 0 else "pe_e"].global_transform
			var q: Vector3 = t.origin + (b.animador as AnimadorClipes)._sola(t.basis.orthonormalized(), b.j["ponta_d" if k == 0 else "ponta_e"].quaternion)
			if q.y < 0.012:
				if ant[k] != Vector3.INF and ant[k].distance_to(q) < 0.15: soma += Vector2(q.x - ant[k].x, q.z - ant[k].z).length(); n += 1
				ant[k] = q
			else: ant[k] = Vector3.INF
	return soma / n if n > 20 else 9.0

## Morador sente, lembra e perdoa; criança nunca é ferida; ninguém morre.
func t_reacao() -> void:
	Jogo.nova_partida(-1, "Teste", {})
	Jogo.d.ouro = 500
	for nid: String in Dados.npcs.moradores:
		var f := Gente.perfil(nid)
		ok(f.has_all(["traco", "coragem", "paciencia", "desejo", "medo", "inventario", "relacoes", "reage", "gritos", "perdoa"]), nid + ": personalidade completa")
		ok((f.reage == "crianca") == (Dados.npcs.moradores[nid].visual.idade == "crianca"), nid + ": só criança reage como criança")
		ok(f.reage in Reacao.LUTAM or Reacao.CORRE.has(f.reage), nid + ": reação conhecida", f.reage)
	Gente.lembrar("marta", "bateu"); Gente.lembrar("marta", "bateu")
	ok(Gente.relacao("marta") == -36.0 and Gente.estado("marta").memoria.size() == 1 and Gente.contar("marta", "bateu") == 2, "memória soma no mesmo dia")
	ok("magoada" in Gente.sentimento("marta") and Gente.desconto("marta") < 0.0, "magoada cobra mais")
	var ouro := int(Jogo.d.ouro); var custo := Gente.preco_desculpa("marta")
	ok(Gente.pedir_desculpa("marta") and int(Jogo.d.ouro) == ouro - custo and Gente.relacao("marta") > -5.0, "desculpa custa e cura")
	ok(Gente.presente("marta") == "", "sem presente na bolsa")
	Jogo.dar("fibra", 1, true)
	Gente.dar_presente("marta", Gente.presente("marta"))
	ok(Gente.relacao("marta") > 15.0 and Gente.presente("marta") == "" and Jogo.qtd("fibra") == 0, "presente querido, um por dia")
	Gente.estado("dona_cora").fechada_ate = Gente.agora() + 10.0
	ok(Gente.fechada("dona_cora"), "loja fechada")
	Gente.estado("bran").relacao = -50.0
	Gente.virar_o_dia()
	ok(Gente.relacao("bran") > -50.0 and Gente.relacao("bran") < -40.0, "a mágoa esfria aos poucos", Gente.relacao("bran"))
	for i in 30: Gente.lembrar("bran", "bateu"); Jogo.d.dia = int(Jogo.d.dia) + 1
	ok(Gente.relacao("bran") == -100.0 and Gente.estado("bran").memoria.size() <= 12, "limites da relação e da memória")

## Mesa de madeira: corte vira forma, precisão vira qualidade, projeto aprendido libera o dado.
func t_marcenaria() -> void:
	Jogo.d.materiais = {}
	var ps := Marcenaria.projetos()
	for k: String in ps:
		var p: Dictionary = ps[k]
		for q: String in p.partes:
			ok(not p.has("tipo") or not Dados.parte(p.tipo, q).is_empty(), k + ": parte existe", q)
			for a: String in p.partes[q][0]: ok(Dados.materiais.has(a) or Dados.materiais.values().any(func(m: Dictionary) -> bool: return m.tipo == a), k + ": aceita algo que existe", a)
	ok(MesaDeCorte.nota(3.0) > 0.98 and MesaDeCorte.nota(20.0) < 0.80 and MesaDeCorte.nota(80.0) == 0.0, "nota do corte")
	ok(Marcenaria.qualidade_da_mao(1.0) == 4 and Marcenaria.qualidade_da_mao(0.6) == 2 and Marcenaria.qualidade_da_mao(0.0) == 1, "precisão vira qualidade")
	for m: String in ["madeira_carvalho", "fibra", "couro_javali", "runa_brasa", "dente_morcego", "gosma", "pena_dodo", "pe_coelho", "corrente", "sangue_morcego", "minerio_ferro"]: Jogo.dar(m, 20, true)
	var mats := {"bracos": "madeira_carvalho", "corda": "fibra", "empunhadura": "couro_javali"}
	ok(Marcenaria.da_para(ps.arco_longo, mats) and Marcenaria.pagar(ps.arco_longo, mats) and Jogo.qtd("madeira_carvalho") == 16 and Jogo.qtd("fibra") == 18, "paga o material certo")
	var longo: Dictionary = Marcenaria.montar(ps.arco_longo, mats, 3).item; var curto: Dictionary = Marcenaria.montar(ps.arco_curto, mats, 3).item
	ok(float(longo.atributos.dano) > float(curto.atributos.dano) and float(longo.atributos.vel) < float(curto.atributos.vel), "longo bate mais, curto é mais ligeiro")
	ok("Longo" in longo.nome and ModeloArma.comprimento(longo) > ModeloArma.comprimento(curto) * 1.5, "arco longo é longo", longo.nome)
	ok(ModeloArma.malha(longo) != null and ModeloArma.malha(curto, false) != null, "arcos têm malha")
	var fogo: Dictionary = Marcenaria.montar(ps.flecha, {"ponta": "runa_brasa", "haste": "madeira_carvalho", "pena": "pena_dodo"}, 3).item
	ok(float(FabricaItem.naturezas_golpe(fogo).get("fogo", 0.0)) > 0.3 and int(fogo.municao) == 20, "ponta de brasa queima")
	var dente: Dictionary = Marcenaria.montar(ps.flecha, {"ponta": "dente_morcego", "haste": "madeira_carvalho", "pena": "pena_dodo"}, 3).item
	ok(FabricaItem.efeito(dente, "vampiro") > 0.2, "ponta de dente bebe")
	var visgo: Dictionary = Marcenaria.montar(ps.flecha, {"ponta": "gosma", "haste": "madeira_carvalho", "pena": "pena_dodo"}, 3).item
	ok(FabricaItem.efeito(visgo, "gruda") > 0.0, "ponta de gosma gruda")
	var coelho: Dictionary = Marcenaria.montar(ps.colar_coelho, {"base": "pe_coelho", "cordao": "corrente"}, 3).item
	ok("Coelho" in coelho.nome and FabricaItem.efeito(coelho, "sorte") > 0.0, "colar pé de coelho dá sorte", coelho.nome)
	var vamp: Dictionary = Marcenaria.montar(ps.colar_vampirico, {"base": "dente_morcego", "pedra": "sangue_morcego", "cordao": "corrente"}, 3).item
	ok(vamp.identidade == "colar_vampirico", "colar vampírico reconhecido", vamp.nome)
	var solta := Marcenaria.montar(ps.cabo_martelo, {"cabo": "madeira_carvalho"}, 4)
	ok(solta.has("parte") and solta.parte.parte == "cabo", "cabo sai solto")
	ok(not Marcenaria.conhece("arco_longo"), "ainda não sabe")
	Marcenaria.aprender("arco_longo", "Arco Longo", 3, mats)
	ok(Marcenaria.conhece("arco_longo") and Marcenaria.melhor("arco_longo") == 3 and Caderno.conhece("projeto", "arco_longo"), "aprendeu e anotou no Diário")
	var vistos := {}
	for i in 400:
		var r := Marcenaria.rolar(3, mats)
		vistos[r.q] = true
		ok(int(r.q) <= 3 and int(r.q) >= 1, "o dado respeita o teto", r)
	ok(vistos.size() == 3, "o dado varia", vistos)
	ok(Marcenaria.rolar(4, mats, 20).q == 4 and Marcenaria.rolar(5, mats, 20).q == 4, "vinte puro chega ao teto, nunca à lendária")
	ok(Marcenaria.rolar(4, mats, 1).defeito != "" and Marcenaria.rolar(4, mats, 20).traco != "", "um traz defeito, vinte traz característica")
	var t: Dictionary = Marcenaria.montar(ps.arco_curto, mats, 3, {}, [], "certeira").item
	ok(float(t.atributos.dano) > float(curto.atributos.dano), "característica muda a peça")
	var esp := FabricaItem.novo_item("espada", {"lamina": FabricaItem.parte_crua("espada", "lamina", "minerio_ferro")})
	Receitas.lembrar(esp)
	var pr := Marcenaria.da_receita("espada")
	ok(pr.partes.lamina[0] == ["metal"] and int(pr.partes.lamina[1]) >= 1 and Marcenaria.montar(pr, {"lamina": "minerio_ferro"}, 2).has("item"), "espada também sai de memória")

## Vênus: Chipre em arma e armadura, flores, ciúme e o projeto do bumerangue.
func t_venus() -> void:
	var faca := FabricaItem.novo_item("adaga", {"lamina": FabricaItem.parte_crua("adaga", "lamina", "chipre")})
	var peito := FabricaItem.novo_item("peitoral", {"placa": FabricaItem.parte_crua("peitoral", Dados.tipos.peitoral.partes[0].id, "chipre")}) if Dados.tipos.peitoral.partes[0].id == "placa" else FabricaItem.novo_item("peitoral", {Dados.tipos.peitoral.partes[0].id: FabricaItem.parte_crua("peitoral", Dados.tipos.peitoral.partes[0].id, "chipre")})
	ok(FabricaItem.efeito(faca, "amizade") > 0.0 and FabricaItem.efeito(faca, "coracao") == 0.0, "arma de Chipre faz amizade")
	ok(FabricaItem.efeito(peito, "coracao") > 0.0, "armadura de Chipre bate feito coração")
	ok(Dados.mobs.fofuo.imune and Dados.mobs.javali.de == "ares", "Fofúo imune, javali é de Ares")
	var pr: Dictionary = Marcenaria.projetos().bumerangue
	ok(pr.pede == "bananarangue", "bumerangue só depois do macaco")
	ok(not "dar_consumivel(\"bumerangue\"" in FileAccess.get_file_as_string("res://scripts/mundos/forja_casa.gd"), "o baú da forja não dá bumerangue")
	ok(Jogador.MAX_BUMES == 5, "cinco bumerangues no ar, no máximo")
	for nuc: String in ["cogumelo", "flor_roxa", "gema_sol", "minerio_ferro"]:
		var caj := FabricaItem.novo_item("cajado", {"nucleo": FabricaItem.parte_crua("cajado", "nucleo", nuc), "haste": FabricaItem.parte_crua("cajado", "haste", "madeira_carvalho")})
		ok(ModeloArma.malha(caj).get_aabb().size.y > 1.5, "cajado comprido de " + nuc, ModeloArma.malha(caj).get_aabb().size)
	for q: Array in [["peitoral", "minerio_ferro"], ["peitoral", "couro_javali"], ["elmo", "minerio_ferro"], ["elmo", "pele_javali"], ["sandalias", "couro_javali"], ["escudo", "minerio_ferro"], ["escudo", "madeira_carvalho"], ["escudo", "presa_javali"]]:
		var id := FabricaItem.id_principal(q[0])
		var pc := FabricaItem.novo_item(q[0], {id: FabricaItem.parte_crua(q[0], id, q[1])})
		ok(ModeloArma.vitrine(pc).get_faces().size() > 300, "peça pronta na bolsa: %s de %s" % q)
	for m: String in ["madeira_rosada", "presa_javali", "minerio_ferro", "gosma", "chipre", "bananarangue", "garra_dodo"]:
		var it := FabricaItem.novo_item("bumerangue", {"corpo": FabricaItem.parte_crua("bumerangue", "corpo", m)})
		ok(ModeloArma.malha(it).get_surface_count() == 1 and float(it.atributos.dano) > 3.0, "bumerangue de " + m, it.nome)
		ok(Marcenaria.aceita(pr.partes.corpo[0], m), "a mesa aceita " + m)
	ok(Combate.golpes_da_arma(FabricaItem.novo_item("bumerangue", {"corpo": FabricaItem.parte_crua("bumerangue", "corpo", "presa_javali")})).leves[0].projetil, "bumerangue voa")
	var amores: Array = Dados.npcs.moradores.keys().filter(func(n: String) -> bool: return Dados.npcs.moradores[n].has("flor"))
	ok(amores.size() == 4, "quatro amores", amores)
	for n: String in amores:
		var d: Dictionary = Dados.npcs.moradores[n]
		ok(d.visual.idade == "adulto" and d.flor in Par.FLORES and Par.AJUDA.has(d.ajuda) and d.mundo == "venus", n + ": adulto, flor e ajuda")
	Jogo.d.pares = []; Jogo.d.companhia = ""; Jogo.d.npcs = {}
	for f: String in Par.FLORES: Jogo.dar(f, 9, true)
	Par.dar_flor("helena", "lirio_perola")
	ok(not Par.eh("helena") and Gente.relacao("helena") > 0.0, "flor errada só agrada")
	Par.dar_flor("anteu", "narciso_mel")
	ok(Par.eh("anteu") and Gente.relacao("anteu") > 30.0, "flor certa vira par")
	Par.dar_flor("helena", "rosa_carmim")
	ok(not Par.eh("helena"), "ciumenta não aceita dividir")
	Par.dar_flor("nereu", "lirio_perola")
	ok(Par.eh("nereu") and Par.eh("anteu"), "dois tranquilos cabem")
	Jogo.d.pares = ["helena"]; Gente.estado("helena").relacao = 20.0
	Par.dar_flor("nereu", "lirio_perola")
	Par.terminar("nereu"); Gente.estado("helena").relacao = 20.0
	Par.dar_flor("anteu", "narciso_mel")
	ok(not Par.eh("helena") and Par.eh("anteu"), "ciúme derruba a relação e acaba", Gente.relacao("helena"))
	Par.chamar("anteu"); Jogo.d.mundo = "mercurio"
	ok(Contratos.onde("anteu") == "mercurio", "quem acompanha viaja junto")
	ok(Par.mimo("anteu") != "" and Par.mimo("anteu") == "", "um mimo por dia")
	Gente.estado("anteu").relacao = -10.0; Par.virar_o_dia()
	ok(not Par.eh("anteu") and Par.companhia() == "", "relação ruim termina")
	Jogo.d.mundo = "gaia"

func _de(tipo: String, mats: Dictionary, q := 3) -> Dictionary:
	var it := Criativo.pegar(Criativo.monta(tipo, mats, q))
	Jogo.d.equipado[Dados.tipos[tipo].espaco] = it.uid
	return it

func t_sorte() -> void:
	var base := Sorte.desvio_do_jogador()
	ok(base > 0.0 and base < 0.10, "novato quase não desvia sozinho", base)
	var lebre: Dictionary = Dados.mobs.lebre
	var limpo := Sorte.desvio_do_bicho(lebre, {})
	ok(limpo > 0.3, "lebre é difícil de acertar", limpo)
	ok(Dados.mobs.lebre.queda[0][0] == "pe_coelho" and float(Dados.mobs.lebre.queda[0][1]) == 1.0, "matar coelho sempre dá a pata")
	ok(Sorte.queda(0.5) == 0.5 and Sorte.brinde() == 0, "sem colar, queda normal")
	var colar := _de("amuleto", {"base": "pe_coelho", "cordao": "corrente"})
	ok(FabricaItem.efeito(colar, "sorte") > 0.0, "pata e corrente dão sorte", colar.efeitos)
	ok(is_equal_approx(Sorte.desvio_do_jogador() - base, Sorte.BONUS), "sorte soma 20% de desvio")
	ok(is_equal_approx(limpo - Sorte.desvio_do_bicho(lebre, {}), Sorte.BONUS), "sorte tira 20% do desvio do bicho")
	ok(is_equal_approx(Sorte.queda(0.5), 0.65) and Sorte.queda(0.9) == 1.0, "mais queda, com teto")
	var brindes := 0
	for i in 400: brindes += Sorte.brinde()
	ok(brindes > 60 and brindes < 140, "um brinde a cada quatro", brindes)
	Jogo.d.uso["desvio"] = 999999.0
	ok(Sorte.desvio_do_jogador() <= Sorte.TETO, "teto de desvio", Sorte.desvio_do_jogador())
	for m: String in Dados.mobs: if Dados.mobs[m].has("vida"): ok(Sorte.desvio_do_bicho(Dados.mobs[m], {}) <= 0.5, "ninguém é intocável: " + m)

func t_nivel() -> void:
	ok(Nivel.em("gaia", 0.0) == 1 and Nivel.em("gaia", 200.0) == 4 and Nivel.em("mercurio", 0.0) == 5 and Nivel.em("venus", 60.0) == 11, "nível por mundo e distância")
	for m: String in Dados.mobs:
		var b: Dictionary = Dados.mobs[m]
		if not b.has("vida"): continue
		var antes := 0.0
		for n in range(1, 13):
			var v := Nivel.vestir(b, n)
			ok(float(v.vida) >= antes and float(v.vida) >= float(b.vida) and float(v.dano) >= float(b.dano), "%s sobe com o nível %d" % [m, n], v.vida)
			antes = v.vida
		ok(Nivel.vestir(b, 3, true).vida > Nivel.vestir(b, 5).vida or b.get("chefe", false), "veterano aguenta mais que o comum dois níveis acima: " + m)
	var martelo := float(FabricaItem.inicial("martelo_hefesto", Dados.forja.inicial.martelo_hefesto).atributos.dano)
	ok(is_equal_approx(martelo, 13.0), "martelo de Hefesto continua 13", martelo)
	for m: String in ["slime", "javali", "goblin"]: ok(Nivel.vestir(Dados.mobs[m], 1).vida / martelo > 2.9, m + " de nível 1 não cai em dois toques")
	ok(Nivel.defesa(1) == 1.0 and Nivel.defesa(11) > 0.7, "defesa leve")
	ok(Nivel.treino(1) == 4.0 and Nivel.treino(6) > 8.0 and Nivel.brinde(5) == 1, "treino e queda sobem")
	ok(Dados.mobs.goblin.vida == 15 and Dados.mobs.dodo.vida == 19, "a base de referência não muda")

func t_furto() -> void:
	var g: Dictionary = Dados.mobs.goblin
	ok(int(g.vida) == 15 and float(g.desvio) > float(Dados.mobs.javali.desvio) * 4.0 and float(g.vel) > float(Dados.mobs.javali.vel), "goblin: 15 de vida, rápido e liso")
	var martelo := FabricaItem.inicial("martelo_hefesto", Dados.forja.inicial.martelo_hefesto); Jogo.d.itens.append(martelo)
	var vestida := _de("espada", {"lamina": "minerio_ferro"})
	var solta := Criativo.pegar(Criativo.monta("adaga", {"lamina": "minerio_ferro"}, 2))
	var exposta := Criativo.pegar(Criativo.monta("adaga", {"lamina": "minerio_ferro"}, 2)); Jogo.d.vitrine = [{"item": exposta.uid}]
	ok(Goblin.levaveis().map(func(i: Dictionary) -> int: return int(i.uid)) == [int(solta.uid)], "só leva o que está solto na bolsa")
	Jogo.dar("minerio_ferro", 7, true); Jogo.dar("fibra", 1, true)
	for n: int in [1, 2, 3, 4]:
		var antes := [Jogo.d.itens.size(), Jogo.qtd("minerio_ferro"), Jogo.qtd("fibra")]
		var f := Goblin.furtar(n)
		var q: int = f.itens.size() + f.materiais.size()
		ok(q == mini(n, 3), "leva %d" % n, f)
		ok(Goblin.nomes(f) != "", "diz o que levou")
		f.mundo = "gaia"; f.pos = [10, 10]; Jogo.d.furtos.append(f)
		ok(Minimapa.furtos("gaia").size() == 1 and Minimapa.furtos("mercurio").is_empty(), "marca só no mundo certo")
		Goblin.devolver(f)
		ok([Jogo.d.itens.size(), Jogo.qtd("minerio_ferro"), Jogo.qtd("fibra")] == antes and Jogo.d.furtos.is_empty(), "matar o mesmo goblin devolve tudo")
	var faca := Lendas.criar("goblin")
	var base: Dictionary = Combate.golpes_da_arma(Criativo.monta("adaga", {"lamina": "minerio_ferro"}, 3))
	var gp: Dictionary = Combate.golpes_da_arma(faca)
	var soma := func(l: Array) -> float: return l.reduce(func(s: float, x: Dictionary) -> float: return s + float(x.dur), 0.0) / l.size()
	ok(gp.leves.size() == 5 and soma.call(gp.leves) < soma.call(base.leves), "faca do goblin corta mais rápido")
	ok(gp.pesado.anim == "investida" and float(gp.pesado.avanco) > 12.0, "segurar dá o bote")

func t_colar() -> void:
	ok(Dados.material("frasco_vazio").valor > 0 and "frasco_vazio" in Dados.npcs.moradores.circe.loja, "Circe vende frasco vazio")
	for m: String in Dados.mobs:
		var x: Dictionary = Dados.mobs[m]
		if x.has("fluido"): ok(Dados.materiais.has(x.fluido) and Dados.material(x.fluido).tipo == "liquido", "frasco de " + m, x.fluido)
	ok(Dados.mobs.morcego.fluido == "sangue_morcego", "morcego enche o frasco certo")
	for k: String in Dados.npcs.moradores.circe.pocoes: ok(Dados.alquimia.resultados.has(Alquimia.partir(k)[0]), "poção existe: " + k)
	var so_dente := Criativo.monta("amuleto", {"base": "dente_morcego", "cordao": "corrente"}, 3)
	ok(FabricaItem.efeito(so_dente, "vampirico") == 0.0, "só presa não transforma")
	ok(not Vampiro.ativo() and Vampiro.fraqueza({"fogo": 1.0}) == 1.0, "sem colar, gente comum")
	var arma := _de("espada", {"lamina": "minerio_ferro"})
	var normal: String = str(Combate.golpes_da_arma(arma).leves[0].anim) + str(Combate.golpes_da_arma(arma).leves.size())
	var colar := _de("amuleto", {"base": "dente_morcego", "pedra": "sangue_morcego", "cordao": "corrente"})
	ok(Vampiro.ativo(), "presa, sangue e corrente transformam", colar.efeitos)
	ok(str(Combate.golpes_da_arma(arma).leves[0].anim) + str(Combate.golpes_da_arma(arma).leves.size()) != normal, "vampiro bate de outro jeito")
	Jogo.equipar(colar)
	ok(Vampiro.ativo(), "o colar não sai")
	Jogo.equipar(Criativo.pegar(Criativo.monta("amuleto", {"base": "pe_coelho", "cordao": "corrente"}, 3)))
	ok(Vampiro.ativo(), "outro colar não entra no lugar")
	Jogo.d.hora = 12.0; ok(not Vampiro.forte(), "de dia sem força"); Jogo.d.hora = 23.0; ok(Vampiro.forte(), "de noite, forte")
	ok(Vampiro.fraqueza({"fogo": 1.0}) > 1.5 and Vampiro.fraqueza({"sagrado": 0.5}) > 1.3 and Vampiro.fraqueza({"veneno": 1.0}) == 1.0, "fogo e sagrado doem mais")
	Jogo.d.sede = 600.0; ok(is_equal_approx(Vampiro.sede(), 0.5), "vinte minutos até a sede")
	var elmo := Criativo.monta("elmo", {"casco": "minerio_ferro"}, 3); var capuz := Criativo.monta("elmo", {"casco": "couro_javali"}, 3)
	for e: Dictionary in [elmo, capuz]:
		ok(ModeloArma.vitrine(e).get_surface_count() == 1 and float(e.atributos.defesa) > 0.0, "elmo tem corpo e defesa", e.nome)
	ok(Dados.tipos.elmo.espaco == "cabeca" and Dados.forja.moldes.any(func(m: Dictionary) -> bool: return m.tipo == "elmo") and Marcenaria.projetos().has("capuz"), "elmo tem molde na bigorna e capuz tem projeto na mesa")
	Jogo.d.criativo = {"vida": true}; Jogo.equipar(colar); ok(not Vampiro.ativo(), "no criativo o colar sai"); Jogo.d.criativo = {}

func _dar_peca(tipo: String, parte: String, mat: String) -> Dictionary:
	var it := FabricaItem.novo_item(tipo, {parte: FabricaItem.parte_crua(tipo, parte, mat)})
	Jogo.d.itens.append(it)
	return it

func t_bau() -> void:
	var faca := _dar_peca("adaga", "lamina", "minerio_ferro")
	Jogo.equipar(faca)
	var na_bolsa := func(it: Dictionary) -> bool: return not Jogo.item(it.uid).is_empty()
	ok(Bau.guardar(0, Arte.ficha(faca)) == "" and not na_bolsa.call(faca) and not Jogo.esta_equipado(faca.uid), "guardar tira da bolsa e do corpo")
	ok(Bau.usadas(0) == 1 and Goblin.levaveis().is_empty(), "goblin não alcança o baú")
	ok(Bau.retirar(0, Bau.fichas(0)[0]) == "" and is_same(Jogo.item(faca.uid), faca) and Bau.usadas(0) == 0, "retirar devolve a mesma peça")
	ok(Bau.retirar(0, Arte.ficha(faca)) != "" and Jogo.d.itens.filter(func(i: Dictionary) -> bool: return i.uid == faca.uid).size() == 1, "não duplica")
	Jogo.dar("pedra", 9, true)
	ok(Bau.guardar(0, {"mat": "pedra"}, 4) == "" and Jogo.qtd("pedra") == 5 and Bau.de(0).mat.pedra == 4, "guarda só parte da pilha")
	ok(Bau.guardar(0, {"mat": "pedra"}, 99) == "" and Jogo.qtd("pedra") == 0 and Bau.de(0).mat.pedra == 9 and Bau.usadas(0) == 1, "nunca guarda mais do que tem, e empilha")
	ok(Bau.guardar(0, {"mat": "pedra"}, 1) != "" and Bau.guardar(0, {"mat": "pedra"}, -3) != "" and Bau.de(0).mat.pedra == 9, "quantia ruim não faz nada")
	ok(Bau.retirar(0, {"mat": "pedra"}, 100) == "" and Jogo.qtd("pedra") == 9 and not Bau.de(0).mat.has("pedra"), "retirar tudo esvazia a casa")
	var fr: String = Dados.alquimia.resultados.keys()[0]
	Jogo.dar_consumivel(fr, 1, 3)
	var k := fr + ":1"
	Jogo.d.na_mao = k
	Bau.guardar(0, {"chave": k}, 2)
	ok(Jogo.d.consumiveis[k] == 1 and Jogo.d.na_mao == k, "sobrou um: continua à mão")
	Bau.guardar(0, {"chave": k}, 1)
	ok(not Jogo.d.consumiveis.has(k) and Jogo.d.na_mao == "" and Bau.de(0).frascos[k] == 3, "acabou: sai da mão")
	var h := _dar_peca("martelo", Dados.tipos.martelo.partes[0].id, "minerio_ferro"); h["origem"] = "martelo_hefesto"
	ok(Bau.guardar(0, Arte.ficha(h)) != "" and na_bolsa.call(h), "o martelo de Hefesto não entra")
	Jogo.d.vitrine.append({"item": faca.uid, "preco": 10, "valor": 5})
	ok(Bau.guardar(0, Arte.ficha(faca)) != "" and na_bolsa.call(faca), "o que está na vitrine não entra")
	Jogo.d.vitrine.clear()
	while Bau.usadas(1) < Bau.CASAS: Bau.guardar(1, Arte.ficha(_dar_peca("adaga", "lamina", "pedra")))
	ok(Bau.guardar(1, Arte.ficha(faca)) != "" and na_bolsa.call(faca) and Bau.usadas(1) == Bau.CASAS, "cheio recusa e não some com a peça")
	Bau.guardar(0, Arte.ficha(faca)); Jogo.dar("couro_javali", 2, true); Jogo.dar("madeira_carvalho", 5, true)
	ok(Bau.guardar_materiais(0) == 16 and Jogo.d.materiais.is_empty(), "guardar materiais leva tudo", Bau.de(0).mat)
	ok(Bau.fichas(0, "arma").size() == 1 and Bau.fichas(0, "mat").size() == 3 and Bau.fichas(0, "frasco").size() == 1, "filtro por tipo")
	ok(Bau.fichas(0, "", "CARVÁLHO").size() == 1 and Bau.fichas(0, "", "xyz").is_empty(), "busca sem ligar para acento nem maiúscula")
	var nomes: Array = Bau.fichas(0, "", "", 2).map(func(f: Dictionary) -> String: return f.nome)
	var certo := nomes.duplicate(); certo.sort_custom(func(a: String, b: String) -> bool: return a.naturalnocasecmp_to(b) < 0)
	ok(nomes == certo, "ordem por nome")
	Jogo.slot = 2; Jogo.salvar()
	var antes := var_to_str(Jogo.d.baus)
	Jogo.d = Jogo.estado_novo()
	ok(Jogo.carregar(2) and var_to_str(Jogo.d.baus) == antes and Jogo.d.baus.size() == 2, "o baú volta igual do save")
	SaveSistema.apagar(2); Jogo.slot = -1

## A pedra: malha inteira nas três formas, a de longe bem mais leve, dois nacos que caem e fenda que só cresce.
func t_rocha() -> void:
	for id: String in ["veio_ferro", "pedregulho", "quartzo", "veio_mercurio", "rocha_laranja"]:
		var d: Dictionary = Dados.coleta[id]
		var r: Dictionary = Rocha.erguer(1, d.forma, d.cores.map(func(x: String) -> Color: return Color(x)), id == "veio_mercurio" or id == "rocha_laranja")
		var tri := func(m: Mesh) -> int: return m.surface_get_array_len(0) / 3
		ok(r.malhas.size() == 3 and r.nacos.size() == 2, id + ": três malhas e dois nacos")
		ok(tri.call(r.malhas[0]) < 1700, id + ": até 1700 triângulos")
		ok(tri.call(r.longe) * 2 < tri.call(r.malhas[0]), id + ": de longe, menos da metade")
		var vol := func(m: Mesh) -> float:
			var q: PackedVector3Array = m.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]; var s := 0.0
			for i in range(0, q.size() - 2, 3): s += q[i].dot(q[i + 1].cross(q[i + 2])) / 6.0
			return absf(s)
		var vs: Array = r.malhas.map(vol)
		ok(vs[1] < vs[0] * 0.995 and vs[2] < vs[1] * 0.995, id + ": a pedra perde pedaço a cada naco", str(vs))
		var pts: PackedVector3Array = r.malhas[0].surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var bom := true
		for p in pts: bom = bom and p.is_finite() and p.length() < 4.0
		ok(bom, id + ": nenhum vértice solto")

func t_casa() -> void:
	ok(ForjaCasa.nivel() == 0 and ForjaCasa.n_baus() == 1, "começa barraco, um baú")
	var ant := 0.0
	for u: String in ["", "oficina", "grande_forja"]:
		if u != "": Jogo.d.upgrades.append(u)
		var n := ForjaCasa.nivel(); var p: Array = ForjaCasa.PLANTA[n]; var area: float = p[0] * 2.0 * (ForjaCasa.FRENTE - p[1])
		ok(area > ant * 1.3, "nível %d cresce de verdade" % n, area); ant = area
		ok(ForjaCasa.baus().size() == p[4] and ForjaCasa.n_baus() == n + 1, "nível %d: %d baús" % [n, p[4]])
		for q: Vector3 in [ForjaCasa.fogo(), ForjaCasa.bigorna(), ForjaCasa.bancada(), ForjaCasa.camas()[0]] + ForjaCasa.baus().map(func(b: Array) -> Vector3: return b[0]):
			ok(absf(q.x) < p[0] - 0.3 and q.z > p[1] + 0.4 and q.z < ForjaCasa.FRENTE - 0.2, "nível %d: dentro das paredes" % n, q)
	ok(Dados.upgrades.grande_forja.requer == "oficina", "grande forja pede a oficina antes")
	Jogo.d.ouro = 9999; Jogo.d.upgrades.clear()
	for m: String in Dados.upgrades.grande_forja.materiais: Jogo.dar(m, 99, true)
	var t := TelaBancada.new()
	t._comprar("grande_forja")
	ok(not Jogo.tem_upgrade("grande_forja") and Jogo.d.ouro == 9999, "não pula etapa nem cobra")
	t.free()
	for q: Array in [[0, 0], [1, 0], [2, 1], [4, 1], [5, 2], [7, 2]]:
		var d := Jogo.estado_novo(); d.erase("baus"); d.upgrades = ["fornalha", "bigorna", "bancada", "encantamento", "laboratorio", "vitrine", "quartos"].slice(0, q[0])
		Jogo.d = SaveSistema.migrar(d)
		ok(ForjaCasa.nivel() == q[1] and Jogo.d.has("baus"), "save antigo com %d melhorias vira nível %d" % q, ForjaCasa.nivel())
		var antes: int = Jogo.d.upgrades.size(); SaveSistema.migrar(Jogo.d)
		ok(Jogo.d.upgrades.size() == antes, "migrar de novo não muda nada")

## O telhado barra o corpo e nenhuma água passa do que o ferreiro sobe andando (50 graus).
func t_telhado() -> void:
	for q: Array in [["duas", 0.0], ["duas", 90.0], ["quatro", 0.0]]:
		var o := Obra.new(); o.em(Vector3.ZERO, q[1])
		if q[0] == "duas": o.duas_aguas(6.0, 4.8, 3.0, 2.1, Casas.TELHA, Color.WHITE, Color.WHITE)
		else: o.quatro_aguas(5.4, 4.8, 5.9, 2.2, Casas.PRATA, Color.WHITE, Color.WHITE)
		ok(o._agua.size() == (3 if q[0] == "duas" else 1), "telhado %s: pedaços" % q[0], o._agua.size())
		var teto := -INF
		for p in o._agua: for v in p: teto = maxf(teto, v.y)
		ok(teto > 5.0 and teto < 8.5, "telhado %s vai até a cumeeira" % q[0], teto)
	var f := Obra.new(); f.oco = true; f.duas_aguas(6.0, 4.8, 3.0, 2.1, Casas.TELHA, Color.WHITE, Color.WHITE)
	ok(f._agua.size() == 2, "forja aberta: só a casca, sem sótão maciço")
	for p: Array in ForjaCasa.PLANTA: ok(rad_to_deg(atan2(p[3], (ForjaCasa.FRENTE - p[1] + 0.3) * 0.5)) < 50.0, "telhado da forja se sobe andando")

func t_duplas() -> void:
	Jogo.nova_partida(-1, "Teste", {})
	var da := func(tp: String, m := "minerio_ferro") -> Dictionary:
		var it := Criativo.simples(tp, m); it.uid = int(Jogo.d.prox_uid); Jogo.d.prox_uid = it.uid + 1; Jogo.d.itens.append(it); return it
	var a1: Dictionary = da.call("adaga"); var a2: Dictionary = da.call("adaga"); var m1: Dictionary = da.call("espadao"); var m2: Dictionary = da.call("espadao")
	var e1: Dictionary = da.call("espada"); var e2: Dictionary = da.call("espada", "minerio_mercurio"); var e3: Dictionary = da.call("espada", "minerio_mercurio"); var esc: Dictionary = da.call("escudo", "madeira_carvalho")
	ok(Duplas.motivo(a1, a2) == "" and Duplas.motivo(m1, m2) != "" and Duplas.motivo(a1, m1) != "", "duas adagas sim, duas gigantes não")
	ok(Duplas.motivo(e1, a1) == "" and Duplas.motivo(e2, e3) != "", "espada com adaga sim; duas espadas de mercúrio pesam demais", [Duplas.carga(e1), Duplas.carga(e2)])
	ok(Duplas.motivo({}, a1) != "" and Duplas.motivo(a1, a1) != "", "precisa de outra arma na direita")
	Jogo.d.equipado = {"arma": a1.uid, "escudo": esc.uid}
	ok(Duplas.por(a2) and Duplas.ativa() and not Jogo.d.equipado.has("escudo"), "segunda arma toma o lugar do escudo")
	ok(Duplas.ritmo() == 1.0, "par leve não atrasa", Duplas.ritmo())
	var mv := Combate.golpes_da_arma(Jogo.equipado("arma"))
	ok(mv.leves.size() == 5 and mv.leves.any(func(g: Dictionary) -> bool: return str(g.anim).ends_with("~")), "combo de duas mãos usa a esquerda")
	for g: Dictionary in mv.leves + [mv.pesado, mv.perfeito, mv.ritmo]: ok(AnimadorClipes.GOLPES.has(str(g.anim).trim_suffix("~")) and g.ativo[1] < g.dur, "golpe %s tem clipe" % g.anim)
	Jogo.equipar(a2); ok(not Duplas.ativa() and int(Jogo.d.equipado.arma) == int(a1.uid), "guardar a da esquerda não mexe na direita")
	Duplas.por(a2); var antes: Variant = Jogo.d.equipado.arma; Jogo.d.equipado.arma = a2.uid; Duplas.conferir(antes)
	ok(int(Jogo.d.equipado.arma2) == int(a1.uid), "pegar a da esquerda troca as duas de mão")
	var alvo := Projetil.new(); alvo.mao_esquerda = true; ok(not Projetil.new().mao_esquerda and alvo.mao_esquerda, "cada adaga sabe a mão de onde saiu"); alvo.free()
	Jogo.equipar(m1); ok(not Duplas.ativa(), "montante na mão guarda a segunda arma")
	Jogo.d.equipado = {"arma": a1.uid, "arma2": a2.uid}; Jogo.equipar(esc); ok(not Duplas.ativa(), "escudo no braço guarda a segunda arma")
	Jogo.d.equipado = {"arma": a1.uid, "arma2": a2.uid}; Jogo.remover_item(int(a2.uid)); ok(not Duplas.ativa(), "vender a segunda arma tira da mão")

func t_controle_novo() -> void:
	var antes := Acoes.trocas.duplicate(true); var disp := Acoes.dispositivo
	Acoes.aplicar_mapa({})
	ok(Acoes.entradas("agachar").pad == [JOY_BUTTON_RIGHT_STICK] and Acoes.entradas("travar_mira").pad == [JOY_BUTTON_RIGHT_SHOULDER] and Acoes.entradas("correr").pad == [JOY_BUTTON_LEFT_STICK], "R3 agacha, RB mira, L3 corre")
	var vistos := []
	for a: String in Acoes.MAPA: for b: int in Acoes.entradas(a).pad: ok(not b in vistos, "botão sem repetir em " + a); vistos.append(b)
	var velho := {"pular": {"pad": [JOY_BUTTON_B], "eixo": [], "tecla": [KEY_SPACE], "mouse": []}, "desviar": {"pad": [JOY_BUTTON_A], "eixo": [], "tecla": [KEY_C], "mouse": []}, "correr": {"pad": [JOY_BUTTON_RIGHT_STICK], "eixo": [], "tecla": [KEY_X], "mouse": []}}
	var n := Acoes.migrar_mapa(velho)
	ok(n.pular.pad == [JOY_BUTTON_B] and not n.correr.has("pad") and n.correr.tecla == [KEY_X], "troca antiga fica, só L3, R3 e RB vão ao padrão novo", n)
	var preso := Acoes.migrar_mapa({"pular": {"pad": [JOY_BUTTON_X], "eixo": [], "tecla": [KEY_SPACE], "mouse": []}, "atacar_forte": {"pad": [JOY_BUTTON_LEFT_STICK], "eixo": [], "tecla": [KEY_K], "mouse": []}})
	ok(not preso.pular.has("pad") and preso.pular.tecla == [KEY_SPACE], "se sobrar botão repetido, o controle volta ao padrão", preso)
	Acoes.dispositivo = "controle"; Acoes.parar_corrida()
	var e := InputEventJoypadButton.new(); e.button_index = JOY_BUTTON_LEFT_STICK; e.pressed = true
	Acoes._input(e); ok(Acoes.correndo(), "um clique no L3 liga a corrida")
	Acoes._input(e); ok(not Acoes.correndo(), "outro clique desliga")
	Acoes.aplicar_mapa(antes); Acoes.dispositivo = disp

func t_save() -> void:
	Jogo.nova_partida(2, "Teste", {"cabelo": 2})
	Jogo.dar("garra_dodo", 3, true)
	var it := FabricaItem.novo_item("adaga", {"lamina": FabricaItem.parte_crua("adaga", "lamina", "garra_dodo")})
	Jogo.d.itens.append(it)
	Jogo.d.upgrades.append("fornalha")
	Jogo.d.contratados["mineiro"] = {"dias": 2, "humor": 0.5, "devendo": 0}
	Jogo.d.bosses.append("serpente_dupla")
	Jogo.d.pos = Vector3(1, 2, 3)
	ok(Jogo.salvar(), "salva")
	var antes := var_to_str(Jogo.d)
	Jogo.d = Jogo.estado_novo()
	ok(Jogo.carregar(2), "carrega")
	ok(var_to_str(Jogo.d) == antes, "ida e volta idêntica")
	ok(SaveSistema.mais_recente() >= 0, "acha o mais recente")
	SaveSistema.apagar(2)
	ok(not SaveSistema.existe(2), "apaga")
	Jogo.slot = -1

## Contas que dão certo no computador e pintam o objeto de preto na GPU do celular.
func t_sombreadores() -> void:
	var troca := RegEx.create_from_string("smoothstep\\(\\s*(-?[0-9.]+),\\s*(-?[0-9.]+),")
	for f in DirAccess.get_files_at("res://recursos/sombreadores"):
		if not (f.ends_with(".gdshader") or f.ends_with(".gdshaderinc")): continue
		var t := FileAccess.get_file_as_string("res://recursos/sombreadores/" + f)
		ok(t.count("pow(") == (1 if f == "comum.gdshaderinc" else 0), "pow só por pot(), que nunca recebe zero", f)
		# Pedir a lista de parâmetros obriga o motor a compilar: sombreador quebrado devolve lista vazia e pinta tudo liso.
		if f.ends_with(".gdshader"):
			var declara := RegEx.create_from_string("(?m)^uniform ").search(t) != null
			var sh: Shader = load("res://recursos/sombreadores/" + f)
			ok(not declara or not sh.get_shader_uniform_list().is_empty(), "sombreador compila", f)
		for m in troca.search_all(t): ok(float(m.get_string(1)) < float(m.get_string(2)), "smoothstep em ordem", [f, m.get_string()])
	var luz := FileAccess.get_file_as_string("res://recursos/sombreadores/luz.gdshaderinc")
	ok("liso > 0.01" in luz, "superfície fosca não calcula brilho")

func t_relogio() -> void:
	ok(is_equal_approx(RelogioDeBolso.angulo_da_vida(0), 0.0), "vida zero no alto")
	ok(is_equal_approx(RelogioDeBolso.angulo_da_vida(50), -TAU * 5 / 20), "50 de vida no V")
	ok(is_equal_approx(RelogioDeBolso.angulo_da_vida(200), -TAU), "vinte corações no XX")
	ok(RelogioDeBolso.coracao_atual(47) == 4 and RelogioDeBolso.coracao_atual(50) == 4 and RelogioDeBolso.coracao_atual(51) == 5 and RelogioDeBolso.coracao_atual(0) == 0, "em qual coração a vida está")
	for n: int in [1, 6, 9, 20]: ok(absf(RelogioDeBolso.angulo_do_coracao(0, n)) <= PI and is_equal_approx(RelogioDeBolso.angulo_do_coracao(0, n), -RelogioDeBolso.angulo_do_coracao(n - 1, n)), "corações centrados no alto e sem fechar a volta", n)
	ok(RelogioDeBolso.hora_escrita(19.7) == "19:42", "hora escrita", RelogioDeBolso.hora_escrita(19.7))
	ok(RelogioDeBolso.hora_escrita(0.0) == "00:00", "meia-noite")
	# A mão, medida na pele: dedo encosta no aro sem tapar número, unha virada para o olho, e nada dela atravessa a tampa no caminho.
	Jogo.estado_novo()
	var r := RelogioDeBolso.new(); add_child(r)
	var olho := Vector3(0, 0, 0.57)      # a câmera, nos eixos do relógio (NO_OLHO)
	r.mostrar(1.0, true, 0.0)
	for passo in 21:
		r._aberta = passo / 20.0; r.mostrar(1.0, true, 0.0)
		var pe: Array = r._mao.pele(); var pv: PackedVector3Array = pe[0]; var volta: Transform3D = r._tampa.transform.affine_inverse()
		var fura := 0.0; var tapa := 1.0; var perto := {}; var vira := {}; var quantos := {}
		for i in pv.size():
			var p := pv[i]; var q := volta * p; var d := String(pe[3][i]).get_slice("_", 0)
			if Vector2(q.x, q.y - 0.085).length() < 0.0765 and q.z > -0.001 and q.z < 0.004: fura = maxf(fura, 0.0765 - Vector2(q.x, q.y - 0.085).length())
			if d == "punho": continue
			if p.z > 0.0: tapa = minf(tapa, Vector2(p.x, p.y).length() * olho.z / (olho.z - p.z))
			var raio := Vector2(p.x, p.y).length()
			perto[d] = minf(perto.get(d, 1.0), Vector2(maxf(raio - 0.085, 0.0), maxf(absf(p.z) - (0.0136 if passo == 0 else 0.010), 0.0)).length())      # fechado, ele pousa na beira da tampa
			if pe[2][i] < 0.5: vira[d] = vira.get(d, 0.0) + (pe[1][i] as Vector3).dot((olho - p).normalized()); quantos[d] = quantos.get(d, 0) + 1
		ok(fura < 0.0025, "a tampa não atravessa a mão", [r._aberta, fura])
		if passo in [0, 20]:
			ok(tapa > RelogioDeBolso.RAIO - 0.004, "dedo não tapa número", [r._aberta, tapa])
			for d: String in MaoDoRelogio.DEDOS + ["polegar"]:
				ok(perto[d] < 0.003, "dedo encosta no aro", [d, r._aberta, perto[d]])
				ok(vira[d] / quantos[d] > (0.3 if d == "minimo" else 0.5), "unha virada para o olho", [d, r._aberta, vira[d] / quantos[d]])
	for b in 3:
		var v: PackedVector3Array = (r._tampa as MeshInstance3D).mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		r._tampa.rotation.x = deg_to_rad(RelogioDeBolso.ABRE * b * 0.5)
		var alto := -9.0
		for q in v: alto = maxf(alto, (r._tampa.transform * q).z)
		ok(alto < 0.20, "a tampa não chega no olho", alto)
	r.mostrar(1.0, true, 1.0); ok(r.aberta() == 1.0, "abre"); 
	while r.aberta() > 0.2: r.mostrar(1.0, false, 0.02)
	ok(is_zero_approx(r._tampa.rotation.x), "quando a mão começa a descer a tampa já fechou", r._tampa.rotation.x)
	ok(r.find_children("*", "OmniLight3D", true, false).is_empty(), "sem luz extra na mão")
	# Regata: antebraço nu. Só o peitoral de ferro, que tem braçadeira no corpo, a põe aqui; tirou, o braço volta a ficar nu.
	ok(not r._mao.vestida(), "de regata o antebraço é nu")
	for q: Array in [["minerio_ferro", true], ["couro_javali", false], ["minerio_ferro", true]]:
		r.vestir(Criativo.monta("peitoral", {"placas": q[0]}, 3)); ok(r._mao.vestida() == q[1], "braçadeira só com peitoral de ferro", q)
	r.vestir({}); ok(not r._mao.vestida(), "tirou a armadura, braço nu")
	r.free()
	ok(RelogioDeCinto.forca(1.0, 3.0) > 0.95, "vida cheia: luz forte e parada")
	var pouco: Array = range(40).map(func(i: int) -> float: return RelogioDeCinto.forca(0.1, i * 0.05))
	ok(pouco.max() < 0.5 and pouco.max() - pouco.min() > 0.15, "vida baixa: luz fraca e pulsando")

func t_vigia() -> void:
	var base := "INICIO x\nPASSO 1.0s | forja: aberta | 60 qps\n"
	ok(Vigia.terminou_mal(base), "sem despedida é queda")
	ok(not Vigia.terminou_mal(base + "FIM\n"), "FIM é saída normal")
	ok(not Vigia.terminou_mal(base + "FUNDO\n"), "em segundo plano quem encerra é o sistema")
	ok(Vigia.terminou_mal(base + "FUNDO\nVOLTOU\nPASSO 2.0s | forja: golpe 3 | x\n"), "caiu depois de voltar")
	ok(not Vigia.terminou_mal(""), "primeira vez não é queda")
	ok(Vigia.ultimo_passo(base + "ERRO algo\n") == "forja: aberta", "último passo", Vigia.ultimo_passo(base))
	var b := PackedByteArray([1, 2]); b.append_array("libGLES_mali.so".to_ascii_buffer()); b.append(0); b.append_array("abc".to_ascii_buffer())
	ok(Vigia.palavras(b) == "libGLES_mali.so", "nomes no registro binário", Vigia.palavras(b))
	Vigia.passo("teste")
	ok("| teste |" in FileAccess.get_file_as_string(Vigia.AGORA), "passo já está no disco")
	push_warning("aviso do teste da caixa-preta")
	ok("aviso do teste da caixa-preta" in FileAccess.get_file_as_string(Vigia.AGORA), "erro do motor entra na caixa-preta")
	ok("--- agora ---" in Vigia.relatorio(), "relatório monta")
	ok(not ProjectSettings.get_setting("application/config/quit_on_go_back"), "voltar do Android não fecha o jogo")

## Serrilhado com escala menor que 1 enche a memória no Android (ver Ajustes.tela_3d).
func t_serrilhado() -> void:
	var v := SubViewport.new()
	for g: Dictionary in Ajustes.NIVEIS + Ajustes.DEGRAUS + Ajustes.DEGRAUS.duplicate():
		Ajustes.tela_3d(v, g.escala_3d)
		ok(v.scaling_3d_scale == 1.0 or v.msaa_3d == Viewport.MSAA_DISABLED, "nunca serrilhado com escala %.2f" % g.escala_3d)
	Ajustes.tela_3d(v, 1.0)
	ok(v.msaa_3d == Viewport.MSAA_2X, "escala inteira volta a ter serrilhado")
	v.free()
	ok(OS.get_name() != "Linux" or Vigia.memoria_do_processo() > 20.0, "memória do processo lida", Vigia.memoria_do_processo())

## Quem dorme de longe não pode perder tempo de vida: a soma do que usou é a soma do que passou.
func t_sono() -> void:
	var n := Node3D.new(); add_child(n)
	for dist: float in [3.0, 20.0, 40.0, 70.0]:
		var s := Sono.new(); var soma := 0.0; var vezes := 0
		for i in 600:
			var d := s.acorda(n, dist, 1.0 / 60.0)
			if d > 0.0: soma += d; vezes += 1
		ok(absf(soma - 10.0) < 0.15, "a %.0f m o tempo não se perde" % dist, soma)
		ok(vezes == 600 if dist < 14.0 else vezes < 320, "a %.0f m gasta menos quadros" % dist, vezes)
	var b := Sono.new(); var q := 0
	for i in 60: q += int(b.acorda(n, 60.0, 0.016, true) > 0.0)
	ok(q >= 59, "em briga nunca pula", q)
	n.queue_free()

func t_sons() -> void:
	for nome: String in Som.RECEITAS:
		var w: AudioStreamWAV = Som._sintetizar(Som.RECEITAS[nome], false)
		var n := int(float(Som.RECEITAS[nome][0]) * Som.HZ)
		ok(w.data.size() / 2 >= n + 4, "som com folga no fim: " + nome, w.data.size() / 2 - n)
	Som.laco("fogo", 0.2)
	ok(Som._lacos.fogo.stream is AudioStreamOggVorbis and Som._lacos.fogo.stream.loop, "fogo da forja é gravação em laço")
	var f := Som._sintetizar([1.6, 90, 90, 0.97, 0.0, 1, 0.5], true)
	ok(f.data.size() / 2 >= f.loop_end + 4, "laço sintetizado com folga depois da volta", f.data.size() / 2 - f.loop_end)
	Som.laco("fogo", 0.0)

## O jogo tem de rodar com e sem a pasta de modelos de fora do Git.
func t_prontos() -> void:
	for d: bool in [true, false]:
		Modelos.desligado = d
		if d: ok(not Modelos.tem("goblin.scn") and not ModeloPronto.serve("javali"), "sem a pasta, nada de modelo pronto")
		for id: String in ["javali", "slime"]:
			var b: ModeloBicho = ModeloPronto.new() if ModeloPronto.serve(id) else ModeloBicho.new()
			add_child(b); b.montar(Dados.mobs[id])
			for q in 6: b.animar(["parado", "andar", "aviso", "atacar", "recuperar", "morto"][q], 1.0, 0.05)
			ok(b.get_child_count() > 0, "%s se monta %s modelo pronto" % [id, "sem" if d else "com"])
			b.free()
	Modelos.desligado = false
	for id: String in ["javali", "slime"]: ok(Dados.mobs[id].comportamento == "calmo", id + " não começa briga")

func t_lendas() -> void:
	var nomes := {}
	for id: String in Lendas.TODAS:
		for d: bool in [true, false]:
			Modelos.desligado = d
			var it := Lendas.criar(id)
			var m := ModeloArma.malha(it)
			var cx := m.get_aabb()
			ok(cx.end.y > (0.25 if id in ["goblin", "petala"] else 0.5) and cx.end.y > -cx.position.y * 2.0, "%s: ponta para cima, punho na mão %s" % [id, "sem pasta" if d else ""], cx)
			ok(it.nome == Lendas.TODAS[id].nome and float(it.atributos.dano) == Lendas.TODAS[id].dano, "nome e dano de " + id)
			ok(it.efeitos.any(func(e: Dictionary) -> bool: return e.id == "lenda" and str(e.texto) != ""), "efeito escrito de " + id)
			FabricaItem.recalcular(it)
			ok(it.nome == Lendas.TODAS[id].nome and it.efeitos.filter(func(e: Dictionary) -> bool: return e.id == "lenda").size() == 1, "recalcular não estraga " + id)
			nomes[it.nome] = true
	Modelos.desligado = false
	ok(nomes.size() == Lendas.TODAS.size() and nomes.size() == 12, "doze nomes diferentes")

func t_criativo() -> void:
	ok(not Criativo.ligado() and not Criativo.tem("vida"), "save normal não é criativo")
	Jogo.nova_partida(-1, "Teste", {}, true)
	Jogo.slot = -1
	ok(Criativo.ligado() and Jogo.d.mundos_livres.has("mercurio"), "save criativo marcado, biomas abertos")
	for s: int in Criativo.SLOTS: ok(s >= SaveSistema.SLOTS, "arquivo separado do normal")
	Jogo.d.criativo.parado = true
	var h := float(Jogo.d.hora)
	Jogo.avancar_tempo(60.0)
	ok(is_equal_approx(h, Jogo.d.hora), "relógio parado")
	for i in Jogo.CLIMAS.size():
		Jogo.d.criativo.clima = i
		ok(Jogo.clima()[0] == Jogo.CLIMAS[i][0], "clima escolhido " + Jogo.CLIMAS[i][0])
	var uid := int(Jogo.d.prox_uid)
	var n := 0; var ruins := 0
	for t: String in Dados.tipos:
		for m: String in Criativo.materias():
			var it := Criativo.simples(t, m, 1 + n % 5)
			n += 1
			if str(it.nome) == "" or it.partes.size() != Dados.tipos[t].partes.size() or not (it.atributos.has("dano") or it.atributos.has("defesa")): ruins += 1
	ok(ruins == 0 and n > 300, "todo tipo se monta com toda matéria (%d peças)" % n, ruins)
	ok(uid == int(Jogo.d.prox_uid), "olhar o catálogo não gasta número")
	for d: String in Dados.forja.defeitos:
		var it := Criativo.monta("espada", {"lamina": "minerio_ferro"}, 3, {"defeito": d, "feitio": "katana", "maldito": true})
		ok(d in it.defeitos and it.maldito and "Katana" in it.nome, "defeito, feitio e maldição: " + d, it.nome)
	var g := Criativo.pegar(Criativo.lenda("gelo"))
	Jogo.equipar(g)
	ok(Jogo.equipado("arma").get("lenda", "") == "gelo" and int(g.uid) >= uid, "peça do catálogo vai para a bolsa e se equipa")

func t_fama() -> void:
	var f := Fama.atual()
	ok(str(f.id).begins_with("forja_") and str(f.id).length() == 22 and f.dono == Jogo.d.jogador_id, "forja nasce com número próprio e dono")
	ok(Jogo.estado_novo().forja.id != f.id, "duas forjas nunca têm o mesmo número")
	var id: String = f.id
	ok(Fama.batizar("  Martelo   Teimoso \n") and Fama.nome() == "Martelo Teimoso" and Fama.atual().id == id, "rebatizar limpa o nome e não troca o número", Fama.nome())
	ok(not Fama.batizar("   ") and Fama.nome() == "Martelo Teimoso", "placa vazia não vale")
	ok(Fama.limpar("x".repeat(60)).length() == Fama.LETRAS, "nome cabe na placa")
	ok(Fama.com_nome("A %s abriu") == "A forja Martelo Teimoso abriu", "nome encaixa na frase"); Fama.batizar("Forja de Ana"); ok(Fama.com_nome("A %s abriu") == "A Forja de Ana abriu", "nome feminino entra direto")
	# Fama da casa e honra da pessoa andam separadas.
	Jogo.d.reputacao = 4.0
	Fama.ganhar(3.0); ok(Fama.nivel() == 1 and float(Jogo.d.reputacao) == 4.0, "fama sobe a forja, não a pessoa")
	Fama.ganhar(-50.0); ok(Fama.valor() == 0.0 and Fama.nivel() == 0, "fama não fica negativa")
	var it := FabricaItem.novo_item("espada", {"lamina": FabricaItem.parte_crua("espada", "lamina", "minerio_ferro")}); it.qualidade = 4
	Fama.peca(it); var v := Fama.valor(); Fama.peca(it)
	ok(v > 1.0 and Fama.valor() == v and Fama.quantos("pecas") == 1 and Fama.atual().obra.nome == it.nome, "peça boa conta uma vez só e vira a obra exposta", v)
	var l: Array = Dados.fama.niveis
	for i in range(1, l.size()): ok(float(l[i].min) > float(l[i - 1].min), "níveis em ordem")
	ok(Dados.fama.vila.size() == l.size() and Dados.fama.cliente.size() == l.size(), "toda fama tem fala")
	Jogo.d.forja.fama = 60.0; ok(Fama.nivel() == l.size() - 1 and Fama.parte() == 1.0, "último nível cheio")
	ok(Fama.peso(Dados.pedidos.clientes[0]) < float(Dados.pedidos.clientes[0].peso) and Fama.bolsa(Dados.pedidos.clientes[5]) > 900.0, "fama traz freguês melhor")
	# Save antigo, sem forja.
	var velho := Jogo.estado_novo(); velho.erase("forja"); velho.erase("jogador_id"); velho.nome = "Bia"; velho.reputacao = 9.0
	velho = SaveSistema.migrar(velho)
	ok(velho.forja.nome == "Forja de Bia" and float(velho.forja.fama) == 9.0 and velho.forja.dono == velho.jogador_id, "save antigo ganha nome e guarda a fama", velho.forja)
	var igual: String = velho.forja.id; ok(SaveSistema.migrar(velho).forja.id == igual, "abrir de novo não troca o número")
	var volta: Dictionary = bytes_to_var(var_to_bytes(velho.forja)); ok(volta == velho.forja, "o bloco da forja viaja sozinho")

func t_gaveta() -> void:
	Jogo.nova_partida(-1, "Teste", {}); Jogo.d.consumiveis.clear(); Jogo.d.na_mao = ""
	ok(GavetaDeFrascos.lista().is_empty(), "sem frasco, gaveta vazia")
	for q: Array in [["veneno", 1], ["cura", 3], ["bumerangue", 1], ["mana", 2]]: Jogo.dar_consumivel(q[0], 2, q[1])
	var l := GavetaDeFrascos.lista()
	ok(l.size() == 4 and l[0].begins_with("cura") and l[1].begins_with("mana"), "cura e mana primeiro", l)
	for k: String in ["oleo_ardente", "explosivo", "glandula"]: for r in [1, 2]: Jogo.dar_consumivel(k, r, 1)
	Jogo.d.na_mao = GavetaDeFrascos.lista()[0]
	ok(GavetaDeFrascos.lista().size() == 6, "no máximo seis casas")
	var fora: String = Jogo.d.consumiveis.keys().filter(func(k: String) -> bool: return not GavetaDeFrascos.lista().has(k))[0]
	Jogo.d.na_mao = fora
	ok(GavetaDeFrascos.lista().has(fora), "o que está à mão nunca some da meia-lua")

func t_gatilho() -> void:
	var toque := func(v: float) -> InputEventJoypadMotion:
		var e := InputEventJoypadMotion.new(); e.axis = JOY_AXIS_TRIGGER_RIGHT; e.axis_value = v; return e
	var n := 0; var s := 0
	for v: float in [0.1, 0.6, 0.7, 0.8, 0.95, 1.0, 0.98, 1.0, 0.4, 0.1, 0.0]:
		var e: InputEvent = toque.call(v)
		if Acoes.apertou(e, "atacar"): n += 1
		if Acoes.soltou(e, "atacar"): s += 1
	ok(n == 1 and s == 1, "um aperto de gatilho é uma pancada só", [n, s])
	for par: Array in [["atacar", "RT"], ["aparar", "LT"], ["pular", "A"], ["desviar", "B"], ["pausar", "Start"], ["mapa", "Select"], ["travar_mira", "RB"], ["agachar", "R3"], ["correr", "L3"]]:
		ok(Acoes.nome_em(par[0], "controle") == par[1], "controle: %s no %s" % par, Acoes.nome_em(par[0], "controle"))

	var usados := {}
	for a: String in Acoes.MAPA:
		for b: int in Acoes.entradas(a).pad: ok(not usados.has(b), "um botão, uma ação", [a, usados.get(b)]); usados[b] = a

func t_placa_chefe() -> void:
	var c := CabecaSerpente.new(); ok(c != null, "cabeça existe"); c.free()
	ok(BarraDeChefe.em_briga().is_empty(), "fora de briga não há barra")

func t_orientacao() -> void:
	ok(Ajustes.PADRAO.orientacao == Ajustes.VIRA_SOZINHA, "save antigo continua virando sozinho")
	ok(Ajustes.virada(0) == DisplayServer.SCREEN_LANDSCAPE and Ajustes.virada(1) == DisplayServer.SCREEN_REVERSE_LANDSCAPE and Ajustes.virada(2) == DisplayServer.SCREEN_SENSOR_LANDSCAPE, "as três escolhas pedem o lado certo ao celular")
	var antes := int(Jogo.opcoes.orientacao)
	Jogo.opcoes.orientacao = Ajustes.INVERTIDA; Jogo.gravar_opcoes()
	var c := ConfigFile.new(); c.load("user://opcoes.cfg")
	ok(c.get_value("opcoes", "orientacao") == Ajustes.INVERTIDA, "a escolha fica gravada")
	Jogo.opcoes.orientacao = 2; Jogo._ler_opcoes()
	ok(int(Jogo.opcoes.orientacao) == Ajustes.INVERTIDA, "e volta quando o jogo abre de novo")
	# O furo da câmera troca de beirada: 90 pontos do lado esquerdo viram 90 do lado direito.
	var jan := Rect2(0, 0, 2400, 1080); var tela := Vector2(1600, 720)
	ok(Arte.recuo(Rect2(90, 0, 2310, 1080), jan, tela) == Vector4(60, 0, 0, 0) and Arte.recuo(Rect2(0, 0, 2310, 1080), jan, tela) == Vector4(0, 0, 60, 0), "o recuo muda de lado com a tela")
	var ui := Interface.new(); add_child(ui)
	Acoes.dispositivo = "toque"
	Arte.provar_recuo = Vector4(60, 0, 0, 0); ui.conferir_recuo()
	var xe: float = ui.hud._mapa.position.x; var b0: Array = ui.toque._botoes.map(func(b: Array) -> Vector2: return b[1])
	Arte.provar_recuo = Vector4(0, 0, 60, 0)
	ok(ui.conferir_recuo() and not ui.conferir_recuo(), "a virada é notada uma vez só")
	ok(is_equal_approx(xe - ui.hud._mapa.position.x, 60.0), "o mapa volta para a beirada livre", [xe, ui.hud._mapa.position.x])
	ok(is_equal_approx(b0[0].x - ui.toque._botoes[0][1].x, 60.0), "o ataque foge do furo", [b0[0], ui.toque._botoes[0][1]])
	Arte.provar_recuo = Vector4.ZERO; ui.free(); Jogo.ui = null
	Jogo.opcoes.orientacao = antes; Jogo.gravar_opcoes()

func t_moldes() -> void:
	# Cada molde: pouco não chega, na medida dá peça boa da coisa certa, e nunca vira outra coisa.
	for q: Array in [["elmo", "casco", 1, 2], ["peitoral", "placas", 3, 6], ["botas", "reforco", 1, 2]]:
		var pouco := no_molde(q[0], q[1], "minerio_ferro", q[2]); var certo := no_molde(q[0], q[1], "minerio_ferro", q[3])
		ok(SessaoForja.medida(pouco.materia()) == 0 and SessaoForja.medida(certo.materia()) == 1, "%s: a régua separa pouco de na medida" % q[0], [pouco.materia(), certo.materia()])
		var bons := 0; var qs := PackedStringArray(); var f0 := certo.forma()
		for k in 8:
			certo = no_molde(q[0], q[1], "minerio_ferro", q[3])
			var r := bater_no_molde(certo, 22)
			if r.ok and r.tipo == q[0] and r.parte.parte == q[1] and int(r.parte.qualidade) >= 2: bons += 1
			qs.append(str(r.parte.qualidade) if r.ok else "x:" + r.causa)
		print("    %-9s forma %.2f -> %.2f  sobra %.2f  qualidades %s" % [q[0], f0, certo.forma(), certo.materia(), " ".join(qs)])
		ok(bons >= 7 and certo.forma() > 0.8, "%s sai do molde na mão de quem acerta o ritmo" % q[0], qs)
		var ruins := 0
		for k in 4: if bater_no_molde(no_molde(q[0], q[1], "minerio_ferro", q[3]), 3, 0).get("parte", {"qualidade": 0}).qualidade >= 4: ruins += 1
		ok(ruins == 0, "%s: molde não dá obra-prima a quem erra" % q[0])
	# Mesa de madeira: capuz, sandálias e botas com a régua.
	Jogo.d.materiais = {}
	for m: String in ["couro_javali", "fibra", "pena_dodo", "minerio_ferro"]: Jogo.dar(m, 12, true)
	var ps := Marcenaria.projetos()
	for k: String in ["capuz", "sandalias", "botas"]:
		ok(TelaMarcenaria.nome_de(k, ps[k]).begins_with("Molde"), k + ": antes da primeira só se vê o molde")
		var n := int(ps[k].partes[FabricaItem.id_principal(ps[k].tipo)][1])
		ok(SessaoForja.medida(MedidaDeMateria.de_pedacos(n - 1, n)) == 0 and SessaoForja.medida(MedidaDeMateria.de_pedacos(n, n)) == 1 and SessaoForja.medida(MedidaDeMateria.de_pedacos(n * 2, n)) == 2, k + ": pouco, na medida, demais")
	var sand: Dictionary = Marcenaria.montar(ps.sandalias, {"sola": "couro_javali", "tiras": "fibra", "asas": "pena_dodo"}, 3).item
	ok(Dados.tipos[sand.tipo].espaco == "pes", "o par de sandálias é uma peça só", sand.nome)
	var leve: Dictionary = Marcenaria.montar(ps.sandalias, {"sola": "pena_dodo", "tiras": "pena_dodo", "asas": "pena_dodo"}, 3).item
	ok(FabricaItem.efeito(leve, "voar") > 0.0, "sandália toda de pena voa", leve.efeitos)
	var bota: Dictionary = Marcenaria.montar(ps.botas, {"cano": "couro_javali", "correias": "fibra"}, 3).item
	var antes := float(bota.atributos.defesa)
	ok(Equipo.familia(bota) == "couro" and not Equipo.blindada(bota), "bota de couro sai da mesa", bota.nome)
	var r2 := bater_no_molde(no_molde("botas", "reforco", "minerio_ferro", 2), 22)
	FabricaItem.trocar_parte(bota, r2.parte)
	ok(Equipo.familia(bota) == "metal" and float(bota.atributos.defesa) > antes * 1.3, "o reforço da forja prende na bota e guarda mais", [antes, bota.atributos.defesa])
	Jogo.d.itens.append(bota); Jogo.equipar(bota)
	ok(int(Jogo.d.equipado.pes) == int(bota.uid), "bota vai no pé")
	# Diário: fez uma, aponta a próxima.
	Receitas.lembrar(sand)
	ok(Caderno.conhece("projeto", "pista_elmo"), "o diário aponta o que falta")
	# Tela da mesa: a régua muda com o + e só corta quando chega.
	var t := TelaMarcenaria.new(); add_child(t); t._abrir("botas", ps.botas)
	ok(int(t.pr.partes.cano[1]) == 1 and int(ps.botas.partes.cano[1]) == 3, "começa com um pedaço e não estraga os dados")
	ok(t._botoes.any(func(b: Button) -> bool: return b.text == "Cortar e montar" and b.disabled), "com pouco não corta")
	t._quanto("cano", 1); t._quanto("cano", 1); t._quanto("correias", 1)
	ok(t._botoes.any(func(b: Button) -> bool: return b.text == "Cortar e montar" and not b.disabled), "na medida corta")
	t.free()

func no_molde(tipo: String, parte: String, mat: String, n: int) -> SessaoForja:
	var s := SessaoForja.new(tipo, parte); s.molde = true
	var f: Dictionary = Dados.material(mat).forma; var fil := maxi(1, ceili(n / 2.0))
	for i in n: s.colocados.append({"mat": mat, "pos": Vector2((i % 2 - 0.5) * float(f.comp) * 0.9 if n > 1 else 0.0, (i / 2 - (fil - 1) * 0.5) * float(f.larg) * 0.95), "rot": 0.0})
	s.firmar(); s.medir()
	return s

func bater_no_molde(s: SessaoForja, golpes: int, j := 2) -> Dictionary:
	s.compasso = Compasso.new()
	var f := TelaForja.new(); f.s = s
	for g in golpes:
		var q := 0
		while s.estado_calor() < 0.35 and q < 60: s.soprar(1.0); q += 1
		var p := f.sugestao()
		s.bater(p.x, p.y, 0.62, j); s.compasso.conta[j] += 1
	f.free(); s.temperar("oleo", 0.0)
	return s.concluir()


## Terra aberta: desfiladeiro igual para a mesma semente, porta fechada até a primeira peça, bocas que casam.
## Biomas maiores: quadras por semente, sempre iguais, fora da estrada e com vereda.
func t_regioes() -> void:
	for id: String in ["gaia", "mercurio", "venus"]:
		var d := Regioes.com(id); var antes := str(d.lugares) + str(d.plantar) + str(d.enfeitar)
		Regioes._guarda.erase(id); var e := Regioes.com(id)
		ok(antes == str(e.lugares) + str(e.plantar) + str(e.enfeitar), id + ": mesma semente, mesmos lugares")
		ok(d.lugares.size() >= 14, id + ": lugares novos em volta", d.lugares.size())
		var temas := {}; var perto := 99.0; var fora := 0.0
		for l: Array in d.lugares: temas[l[1]] = true; perto = minf(perto, Regioes._longe_de(l[0], d)); fora = maxf(fora, l[0].length())
		ok(temas.size() >= 5, id + ": temas variados", temas.keys())
		ok(perto > 8.0, id + ": nenhum lugar em cima de estrada ou água", perto)
		ok(fora < float(d.tamanho) * 0.46, id + ": todos ao alcance de quem anda", fora)
		ok(d.veredas.size() > d.lugares.size() * 2, id + ": vereda até cada um", d.veredas.size())
		ok(Dados.mundos[id].mobs.size() <= d.mobs.size() and not Dados.mundos[id].has("lugares"), id + ": o desenhado à mão não muda")
	# Mapa de save antigo: o que foi andado fica no mesmo ponto do mundo maior.
	Jogo.nova_partida(-1, "Teste", {})
	var v := PackedByteArray(); v.resize(Minimapa.N * Minimapa.N)
	var velho := func(p: Vector2) -> int: var c := Vector2i(((p / 160.0 + Vector2.ONE * 0.5) * Minimapa.N).floor()); return c.y * Minimapa.N + c.x
	for y in range(-2, 3): for x in range(-2, 3): v[velho.call(Vector2(40 + x * 2.5, -22 + y * 2.5))] = 255
	Jogo.d.explorado = {"gaia": v}
	ok(Minimapa.conhecido("gaia", Vector2(40, -22), 280.0) and not Minimapa.conhecido("gaia", Vector2(70, -38), 280.0), "mapa explorado do save antigo continua no lugar")

## Casas em que se entra: porta, dono, gente e horário batem com os dados.
func t_casas() -> void:
	var portas := {}
	for mid: String in Dados.mundos:
		for e: Dictionary in Dados.mundos[mid].get("estruturas", []):
			if e.has("sala"): portas[e.sala] = mid; ok(PortaCasa.PORTAS.has(e.tipo) and int(e.modelo) < PortaCasa.PORTAS[e.tipo].size(), "porta conhecida: " + e.sala)
	for c: String in Dados.casas:
		var d: Dictionary = Dados.casas[c]
		ok(portas.has(c) and Dados.npcs.moradores[d.dono].mundo == portas[c], "casa de pé no mundo do dono: " + c)
		for f: Array in d.furto: ok(f[0] == "ouro" or Dados.materiais.has(f[0]), "furto existe", f[0])
	ok(portas.size() == Dados.casas.size() and portas.size() == 8, "toda casa fechada tem interior", portas.size())
	var cheio := {}
	for n: String in Dados.npcs.moradores:
		for x: Array in Dados.npcs.moradores[n].get("dentro", []):
			ok(portas.get(x[2], "") == Dados.npcs.moradores[n].mundo and float(x[0]) < float(x[1]) and float(x[1]) - 24.0 <= 14.0, n + ": horário e casa")
			for h in 24: if h >= x[0] and h < x[1] or h + 24 < x[1]: cheio[[x[2], h]] = int(cheio.get([x[2], h], 0)) + 1
	for k: Array in cheio: ok(cheio[k] <= (10 if Dados.casas[k[0]].tipo == "taverna" else 4), "cabe na sala %s às %d" % k, cheio[k])
	for m: String in ["gaia", "mercurio"]: ok(ResourceLoader.exists("res://recursos/sons/alaude_%s.ogg" % m), "canção de " + m)
	Jogo.nova_partida(-1, "Teste", {})
	Gente.lembrar("zefa", "roubou"); ok(Gente.relacao("zefa") < -20.0 and "magoada" in Gente.sentimento("zefa"), "roubo magoa")

func t_agua() -> void:
	for id: String in Dados.mundos:
		var d: Dictionary = Dados.mundos[id]
		for a: Dictionary in d.get("aguas", []):
			for t: Array in a.trechos:
				var p := Vector2(t[0], t[1]); var h := Agua.cavar(d, p, 3.0)
				ok(float(a.nivel) - h > Agua.FUNDA + 0.6, "o meio da água não dá pé em " + id, h)
				ok(Agua.nivel(d, p) == float(a.nivel), "lâmina no lugar")
				ok(p.length() + 2.0 < float(d.tamanho) * 0.47, "água dentro do que se alcança", p)
				# Da margem ao fundo sempre dá para andar: nenhuma parede.
				var pior := 0.0; var fora := (Vector2(t[0], t[1]) - Vector2(t[2], t[3])).orthogonal().normalized()
				for i in 60:
					var q := p + fora * i * 0.5
					pior = maxf(pior, absf(Agua.cavar(d, q + fora * 0.5, 0.0) - Agua.cavar(d, q, 0.0)) / 0.5)
				ok(pior < 0.95, "margem que se sobe andando", pior)
			for e: Array in d.estradas: ok(Agua.margem(d, Vector2(e[0], e[1])) > 1.5 and Agua.margem(d, Vector2(e[2], e[3])) > 1.5, "estrada seca")
			for e: Dictionary in d.estruturas: ok(Agua.margem(d, Dados.v2(e.pos)) > 6.0, "construção em terra firme: " + str(e.tipo))
	ok(not Dados.mundos.mercurio.has("aguas") and not Dados.mundos.mercurio.pocas.is_empty(), "mercúrio líquido continua sendo perigo, não água")
	var c := Regioes.com("gaia")
	for q: Array in c.lugares: ok(Agua.margem(c, q[0]) > 6.0, "lugar das quadras fora da água", q[0])

func t_terra() -> void:
	var fora_do_apk := FileAccess.get_file_as_string("res://export_presets.cfg")
	for l: Dictionary in Dados.terra.passos:
		for lado: Dictionary in l.pintura.values():
			for f: String in lado.values(): ok(ResourceLoader.exists(f) and not fora_do_apk.contains(f.trim_prefix("res://") + ","), "pintura vai no APK: " + f)
		for ponta: Array in [[l.a, l.de, l.b], [l.b, l.para, l.a]]:
			var m: Dictionary = Dados.mundos[ponta[0]]
			ok(m.passagens.any(func(p: Dictionary) -> bool: return p.destino == ponta[2] and p.get("a_pe", false)), "passagem a pé em " + str(ponta[0]))
			ok(is_equal_approx(absf(float(ponta[1][1])), float(m.tamanho) * 0.5), "boca na borda de " + str(ponta[0]))
		var a := Passo.new(); var b := Passo.new()
		for p: Passo in [a, b]: add_child(p); p.montar(l)
		a.erguer(); b.erguer()
		ok(str(a._lugares[2]) == str(b._lugares[2]) and str(a._lugares[4]) == str(b._lugares[4]), "mesma semente, mesmo enfeite, venha de que lado vier")
		var degrau := 0.0; var aberto := true; var solto := true
		for i in 400:
			var t := i / 400.0; var p := Vector2(a.eixo(t), -t * a.comp); var q := Vector2(a.eixo(t + 0.0025), -(t + 0.0025) * a.comp)
			if absf(t - Passo.PONTE) * a.comp > 5.0: degrau = maxf(degrau, absf(a.altura(p) - a.altura(q)))
			aberto = aberto and a.dentro(p)
			for tipo: String in a._lugares.get(int(t * a.comp / Passo.PEDACO) + 1, {}):
				for tr: Transform3D in a._lugares[int(t * a.comp / Passo.PEDACO) + 1][tipo]:
					if tr.origin.y > 90.0: solto = false
		ok(degrau < 0.25, "caminho sem degrau", degrau)
		ok(aberto, "o meio do caminho está sempre livre")
		ok(solto, "nada nasce no ar")
		var fora := a.segurar(Vector2(60, -40))
		ok(a.dentro(fora, 0.44), "ninguém sai pela parede", fora)
		ok(a.rocha.visible and a.rocha.mesh.get_surface_count() == 1, "o morro da passagem existe inteiro, numa malha só")
		# A faixa verde da 0.14: encosta que terminava no ar. Toda beirada do paredão tem de acabar debaixo da terra.
		var no_ar := 0.0; var comprido := 0.0
		for n: MeshInstance3D in [a.rocha]:
			var f: PackedVector3Array = (n.mesh as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
			for q: Vector3 in f:
				var t := -q.z / a.comp
				if absf(q.x - a.eixo(t)) > a.meia(t) + Passo.PE - 0.5: no_ar = maxf(no_ar, q.y)
			for k in range(0, f.size(), 3): comprido = maxf(comprido, maxf(f[k].distance_to(f[k + 1]), maxf(f[k + 1].distance_to(f[k + 2]), f[k + 2].distance_to(f[k]))))
		ok(no_ar < 0.6, "paredão termina no chão dos dois lados", no_ar)
		ok(comprido < 20.0, "nenhum triângulo esticado no desfiladeiro", comprido)
		a.queue_free(); b.queue_free()
	Jogo.d.mundos_livres = ["gaia"]; Jogo.d.contadores["pecas_forjadas"] = 0
	ok(not Jogo.passagem_aberta("gaia", "mercurio"), "fechado antes da primeira peça")
	Jogo.d.contadores["pecas_forjadas"] = 1
	ok(Jogo.passagem_aberta("gaia", "mercurio"), "aberto depois da primeira peça")
	ok(not Jogo.passagem_aberta("mercurio", "venus"), "Vênus continua atrás da serpente")

## A toca da aranha: por onde se anda, o que tem dentro, e o que prende quem.
func t_toca() -> void:
	var c := Caverna.new(); add_child(c); c._r.seed = 4117; c._r.frequency = 0.02
	c._casca = Node3D.new(); c.add_child(c._casca); c._casca.position = Vector3(0, Sala.FUNDO, 0)
	var aberto := true; var alto := true; var degrau := 0.0
	for g: Array in Caverna.GALERIAS:
		var antes := INF
		for i in 41:
			var p := Vector2(g[0], g[1]).lerp(Vector2(g[3], g[4]), i / 40.0)
			aberto = aberto and not c.fora_dela(Vector3(p.x, 0, p.y))
			var y := c.chao(p.x, p.y); alto = alto and c.teto(p.x, p.y) - y > 2.4
			if antes != INF: degrau = maxf(degrau, absf(y - antes) / (Vector2(g[0], g[1]).distance_to(Vector2(g[3], g[4])) / 40.0))
			antes = y
	ok(aberto, "toda galeria da toca é livre no meio"); ok(alto, "ninguém bate a cabeça na galeria"); ok(degrau < 0.6, "piso da toca sem degrau", degrau)
	for l: Array in [Caverna.VEIOS, Caverna.BICHOS]:
		for q: Array in l: ok(c.beira(Vector2(q[1], q[2])) > 0.5, "%s dentro da toca" % q[0], [q[1], q[2], c.beira(Vector2(q[1], q[2]))])
	for q: Array in Caverna.OVOS + Caverna.TEIAS: ok(c.beira(Vector2(q[0], q[1])) > 0.5, "ovo e teia dentro da toca", q)
	var chipre := Caverna.VEIOS.filter(func(v: Array) -> bool: return v[0] == "veio_chipre").size()
	ok(chipre * 2 > Caverna.VEIOS.size(), "o Chipre se concentra na toca", chipre)
	c.queue_free()
	var e := Estados.new(); e.aplicar_golpe({"teia": 1.0}, {}); ok(e.tem("teia"), "teia prende")
	var e2 := Estados.new(); e2.aplicar_golpe({"teia": 1.0}, {"teia": 1.0}); ok(not e2.tem("teia"), "quem resiste não fica preso")
	for id: String in ["aranha", "filhote", "aranha_rainha"]: ok(Dados.mobs.has(id), "bicho da toca: " + id)
	ok(not Conquistas.descrever({"dano_contra_aranha": 0.3}).is_empty(), "conquista da Rainha se explica")

## Etapa 5: colmeia que enche de novo, mel e fada na bolsa, espinho que prende, chefe com três fases.
func t_venus_vivo() -> void:
	for id: String in ["abelha", "romantico"]: ok(Dados.mobs.has(id), "bicho de Vênus: " + id)
	for id: String in ["ferrao", "favo_mel", "coracao_pedra"]: ok(Dados.materiais.has(id), "material: " + id)
	for q: Array in Dados.mobs.abelha.queda + Dados.mobs.romantico.queda: ok(Dados.materiais.has(q[0]), "queda existe: " + str(q[0]))
	ok("frasco_vazio" in Dados.npcs.moradores.helena.loja if Dados.npcs.moradores.has("helena") else true, "Helena vende frasco")
	ok(not Alquimia.gasta("fada:2") and Alquimia.gasta("mel:1"), "fada não se gasta, mel sim")
	var guarda: Dictionary = Jogo.d.consumiveis; Jogo.d.consumiveis = {}
	ok(FadaSolta.cor() == 0 and not FadaSolta.no_jarro(), "sem fada, sem luz")
	Jogo.d.consumiveis = {"fada:3": 1}; ok(FadaSolta.cor() == 3 and LuzDeMao.tem(), "fada no jarro vale lanterna")
	Jogo.d.consumiveis = guarda
	var c := Colmeia.new(); c.qual = "teste"; var dia: int = int(Jogo.d.dia)
	c._dado().mel = 0; c._dado().favo = 0; ok(not c.vivo() and c._rotulo() == "", "colmeia vazia")
	Jogo.d.dia = dia + 1; ok(c.vivo() and int(c._dado().mel) == Colmeia.MEL, "colmeia enche no dia seguinte"); Jogo.d.dia = dia; Jogo.d.marcas.erase("colmeias"); c.free()
	var e := Estados.new(); e.aplicar_golpe({"espinho": 1.0}, {}); ok(e.tem("teia") and e.tem("espinho"), "espinho prende"); e.passar(3.0); ok(not e.tem("teia"), "e solta sozinho")
	Jogo.d.marcas["romantico_dia"] = dia; ok(not Romantico.de_volta(), "Narciso descansa"); Jogo.d.dia = dia + Romantico.VOLTA; ok(Romantico.de_volta(), "e volta depois"); Jogo.d.dia = dia; Jogo.d.marcas.erase("romantico_dia")
	var v: Dictionary = Dados.mundos.venus; var p := Dados.v2(v.romantico.pos)
	ok(Agua.margem(v, p) > 1.0 and Agua.margem(v, p) < 12.0, "Narciso na beira do lago", Agua.margem(v, p))
	for q: Array in v.aguas[0].fundo: ok(Agua.margem(v, Vector2(q[1], q[2])) > 0.0, "flor fora da água", [q, Agua.margem(v, Vector2(q[1], q[2]))])
	for m: Mesh in [ModeloRomantico.florete(), ModeloRomantico.faca(), ModeloRomantico.petala(), Espinho.moita(), Fadas.malha(), Colmeia.malha()]: ok(m.get_faces().size() / 3 < 2200 and m.get_surface_count() == 1, "malha leve", m.get_faces().size() / 3)
	ok(not Conquistas.descrever(Dados.conquistas.espelho.efeito).is_empty(), "conquista do Narciso se explica")

# ---------------------------------------------------------------- metal vivo (0.21)
func metal(mats: Array, giz := "") -> MetalVivo:
	var s := MetalVivo.nova()
	var fil := 2 if mats.size() > 4 else 1
	for i in mats.size():
		var f: Dictionary = Dados.material(mats[i]).forma
		s.colocados.append({"mat": mats[i], "pos": Vector2((i / fil) * float(f.comp) * 0.94, (i % fil) * float(f.larg) * 0.95), "rot": 0.0})
	s.firmar(); s.medir(); s.giz = giz; s.acender()
	return s

func aquecer_tudo(s: MetalVivo, ate := 0.85) -> float:
	var t := 0.0
	for q in 6000:
		var e := Leitura.extremos(s)
		var frio := e.x
		for i in range(e.x, e.y + 1): if s.v[i] > 0.0 and s.calor[i] < s.calor[frio]: frio = i
		if s.estado(frio) >= ate: break
		s.aquecer_em(0.02, clampf(frio, e.x + 3, e.y - 3), true, true); t += 0.02
	return t

## Ferreiro que olha o giz: onde está largo, insiste; onde falta corpo, espalha.
func ferreiro(s: MetalVivo, golpes: int, forca := 0.6) -> int:
	var idas := 0; var dados_ := 0; var feitos: Array[int] = [-9]
	while dados_ < golpes and not s.quebrou():
		aquecer_tudo(s); idas += 1
		while dados_ < golpes and not s.quebrou():
			var e := Leitura.extremos(s)
			var r := s.risco_giz()
			var pior := 0.0; var onde := (e.x + e.y) / 2
			for i in range(e.x, e.y + 1):
				var d := s.w[i] - r[i] if r[i] > 0.0 else 0.1
				if d < 0.0 and absi(feitos[-1] - i) < 4: continue      # para engrossar, muda de lugar
				if absf(d) - s.cansaco[i] * 0.05 > pior: pior = absf(d) - s.cansaco[i] * 0.05; onde = i
			if s.estado(onde) < 0.1: break
			var vezes := 4 if r[onde] <= 0.0 or s.w[onde] > r[onde] else 1
			for k in vezes:
				if s.estado(onde) < 0.0: break
				s.martelar(s.x_de(clampi(onde, 1, 38)), s.c[onde], forca); dados_ += 1; feitos.append(onde)
				for q in 18: s.aquecer_em(0.02, 0, false, false)
	return idas

func t_metal_vivo() -> void:
	# Calor por área: só esquenta quem está na brasa.
	var s := metal(["minerio_ferro"])
	var e := Leitura.extremos(s)
	for q in 150: s.aquecer_em(0.02, e.x + 3, true, true)
	ok(s.estado(e.x + 3) > 0.0 and s.estado(e.y) < -0.8, "esquenta só onde está na brasa", [s.estado(e.x + 3), s.estado(e.y)])
	print("  fogo inteiro de um lingote: %.1f s; de três: %.1f s" % [aquecer_tudo(metal(["minerio_ferro"])), aquecer_tudo(metal(["minerio_ferro", "minerio_ferro", "minerio_ferro"]))])
	# Insistir na ponta fecha a ponta de verdade: a lâmina não termina em toco.
	var bico := metal(["minerio_ferro", "minerio_ferro"]); var largo := bico.w[Leitura.extremos(bico).y]
	for q in 9:
		aquecer_tudo(bico)
		var fim := Leitura.extremos(bico).y
		bico.martelar(bico.x_de(fim - 1), bico.c[fim - 1], 0.6)
	var y := Leitura.extremos(bico).y
	ok(bico.v[y] / bico.w[y] < bico.v[y - 6] / bico.w[y - 6], "a ponta não vira toco alto", [bico.v[y] / bico.w[y], bico.v[y - 6] / bico.w[y - 6]])
	ok(bico.w[y] < largo * 0.35 and bico.w[y] < bico.w[y - 4] * 0.75, "a ponta fecha", [largo, Array(bico.w).slice(y - 7, y + 1)])
	# Frio resiste e trinca; quente cede.
	var frio := metal(["minerio_ferro"]); var meio := (e.x + e.y) / 2
	var w0 := frio.w[meio]
	var ev := frio.martelar(frio.x_de(meio), frio.c[meio], 0.6)
	ok(ev.frio and frio.trinca > 0.05 and absf(frio.w[meio] - w0) < 0.05, "frio não cede e trinca", [frio.trinca, frio.w[meio] - w0])
	var n := 1
	while not frio.quebrou() and n < 30: frio.martelar(frio.x_de(meio), frio.c[meio], 0.6); n += 1
	ok(n >= 3 and n <= 9, "a trinca avisa antes de partir", n)
	# Mesmo lugar estica e afina; espalhado engrossa e encurta.
	var a := metal(["minerio_ferro"]); var b := metal(["minerio_ferro"])
	aquecer_tudo(a); aquecer_tudo(b)
	var va := a.volume()
	var ca := (Leitura.extremos(a).y - Leitura.extremos(a).x + 1) * a.dx
	for q in 10:
		a.martelar(a.x_de(meio), a.c[meio], 0.7)
		b.martelar(b.x_de(e.x + 2 + (q * 7) % (e.y - e.x - 3)), 0.0, 0.7)
	var ca2 := (Leitura.extremos(a).y - Leitura.extremos(a).x + 1) * a.dx
	var cb2 := (Leitura.extremos(b).y - Leitura.extremos(b).x + 1) * b.dx
	ok(ca2 > ca * 1.12 and a.w[meio] < w0 * 0.85, "insistir estica e afina", [ca, ca2, w0, a.w[meio]])
	ok(cb2 <= ca + 0.01 and b.w[meio] > w0 * 1.08, "espalhar junta e engrossa", [ca, cb2, w0, b.w[meio]])
	ok(absf(a.volume() - va) < va * 0.01, "matéria não some", [va, a.volume()])
	# Trinca fecha a quente com batida leve.
	var so := metal(["minerio_ferro"]); so.martelar(so.x_de(meio), so.c[meio], 0.6); so.martelar(so.x_de(meio), so.c[meio], 0.6)
	var t0 := so.trinca
	aquecer_tudo(so, 0.7)
	var sd := so.martelar(so.x_de(meio), so.c[meio], 0.4)
	ok(sd.solda and so.trinca < t0 * 0.6, "batida leve fecha trinca quente", [t0, so.trinca])
	# Beirada entorta.
	var cu := metal(["minerio_ferro", "minerio_ferro"]); aquecer_tudo(cu); var ec := Leitura.extremos(cu)
	for q in 8: cu.martelar(cu.x_de((ec.x + ec.y) / 2 + q % 3), cu.c[(ec.x + ec.y) / 2 + q % 3] + cu.w[(ec.x + ec.y) / 2] * 0.95, 0.8)
	ok(absf(Leitura.curvatura(Array(cu.c), Array(cu.w), cu.dx * 40)) > 0.03, "bater na beirada faz curva", Leitura.curvatura(Array(cu.c), Array(cu.w), cu.dx * 40))
	# Um ferreiro atento faz de cada quantidade uma arma que se reconhece.
	for q: Array in [[1, "adaga", ["adaga"]], [2, "", ["espada_curta", "adaga"]], [3, "", ["espada"]], [6, "", ["espadao"]], [1, "machado", ["machado"]], [1, "lanca", ["lanca", "adaga"]]]:
		var l: Array = []; for k in int(q[0]): l.append("minerio_ferro")
		var f := metal(l, q[1])
		var idas := 0
		if q[1] == "machado":         # espalha de um lado, insiste do outro
			for g in 40:
				var ex := Leitura.extremos(f)
				if g % 10 == 0: aquecer_tudo(f)
				var onde: int = ex.y - [1, 5, 8][g % 3] if g % 10 < 6 else ex.x + 2 + (g / 10) % 2 * 3
				f.martelar(f.x_de(onde), f.c[onde], 0.7)
		else: idas = ferreiro(f, 26 + int(q[0]) * 4)
		var lido := Leitura.ler(f)
		print("  %d ferro giz '%s': %s cert %.2f forma %.2f sustento %.2f trinca %.2f idas %d comp %.0f golpes %d" % [q[0], q[1], lido.tipo, lido.certeza, f.forma(), Leitura.sustento(f).valor, f.trinca, idas, lido.comp, f.golpes])
		ok(lido.tipo in q[2] and not f.quebrou(), "%d ferro vira %s" % [q[0], q[2][0]], lido.tipo)
		ok(f.forma() > (0.55 if q[1] == "machado" else 0.7), "o giz leva à forma", f.forma())
	# Têmpera: rápida dá dano, devagar dá velocidade.
	var it := {}
	for l: String in ["agua", "neve", "oleo", ""]:
		Jogo.rng.seed = 5
		var f := metal(["minerio_ferro", "minerio_ferro"]); ferreiro(f, 34); aquecer_tudo(f, 0.6)
		if l == "": f.ao_ar()
		else: f.banhar(l, MetalVivo.IDEAL)
		f.lixa.fill(1.2)
		var r := f.concluir()
		if not r.ok: print("  %s: %s trinca %.2f" % [l, r.causa, f.trinca]); continue
		it[l] = FabricaItem.novo_item(r.tipo, {"lamina": r.parte})
		print("  banho '%s': dano %.1f vel %.2f conforto %.2f trinca %.2f nota %.2f q %d %s chance %.2f" % [l, it[l].atributos.dano, it[l].atributos.vel, it[l].atributos.conforto, f.trinca, r.nota, r.parte.qualidade, f.notas, f.chance_lendaria()])
	ok(it.agua.atributos.dano / Dados.qualidade(it.agua.qualidade).mult > it.oleo.atributos.dano / Dados.qualidade(it.oleo.qualidade).mult * 1.05 and it.oleo.atributos.vel > it.agua.atributos.vel * 1.04, "rápida morde, devagar é ligeira")
	# Lendária: só sem erro, e ainda assim rara. Um erro de etapa e o teto é S.
	var conta := {"certo": 0, "erro": 0, "epico": 0}
	for k in 60:
		for modo: String in ["certo", "erro"]:
			var f := metal(["minerio_ferro", "minerio_ferro"]); ferreiro(f, 34); aquecer_tudo(f, 0.6)
			f.banhar("oleo", MetalVivo.IDEAL + (0.0 if modo == "certo" else f.folga_banho("oleo") * 1.3)); f.lixa.fill(1.2)
			var r := f.concluir()
			if r.ok and int(r.parte.qualidade) == 5: conta[modo] += 1
			if r.ok and modo == "certo" and int(r.parte.qualidade) == 4: conta.epico += 1
	print("  lendárias em 60: ", conta)
	ok(conta.erro == 0 and conta.certo >= 3 and conta.certo <= 30 and conta.epico >= 20, "lendária é rara e não perdoa erro", conta)
	ok(MetalVivo.nota_lixa(0.0) == 0.0 and MetalVivo.nota_lixa(1.2) == 1.0 and MetalVivo.nota_lixa(2.6) < 0.4, "rebolo: pouco, no ponto, demais")
	# Peça antiga, sem têmpera guardada, continua com os mesmos números.
	var velha := FabricaItem.inicial("machado", Dados.forja.inicial.machado); var d0: float = velha.atributos.dano
	FabricaItem.recalcular(velha)
	ok(velha.atributos.dano == d0 and not velha.partes.cabeca.has("tempera"), "peça antiga não muda")

# ---------------------------------------------------------------- som
func t_som() -> void:
	for n: String in ["Musica", "Ambiente", "Dentro", "Efeitos"]: ok(AudioServer.get_bus_index(n) > 0, "canal " + n)
	ok(AudioServer.get_bus_effect(0, AudioServer.get_bus_effect_count(0) - 1) is AudioEffectHardLimiter, "limite no fim do canal geral")
	for n: String in ["menu", "gaia_dia", "vila", "taverna", "mercurio", "venus", "noite", "boss", "boss_romantico", "cogumelos"]: ok(ResourceLoader.exists(Trilha.MUSICA % n), "música " + n)
	for n: String in ["vento", "vento_oco", "floresta", "jardim", "grilos", "rio", "fogueira", "conversa", "gotas"]: ok(ResourceLoader.exists(Trilha.AMBIENTE % n), "ambiente " + n)
	# Todo som gravado tem origem escrita, e todo nome pedido no código existe.
	var de: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://recursos/sons/origem.json"))
	var orfaos: Array = []
	for f in DirAccess.get_files_at("res://recursos/sons/sfx"): if f.ends_with(".ogg") and not de.has("sfx/" + f): orfaos.append(f)
	ok(orfaos.is_empty(), "todo som tem origem registrada", orfaos)
	var rx := RegEx.create_from_string("Som\\.(?:tocar|em)\\(([^)]*)")
	var aspas := RegEx.create_from_string("\"([a-z_]+)\""); var falta := {}
	for c: String in _scripts("res://scripts"):
		for m in rx.search_all(FileAccess.get_file_as_string(c)):
			var alvo := m.get_string(1).split(",")[0]
			for a in aspas.search_all(alvo):
				var s := a.get_string(1)
				if Som._variacoes(s) == 0 and not Som.RECEITAS.has(s) and not s in ["tipo", "oleo", "arma", "som", "minerio", "pesado", "mole", "crianca", "explosivo", "lodo", "ruim", "zonzo"]: falta[s] = c.get_file()
	ok(falta.is_empty(), "todo som pedido existe", falta)
	# Repetir não toca duas vezes a mesma variação, e o mesmo som não empilha no mesmo instante.
	var antes := -1; var repetiu := false
	for i in 12: Som._fonte("passo_grama"); var k: int = Som._ultima.passo_grama; repetiu = repetiu or k == antes; antes = k
	ok(not repetiu, "variação não repete em seguida")
	ok(Som._pode("teste_som") and not Som._pode("teste_som"), "som igual não empilha")
	# Trocar de música muitas vezes não acumula tocador.
	var t: Trilha = Som.trilha; t.set_process(false)
	for i in 40:
		t.tocar(["gaia_dia", "mercurio", "boss", "venus", "noite"][i % 5], 0.2)
		OS.delay_msec(12)
		for q in 12: t._misturar(0.05)
	t.tocar("", 0.2)
	for q in 60: OS.delay_msec(3); t._misturar(0.05)
	ok(t.carga().x == 0, "nenhuma música sobra depois de 40 trocas", t.carga())
	t.set_process(true)
	# Opção antiga sem os volumes novos abre com os de fábrica.
	for k: String in ["vol_musica", "vol_ambiente", "vol_efeitos", "mudo"]: ok(Jogo.opcoes.has(k) and Ajustes.PADRAO.has(k), "opção " + k)
	Jogo.opcoes.mudo = true; Som.regular(Jogo.opcoes); ok(AudioServer.is_bus_mute(0), "mudo cala")
	Jogo.opcoes.mudo = false; Som.regular(Jogo.opcoes); ok(not AudioServer.is_bus_mute(0), "e volta")
	ok(Jogador.som_do_golpe({"tipo": "espadao"}, false) == "corte_pesado" and Jogador.som_do_golpe({"tipo": "adaga"}, true) == "adaga_ar", "cada arma tem seu corte")

func _scripts(p: String) -> Array:
	var r: Array = []
	for d in DirAccess.get_directories_at(p): r.append_array(_scripts(p + "/" + d))
	for f in DirAccess.get_files_at(p): if f.ends_with(".gd"): r.append(p + "/" + f)
	return r

# ---------------------------------------------------------------- Sombra Romântica
func t_romantica() -> void:
	ok(Dados.mobs.romantico.nome == "Sombra Romântica", "nome do chefe")
	var e := Estados.new()
	e.aplicar_golpe({"romance": 0.7}); ok(e.tem("enamorado") and e.passar(0.1) == 0.0, "veneno romântico não tira vida"); ok(e.lentidao() < 0.8 and e.lentidao() > 0.6, "atrasa sem prender", e.lentidao())
	ok(float(e.ativos.enamorado.tempo) <= 4.0, "dura pouco", e.ativos)
	for i in 50: e.passar(0.1)
	ok(not e.tem("enamorado") and e.lentidao() == 1.0, "e passa sozinho")
	e.aplicar_golpe({"cogumelo": 1.0}); ok(e.tem("zonzo") and float(e.ativos.zonzo.tempo) < 4.0, "esporo confunde por pouco tempo", e.ativos)
	ok(Jogador.RESPIRO >= 4000, "há respiro entre duas confusões")
	for m: Mesh in [CoracaoRaiz.pedra(), CoracaoRaiz.raizes()]: ok(m.get_faces().size() / 3 < 1500, "malha leve do coração", m.get_faces().size() / 3)
	ok(Romantico.CASCA < 0.6 and CoracaoRaiz.FORCA < float(Dados.mobs.romantico.vida) * 0.4, "o coração é mesmo o caminho mais curto")

# ---------------------------------------------------------------- campo de cogumelos, duendes e o back
func t_cogumelos() -> void:
	var g: Dictionary = Dados.mundos.gaia; var c := Dados.v2(g.campo_cogumelo.pos); var r := float(g.campo_cogumelo.raio)
	ok(Agua.margem(g, c) > r and c.length() + r < float(g.tamanho) * 0.47, "o campo cabe em terra firme", Agua.margem(g, c))
	ok(not Regioes.com("gaia").lugares.any(func(l: Array) -> bool: return c.distance_to(l[0]) < r), "nenhuma quadra nasce em cima")
	for k: String in ["erva_risonha", "palha_milho", "pimenta_jamaica", "gengibre", "tomilho"]: ok(Dados.materiais.has(k), "material " + k)
	for k: String in ["duende", "back"]: ok(Dados.alquimia.resultados.has(k), "frasco " + k)
	ok(Dados.npcs.moradores.jambo.loja.has("cogumelo") and Dados.npcs.moradores.jambo.loja.has("pimenta_jamaica"), "Jambo vende cogumelo e tempero")
	ok(float(Dados.mobs.cogumelo_vivo.aviso) >= 0.8 and float(Dados.mobs.cogumelo_vivo.dano) <= 1.0, "o cogumelo avisa antes e quase não fere")
	# Sorte do duende: pequena, só com ele na bolsa ou na forja, e uma vez só.
	var d0 := Sorte.desvio_do_jogador(); var q0 := Sorte.queda(0.5)
	ok(not Duende.ativo(), "sem duende, sem sorte")
	Jogo.dar_consumivel("duende", 2); ok(Duende.na_bolsa() == 1 and Duende.ativo(), "duende na bolsa conta")
	ok(is_equal_approx(Sorte.desvio_do_jogador() - d0, Duende.SORTE_DESVIO) and Sorte.queda(0.5) > q0 and Sorte.queda(0.5) < q0 * 1.3, "ajuda pouco no desvio e na queda", [Sorte.desvio_do_jogador() - d0, Sorte.queda(0.5)])
	ok(Alquimia.gasta("duende:2") == false and Alquimia.gasta("back:1"), "a garrafa não se gasta; o back sim")
	Jogo.d.consumiveis.clear(); Jogo.d.marcas["duende_forja"] = 3; Ambiente.na_forja = true; ok(Duende.ativo(), "na prateleira vale para quem forja"); Ambiente.na_forja = false; ok(not Duende.ativo(), "longe da forja não vale"); Jogo.d.marcas.erase("duende_forja")
	# O back: enfeite puro.
	ok(not TelaMarcenaria.da_back(), "sem erva não enrola"); Jogo.dar("erva_risonha", 2, true); Jogo.dar("palha_milho", 1, true); ok(TelaMarcenaria.da_back(), "com erva e palha enrola")
	var antes := [Sorte.desvio_do_jogador(), Evolucao.vel_correr(), Evolucao.folego_max(), Evolucao.vida_max(), Evolucao.janela_aparar()]
	Brisa.acender(); ok(Brisa.forca() > 0.9, "a brisa bate"); ok(antes == [Sorte.desvio_do_jogador(), Evolucao.vel_correr(), Evolucao.folego_max(), Evolucao.vida_max(), Evolucao.janela_aparar()], "e não muda número nenhum de luta"); Brisa.apagar(); ok(Brisa.forca() == 0.0, "e passa")
	# Save de antes desta branch não tem nada disto e continua valendo.
	var velho := Jogo.estado_novo(); ok(not velho.marcas.has("duende_forja") and velho.consumiveis.is_empty(), "save antigo não precisa de campo novo")
	for m: Mesh in [CampoCogumelo.gigante(0), CampoCogumelo.casinha()]: ok(m.get_faces().size() / 3 < 1200, "malha leve do campo", m.get_faces().size() / 3)
	var mc := ModeloCogumelo.new(); add_child(mc); mc.montar(Dados.mobs.cogumelo_vivo)
	for e: String in ["parado", "andar", "aviso", "ataque", "tonto", "dormir", "morto"]: mc.animar(e, 1.0, 0.05)
	ok(mc.get_child_count() > 0, "o cogumelo com pernas se monta e anima"); mc.free()
	# Bicho bem de costas também se vira e vem.
	var vira := Vector3.FORWARD; var quer := Vector3.BACK
	for i in 60:
		if vira.dot(quer) < -0.98: vira = vira.rotated(Vector3.UP, 0.25)
		vira = vira.lerp(quer, 5.0 / 60.0).normalized()
	ok(vira.dot(quer) > 0.95, "de costas ele se vira", vira)

# --- visual de conto escuro: CRT, cara da lua, vila
func t_visual() -> void:
	var antes: Dictionary = Jogo.opcoes.duplicate()
	ok(Crt.NOMES.size() == 4 and Crt.NIVEL.size() == 4, "quatro níveis de CRT")
	Jogo.opcoes.efeitos_tela = true; Jogo.opcoes.qualidade = Ajustes.AUTOMATICO + 1 if Ajustes.AUTOMATICO == 0 else 0
	for n in 4: Jogo.opcoes.crt = n; ok(Crt.nivel() == n, "CRT obedece a opção", n)
	for n in range(2, 4): ok(Crt.NIVEL[n].linha > Crt.NIVEL[n - 1].linha and Crt.NIVEL[n].canto > Crt.NIVEL[n - 1].canto, "cada nível é mais forte que o outro", n)
	Jogo.opcoes.efeitos_tela = false; ok(Crt.nivel() == 0, "efeitos de tela desligados levam a CRT junto")
	var c := Crt.new(); add_child(c); ok(c.layer < 5, "CRT fica abaixo do que se lê"); c._process(0.1); ok(not c.visible, "CRT desligada não desenha nada"); c.queue_free()
	Jogo.opcoes = antes
	var campo := Ambiente.campo; var hora: float = Jogo.d.get("hora", 12.0); Ambiente.campo = 1.0; ok(Ambiente.humor() == 3, "no campo a lua fica com olho em espiral")
	Ambiente.campo = 0.0; Jogo.d.hora = 4.0
	if not is_instance_valid(Jogo.mundo) or Jogo.mundo.id != "venus": ok(Ambiente.humor() == 4, "de madrugada a lua tem sono")
	Jogo.d.hora = hora; Ambiente.campo = campo
	ok(NoiteDaVila.tocha().get_surface_count() > 0 and NoiteDaVila.malha_torre().get_surface_count() > 0, "tocha e torre têm malha")
	# Modelos de base CC0, no Git: existem até com a pasta dos outros desligada.
	Modelos.desligado = true
	for q: Array in [["cogumelo", 2800], ["duende", 3600], ["gato", 2800]]:
		ok(Modelos.tem(q[0] + ".scn") and Modelos.tem(q[0] + "_0.res"), "modelo no jogo", q[0])
		var ms: Mesh = Modelos.pegar(q[0] + "_0.res"); ok(ms.surface_get_array_index_len(0) / 3 <= int(q[1]), "modelo leve", [q[0], ms.surface_get_array_index_len(0) / 3])
	Modelos.desligado = false
	var mv := ModeloCC0.new(); add_child(mv); mv.montar(Dados.mobs.cogumelo_vivo)
	for e: String in ["parado", "aviso", "ataque", "tonto", "dormir", "apanha", "morto"]: mv.animar(e, 1.0, 0.05)
	ok(mv._esq.get_bone_count() > 20, "cogumelo tem esqueleto"); mv.queue_free()
	var bolsa: Dictionary = Jogo.d.materiais.duplicate(); var cons: Dictionary = Jogo.d.consumiveis.duplicate()
	Jogo.d.materiais.clear(); Jogo.d.consumiveis.clear(); ok(Jambo._qual() == -1, "Jambo sem cogumelo só conversa")
	for tr: Array in Jambo.TROCAS:
		ok(Dados.alquimia.resultados.has(str(tr[1]).get_slice(":", 0)), "Jambo devolve frasco que existe", tr[1])
		for k: String in tr[0]: ok(not Dados.material(k).is_empty(), "Jambo pede material que existe", k); Jogo.dar(k, 5, true)
	ok(Jambo._qual() == -1, "sem frasco vazio, nada feito"); Jogo.dar("frasco_vazio", 1, true); ok(Jambo._qual() == 0, "com cogumelo e frasco, troca")
	Jogo.d.materiais = bolsa; Jogo.d.consumiveis = cons

# --- arma viva: nível, refino, remendo, balanço, sigilo, grau de efeito
func t_arma_viva() -> void:
	var guarda: Dictionary = Jogo.d.duplicate(true)
	var it := _espada_qualquer()
	var velho: Dictionary = it.duplicate(true); for k: String in ["uso", "nivel_uso", "refino", "remendos", "duende"]: velho.erase(k)
	FabricaItem.recalcular(velho); ok(ArmaViva.nivel(velho) == 1 and is_equal_approx(velho.atributos.dano, it.atributos.dano), "arma de save antigo abre no nível 1 com o mesmo dano")
	var d0: float = it.atributos.dano; var s0 := int(it.slots)
	ok(not ArmaViva.usar(it, 1.0) and ArmaViva.usar(it, 14.0) and ArmaViva.nivel(it) == 2, "usar sobe de nível"); ok(it.atributos.dano >= d0, "nível soma dano")
	ArmaViva.usar(it, 9999.0); ok(ArmaViva.nivel(it) == ArmaViva.NIVEL_MAX, "nível tem teto", ArmaViva.nivel(it)); ok(it.atributos.dano < d0 * 1.25, "nível não vira outra arma", [d0, it.atributos.dano])
	ok(int(it.slots) == s0 + 2, "níveis abrem dois encaixes", [s0, it.slots]); var d1: float = it.atributos.dano; FabricaItem.recalcular(it); FabricaItem.recalcular(it); ok(is_equal_approx(d1, it.atributos.dano), "recalcular não acumula")
	# Efeito que cresce com a arma
	it.nivel_uso = 1; it.uso = 0.0; it.encantos = ["runa_brasa"]; FabricaItem.recalcular(it); var f1: float = FabricaItem.naturezas_golpe(it).fogo
	it.nivel_uso = 10; it.refino = 5; FabricaItem.recalcular(it); var f2: float = FabricaItem.naturezas_golpe(it).fogo
	ok(ArmaViva.grau(f2) == 3 and ArmaViva.grau(f1) < 3, "fogo do começo não é o fogo do fim", [f1, f2]); ok(ArmaViva.dura("fogo", f2) > ArmaViva.dura("fogo", f1), "fogo forte dura mais")
	var fi := FabricaItem.descrever(it); for q: String in ["Fogo III", "Runa da Brasa", "Balanço", "Nível 10", "Encaixes", "refino +5", "peso"]: ok(q in fi, "a ficha mostra", q)
	it.encantos = ["gosma", "pena_dodo", "olho_hipnotico"]; FabricaItem.recalcular(it); ok(FabricaItem.naturezas_golpe(it).has("gosma") and float(it.atributos.critico) > 0.0, "gosma gruda e olho acha ponto fraco"); ok("Gosma" in FabricaItem.descrever(it), "gosma na ficha")
	for k: String in ArmaViva.SIGILOS: ok(not Dados.material(k).is_empty() and Encantamento.pode_encaixar(k), "sigilo existe e encaixa", k)
	# Balanço
	var leve := {"tipo": it.tipo, "atributos": {"equilibrio": 95.0}}; var torta := {"tipo": it.tipo, "atributos": {"equilibrio": 10.0}}
	ok(ArmaViva.folego(leve) < 0.8 and ArmaViva.folego(torta) > 1.2 and ArmaViva.folego({}) == 1.0, "balanço muda o fôlego")
	# Bancada
	it.encantos = []; it.refino = 0; it.desgaste = 0.0; it.nivel_uso = 1; FabricaItem.recalcular(it); Jogo.d.ouro = 9999; var c := ArmaViva.custo_refino(it); for k: String in ["carvao", "pedra", ArmaViva._principal(it)]: Jogo.d.materiais[k] = 200
	ok(not ArmaViva.refinar(it, 0.0).get("ruim", false) and ArmaViva.refino(it) == 1, "refina"); ok(Jogo.qtd("carvao") < 200 and Jogo.qtd(c.keys()[0]) < 200, "refinar cobra material")
	var g0: float = it.desgaste; ok(ArmaViva.refinar(it, 0.999).get("ruim", false) and ArmaViva.refino(it) == 1 and it.desgaste > g0 and not FabricaItem.quebrado(it), "falha gasta mas não destrói")
	for i in 4: ArmaViva.refinar(it, 0.0)
	var q0: int = it.partes[FabricaItem.id_principal(it.tipo)].qualidade; ArmaViva.refinar(it, 0.0); ok(int(it.partes[FabricaItem.id_principal(it.tipo)].qualidade) == q0 + 1 and ArmaViva.refino(it) == 0, "depois do +5 a qualidade sobe")
	it.desgaste = float(it.atributos.durabilidade) * 0.6; ok(ArmaViva.amolar(it) and FabricaItem.desgaste(it) < 0.4, "amolar devolve o fio")
	it.desgaste = float(it.atributos.durabilidade) * 1.1; ok(FabricaItem.quebrado(it) and not ArmaViva.amolar(it), "quebrada não se amola"); var du: float = it.atributos.durabilidade
	ok(ArmaViva.remendar(it) and not FabricaItem.quebrado(it) and it.atributos.durabilidade < du, "remendo levanta e encurta a vida")
	for i in 5: it.desgaste = 9999.0; ArmaViva.remendar(it)
	ok(int(it.remendos) == ArmaViva.REMENDOS_MAX and FabricaItem.quebrado(it), "remendo tem limite"); it.desgaste = 9999.0; ok(ArmaViva.descuido(it) and it.partes[FabricaItem.id_principal(it.tipo)].defeitos.has("trincada"), "bater com arma quebrada trinca a lâmina")
	# Duende no cabo
	it.nivel_uso = 3; FabricaItem.recalcular(it); Jogo.d.consumiveis = {"duende:2": 1}; ok(ArmaViva.por_duende(it) and Duende.na_bolsa() < 0 and ArmaViva.ocupados(it) == 1, "duende engarrafado ocupa encaixe"); ArmaViva.tirar_duende(it); ok(Duende.na_bolsa() == 1, "e volta para a bolsa")
	var ida: Dictionary = JSON.parse_string(JSON.stringify(it)); FabricaItem.recalcular(ida); ok(is_equal_approx(float(ida.atributos.dano), float(it.atributos.dano)) and ArmaViva.nivel(ida) == 3, "arma viva passa pelo save")
	Jogo.d = guarda

func _espada_qualquer() -> Dictionary:
	var ps := {}
	for d: Dictionary in Dados.tipos.espada_curta.partes: ps[d.id] = FabricaItem.parte_crua("espada_curta", d.id, "couro_javali" if d.classe == "contato" else "minerio_ferro")
	return FabricaItem.novo_item("espada_curta", ps)

# --- a revelação da peça pronta
func t_revelacao() -> void:
	var it := _espada_qualquer(); ok(Revelacao.efeito(it) == "", "ferro puro não tinge a luz")
	ok(Revelacao.luz(it, 2) == Raridade.cor(2), "sem efeito, a luz é da raridade")
	for q: Array in [["runa_brasa", "fogo"], ["runa_geada", "gelo"], ["olho_hipnotico", "sono"], ["pena_dodo", "vento"]]: it.encantos = [q[0]]; FabricaItem.recalcular(it); ok(Revelacao.efeito(it) == q[1], "efeito forte dá a cor", q)
	for n: String in ["fogo", "veneno", "sono", "vento", "mercurio", "eletrico", "gelo"]: ok(Revelacao.COR_EFEITO.has(n), "cor do efeito", n)
	ok(Revelacao.degrau(2) == 0 and Revelacao.degrau(4) == 1 and Revelacao.degrau(5) == 2 and Revelacao.FICHA[2] > Revelacao.FICHA[1] and Revelacao.FICHA[1] > Revelacao.FICHA[0], "quanto mais rara, mais tempo")
	for q: int in [1, 4, 5]:
		var r := Revelacao.new(); r.item = it; r.q = q; add_child(r); var ficha := [false]; r.pronta.connect(func() -> void: ficha[0] = true); var giro: Vector3 = r._foto._no.rotation
		r._process(0.2); ok(not ficha[0], "a ficha espera", q); for i in 50: r._process(0.1); r._foto._process(0.1)
		ok(ficha[0] and r._foto._no.rotation == giro, "a ficha vem depois, e a peça não gira", q); r.queue_free()
	var pula := Revelacao.new(); pula.item = it; pula.q = 5; add_child(pula); var foi := [false]; pula.pronta.connect(func() -> void: foi[0] = true); pula._process(0.1); pula.pular(); pula._process(0.02); ok(foi[0], "tocar na tela pula a espera"); pula.queue_free()
