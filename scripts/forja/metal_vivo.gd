class_name MetalVivo
extends SessaoForja
## O metal que responde ao martelo. O calor mora em cada pedaço da peça, não nela inteira:
## quente cede, frio resiste e trinca. Bater no mesmo lugar estica e afina; bater espalhado
## junta e engrossa; bater na beirada entorta. A trinca aparece antes de partir e fecha a quente.

const CELULAS := 10          ## trechos do gume no rebolo
const PERTO := 2.6           ## colunas: até aqui conta como "no mesmo lugar"
const CEDE := -0.1           ## abaixo disto o pedaço está frio
const ETAPAS := ["fogo", "golpe", "forma", "tempera", "refino"]
const FIRME := 0.80          ## nota mínima de cada etapa para a peça poder nascer lendária
const NO_PONTO := 0.92       ## e a têmpera pede mais do que as outras

var calor := PackedFloat32Array()
var fenda := PackedFloat32Array()
var lixa := PackedFloat32Array()
var giz := ""                ## tipo riscado no giz por quem já sabe fazer; "" = o que ela parecer
var ponto := 0.0             ## 0-1: quão perto do ponto saiu do banho
var desvio_banho := 0.0      ## negativo cedo, positivo tarde, em larguras da faixa verde
var notas := {}              ## etapa -> 0-1, preenchido ao concluir
var teto := 0.5              ## o que o material permite
var _ultimas: Array[float] = []
var _estica := 0.0
var _espalhou := false      ## o golpe anterior também mudou de lugar: agora engrossa de verdade
var _onde := -1
var _temperou := false

static func nova() -> MetalVivo: return MetalVivo.new("", "")

func _init(t: String, parte_id: String) -> void:
	super(t, parte_id)
	_zerar()

func _zerar() -> void:
	calor.resize(N); calor.fill(0.05)
	fenda.resize(N); fenda.fill(0.0)
	lixa.resize(CELULAS); lixa.fill(0.0)
	_ultimas.clear()

## A peça vai ao fogo: daqui em diante as colunas são ela.
func acender() -> void:
	_zerar()
	_juntar()
	_media()

# ------------------------------------------------------------ fogo por área
func largura_faixa() -> float: return maxf(faixa.y - faixa.x, 0.04)
func estado(i: int) -> float: return (calor[i] - faixa.x) / largura_faixa()

func _media() -> void:
	var s := 0.0; var p := 0.0
	for i in N:
		s += calor[i] * v[i]; p += v[i]
	temp = s / p if p > 0.0 else 0.05

## centro: coluna em cima da brasa. fole: soprando. no_fogo: na fornalha.
func aquecer_em(delta: float, centro: float, fole: bool, no_fogo: bool) -> void:
	var larg := largura_faixa()
	var medio := volume() / maxf(_cheias(), 1)
	var antes := calor.duplicate()
	var passou := 0.0; var cheias := 0.0
	var ritmo := 0.30 * clampf(faixa.y * 1.35, 0.32, 1.0) / (0.8 + clampf(volume() / 1600.0, 0.0, 1.2) * 0.35)
	for i in N:
		if v[i] <= 0.0: continue
		cheias += 1.0
		var perto := exp(-(i - centro) * (i - centro) / 60.0) if no_fogo else 0.0
		if fole: calor[i] += delta * ritmo * perto * maxf(0.0, 1.2 - calor[i] / (fogo_max + 0.25))
		var fino := clampf(sqrt(medio / v[i]), 0.8, 1.5)
		calor[i] -= delta * larg / (13.0 if no_fogo else 9.5) * (1.0 - perto) * fino * perda * (1.15 if Jogo.de_noite() else 1.0)
		if i > 0 and i < N - 1 and v[i - 1] > 0.0 and v[i + 1] > 0.0:
			calor[i] += ((antes[i - 1] + antes[i + 1]) * 0.5 - antes[i]) * minf(delta * 1.6, 0.5)
		calor[i] = clampf(calor[i], 0.05, fogo_max)
		var est := estado(i)
		if est > 1.2:
			passou += 1.0
			if est > 1.9:
				_onde = i
				_trincar((est - 1.9) * delta * 0.10, "quente")
		if est > 0.0 and no_fogo: cansaco[i] = maxf(0.0, cansaco[i] - delta * 0.7)     # recozer descansa o metal
	queima = minf(1.0, queima + passou / maxf(cheias, 1.0) * delta * 0.13)
	_media()

