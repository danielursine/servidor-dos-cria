class_name Sono
extends RefCounted
## Quem está longe ou fora da tela se mexe com menos quadros. Cada um guarda o tempo que pulou e o usa de
## uma vez, então anda o mesmo tanto; só a pose muda mais devagar, onde ninguém percebe.

const PERTO := 14.0            ## daqui para cá, sempre todo quadro
static var _vez := 0
static var ligado := true      ## os testes comparam com e sem

var _soma := 0.0
var _n := 0
var _passo := 1

func _init() -> void:
	_vez += 1
	_n = _vez                  ## cada um acorda num quadro diferente

## Tempo a usar agora, ou 0 se este quadro é de descanso. inteiro: em briga, nunca pula.
func acorda(quem: Node3D, dist: float, delta: float, inteiro := false) -> float:
	_soma += delta
	_n += 1
	if _n % _passo != 0 and not inteiro and dist > PERTO: return 0.0
	_passo = 1 if inteiro or not ligado or dist <= PERTO else 2 if dist < 26.0 else 3 if dist < 45.0 else 5
	if ligado and not inteiro and dist > 6.0 and not na_tela(quem): _passo = maxi(_passo, 6)
	var d := minf(_soma, 0.25)
	_soma = 0.0
	return d

static func na_tela(quem: Node3D) -> bool:
	var cam := quem.get_viewport().get_camera_3d()
	if cam == null: return true
	var p := cam.global_transform.affine_inverse() * (quem.global_position + Vector3.UP)
	# Cone folgado: quem está na beirada, ou projeta sombra para dentro, conta como visível.
	return p.z < 2.0 and Vector2(p.x, p.y).length() < -p.z * 1.75 + 6.0
