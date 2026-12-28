class_name SessaoForja
extends RefCounted
## Simulação pura do minigame da forja (sem tela). A peça é uma fila de colunas
## ao longo do comprimento; cada coluna tem meia-largura, centro, volume e cansaço.
## Martelar move volume entre colunas, então a peça deforma de verdade.

const N := 40            ## colunas simuladas
const SOBRA := 5         ## colunas além de cada ponta da silhueta
const LINHAS := 22       ## resolução da montagem na largura

var tipo: String
var def: Dictionary      ## definição da parte (dados/tipos_item.json)
var dx: float            ## cm por coluna
var ymax: float
var alvo_w := PackedFloat32Array()
var alvo_c := PackedFloat32Array()

var colocados: Array = []   ## [{mat, pos:Vector2, rot:float}]
var cobertura := 0.0        ## 0-1 da silhueta coberta pelos materiais

# A peça
var w := PackedFloat32Array()
var c := PackedFloat32Array()
var v := PackedFloat32Array()
var cansaco := PackedFloat32Array()
var mistura := {}
var mats := {}              ## material -> fração do volume
var ponta := {}             ## mistura só do terço da ponta (posição importa)

var temp := 0.05
var faixa := Vector2(0.3, 0.5)
var trinca := 0.0
var queima := 0.0
var torto := 0.0
var causa := ""             ## o que mais machucou a peça, explicado no fim
var _culpas := {}
var golpes := 0
var soma_calor := 0.0
var tempera := 0.0
var tempera_dureza := 0.0
var liquido := ""
var extra_nat := {}
var fogo_max := 0.85
var perda := 1.0            ## multiplicador da perda de calor
var controle := 0.0         ## melhora da bigorna

func _init(t: String, parte_id: String) -> void:
	tipo = t
	def = Dados.parte(t, parte_id)
	dx = float(def.comp) / (N - 2 * SOBRA)
	var maior := 0.0
	alvo_w.resize(N)
	alvo_c.resize(N)
	for i in N:
		var u := (i - SOBRA + 0.5) / float(N - 2 * SOBRA)
		if u >= 0.0 and u <= 1.0:
			alvo_w[i] = _perfil(u)
			alvo_c[i] = (sin(PI * u) - 0.6) * float(def.curva) * float(def.comp)
		maior = maxf(maior, alvo_w[i] + absf(alvo_c[i]))
	ymax = maxf(maior * 1.55, maior + dx * 1.5)
	fogo_max = 0.85 + Jogo.efeito_forja("calor_max")
	perda = 1.0 - Jogo.efeito_forja("calor_perda") * 0.7
	controle = Jogo.efeito_forja("controle")

func _perfil(u: float) -> float:
	var p: Array = def.perfil
	var f := u * (p.size() - 1)
	var i := mini(int(f), p.size() - 2)
	return lerpf(p[i], p[i + 1], f - i)

func x_de(i: int) -> float:
	return (i - N * 0.5 + 0.5) * dx

# ------------------------------------------------------------ 1. montagem
## Mede a cobertura e prepara as colunas a partir do que está na bigorna.
func medir() -> void:
	w.resize(N); c.resize(N); v.resize(N); cansaco.resize(N)
	w.fill(0); c.fill(0); v.fill(0); cansaco.fill(0)
	var dy := 2.0 * ymax / LINHAS
	var polis: Array = []
	for p: Dictionary in colocados:
		var m := Dados.material(p.mat)
		var pol := Materiais.poligono(m)
		for k in pol.size():
			pol[k] = pol[k].rotated(p.rot) + p.pos
		polis.append([pol, float(m.forma.esp) * (1.0 - float(m.oco) * 0.5), p.mat, m])
	var por_mat := {}
	var por_mat_ponta := {}
	var alvo_cel := 0
	var cob := 0
	for i in N:
		var x := x_de(i)
		var soma_y := 0.0
		var cheias := 0
		for j in LINHAS:
			var y := -ymax + (j + 0.5) * dy
			var dentro := alvo_w[i] > 0.0 and absf(y - alvo_c[i]) <= maxf(alvo_w[i], dy * 0.5)
			if dentro:
				alvo_cel += 1
			var esp := 0.0
			for q: Array in polis:
				if Geometry2D.is_point_in_polygon(Vector2(x, y), q[0]):
					esp += q[1]
					var vol: float = q[1] * dx * dy
					por_mat[q[2]] = float(por_mat.get(q[2], 0.0)) + vol
					if i > N * 0.62:
						por_mat_ponta[q[2]] = float(por_mat_ponta.get(q[2], 0.0)) + vol
			if esp > 0.0:
				cheias += 1
				soma_y += y
				v[i] += esp * dx * dy
				if dentro:
					cob += 1
		if cheias > 0:
			w[i] = cheias * dy * 0.5
			c[i] = soma_y / cheias
	cobertura = float(cob) / maxf(alvo_cel, 1)
	mats = por_mat
	_misturar(por_mat, por_mat_ponta)

