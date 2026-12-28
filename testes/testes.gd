extends Node
## Testes das regras (sem tela). Rodar:
##   godot --headless res://testes/testes.tscn
## Partes que podem rodar ao mesmo tempo:  -- menos=gente   e   -- so=gente fatia=0/3 (1/3, 2/3)
## Sai com código 1 se algo falhar.

var falhas := 0
var total := 0

func ok(cond: bool, nome: String, extra: Variant = "") -> void:
	total += 1
	if not cond:
		falhas += 1
		print("  FALHOU: ", nome, "  ", extra)

func _ready() -> void:
	Jogo.rng.seed = 42
	for f: String in ["dados", "chifre", "forja_quebra", "forja_bot", "tempera", "escoria", "identidades", "martelo", "partes", "encanto", "magia", "alquimia", "loja", "pedidos", "contratos", "conquistas", "corpo", "gente", "save"]:
		if _arg("so") not in ["", f] or _arg("menos") == f: continue
		novo()
		print("- ", f)
		call("t_" + f)
	print("%d verificações, %d falhas" % [total, falhas])
	get_tree().quit(1 if falhas > 0 else 0)

func _arg(n: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(n + "="): return a.get_slice("=", 1)
	return ""

func novo() -> void:
	Jogo.d = Jogo.estado_novo()
	Jogo.slot = -1
	Jogo.d.hora = 12.0

func sessao(tipo: String, parte: String, mats: Array) -> SessaoForja:
	var s := SessaoForja.new(tipo, parte)
	s.colocados = mats
	s.medir()
	return s

## Enche a silhueta com N cópias do material, lado a lado.
func encher(tipo: String, parte: String, mat: String, n: int) -> SessaoForja:
	var s := SessaoForja.new(tipo, parte)
	var comp := float(s.def.comp)
	# Peça larga pede fileiras.
	var fil := maxi(1, int(s.ymax * 1.2 / float(Dados.material(mat).forma.larg)))
	for l in fil:
		for i in n: s.colocados.append({"mat": mat, "pos": Vector2((i + 0.5) / n * comp - comp * 0.5, (l - (fil - 1) * 0.5) * float(Dados.material(mat).forma.larg) * 0.9), "rot": 0.0})
	s.medir()
	return s

## Ferreiro competente: esquenta até o meio da faixa e bate onde sobra ou falta.
func forjar(s: SessaoForja, golpes := 14, liquido := "oleo") -> Dictionary:
	for g in golpes:
		var q := 0
		while s.estado_calor() < 0.55 and q < 2000:
			s.aquecer(0.02, true, true)
			q += 1
		var melhor := -1
		var pior := 0.0
		var y := 0.0
		for i in SessaoForja.N:
			if s.v[i] <= 0.0: continue
			var sobra: float = s.w[i] - s.alvo_w[i]
			if absf(sobra) - s.cansaco[i] * 0.15 * s.alvo_w[i] > pior:
				pior = absf(sobra) - s.cansaco[i] * 0.15 * s.alvo_w[i]
				melhor = i
				y = s.c[i] + (s.w[i] * 0.95 * signf(s.c[i] - s.alvo_c[i] + 0.001) if sobra > 0 else 0.0)
		if melhor < 0: break
		s.martelar(s.x_de(melhor), y, 0.7)
	if liquido != "": s.temperar(liquido)
	return s.concluir()

func t_dados() -> void:
	for id: String in Dados.materiais:
		var m: Dictionary = Dados.materiais[id]
		for n: String in m.natureza: ok(Dados.naturezas.has(n), "natureza de " + id, n)
		ok(float(m.calor[0]) < float(m.calor[1]), "faixa de calor " + id)
		ok(Materiais.poligono(m).size() > 4, "forma " + id)
	for g: Array in [["coleta", "queda"], ["mobs", "queda"]]:
		var t: Dictionary = Dados.get(g[0])
		for id: String in t:
			for q: Array in t[id][g[1]]: ok(Dados.materiais.has(q[0]), "queda de " + id, q[0])
	for id: String in Dados.npcs.moradores:
		for l: String in Dados.npcs.moradores[id].get("loja", []): ok(Dados.materiais.has(l), "loja de " + id, l)
	for id: String in Dados.upgrades:
		for l: String in Dados.upgrades[id].materiais: ok(Dados.materiais.has(l), "upgrade " + id, l)
	for id: String in Dados.mundos:
		if not Dados.mundos[id].implementado: continue
		for c: Dictionary in Dados.mundos[id].coleta: ok(Dados.coleta.has(c.id), "coleta em " + id, c.id)
		for c: Dictionary in Dados.mundos[id].mobs: ok(Dados.mobs.has(c.id), "mob em " + id, c.id)
		for r: Dictionary in Dados.mundos[id].runas:
			var p: PackedStringArray = r.runa.split("/")
			ok(Dados.magia[p[0]].has(p[1]), "runa em " + id, r.runa)
	for t: String in Dados.tipos:
		ok(Dados.tipos[t].partes[0].classe == "principal", "primeira parte é a principal: " + t)
		var mov: String = Dados.tipos[t].get("movimento", "")
		ok(mov == "" or Dados.movimentos.has(mov), "movimento " + t)
	ok(Dados.mobs.dodo.vida == 19 and Dados.mobs.javali.vida == 20, "vida de referência")

## A regra-exemplo do desenho: um chifre cobre a adaga e é um risquinho no peitoral.
func t_chifre() -> void:
	var a := sessao("adaga", "lamina", [{"mat": "chifre_demonio", "pos": Vector2.ZERO, "rot": 0.0}])
	ok(a.cobertura > 0.7, "chifre cobre a adaga", a.cobertura)
	var r := forjar(a, 10)
	ok(r.ok, "um chifre dá adaga", r.get("texto", ""))
	if r.ok:
		var it := FabricaItem.novo_item("adaga", {"lamina": r.parte})
		ok(FabricaItem.naturezas_golpe(it).has("fogo"), "adaga de chifre queima", it.nome)
		print("    ", it.nome, " | dano ", it.atributos.dano)
	var p := sessao("peitoral", "placas", [{"mat": "chifre_demonio", "pos": Vector2.ZERO, "rot": 0.0}])
	ok(p.cobertura < 0.12, "chifre é risquinho no peitoral", p.cobertura)
	var rp := forjar(p, 10)
	ok(not rp.ok and rp.causa == "falta", "peitoral de um chifre só falha por falta", rp)
	# Muitos chifres, em fileiras: armadura de espinhos.
	var muitos: Array = []
	for l in 9:
		for k in 3: muitos.append({"mat": "chifre_demonio", "pos": Vector2(-19 + k * 19, -20 + l * 5.0), "rot": 0.0})
	var m := sessao("peitoral", "placas", muitos)
	var rm := forjar(m, 12)
	ok(rm.ok, "muitos chifres dão armadura", [m.cobertura, rm.get("texto", "")])
	if rm.ok: print("    ", FabricaItem.novo_item("peitoral", {"placas": rm.parte}).nome)

func t_forja_quebra() -> void:
	var s := encher("espada", "lamina", "minerio_ferro", 4)
	for i in 30: s.martelar(0, 0, 1.0)   # frio, sempre no mesmo lugar
	ok(s.quebrou(), "martelar frio racha", s.trinca)
	var r := s.concluir()
	ok(not r.ok and r.causa == "frio", "causa explicada: frio", r)
	s = encher("espada", "lamina", "minerio_ferro", 4)
	for i in 3000: s.aquecer(0.02, true, true)
	ok(s.queima > 0.0 or s.temp > s.faixa.y, "passar do ponto queima", [s.temp, s.queima])
	s = encher("sandalias", "sola", "pena_dodo", 3)
	for i in 1500: s.aquecer(0.02, true, true)
	ok(s.quebrou() or s.queima > 0.9, "pena no fogo alto vira cinza", [s.trinca, s.queima])
	# Mesmo ponto demais, quente
	s = encher("espada", "lamina", "minerio_ferro", 4)
	for i in 40:
		while s.estado_calor() < 0.5: s.aquecer(0.02, true, true)
		s.martelar(0, 0, 1.0)
		if s.quebrou(): break
	ok(s.quebrou() and s.causa == "repetido", "bater demais no mesmo ponto parte", [s.trinca, s.causa])

func t_forja_bot() -> void:
	for q: Array in [["espada", "lamina", "minerio_ferro", 4], ["adaga", "lamina", "garra_dodo", 1], ["adaga", "lamina", "presa_javali", 2], ["sandalias", "sola", "pena_dodo", 3], ["martelo", "cabeca", "minerio_ferro", 2],
			["machado", "cabeca", "minerio_ferro", 2], ["lanca", "ponta", "minerio_ferro", 2], ["arco", "bracos", "madeira_prateada", 3], ["escudo", "placa", "couro_dodo", 2], ["peitoral", "placas", "couro_javali", 2], ["anel", "aro", "minerio_mercurio", 1], ["cajado", "nucleo", "cristal", 1], ["flecha", "ponta", "pedra", 1], ["besta", "bracos", "madeira_carvalho", 2]]:
		var notas := PackedStringArray()
		var bons := 0
		var antes := 0.0
		var depois := 0.0
		for k in 8:
			var s := encher(q[0], q[1], q[2], q[3])
			antes += s.forma() / 8.0
			var r := forjar(s, 12)
			depois += s.forma() / 8.0
			if r.ok: bons += 1; notas.append("%d" % r.parte.qualidade)
			else: notas.append("x:" + r.causa)
		print("    %-10s %-16s forma %.2f -> %.2f  qualidades %s" % [q[0], q[2], antes, depois, " ".join(notas)])
		ok(bons >= 7, "ferreiro atento consegue: %s de %s" % [q[0], q[2]], notas)
		ok(depois >= antes - 0.03, "martelar bem não piora a forma: " + q[0], [antes, depois])

func t_tempera() -> void:
	var s := encher("adaga", "lamina", "runa_geada", 4)
	while s.estado_calor() < 0.5: s.aquecer(0.02, true, true)
	var antes := s.trinca
	s.mistura.natureza = {"fogo": 0.8}
	var ev := s.temperar("neve")
	ok(s.trinca > antes and ev.efeito == "vapor", "fogo na neve estala em vapor", ev)
	s = encher("adaga", "lamina", "minerio_ferro", 2)
	while s.estado_calor() < 0.5: s.aquecer(0.02, true, true)
	s.temperar("sangue_serpente")
	ok(s.extra_nat.has("veneno"), "sangue deixa marca")

func t_escoria() -> void:
	var s := encher("adaga", "lamina", "chifre_demonio", 1)
	s.trinca = 1.5
	var r := s.concluir()
	ok(not r.ok and Jogo.qtd(r.escoria) == 1, "falha total vira escória")
	var m := Dados.material(r.escoria)
	ok(m.natureza.get("fogo", 0) > 0.1 and m.natureza.fogo < 0.75, "escória guarda parte do fogo", m.natureza)
	var r2 := forjar(encher("adaga", "guarda", r.escoria, 1), 6)
	ok(r2.ok, "escória pode ser refundida", r2)

func t_identidades() -> void:
	# Adagas Voadoras: qualquer cabo + garra de dodô + pena de dodô
	var lam: Dictionary = forjar(encher("adaga", "lamina", "garra_dodo", 1), 8).parte
	for cabo: String in ["madeira_carvalho", "fibra", "couro_dodo"]:
		var it := FabricaItem.novo_item("adaga", {"lamina": lam, "guarda": FabricaItem.parte_crua("adaga", "guarda", "pena_dodo"), "cabo": FabricaItem.parte_crua("adaga", "cabo", cabo)})
		ok(it.identidade == "adagas_voadoras" and FabricaItem.efeito(it, "arremesso") > 0, "Adagas Voadoras com cabo de " + cabo, it.nome)
	print("    ", FabricaItem.novo_item("adaga", {"lamina": lam, "guarda": FabricaItem.parte_crua("adaga", "guarda", "pena_dodo")}).nome)
	var sola: Dictionary = forjar(encher("sandalias", "sola", "pena_dodo", 3), 8)
	ok(sola.ok, "sola de pena sai", sola)
	var sa := FabricaItem.novo_item("sandalias", {"sola": sola.parte})
	ok(FabricaItem.efeito(sa, "voar") > 0 and sa.identidade == "sandalias_aladas", "Sandálias Aladas voam", [sa.nome, sa.efeitos])
	# Couro comum com asa de pena também voa (solução que ninguém tabelou)
	var sc: Dictionary = forjar(encher("sandalias", "sola", "couro_javali", 1), 6).parte
	ok(FabricaItem.efeito(FabricaItem.novo_item("sandalias", {"sola": sc}), "voar") == 0, "couro puro não voa")
	ok(FabricaItem.efeito(FabricaItem.novo_item("sandalias", {"sola": sc, "tiras": FabricaItem.parte_crua("sandalias", "tiras", "pena_dodo")}), "voar") > 0, "couro com tiras de pena voa")
	var nuc: Dictionary = forjar(encher("cajado", "nucleo", "essencia_hermes", 2), 5)
	ok(nuc.ok, "núcleo de essência sai", nuc)
	if nuc.ok:
		var ce := FabricaItem.novo_item("cajado", {"nucleo": nuc.parte, "haste": FabricaItem.parte_crua("cajado", "haste", "madeira_prateada")})
		ok(ce.identidade == "cetro_hermes" and FabricaItem.efeito(ce, "caduceu") > 0, "Cetro de Hermes", ce.nome)
	# Encaixe da essência crua num cajado comum também é o cetro
	var nc: Dictionary = forjar(encher("cajado", "nucleo", "cristal", 1), 4).parte
	var c2 := FabricaItem.novo_item("cajado", {"nucleo": nc, "foco": FabricaItem.parte_crua("cajado", "foco", "essencia_hermes")})
	ok(FabricaItem.efeito(c2, "caduceu") > 0, "essência crua no foco também desperta o cetro", c2.nome)

func t_martelo() -> void:
	var m := FabricaItem.inicial("martelo_hefesto", Dados.forja.inicial.martelo_hefesto)
	ok(m.atributos.dano == 13.0, "Martelo de Hefesto: 13 de dano", m.atributos.dano)
	ok(m.forja_chance == 0.10 and m.forja_estrelas == 2, "10% de duas estrelas")
	var sorte := 0
	for i in 3000:
		var s := encher("anel", "aro", "minerio_ferro", 1)
		if s.concluir(m).get("sorte", false): sorte += 1
	ok(absf(sorte / 3000.0 - 0.10) < 0.02, "a chance é mesmo 10%", sorte / 3000.0)

func t_partes() -> void:
	ok(FabricaItem.partes_liberadas() == 3, "começa com 3 partes")
	Jogo.d.upgrades.append("bancada")
	ok(FabricaItem.partes_liberadas() == 4, "bancada libera a quarta")
	var lam := FabricaItem.parte_crua("adaga", "lamina", "minerio_ferro")
	var g := func(parte: String) -> Dictionary: return FabricaItem.novo_item("adaga", {"lamina": lam, parte: FabricaItem.parte_crua("adaga", parte, "chifre_demonio")})
	ok(FabricaItem.efeito(g.call("guarda"), "revida", "fogo") > 0, "chifre na guarda revida fogo")
	ok(FabricaItem.efeito(g.call("pomo"), "acumula", "fogo") > 0, "chifre no pomo esquenta aos poucos")
	ok(FabricaItem.efeito(g.call("cabo"), "fere_dono", "fogo") > 0, "chifre no cabo queima a mão")
	var gelo := FabricaItem.novo_item("espada", {"lamina": FabricaItem.parte_crua("espada", "lamina", "runa_geada"), "pomo": FabricaItem.parte_crua("espada", "pomo", "chifre_demonio")})
	var fogo := FabricaItem.novo_item("espada", {"lamina": FabricaItem.parte_crua("espada", "lamina", "runa_brasa"), "pomo": FabricaItem.parte_crua("espada", "pomo", "chifre_demonio")})
	ok(gelo.tensao > fogo.tensao and gelo.instabilidade > fogo.instabilidade, "gelo com fogo gera tensão", [gelo.tensao, fogo.tensao])
	ok(FabricaItem.efeito(fogo, "golpe", "fogo") > 0.6, "afins amplificam", fogo.efeitos)
	var it := FabricaItem.novo_item("espada", {"lamina": FabricaItem.parte_crua("espada", "lamina", "minerio_ferro")})
	ok(not FabricaItem.quebrado(it), "inteira")
	FabricaItem.gastar(it, 9999)
	ok(FabricaItem.quebrado(it), "quebra com uso")
	FabricaItem.trocar_parte(it, FabricaItem.parte_crua("espada", "cabo", "madeira_carvalho"))
	it.desgaste = 100.0
	var velha := FabricaItem.trocar_parte(it, FabricaItem.parte_crua("espada", "cabo", "couro_dodo"))
	ok(velha.props.principal == "madeira_carvalho" and it.desgaste < 40, "trocar parte devolve a velha e renova")

func t_encanto() -> void:
	var lam := FabricaItem.parte_crua("espada", "lamina", "minerio_mercurio")
	lam.qualidade = 4
	var it := FabricaItem.novo_item("espada", {"lamina": lam})
	ok(int(it.slots) == 2, "obra-prima tem 2 encaixes", it.slots)
	Jogo.dar("runa_brasa", 8, true)
	Encantamento.encaixar(it, "runa_brasa")
	ok(it.encantos.size() == 1 and FabricaItem.efeito(it, "golpe", "fogo") > 0, "runa entra e queima", it.efeitos)
	var ruim := false
	for i in 7: ruim = ruim or Encantamento.encaixar(it, "runa_brasa").get("ruim", false)
	ok(ruim and it.maldito, "forçar amaldiçoa")

func t_magia() -> void:
	ok(not Magia.conhece("efeitos", "gelo"), "gelo não vem de graça")
	Magia.achar_metade("efeitos/gelo", "a")
	Magia.achar_metade("efeitos/gelo", "a")
	ok(not Magia.conhece("efeitos", "gelo"), "a mesma pedra não vale duas vezes")
	Magia.achar_metade("efeitos/gelo", "b")
	ok(Magia.conhece("efeitos", "gelo"), "duas metades formam a runa")
	var m := {"forma": "projetil", "efeitos": ["fogo"], "mods": []}
	var c0 := Magia.custo(m)
	for i in 60: Magia.praticar(m)
	ok(Magia.custo(m) < c0 and Magia.afinidade("gelo") < 0, "usar fogo barateia fogo e enfraquece gelo")
	ok(Magia.instabilidade({"forma": "area", "efeitos": ["fogo", "gelo"], "mods": ["explode"]}) > 0.2, "opostos são instáveis")
	for camada: String in ["formas", "efeitos", "modificadores"]:
		for id: String in Dados.magia[camada]:
			if not Dados.magia[camada][id].pronta: continue
			var chave := camada + "/" + id
			var fonte: bool = Dados.magia[camada][id].get("inicial", false) or chave in ["efeitos/veneno", "efeitos/luz", "formas/feixe"]
			var metades := 0
			for w: String in Dados.mundos:
				for r: Dictionary in Dados.mundos[w].get("runas", []):
					if r.runa == chave: metades += 1
			ok(fonte or metades >= 2, "existe como aprender " + chave, metades)

func t_alquimia() -> void:
	ok(Alquimia.analisar(["erva_verde", "erva_verde"]).resultado == "cura", "erva cura")
	ok(Alquimia.analisar(["flor_roxa", "flor_roxa"]).resultado == "mana", "flor dá mana")
	ok(Alquimia.analisar(["presa_cobrinha", "presa_cobrinha"]).resultado == "veneno", "presa envenena")
	ok(Alquimia.analisar(["cacto_acafrao", "cacto_acafrao"]).resultado == "tonico_calor", "açafrão aquece")
	ok(Alquimia.analisar(["resina", "resina"]).resultado == "oleo_ardente", "resina vira óleo")
	ok(Alquimia.analisar(["erva_verde", "presa_cobrinha"]).resultado in ["explosivo", "lodo"], "vida contra veneno dá errado", Alquimia.analisar(["erva_verde", "presa_cobrinha"]))
	ok(Alquimia.analisar(["erva_verde", "presa_cobrinha", "presa_cobrinha", "presa_cobrinha"]).resultado == "veneno", "errar a proporção vira veneno")
	ok(Alquimia.analisar(["neve", "neve"]).resultado == "tonico_frio", "neve")

func t_loja() -> void:
	var it := FabricaItem.novo_item("espada", {"lamina": FabricaItem.parte_crua("espada", "lamina", "minerio_ferro")})
	Jogo.d.itens.append(it)
	var v := FabricaItem.valor(it)
	ok(v > 5, "peça tem valor", v)
	var cl: Dictionary = Dados.pedidos.clientes[0]
	var conta := func(preco: int) -> int:
		var n := 0
		for i in 200: n += 1 if Loja.avaliar(cl, {"item": it.uid, "preco": preco}).compra else 0
		return n
	var barato: int = conta.call(int(v * 0.5))
	var caro: int = conta.call(int(v * 1.5))
	ok(barato > 190 and caro == 0, "barato vende, caro espanta", [barato, caro])
	it.defeitos = ["torta"]
	ok(not Loja.avaliar(Dados.pedidos.clientes[3], {"item": it.uid, "preco": 1}).compra, "viajante recusa defeito")
	ok(Loja.avaliar(cl, {"item": it.uid, "preco": 1}).compra, "camponês aceita defeito")
	var esc := Materiais.criar_escoria(Materiais.misturar([[Dados.material("minerio_ferro"), 1.0]]), 100, "Ferro")
	ok(Loja.avaliar(Dados.pedidos.clientes[2], {"material": esc, "preco": 5}).compra, "ferreiro compra escória")
	var e := {"item": it.uid, "preco": 20, "valor": v}
	Jogo.d.vitrine.append(e)
	var ouro: int = Jogo.d.ouro
	Loja.vender_exposto(e)
	ok(Jogo.d.ouro == ouro + 20 and Jogo.item(it.uid).is_empty() and Jogo.d.vitrine.is_empty(), "venda move ouro e peça")

func t_pedidos() -> void:
	Pedidos.garantir()
	ok(Jogo.d.pedidos.size() == 3, "mural começa com pedidos", Jogo.d.pedidos.size())
	var p := {"id": "quente", "quem": "x", "dias": 3, "aceito": true}
	Jogo.d.pedidos = [p]
	var frio := FabricaItem.novo_item("espada", {"lamina": FabricaItem.parte_crua("espada", "lamina", "minerio_ferro")})
	ok(Pedidos.motivo_recusa(p, frio) != "", "ferro comum não serve a quem quer calor")
	var q := FabricaItem.novo_item("espada", {"lamina": FabricaItem.parte_crua("espada", "lamina", "chifre_demonio")})
	Jogo.d.itens.append(q)
	ok(Pedidos.entregar(p, q) == "" and Jogo.d.ouro >= 60 and Jogo.d.reputacao == 2.0, "entrega paga e dá fama", [Jogo.d.ouro, Jogo.d.reputacao])
	Jogo.d.pedidos = [{"id": "foice", "quem": "x", "dias": 0, "aceito": true}]
	Pedidos.novo_dia()
	ok(not Jogo.d.pedidos.any(func(x: Dictionary) -> bool: return x.id == "foice" and x.aceito), "prazo vencido some")

func t_contratos() -> void:
	Jogo.d.ouro = 100
	ok(Contratos.contratar("mineiro") == "", "contrata")
	ok(Contratos.contratar("herborista") != "", "sem cama não cabe outro")
	Contratos.novo_dia()
	ok(Jogo.qtd("minerio_ferro") >= 0 and Jogo.d.ouro == 48, "salário sai todo dia", Jogo.d.ouro)
	Jogo.d.ouro = 0
	for i in 3: Contratos.novo_dia()
	ok(Jogo.d.contratados.is_empty(), "sem salário vai embora")

func t_conquistas() -> void:
	for i in 99: Conquistas.contar("mortes_dodo")
	ok(Conquistas.bonus("dano_contra_dodo") == 0.0, "99 dodôs ainda não")
	Conquistas.contar("mortes_dodo")
	ok(Conquistas.bonus("dano_contra_dodo") == 0.7, "100 dodôs: +70%")
	Conquistas.contar("dano_sofrido", 300)
	ok(Evolucao.reducao_dano() >= 0.15, "Pele de Couro protege de verdade")
	var a := Evolucao.nivel("forja")
	Evolucao.praticar("forja", 50)
	ok(Evolucao.nivel("forja") > a, "forjar melhora a mão")

## Corpo: simétrico, fora do chão em toda ação, pé de apoio parado e transições sem salto.
func t_corpo() -> void:
	var raiz := Node3D.new()
	add_child(raiz)
	var mart := FabricaItem.inicial("martelo_hefesto", Dados.forja.inicial.martelo_hefesto)
	for ap: Dictionary in [{"cabelo": 0, "faixa": "#223566", "roupa": "#4b423e", "pele": "#d8a47c", "cor_cabelo": "#111111"}, {"cabelo": 1, "roupa": "#4b423e", "pele": "#d8a47c", "cor_cabelo": "#111111"}]:
		var quem := "heroi" if ap.has("faixa") else "morador"
		var acoes := ["rolar", "aparar", "dano", "caido", "sentado"]
		acoes.append_array(Animador.ACOES.keys())
		for a: String in acoes:
			var b := ModeloHumano.new()
			raiz.add_child(b)
			b.montar(ap)
			for l: String in ["braco", "ante", "mao", "coxa", "canela", "pe"]:
				var d: Vector3 = b.j[l + "_d"].position; var e: Vector3 = b.j[l + "_e"].position
				if a == "rolar": ok(d.is_equal_approx(e * Vector3(-1, 1, 1)), "%s: %s simétrico" % [quem, l], [d, e])
			if a == "rolar":
				var mi := MeshInstance3D.new()
				mi.mesh = ModeloArma.malha(mart)
				b.mao_d.add_child(mi)
			b.animador.empunha = "martelo"
			var golpe := a in ["corte_d", "corte_e", "vertical", "estocada", "giro", "disparo"]
			for i in 30: b.animar("parado", 0.0, 1 / 60.0)
			var baixo := 9.0; var salto := 0.0; var ant: Vector3 = b.j.cabeca.global_position
			for i in 45:
				if i < 36: b.animar("golpe" if golpe else a, 0.0, 1 / 60.0, i / 35.0, a)
				else: b.animar("parado", 0.0, 1 / 60.0)
				if i % 3 == 0: baixo = minf(baixo, MedirCorpo.mais_baixo(b))
				salto = maxf(salto, ant.distance_to(b.j.cabeca.global_position))
				ant = b.j.cabeca.global_position
			ok(baixo > (-0.03 if quem == "heroi" else -0.06), "%s: %s não entra no chão" % [quem, a], baixo)
			ok(salto < (0.38 if a == "rolar" else 0.24), "%s: %s sem tranco" % [quem, a], salto)
			b.free()
		for v: float in [1.2, 1.7, 3.6, 6.6]:
			var b := ModeloHumano.new()
			raiz.add_child(b)
			b.montar(ap)
			var pior := _escorrega(b, v)
			ok(pior < 0.0015, "%s a %.1f m/s: pé de apoio não escorrega" % [quem, v], pior)
			b.free()
	raiz.free()

## Todos os moradores e três sorteios de cada tipo de freguês: peso, corpo inteiro, ofício e passada.
func t_gente() -> void:
	var raiz := Node3D.new()
	add_child(raiz)
	var lista: Array = []
	for id: String in Dados.npcs.moradores: lista.append([Dados.npcs.moradores[id].nome, Dados.npcs.moradores[id].visual, str(Dados.npcs.moradores[id].get("oficio", ""))])
	for t: Dictionary in Dados.pedidos.clientes:
		for s in 3: lista.append(["%s %d" % [t.nome, s], Cliente.visual_de(t, s * 7919 + 13), "conversar"])
	var fatia := _arg("fatia").split("/")
	for n in lista.size():
		if fatia.size() == 2 and n % int(fatia[1]) != int(fatia[0]): continue
		var q: Array = lista[n]
		var b := ModeloHumano.new()
		raiz.add_child(b)
		b.montar(q[1])
		Npc.preparar(b, q[1])
		var ms: Array = b.find_children("*", "MeshInstance3D", true, false)
		var perto: int = ms[0].mesh.surface_get_array_index_len(0) / 3; var longe: int = ms[1].mesh.surface_get_array_index_len(0) / 3
		ok(perto < 7000 and longe < 2600 and longe < perto * 0.52, "%s: peso perto e longe" % q[0], [perto, longe])
		var sao := true
		for p: Vector3 in ms[0].mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]: sao = sao and p.is_finite() and p.length() < 3.0
		ok(sao, "%s: malha sã" % q[0])
		var alt: float = float(q[1].get("altura", 1.75))
		var topo: float = b.j.cabeca.global_position.y + 0.28 * b.j.cabeca.scale.y
		ok(absf(topo - alt) < 0.14, "%s: altura pedida" % q[0], [topo, alt])
		for a: String in ("parado conversar " + q[2]).split(" ", false):
			var baixo := 9.0; var salto := 0.0
			b.animador.tempo = 0.0      # começo fixo: o pior instante do ciclo sempre entra na conta
			for i in 60: b.animar(a, 0.0, 1 / 60.0)
			var ant: Vector3 = b.j.cabeca.global_position
			for i in 120:
				b.animar(a, 0.0, 1 / 60.0)
				baixo = minf(baixo, MedirCorpo.mais_baixo(b, ms[0]))   # todo quadro: a ponta da ferramenta passa depressa
				salto = maxf(salto, ant.distance_to(b.j.cabeca.global_position)); ant = b.j.cabeca.global_position
			ok(baixo > -0.05, "%s: %s não entra no chão" % [q[0], a], baixo)
			ok(salto < 0.09, "%s: %s sem tranco" % [q[0], a], salto)
		ok(_escorrega(b, 1.5) < 0.0015, "%s: anda sem deslizar" % q[0])
		b.free()
	raiz.free()

