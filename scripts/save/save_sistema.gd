class_name SaveSistema
## Leitura e escrita dos slots. Grava em arquivo temporário e só então troca,
## para o celular desligar no meio e o save antigo continuar inteiro.

const SLOTS := 3
const VERSAO := 1

static func caminho(slot: int) -> String:
	return "user://slot_%d.save" % slot

static func existe(slot: int) -> bool:
	return FileAccess.file_exists(caminho(slot))

static func gravar(slot: int, d: Dictionary) -> bool:
	d.versao = VERSAO
	d.gravado_em = Time.get_unix_time_from_system()
	var tmp := caminho(slot) + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return false
	f.store_var(d)
	var ok := f.get_error() == OK
	f.close()
	if not ok:
		return false
	return DirAccess.rename_absolute(tmp, caminho(slot)) == OK

static func ler(slot: int) -> Dictionary:
	if not existe(slot):
		return {}
	var f := FileAccess.open(caminho(slot), FileAccess.READ)
	if f == null:
		return {}
	var v: Variant = f.get_var(false)
	if not v is Dictionary:
		return {}
	return migrar(v)

## Completa campos que não existiam quando o save foi feito.
static func migrar(d: Dictionary) -> Dictionary:
	var base := Jogo.estado_novo()
	FamaForja.garantir(d, not d.has("forja"))
	# Antes a casa mudava de cara pelo número de melhorias; agora é obra comprada. Quem já tinha, ganha.
	if not d.has("baus") and d.has("upgrades"):
		if d.upgrades.size() >= 2: d.upgrades.append("oficina")
		if d.upgrades.size() >= 6: d.upgrades.append("grande_forja")
	for k: String in base:
		if not d.has(k):
			d[k] = base[k]
			# Quem já tinha forjado não esquece o que sabe fazer.
			if k == "receitas":
				for it: Dictionary in d.itens:
					if not it.has("origem"): Receitas.lembrar(it, d)
	return d

static func apagar(slot: int) -> void:
	if existe(slot):
		DirAccess.remove_absolute(caminho(slot))

static func mais_recente() -> int:
	var melhor := -1
	var quando := -1.0
	for i: int in range(SLOTS) + Criativo.SLOTS:
		var d := ler(i)
		if not d.is_empty() and float(d.get("gravado_em", 0)) > quando:
			quando = d.gravado_em
			melhor = i
	return melhor
