class_name Lancador
## Executa no mundo a magia montada pelo jogador. A montagem e o custo ficam em magia.gd.

## Devolve true se saiu alguma coisa.
static func lancar(j: Jogador, m: Dictionary, cajado: Dictionary) -> bool:
	var custo := Magia.custo(m)
	var falta := custo - float(Jogo.d.mana)
	if falta > 0.0:
		# Forçar sem mana é permitido, mas cobra do corpo.
		j.exaustao += falta / 22.0
		Jogo.d.mana = 0.0
	else:
		Jogo.d.mana = float(Jogo.d.mana) - custo
	var amb := Magia.ambicao(m, cajado)
	var risco := Magia.instabilidade(m) * 0.35 + maxf(0.0, amb - 1.0) * 0.5 + maxf(0.0, j.exaustao - 0.6) * 0.6 + float(cajado.atributos.revide) * 0.5
	if amb > 1.0:
		FabricaItem.gastar(cajado, 8.0 * amb)
	if Jogo.rng.randf() < risco:
		_voltar(j, m, cajado, amb)
		return false
	Magia.praticar(m)
	FabricaItem.gastar(cajado, 0.6)
	var pot := Magia.potencia(m, cajado)
	var cor := Color(Dados.magia.efeitos[m.efeitos[0]].cor)
	Som.tocar("magia", 0.8 + 0.1 * m.efeitos.size())
	Caderno.anotar("grimorio", "magia_" + Magia.nome_magia(m), Magia.nome_magia(m) + ": funcionou.")
	var frente := j.mira()
	var peito := j.global_position + Vector3.UP * 1.2
	match str(m.forma):
		"projetil":
			var malha := Malha.guardada("mag_" + cor.to_html(), func() -> Mesh: return Malha.new().bola(0.22, 6, 4, cor.lightened(0.2)).pronta())
			var p := Projetil.criar(malha, peito + frente * 0.7, frente * 17.0)
			p.get_child(0).material_override = Malha.brilhante(cor.lightened(0.2))
			Efeitos.aureola(p, cor, 1.5)
			p.golpe = _golpe(j, m, pot, j.global_position)
			p.vida = 2.0 * (2.0 if m.mods.has("dura") else 1.0)
			if m.mods.has("persegue"): p.persegue = Combate.mais_perto(j.global_position, frente, 24.0, 70.0)
			p.ao_acertar = func(pos: Vector3, alvo: Node) -> void:
				Efeitos.estouro(pos, cor, 12, 5.0)
				Efeitos.clarao(pos, cor, 2.4)
				if m.mods.has("explode"): _explodir(j, m, pot * 0.8, pos, 3.0)
				elif alvo: _depois(j, m, pot)
		"toque":
			Efeitos.estouro(peito + frente, cor, 12, 3.0)
			Efeitos.clarao(peito + frente, cor, 2.0)
			var n := Combate.leque(j, 2.4, 110, _golpe(j, m, pot * 1.5, j.global_position), [])
			if m.efeitos.has("cura"): _curar(j, pot * 1.2)
			elif n > 0: _depois(j, m, pot)
			if m.mods.has("explode"): _explodir(j, m, pot * 0.7, peito + frente * 1.5, 2.6)
		"area":
			_explodir(j, m, pot, j.global_position, 5.0 if not m.mods.has("explode") else 7.0)
			if m.efeitos.has("cura"): _curar(j, pot)
			if m.mods.has("dura"):
				for i in 2: j.get_tree().create_timer(0.8 * (i + 1)).timeout.connect(func() -> void:
					if is_instance_valid(j) and j.is_inside_tree(): _explodir(j, m, pot * 0.5, j.global_position, 4.5))
		"escudo":
			j.escudo_magico = {"tempo": 5.0 * (1.8 if m.mods.has("dura") else 1.0), "forca": 14.0 * pot, "naturezas": _naturezas(m, pot), "cor": cor}
			if m.efeitos.has("cura"): _curar(j, pot * 0.8)
		"feixe":
			var alcance := 13.0
			var alvo_f := Combate.mais_perto(j.global_position, frente, alcance, 24.0)
			var fim := peito + frente * alcance if alvo_f == null else alvo_f.global_position + Vector3.UP * 0.7
			_raio(peito, fim, cor)
			if alvo_f:
				alvo_f.levar_golpe(_golpe(j, m, pot * 1.25, j.global_position))
				_depois(j, m, pot)
				if m.mods.has("explode"): _explodir(j, m, pot * 0.6, fim, 2.6)
	return true

static func _naturezas(m: Dictionary, pot: float) -> Dictionary:
	var r := {}
	for e: String in m.efeitos:
		var n: String = Dados.magia.efeitos[e].natureza
		if n != "": r[n] = float(r.get(n, 0.0)) + pot * 0.8 * (1.4 if m.mods.has("dura") else 1.0)
	return r

static func _golpe(j: Jogador, m: Dictionary, pot: float, origem: Vector3) -> Dictionary:
	var dano := 0.0
	for e: String in m.efeitos:
		var ef: Dictionary = Dados.magia.efeitos[e]
		dano += float(ef.dano) * (1.0 + Magia.afinidade(e) * 0.5) * Jogo.mare_celeste(ef.natureza)
	return {"dano": dano * pot, "naturezas": _naturezas(m, pot), "origem": origem, "autor": j, "empurra": 9.0 if m.efeitos.has("empurrao") else 2.0}

