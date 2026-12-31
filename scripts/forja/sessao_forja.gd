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
var tempera_flex := 0.0     ## banho manso deixa a peça mais flexível
var liquido := ""
var extra_nat := {}
var fogo_max := 0.85
var perda := 1.0            ## multiplicador da perda de calor
var controle := 0.0         ## melhora da bigorna
var livre := false          ## sem silhueta: a peça vira o que parecer
var molde := false          ## forma escolhida na parede: a peça assenta nela a cada batida certa
var compasso: Compasso      ## se houve ritmo, a nota sai dele
var martelo := {}           ## Martelo.perfil() de quem bateu
var folego := 14.0          ## golpes que a peça aguenta antes de cansar inteira
var _golpe_fadiga := 1.0

const FOLGA_BANHO := 0.45   ## batidas de sobra para tirar do líquido no ponto
const LIVRE_CM := 96.0      ## largura da bigorna quando não há silhueta

static func nova_livre() -> SessaoForja: return SessaoForja.new("", "")

func _init(t: String, parte_id: String) -> void:
	tipo = t
	livre = t == ""
	alvo_w.resize(N)
	alvo_c.resize(N)
	alvo_w.fill(0.0)
	alvo_c.fill(0.0)
	fogo_max = 0.85 + Jogo.efeito_forja("calor_max")
	perda = 1.0 - Jogo.efeito_forja("calor_perda") * 0.7
	controle = Jogo.efeito_forja("controle")
	if livre:
		def = {"id": "", "classe": "principal"}
		dx = LIVRE_CM / N
		ymax = 24.0
		return
	def = Dados.parte(t, parte_id)
	dx = float(def.comp) / (N - 2 * SOBRA)
	var maior := 0.0
	for i in N:
		var u := (i - SOBRA + 0.5) / float(N - 2 * SOBRA)
		if u >= 0.0 and u <= 1.0:
			alvo_w[i] = _perfil(u)
			alvo_c[i] = (sin(PI * u) - 0.6) * float(def.curva) * float(def.comp)
		maior = maxf(maior, alvo_w[i] + absf(alvo_c[i]))
	ymax = maxf(maior * 1.55, maior + dx * 1.5)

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

## Sem silhueta, a bigorna "aproxima": as colunas se ajustam ao tamanho do que foi posto,
## com folga para a peça crescer. Chamar antes do fogo.
func firmar() -> void:
	if not livre or colocados.is_empty(): return
	var a := Vector2(1e9, 1e9)
	var b := -a
	for p: Dictionary in colocados:
		for q: Vector2 in Materiais.poligono(Dados.material(p.mat)):
			var o := q.rotated(p.rot) + Vector2(p.pos)
			a = a.min(o)
			b = b.max(o)
	var meio := (a + b) * 0.5
	for p: Dictionary in colocados: p.pos = Vector2(p.pos) - meio
	var tam := b - a
	dx = clampf(maxf(tam.x * 1.65, tam.x + 12.0) / (N - 4), 0.35, 3.2)
	ymax = maxf(tam.y * 0.8, dx * 5.0)
	medir()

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
	_queimar(delta)

## Uma soprada do fole. acerto 0-1: no tempo o ar entra inteiro.
func soprar(acerto: float) -> void:
	var massa := clampf(volume() / 900.0, 0.25, 1.4)
	temp += lerpf(0.022, 0.088, acerto) * (1.25 - temp / (fogo_max + 0.25)) / (0.75 + massa * 0.25)
	_queimar(0.0)

func _queimar(delta: float) -> void:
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
		cansaco[i] += forca * perto * (1.0 - controle * 0.4) * _golpe_fadiga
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
			var corta := w[i] * (0.19 if livre else 0.30) * f * minf(absf(rel), 1.0)
			w[i] = maxf(0.12, w[i] - corta)
			c[i] -= signf(rel) * corta * (0.3 if livre else 1.0)
			# Material mole demais foge do martelo e entorta.
			if float(mistura.flex) > 0.55 and forca > 0.6 and est > 0.75:
				var foge := signf(rel) * f * float(mistura.flex) * dx * 0.25
				c[i] -= foge
				torto += absf(foge) / maxf(w[i], 0.5) * 0.12
				ev.torto = true
	if tocadas == 0:
		return ev
	if livre:
		var na_quina := (y - c[clampi(roundi(i0), 0, N - 1)]) / maxf(w[clampi(roundi(i0), 0, N - 1)], 0.15)
		if absf(na_quina) >= 0.55: _entortar(i0, signf(na_quina), forca * resp)
		_escoar(resp)
	ev.acertou = true
	golpes += 1
	soma_calor += clampf(1.0 - maxf(0.0, maxf(-est, est - 1.0)) * 1.3, 0.0, 1.0)
	if est < -0.12:
		ev.frio = true
		var frieza := clampf(-est, 0.0, 1.6)
		_trincar(forca * frieza * (0.05 + 0.17 * float(mistura.dureza)) * (1.15 - float(mistura.flex)), "frio")
	# Risco voluntário: cada golpe a mais numa peça cansada pode ser o último.
	if golpes > folego:
		_trincar(forca * (golpes - folego) * 0.0035 * (1.2 - float(mistura.resistencia)) * (1.0 - controle * 0.5), "repetido")
	ev.trinca = trinca - antes
	return ev

