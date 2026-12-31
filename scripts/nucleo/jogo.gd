extends Node
## Estado da partida (tudo que vai para o save fica em `d`) e sinais globais.

signal aviso(texto: String, cor: Color)
signal conquista(c: Dictionary)
signal caderno_novo(texto: String)
signal equipamento_mudou
signal contratados_mudaram
signal upgrades_mudaram
signal dia_virou
signal forja_mudou               ## nome ou fama da forja
signal vitrine_mudou

const DIA_SEGUNDOS := 720.0   ## um dia inteiro do jogo, em segundos reais

var d: Dictionary = {}
var slot := -1
var mundo: Node3D             ## Mundo carregado agora
var jogador: Node3D
var ui: CanvasLayer
var terra: Terra              ## o que segura os mundos levantados e o caminho entre eles
var principal: Node
var rng := RandomNumberGenerator.new()

var opcoes: Dictionary = Ajustes.PADRAO.duplicate(true)
var grafico: Dictionary = Ajustes.resolver(opcoes)     ## a qualidade que vale agora (ver Ajustes)

func _ready() -> void:
	rng.randomize()
	d = estado_novo()
	_ler_opcoes()

func estado_novo() -> Dictionary:
	var eu := Fama.novo_id("jogador")
	return {
		"jogador_id": eu, "forja": Fama.nova(eu, Fama.padrao("Aprendiz")),
		"nome": "Aprendiz", "aparencia": {"cabelo": 0, "cor_cabelo": "#1a1620", "roupa": "#4b423e", "faixa": "#33496f", "pele": "#d8a47c"},
		"mundo": "gaia", "pos": null, "hora": 8.0, "dia": 1, "tempo_jogado": 0.0,
		"ouro": 20, "reputacao": 0, "vida": 60.0, "mana": 30.0,
		"materiais": {}, "escorias": {}, "itens": [], "partes": [], "na_mao": "", "consumiveis": {}, "equipado": {}, "prox_uid": 1,
		"uso": {}, "contadores": {}, "conquistas": [], "caderno": [], "dicas": {},
		"mundos_livres": ["gaia"], "bosses": [], "marcas": {},
		"npcs": {}, "pares": [], "companhia": "", "contratados": {}, "encomendas": [], "entregas": [], "pedidos": [], "vitrine": [], "loja_aberta": false,
		"upgrades": [], "secador": [], "receitas": {}, "runas": {}, "magias": [], "magia_atual": 0, "afinidade": {}, "explorado": {}, "criativo": {},
		"furtos": [], "sede": 0.0, "baus": [],
	}

# ---------------------------------------------------------------- partida
func nova_partida(s: int, nome: String, aparencia: Dictionary, criativo := false, forja := "") -> void:
	slot = s
	d = estado_novo()
	d.forja.nome = Fama.limpar(forja) if Fama.limpar(forja) != "" else Fama.padrao(nome)
	if criativo:
		d.criativo = Criativo.NOVO.duplicate()
		d.contadores["pecas_forjadas"] = 1
		d.mundos_livres = Dados.mundos.keys().filter(func(m: String) -> bool: return Dados.mundos[m].implementado)
	d.nome = nome
	d.aparencia.merge(aparencia, true)
	var ini: Dictionary = Dados.forja.inicial
	var m := FabricaItem.inicial("martelo_hefesto", ini.martelo_hefesto)
	d.itens.append(m)
	d.equipado["arma"] = m.uid
	for camada: String in ["formas", "efeitos", "modificadores"]:
		for id: String in Dados.magia[camada]:
			if Dados.magia[camada][id].get("inicial", false):
				d.runas[camada + "/" + id] = 2
	salvar()

func carregar(s: int) -> bool:
	var lido := SaveSistema.ler(s)
	if lido.is_empty():
		return false
	slot = s
	d = lido
	return true

func salvar() -> bool:
	if slot < 0:
		return false
	if is_instance_valid(jogador) and jogador.is_inside_tree() and d.vida > 0:
		d.pos = jogador.global_position if not is_instance_valid(mundo) or not is_instance_valid(mundo.sala) else mundo.sala.porta.fora()
	var ok := SaveSistema.gravar(slot, d)
	if not ok:
		avisar("Não consegui salvar. Falta espaço no aparelho?", Color("#e06050"))
	return ok

## Dá para ir a pé de um mundo ao outro? Quem já esteve lá passa sempre.
func passagem_aberta(de: String, para: String) -> bool:
	for p: Dictionary in Dados.mundos[de].passagens: if p.destino == para: return requisito(p) or (d.mundos_livres.has(de) and d.mundos_livres.has(para) and p.get("a_pe", false))
	return false

