class_name Goblin
extends Mob

## Faca de osso e ferro velho: lâmina larga, dente quebrado e cabo de pano.
static func faca() -> ArrayMesh:
	var m := Malha.new(); m.varia = 0.03
	m.em(Vector3.ZERO).prisma([[-0.065, 0.012, 0.011, 0.004], [0.045, 0.014, 0.012, 0.004]], Color("#5a3a2a"))
	for i in 4: m.em(Vector3(0, -0.045 + i * 0.026, 0), Vector3(0, 0, 14 if i % 2 else -14)).prisma([[-0.008, 0.017, 0.015, 0.005], [0.008, 0.017, 0.015, 0.005]], Color("#a8402c") if i % 2 else Color("#7a2c20"))
	m.em(Vector3(0, 0.052, 0)).caixa(Vector3(0.075, 0.016, 0.026), Color("#6a6e78"))
	m.em(Vector3(0, 0.058, 0)).perfil([0.020, 0.024, 0.028, 0.030, 0.026, 0.016, 0.002], [0.0, 0.0, 0.002, 0.006, 0.012, 0.020, 0.030], 0.24, 0.012, Color("#aab2bf"), true)
	m.em(Vector3(0, -0.072, 0)).bola(0.018, 6, 4, Color("#e8dcc0"))
	return m.pronta()
