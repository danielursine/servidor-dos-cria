class_name Aranha
extends Mob
## Aranha da toca: espera pendurada no teto, cospe teia de longe e morde com veneno de perto.

var pendurada := 0.0          ## altura em que espera; 0 = no chão
var _cospe := false
var _tc := 2.0

func pendurar(alto: float) -> void:
	pendurada = alto; position.y = casa.y + alto

func _mudar(e: E, t: float) -> void:
	if e == E.ATACAR and _cospe:
		_cospe = false; _tc = randf_range(4.0, 6.5); _soltar_teia()
		super(E.RECUPERAR, 0.8); return
	if e != E.AVISO: _cospe = false
	super(e, t)

func _soltar_teia() -> void:
	var j: Jogador = Jogo.jogador
	Teia.cuspir(self, j.global_position + Vector3.UP * 0.8 + j.velocity * Vector3(1, 0, 1) * 0.25, 13.0, 1.0, 0.9)

func _physics_process(delta: float) -> void:
	var j: Jogador = Jogo.jogador
	if not is_instance_valid(j): return
	if pendurada > 0.0:
		var perto := (j.global_position - global_position) * Vector3(1, 0, 1)
		visible = perto.length() < 40.0
		if perto.length() > 6.0 and _lampejo <= 0.0:
			modelo.rotation.z = PI; modelo.animar("parado", 0.0, delta); return
		modelo.rotation.z = 0.0
		_alto = pendurada; _valto = 0.0; pendurada = 0.0; _molda = 0.1
		Som.em("silvo", global_position); _acordar_bravo(12.0); _tc = 1.6
	super(delta)
	if estado != E.PERSEGUIR or not vivo(): return
	_tc -= delta
	var d := (j.global_position - global_position) * Vector3(1, 0, 1)
	if _tc <= 0.0 and d.length() > 4.0 and d.length() < 12.0 and not j.estados.tem("teia"):
		_mudar(E.AVISO, 0.7); _cospe = true
		Som.em("silvo", global_position, 1.4); Efeitos.fala(self, "!", altura + 0.7, 0.6, Color("#efeaff"))