func requisito(p: Dictionary) -> bool:
	var r: String = p.requisito
	if r == "": return true
	if r == "primeira_forja": return float(d.contadores.get("pecas_forjadas", 0)) >= 1
	if r.begins_with("boss:"): return d.bosses.has(r.substr(5))
	return false

func novo_uid() -> int:
	d.prox_uid = int(d.prox_uid) + 1
	return int(d.prox_uid) - 1

func avisar(texto: String, cor := Color("#f3e6c8")) -> void:
	# Cor escura demais some no fundo: clareia até dar para ler.
	while cor.get_luminance() < 0.72: cor = cor.lerp(Color("#fff4dc"), 0.2)
	aviso.emit(texto, cor)

# ---------------------------------------------------------------- inventário
func qtd(id: String) -> int:
	return int(d.materiais.get(id, 0))

func dar(id: String, n := 1, silencio := false) -> void:
	if n <= 0:
		return
	d.materiais[id] = qtd(id) + n
	var m := Dados.material(id)
	if not silencio:
		avisar("+%d %s" % [n, m.nome], Color(m.cor).lightened(0.35))
	if Dados.materiais.has(id):
		Caderno.anotar("material", id, "%s: %s" % [m.nome, Materiais.sentir(m)], false)

func tirar(id: String, n := 1) -> bool:
	if qtd(id) < n:
		return false
	d.materiais[id] = qtd(id) - n
	if d.materiais[id] <= 0:
		d.materiais.erase(id)
	return true

func dar_consumivel(id: String, potencia: int, n := 1) -> void:
	var k := "%s:%d" % [id, potencia]
	d.consumiveis[k] = int(d.consumiveis.get(k, 0)) + n

func item(uid: Variant) -> Dictionary:
	if uid == null:
		return {}
	for i: Dictionary in d.itens:
		if int(i.uid) == int(uid):
			return i
	return {}

func equipado(espaco: String) -> Dictionary:
	return item(d.equipado.get(espaco))

func esta_equipado(uid: int) -> bool:
	return d.equipado.values().has(uid)

func remover_item(uid: int) -> void:
	for e: String in d.equipado.keys():
		if int(d.equipado[e]) == uid:
			d.equipado.erase(e)
	for i in d.itens.size():
		if int(d.itens[i].uid) == uid:
			d.itens.remove_at(i)
			break
	equipamento_mudou.emit()

func equipar(it: Dictionary) -> void:
	var e: String = Dados.tipos[it.tipo].espaco
	if e == "anel" and Vampiro.ativo() and d.criativo.is_empty():
		avisar("O colar não abre. A corrente nem tem mais fecho.", Color("#ff8a9a"))
		Som.tocar("nao")
		return
	var antes: Variant = d.equipado.get(e)
	if e == "arma" and d.equipado.get("arma2") == it.uid:
		d.equipado.erase("arma2")      # guardar a da esquerda
	elif d.equipado.get(e) == it.uid:
		d.equipado.erase(e)
	else:
		d.equipado[e] = it.uid
	if e in ["arma", "escudo"]: Duplas.conferir(antes)
	equipamento_mudou.emit()

func ganhar_ouro(n: int) -> void:
	d.ouro = maxi(0, int(d.ouro) + n)

func tem_upgrade(id: String) -> bool:
	return d.upgrades.has(id)

## Soma do efeito de todos os upgrades comprados.
func efeito_forja(chave: String) -> float:
	var s := 0.0
	for u: String in d.upgrades:
		s += float(Dados.upgrades[u].efeito.get(chave, 0.0))
	return s

# ---------------------------------------------------------------- Sol e Lua
func avancar_tempo(delta: float) -> void:
	d.tempo_jogado += delta
	if Criativo.tem("parado"): return
	d.hora += delta * 24.0 / DIA_SEGUNDOS
	if d.hora >= 24.0:
		d.hora -= 24.0
		virar_dia()

func virar_dia() -> void:
	d.dia = int(d.dia) + 1
	Gente.virar_o_dia()
	Contratos.novo_dia()
	Pedidos.novo_dia()
	dia_virou.emit()

func dormir() -> void:
	if d.hora >= 6.0:
		virar_dia()
	d.hora = 6.5
	Encomendas.andar()
	salvar()

func de_noite() -> bool:
	return d.hora < 5.5 or d.hora >= 18.5