func _misturar(por_mat: Dictionary, por_ponta: Dictionary) -> void:
	var l: Array = []
	var total := 0.0
	var lo := 0.0
	var hi := 0.0
	for id: String in por_mat:
		var m := Dados.material(id)
		l.append([m, por_mat[id]])
		total += por_mat[id]
		lo += float(m.calor[0]) * por_mat[id]
		hi += float(m.calor[1]) * por_mat[id]
	if total <= 0.0:
		mistura = {}
		return
	for id: String in mats:
		mats[id] = por_mat[id] / total
	mistura = Materiais.misturar(l)
	var folga := Conquistas.bonus("faixa_calor") + Evolucao.nivel("forja") * 0.02
	faixa = Vector2(lo / total - folga, hi / total + folga)
	var lp: Array = []
	for id: String in por_ponta:
		lp.append([Dados.material(id), por_ponta[id]])
	ponta = Materiais.misturar(lp) if not lp.is_empty() else mistura

func volume() -> float:
	var s := 0.0
	for x in v: s += x
	return s

# ------------------------------------------------------------ 2. fogo
## Chamado todo quadro. fole = jogador segurando o fole; no_fogo = peça na fornalha.
func aquecer(delta: float, fole: bool, no_fogo: bool) -> void:
	if fole:
		var massa := clampf(volume() / 900.0, 0.25, 1.4)
		temp += delta * 0.17 * (1.25 - temp / (fogo_max + 0.25)) / (0.75 + massa * 0.25)
	else:
		# Solta e a temperatura quase para; fora do fogo esfria mais. A noite rouba calor.
		var rouba := 0.008 if no_fogo else 0.021
		temp -= delta * rouba * perda * (1.15 if Jogo.de_noite() else 1.0)
	temp = clampf(temp, 0.03, fogo_max)
	var passou := temp - faixa.y
	if passou > 0.04:
		queima = minf(1.0, queima + (passou - 0.04) * delta * 1.1)
	if passou > 0.2:
		_trincar((passou - 0.2) * delta * 1.6, "quente")

## <0 frio, 0..1 dentro da faixa, >1 quente demais.
func estado_calor() -> float:
	return (temp - faixa.x) / maxf(faixa.y - faixa.x, 0.01)

func _trincar(q: float, por: String) -> void:
	if q <= 0.0 or quebrou():
		return   # peça já partida não muda de causa
	trinca += q
	_culpas[por] = float(_culpas.get(por, 0.0)) + q
	if causa == "" or float(_culpas[por]) >= float(_culpas.get(causa, 0.0)):
		causa = por

func quebrou() -> bool:
	return trinca >= 1.0

