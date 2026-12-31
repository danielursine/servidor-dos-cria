class_name Lendas
## Espadas com nome próprio. O modelo vem de recursos/modelos (fora do Git); sem ele, a peça usa a lâmina
## forjada do tipo dela. Cada uma tem um efeito no acerto e outro no golpe pesado.

const TODAS := {
	"sangue": {"nome": "Sede de Ares", "tipo": "espada", "comp": 1.22, "punho": 0.13, "lado": 0.0, "dano": 27.0, "vel": 1.05, "nat": {"demoniaco": 0.7}, "luz": "#ff4a5e", "fundo": "#6a0a24",
		"texto": "Bebe do que fere: um gole de vida a cada poucos golpes. Quanto menos vida você tem, mais fundo ela corta."},
	"aurora": {"nome": "Dedos de Aurora", "tipo": "espada", "comp": 1.26, "punho": 0.13, "lado": 0.0, "dano": 22.0, "vel": 1.32, "nat": {"sagrado": 0.8}, "luz": "#fff0b8", "fundo": "#ffb08a",
		"texto": "Leve como a primeira luz. No terceiro acerto seguido ela amanhece: o clarão atordoa quem está perto."},
	"sol": {"nome": "Coroa de Hélio", "tipo": "espada", "comp": 1.28, "punho": 0.13, "lado": 0.0, "dano": 25.0, "vel": 1.05, "nat": {"fogo": 0.6, "sagrado": 0.4}, "luz": "#ffd23c", "fundo": "#ff7a1c",
		"texto": "Com o Sol no alto, queima quase o dobro. De noite vira só uma espada bonita."},
	"meteoro": {"nome": "Queda de Fáeton", "tipo": "espadao", "comp": 1.42, "punho": 0.13, "lado": 0.0, "dano": 33.0, "vel": 0.8, "nat": {"fogo": 0.4, "peso": 0.6}, "luz": "#ffb35a", "fundo": "#b03ad0",
		"texto": "O golpe pesado chama uma pedra do céu bem em cima do alvo."},
	"gelo": {"nome": "Inverno de Bóreas", "tipo": "espadao", "comp": 1.38, "punho": 0.14, "lado": 0.0, "dano": 29.0, "vel": 0.9, "nat": {"gelo": 1.0}, "luz": "#aef0ff", "fundo": "#3a8ae0",
		"texto": "Cada corte esfria. No terceiro o alvo congela inteiro, e a próxima pancada quebra."},
	"vazio": {"nome": "Boca do Caos", "tipo": "espada", "comp": 1.30, "punho": 0.12, "lado": 0.0, "dano": 24.0, "vel": 1.15, "nat": {"sono": 0.3, "eletrico": 0.4}, "luz": "#c08aff", "fundo": "#2a48d8",
		"texto": "O golpe pesado abre um buraco no ar que puxa todo mundo para a ponta da lâmina."},
	"lava": {"nome": "Veia de Hefesto", "tipo": "espadao", "comp": 1.36, "punho": 0.13, "lado": 0.0, "dano": 31.0, "vel": 0.88, "nat": {"fogo": 1.0}, "luz": "#ffb23a", "fundo": "#e0300a",
		"texto": "Nunca esfriou. O golpe pesado deixa uma poça de lava acesa no chão."},
	"nautilia": {"nome": "Nautília de Poseidon", "tipo": "espada", "comp": 1.24, "punho": 0.13, "lado": 0.0, "dano": 26.0, "vel": 1.1, "nat": {"gelo": 0.25, "vento": 0.4}, "luz": "#9adcf0", "fundo": "#1e6a96",
		"texto": "Tem maré dentro. O golpe pesado solta uma onda que corre pelo chão e leva o que achar."},
	"aranha": {"nome": "Senhor das Aranhas", "tipo": "espadao", "comp": 1.4, "punho": 0.13, "lado": 0.0, "dano": 32.0, "vel": 0.86, "nat": {"veneno": 0.9}, "luz": "#c8ff6a", "fundo": "#5a2a7a", "mat": "presa_aranha",
		"texto": "Pesada e venenosa. O golpe pesado estende uma teia no chão: quem está em cima não sai."},
	"floreio": {"nome": "Floreio", "tipo": "espada", "comp": 1.0, "punho": 0.0, "lado": 0.0, "dano": 21.0, "vel": 1.38, "nat": {"veneno": 0.55}, "luz": "#ffc4d2", "fundo": "#d0204a", "mat": "chipre",
		"texto": "Fina e venenosa. Quem cai por ela vira abelha do seu lado por uns segundos. O golpe pesado chama duas na hora."},
	"petala": {"nome": "Faca Pétala", "tipo": "adaga", "comp": 1.0, "punho": 0.0, "lado": 0.0, "dano": 8.0, "vel": 1.55, "nat": {"veneno": 0.3}, "luz": "#ff9ab8", "fundo": "#8a1432", "q": 4, "modo": "goblin", "mat": "minerio_mercurio",
		"texto": "Corta pouco e muitas vezes. O golpe pesado solta cinco pétalas que procuram o alvo sozinhas."},
	"goblin": {"nome": "Faca do Goblin", "tipo": "adaga", "comp": 1.0, "punho": 0.0, "lado": 0.0, "dano": 9.5, "vel": 1.45, "nat": {}, "luz": "#e4ffb0", "fundo": "#6a9a30", "q": 3, "modo": "goblin", "mat": "minerio_ferro",
		"texto": "Torta, leve e rápida demais para ser honesta. Cinco cortes seguidos; segurando, dá um bote que atravessa."},
}
static var _malhas := {}
static var _conta := {}              ## alvo -> acertos seguidos

