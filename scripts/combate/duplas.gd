class_name Duplas
## Uma arma em cada mão. Quem decide é o peso: duas adagas sim, duas gigantes não.
## A da esquerda fica em Jogo.d.equipado["arma2"]; escudo e segunda arma disputam a mesma mão.

## Tamanho da arma na conta do peso (o material sozinho não diz). Fora daqui a arma pede as duas mãos.
const TAMANHO := {"adaga": 0.45, "espada_curta": 0.70, "espada": 1.0, "machado": 1.1}
const FOLGADO := 1.4      ## até aqui não atrasa o golpe
const LIMITE := 2.9       ## acima disso o braço não aguenta (a força, quando existir, sobe este número)
const ESQUERDA := 0.9     ## a mão esquerda bate um pouco mais fraco

## Material mais pesado e metal a mais contam; o teto baixo deixa peça crua de catálogo e peça forjada na mesma medida.
static func carga(it: Dictionary) -> float:
	var s := 0.0
	for id: String in it.partes:
		var d := Dados.parte(it.tipo, id); var pr: Dictionary = it.partes[id].props
		var ideal := float(d.comp) * FabricaItem._media(d.perfil) * 2.0 * float(d.esp)
		s += float(pr.peso) * clampf(float(pr.volume) / maxf(ideal, 1.0), 0.7, 1.2) * (1.0 if d.classe == "principal" else 0.35)
	return s * float(TAMANHO.get(it.tipo, 9.0))

## "" quando dá; senão, o motivo para dizer ao jogador.
static func motivo(a: Dictionary, b: Dictionary) -> String:
	if a.is_empty(): return "Primeiro ponha uma arma na mão direita."
	if int(a.uid) == int(b.uid): return "Esta já está na mão direita."
	for q: Dictionary in [a, b]: if not TAMANHO.has(q.tipo): return "%s pede as duas mãos." % str(Dados.tipos[q.tipo].nome)
	if carga(a) + carga(b) > LIMITE: return "Pesado demais: uma em cada mão, o braço não levanta."
	return ""

static func esquerda() -> Dictionary: return Jogo.equipado("arma2")
static func ativa() -> bool: return not esquerda().is_empty()

## O quanto o peso das duas segura o ritmo: 1 sem atraso, 0,78 no limite.
static func ritmo() -> float: return remap(clampf(carga(Jogo.equipado("arma")) + carga(esquerda()), FOLGADO, LIMITE), FOLGADO, LIMITE, 1.0, 0.78)

static func por(it: Dictionary) -> bool:
	var e: Dictionary = Jogo.d.equipado
	if int(e.get("arma2", -1)) == int(it.uid): e.erase("arma2"); Jogo.equipamento_mudou.emit(); return true
	var m := motivo(Jogo.equipado("arma"), it)
	if m != "": Jogo.avisar(m, Color("#ff9a70")); Som.tocar("nao"); return false
	e.erase("escudo"); e["arma2"] = it.uid
	Jogo.equipamento_mudou.emit()
	return true

## Depois de trocar a direita: se era a da esquerda, as duas trocam de mão; se o par não serve mais, a esquerda guarda.
static func conferir(antes: Variant = null) -> void:
	var e: Dictionary = Jogo.d.equipado
	if not e.has("arma2"): return
	if e.has("arma") and int(e.arma) == int(e.arma2):
		if antes == null: e.erase("arma2"); return
		e.arma2 = antes
	if e.has("escudo") or esquerda().is_empty() or motivo(Jogo.equipado("arma"), esquerda()) != "": e.erase("arma2")

## Põe a segunda arma na mão esquerda de um corpo do aprendiz. Devolve o nó da malha.
static func vestir(corpo: ModeloHumano, no: MeshInstance3D) -> MeshInstance3D:
	var it := esquerda()
	if not is_instance_valid(no): no = MeshInstance3D.new(); corpo.mao_e.add_child(no)
	no.mesh = ModeloArma.malha(it) if not it.is_empty() else null
	no.visible = no.mesh != null
	if corpo.animador is AnimadorClipes: (corpo.animador as AnimadorClipes).comp_e = no.mesh.get_aabb().end.y if no.mesh else 0.0
	return no