# ------------------------------------------------------------ 3. martelo
## x,y em cm no plano da bigorna; forca 0..1. Devolve o que aconteceu, para a tela mostrar.
func martelar(x: float, y: float, forca: float) -> Dictionary:
	var ev := {"acertou": false, "frio": false, "ponto_fraco": false, "torto": false, "trinca": 0.0}
	var i0 := x / dx + N * 0.5 - 0.5
	var raio := 2.4
	var est := estado_calor()
	var antes := trinca
	var molda := clampf(inverse_lerp(-0.55, 0.15, est), 0.0, 1.0)
	var resp := molda * (0.55 + float(mistura.flex) * 0.3 + (1.0 - float(mistura.dureza)) * 0.25)
	var tocadas := 0
	var limite := 2.6 + float(mistura.resistencia) * 3.2
	for i in range(maxi(0, int(i0 - 5)), mini(N, int(i0 + 6))):
		if v[i] <= 0.0:
			continue
		var perto := exp(-pow((i - i0) / raio, 2.0))
		if perto < 0.08:
			continue
		var rel := (y - c[i]) / maxf(w[i], 0.15)
		if absf(rel) > 1.6:
			continue
		tocadas += 1
		cansaco[i] += forca * perto * (1.0 - controle * 0.4)
		if cansaco[i] > limite and perto > 0.6:
			ev.ponto_fraco = true
			_trincar((cansaco[i] - limite) * 0.05 * forca, "repetido")
		var f := forca * perto * resp
		if absf(rel) < 0.55:
			# No meio: achata. Alarga e empurra volume para os vizinhos (alonga).
			var sai := v[i] * 0.24 * f
			v[i] -= sai
			w[i] *= 1.0 + 0.15 * f
			var lado := signf(i - i0) if absf(i - i0) > 0.4 else 0.0
			_receber(i + (int(lado) if lado != 0.0 else 1) * 3, sai * (0.5 if lado == 0.0 else 1.0), i)
			if lado == 0.0:
				_receber(i - 3, sai * 0.5, i)
		else:
			# Na beirada: estreita daquele lado e engrossa.
			var corta := w[i] * 0.30 * f * minf(absf(rel), 1.0)
			w[i] = maxf(0.12, w[i] - corta)
			c[i] -= signf(rel) * corta
			# Material mole demais foge do martelo e entorta.
			if float(mistura.flex) > 0.55 and forca > 0.6 and est > 0.75:
				var foge := signf(rel) * f * float(mistura.flex) * dx * 0.25
				c[i] -= foge
				torto += absf(foge) / maxf(w[i], 0.5) * 0.12
				ev.torto = true
	if tocadas == 0:
		return ev
	ev.acertou = true
	golpes += 1
	soma_calor += clampf(1.0 - maxf(0.0, maxf(-est, est - 1.0)) * 1.3, 0.0, 1.0)
	if est < -0.12:
		ev.frio = true
		var frieza := clampf(-est, 0.0, 1.6)
		_trincar(forca * frieza * (0.05 + 0.17 * float(mistura.dureza)) * (1.15 - float(mistura.flex)), "frio")
	# Risco voluntário: cada golpe a mais numa peça cansada pode ser o último.
	if golpes > 14:
		_trincar(forca * (golpes - 14) * 0.0035 * (1.2 - float(mistura.resistencia)) * (1.0 - controle * 0.5), "repetido")
	ev.trinca = trinca - antes
	return ev

func _receber(i: int, quanto: float, de: int) -> void:
	if i < 0 or i >= N:
		return   # caiu da bigorna como carepa
	var vazio := v[i] <= 0.0
	v[i] += quanto
	if vazio:
		c[i] = c[de]
		w[i] = maxf(0.2, w[de] * 0.35)
	else:
		w[i] += (maxf(w[de] * 0.85, w[i]) - w[i]) * 0.22 + 0.01
	# Preenche o vão entre a origem e o destino, para a peça não ficar solta no ar.
	var passo := signi(i - de)
	var k := de + passo
	while k != i:
		if v[k] <= 0.0:
			v[k] = quanto * 0.2
			c[k] = c[de]
			w[k] = maxf(0.2, w[de] * 0.55)
		k += passo

## 0-1: quanto a peça coincide com a silhueta (interseção sobre união).
func forma() -> float:
	var inter := 0.0
	var uniao := 0.0
	for i in N:
		var a0 := c[i] - w[i]; var a1 := c[i] + w[i]
		var b0 := alvo_c[i] - alvo_w[i]; var b1 := alvo_c[i] + alvo_w[i]
		if v[i] <= 0.0: a0 = b0; a1 = b0
		var cruz := maxf(0.0, minf(a1, b1) - maxf(a0, b0))
		inter += cruz
		uniao += (a1 - a0) + (b1 - b0) - cruz
	return inter / maxf(uniao, 0.001)

