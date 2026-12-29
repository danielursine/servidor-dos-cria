class_name Compasso
extends RefCounted
## O tempo da forja, sem tela e sem som: onde está a batida, quais notas vêm e se o golpe caiu nelas.
## As frases moram em dados/forja.json (ritmo.frases). Uma pausa na frase é tempo para mirar.

enum {ERRO, BOM, PERFEITO}
const NOMES := ["fora", "bom", "perfeito"]

var base := 92.0                 ## batidas por minuto com o martelo na mão
var bpm := 92.0
var janela := 1.0                ## > 1 perdoa mais
var perdoa := false              ## martelo que quica: errar só corta o combo pela metade
var atraso := 0.0                ## segundos entre a tela e a mão (opção do jogador)
var batida := 0.0                ## posição na música, em batidas
var combo := 0
var melhor := 0
var conta := [0, 0, 0]
var frase: Array = [0, 1, 2, 3, 4, 5, 6, 7]
var frases := {}                 ## nome -> notas
var grau := "calmo"
var _feitas := {}                ## notas já batidas (posição em meias batidas)
var _ultima := -9.0
var _bloco := 0
var _vazias := 0

func _init(m := {}, quais := "martelo") -> void:
	var r: Dictionary = Dados.forja.ritmo
	frases = r.frases[quais]
	base = float(r.bpm) * float(m.get("ritmo", 1.0))
	janela = float(m.get("janela", 1.0))
	perdoa = m.get("quica", false)
	atraso = float(Jogo.opcoes.get("atraso_ritmo", 0.0)) / 1000.0
	# Mão nova na bigorna: as primeiras peças perdoam mais.
	if int(Jogo.d.get("contadores", {}).get("pecas_forjadas", 0)) < 3: janela *= 1.15
	bpm = _andamento()
	_escolher_frase()

## Muda de tarefa (fole, martelo, vapor) sem parar a música nem perder o combo.
func trocar(quais: String) -> void:
	frases = Dados.forja.ritmo.frases[quais]
	grau = ""
	_escolher_frase()
	_feitas.clear()
	_vazias = 0

func _escolher_frase() -> void:
	for g: String in frases:
		if combo >= int(Dados.forja.ritmo.graus.get(g, 0)): grau = g
	frase = frases[grau]

## Outro martelo na mão: outro andamento.
func empunhar(m: Dictionary) -> void:
	base = float(Dados.forja.ritmo.bpm) * float(m.ritmo)
	janela = float(m.janela)
	perdoa = m.quica

## Começa devagar, para dar tempo de ver a argola fechar, e corre com a sequência.
func _andamento() -> float: return base * lerpf(float(Dados.forja.ritmo.devagar), float(Dados.forja.ritmo.depressa), embalo())

func seg_batida() -> float: return 60.0 / bpm

## Quanto a música já subiu: 0 no começo, 1 com o combo no alto.
func embalo() -> float: return clampf(combo / 32.0, 0.0, 1.0)

func avancar(delta: float) -> void:
	if not is_finite(batida): batida = 0.0
	delta = minf(delta, 0.5)
	bpm = lerpf(bpm, _andamento(), 1.0 - exp(-delta * 1.5))
	batida += delta / seg_batida()
	var b := floori(batida / 8.0)
	if b != _bloco:
		_bloco = b
		# Só troca de frase na virada: ninguém é pego no meio do compasso.
		_escolher_frase()
		for k: int in _feitas.keys():
			if k < (b - 1) * 16: _feitas.erase(k)
	# Nota que passou sem golpe não é erro, mas combo parado esfria.
	var passou := batida - (_janela_boa() * 1.2) / seg_batida()
	for n: float in _entre(passou - delta / seg_batida(), passou):
		if _feitas.has(_ch(n)): _vazias = 0
		else: _vazias += 1
	if _vazias > 8 and combo > 0: combo = maxi(0, combo - 1)

func _ch(n: float) -> int: return roundi(n * 2.0)
## Folga do começo: some conforme a sequência cresce.
func folga() -> float: return janela * (1.0 + float(Dados.forja.ritmo.folga_inicio) * (1.0 - clampf(combo / 16.0, 0.0, 1.0)))
func _janela_boa() -> float: return float(Dados.forja.ritmo.janela_boa) * folga()
func _janela_perfeita() -> float: return float(Dados.forja.ritmo.janela_perfeita) * folga()

func _entre(a: float, b: float) -> Array:
	var r: Array = []
	for bl in range(floori(a / 8.0), floori(b / 8.0) + 1):
		for p: float in frase:
			var n := bl * 8.0 + p
			if n > a and n <= b: r.append(n)
	return r

## Notas daqui até `quantas` batidas à frente, ainda não batidas.
func proximas(quantas := 1.5) -> Array:
	return _entre(batida - 0.12, batida + quantas).filter(func(n: float) -> bool: return not _feitas.has(_ch(n)))

func tem_nota(meia: int) -> bool: return frase.has(posmod(meia, 16) * 0.5)

## A mão bateu agora. {j, desvio (s, negativo = cedo), nota, repetiu}
func bater() -> Dictionary:
	var agora := batida - atraso / seg_batida()
	# Dedo ou gatilho que treme conta uma vez só.
	if (agora - _ultima) * seg_batida() < 0.09: return {"j": ERRO, "desvio": 0.0, "nota": -1, "repetiu": true}
	_ultima = agora
	var perto := 99.0
	var qual := 0.0
	for n: float in _entre(agora - 1.0, agora + 1.0):
		if _feitas.has(_ch(n)): continue
		if absf(n - agora) < absf(perto):
			perto = agora - n
			qual = n
	var d := perto * seg_batida()
	var j := PERFEITO if absf(d) <= _janela_perfeita() else BOM if absf(d) <= _janela_boa() else ERRO
	conta[j] += 1
	if j == ERRO: combo = combo / 2 if perdoa else 0
	else:
		_feitas[_ch(qual)] = true
		combo += 1
		_vazias = 0
		melhor = maxi(melhor, combo)
	return {"j": j, "desvio": d, "nota": posmod(_ch(qual), 16) if j != ERRO else -1, "repetiu": false}

func julgados() -> int: return conta[0] + conta[1] + conta[2]

## 0 a 1: quão musical foi o trabalho.
func nota() -> float:
	var n := julgados()
	return 0.0 if n == 0 else (conta[PERFEITO] + conta[BOM] * 0.62) / n