func _cheias() -> int:
	var n := 0
	for x in v: if x > 0.0: n += 1
	return n

func _trincar(quanto: float, por: String) -> void:
	if quanto <= 0.0 or quebrou(): return
	var i := _onde
	if i < 0 or i >= N or v[i] <= 0.0:
		var e := Leitura.extremos(self)
		if e.x < 0: return
		i = e.x
		for k in range(e.x, e.y + 1): if fenda[k] > fenda[i] or fenda[k] == fenda[i] and cansaco[k] > cansaco[i]: i = k
		_onde = i
	fenda[i] = minf(1.0, fenda[i] + quanto)
	_culpas[por] = float(_culpas.get(por, 0.0)) + quanto
	if causa == "" or float(_culpas[por]) >= float(_culpas.get(causa, 0.0)): causa = por
	_medir_trinca()

func _medir_trinca() -> void:
	trinca = 0.0
	for x in fenda: trinca = maxf(trinca, x)

# ------------------------------------------------------------ martelo
## O que o próximo golpe ali faria. A tela mostra isto antes de a mão descer.
func previsao(x: float, y: float) -> Dictionary:
	var r := {"col": -1, "est": -9.0, "modo": "", "rep": 0.0, "lado": 0.0, "fenda": 0.0}
	var e := Leitura.extremos(self)
	if e.x < 0 or calor.size() < N: return r
	var p := x / dx + N * 0.5 - 0.5
	if p < e.x - 1.6 or p > e.y + 1.6: return r
	var i := clampi(roundi(p), e.x, e.y)
	if v[i] <= 0.0: return r
	var rel := (y - c[i]) / maxf(w[i], 0.6)
	if absf(rel) > 1.9: return r
	var perto := 0
	for k in range(_ultimas.size() - 1, -1, -1):          # só conta quem insiste, sem sair e voltar
		if absf(_ultimas[k] - i) > PERTO: break
		perto += 1
	r.col = i
	r.est = estado(i)
	r.rep = clampf(perto * 0.5, 0.0, 1.0) if not _ultimas.is_empty() else 0.3
	for k in range(maxi(0, i - 2), mini(N, i + 3)): r.fenda = maxf(r.fenda, fenda[k])
	if absf(rel) > 0.62: r.lado = signf(rel)
	r.modo = "solda" if r.fenda > 0.05 and r.est >= 0.45 and r.est < 1.3 else "curva" if r.lado != 0.0 else "alonga" if perto > 0 or _ultimas.is_empty() else "engrossa"
	return r

func martelar(x: float, y: float, forca: float) -> Dictionary:
	var ev := {"acertou": false, "frio": false, "quente": false, "ponto_fraco": false, "torto": false, "solda": false, "trinca": 0.0, "modo": ""}
	var p := previsao(x, y)
	if int(p.col) < 0: return ev
	var i: int = p.col
	var est: float = p.est
	var antes := trinca
	_onde = i
	ev.acertou = true
	ev.modo = p.modo
	golpes += 1
	soma_calor += clampf(1.0 - maxf(0.0, maxf(-est, est - 1.1)) * 1.1, 0.0, 1.0)
	var solto: bool = p.modo == "engrossa"
	_ultimas.append(float(i))
	if _ultimas.size() > 2: _ultimas.pop_front()
	var mole := clampf(inverse_lerp(-0.55, 0.12, est), 0.0, 1.0) * (0.75 + float(mistura.flex) * 0.3 + (1.0 - float(mistura.dureza)) * 0.2)
	if est > 1.15: mole *= 1.25
	var f := forca * mole
	if est < CEDE:
		ev.frio = true
		_trincar(forca * clampf(-est, 0.0, 1.6) * (0.08 + 0.30 * float(mistura.dureza)) * (1.15 - float(mistura.flex)), "frio")
	ev.quente = est > 1.15
	if p.modo == "solda" and forca <= 0.66:
		ev.solda = true
		for k in range(maxi(0, i - 2), mini(N, i + 3)): fenda[k] = maxf(0.0, fenda[k] * 0.5 - 0.05)
		_medir_trinca()
		ev.trinca = trinca - antes
		_espalhou = false
		return ev
	if f > 0.02:
		if molde: _assentar(0.20 * f)
		else: _formar(i, f, p)
	_espalhou = solto
	# Cansaço: insistir no mesmo ponto sem voltar ao fogo.
	var limite := 3.4 + float(mistura.resistencia) * 3.6
	for k in range(maxi(0, i - 3), mini(N, i + 4)):
		if v[k] <= 0.0: continue
		cansaco[k] += forca * exp(-pow((k - i) / 1.8, 2.0)) * (1.0 - controle * 0.4)
	if cansaco[i] > limite:
		ev.ponto_fraco = true
		_trincar((cansaco[i] - limite) * 0.09 * forca + 0.03, "repetido")
	_juntar()
	_media()
	ev.trinca = trinca - antes
	return ev