func falta() -> float:
	var f := 0.0
	var t := 0.0
	for i in N:
		t += alvo_w[i]
		var cruz := maxf(0.0, minf(c[i] + w[i], alvo_c[i] + alvo_w[i]) - maxf(c[i] - w[i], alvo_c[i] - alvo_w[i])) * 0.5 if v[i] > 0.0 else 0.0
		f += alvo_w[i] - cruz
	return f / maxf(t, 0.01)

# ------------------------------------------------------------ 4. têmpera
func temperar(id: String) -> Dictionary:
	liquido = id
	var liq: Dictionary = Dados.forja.liquidos[id]
	var sev := float(liq.severidade)
	var est := estado_calor()
	var ev := {"texto": "", "trincou": false, "efeito": ""}
	var antes := trinca
	var fragil := clampf(1.0 - float(mistura.resistencia) * 0.75 - float(mistura.flex) * 0.6, 0.0, 1.0)
	if est > 1.05:
		_trincar((est - 1.05) * sev * 0.9, "tempera_quente")
		torto += (est - 1.05) * sev * 0.4
	if est < -0.6:
		tempera = 0.25
		ev.texto = "Entrou quase sem chiar. Ficou como estava."
	else:
		tempera = clampf(1.0 - absf(clampf(est, -1.0, 2.0) - 0.5) * 0.5, 0.2, 1.0) + float(liq.get("bonus", 0.0))
		tempera_dureza = sev * 0.22
		_trincar(maxf(0.0, sev * fragil - 0.24) * 1.3, "tempera_fragil")
		ev.texto = "O líquido gritou e a peça calou." if sev > 0.4 else "Chiou manso, soltando fumaça grossa."
	# O líquido também tem natureza: o que se opõe briga, o que combina entra na peça.
	for n: String in liq.natureza:
		var op: String = Dados.naturezas[n].oposto
		var briga := float(mistura.natureza.get(op, 0.0)) if op != "" else 0.0
		if briga > 0.2:
			_trincar(briga * float(liq.natureza[n]) * 1.1, "oposto")
			mistura.instabilidade += briga * 0.4
			extra_nat[n] = float(liq.natureza[n]) * 0.6
			ev.efeito = Dados.naturezas[n].reacao
			ev.texto = "Explodiu em %s. O que sobrou treme na mão." % ev.efeito
		else:
			extra_nat[n] = float(liq.natureza[n]) * (0.5 + float(mistura.condutividade) * 0.7)
			ev.efeito = n
	temp = 0.05
	ev.trincou = trinca - antes > 0.03
	return ev

# ------------------------------------------------------------ 5. resultado
## Fecha a peça. Devolve {ok, parte} ou {ok:false, causa, escoria}.
func concluir(martelo: Dictionary = {}) -> Dictionary:
	var f := forma()
	var origem := principal()
	if quebrou() or f < 0.3 or mistura.is_empty():
		if not quebrou():
			causa = "falta" if falta() > 0.45 else "forma"
		Evolucao.praticar("forja", 5.0)
		Conquistas.contar("escorias")
		var nome: String = Dados.material(origem).curto if origem != "" else "Nada"
		var mist := mistura if not mistura.is_empty() else Materiais.misturar([])
		if mist.has("natureza"):
			_queimar_natureza(mist.natureza)
		return {"ok": false, "causa": causa, "texto": "A peça " + str(Dados.forja.causas.get(causa, "se desfez.")),
			"escoria": Materiais.criar_escoria(mist, volume(), nome)}
	var hab := Evolucao.nivel("forja")
	var calor := soma_calor / maxf(golpes, 1) if golpes > 0 else 0.35
	var forma_n := clampf(inverse_lerp(0.38, 0.95, f), 0.0, 1.0)
	var saude := clampf(1.0 - trinca * 0.9 - torto * 0.5, 0.0, 1.0)
	var nota := forma_n * 0.48 + calor * 0.17 + clampf(tempera, 0, 1.1) * 0.15 + saude * 0.20
	nota -= queima * 0.12
	nota += hab * 0.10 + Jogo.rng.randf_range(-0.03, 0.03)
	var q := 1
	if nota >= 0.56: q = 2
	if nota >= 0.72: q = 3
	if nota >= 0.86 - hab * 0.03: q = 4
	if nota >= 0.95 - hab * 0.05 and Jogo.rng.randf() < 0.15 + hab * 0.7: q = 5
	var sorte := false
	if not martelo.is_empty() and Jogo.rng.randf() < float(martelo.get("forja_chance", 0.0)):
		q = mini(5, q + int(martelo.get("forja_estrelas", 1)))
		sorte = true
	var defeitos: Array = []
	if trinca > 0.38: defeitos.append("trincada")
	if torto > 0.30 or _desvio() > 0.30: defeitos.append("torta")
	if tempera < 0.4 and def.classe == "principal": defeitos.append("cega_rapido")
	if queima > 0.45: defeitos.append("queimada")
	if _tem_ponto_fraco(): defeitos.append("ponto_fraco")
	if falta() > 0.32: defeitos.append("vazada")
	if float(mistura.instabilidade) + Materiais.tensao(_nat_final()) > 0.32: defeitos.append("instavel")
	if q >= 4: defeitos = defeitos.filter(func(x: String) -> bool: return x == "instavel")
	Evolucao.praticar("forja", 10.0 + q * 4.0)
	Conquistas.contar("pecas_forjadas")
	return {"ok": true, "sorte": sorte, "parte": _criar_parte(q, defeitos), "nota": nota}

