class_name Retrato
extends Node
## Tira o sprite de cada peça do próprio modelo 3D dela: o que está na bolsa é o que saiu da bigorna.
## Um retrato por vez, guardado; enquanto não fica pronto, quem pediu usa o ícone do tipo.

const LADO := 48                    ## pontos do sprite; a tela mostra ampliado
static var versao := 0              ## muda a cada retrato pronto, para quem desenha saber que há novidade
static var _feitos := {}
static var _fila: Array = []
static var _eu: Retrato
var _sv: SubViewport
var _eixo: Node3D
var _mi: MeshInstance3D
var _cam: Camera3D
var _chave := 0
var _espera := 0

static func de(it: Dictionary) -> Texture2D:
	if it.is_empty(): return null
	var k := hash([it.tipo, it.get("origem", ""), it.get("cor", ""), it.get("partes", {}), it.get("lenda", "")])
	if _feitos.has(k): return _feitos[k]
	return _pedir(k, it)

## Bicho ou morador: o modelo de verdade, em pose, no mesmo quadro das peças.
static func de_vivo(d: Dictionary) -> Texture2D:
	var k := hash([d.get("bicho", ""), d.get("gente", "")])
	return _feitos[k] if _feitos.has(k) else _pedir(k, d)

static func _pedir(k: int, it: Dictionary) -> Texture2D:
	if DisplayServer.get_name() == "headless": return null
	_feitos[k] = null
	_fila.append([k, it])
	if not is_instance_valid(_eu):
		_eu = Retrato.new()
		(Engine.get_main_loop() as SceneTree).root.add_child.call_deferred(_eu)
	return null

static func ocupado() -> bool: return not _fila.is_empty() or (is_instance_valid(_eu) and _eu._chave != 0)

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	_sv = SubViewport.new()
	_sv.size = Vector2i.ONE * LADO * 4
	_sv.own_world_3d = true
	_sv.transparent_bg = true
	_sv.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_sv)
	_cam = Camera3D.new()
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_cam.position = Vector3(0, 0, 6)
	_sv.add_child(_cam)
	var l := DirectionalLight3D.new()
	l.rotation_degrees = Vector3(-42, -34, 0)
	l.light_energy = 1.0
	_sv.add_child(l)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0, 0, 0, 0)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color("#d8d4e4")
	we.environment.ambient_light_energy = 0.62
	_sv.add_child(we)
	_eixo = Node3D.new()
	_sv.add_child(_eixo)
	_mi = MeshInstance3D.new()
	_eixo.add_child(_mi)

func _process(_d: float) -> void:
	if _chave != 0:
		if Engine.get_frames_drawn() < _espera: return      # quadro desenhado, não só contado
		_feitos[_chave] = _acabar(_sv.get_texture().get_image())
		_chave = 0
		if is_instance_valid(_vivo): _vivo.queue_free()
		versao += 1
	if _fila.is_empty():
		_mi.mesh = null
		return
	var q: Array = _fila.pop_back()     # o que acabou de aparecer na tela vem antes do que já rolou para fora
	_chave = q[0]
	if not q[1].has("tipo"): _posar(q[1]); return
	_eixo.visible = true
	var m := ModeloArma.vitrine(q[1])
	var lado := cx_lado(q[1].tipo)      # cada peça mostra o rosto dela
	var cx := (Transform3D(Basis(Vector3.UP, lado), Vector3.ZERO) * m.get_aabb()).abs()
	var comprida := cx.size.y > cx.size.x * 1.5
	_mi.mesh = m
	_mi.rotation.y = lado
	_mi.position = -cx.get_center()
	_eixo.rotation_degrees = Vector3(0, 0, -45) if comprida else Vector3(12, -24, 0)
	var t := cx.size
	# Meia-largura da caixa já girada: enche o quadro sem cortar a ponta.
	_cam.size = ((t.x + t.y) * 0.7071 if comprida else maxf(t.x, t.y) * 1.08) * 1.06 + 0.01
	_sv.render_target_update_mode = SubViewport.UPDATE_ONCE
	_espera = Engine.get_frames_drawn() + 2