func _formar(i: int, f: float, p: Dictionary) -> void:
	var e := Leitura.extremos(self)
	var fora := 1 if e.y - i <= i - e.x else -1      # o metal corre para a ponta mais próxima
	var fim := e.y if fora > 0 else e.x
	if float(p.lado) != 0.0:
		var alto: float = c[i]
		_entortar(i, p.lado, f * 0.9)
		c[i] = lerpf(c[i], alto - float(p.lado) * w[i] * 0.1 * f, 0.5)
		for k in range(maxi(e.x, i - 2), mini(e.y, i + 2) + 1): w[k] = maxf(0.3, w[k] * (1.0 - 0.04 * f))
		return
	var rep: float = p.rep
	for k in range(maxi(e.x, i - 5), mini(e.y, i + 5) + 1):
		if v[k] <= 0.0: continue
		var q := exp(-pow((k - i) / 2.3, 2.0)) * f
		if rep > 0.0: w[k] = maxf(0.3, w[k] * (1.0 - 0.27 * rep * q))
		elif v[k] / (2.0 * w[k] * dx) > 0.5: w[k] *= 1.0 + 0.26 * q * (1.0 if _espalhou else 0.25)
	# Insistir na ponta fecha a ponta.
	if rep > 0.0 and absi(fim - i) <= 4:
		for k in 5:
			var j := fim - fora * k
			if j >= e.x and j <= e.y: w[j] = maxf(0.25, w[j] * (1.0 - 0.17 * f * rep * (1.0 - k * 0.18)))
		_recuar(fim, fora, e)
	_estica += (1.0 * rep if rep > 0.0 else -0.30) * f
	if _estica >= 1.0 and _abrir(i, fora): _estica -= 1.0
	elif _estica <= -1.0 and e.y - e.x > 8: _fechar(i, fora); _estica += 1.0
	_estica = clampf(_estica, -1.0, 1.5)
	# Degrau brusco se acomoda: metal quente é uma massa só.
	for k in range(maxi(e.x + 1, i - 5), mini(e.y - 1, i + 5) + 1):
		if v[k - 1] > 0.0 and v[k] > 0.0 and v[k + 1] > 0.0:
			w[k] = lerpf(w[k], (w[k - 1] + w[k + 1]) * 0.5, 0.09 * minf(f, 1.0))
			c[k] = lerpf(c[k], (c[k - 1] + c[k + 1]) * 0.5, 0.09 * minf(f, 1.0))

## O que a ponta perde em largura volta para o corpo; senão ela só ficaria mais alta, um toco.
func _recuar(fim: int, fora: int, e: Vector2i) -> void:
	var b := clampi(fim - fora * 6, e.x, e.y)
	var grossa := v[b] / (2.0 * w[b] * dx)
	var sobra := 0.0
	for k in 5:
		var j := fim - fora * k
		if j < e.x or j > e.y or j == b: continue
		var cabe := grossa * (0.75 + k * 0.05) * 2.0 * w[j] * dx
		if v[j] > cabe: sobra += v[j] - cabe; v[j] = cabe
	# Espalha pelo corpo inteiro na proporção do que já há: nada de calombo logo atrás da ponta.
	var corpo := 0.0
	for j in range(e.x, e.y + 1): if absi(fim - j) >= 5: corpo += v[j]
	if corpo <= 0.0: v[b] += sobra; return
	for j in range(e.x, e.y + 1): if absi(fim - j) >= 5: v[j] *= 1.0 + sobra / corpo

func _colunas() -> Array: return [w, c, v, cansaco, calor, fenda]
func _repor(a: Array) -> void: w = a[0]; c = a[1]; v = a[2]; cansaco = a[3]; calor = a[4]; fenda = a[5]