static func _explodir(j: Jogador, m: Dictionary, pot: float, pos: Vector3, r: float) -> void:
	var cor := Color(Dados.magia.efeitos[m.efeitos[0]].cor)
	Efeitos.anel(pos, r, cor, 0.35)
	Efeitos.estouro(pos + Vector3.UP * 0.4, cor, 18, 7.0, 0.14)
	Efeitos.clarao(pos + Vector3.UP * 0.6, cor, r * 1.6)
	Som.em("explode", pos, 1.5)
	for a: Node in j.get_tree().get_nodes_in_group("alvo"):
		if a.vivo() and a.global_position.distance_to(pos) < r + float(a.raio): a.levar_golpe(_golpe(j, m, pot, pos))

static func _depois(j: Jogador, m: Dictionary, pot: float) -> void:
	if m.efeitos.has("dreno"): j.curar(3.0 * pot)
	var a := Combate.mais_perto(j.global_position, j.mira(), 26.0, 80.0)
	if a: j.beber(12.0 * pot, a.global_position + Vector3.UP * 0.8)

static func _curar(j: Jogador, pot: float) -> void:
	j.curar(float(Dados.magia.efeitos.cura.cura) * pot)

static func _raio(a: Vector3, b: Vector3, cor: Color) -> void:
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.08; c.bottom_radius = 0.08; c.height = a.distance_to(b); c.radial_segments = 5; c.rings = 0
	mi.mesh = c
	mi.material_override = Malha.brilhante(cor.lightened(0.3))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Jogo.mundo.add_child(mi)
	mi.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, (b - a).normalized())), (a + b) * 0.5)
	var tw := mi.create_tween()
	tw.tween_property(mi, "scale", Vector3(0.05, 1, 0.05), 0.25)
	tw.tween_callback(mi.queue_free)

## Errar ensina: a magia volta no dono, e o motivo é dito em palavras.
static func _voltar(j: Jogador, m: Dictionary, cajado: Dictionary, amb: float) -> void:
	var cor := Color(Dados.magia.efeitos[m.efeitos[0]].cor)
	Efeitos.estouro(j.global_position + Vector3.UP * 1.2, cor, 20, 6.0, 0.14)
	Som.tocar("explode", 1.3)
	var g := _golpe(j, m, 0.7, j.global_position)
	j.sofrer(float(g.dano) + 3.0)
	j.estados.aplicar_golpe(g.naturezas)
	if amb > 1.5:
		FabricaItem.gastar(cajado, float(cajado.atributos.durabilidade) * 0.35)
		Jogo.avisar("O núcleo do cajado estalou. Ele não aguenta uma palavra desse tamanho.", Color("#ff9a70"))
		Caderno.anotar("erro", "cajado_fraco", "Núcleo fraco com magia grande demais: racha e explode na minha mão.")
	elif j.exaustao > 0.8:
		Jogo.avisar("As mãos queimam. Você já tinha dado tudo.", Color("#ff9a70"))
		Caderno.anotar("erro", "exaustao", "Forçar magia sem ter de onde tirar cobra do corpo.")
	else:
		Jogo.avisar("As palavras brigaram entre si e voltaram em você.", Color("#ff9a70"))
		Caderno.anotar("erro", "instavel_" + Magia.nome_magia(m), Magia.nome_magia(m) + ": instável, voltou em mim.")

# ------------------------------------------------------------- Cetro de Hermes
static func tregua(j: Jogador) -> void:
	Som.tocar("cura", 0.8)
	Efeitos.anel(j.global_position, 12.0, Color("#ffb45a"), 0.7)
	for a: Node in j.get_tree().get_nodes_in_group("alvo"):
		if a.vivo() and a.global_position.distance_to(j.global_position) < 12.0:
			if a is Mob:
				a.estados.por("calmar", 14.0)
				a.estados.tirar("dormir")
				Efeitos.fala(a, "...", 1.6, 1.6, Color("#ffd9a0"))
	Caderno.anotar("forja", "cetro_tregua", "Erguer o cetro acalma os bichos: por um tempo, ninguém ataca ninguém.")

static func sono(j: Jogador) -> void:
	Som.tocar("sono")
	var alvo := Combate.mais_perto(j.global_position, j.mira(), 14.0, 60.0)
	if alvo == null: return
	_raio(j.global_position + Vector3.UP * 1.4, alvo.global_position + Vector3.UP * 0.6, Color("#d9a7ff"))
	if alvo.estados.tem("dormir"):
		alvo.estados.tirar("dormir")
		Efeitos.fala(alvo, "!", 1.8, 0.8)
		Caderno.anotar("forja", "cetro_despertar", "O mesmo gesto que adormece também desperta.")
	else:
		alvo.estados.por("dormir", 8.0 if alvo is Mob else 2.5)
		Efeitos.fala(alvo, "z z z", 1.8, 2.4, Color("#d9a7ff"))
		Caderno.anotar("forja", "cetro_sono", "O cetro põe criaturas para dormir. O primeiro golpe em quem dorme dói muito mais.")
