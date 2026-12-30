class_name Serpente
extends Node3D
## Boss de Mercúrio: Anfisbena, a cobra de duas cabeças que mora no buraco do monte.
## VELOZ morde rápido; HIPNÓTICA cospe veneno e hipnotiza quem a encara.
## Fase 1: as duas se revezam. Fase 2 (uma cabeça abaixo da metade): atacam junto e a veloz
## mergulha e emerge sob o jogador. Fúria: quando uma morre, a outra enlouquece.

var def := {}
var centro := Vector3.ZERO
var cabecas: Array[CabecaSerpente] = []
var ativa := false
var _vez := 0
var _pausa := 1.5
var derrotada := false

func montar(bid: String, pos: Vector3) -> void:
	def = Dados.mobs[bid].duplicate(true)
	for q: String in ["veloz", "hipnotica"]:
		def[q].vida = roundf(float(def[q].vida) * 1.7)
		for k: String in def[q].partes: def[q].partes[k].vida = roundf(float(def[q].partes[k].vida) * 1.4)
	centro = pos
	position = pos
	add_to_group("chefe")
	for q: Array in [["veloz", Color("#dfe6ee"), Color("#8f9ba8"), 0.9], ["hipnotica", Color("#f58220"), Color("#c9d2dc"), -0.9]]:
		var c := CabecaSerpente.new()
		add_child(c)
		c.montar(self, q[0], def[q[0]], q[1], q[2], q[3])
		cabecas.append(c)

func _physics_process(delta: float) -> void:
	var j: Jogador = Jogo.jogador
	if derrotada or not is_instance_valid(j): return
	var d := j.global_position.distance_to(centro)
	visible = d < 90.0
	if not ativa:
		if d < float(def.raio_arena) and not j.morto:
			ativa = true
			Som.tocar("rugido")
			Jogo.principal.tremer(0.5)
			Jogo.avisar(def.nome, Color("#ff8a3a"))
			for c in cabecas: c.surgir()
		return
	if d > float(def.raio_arena) * 2.0 or j.morto:
		ativa = false
		for c in cabecas: c.recolher(true)
		return
	_pausa -= delta
	if _pausa > 0.0: return
	var vivas := cabecas.filter(func(c: CabecaSerpente) -> bool: return c.vivo())
	if vivas.is_empty(): return
	var livres := vivas.filter(func(c: CabecaSerpente) -> bool: return c.livre())
	if fase() == 1 and livres.size() < vivas.size(): return   # uma de cada vez
	if livres.is_empty(): return
	_vez += 1
	var c: CabecaSerpente = livres[_vez % livres.size()]
	c.atacar(j)
	_pausa = (1.5 if fase() == 1 else 0.9) if vivas.size() == 2 else 0.55

func placa() -> Dictionary:
	if not ativa or derrotada: return {}
	var n: PackedStringArray = str(def.nome).split(", ")
	return {"nome": n[0], "titulo": n[-1].left(1).to_upper() + n[-1].substr(1), "nivel": Nivel.PISO.mercurio + 3, "fase": fase(), "total": 3, "fases": [0.5], "trechos": cabecas.map(func(c: CabecaSerpente) -> Array: return [maxf(c.vida, 0.0), c.vida_max])}

func fase() -> int:
	for c in cabecas:
		if c.vida <= 0.0: return 3
	for c in cabecas:
		if c.vida < c.vida_max * 0.5: return 2
	return 1

func cabeca_morreu(qual: CabecaSerpente) -> void:
	for c in cabecas:
		if c != qual and c.vida > 0.0:
			c.enfurecer()
			Caderno.anotar("bicho", "serpente_furia", "Quando uma cabeça cala, a outra enlouquece: mais rápida, sem pausa.")
			return
	derrotada = true
	Jogo.d.bosses.append("serpente_dupla")
	if not Jogo.d.mundos_livres.has("venus"): Jogo.d.mundos_livres.append("venus")
	Conquistas.contar(def.contador)
	Jogo.ganhar_ouro(int(def.ouro))
	var j: Jogador = Jogo.jogador
	Queda.sortear(def.queda, j.global_position + (centro - j.global_position).normalized() * 3.0)
	Caderno.anotar("bicho", "serpente_dupla", "Anfisbena caiu. Do buraco veio algo que não é osso nem escama: uma essência que faz as cobras se olharem em paz.")
	Som.tocar("conquista", 0.7)
	Jogo.principal.tremer(0.8)
	Jogo.avisar("O monte silencia. Ao longe, um arco de pedra acorda.", Color("#ffd98a"))
	Jogo.d.reputacao = float(Jogo.d.reputacao) + 5.0
	Jogo.salvar()
