class_name Combate
## Resolução de golpes. Alvos são nós do grupo "alvo" com levar_golpe(golpe) e raio.
## golpe = {dano, naturezas, origem:Vector3, autor, empurra, pesado, quebra, tipo}

## Acerta tudo num leque à frente. ja = alvos já atingidos neste golpe.
static func leque(autor: Node3D, alcance: float, arco_graus: float, golpe: Dictionary, ja: Array) -> int:
	var n := 0
	var frente := -autor.global_basis.z
	for a: Node in autor.get_tree().get_nodes_in_group("alvo"):
		if ja.has(a) or not a is Node3D or not a.vivo():
			continue
		var dif: Vector3 = a.global_position - autor.global_position
		var alt := absf(dif.y)
		dif.y = 0
		var dist := dif.length()
		if dist > alcance + float(a.raio) or alt > 3.2:
			continue
		# De perto o arco abre, para golpe colado não atravessar o bicho.
		var folga := rad_to_deg(asin(clampf(float(a.raio) / maxf(dist, 0.01), 0.0, 1.0)))
		if dist > float(a.raio) + 0.5 and rad_to_deg(frente.angle_to(dif)) > arco_graus * 0.5 + folga:
			continue
		ja.append(a)
		a.levar_golpe(golpe)
		n += 1
	return n

static func mais_perto(pos: Vector3, frente: Vector3, max_dist: float, max_graus: float) -> Node3D:
	var melhor: Node3D = null
	var nota := 1e9
	for a: Node in Jogo.get_tree().get_nodes_in_group("alvo"):
		if not a.vivo():
			continue
		var dif: Vector3 = a.global_position - pos
		dif.y = 0
		var ang := rad_to_deg(frente.angle_to(dif)) if dif.length() > 0.1 else 0.0
		if dif.length() > max_dist or ang > max_graus:
			continue
		var k := dif.length() + ang * 0.08
		if k < nota:
			nota = k
			melhor = a
	return melhor

## Modo ativo da arma. Hoje só existe "base"; modos novos entram em dados/movimentos.json
## e no campo `modo` do item, sem tocar no jogador.
static func golpes_da_arma(it: Dictionary) -> Dictionary:
	var mov: String = "adaga" if it.is_empty() else Dados.tipos[it.tipo].movimento
	var modos: Dictionary = Dados.movimentos[mov].modos
	return modos.get(it.get("modo", "base"), modos.base)
