class_name Leitura
## Olha a peça como um ferreiro velho olharia: aguenta? parece o quê?
## Nada aqui é receita. A forma e a quantidade de matéria dizem o que a peça virou.

const FIM := 4        ## colunas da ponta que podem ser finas sem reclamar

## Primeira e última coluna do corpo. Rebarba fina que escapou do martelo não é peça.
static func extremos(s: SessaoForja) -> Vector2i:
	var m := 0.0
	for x in s.v: m = maxf(m, x)
	var a := -1
	var b := -1
	for i in s.v.size():
		if s.v[i] > m * 0.09:
			if a < 0: a = i
			b = i
	return Vector2i(a, b)

## {valor 0-1, tensao: por coluna, pior: coluna, motivo: "", "fina", "peso", "vao", "torta"}
static func sustento(s: SessaoForja) -> Dictionary:
	var N := SessaoForja.N
	var ten := PackedFloat32Array()
	ten.resize(N)
	ten.fill(0.0)
	var r := {"valor": 0.0, "tensao": ten, "pior": -1, "motivo": "vao"}
	if s.v.size() < N or s.mistura.is_empty(): return r
	var e := extremos(s)
	if e.x < 0: return r
	var peso := float(s.mistura.peso)
	var forca := 0.35 + float(s.mistura.resistencia) * 0.8 + float(s.mistura.dureza) * 0.3 + float(s.mistura.flex) * 0.25
	var comp := (e.y - e.x + 1) * s.dx
	var wmax := 0.0
	var vol := 0.0
	for i in range(e.x, e.y + 1):
		wmax = maxf(wmax, s.w[i])
		vol += s.v[i]
	# Pano e pena dobram, não quebram; e ninguém bate de alavanca com uma ponta de flecha.
	var esguia := smoothstep(1.6, 4.0, comp / maxf(2.0 * wmax, 0.1)) * (1.0 - _parcela(s, ["couro", "pele", "fibra", "pena", "planta", "carne"]))
	var porte := clampf(vol / 300.0, 0.02, 1.0)
	var fininho := pow(porte, 0.33)
	# Segura-se pela ponta mais grossa: o resto pende e bate.
	var esq := 0.0
	var dir := 0.0
	var terco := maxi(1, (e.y - e.x + 1) / 3)
	for k in terco:
		esq += s.v[e.x + k]
		dir += s.v[e.y - k]
	var pega := e.x if esq >= dir else e.y
	var passo := 1 if pega == e.x else -1
	var fim := e.y if pega == e.x else e.x
	var momento := 0.0
	var massa := 0.0
	var vao := false
	var i := fim
	while true:
		# Caminha da ponta para a mão somando o que pende além daqui.
		var alem := absf(fim - i) * s.dx
		if s.v[i] <= vol / (e.y - e.x + 1) * 0.02:
			vao = true
			ten[i] = 2.0
		else:
			var area := s.v[i] / s.dx
			var t := (momento + 390.0 * porte * alem) / (pow(area, 1.5) * forca * 2300.0) * esguia
			var h := area / (2.0 * s.w[i])
			if absi(fim - i) >= FIM:
				t += clampf(inverse_lerp(0.42 * fininho, 0.12 * fininho, minf(h, s.w[i])), 0.0, 1.0) * 0.8 * (1.0 - float(s.mistura.flex)) * (0.3 + esguia * 0.7)
			# O pé da peça entra no cabo: ali quem segura é a madeira.
			ten[i] = t if absi(i - pega) >= 3 else t * 0.35
		massa += s.v[i] * peso
		momento += massa * s.dx
		if i == pega: break
		i -= passo
	# Um ponto só já parte: vale a média das três piores colunas.
	var ord := Array(ten)
	ord.sort()
	var pior: float = (ord[-1] + ord[-2] + ord[-3]) / 3.0
	for k in N:
		if r.pior < 0 or ten[k] > ten[r.pior]: r.pior = k
	var torta := clampf((_ondula(s, e) - 0.35) * 0.7, 0.0, 0.5)
	var bruto := vol * peso * esguia
	var pesada := clampf((bruto - 1650.0) / 2200.0, 0.0, 0.7)
	r.valor = clampf(1.0 - clampf((pior - 0.22) * 0.95, 0.0, 1.0) - torta - pesada, 0.0, 1.0)
	if vao: r.valor = 0.0
	r.motivo = "vao" if vao else "" if r.valor > 0.62 else "peso" if pesada > maxf(torta, pior * 0.6) else "torta" if torta > pior * 0.6 else "fina"
	return r