## Bater sempre na mesma quina estica aquele lado e a lâmina se curva para o outro.
## Quina de lá e quina de cá se anulam: é assim que se mantém reta, ou se faz uma katana sem querer.
func _entortar(i0: float, lado: float, f: float) -> void:
	var e := Leitura.extremos(self)
	if e.x < 0: return
	var para_direita := e.y - i0 < i0 - e.x
	var i := roundi(i0)
	while i >= e.x and i <= e.y:
		c[i] = clampf(c[i] - lado * f * 0.070 * absf(i - i0) * dx, -ymax * 0.85, ymax * 0.85)
		i += 1 if para_direita else -1

## Metal quente é uma massa só: o que o martelo empurra para fora engrossa a borda até ela crescer,
## e degrau brusco se acomoda. Sem isto sobrariam farelos soltos na bigorna.
func _escoar(mole: float) -> void:
	var e := Leitura.extremos(self)
	if e.x < 0: return
	for lado: int in [-1, 1]:
		var borda := e.x if lado < 0 else e.y
		var f := borda + lado
		if f < 0 or f >= N: continue
		var solto := 0.0
		var i := f
		while i >= 0 and i < N:
			solto += v[i]
			if i != f: v[i] = 0.0; w[i] = 0.0; c[i] = 0.0
			i += lado
		# Rebarba volta em parte para a borda; o resto vira o próximo passo da peça.
		v[borda] += solto * 0.35
		v[f] = solto * 0.65
		w[f] = w[borda] * 0.9
		c[f] = c[borda]
	var q := 0.10 * clampf(mole, 0.0, 1.0)
	# Tremido pequeno se desfaz; curva comprida fica.
	for i in range(e.x + 1, e.y): c[i] += ((c[i - 1] + c[i + 1]) * 0.5 - c[i]) * 0.35 * clampf(mole, 0.0, 1.0)
	for i in range(e.x, e.y):
		var d := (v[i + 1] - v[i]) * q
		v[i] += d
		v[i + 1] -= d
		if v[i] < v[i + 1] * 0.2 or v[i + 1] < v[i] * 0.2:
			var m := (v[i] + v[i + 1]) * 0.5
			v[i] = lerpf(v[i], m, 0.4)
			v[i + 1] = lerpf(v[i + 1], m, 0.4)
		var dw := (w[i + 1] - w[i]) * q * 0.5
		w[i] += dw
		w[i + 1] -= dw

## Golpe com música: j vem do Compasso. Fora do tempo o metal cansa e puxa para o lado.
func bater(x: float, y: float, forca: float, j: int) -> Dictionary:
	folego = maxf(folego, 34.0 + float(mistura.resistencia) * 26.0)
	_golpe_fadiga = [1.5, 0.75, 0.32][j]
	var ev := martelar(x, y, forca * float(martelo.get("deforma", 1.0)) * [0.55, 0.9, 1.12][j])
	_golpe_fadiga = 1.0
	if ev.acertou and molde and not ev.frio: _assentar([0.05, 0.13, 0.19][j])
	if ev.acertou and j == Compasso.ERRO:
		var antes := trinca
		_trincar((0.010 + 0.022 * forca) * (1.25 - float(mistura.resistencia)) * (0.6 if martelo.get("quica", false) else 1.0), "ritmo")
		ev.trinca += trinca - antes
		var i := clampi(int(x / dx + N * 0.5), 1, N - 2)
		for k in [i - 1, i, i + 1]: c[k] += w[k] * 0.10 * forca * (1.0 if golpes % 2 == 0 else -1.0)
	return ev

## Quanta matéria há para o que o molde pede: 1 = na medida.
func materia() -> float:
	var pede := 0.0
	for i in N: pede += 2.0 * alvo_w[i] * dx * float(def.get("esp", 1.0))
	return volume() / maxf(pede, 1.0)