static func criar(id: String) -> Dictionary:
	var l: Dictionary = TODAS[id]
	var ps := {}
	for pa: Dictionary in Dados.tipos[l.tipo].partes:
		var classe := str(pa.classe)
		var pt := FabricaItem.parte_crua(l.tipo, pa.id, str(l.get("mat", "minerio_mercurio")) if classe == "principal" else "minerio_ferro" if classe == "ligacao" else "couro_javali" if classe == "contato" else "cristal")
		pt.qualidade = int(l.get("q", 5)); pt.molde = FabricaItem.molde_ideal(l.tipo, pa.id)
		ps[pa.id] = pt
	var it := {"uid": Jogo.novo_uid(), "tipo": l.tipo, "partes": ps, "encantos": [], "maldito": false, "desgaste": 0.0, "lenda": id}
	if l.has("modo"): it.modo = l.modo
	FabricaItem.recalcular(it)
	return it

## Chamada no fim de FabricaItem.recalcular: nome, números e efeitos da lenda valem mais que os das partes.
static func vestir(it: Dictionary) -> void:
	var l: Dictionary = TODAS[it.lenda]
	it.nome = l.nome
	it.identidade = it.lenda
	it.cor = l.luz
	it.atributos.dano = l.dano; it.atributos.vel = l.vel
	it.atributos.revide = 0.0; it.atributos.desvio = 0.0
	it.efeitos = [{"id": "lenda", "nat": "", "forca": 1.0, "texto": l.texto}]
	for n: String in l.nat: it.efeitos.append({"id": "golpe", "nat": n, "forca": l.nat[n], "texto": "O golpe %s." % FabricaItem._verbo_golpe(n)})
	if it.lenda == "sangue": it.efeitos.append({"id": "vampiro", "nat": "", "forca": 1.0, "texto": "Parece que tem sede. E tem."})

## Modelo pronto com o punho na origem e a ponta para +Y; null quando a pasta de modelos não está aqui.
static func malha(id: String) -> ArrayMesh:
	if id == "goblin": return Goblin.faca()
	if id == "floreio": return ModeloRomantico.florete()
	if id == "petala": return ModeloRomantico.faca()
	if _malhas.has(id) and Modelos.tem("espada_%s.res" % id): return _malhas[id]
	var crua: Mesh = Modelos.pegar("espada_%s.res" % id)
	if crua == null: return null
	var l: Dictionary = TODAS[id]
	var st := SurfaceTool.new()
	# O punho fica a "punho" da altura; o eixo do cabo entra no meio da mão.
	var eixo := _eixo_do_cabo(crua, float(l.punho))
	st.append_from(crua, 0, Transform3D(Basis(Vector3.UP, float(l.lado)).scaled(Vector3.ONE * float(l.comp)), Vector3.ZERO) * Transform3D(Basis(), -Vector3(eixo.x, float(l.punho), eixo.z)))
	var luz: Resource = Modelos.pegar("espada_%s_luz.res" % id)
	var par := {"pintura": Modelos.pegar("espada_%s_tinta.res" % id), "ganho": 1.7 if id == "nautilia" else 1.0}
	if luz: par.acesa = luz; par.acende = 0.75
	var m := st.commit()
	m.surface_set_material(0, Modelos.tinta(par))
	_malhas[id] = m
	return m