## Quanto o pé de apoio anda no chão, no pior quadro, em metros.
func _escorrega(b: ModeloHumano, v: float) -> float:
	var pior := 0.0; var ult := [Vector3.INF, Vector3.INF]
	for i in 200:
		b.position.z -= v / 60.0
		b.animar("andar", v, 1 / 60.0)
		if i < 80: continue
		for k in 2:
			var o := Animador.PD if k == 0 else Animador.PE
			var q: Vector3 = b.j["pe_d" if k == 0 else "pe_e"].global_transform * Vector3(0, -float(b.animador.med.altura), -float(b.animador.med.ponta) * 0.86)
			if b.animador._contato[k] > 0.5 and b.animador._pose[o + 3] > 0.0:
				if ult[k] != Vector3.INF: pior = maxf(pior, Vector2(q.x - ult[k].x, q.z - ult[k].z).length())
				ult[k] = q
			else: ult[k] = Vector3.INF
	return pior

func t_save() -> void:
	Jogo.nova_partida(2, "Teste", {"cabelo": 2})
	Jogo.dar("garra_dodo", 3, true)
	var it := FabricaItem.novo_item("adaga", {"lamina": FabricaItem.parte_crua("adaga", "lamina", "garra_dodo")})
	Jogo.d.itens.append(it)
	Jogo.d.upgrades.append("fornalha")
	Jogo.d.contratados["mineiro"] = {"dias": 2, "humor": 0.5, "devendo": 0}
	Jogo.d.bosses.append("serpente_dupla")
	Jogo.d.pos = Vector3(1, 2, 3)
	ok(Jogo.salvar(), "salva")
	var antes := var_to_str(Jogo.d)
	Jogo.d = Jogo.estado_novo()
	ok(Jogo.carregar(2), "carrega")
	ok(var_to_str(Jogo.d) == antes, "ida e volta idêntica")
	ok(SaveSistema.mais_recente() >= 0, "acha o mais recente")
	SaveSistema.apagar(2)
	ok(not SaveSistema.existe(2), "apaga")
	Jogo.slot = -1
