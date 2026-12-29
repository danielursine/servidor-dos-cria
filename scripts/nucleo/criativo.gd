class_name Criativo
## Modo desenvolvedor: save separado, catálogo de tudo e criação de bicho, gente e chefe na hora.
## O que é do modo fica em Jogo.d.criativo; no save normal esse dicionário é vazio.

const NOVO := {"vida": false, "dano": false, "parado": false, "clima": -1}
const SLOTS := [10, 11, 12]          ## arquivos à parte dos do jogo normal
const GRUPO := "criado"

static func ligado() -> bool: return not Jogo.d.get("criativo", {}).is_empty()
static func tem(op: String) -> bool: return bool(Jogo.d.get("criativo", {}).get(op, false))

# ---------------------------------------------------------------- peças
## Matérias que fazem corpo de peça, da mais comum à mais rara.
static func materias() -> Array:
	return Dados.materiais.keys().filter(func(m: String) -> bool: return Dados.materiais[m].tipo in ["metal", "madeira", "osso", "pedra", "cristal", "couro", "gema", "essencia", "pena", "fibra", "runa"])

static func monta(tipo: String, mats: Dictionary, q := 4, op := {}) -> Dictionary:
	var uid := int(Jogo.d.prox_uid)
	var ps := {}
	for pa: Dictionary in Dados.tipos[tipo].partes:
		if not mats.has(pa.id): continue
		var pt := FabricaItem.parte_crua(tipo, pa.id, mats[pa.id])
		pt.qualidade = q
		pt.molde = FabricaItem.molde_ideal(tipo, pa.id)
		if pa.classe == "principal":
			if op.get("feitio", "") != "": pt.feitio = op.feitio
			if op.get("defeito", "") != "": pt.defeitos = [op.defeito]
		ps[pa.id] = pt
	var it := FabricaItem.novo_item(tipo, ps)
	if op.get("maldito", false): it.maldito = true; FabricaItem.recalcular(it)
	it.uid = -1
	Jogo.d.prox_uid = uid          # olhar o catálogo não gasta número
	return it

const RESTO := {"ligacao": "minerio_ferro", "contato": "couro_javali", "nucleo": "cristal"}
## Peça de catálogo: a matéria escolhida no corpo, o resto simples.
static func simples(tipo: String, mat: String, q := 4) -> Dictionary:
	var mats := {}
	for pa: Dictionary in Dados.tipos[tipo].partes: mats[pa.id] = mat if pa.classe == "principal" else RESTO[pa.classe]
	return monta(tipo, mats, q)

static func lenda(id: String) -> Dictionary:
	var uid := int(Jogo.d.prox_uid)
	var it := Lendas.criar(id)
	it.uid = -1
	Jogo.d.prox_uid = uid
	return it

## Copia do catálogo para a bolsa, com números próprios.
static func pegar(it: Dictionary) -> Dictionary:
	var n := it.duplicate(true)
	n.uid = Jogo.novo_uid()
	for p: String in n.partes: n.partes[p].uid = Jogo.novo_uid()
	Jogo.d.itens.append(n)
	return n

# ---------------------------------------------------------------- criaturas
static func bichos() -> Array: return Dados.mobs.keys()

static func criar_bicho(id: String, n := 1) -> int:
	var j: Jogador = Jogo.jogador
	var feitos := 0
	for i in n:
		var ang := j.rotation.y + PI + (i - (n - 1) * 0.5) * 0.5 + (randf_range(-0.7, 0.7) if n == 1 else 0.0)
		var p := j.global_position + Vector3(sin(ang), 0, cos(ang)) * (6.0 + (i % 2) * 1.5)
		var b: Node3D = Jogo.mundo.nascer(id, p)
		if b == null: continue
		b.add_to_group(GRUPO)
		feitos += 1
	return feitos

static func criar_gente(nid: String) -> void:
	var j: Jogador = Jogo.jogador
	var p := j.global_position - j.global_basis.z * 3.0
	var n: Npc = load("res://cenas/npc.tscn").instantiate()
	n.fixo = Vector2(p.x, p.z)
	Jogo.mundo.add_child(n)
	n.montar(nid)
	n.add_to_group(GRUPO)

static func limpar() -> int:
	var l := Jogo.get_tree().get_nodes_in_group(GRUPO)
	for n in l: n.queue_free()
	return l.size()

## Lugares do bioma para onde dá para ir de uma vez.
static func lugares() -> Array:
	var r: Array = [["Onde se nasce", Dados.v2(Jogo.mundo.def.nascer)]]
	var visto := {}
	for e: Dictionary in Jogo.mundo.def.estruturas:
		var nome: String = TelaMapa.NOMES.get(e.tipo, "")
		if nome == "" or visto.has(nome): continue
		visto[nome] = true
		var p := Dados.v2(e.pos)
		r.append([nome, p + Vector2.from_angle(PI * 0.5 - deg_to_rad(float(e.get("rot", 0)))) * 8.0])
	if Jogo.mundo.def.has("boss"): r.append(["Chefe", Dados.v2(Jogo.mundo.def.boss.pos) + Vector2(0, 20)])
	for p: Dictionary in Jogo.mundo.def.passagens:
		var v := Dados.v2(p.pos)
		r.append(["Arco para " + str(Dados.mundos[p.destino].planeta), v - v.normalized() * 7.0])
	return r
