class_name CameraJogador
extends Node3D
## Câmera em terceira pessoa com desvio de parede, trava de mira, tremor
## e o zoom quase em primeira pessoa do relógio de bolso.

const ALTURA := 1.5
const DISTANCIA := 5.2
const CORPO_INTEIRO := 2.4     ## menos que isto corta o personagem: a câmera procura outro ângulo
const MASCARA := 1 | 8         ## 1 = tudo que é sólido; 8 = só para a câmera (telhado, copa)

var dono: Jogador
var guinada := 0.0
var inclina := -0.30
## O relógio aberto na frente do olho: menor e mais baixo, com o mundo livre em volta.
const NO_OLHO := Transform3D(Vector3(0.36, 0, 0), Vector3(0, 0.36, 0), Vector3(0, 0, 0.36), Vector3(0.006, -0.010, -0.205))
var no_relogio := false
var cam: Camera3D
var distancia_foto := 0.0     ## maior que zero: os cenários de teste escolhem a distância
var _dist := DISTANCIA
var _fina := SphereShape3D.new()
var _larga := SphereShape3D.new()
var _k := 0.0
var _tremor := 0.0
var _alto := 0.0               ## a lente sobe para quem briga lá de cima caber na tela
var _desv := Vector2.ZERO      ## desvio atual (inclinação, guinada) para fugir de paredes
var _fuga := Vector2.ZERO      ## desvio pretendido

func _ready() -> void:
	top_level = true
	guinada = dono.rotation.y
	_fina.radius = 0.24
	_larga.radius = 0.5
	cam = Camera3D.new()
	cam.top_level = true
	cam.fov = 62
	cam.near = 0.05
	cam.far = 260
	add_child(cam)
	cam.make_current()
	global_position = dono.global_position + Vector3.UP * ALTURA

## Quanto a esfera anda de `de` até `ate` antes de bater, em metros.
func _livre(forma: SphereShape3D, de: Vector3, ate: Vector3) -> float:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = forma
	q.transform = Transform3D(Basis.IDENTITY, de)
	q.motion = ate - de
	q.collision_mask = MASCARA
	q.exclude = [dono.get_rid()]
	return get_world_3d().direct_space_state.cast_motion(q)[0] * de.distance_to(ate)

## Distância segura agora. A sonda larga avisa cedo e aproxima com calma; a fina é o limite
## que nunca se atravessa.
func _medir(base: Basis, delta: float) -> void:
	var cabeca := dono.global_position + Vector3.UP * ALTURA
	# O pivô anda atrasado do jogador: se uma quina ficou no meio, encosta no jogador.
	var ate := _livre(_fina, cabeca, global_position)
	if ate < cabeca.distance_to(global_position) - 0.01: global_position = cabeca.move_toward(global_position, maxf(ate - 0.05, 0.0))
	var fim := global_position + base.z * DISTANCIA
	var fina := _livre(_fina, global_position, fim)
	var larga := maxf(_livre(_larga, global_position, fim), minf(fina, CORPO_INTEIRO))
	var quer := minf(fina, larga)
	_dist = lerpf(_dist, quer, 1.0 - exp(-(12.0 if quer < _dist else 3.2) * delta))
	_dist = clampf(_dist, 0.3, maxf(fina, 0.3))
	if distancia_foto > 0.0: _dist = distancia_foto

## Com parede colada atrás, em vez de grudar no rosto a câmera desliza para o lado ou para cima.
## Fica com o menor desvio que mostra o corpo inteiro e só muda de ideia quando ele deixa de servir.
func _procurar() -> void:
	if distancia_foto > 0.0:
		_fuga = Vector2.ZERO
		return
	if _cabe(Vector2.ZERO) >= CORPO_INTEIRO + (0.5 if _fuga != Vector2.ZERO else 0.0):
		_fuga = Vector2.ZERO
		return
	if _fuga != Vector2.ZERO and _cabe(_fuga) >= CORPO_INTEIRO - 0.2: return
	var lado := signf(_desv.y) if absf(_desv.y) > 0.05 else 1.0
	var melhor := Vector2.ZERO; var maior := _cabe(Vector2.ZERO)
	# Dentro de casa há parede por todo lado: girar sozinha desorienta. Ali só sobe e se aproxima.
	for g: float in ([0.0] if Jogo.mundo.sala else [0.0, 0.5, -0.5, 0.95, -0.95, 1.4, -1.4, 1.8, -1.8]):
		for i: float in ([0.0, 0.4, 0.65] if inclina < -0.4 else [0.0, -0.4, -0.7]):
			var c := Vector2(i, g * lado)
			var d := _cabe(c)
			if d >= CORPO_INTEIRO:
				_fuga = c
				return
			if d > maior + 0.3: maior = d; melhor = c
	_fuga = melhor

func _cabe(d: Vector2) -> float:
	var b := Basis.from_euler(Vector3(clampf(inclina + d.x, -1.25, 0.45), guinada + d.y, 0))
	return _livre(_fina, global_position, global_position + b.z * DISTANCIA)