## A peça cresce uma coluna em i; o resto anda para fora. O volume é o mesmo.
func _abrir(i: int, fora: int) -> bool:
	if not _caber(): return false
	var e := Leitura.extremos(self)
	i = clampi(i + _andou, e.x, e.y)
	var total := volume()
	var l := _colunas()
	for a: int in l.size():
		var o: PackedFloat32Array = l[a]
		var n := o.duplicate()
		if fora > 0:
			for k in range(i + 1, N): n[k] = o[k - 1]
		else:
			for k in range(0, i): n[k] = o[k + 1]
		l[a] = n
	_repor(l)
	_acertar_volume(i, total)
	return true

func _fechar(i: int, fora: int) -> void:
	var total := volume()
	var l := _colunas()
	for a: int in l.size():
		var o: PackedFloat32Array = l[a]
		var n := o.duplicate()
		if fora > 0:
			for k in range(i, N - 1): n[k] = o[k + 1]
			n[N - 1] = 0.0
		else:
			for k in range(1, i + 1): n[k] = o[k - 1]
			n[0] = 0.0
		l[a] = n
	_repor(l)
	_acertar_volume(i, total)

func _acertar_volume(i: int, total: float) -> void:
	var perto := 0.0
	for k in range(maxi(0, i - 3), mini(N, i + 4)): perto += v[k]
	var falta_ := total - volume()
	if perto <= 0.0: return
	for k in range(maxi(0, i - 3), mini(N, i + 4)): v[k] *= maxf(0.2, 1.0 + falta_ / perto)
	var agora := volume()
	if agora > 0.0: for k in N: v[k] *= total / agora

var _andou := 0
## Garante uma coluna livre de cada lado: centra a peça e, se já não couber, olha de mais longe.
func _caber() -> bool:
	_andou = 0
	var e := Leitura.extremos(self)
	if e.x > 1 and e.y < N - 2: return true
	var n := e.y - e.x + 1
	if n > N - 5:
		if not livre: return false
		_afastar(1.18)
		e = Leitura.extremos(self)
	_andou = (N - (e.y - e.x + 1)) / 2 - e.x
	if _andou != 0:
		var l := _colunas()
		for a: int in l.size():
			var o: PackedFloat32Array = l[a]
			var m := PackedFloat32Array(); m.resize(N); m.fill(0.0)
			for k in N: if k - _andou >= 0 and k - _andou < N: m[k] = o[k - _andou]
			l[a] = m
		_repor(l)
	return true

func _afastar(k: float) -> void:
	var total := volume()
	var l := _colunas()
	for a: int in l.size():
		var o: PackedFloat32Array = l[a]
		var n := PackedFloat32Array(); n.resize(N); n.fill(0.0)
		for i in N:
			var p := (i - N * 0.5 + 0.5) * k + N * 0.5 - 0.5
			var b := roundi(p)
			if b >= 0 and b < N: n[i] = o[b]
		l[a] = n
	_repor(l)
	dx *= k
	ymax = maxf(ymax, dx * 5.0)
	var agora := volume()
	if agora > 0.0: for i in N: v[i] *= total / agora

## Vão entre pedaços solda com a pancada; coluna nova herda o calor da vizinha.
func _juntar() -> void:
	var e := Leitura.extremos(self)
	if e.x < 0: return
	for i in N:
		if v[i] <= 0.0:
			if i > e.x and i < e.y and golpes > 0:
				var a := i - 1
				var b := i + 1
				while b < e.y and v[b] <= 0.0: b += 1
				if v[a] <= 0.0: continue
				v[i] = (v[a] + v[b]) * 0.2
				v[a] -= v[a] * 0.2; v[b] -= v[b] * 0.2
				w[i] = (w[a] + w[b]) * 0.42; c[i] = (c[a] + c[b]) * 0.5
				calor[i] = calor[a]; fenda[i] = 0.0; cansaco[i] = 0.0
			else: calor[i] = 0.05; fenda[i] = 0.0
		elif calor[i] <= 0.051:
			for d: int in [-1, 1]: if i + d >= 0 and i + d < N and v[i + d] > 0.0: calor[i] = maxf(calor[i], calor[i + d])

# ------------------------------------------------------------ forma
## O tipo que o giz desenha agora: o que o jogador riscou, ou o que a peça já parece.
func alvo_tipo() -> String:
	if not livre: return tipo
	if giz != "": return giz
	var l := Leitura.ler(self)
	return str(l.tipo) if float(l.certeza) >= 0.4 else ""