## Pouco, na medida ou demais. Os mesmos três nomes na bigorna e na mesa de madeira.
static func medida(r: float) -> int: return 0 if r < 0.75 else 1 if r <= 1.75 else 2

## Que terço do molde está mais descoberto: 0 começo, 1 meio, 2 fim, -1 nenhum.
func descoberto() -> int:
	var pior := -1; var maior := 0.35
	for k in 3:
		var falta_ := 0.0; var tudo := 0.0
		for i in range(SOBRA + k * (N - 2 * SOBRA) / 3, SOBRA + (k + 1) * (N - 2 * SOBRA) / 3):
			tudo += alvo_w[i]
			if v[i] <= 0.0: falta_ += alvo_w[i]
			else: falta_ += maxf(0.0, alvo_w[i] - maxf(0.0, minf(c[i] + w[i], alvo_c[i] + alvo_w[i]) - maxf(c[i] - w[i], alvo_c[i] - alvo_w[i])) * 0.5)
		if falta_ / maxf(tudo, 0.01) > maior: maior = falta_ / maxf(tudo, 0.01); pior = k
	return pior

## O molde por baixo puxa a peça para a forma dele. Sem matéria que chegue, ela assenta fina.
func _assentar(k: float) -> void:
	for lado: int in [-1, 1]:
		var i := N / 2
		while i >= 0 and i < N:
			if v[i] > 0.0 and alvo_w[i] <= 0.0:          # passou da beira: volta para dentro
				var leva := v[i] * k * 1.5
				v[i] -= leva; v[i - lado] += leva
				if v[i] < 0.6: v[i - lado] += v[i]; v[i] = 0.0; w[i] = 0.0; c[i] = 0.0
			elif v[i] > 0.0:
				w[i] = lerpf(w[i], alvo_w[i], k)
				c[i] = lerpf(c[i], alvo_c[i], k)
				var q := i + lado
				if q >= 0 and q < N and alvo_w[q] > 0.0 and v[q] < v[i] * 0.6:
					var d := (v[i] - v[q]) * k * 1.2
					if v[q] <= 0.0: c[q] = c[i]; w[q] = w[i] * 0.8
					v[i] -= d; v[q] += d
			i += lado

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
## Quantas batidas a peça pede debaixo do líquido: o manso demora, o bravo é um susto.
func mergulho_ideal(id: String) -> int:
	return clampi(roundi(lerpf(7.0, 2.5, float(Dados.forja.liquidos[id].severidade)) + clampf(estado_calor(), 0.0, 1.2)), 2, 8)

## 0 a 1: chance de este banho rachar a peça como ela está agora.
func risco(id: String) -> float:
	var sev := float(Dados.forja.liquidos[id].severidade)
	var fragil := clampf(1.0 - float(mistura.resistencia) * 0.75 - float(mistura.flex) * 0.6, 0.0, 1.0)
	return clampf(maxf(0.0, sev * fragil - 0.24) * 2.6 + maxf(0.0, estado_calor() - 1.05) * sev * 1.6 + trinca * 0.6 + sev * 0.35, 0.0, 1.0)

