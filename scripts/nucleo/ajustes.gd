class_name Ajustes
extends RefCounted
## O que o jogador pode regular. Jogo.opcoes guarda a escolha; Jogo.grafico guarda o que vale agora,
## porque Baixo, Médio, Alto e Automático mandam nos ajustes finos sem apagar os do jogador.

enum { BAIXO, MEDIO, ALTO, AUTOMATICO, PERSONALIZADO }
enum { DEITADA, INVERTIDA, VIRA_SOZINHA }
const ORIENTACOES := ["Paisagem normal", "Paisagem invertida", "Automática"]
const NOMES := ["Baixo", "Médio", "Alto", "Automático", "Do meu jeito"]

const PADRAO := {
	"volume": 0.8, "vol_musica": 0.7, "vol_ambiente": 0.8, "vol_efeitos": 1.0, "mudo": false, "atraso_ritmo": 0.0, "forja_leve": false, "dicas": true, "criativo": false,
	"sensibilidade": 1.0, "inverter_y": false, "inverter_x": false, "vibracao": 1.0, "mapa": {}, "mapa_jeito": 2,
	"tamanho_toque": 1.0, "opacidade_toque": 1.0, "toque_pos": {}, "toque_jeito": 2,
	"qualidade": AUTOMATICO, "degrau": 0, "fps": 60, "ver_fps": false,
	"escala_3d": 1.0, "sombras": 2, "efeitos": 2, "grama": 2, "particulas": 2, "texturas": 2, "visao": 2, "fumaca": 2,
	"efeitos_tela": true, "vinheta": 1.0, "brilho": 1.0, "orientacao": VIRA_SOZINHA, "aberracao": 0.5, "tremida": 1.0, "hitstop": 1.0, "flash": 1.0, "nevoa": 1.0, "sonho": 1.0, "crt": 1, "crt_curva": false}

## Que chaves cada página devolve ao padrão.
const DE_CONTROLES := ["sensibilidade", "inverter_y", "inverter_x", "vibracao", "mapa", "mapa_jeito"]
const DE_TOQUE := ["tamanho_toque", "opacidade_toque", "toque_pos", "toque_jeito"]
const DE_GRAFICO := ["qualidade", "degrau", "fps", "ver_fps", "escala_3d", "sombras", "efeitos", "grama", "particulas", "texturas", "visao", "fumaca"]
const DE_TELA := ["orientacao", "efeitos_tela", "vinheta", "brilho", "aberracao", "tremida", "hitstop", "flash", "nevoa", "sonho", "crt", "crt_curva"]
const DE_SOM := ["volume", "vol_musica", "vol_ambiente", "vol_efeitos", "mudo"]
const FINOS := ["escala_3d", "sombras", "efeitos", "grama", "particulas", "texturas", "visao", "fumaca"]

const NIVEIS := [
	{"escala_3d": 0.65, "sombras": 0, "efeitos": 0, "grama": 0, "particulas": 0, "texturas": 0, "visao": 0, "fumaca": 0},
	{"escala_3d": 0.80, "sombras": 1, "efeitos": 1, "grama": 1, "particulas": 1, "texturas": 1, "visao": 1, "fumaca": 1},
	{"escala_3d": 1.0, "sombras": 2, "efeitos": 2, "grama": 2, "particulas": 2, "texturas": 2, "visao": 2, "fumaca": 2}]

## Os degraus do Automático, do mais bonito ao mais leve. Primeiro cede o que menos se nota.
const DEGRAUS := [
	{"escala_3d": 1.0, "sombras": 2, "efeitos": 2, "grama": 2, "particulas": 2, "texturas": 2, "visao": 2, "fumaca": 2},
	{"escala_3d": 0.85, "sombras": 2, "efeitos": 2, "grama": 2, "particulas": 2, "texturas": 2, "visao": 2, "fumaca": 2},
	{"escala_3d": 0.85, "sombras": 1, "efeitos": 2, "grama": 1, "particulas": 2, "texturas": 2, "visao": 2, "fumaca": 1},
	{"escala_3d": 0.75, "sombras": 1, "efeitos": 1, "grama": 1, "particulas": 1, "texturas": 1, "visao": 1, "fumaca": 1},
	{"escala_3d": 0.65, "sombras": 1, "efeitos": 1, "grama": 0, "particulas": 1, "texturas": 1, "visao": 0, "fumaca": 1},
	{"escala_3d": 0.60, "sombras": 0, "efeitos": 0, "grama": 0, "particulas": 0, "texturas": 0, "visao": 0, "fumaca": 0}]

static func resolver(o: Dictionary) -> Dictionary:
	match int(o.qualidade):
		AUTOMATICO: return DEGRAUS[clampi(int(o.degrau), 0, DEGRAUS.size() - 1)].duplicate()
		PERSONALIZADO:
			var r := {}
			for k: String in FINOS: r[k] = o[k]
			return r
	return NIVEIS[clampi(int(o.qualidade), 0, 2)].duplicate()

## Mexer num ajuste fino parte do que está na tela agora e passa a ser "do meu jeito".
static func fino(o: Dictionary, chave: String, v: Variant) -> void:
	if int(o.qualidade) != PERSONALIZADO:
		var r := resolver(o)
		for k: String in FINOS: o[k] = r[k]
		o.qualidade = PERSONALIZADO
	o[chave] = v

static func restaurar(o: Dictionary, chaves: Array) -> void:
	for k: String in chaves:
		var v: Variant = PADRAO[k]
		o[k] = v.duplicate(true) if v is Dictionary else v

## Distância de visão: até onde gente, bicho e enfeite aparecem. A névoa fecha antes, então nada some à vista.
const VISTA := [0.55, 0.78, 1.0]
static func vista(cheia: float) -> float: return cheia * VISTA[int(Jogo.grafico.get("visao", 2))]

## Escala do 3D e serrilhado andam juntos, nunca soltos. Com serrilhado ligado e escala menor que 1 o
## motor 4.5.2 cria um buffer de vídeo novo A CADA QUADRO no Android e nunca solta (na Mali, 3 a 6 MB por
## segundo; godotengine/godot#124258, corrigido só na 4.8). Era o que enchia a memória e derrubava o jogo:
## o Automático baixa a escala justamente quando pesa. Serrilhado, então, só com a escala inteira.
static func tela_3d(v: Viewport, esc: float) -> void:
	esc = 1.0 if esc > 0.99 else esc
	var liso := Viewport.MSAA_2X if esc == 1.0 else Viewport.MSAA_DISABLED
	if esc < 1.0 and v.msaa_3d != liso: v.msaa_3d = liso          # primeiro desliga, depois encolhe
	if v.scaling_3d_scale != esc: v.scaling_3d_scale = esc
	if v.msaa_3d != liso: v.msaa_3d = liso

## Para que lado o celular deitado fica. Normal e invertida travam; Automática segue o sensor.
static func virada(o: int) -> DisplayServer.ScreenOrientation:
	match o:
		DEITADA: return DisplayServer.SCREEN_LANDSCAPE
		INVERTIDA: return DisplayServer.SCREEN_REVERSE_LANDSCAPE
	return DisplayServer.SCREEN_SENSOR_LANDSCAPE

static func virar(o: int) -> void:
	if OS.has_feature("mobile") and DisplayServer.screen_get_orientation() != virada(o): DisplayServer.screen_set_orientation(virada(o))

## Quanto de um efeito de tela vale: o interruptor geral vezes a intensidade.
static func tela(chave: String) -> float: return float(Jogo.opcoes[chave]) if Jogo.opcoes.efeitos_tela else 0.0