## Meia-largura que o giz pede em cada coluna ocupada. A curva é do jogador: só a silhueta conta.
func risco_giz() -> PackedFloat32Array:
	var r := PackedFloat32Array(); r.resize(N); r.fill(0.0)
	var t := alvo_tipo()
	var e := Leitura.extremos(self)
	if t == "" or e.x < 0: return r
	var d: Dictionary = def if not livre else Dados.tipos[t].partes[0]
	var p: Array = d.perfil
	var n := e.y - e.x
	var tem := 0.0; var pede := 0.0; var reto := 0.0; var viro := 0.0
	var outro := r.duplicate()
	for i in range(e.x, e.y + 1):
		for lado in 2:
			var u := float(i - e.x) / maxf(n, 1)
			if lado == 1: u = 1.0 - u
			var q := u * (p.size() - 1)
			var a := mini(int(q), p.size() - 2)
			if lado == 0: r[i] = lerpf(p[a], p[a + 1], q - a)
			else: outro[i] = lerpf(p[a], p[a + 1], q - a)
		tem += w[i]; pede += r[i]
		reto += w[i] * r[i]; viro += w[i] * outro[i]
	# A ponta pode ter nascido de qualquer lado da bigorna.
	if livre and viro > reto: r = outro
	for i in range(e.x, e.y + 1): r[i] = maxf(r[i], 0.3)      # a ponta também tem medida
	# Riscada, a peça segue a proporção do tipo; livre, segue a largura que o jogador deu.
	var k := clampf((n + 1) * dx / float(d.comp), 0.7, 1.7) if giz != "" or not livre else tem / maxf(pede, 0.1)
	for i in range(e.x, e.y + 1): r[i] *= k
	return r

func forma() -> float:
	if molde: return super()
	var r := risco_giz()
	var a := 0.0; var b := 0.0
	for i in N:
		if v[i] <= 0.0 and r[i] <= 0.0: continue
		a += minf(w[i], r[i]); b += maxf(w[i], r[i])
	return a / maxf(b, 0.01)

func falta() -> float: return super() if molde else 0.0

# ------------------------------------------------------------ têmpera
## Quão depressa este líquido rouba o calor (parte por segundo).
func pressa(id: String) -> float: return lerpf(0.20, 0.62, float(Dados.forja.liquidos[id].severidade))
const IDEAL := 0.62
## Meia largura da faixa verde: banho bravo e peça trincada deixam menos folga.
func folga_banho(id: String) -> float:
	return lerpf(0.17, 0.09, float(Dados.forja.liquidos[id].severidade)) * (1.0 - trinca * 0.35) * (1.0 + controle * 0.3)

## frieza: 0 entrou agora, 1 gelada.
func banhar(id: String, frieza: float) -> Dictionary:
	desvio_banho = (frieza - IDEAL) / folga_banho(id)
	var d := absf(desvio_banho)
	ponto = lerpf(1.0, 0.8, clampf(d, 0.0, 1.0)) if d <= 1.0 else maxf(0.1, 0.72 - (d - 1.0) * 0.3)
	if estado_calor() < -0.6: ponto = 0.2
	_onde = -1
	_temperou = true
	return temperar(id, signf(desvio_banho) * (d * FOLGA_BANHO if d <= 1.0 else FOLGA_BANHO + (d - 1.0) * 0.8))

func ao_ar() -> void:
	tempera = 0.3; ponto = 0.3; liquido = ""; temp = 0.05
	calor.fill(0.05)

## Dura (positivo) ou flexível (negativo), já com o quanto pegou.
func jeito_tempera() -> float:
	if liquido == "" or not _temperou: return 0.0
	var sev := float(Dados.forja.liquidos[liquido].severidade)
	return clampf(remap(sev, 0.38, 0.62, 0.0, 1.0) if sev > 0.38 else remap(sev, 0.26, 0.38, -1.0, 0.0), -1.0, 1.0) * ponto

# ------------------------------------------------------------ rebolo
func refinar(u: float, delta: float) -> void:
	var i := clampi(int(u * CELULAS), 0, CELULAS - 1)
	lixa[i] += delta * 1.7
	for k: int in [i - 1, i + 1]: if k >= 0 and k < CELULAS and lixa[k] < 0.8: lixa[k] += delta * 0.5

static func nota_lixa(x: float) -> float:
	return x / 0.8 * 0.8 if x < 0.8 else 1.0 if x <= 1.7 else maxf(0.1, 1.0 - (x - 1.7) * 0.9)

func refino() -> float:
	var t := 0.0
	for x in lixa: t += nota_lixa(x)
	return t / CELULAS

