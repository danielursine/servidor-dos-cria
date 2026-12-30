class_name Bananarangue
extends Mob
## Macaco dono da árvore velha de Vênus. Mora nos galhos: joga banana que volta, ri, provoca e
## salta para outro galho. Espada e martelo não chegam lá: só o que voa (flecha, virote, faca, magia) fere.

enum B {ESPERAR, ARMAR, LANCAR, SALTAR, RIR, CAIR}

const ARENA := 34.0
const FURIA := 0.45           ## daqui para baixo joga mais e espera menos
const PROVOCA := ["Uh-uh! Errou!", "Sobe aqui, ferreirinho!", "Essa é minha!", "Banana na testa!", "Ha! Martelo não voa!"]

var galho := 0
var passo := B.ESPERAR
var centro := Vector3.ZERO
var _tb := 1.5
var _de := Vector3.ZERO
var _para := Vector3.ZERO
var _fora := 0              ## bananas no ar
var _saiu := 0
var _riu := 0
var _queda := 0.0
var _na_mao: MeshInstance3D

func empoleirar(arvore: Vector3, giro: float) -> void:
	centro = arvore
	rotation.y = giro
	galho = 3
	montar("bananarangue", _lugar(galho))
	_na_mao = MeshInstance3D.new()
	_na_mao.mesh = banana()
	_na_mao.material_override = Malha.material()
	add_child(_na_mao)
	add_to_group("empoleirado")
	add_to_group("chefe")
	_na_mao.visible = false

func placa() -> Dictionary:
	var j: Jogador = Jogo.jogador
	if estado == E.MORTO or not is_instance_valid(j) or j.global_position.distance_to(centro) > ARENA: return {}
	return {"nome": def.nome, "titulo": "Dono da árvore velha", "nivel": nivel, "fase": 2 if vida < float(def.vida) * FURIA else 1, "total": 2, "fases": [FURIA], "trechos": [[maxf(vida, 0.0), float(def.vida)]]}

func _lugar(i: int) -> Vector3: return centro + Venus.poleiro(i)

static func banana() -> Mesh:
	return Malha.guardada("banana_volta", func() -> Mesh:
		var m := Malha.new(); m.varia = 0.03
		for i in 9:
			var a := lerpf(-1.25, 1.25, i / 8.0); var g := 0.115 * (1.0 - 0.6 * pow(absf(i - 4.0) / 4.0, 1.6))
			m.em(Vector3(sin(a) * 0.50, cos(a) * 0.50 - 0.34, 0), Vector3(0, 0, -rad_to_deg(a) + 90)).cilindro(g, g * 0.97, 0.155, 6, Color("#6a4a20") if i in [0, 8] else Color("#ffd23c").darkened(0.06 * (i % 2)))
		return m.pronta())

