extends Node
## Caixa-preta: anota em disco, linha a linha, o que o jogo estava fazendo. Se ele fechar sem se
## despedir, na volta existe um relatório para copiar. Nada sai do aparelho sozinho.

const AGORA := "user://vigia.txt"
const ANTES := "user://vigia_antes.txt"
const LIMITE := 60000            ## bytes; acima disso recomeça guardando só o fim

## Como o sistema chama cada fim de processo (ApplicationExitInfo, Android 11+).
const MOTIVOS := {1: "o jogo pediu para sair", 2: "sinal do sistema", 3: "falta de memória", 4: "erro na camada Java", 5: "erro nativo (motor ou vídeo)", 6: "travou e não respondeu", 7: "falha ao iniciar", 9: "uso excessivo de recursos", 10: "fechado pelo usuário", 13: "outro"}

var caiu := false                ## a partida passada acabou sem despedida
var onde := ""                   ## último passo anotado antes de cair
var _arq: FileAccess
var _tranca := Mutex.new()
var _erros := 0
var _ouvido: Ouvido

## Recebe todo erro do motor e dos scripts, de qualquer linha de execução.
class Ouvido extends Logger:
	var dono: Node
	func _log_error(funcao: String, arquivo: String, linha: int, codigo: String, porque: String, _editor: bool, tipo: int, pilhas: Array[ScriptBacktrace]) -> void:
		var pilha := ""
		for p in pilhas:
			if p.get_frame_count() > 0: pilha += " < %s:%d" % [p.get_frame_file(0).get_file(), p.get_frame_line(0)]
		dono._erro("%s %s (%s:%d %s)%s" % [["ERRO", "aviso", "SCRIPT", "SOMBREADOR"][clampi(tipo, 0, 3)], porque if porque != "" else codigo, arquivo.get_file(), linha, funcao, pilha])

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	abrir()
	_ouvido = Ouvido.new()
	_ouvido.dono = self
	OS.add_logger(_ouvido)

func abrir() -> void:
	var velho := FileAccess.get_file_as_string(AGORA) if FileAccess.file_exists(AGORA) else ""
	caiu = terminou_mal(velho)
	onde = ultimo_passo(velho)
	if caiu:
		var g := FileAccess.open(ANTES, FileAccess.WRITE)
		if g: g.store_string(velho)
	_arq = FileAccess.open(AGORA, FileAccess.WRITE)
	_escrever("INICIO %s" % Time.get_datetime_string_from_system(false, true))
	for l in ficha(): _escrever(l)

## Fechou bem se a última marca é FIM, ou se já estava em segundo plano (aí quem encerra é o sistema).
static func terminou_mal(t: String) -> bool:
	if not t.contains("INICIO"): return false
	var v := maxi(t.rfind("\nVOLTOU"), 0)
	return maxi(t.rfind("\nFIM"), t.rfind("\nFUNDO")) < v or not t.contains("\nFIM") and not t.contains("\nFUNDO")

static func ultimo_passo(t: String) -> String:
	var r := ""
	for l in t.split("\n"):
		if l.begins_with("PASSO "): r = l.get_slice("|", 1).strip_edges()
	return r

func ficha() -> PackedStringArray:
	return ["jogo %s, motor %s" % [ProjectSettings.get_setting("application/config/version", "?"), Engine.get_version_info().string], "aparelho %s, %s %s" % [OS.get_model_name(), OS.get_name(), OS.get_version()], "video %s, %s" % [RenderingServer.get_video_adapter_name(), RenderingServer.get_video_adapter_api_version()], "tela %s" % DisplayServer.window_get_size()]

## Um passo do jogador: abriu a forja, foi ao fogo, bateu.
func passo(t: String) -> void:
	_escrever("PASSO %.1fs | %s | %d qps, %.0f MB, video %.0f MB, processo %.0f MB" % [Time.get_ticks_msec() / 1000.0, t, Engine.get_frames_per_second(), Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, memoria_do_processo()])

## Memória de verdade, contando a do motorista de vídeo, que os contadores do motor não enxergam.
static func memoria_do_processo() -> float:
	var f := FileAccess.open("/proc/self/statm", FileAccess.READ)
	if f == null: return 0.0
	var c := f.get_line().split(" ", false)
	return float(c[1]) * 4096.0 / 1048576.0 if c.size() > 1 else 0.0

## Olha a memória a cada 15 s e anota quando ela muda de verdade.
var _pulso := 0.0
var _mem := 0.0
func _process(delta: float) -> void:
	_pulso -= delta
	if _pulso > 0.0: return
	_pulso = 15.0
	var m := memoria_do_processo()
	if _mem == 0.0 or absf(m - _mem) > 60.0:
		_escrever("MEMORIA processo %.0f MB (era %.0f), degrau %d, escala %.2f" % [m, _mem, int(Jogo.opcoes.get("degrau", -1)), get_viewport().scaling_3d_scale])
		_mem = m