## Quanto falta subir para a cabeça do bicho empoleirado aparecer, se ele está perto e na frente.
func _erguer() -> float:
	for a: Node in get_tree().get_nodes_in_group("empoleirado"):
		var d: Vector3 = a.global_position + Vector3.UP * (float(a.altura) + 0.7) - global_position
		var chato := Vector2(d.x, d.z).length()
		if not a.vivo() or chato > 30.0 or absf(angle_difference(atan2(-d.x, -d.z), rumo())) > 0.8: continue
		return clampf(atan2(d.y, chato + 4.0) + 0.04 - inclina - deg_to_rad(cam.fov * 0.5), 0.0, 0.42)
	return 0.0

## Para onde a câmera olha de fato, já com o desvio: é a "frente" do direcional.
func rumo() -> float: return guinada + _desv.y

func frente() -> Vector3:
	return Vector3.FORWARD.rotated(Vector3.UP, rumo())

func tremer(f: float) -> void:
	_tremor = maxf(_tremor, f * sqrt(Ajustes.tela("tremida")))     # o balanço cresce com o quadrado: a raiz deixa a barra justa

func _process(delta: float) -> void:
	if not dono.congelado:
		var g := Acoes.camera(delta)
		if is_instance_valid(dono.alvo_travado): dono.empurrar_mira(g.x, delta)
		if Jogo.opcoes.inverter_x: g.x = -g.x
		guinada -= g.x
		inclina = clampf(inclina - g.y * (-1.0 if Jogo.opcoes.inverter_y else 1.0), -1.25, 0.45)
	if is_instance_valid(dono.alvo_travado):
		var d := dono.alvo_travado.global_position - dono.global_position
		guinada = lerp_angle(guinada, atan2(-d.x, -d.z), 1.0 - exp(-6.0 * delta))
	global_position = global_position.lerp(dono.global_position + Vector3.UP * ALTURA, 1.0 - exp(-14.0 * delta))
	_procurar()
	_desv = _desv.lerp(_fuga, 1.0 - exp(-(6.0 if _fuga != Vector2.ZERO else 2.5) * delta))
	_alto = lerpf(_alto, _erguer(), 1.0 - exp(-3.0 * delta))
	var base := Basis.from_euler(Vector3(clampf(inclina + _desv.x + _alto, -1.25, 0.45), rumo(), 0))
	_medir(base, delta)
	var terceira := Transform3D(base, global_position + base.z * _dist)
	# Corda puxada: a câmera chega no ombro direito, para a flecha ter por onde sair.
	var ombro := smoothstep(0.0, 1.0, dono.mirando)
	if ombro > 0.0:
		var perto_z := minf(_dist, 2.7)
		terceira.origin = global_position + base.z * lerpf(_dist, perto_z, ombro) + base.x * 0.72 * ombro + Vector3.UP * 0.18 * ombro
	# Em canto apertado a lente abre, para o personagem continuar inteiro na tela.
	var lente := lerpf(78.0, 62.0, smoothstep(1.2, 3.6, _dist))
	# A lente nunca corta a lâmina da água: ou fica acima dela, ou, no mergulho, abaixo.
	var piso: float = Jogo.mundo.altura(terceira.origin.x, terceira.origin.z) + 0.3
	var agua: float = Jogo.mundo.nivel_agua(terceira.origin.x, terceira.origin.z)
	if dono.submerso() and piso < agua - 0.35: terceira.origin.y = minf(terceira.origin.y, agua - 0.30)
	elif agua > Agua.FORA: terceira.origin.y = maxf(terceira.origin.y, agua + 0.30)
	terceira.origin.y = maxf(terceira.origin.y, piso)
	# Ao soltar, a tampa fecha primeiro (menos de dois décimos) e só então a mão desce.
	_k = move_toward(_k, 1.0 if no_relogio or dono.relogio.aberta() > 0.2 else 0.0, delta * 3.4)
	var t := terceira
	if _k > 0.0:
		var k := smoothstep(0.0, 1.0, _k)
		var olho := dono.global_position + Vector3.UP * 1.72 - dono.global_basis.z * 0.12
		var perto := Transform3D(Basis.from_euler(Vector3(-0.10, dono.rotation.y, 0)), olho)
		t = terceira.interpolate_with(perto, k)
		cam.fov = lerpf(lente, 46.0, k)
		# O relógio pertence à tela: sempre inteiro, com o mundo aparecendo em volta. Fica em meia
		# escala e bem perto do olho para nunca entrar numa parede.
		var r := NO_OLHO.translated(Vector3(0, -(1.0 - k) * 0.16, 0))
		dono.relogio.global_transform = t * r
		dono.relogio.mostrar(_k, no_relogio, delta)
	dono.relogio.visible = _k > 0.35
	if _k <= 0.0: cam.fov = lerpf(lente, 50.0, ombro)
	dono.modelo.visible = _k < 0.55 and dono.vampiro.voando <= 0.0
	dono.modelo.j.cabeca.visible = _dist > 0.9
	if _tremor > 0.0:
		_tremor = maxf(0.0, _tremor - delta * 1.6)
		# Ondas somadas em vez de sorteio por quadro: balança como pancada, não chia. Fica dentro da folga da sonda.
		var ms := Time.get_ticks_msec() * 0.001
		t.origin += t.basis * Vector3(sin(ms * 51.0) + sin(ms * 83.0) * 0.5, sin(ms * 67.0) + sin(ms * 37.0) * 0.5, 0) * minf(_tremor * _tremor * 0.4, 0.11)
	cam.global_transform = t
	Jogo.ui.tela.molhar(t.origin.y < agua and _k < 0.5)
