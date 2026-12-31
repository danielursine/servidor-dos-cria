class_name PortaCasa
extends Node3D
## Porta de uma casa que se visita. Fica no mundo; a sala só é erguida quando o jogador chega perto
## (uma etapa por quadro) e sai da memória quando ele se afasta. Só uma sala existe por vez perto dele.

const ERGUE := 15.0
const LARGA := 28.0
## Onde fica a porta em cada planta: tipo -> [x, z da parede da frente] por modelo.
const PORTAS := {"casa": [[-0.2, 2.4], [-1.1, 2.3], [0.55, 2.1]], "casa_prata": [[-1.55, 2.4], [0.0, 2.4], [0.0, 2.8]]}

var id := ""
var def := {}
var sala: Sala
var inter: Interagivel
var _t := 0.0

static func por(n: Node3D, e: Dictionary) -> void:
	var p := PortaCasa.new(); p.id = e.sala; p.def = Dados.casas[e.sala]
	var o: Array = PORTAS[e.tipo][int(e.get("modelo", 0))]
	p.position = Vector3(o[0], 0.0, o[1])
	n.add_child(p)
	p.add_to_group("porta_casa")
	if p.def.tipo == "taverna": p.add_to_group("porta_taverna")
	p.inter = Interagivel.criar(p, Vector3(0, 1.0, 0.25), p._rotulo, p.entrar, 1.9)

static func de(qual: String) -> PortaCasa:
	for p: PortaCasa in Jogo.get_tree().get_nodes_in_group("porta_casa"): if p.id == qual: return p
	return null

## Ponto da rua diante da porta, na conta do mundo.
func fora(longe := 1.7) -> Vector3:
	var p: Vector3 = Jogo.mundo.daqui(to_global(Vector3(0, 0, longe)))
	return Vector3(p.x, Jogo.mundo._altura(p.x, p.z), p.z)

func trancada() -> bool: return def.tipo == "casa" and Gente.relacao(def.dono) <= -60.0

func _rotulo() -> String:
	if is_instance_valid(Jogo.mundo.sala): return ""
	return "Trancada: %s não quer você aqui" % Dados.npcs.moradores[def.dono].nome if trancada() else "Entrar: " + str(def.nome)

func _erguer() -> void:
	if is_instance_valid(sala): return
	sala = Sala.new(); sala.porta = self; sala.id = id; sala.def = def
	Jogo.terra.add_child(sala)
	sala.preparar()

func _process(delta: float) -> void:
	if is_instance_valid(sala) and sala.falta(): sala.adiantar(); return
	_t -= delta
	if _t > 0.0 or not is_instance_valid(Jogo.jogador) or not is_instance_valid(Jogo.mundo) or is_instance_valid(Jogo.mundo.sala): return
	_t = 0.4
	var d := global_position.distance_to(Jogo.jogador.global_position)
	if d < ERGUE: _erguer()
	elif d > LARGA and is_instance_valid(sala): sala.queue_free(); sala = null

func entrar() -> void:
	if trancada(): Som.tocar("nao"); return
	_erguer()
	Som.tocar("porta")
	Jogo.principal.passar_porta(func() -> void:
		while sala.falta(): sala.adiantar()       # só pesa se o aparelho não deu conta na chegada
		sala.abrir())

func _exit_tree() -> void:
	if is_instance_valid(sala) and not sala.aberta: sala.queue_free()