var _vivo: Node3D
func _posar(d: Dictionary) -> void:
	_eixo.visible = false
	var alto := 1.0; var meio := 0.5
	if d.has("gente"):
		var h := ModeloHumano.new()
		_vivo = h; _sv.add_child(h)
		h.montar(Dados.npcs.moradores[d.gente].visual)
		for i in 4: h.animar("parado", 0.0, 0.1)
		meio = h.j.cabeca.global_position.y + 0.02
	else:
		var b: Dictionary = Dados.mobs[d.bicho]
		if b.has("modelo"):
			var m: ModeloBicho = ModeloMorcego.new() if d.bicho == "morcego" else ModeloPronto.new() if ModeloPronto.serve(str(b.modelo)) else ModeloBicho.new()
			_vivo = m; _sv.add_child(m)
			m.montar(b)
			for i in 6: m.animar("voar" if d.bicho == "morcego" else "parado", 0.0, 0.06)
			alto = float(b.raio) * 2.6 if b.get("voa", false) else maxf(float(b.altura) * 1.25, float(b.raio) * 2.5)
			meio = float(b.raio) * 0.7 if b.get("voa", false) else float(b.altura) * 0.5
		else:
			var s := Serpente.new()
			_vivo = s; _sv.add_child(s)
			s.montar(d.bicho, Vector3.ZERO)
			s.process_mode = PROCESS_MODE_DISABLED
			for x: CabecaSerpente in s.cabecas:
				x.remove_from_group("alvo"); x.visible = x == s.cabecas[0]; x.position = Vector3.ZERO; x._cabeca.position = Vector3.ZERO
				for g in x._segs: g.visible = false
			alto = 2.9; meio = 0.2
	_vivo.rotation.y = PI + (0.5 if not d.has("gente") else 0.25)
	_vivo.position = Vector3(0, -meio, 0)
	_cam.size = alto * 1.12
	_sv.render_target_update_mode = SubViewport.UPDATE_ONCE
	_espera = Engine.get_frames_drawn() + 2

static func cx_lado(tipo: String) -> float: return {"arco": PI / 2, "escudo": PI, "peitoral": PI, "manto": PI, "elmo": PI - 0.5,  "sandalias": -PI * 0.38, "botas": -PI * 0.38}.get(tipo, 0.0)

## Reduz, endurece a beira, arredonda a cor com dithering e põe o contorno escuro.
static func _acabar(im: Image) -> Texture2D:
	if im == null or im.is_empty(): return null
	im.convert(Image.FORMAT_RGBA8)
	im.resize(LADO * 2, LADO * 2, Image.INTERPOLATE_BILINEAR)
	im.resize(LADO, LADO, Image.INTERPOLATE_BILINEAR)
	var d := im.get_data()
	var r := PackedByteArray()
	r.resize(d.size())
	const B := [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]
	for y in LADO:
		for x in LADO:
			var i := (y * LADO + x) * 4
			if d[i + 3] > 105:
				var k := 255.0 / d[i + 3]
				for c in 3: r[i + c] = clampi(roundi((d[i + c] * k * 1.12 + (B[(y % 4) * 4 + x % 4] - 7.5) * 1.1) / 17.0) * 17, 0, 255)
				r[i + 3] = 255
			else:
				for v: int in [i - 4 if x > 0 else -1, i + 4 if x < LADO - 1 else -1, i - LADO * 4 if y > 0 else -1, i + LADO * 4 if y < LADO - 1 else -1]:
					if v >= 0 and d[v + 3] > 105:
						r[i] = 14; r[i + 1] = 10; r[i + 2] = 12; r[i + 3] = 255
						break
	var s := Image.create_from_data(LADO, LADO, false, Image.FORMAT_RGBA8, r)
	s.resize(LADO * 3, LADO * 3, Image.INTERPOLATE_NEAREST)
	s.generate_mipmaps()
	return ImageTexture.create_from_image(s)