## erro em batidas: negativo tirou cedo (entorta), positivo tirou tarde (trinca).
func temperar(id: String, erro := 0.0) -> Dictionary:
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
		tempera_flex = maxf(0.0, 0.42 - sev) * 0.7
		# O óleo esfria por igual e deixa o costado puxar: curva que já existia se firma.
		if livre and sev < 0.4: for i in N: c[i] *= 1.18
		_trincar(maxf(0.0, sev * fragil - 0.24) * 1.3, "tempera_fragil")
		ev.texto = "O líquido gritou e a peça calou." if sev > 0.4 else "Chiou manso, soltando fumaça grossa."
	var fora := maxf(0.0, absf(erro) - FOLGA_BANHO)
	if fora > 0.0:
		tempera = maxf(0.15, tempera - fora * 0.16)
		if erro < 0.0:
			torto += minf(fora * 0.11, 0.5)
			ev.texto = "Saiu cedo demais: ainda mole, entortou."
		else:
			_trincar(fora * (0.05 + sev * 0.10) * (1.3 - float(mistura.resistencia)), "tempera_longa")
			ev.texto = "Ficou tempo demais. O frio foi até o osso."
	elif compasso: tempera = minf(tempera + 0.08, 1.15)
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
func concluir(com: Dictionary = {}) -> Dictionary:
	var f := 0.0 if livre else forma()
	var origem := principal()
	var tocou := compasso != null and compasso.julgados() > 0
	var su := {}
	# A silhueta é lembrança, não molde: se a peça fugiu dela, vale o que ela parece.
	if tocou and not livre and not molde and f < 0.42 and def.classe == "principal": livre = true
	if livre or tocou: su = Leitura.sustento(self)
	var lido := {}
	if livre:
		lido = Leitura.ler(self)
		if lido.tipo != "":
			tipo = lido.tipo
			def = Dados.tipos[tipo].partes[0]
	var ruim: bool = float(su.valor) < 0.2 or lido.tipo == "" if livre else f < 0.3
	if quebrou() or ruim or mistura.is_empty():
		if not quebrou():
			causa = {"vao": "vao", "peso": "peso", "torta": "forma"}.get(str(su.motivo), "fina") if livre else "falta" if falta() > 0.45 else "forma"
		Evolucao.praticar("forja", 5.0)
		Conquistas.contar("escorias")
		var nome: String = Dados.material(origem).curto if origem != "" else "Nada"
		var mist := mistura if not mistura.is_empty() else Materiais.misturar([])
		if mist.has("natureza"):
			_queimar_natureza(mist.natureza)
		return {"ok": false, "causa": causa, "texto": "A peça " + str(Dados.forja.causas.get(causa, "se desfez.")),
			"escoria": Materiais.criar_escoria(mist, volume(), nome)}
	var ql := _qualidade(f, su, com, lido)
	var q: int = ql.q
	var nota: float = ql.nota
	var sorte: bool = ql.sorte
	var estranha: bool = livre and float(lido.estranha) > 0.5
	var defeitos: Array = []
	if trinca > 0.38: defeitos.append("trincada")
	if torto > 0.30 or _desvio() > 0.30: defeitos.append("torta")
	if tempera < 0.4 and def.classe == "principal": defeitos.append("cega_rapido")
	if queima > 0.45: defeitos.append("queimada")
	if _tem_ponto_fraco(): defeitos.append("ponto_fraco")
	if not livre and falta() > 0.32: defeitos.append("vazada")
	if livre and str(su.motivo) in ["fina", "peso"] and not defeitos.has("ponto_fraco"): defeitos.append("ponto_fraco")
	if float(mistura.instabilidade) + Materiais.tensao(_nat_final()) > 0.32: defeitos.append("instavel")
	if q >= 4: defeitos = defeitos.filter(func(x: String) -> bool: return x == "instavel")
	Evolucao.praticar("forja", 10.0 + q * 4.0)
	Conquistas.contar("pecas_forjadas")
	Materiais.somar_natureza(extra_nat, martelo.get("natureza", {}))
	var pt := _criar_parte(q, defeitos)
	if estranha: pt.estranha = true
	return {"ok": true, "sorte": sorte, "parte": pt, "nota": nota, "tipo": tipo, "sustento": float(su.get("valor", 1.0)), "estranha": estranha}