static func _eixo_do_cabo(m: Mesh, y: float) -> Vector3:
	var s := Vector3.ZERO; var n := 0
	for v: Vector3 in m.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		if absf(v.y - y) < 0.05: s += v; n += 1
	return s / maxi(n, 1)

# ---------------------------------------------------------------- efeitos
static func _perto(de: Vector3, r: float) -> Array:
	return Jogo.get_tree().get_nodes_in_group("alvo").filter(func(a: Node) -> bool: return a.vivo() and a is Node3D and a.global_position.distance_to(de) < r + float(a.raio))

static func ao_acertar(j: Jogador, a: Dictionary, alvo: Node3D, _forte: bool) -> void:
	var k := alvo.get_instance_id()
	var antes: Array = _conta.get(a.lenda, [0, 0, 0])
	var agora := Time.get_ticks_msec()
	var n: int = int(antes[1]) + 1 if int(antes[0]) == k and agora - int(antes[2]) < 4000 else 1
	var l: Dictionary = TODAS[a.lenda]
	var meio := alvo.global_position + Vector3.UP * minf(float(alvo.altura) * 0.6, 1.2)
	match str(a.lenda):
		"floreio":
			if not alvo.vivo() and alvo is Mob: Abelha.chamar(meio, 3, true); Efeitos.estouro(meio, Color("#ffd23c"), 14, 3.0, 0.07, -1.0); Som.em("asa", meio, 2.0)
		"sangue":
			var falta := 1.0 - float(Jogo.d.vida) / Evolucao.vida_max()
			if falta > 0.4: _extra(j, alvo, float(l.dano) * 0.4 * falta, {})
		"aurora" when n >= 3:
			n = 0
			Efeitos.clarao(meio, Color(l.luz), 4.2, 0.4); Som.em("sino", meio, 1.2)
			for x: Node3D in _perto(alvo.global_position, 3.6): if x.get("estados") != null: x.estados.por("atordoar", 1.4)
		"sol":
			var s := maxf(0.0, Jogo.forca_do_sol())
			if s > 0.2: _extra(j, alvo, float(l.dano) * 0.55 * s, {"fogo": 0.4 * s}); Efeitos.estouro(meio, Color(l.luz), 8, 4.0, 0.08, -2.0)
		"gelo" when n >= 3 and alvo.get("estados") != null:
			n = 0
			alvo.estados.por("atordoar", 2.2); alvo.estados.por("congelar", 3.0, 1.5)
			Efeitos.estouro(meio, Color("#e4fbff"), 22, 4.5, 0.12, 4.0); Som.em("metal_frio", meio, 1.4)
			Efeitos.fala(alvo, "Congelou", float(alvo.altura) + 0.6, 1.2, Color(l.luz))
	_conta[a.lenda] = [k, n, agora]

static func _extra(j: Jogador, alvo: Node3D, dano: float, nat: Dictionary) -> void:
	if alvo.vivo(): alvo.levar_golpe({"dano": dano, "naturezas": nat, "origem": j.global_position, "autor": j, "empurra": 0.0, "cor": Color(TODAS[Jogo.equipado("arma").get("lenda", "sol")].luz)})