## Desvio do meio em relação a uma curva suave: gancho é estilo, tremido é defeito.
static func _ondula(s: SessaoForja, e: Vector2i) -> float:
	var t := 0.0
	var p := 0.0
	for i in range(e.x + 2, e.y - 1):
		if s.v[i] <= 0.0 or s.v[i - 2] <= 0.0 or s.v[i + 2] <= 0.0: continue
		t += absf(s.c[i] - (s.c[i - 2] + s.c[i + 2]) * 0.5)
		p += s.w[i]
	return t / maxf(p, 0.1) * 3.0

static func _parcela(s: SessaoForja, tipos: Array) -> float:
	var t := 0.0
	for id: String in s.mats:
		if Dados.material(id).tipo in tipos: t += float(s.mats[id])
	return t

## {tipo, certeza 0-1, estranha 0-1, virada: a ponta ficou à esquerda, comp}
static func ler(s: SessaoForja) -> Dictionary:
	var e := extremos(s)
	var r := {"tipo": "", "certeza": 0.0, "estranha": 0.0, "virada": false, "comp": 0.0}
	if e.x < 0 or s.mistura.is_empty(): return r
	var n := e.y - e.x + 1
	var comp := n * s.dx
	var wmax := 0.0
	var area := 0.0
	var vol := 0.0
	for i in range(e.x, e.y + 1):
		wmax = maxf(wmax, s.w[i])
		area += 2.0 * s.w[i] * s.dx
		vol += s.v[i]
	var larg := 2.0 * wmax
	var razao := comp / maxf(larg, 0.1)
	var k := maxi(1, n / 8)
	var pe := 0.0
	var pd := 0.0
	for q in k:
		pe += s.w[e.x + q] / k
		pd += s.w[e.y - q] / k
	r.virada = pe < pd * 0.92
	var fina := minf(pe, pd) / wmax         # ponta mais fina
	var grossa := maxf(pe, pd) / wmax       # a outra
	r.comp = comp
	# Curva grande + mistura de muita coisa = peça que ninguém viu antes.
	var c0 := s.c[e.x]
	var c1 := s.c[e.y]
	var curva := 0.0
	for i in range(e.x, e.y + 1): curva = maxf(curva, absf(s.c[i] - lerpf(c0, c1, float(i - e.x) / maxf(n - 1, 1))))
	r.estranha = clampf(curva / comp * 4.5 + maxf(0, s.mats.size() - 2) * 0.12 + _ondula(s, e) * 0.35, 0.0, 1.0)
	var pano := _parcela(s, ["couro", "pele", "fibra", "pena", "planta", "carne"])
	var magico := _parcela(s, ["cristal", "gema", "runa", "essencia"])
	var madeira := _parcela(s, ["madeira"])
	var t := ""
	var cer := 0.8
	if pano > 0.5:
		var pena := _parcela(s, ["pena", "fibra"])
		if area < 720.0 or razao > 2.6: t = "sandalias"
		elif pena > 0.4 or _parcela(s, ["pele"]) > 0.5: t = "manto"
		else: t = "peitoral"
	elif magico > 0.5:
		if vol < 95.0: t = "anel"
		elif vol < 230.0: t = "amuleto"
		else: t = "orbe" if razao < 1.7 else "cajado"
	elif madeira > 0.5:
		if larg >= 18.0: t = "escudo"
		elif razao < 3.0: t = "martelo"
		else: t = "arco" if comp >= 60.0 else "besta"
	elif larg >= 20.0 and comp >= 24.0:
		t = "peitoral" if area >= 1500.0 else "escudo"
	elif vol < 62.0 or comp < 11.0 and fina < 0.6:
		t = "flecha"
	elif razao >= 4.4 or fina < 0.5 and razao >= 2.7 or fina < 0.42 and razao >= 1.9 and larg < 10.0:
		if fina >= 0.62: cer = 0.45       # barra sem ponta: ainda não decidiu o que é
		if grossa < 0.62 and curva / comp > 0.06 and vol >= 300.0: t = "picareta"
		elif grossa < 0.55 and razao < 5.0 and wmax >= 2.8 and vol >= 240.0 and vol < 900.0: t = "lanca"
		else: t = _lamina(vol, comp)
	else:
		var abre := grossa / maxf(fina, 0.05)
		t = "machado" if abre > 1.5 and larg >= 8.0 else "martelo" if vol / area >= 1.1 else "escudo"
		if fina > 0.75 and razao > 2.2: cer = 0.5
	r.tipo = t
	r.certeza = cer
	return r