## Nota e qualidade da peça. {nota, q, sorte}
func _qualidade(f: float, su: Dictionary, com: Dictionary, lido: Dictionary) -> Dictionary:
	var tocou := compasso != null and compasso.julgados() > 0
	var hab := Evolucao.nivel("forja")
	var calor := soma_calor / maxf(golpes, 1) if golpes > 0 else 0.35
	var forma_n := clampf(inverse_lerp(0.38, 0.95, f), 0.0, 1.0)
	var saude := clampf(1.0 - trinca * 0.9 - torto * 0.5, 0.0, 1.0)
	var nota := forma_n * 0.48 + calor * 0.17 + clampf(tempera, 0, 1.1) * 0.15 + saude * 0.20
	if livre or tocou:
		# Ritmo + sustentação + têmpera + material (calor e saúde). Poucos golpes não contam uma história.
		var empenho := clampf(golpes / 14.0, 0.0, 1.0)
		var corpo := float(su.valor) if livre else maxf(forma_n, float(su.valor) * 0.85)
		var toque := (compasso.nota() if tocou else 0.4) * empenho
		nota = toque * 0.34 + corpo * 0.24 + calor * 0.12 + clampf(tempera, 0.0, 1.1) * 0.14 + saude * 0.16
	nota -= queima * 0.12
	if molde: nota -= clampf(0.8 - materia(), 0.0, 0.5) * 0.9 + clampf(materia() - 1.9, 0.0, 1.0) * 0.12
	nota += hab * 0.10 + Jogo.rng.randf_range(-0.03, 0.03)
	var q := 1
	if nota >= 0.56: q = 2
	if nota >= 0.72: q = 3
	if nota >= 0.86 - hab * 0.03: q = 4
	if nota >= 0.95 - hab * 0.05 and Jogo.rng.randf() < 0.15 + hab * 0.7: q = 5
	var sorte := false
	if not com.is_empty() and Jogo.rng.randf() < float(com.get("forja_chance", 0.0)):
		q = mini(5, q + int(com.get("forja_estrelas", 1)))
		sorte = true
	if Sorte.tem() and q < 5 and Jogo.rng.randf() < 0.18: q += 1; sorte = true
	# Formato que ninguém viu, bem batido e que se sustenta: às vezes nasce lenda.
	var estranha: bool = livre and float(lido.estranha) > 0.5
	if estranha and nota >= 0.78 and Jogo.rng.randf() < 0.4: q = 5
	return {"nota": nota, "q": q, "sorte": sorte}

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
	var lamina: bool = def.classe == "principal" and Dados.tipos[tipo].grupo == "lamina"
	var pw := []
	var pc := []
	var comp := dx * N
	var maior := 0.0
	for i in N: maior = maxf(maior, w[i] if v[i] > 0.0 else 0.0)
	if livre: comp = _alinhar()
	for i in N:
		area += 2.0 * w[i] * dx if v[i] > 0.0 else 0.0
		pw.append(snappedf(w[i] if v[i] > 0.0 else 0.0, 0.01))
		pc.append(snappedf(c[i], 0.01))
	var feitio := ""
	if lamina:
		var m := Leitura.afiar(pw, pc, defeitos.has("torta"))
		pw = m[0]; pc = m[1]
		feitio = Leitura.feitio(tipo, pw, pc, comp)
	var nat := _nat_final()
	Materiais.somar_natureza(nat, ponta.natureza, 0.25)   # o que está na ponta pesa mais
	# Fio: ponta estreita + material duro ali.
	var fio := 0.0
	for i in range(N - SOBRA - 4, N):
		fio += clampf(1.0 - w[i] / maxf(maior if livre else alvo_w[N / 2], 0.3), 0.0, 1.0) / (SOBRA + 4.0)
	var pt := FabricaItem.nova_parte(tipo, def.id, q, {
		"materiais": mats.duplicate(), "principal": principal(),
		"flex": clampf(float(mistura.flex) + tempera_flex, 0.0, 1.0), "dureza": clampf(lerpf(mistura.dureza, ponta.dureza, 0.35) + tempera_dureza, 0, 1.1),
		"resistencia": clampf(mistura.resistencia - tempera_dureza * 0.4, 0.02, 1.0),
		"peso": mistura.peso, "volume": volume(), "espessura": volume() / maxf(area, 0.1),
		"condutividade": mistura.condutividade, "instabilidade": mistura.instabilidade, "fio": fio,
		"natureza": nat, "dom": mistura.dom, "cor": mistura.cor}, defeitos,
		{"w": pw, "c": pc, "comp": comp})
	if feitio != "": pt.feitio = feitio
	return pt

## Peça livre pode ter nascido em qualquer canto da bigorna e com a ponta para qualquer lado.
## Estica as colunas ocupadas para a moldura padrão (SOBRA vazia em cada ponta), cabo primeiro.
func _alinhar() -> float:
	var e := Leitura.extremos(self)
	var vira: bool = Leitura.ler(self).virada
	var n := N - 2 * SOBRA
	var k := float(e.y - e.x) / (n - 1)
	var novos := [PackedFloat32Array(), PackedFloat32Array(), PackedFloat32Array(), PackedFloat32Array()]
	for a: int in 4: novos[a].resize(N); novos[a].fill(0.0)
	var meio := 0.0
	for i in range(e.x, e.y + 1): meio += c[i] / float(e.y - e.x + 1)
	for i in n:
		var p := (e.y - i * k) if vira else (e.x + i * k)
		var a := clampi(floori(p), e.x, e.y)
		var b := mini(a + 1, e.y)
		var u := p - a
		novos[0][i + SOBRA] = lerpf(w[a], w[b], u)
		novos[1][i + SOBRA] = lerpf(c[a], c[b], u) - meio
		novos[2][i + SOBRA] = lerpf(v[a], v[b], u) * k
		novos[3][i + SOBRA] = lerpf(cansaco[a], cansaco[b], u)
	w = novos[0]; c = novos[1]; v = novos[2]; cansaco = novos[3]
	dx *= k
	return dx * N