## No instante em que o golpe pesado sai.
static func ao_descer(j: Jogador, a: Dictionary) -> void:
	var l: Dictionary = TODAS[a.lenda]
	var frente := -j.global_basis.z
	var onde := j.global_position + frente * 2.4
	var perto := Combate.mais_perto(j.global_position, frente, 6.0, 60.0)
	if perto: onde = perto.global_position
	onde.y = Jogo.mundo.altura(onde.x, onde.z)
	match str(a.lenda):
		"meteoro": _meteoro(j, onde, l)
		"vazio":
			Efeitos.anel(onde + Vector3.UP * 0.5, 4.5, Color(l.luz), 0.5); Efeitos.clarao(onde + Vector3.UP, Color(l.fundo), 3.0, 0.5); Som.em("succao", onde, 0.5)
			for x: Node3D in _perto(onde, 5.5):
				var d := onde - x.global_position; d.y = 0.0
				if x is Mob: x._empurra = d * 5.2; x.estados.por("atordoar", 0.7)
		"floreio":
			Abelha.chamar(j.global_position + Vector3.UP * 1.4, 2, true); Som.em("asa", j.global_position, 2.0)
			Efeitos.estouro(j.global_position + Vector3.UP + frente, Color("#ff9ab8"), 16, 3.6, 0.10, 1.5)
		"petala":
			for i in 5:
				var v := frente.rotated(Vector3.UP, (i - 2) * 0.32); v.y = 0.18
				var q := Projetil.criar(ModeloRomantico.petala(), j.global_position + Vector3.UP * 1.2 + v * 0.8, v * 13.0)
				q.persegue = perto; q.curva = 5.0; q.vida = 1.5; q.raio = 0.25
				q.golpe = {"dano": float(l.dano) * 0.55, "naturezas": {"veneno": 0.25}, "origem": j.global_position, "autor": j, "empurra": 0.6, "cor": Color(l.luz)}
			Som.em("asa", j.global_position, 1.5)
		"aranha": Teia.estender(onde, 3.4, 4.5, j)
		"lava": Poca.criar(onde, 2.1, 5.0, float(l.dano) * 0.22, j)
		"nautilia":
			var p := Projetil.criar(Malha.guardada("onda_nautilia", func() -> Mesh:
				var m := Malha.new(); m.brasa()
				for i in 9:
					var u := lerpf(-1.2, 1.2, i / 8.0)
					m.em(Vector3(sin(u) * 1.1, 0.1, (1.0 - cos(u)) * 0.8), Vector3(-24, -rad_to_deg(u), 0)).prisma([[0.0, 0.20, 0.10, 0.03], [0.55 - absf(u) * 0.22, 0.14, 0.03, 0.01]], Color("#9adcf0") if i % 2 else Color("#5fb4dc"))
				return m.pronta()), j.global_position + Vector3.UP * 0.25 + frente, frente * 13.0)
			p.vida = 0.9; p.raio = 1.1
			p.golpe = {"dano": float(l.dano) * 0.8, "naturezas": l.nat, "origem": j.global_position, "autor": j, "empurra": 9.0, "pesado": true, "cor": Color(l.luz)}
			Som.tocar("respingo", 0.6)

static func _meteoro(j: Jogador, onde: Vector3, l: Dictionary) -> void:
	var p := Projetil.criar(Malha.guardada("meteoro", func() -> Mesh:
		var m := Malha.new(); m.varia = 0.1
		m.em(Vector3.ZERO).bola(0.42, 8, 6, Color("#4a2a3a"), 0.22, 3); m.brasa()
		m.em(Vector3(0, 0, 0.12)).bola(0.40, 7, 5, Color("#ff8a2a"), 0.25, 5)
		return m.pronta()), onde + Vector3(3.0, 13.0, 3.0), Vector3(-3.0, -13.0, -3.0).normalized() * 26.0)
	p.vida = 1.0; p.gira = 9.0; p.raio = 0.2
	p.golpe = {"dano": 1.0, "naturezas": {}, "origem": onde, "autor": j}
	p.ao_acertar = func(pos: Vector3, _a: Node) -> void:
		Explosao.no_chao(onde, 3.0, true, Jogo.equipado("arma"), {})
		for x: Node3D in _perto(onde, 3.0): x.levar_golpe({"dano": float(l.dano) * 1.3, "naturezas": {"fogo": 0.6}, "origem": onde, "autor": j, "empurra": 7.0, "ergue": 3.0, "pesado": true, "cor": Color(l.luz)})
		Jogo.principal.tremer(0.45); Som.em("explode", pos)