const ESTACOES := [["primavera", "Primavera"], ["verao", "Verão"], ["outono", "Outono"], ["inverno", "Inverno"]]
const DIAS_ESTACAO := 7
const CLIMAS := [["limpo", "Limpo"], ["nublado", "Nublado"], ["neblina", "Neblina"], ["vento", "Vento"]]

## [ícone, nome]. Sete dias cada.
func estacao() -> Array: return ESTACOES[(maxi(int(d.dia), 1) - 1) / DIAS_ESTACAO % 4]

## [ícone, nome] do clima agora. Sai do dia e do quarto do dia: salvar e voltar não muda o céu.
func clima() -> Array:
	var c := int(d.criativo.get("clima", -1))
	return CLIMAS[c if c >= 0 else clima_em(int(d.dia), float(d.hora))]

static func clima_em(dia: int, hora: float) -> int:
	if dia <= 1: return 0
	var v := absi(hash(dia * 4 + int(hora / 6.0))) % 10
	return 0 if v < 5 else 1 if v < 7 else 2 if v < 8 else 3

## -1 (lua cheia no alto) a +1 (sol a pino). Forja, materiais e magia usam isto.
func forca_do_sol() -> float:
	return sin((float(d.hora) - 6.0) / 24.0 * TAU)

## Quanto o céu favorece uma natureza agora: fogo e sagrado de dia; gelo, sono e veneno à noite.
func mare_celeste(natureza: String) -> float:
	var s := forca_do_sol()
	if natureza in ["fogo", "sagrado", "vento"]:
		return 1.0 + 0.15 * s
	if natureza in ["gelo", "sono", "veneno", "demoniaco"]:
		return 1.0 - 0.15 * s
	return 1.0

# ---------------------------------------------------------------- opções
func _ler_opcoes() -> void:
	var c := ConfigFile.new()
	if c.load("user://opcoes.cfg") == OK:
		for k: String in opcoes:
			var v: Variant = c.get_value("opcoes", k, opcoes[k])
			# Arquivo antigo guardava sombras como sim ou não.
			if v is bool and opcoes[k] is int: v = 2 if v else 0
			# Tipo trocado (arquivo mexido ou estragado) fica no padrão.
			if typeof(v) == typeof(opcoes[k]) or (v is int and opcoes[k] is float) or (v is float and opcoes[k] is int): opcoes[k] = v
		# Os botões mudaram de lugar na HUD redonda: o que foi arrastado na antiga não serve nesta.
		if not c.has_section_key("opcoes", "mapa_jeito"): opcoes.mapa = Acoes.migrar_mapa(opcoes.mapa)
		if not c.has_section_key("opcoes", "toque_jeito"): opcoes.toque_pos = {}
		if not c.has_section_key("opcoes", "qualidade"):
			# Versão antiga: quem mexeu na qualidade à mão continua com o que escolheu.
			opcoes.grama = int(opcoes.efeitos); opcoes.particulas = int(opcoes.efeitos)
			if int(opcoes.efeitos) != 2 or int(opcoes.sombras) != 2 or float(opcoes.escala_3d) < 0.99: opcoes.qualidade = Ajustes.PERSONALIZADO
			if not c.get_value("opcoes", "vibrar", true): opcoes.vibracao = 0.0
	Acoes.aplicar_mapa(opcoes.mapa)
	aplicar_opcoes()

func gravar_opcoes() -> void:
	var c := ConfigFile.new()
	for k: String in opcoes:
		c.set_value("opcoes", k, opcoes[k])
	c.save("user://opcoes.cfg")
	aplicar_opcoes()

func aplicar_opcoes() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(float(opcoes.volume), 0.0001)))
	grafico = Ajustes.resolver(opcoes)
	var esc := clampf(float(grafico.escala_3d), 0.5, 1.0)
	Ajustes.tela_3d(get_viewport(), esc)
	Engine.max_fps = int(opcoes.fps)
	Ajustes.virar(int(opcoes.orientacao))
	RenderingServer.global_shader_parameter_set("g_miudo", [2.2, 0.9, 0.0][int(grafico.texturas)])
	RenderingServer.global_shader_parameter_set("g_brilho", Ajustes.tela("brilho"))
	if is_instance_valid(ui) and ui.has_method("aplicar_opcoes"): ui.aplicar_opcoes()
	if is_instance_valid(mundo) and mundo.has_method("aplicar_opcoes"):
		mundo.aplicar_opcoes()

func _notification(what: int) -> void:
	# No celular o sistema pode matar o jogo a qualquer momento em segundo plano.
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		if slot >= 0 and is_instance_valid(mundo):
			salvar()