# ------------------------------------------------------------ resultado
func _qualidade(f: float, su: Dictionary, com: Dictionary, lido: Dictionary) -> Dictionary:
	if su.is_empty(): su = Leitura.sustento(self)
	if livre: f = forma()
	var firme := 1.0 if molde else float(su.valor)
	var hab := Evolucao.nivel("forja")
	notas = {
		"fogo": clampf(soma_calor / maxf(golpes, 1) - queima * 0.8, 0.0, 1.0) if golpes > 0 else 0.3,
		"golpe": clampf(1.0 - trinca * 1.1 - torto * 0.5 - (0.2 if _tem_ponto_fraco() else 0.0), 0.0, 1.0),
		"forma": clampf(inverse_lerp(0.5, 0.88, f), 0.0, 1.0) * (0.45 + 0.55 * clampf(firme / 0.6, 0.0, 1.0)) * clampf(golpes / 8.0, 0.2, 1.0),
		"tempera": ponto, "refino": refino()}
	if molde: notas.forma *= 1.0 - clampf(0.8 - materia(), 0.0, 0.5) - clampf(materia() - 1.9, 0.0, 1.0) * 0.12
	var t := 0.0
	for id: String in mats: t += float(mats[id]) * clampf(log(maxf(float(Dados.material(id).valor), 1.0)) / log(80.0), 0.0, 1.0)
	teto = t
	var nota: float = notas.fogo * 0.18 + notas.golpe * 0.18 + notas.forma * 0.26 + notas.tempera * 0.22 + notas.refino * 0.16
	nota += hab * 0.05 + Jogo.rng.randf_range(-0.02, 0.02)
	var q := 1 if nota < 0.42 else 2 if nota < 0.60 else 3 if nota < 0.77 else 4
	if float(notas.tempera) < 0.45: q = mini(q, 3)      # sem têmpera não há peça grande
	var sorte := false
	var maior := 3 if float(notas.tempera) < 0.45 else 4
	if q < maior and not com.is_empty() and Jogo.rng.randf() < float(com.get("forja_chance", 0.0)):
		q = mini(maior, q + int(com.get("forja_estrelas", 1))); sorte = true
	if q < maior and Sorte.tem() and Jogo.rng.randf() < 0.18: q += 1; sorte = true
	if q < maior and Duende.ativo() and Jogo.rng.randf() < Duende.SORTE_FORJA: q += 1; sorte = true
	# Lendária: nenhuma etapa falhou, a têmpera saiu no ponto, e ainda assim a sorte tem de querer.
	if perfeita() and Jogo.rng.randf() < chance_lendaria(com): q = 5
	return {"nota": nota, "q": q, "sorte": sorte}

func perfeita() -> bool:
	for k: String in notas: if float(notas[k]) < FIRME: return false
	return float(notas.get("tempera", 0.0)) >= NO_PONTO

func chance_lendaria(com := {}) -> float:
	return clampf(0.02 + teto * 0.14 + Evolucao.nivel("forja") * 0.06 + float(com.get("forja_chance", 0.0)) * 0.6 + (0.08 if Sorte.tem() else 0.0) + (0.03 if Duende.ativo() else 0.0), 0.0, 0.6)

func _criar_parte(q: int, defeitos: Array) -> Dictionary:
	var pt := super(q, defeitos)
	pt.props.fio = clampf(float(pt.props.fio) + (refino() - 0.5) * 0.2, 0.0, 1.0)
	pt.tempera = snappedf(jeito_tempera(), 0.01)
	return pt

## A etapa que mais pesou contra, ou "" se nada pesou.
func pior_etapa() -> String:
	var p := ""
	for k: String in ETAPAS: if notas.has(k) and float(notas[k]) < FIRME and (p == "" or float(notas[k]) < float(notas[p])): p = k
	return p

## O que o Diário conta depois. A chave aponta para dados/forja.json (porques).
func porque() -> String:
	match pior_etapa():
		"": return "perfeita" if perfeita() else "quase"
		"fogo": return "fogo_queimou" if queima > 0.15 else "fogo_frio"
		"golpe": return "golpe_" + ({"frio": "frio", "repetido": "repetido", "quente": "quente"}.get(causa, "banho") if trinca > 0.08 else "torto")
		"forma": return "forma"
		"tempera": return "tempera_ar" if liquido == "" else "tempera_cedo" if desvio_banho < 0.0 else "tempera_tarde"
	return "refino_demais" if Array(lixa).max() > 2.0 else "refino_pouco"