func _physics_process(delta: float) -> void:
	var j: Jogador = Jogo.jogador
	if not is_instance_valid(j): return
	var dif := (j.global_position - global_position) * Vector3(1, 0, 1)
	visible = dif.length() < 80.0
	if not visible: return
	if _lampejo > 0.0:
		_lampejo -= delta * 6.0
		modelo.material.set_shader_parameter("lampejo", maxf(_lampejo, 0.0))
	_t -= delta; _tb -= delta
	_sacudir(delta)
	if estado == E.MORTO: _despencar(delta); return
	var dano := estados.passar(delta)
	if dano > 0.0: _ferir(dano)
	if estado == E.MORTO: return
	var briga: bool = dif.length() < ARENA and not j.morto
	if not briga: vida = minf(float(def.vida), vida + delta * 4.0)
	var anim := "parado"
	if passo != B.SALTAR and dif.length() > 0.5: rotation.y = lerp_angle(rotation.y, atan2(-dif.x, -dif.z), 1.0 - exp(-7.0 * delta))
	var furia := vida < float(def.vida) * FURIA
	match passo:
		B.ESPERAR:
			if _tb <= 0.0 and briga:
				passo = B.ARMAR; _tb = 0.62 if furia else 0.85; _saiu = 0
				Efeitos.fala(self, "!", altura + 0.5, 0.6, Color("#ff6a3a"))
			elif _tb <= -3.0: _rir(false)
		B.ARMAR:
			anim = "aviso"
			_na_mao.visible = true
			_na_mao.position = Vector3(-0.75, 2.35 + 0.1 * sin(_t * 20.0), -0.2)
			if _tb <= 0.0: passo = B.LANCAR; _tb = 0.0
		B.LANCAR:
			anim = "ataque"
			var quantas := 3 if furia else 1 + int(_riu % 2 == 1)
			if _saiu < quantas and _tb <= 0.0:
				_lancar(j, (_saiu - (quantas - 1) * 0.5) * 0.34)
				_saiu += 1; _tb = 0.30
			elif _saiu >= quantas and _fora <= 0 and _tb < -0.2:
				_riu += 1
				if _riu % 3 == 0: _rir(true)
				else: _saltar()
			elif _saiu >= quantas: anim = "parado"
		B.RIR:
			anim = "rir"
			if _tb <= 0.0: _saltar()
		B.SALTAR:
			var k := 1.0 - clampf(_tb / 0.85, 0.0, 1.0)
			anim = "salto" if k < 0.9 else "pousa"
			global_position = _de.lerp(_para, k) + Vector3.UP * sin(k * PI) * 2.2
			var d := (_para - _de) * Vector3(1, 0, 1)
			rotation.y = lerp_angle(rotation.y, atan2(-d.x, -d.z), 1.0 - exp(-12.0 * delta))
			if k >= 1.0:
				passo = B.ESPERAR; _tb = 0.5 if furia else 1.1
				Som.em("tronco_chao", global_position, 0.8)
				Efeitos.estouro(global_position, Color("#7fae48"), 12, 3.0, 0.16, 5.0)
				_vmolda -= 6.0
	if _lampejo > 0.35 and passo in [B.ESPERAR, B.RIR]: anim = "apanha"
	modelo.animar(anim, 0.0, delta)

## Voz de quem está lá em cima: letra maior, para ler do chão.
func _falar(t: String) -> void:
	for l: Node in get_children(): if l is Label3D: l.queue_free()
	Efeitos.fala(self, t, altura + 0.7, 1.9, Color("#ffe27a"))
	for l: Node in get_children(): if l is Label3D: (l as Label3D).pixel_size *= 2.6

func _rir(provoca: bool) -> void:
	passo = B.RIR; _tb = 1.5
	var tw := create_tween()
	for i in 5: tw.tween_callback(func() -> void: Som.em("dodo", global_position, [1.5, 1.35, 1.6, 1.3, 1.15][i])); tw.tween_interval(0.17)
	if provoca: _falar(PROVOCA.pick_random())

func _saltar() -> void:
	# Prefere galho do lado do jogador: quer plateia, e assim o tronco não o esconde.
	var i := posmod(galho + 1, 6)
	var para_j := (Jogo.jogador.global_position - centro) * Vector3(1, 0, 1)
	var bons: Array = range(6).filter(func(g: int) -> bool: return g != galho and (Venus.poleiro(g) * Vector3(1, 0, 1)).normalized().dot(para_j.normalized()) > -0.05)
	if not bons.is_empty(): i = bons.pick_random()
	galho = i
	_de = global_position; _para = _lugar(i)
	passo = B.SALTAR; _tb = 0.85
	Som.em("vento", global_position, 0.8)

func _lancar(j: Jogador, lado: float) -> void:
	_na_mao.visible = false
	var de := global_position + Vector3.UP * 2.1
	var alvo := j.global_position + Vector3.UP * 0.8 + j.velocity * Vector3(1, 0, 1) * 0.35
	var d := (alvo - de).rotated(Vector3.UP, lado)
	var v := 15.0
	var p := Projetil.criar(banana(), de + d.normalized() * 1.2, d.normalized() * v)
	(p.get_child(0) as MeshInstance3D).scale = Vector3.ONE * 1.3
	p.contra_jogador = true
	p.raio = 0.55
	p.gira = 20.0
	p.vida = d.length() / v + 0.35
	p.volta = self
	p.golpe = {"dano": float(def.dano), "naturezas": {}, "origem": de, "autor": self, "empurra": 4.5}
	_fora += 1
	p.tree_exited.connect(func() -> void: _fora = maxi(0, _fora - 1))
	Som.em("vento_forte", global_position, 1.2)

