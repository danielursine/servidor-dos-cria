class_name CogumeloVivo
extends Mob
## Corre até perto, enche o chapéu e estoura em fumaça. A fumaça só confunde, e por pouco tempo: quem vê ele
## inchar e sai de perto não sente nada. Depois do estouro fica murcho uns segundos, na mão de quem quiser bater.

const RAIO := 2.5
const DURA := 2.6

func _novo_modelo() -> ModeloBicho: return ModeloCC0.new() if Modelos.tem("cogumelo_0.res") else ModeloCogumelo.new()

func _mudar(e: E, t: float) -> void:
	super(e, t)
	if e == E.ATACAR: _acertou = true; _estourar()       # o corpo não bate: quem age é a fumaça

func _estourar() -> void:
	var p := global_position
	Som.em("cogumelo_estoura", p); Som.em("fumaca", p)
	Efeitos.estouro(p + Vector3.UP * 0.7, Color(def.cores[0]).lightened(0.3), 16, 3.6, 0.09, 1.5); Efeitos.anel(p + Vector3.UP * 0.15, RAIO, Color("#b08aff"), 0.35)
	Nuvem.criar(p, RAIO, DURA, Color("#9a6aff"), {"cogumelo": 1.0})
	Caderno.anotar("bicho", "cogumelo_vivo_fumaca", "Cogumelo com pernas incha antes de estourar. A fumaça troca frente por trás, cor por cor e som por som, por uns três segundos. Rolar para fora resolve.")

func _ferir(d: float) -> void:
	var antes := vivo()
	super(d)
	if antes and not vivo(): Som.em("cogumelo_estoura", global_position, 1.3); Nuvem.criar(global_position, RAIO * 0.6, 1.2, Color("#9a6aff"), {})
