class_name BocaCaverna
extends PortaCasa
## O buraco da Anfisbena. Fechado enquanto ela vive; depois, é por ele que se desce à toca das aranhas.

static func abrir_em(n: Node3D) -> void:
	var b := BocaCaverna.new(); b.id = "toca_aranha"; b.def = {"nome": "Toca da Rainha", "tipo": "caverna"}
	n.add_child(b); b.add_to_group("boca_caverna")
	b.inter = Interagivel.criar(b, Vector3(0, 1.0, 0), b._rotulo, b.entrar, 5.6)

func livre() -> bool: return Jogo.d.bosses.has("serpente_dupla")
func fora(_longe := 1.7) -> Vector3:
	var p: Vector3 = Jogo.mundo.daqui(to_global(Vector3(0, 0, 5.4)))
	return Vector3(p.x, Jogo.mundo._altura(p.x, p.z), p.z)

func _rotulo() -> String:
	if is_instance_valid(Jogo.mundo.sala) or not livre(): return ""
	return "Descer à toca" if LuzDeMao.tem() else "Descer à toca (lá é um breu: leve uma luz)"

func trancada() -> bool: return false
func _erguer() -> void:
	if is_instance_valid(sala): return
	sala = Caverna.new(); sala.porta = self; sala.id = id; sala.def = def
	Jogo.terra.add_child(sala); sala.preparar()

func _process(delta: float) -> void:
	if livre(): super(delta)
