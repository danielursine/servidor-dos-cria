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
		golpe.erase("errou")
		a.levar_golpe(golpe)
		if golpe.get("errou", false): ja.push_front(a); continue
		ja.append(a)
		n += 1
	if autor is Jogador and n == 0: Gente.leque(autor, alcance, golpe, ja)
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

## Golpes da arma: a família vem do tipo; o feitio da lâmina (katana, cimitarra, larga) e a
## ferramenta mandam mais. Modos novos entram em dados/movimentos.json e no campo `modo` do item.
static func golpes_da_arma(it: Dictionary) -> Dictionary:
	var mov := familia(it)
	if Duplas.ativa() and it.get("uid") == Jogo.equipado("arma").get("uid"): mov = "dupla"
	# O colar do morcego muda o jeito de bater com qualquer arma de mão.
	if Vampiro.ativo() and not mov in ["arco", "besta", "bumerangue"] and it.get("uid") == Jogo.equipado("arma").get("uid"): mov = "vampiro"
	var modos: Dictionary = Dados.movimentos[mov].modos
	var m: Dictionary = (modos.get(it.get("modo", "base"), modos.base) as Dictionary).duplicate()
	m.merge(Dados.movimentos.comum)
	return m

static func familia(it: Dictionary) -> String:
	if it.is_empty(): return "adaga"
	var feitio := str(it.get("partes", {}).get("lamina", {}).get("feitio", ""))
	if it.tipo == "espadao": return "larga"
	for q: String in [feitio, str(it.tipo)]:
		if q != "adaga" and Dados.movimentos.has(q) and q != "comum" and it.tipo != "adaga": return q
	return Dados.tipos[it.tipo].movimento

## Todo mundo em volta de um ponto: chegada do golpe aéreo e onda do martelo.
static func roda(autor: Node3D, centro: Vector3, r: float, golpe: Dictionary, ja: Array) -> int:
	var n := 0
	for a: Node in autor.get_tree().get_nodes_in_group("alvo"):
		if ja.has(a) or not a is Node3D or not a.vivo(): continue
		var d: Vector3 = a.global_position - centro
		if Vector2(d.x, d.z).length() > r + float(a.raio) or absf(d.y) > 3.2: continue
		golpe.erase("errou")
		a.levar_golpe(golpe)
		ja.append(a)
		if not golpe.get("errou", false): n += 1
	return n

## Próximo alvo para o lado que o jogador empurrou a câmera.
static func ao_lado(atual: Node3D, olho: Vector3, frente: Vector3, lado: float) -> Node3D:
	var melhor: Node3D = null
	var nota := 1e9
	var base := frente.signed_angle_to((atual.global_position - olho) * Vector3(1, 0, 1), Vector3.UP)
	for a: Node in Jogo.get_tree().get_nodes_in_group("alvo"):
		if a == atual or not a.vivo(): continue
		var d: Vector3 = (a.global_position - olho) * Vector3(1, 0, 1)
		if d.length() > 24.0: continue
		var ang := angle_difference(base, frente.signed_angle_to(d, Vector3.UP))
		if ang * -lado < 0.02 or absf(ang) > 1.6: continue
		if absf(ang) + d.length() * 0.03 < nota: nota = absf(ang) + d.length() * 0.03; melhor = a
	return melhor