## A mesma lâmina muda de nome conforme a quantidade de matéria.
static func _lamina(vol: float, comp: float) -> String:
	var q: Array = Dados.forja.quantidade_lamina
	if vol < float(q[0]): return "adaga" if comp < 52.0 else "espada_curta"
	if vol < float(q[1]): return "espada_curta"
	if vol < float(q[2]): return "espada"
	return "espadao"

## A pedra de amolar: tira o tremido do martelo, fecha a ponta e deixa a curva em paz.
## Lâmina que saiu torta continua torta; a pedra não faz milagre.
static func afiar(w0: Array, c0: Array, torta: bool) -> Array:
	var w := w0.duplicate(); var c := c0.duplicate()
	var a := -1; var b := -1
	for i in w.size():
		if w[i] > 0.0:
			if a < 0: a = i
			b = i
	if b - a < 6: return [w, c]
	for volta in (1 if torta else 7):
		var wa := w.duplicate(); var ca := c.duplicate()
		for i in range(a + 1, b):
			w[i] = (wa[i - 1] + wa[i] * 2.0 + wa[i + 1]) * 0.25
			c[i] = (ca[i - 1] + ca[i] * 2.0 + ca[i + 1]) * 0.25
	var ini := a + (b - a) * 0.74
	for i in range(ceili(ini), b + 1):
		var u := (i - ini) / (b - ini)
		w[i] = maxf(minf(w[i], w[int(ini)]) * sqrt(maxf(0.0, 1.0 - u * u)), 0.06)
	for i in range(a, b + 1): w[i] = snappedf(w[i], 0.01); c[i] = snappedf(c[i], 0.01)
	return [w, c]

## Quanto a lâmina foge da reta entre o cabo e a ponta, com sinal, em parte do comprimento.
static func curvatura(c: Array, w: Array, comp: float) -> float:
	var a := -1; var b := -1
	for i in w.size():
		if w[i] > 0.0:
			if a < 0: a = i
			b = i
	if b - a < 4: return 0.0
	var maior := 0.0
	for i in range(a, b + 1):
		var d: float = c[i] - lerpf(c[a], c[b], float(i - a) / (b - a))
		if absf(d) > absf(maior): maior = d
	return maior / maxf(comp * float(b - a + 1) / w.size(), 0.1)

## Variação da lâmina pela forma que ela tomou. "" = reta comum.
static func feitio(tipo: String, w: Array, c: Array, comp: float) -> String:
	var curva := absf(curvatura(c, w, comp))
	var larg := 0.0
	var cheias := 0
	for x: float in w:
		larg = maxf(larg, x * 2.0)
		if x > 0.0: cheias += 1
	var razao := comp * cheias / w.size() / maxf(larg, 0.1)
	if tipo == "adaga": return "faca_curva" if curva >= 0.05 else ""
	if tipo in ["espada_curta", "espada"]:
		if curva >= 0.04: return "katana" if razao >= 7.0 else "cimitarra"
		if razao < 4.0: return "larga"
	return ""

static func nome_parte_um(tipo: String, parte: Dictionary) -> String:
	var f := str(parte.get("feitio", ""))
	return nome_um(tipo) if f == "" else "uma " + str(Dados.forja.feitios[f].nome).to_lower()

## O que o aprendiz diria olhando agora. Só dá o nome se já fez uma dessas.
static func palpite(s: SessaoForja) -> String:
	var l := ler(s)
	if l.tipo == "": return ""
	if l.certeza < 0.6: return "Ainda é uma barra. Falta decidir a ponta."
	if Dados.tipos[l.tipo].grupo == "lamina":
		var cv := absf(curvatura(Array(s.c), Array(s.w), s.dx * SessaoForja.N))
		if cv >= 0.04: return "Está pegando curva. Bata na outra quina para endireitar, ou deixe."
	if Jogo.d.receitas.has(l.tipo): return "Está virando %s." % nome_um(l.tipo)
	return {"lamina": "Tem jeito de lâmina.", "haste": "Parece coisa de espetar.", "impacto": "Tem peso de bater.", "distancia": "Verga e volta.",
		"municao": "Miúda e pontuda.", "magica": "Zumbe quando o martelo encosta.", "defesa": "Larga. Dá para se esconder atrás.",
		"armadura": "Cobre um corpo.", "calcado": "Tem o tamanho de um pé.", "acessorio": "Miudeza de vestir."}.get(Dados.tipos[l.tipo].grupo, "")

static func nome_um(tipo: String) -> String:
	var t: Dictionary = Dados.tipos[tipo]
	var g := str(t.g)
	return {"m": "um ", "f": "uma ", "mp": "uns ", "fp": "umas "}.get(g, "") + str(t.nome).to_lower()