func aparado() -> void: pass

func levar_golpe(g: Dictionary) -> void:
	if not vivo(): return
	if not g.get("longe", false):
		# Pancada de perto não pega: ele acha graça.
		if passo != B.SALTAR: _rir(true)
		return
	var antes := vida
	var de: Vector3 = (global_position - g.origem) * Vector3(1, 0, 1)
	var dano := float(g.dano) * (1.0 + Conquistas.bonus("dano_contra_" + id))
	estados.aplicar_golpe(g.get("naturezas", {}), {"sono": 0.9, "eletrico": 0.6})
	estados.tirar("dormir"); estados.tirar("atordoar")
	_lampejo = 0.9
	_tomba = de.normalized() * 0.25
	_vmolda -= 5.0
	var meio := global_position + Vector3.UP * altura * 0.6
	Som.em("acerto", global_position)
	Efeitos.estouro(meio, Color("#8a5a34"), 10, 4.5, 0.10)
	Efeitos.golpe(meio, g)
	Efeitos.numero(global_position + Vector3.UP * (altura + 0.3), dano, g.get("critico", false), Color("#ff8a2a") if g.get("critico", false) else Color("#fff1cf"))
	_ferir(dano)
	# A cada terço da vida ele perde a graça e troca de galho na hora.
	var terco := float(def.vida) / 3.0
	if vivo() and int(antes / terco) != int(vida / terco) and passo != B.SALTAR:
		_falar("Ai! Assim não vale!")
		_saltar()

func _ferir(d: float) -> void:
	vida -= d
	if vida > 0.0 or estado == E.MORTO: return
	_mudar(E.MORTO, 6.0)
	remove_from_group("alvo")
	_na_mao.visible = false
	_queda = 0.0
	_falar("Uh... minha banana...")
	Som.em("dodo", global_position, 0.6)

## Escorrega do galho, bate no chão e só então deixa o que tinha.
func _despencar(delta: float) -> void:
	var chao: float = Jogo.mundo.altura(global_position.x, global_position.z)
	modelo.animar("morto", 0.0, delta)
	if global_position.y > chao + 0.02:
		_queda += 18.0 * delta
		var fora := (global_position - centro) * Vector3(1, 0, 1)
		global_position += fora.normalized() * 1.6 * delta
		global_position.y = maxf(chao, global_position.y - _queda * delta)
		if global_position.y <= chao + 0.02:
			_t = 3.2
			Jogo.principal.tremer(0.4)
			Som.em("tronco_chao", global_position, 0.6)
			Efeitos.estouro(global_position + Vector3.UP * 0.3, Color("#c8b48a"), 24, 5.5, 0.2, 6.0)
			_deixar()
		return
	if _t < 0.8: modelo.position.y -= delta * 1.6
	if _t <= 0.0: queue_free()

func _deixar() -> void:
	Queda.sortear(def.queda, global_position)
	Conquistas.contar(def.contador)
	Evolucao.praticar("lutador", 25.0)
	Caderno.anotar("bicho", id, "Bananarangue, o macaco da árvore velha. Lá em cima só chega o que voa. A banana dele volta para a mão, e a minha também pode voltar.")
	Jogo.d.marcas["bananarangue_dia"] = int(Jogo.d.dia)
	if not Jogo.d.marcas.has("bananarangue"):
		Jogo.d.marcas["bananarangue"] = true
		Jogo.avisar("Projeto liberado na mesa de madeira: Bumerangue", Color("#ffe27a"))
		if not Jogo.d.marcas.has("bau_bumerangue"):      # quem já tinha o do baú antigo não ganha outro
			Jogo.d.marcas["bau_bumerangue"] = true
			Jogo.dar_consumivel("bumerangue", 1); Jogo.d.na_mao = "bumerangue:1"
			Jogo.avisar("Você pegou: Bumerangue de Banana", Color("#ffd98a"))
		Som.tocar("conquista")
	morreu.emit()

## Volta três dias depois de cair.
static func de_volta() -> bool: return not Jogo.d.marcas.has("bananarangue_dia") or int(Jogo.d.dia) - int(Jogo.d.marcas.bananarangue_dia) >= 3
