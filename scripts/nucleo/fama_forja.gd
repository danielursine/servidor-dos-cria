class_name FamaForja
## Nome e fama da FORJA, à parte da reputação do ferreiro. Fica tudo em Jogo.d.forja.
## "id" nasce uma vez e nunca muda: é por ele que um dia um amigo vai achar esta forja. Não há rede aqui.

const LIMITE := 22
const NIVEIS := [[0.0, "Forja sem fama"], [6.0, "Conhecida na vila"], [18.0, "Respeitada"], [40.0, "Afamada"], [80.0, "Lendária"]]
## Para quem está no controle e não tem teclado.
const IDEIAS := ["Brasa Velha", "Martelo Torto", "Bigorna de Hefesto", "Faísca e Ferro", "Forja da Estrada", "Fogo Manso"]
const NOVA := {"id": "", "nome": "", "fama": 0.0, "nivel": 0}

static func dados() -> Dictionary:
	if not Jogo.d.get("forja") is Dictionary: Jogo.d.forja = NOVA.duplicate()
	return Jogo.d.forja

## Completa o que faltar. Save de antes da 0.12 começa com um pouco da fama que o ferreiro já tinha.
static func garantir(d: Dictionary, antigo := false) -> void:
	if not d.get("forja") is Dictionary: d.forja = {}
	for k: String in NOVA: if not d.forja.has(k): d.forja[k] = NOVA[k]
	if str(d.forja.id) == "": d.forja.id = Crypto.new().generate_random_bytes(8).hex_encode()
	if antigo:
		d.forja.fama = clampf(float(d.get("reputacao", 0)) * 0.5, 0.0, 39.0)
		d.forja.nivel = nivel_de(float(d.forja.fama))

static func batizada() -> bool: return str(dados().nome) != ""
static func nome() -> String: return str(dados().nome) if batizada() else "Forja de %s" % Jogo.d.nome
static func fama() -> float: return float(dados().fama)
static func nivel() -> int: return nivel_de(fama())
static func titulo() -> String: return NIVEIS[nivel()][1]

static func nivel_de(f: float) -> int:
	var n := 0
	for i in NIVEIS.size(): if f >= float(NIVEIS[i][0]): n = i
	return n

## Quanto falta para o próximo nível, de 0 a 1.
static func caminho() -> float:
	var n := nivel()
	if n + 1 >= NIVEIS.size(): return 1.0
	return (fama() - float(NIVEIS[n][0])) / (float(NIVEIS[n + 1][0]) - float(NIVEIS[n][0]))

## Tira quebra de linha, espaço sobrando e o que não se entalha em madeira.
static func limpar(t: String) -> String:
	var s := ""
	for i in t.length():
		var c := t.unicode_at(i)
		s += t[i] if c >= 32 and c != 127 and not (c >= 0x200B and c <= 0x202E) else " "
	while "  " in s: s = s.replace("  ", " ")
	return s.strip_edges().left(LIMITE).strip_edges()

static func batizar(t: String) -> bool:
	var novo := limpar(t)
	if novo == "" or novo == str(dados().nome): return false
	var antes := str(dados().nome)
	dados().nome = novo
	Caderno.anotar("forja", "nome_forja:" + novo, "Entalhei \"%s\" na placa da forja." % novo if antes == "" else "Troquei a placa: \"%s\" agora é \"%s\"." % [antes, novo], false)
	Jogo.forja_mudou.emit()
	return true

static func mudar(q: float) -> void:
	var d := dados(); var antes := int(d.nivel)
	d.fama = maxf(0.0, float(d.fama) + q)
	var n := nivel(); d.nivel = n
	if n == antes: return
	Jogo.forja_mudou.emit()
	if n > antes:
		Caderno.anotar("forja", "fama_forja:%d" % n, "%s: %s. A placa ganhou enfeite novo." % [nome(), titulo().to_lower()], false)
		Jogo.avisar("%s agora é: %s" % [nome(), titulo().to_lower()], Color("#ffd98a"))
		Som.tocar("conquista", 1.0, 0.7)

## Peça boa que sai da bigorna corre de boca em boca; peça comum não.
static func forjou(qualidade: int) -> void: if qualidade >= 3: mudar([0.4, 1.0, 2.0][clampi(qualidade - 3, 0, 2)])
static func entregou(qualidade: int) -> void: mudar(1.0 + 0.5 * maxi(0, qualidade - 2))
static func vendeu(qualidade: int, justo: bool) -> void: mudar((0.2 if justo else 0.0) + 0.15 * maxi(0, qualidade - 2))
static func falhou() -> void: mudar(-1.5)

## Forja afamada chama freguês de bolso maior.
static func chama() -> int: return nivel() * 3

## O que a vila diz da casa. "" quando ainda não há o que dizer.
static func comentario(i: int) -> String:
	if not batizada() and nivel() == 0: return ""
	var l: Array = [
		["\"%s\"? Bonito nome. Agora falta a fama.", "Vi a placa nova. %s, é?"],
		["Já ouvi falar da %s lá no poço.", "Minha vizinha comprou na %s. Ainda não quebrou."],
		["Quem quer ferro bom vai na %s. É o que dizem.", "Dá gosto passar na frente da %s."],
		["Veio gente de longe perguntar onde fica a %s!", "Se a peça saiu da %s, eu confio de olho fechado."],
		["Meu neto quer trabalhar na %s quando crescer.", "Cantam da %s até na estrada de Mercúrio."]][nivel()]
	return str(l[i % l.size()]) % nome()

static func dito_do_fregues() -> String:
	if nivel() == 0 or not batizada(): return ""
	return ["", "Então esta é a %s.", "Me indicaram a %s.", "Andei o dia todo até a %s!", "A %s! Existe mesmo!"][nivel()] % nome()