func _queimar_natureza(nat: Dictionary) -> void:
	for n: String in nat:
		# Fogo não se importa tanto de queimar.
		nat[n] = float(nat[n]) * (1.0 - queima * (0.35 if n == "fogo" else 0.85))

func _nat_final() -> Dictionary:
	var nat: Dictionary = mistura.natureza.duplicate()
	_queimar_natureza(nat)
	Materiais.somar_natureza(nat, extra_nat)
	return nat

func _desvio() -> float:
	var s := 0.0
	var t := 0.0
	for i in N:
		if v[i] > 0.0 and alvo_w[i] > 0.0:
			s += absf(c[i] - alvo_c[i])
			t += alvo_w[i]
	return s / maxf(t, 0.01)

func _tem_ponto_fraco() -> bool:
	var limite := 2.6 + float(mistura.resistencia) * 3.2
	for x in cansaco:
		if x > limite * 1.25:
			return true
	return false

func principal() -> String:
	var m := ""
	var k := 0.0
	for id: String in mats:
		if float(mats[id]) > k:
			k = mats[id]
			m = id
	return m

func _criar_parte(q: int, defeitos: Array) -> Dictionary:
	var area := 0.0
	var pw := []
	var pc := []
	for i in N:
		area += 2.0 * w[i] * dx if v[i] > 0.0 else 0.0
		pw.append(snappedf(w[i] if v[i] > 0.0 else 0.0, 0.01))
		pc.append(snappedf(c[i], 0.01))
	var nat := _nat_final()
	Materiais.somar_natureza(nat, ponta.natureza, 0.25)   # o que está na ponta pesa mais
	# Fio: ponta estreita + material duro ali.
	var fio := 0.0
	for i in range(N - SOBRA - 4, N):
		fio += clampf(1.0 - w[i] / maxf(alvo_w[N / 2], 0.3), 0.0, 1.0) / (SOBRA + 4.0)
	return FabricaItem.nova_parte(tipo, def.id, q, {
		"materiais": mats.duplicate(), "principal": principal(),
		"flex": mistura.flex, "dureza": clampf(lerpf(mistura.dureza, ponta.dureza, 0.35) + tempera_dureza, 0, 1.1),
		"resistencia": clampf(mistura.resistencia - tempera_dureza * 0.4, 0.02, 1.0),
		"peso": mistura.peso, "volume": volume(), "espessura": volume() / maxf(area, 0.1),
		"condutividade": mistura.condutividade, "instabilidade": mistura.instabilidade, "fio": fio,
		"natureza": nat, "dom": mistura.dom, "cor": mistura.cor}, defeitos,
		{"w": pw, "c": pc, "comp": dx * N})
