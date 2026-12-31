class_name Brisa
## O efeito do back: por um tempo as cores vivem mais, o ar enche de brilho e o ouvido pega mais coisa.
## Só mexe no que se vê e se ouve. Não dá dano, defesa nem velocidade. A tela lê forca().

const DURA := 75.0
static var _fim := 0

static func acender(s := DURA) -> void: _fim = Time.get_ticks_msec() + int(s * 1000.0)
static func apagar() -> void: _fim = 0
static func resta() -> float: return maxf(0.0, (_fim - Time.get_ticks_msec()) / 1000.0)
static func forca() -> float: return smoothstep(0.0, 6.0, resta()) if _fim > 0 else 0.0