func _erro(t: String) -> void:
	_erros += 1
	if _erros <= 60: _escrever(t.left(400))

func _escrever(t: String) -> void:
	_tranca.lock()
	if _arq:
		if _arq.get_position() > LIMITE:
			_arq.close()
			var fim := FileAccess.get_file_as_string(AGORA)
			_arq = FileAccess.open(AGORA, FileAccess.WRITE)
			if _arq: _arq.store_string(fim.left(500) + "\n...\n" + fim.right(LIMITE / 3) + "\n")
		if _arq:
			_arq.store_string(t.replace("\n", " / ") + "\n")
			# Vai para o disco agora: depois da queda não há segunda chance.
			_arq.flush()
	_tranca.unlock()

func _notification(o: int) -> void:
	match o:
		NOTIFICATION_APPLICATION_PAUSED: _escrever("FUNDO")
		NOTIFICATION_APPLICATION_RESUMED: _escrever("VOLTOU")
		NOTIFICATION_OS_MEMORY_WARNING: _escrever("MEMORIA o sistema avisou que falta memória")
		NOTIFICATION_EXIT_TREE:
			_escrever("FIM")
			if _ouvido: OS.remove_logger(_ouvido)

# ---------------------------------------------------------------- relatório
## Só roda quando o jogador pede: se esta leitura falhar, falha à vista e não na abertura.
func relatorio() -> String:
	var r := PackedStringArray(["=== Aprendiz de Hefesto: relatório de falha ==="])
	r.append_array(ficha())
	if FileAccess.file_exists(ANTES):
		r.append("--- partida que caiu ---")
		r.append(enxugar(FileAccess.get_file_as_string(ANTES)))
	else: r.append("(nenhuma queda guardada)")
	if OS.get_name() == "Android":
		passo("lendo o registro do Android")
		r.append("--- o que o Android anotou ---")
		var a: Variant = _android()
		r.append(a if a is String and a != "" else "(o Android não respondeu)")
		var saida: Array = []
		OS.execute("logcat", ["-d", "-b", "crash,main", "-t", "300", "*:E"], saida, true)
		r.append("--- logcat ---")
		r.append(str(saida[0]).right(9000) if not saida.is_empty() else "(vazio)")
	r.append("--- agora ---")
	r.append(enxugar(FileAccess.get_file_as_string(AGORA)).right(2500))
	return "\n".join(r)

static func enxugar(t: String) -> String: return t if t.length() < 9000 else t.left(700) + "\n...\n" + t.right(8000)

func _android() -> String:
	var rt: Variant = Engine.get_singleton("AndroidRuntime") if Engine.has_singleton("AndroidRuntime") else null
	if rt == null: return "sem acesso ao sistema"
	var ctx: Variant = rt.getApplicationContext()
	if ctx == null: return "sem contexto"
	var am: Variant = ctx.getSystemService("activity")
	if am == null: return "sem gerente de atividades"
	var l: Variant = am.getHistoricalProcessExitReasons(ctx.getPackageName(), 0, 4)
	if l == null: return "sem histórico"
	var r := PackedStringArray()
	for i in int(l.size()):
		var x: Variant = l.get(i)
		if x == null: continue
		var m := int(x.getReason())
		r.append("%s: motivo %d (%s), sinal %d, %s" % [Time.get_datetime_string_from_unix_time(int(x.getTimestamp()) / 1000, true), m, MOTIVOS.get(m, "?"), int(x.getStatus()), str(x.getDescription())])
		if m in [5, 6]:
			var fluxo: Variant = x.getTraceInputStream()
			if fluxo != null:
				var b: Variant = fluxo.readAllBytes()
				if b is PackedByteArray: r.append(palavras(b))
	return "\n".join(r)

## O Android guarda a queda em formato binário; os nomes de função e de biblioteca estão lá em texto.
static func palavras(b: PackedByteArray, teto := 6000) -> String:
	var r := PackedStringArray()
	var de := -1
	var total := 0
	for i in b.size() + 1:
		var letra := i < b.size() and b[i] >= 32 and b[i] < 127
		if letra and de < 0: de = i
		elif not letra and de >= 0:
			if i - de >= 7:
				var s := b.slice(de, i).get_string_from_ascii()
				if not r.has(s):
					r.append(s)
					total += s.length() + 1
			de = -1
			if total > teto: break
	return "\n".join(r)

func esquecer() -> void:
	caiu = false
	if FileAccess.file_exists(ANTES): DirAccess.remove_absolute(ANTES)
