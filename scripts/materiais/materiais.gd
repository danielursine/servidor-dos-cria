class_name Materiais
## Funções puras sobre as PROPRIEDADES dos materiais. Nenhuma receita mora aqui.

## Contorno do material em cm, centrado na origem, comprimento no eixo X.
static func poligono(m: Dictionary, passos := 8) -> PackedVector2Array:
	var f: Dictionary = m.forma
	var cima := PackedVector2Array()
	var baixo := PackedVector2Array()
	for i in passos + 1:
		var t := float(i) / passos
		var x := (t - 0.5) * float(f.comp)
		var c := centro(m, t)
		var h := meia_largura(m, t)
		cima.append(Vector2(x, c - h))
		baixo.append(Vector2(x, c + h))
	baixo.reverse()
	cima.append_array(baixo)
	return cima

static func meia_largura(m: Dictionary, t: float) -> float:
	var f: Dictionary = m.forma
	var afina := lerpf(1.0, pow(1.0 - t, 0.8) * 1.15 + 0.03, float(f.ponta))
	var canto := minf(1.0, 0.72 + minf(t, 1.0 - t) * 2.2)
	return float(f.larg) * 0.5 * minf(afina, 1.0) * canto

static func centro(m: Dictionary, t: float) -> float:
	var f: Dictionary = m.forma
	return (sin(PI * t) - 0.6) * float(f.curva) * float(f.comp) * 0.35

static func volume(m: Dictionary) -> float:
	var f: Dictionary = m.forma
	return float(f.comp) * float(f.larg) * float(f.esp) * (1.0 - float(f.ponta) * 0.4) * (1.0 - float(m.oco) * 0.5)

## O que as mãos do ferreiro percebem. Palavras, nunca números.
static func sentir(m: Dictionary) -> String:
	var p := PackedStringArray()
	var f: Dictionary = m.forma
	if f.comp >= 40: p.append("comprido")
	elif f.comp <= 9: p.append("miúdo")
	if f.larg >= 25: p.append("cobre bastante")
	if f.ponta >= 0.7: p.append("pontudo")
	if f.curva >= 0.12: p.append("curvo")
	if m.oco >= 0.3: p.append("oco")
	if m.flex >= 0.7: p.append("dobra fácil")
	elif m.flex <= 0.06: p.append("não cede nada")
	if m.dureza >= 0.65: p.append("muito duro")
	elif m.dureza <= 0.15: p.append("macio")
	if m.resistencia <= 0.2: p.append("quebradiço" if m.dureza > 0.2 else "rasga à toa")
	elif m.resistencia >= 0.65: p.append("aguenta pancada")
	if m.peso <= 0.06: p.append("quase não pesa")
	elif m.peso >= 0.65: p.append("pesado")
	if m.condutividade >= 0.7: p.append("vibra perto de magia")
	elif m.condutividade <= 0.12: p.append("surdo para magia")
	if m.instabilidade >= 0.18: p.append("inquieto")
	for n: String in m.natureza:
		if float(m.natureza[n]) >= 0.12:
			p.append(Dados.naturezas[n].tato)
	for a: String in m.get("alquimia", {}):
		if float(m.alquimia[a]) >= 0.4 and Dados.alquimia.palavras.has(a):
			p.append(Dados.alquimia.palavras[a])
	var s := ", ".join(p)
	return s.left(1).to_upper() + s.substr(1) + "."

static func somar_natureza(destino: Dictionary, origem: Dictionary, peso := 1.0) -> void:
	for n: String in origem:
		destino[n] = float(destino.get(n, 0.0)) + float(origem[n]) * peso

## Quanto há de forças opostas brigando dentro do mesmo objeto (nasce dos dados).
static func tensao(nat: Dictionary) -> float:
	var t := 0.0
	for n: String in nat:
		var op: String = Dados.naturezas[n].oposto
		if op != "" and nat.has(op):
			t += minf(nat[n], nat[op])
	return t * 0.5

static func dominante(nat: Dictionary, minimo := 0.12) -> String:
	var melhor := ""
	var v := minimo
	for n: String in nat:
		if float(nat[n]) >= v:
			v = nat[n]
			melhor = n
	return melhor

## Mistura propriedades por peso. partes = [[material, quanto], ...]
static func misturar(partes: Array) -> Dictionary:
	var total := 0.0
	for p: Array in partes:
		total += float(p[1])
	total = maxf(total, 0.0001)
	var r := {"flex": 0.0, "dureza": 0.0, "resistencia": 0.0, "peso": 0.0, "condutividade": 0.0, "instabilidade": 0.0, "natureza": {}, "dom": ""}
	var cor := Color(0, 0, 0)
	for p: Array in partes:
		var m: Dictionary = p[0]
		var k := float(p[1]) / total
		for c: String in ["flex", "dureza", "resistencia", "peso", "condutividade", "instabilidade"]:
			r[c] += float(m[c]) * k
		somar_natureza(r.natureza, m.natureza, k)
		var mc := Color(m.cor)
		cor += Color(mc.r * k, mc.g * k, mc.b * k)
		if m.has("dom") and k >= 0.2:
			r.dom = m.dom
	r.cor = "#" + Color(cor.r, cor.g, cor.b).to_html(false)
	r.instabilidade += tensao(r.natureza)
	return r

## Escória: guarda parte do que o material era.
static func criar_escoria(mistura: Dictionary, vol: float, nome_origem: String) -> String:
	var guarda := 0.5 + Conquistas.bonus("escoria_guarda")
	var lado := clampf(pow(vol * 0.5, 0.36), 4.0, 16.0)
	var nat := {}
	for n: String in mistura.natureza:
		nat[n] = float(mistura.natureza[n]) * guarda
	var id := "escoria_%d" % Jogo.novo_uid()
	Jogo.d.escorias[id] = {
		"nome": "Escória de " + nome_origem, "curto": "Escória", "g": "f", "cor": "#" + Color(mistura.cor).lerp(Color("#4a443e"), 0.55).to_html(false), "tipo": "escoria",
		"forma": {"comp": lado * 1.5, "larg": lado, "esp": 3.0, "ponta": 0.1, "curva": 0.0}, "oco": 0.1,
		"flex": mistura.flex * 0.7, "dureza": mistura.dureza * (0.6 + guarda * 0.4), "resistencia": mistura.resistencia * (0.4 + guarda * 0.5),
		"peso": mistura.peso, "condutividade": mistura.condutividade * guarda, "instabilidade": mistura.instabilidade + 0.06,
		"calor": [0.38, 0.6], "valor": 4, "natureza": nat, "alquimia": {"volatil": 0.2}}
	Jogo.dar(id, 1, true)
	return id
