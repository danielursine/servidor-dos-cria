class_name MaoDoRelogio
extends Node3D
## Mão esquerda que segura o relógio de bolso: palma atrás da caixa, quatro dedos dobrando sobre o aro e o polegar
## preso na frente. Os dedos têm osso e mexem junto com a tampa.
## Modelo: mão do corpo do MakeHuman (CC0), preparada por ferramentas/preparar_mao.py.

const DEDOS := ["indicador", "medio", "anelar", "minimo"]
const LIVRE := 0.3      ## parte do caminho em que só os dedos mexem; a tampa espera
# POSE: resolvida por ferramentas/pose_da_mao.py (ponta do dedo no aro, sem atravessar a caixa).
## Dobra das juntas [1, 2, 3] e abertura para o lado, em graus; do polegar, o giro das juntas 0, 1 e 3.
const FECHADA := {"indicador": [27.3, 28.2, 57.0, 12.3], "medio": [16.3, 51.8, 55.9, 12.1], "anelar": [19.2, 42.2, 57.3, 11.2], "minimo": [45.4, 6.9, 33.3, 11.1], "polegar": [Vector3(27.7, -33.2, -19.9), Vector3(-51.3, 0.0, 0.0), Vector3(-54.8, 0.0, 0.0)]}
const SOLTA := {"indicador": [23.4, 26.6, 54.9, 12.2], "medio": [14.5, 46.4, 58.0, 12.1], "anelar": [16.7, 38.8, 56.5, 11.4], "minimo": [41.1, 5.1, 29.6, 11.5], "polegar": [Vector3(30.3, -37.1, -26.7), Vector3(-50.8, 0.0, 0.0), Vector3(-54.4, 0.0, 0.0)]}
const ABERTA := {"indicador": [21.1, 37.5, 58.0, 12.3], "medio": [12.4, 57.3, 58.0, 12.1], "anelar": [13.8, 49.5, 58.0, 11.2], "minimo": [39.1, 13.3, 44.1, 11.2], "polegar": [Vector3(23.6, -39.0, -32.4), Vector3(-52.2, 0.0, 0.0), Vector3(-55.1, 0.0, 0.0)]}
const TAM := 2.0
const GIRO := -40.0
const ONDE := Vector3(-0.0370, -0.0316, -0.0735)
# FIM DA POSE

var bracadeira: Mesh      ## a malha, em zonas de cor; quem carrega o relógio entrega
var _veste := hash({})
var _peca: MeshInstance3D
var _osso: Skeleton3D
var _solta := {}
var _k := -1.0

func _ready() -> void:
	transform = Transform3D(Basis(Vector3.BACK, deg_to_rad(GIRO)).scaled(Vector3.ONE * TAM), ONDE)
	var cena: Node3D = load("res://recursos/personagem/mao_relogio.glb").instantiate()
	add_child(cena)
	_osso = cena.find_children("*", "Skeleton3D", true, false)[0]
	var pele := Color(Jogo.d.aparencia.get("pele", "#d8a47c"))
	for m: MeshInstance3D in cena.find_children("*", "MeshInstance3D", true, false):
		m.material_override = RelogioDeBolso.material({"pele": 1.0, "tom": pele, "pintura": load("res://recursos/personagem/mao_pintura.png")})
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in _osso.get_bone_count(): _solta[_osso.get_bone_name(i)] = [i, _osso.get_bone_rest(i).basis.get_rotation_quaternion()]
	por_pose(0.0)

## O antebraço é nu, como a regata pede. Só o peitoral de ferro traz braçadeira no corpo do aprendiz, e só com ele vestido
## ela aparece aqui, com o aço, a beira e o couro daquela peça. Peitoral de couro, pele e manto deixam o braço nu.
func vestir(peito: Dictionary) -> void:
	var ferro := not peito.is_empty() and Equipo.familia(peito) == "metal"
	var cor := Equipo.cores(peito, "metal") if ferro else {}
	var chave := hash(cor)
	if chave == _veste or bracadeira == null: return
	_veste = chave
	if is_instance_valid(_peca): _peca.queue_free(); _peca = null
	if not ferro: return
	var a := bracadeira.surface_get_arrays(0); var c: PackedColorArray = a[Mesh.ARRAY_COLOR]
	for i in c.size():
		var q: Color = cor[Equipo.LATAO if c[i].r > 0.5 and c[i].g > 0.5 else Equipo.METAL if c[i].r > 0.5 else Equipo.BORDA if c[i].g > 0.5 else Equipo.COURO][0]
		c[i] = Color(q, c[i].a)
	a[Mesh.ARRAY_COLOR] = c
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	_peca = MeshInstance3D.new(); _peca.mesh = m; _peca.material_override = RelogioDeBolso.material()
	_peca.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(_peca)

func vestida() -> bool: return is_instance_valid(_peca)

## 0 = tampa fechada, 1 = aberta. No caminho os dedos soltam o aro, a tampa passa, e eles voltam a segurar.
func por_pose(k: float) -> void:
	if is_equal_approx(k, _k): return
	_k = k
	var indo := k < 0.5
	var de: Dictionary = FECHADA if indo else SOLTA; var ate: Dictionary = SOLTA if indo else ABERTA
	var e := smoothstep(0.0, LIVRE, k) if indo else smoothstep(1.0 - LIVRE, 1.0, k)      # entre um e outro, solta
	for d: String in DEDOS:
		var a: Array = de[d]; var b: Array = ate[d]
		for i in 3:
			_vira(d + "_%d" % (i + 1), Vector3(-lerpf(a[i], b[i], e), lerpf(a[3], b[3], e) if i == 0 else 0.0, 0))
	for i in 3: _vira("polegar_%d" % [0, 1, 3][i], (de.polegar[i] as Vector3).lerp(ate.polegar[i], e))

func _vira(nome: String, g: Vector3) -> void:
	var q: Array = _solta[nome]
	_osso.set_bone_pose_rotation(q[0], (q[1] as Quaternion) * Quaternion.from_euler(g * (PI / 180.0)))

## Pele já dobrada, nos eixos de quem segura a mão: [pontos, normais, alfa (0 = unha), osso que manda]. Só os testes usam.
func pele() -> Array:
	var m: MeshInstance3D = find_children("*", "MeshInstance3D", true, false)[0]
	var a := m.mesh.surface_get_arrays(0); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var jo: PackedInt32Array = a[Mesh.ARRAY_BONES]; var pe: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]; var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var folha: Image = (load("res://recursos/personagem/mao_pintura.png") as Texture2D).get_image(); var lado := Vector2(folha.get_size())
	var gira: Array[Transform3D] = []; var nome: Array[String] = []
	for i in m.skin.get_bind_count():
		var o := m.skin.get_bind_bone(i)
		if o < 0: o = _osso.find_bone(m.skin.get_bind_name(i))
		gira.append(transform * _osso.get_bone_global_pose(o) * m.skin.get_bind_pose(i)); nome.append(_osso.get_bone_name(o))
	var pv := PackedVector3Array(); var pn := PackedVector3Array(); var alfa := PackedFloat32Array(); var dono: Array[String] = []
	for i in v.size():
		var p := Vector3.ZERO; var q := Vector3.ZERO; var maior := 0
		for k in 4:
			p += gira[jo[i * 4 + k]] * v[i] * pe[i * 4 + k]; q += gira[jo[i * 4 + k]].basis * n[i] * pe[i * 4 + k]
			if pe[i * 4 + k] > pe[i * 4 + maior]: maior = k
		pv.append(p); pn.append(q.normalized()); alfa.append(folha.get_pixelv(Vector2i((uv[i] * lado).clamp(Vector2.ZERO, lado - Vector2.ONE))).a); dono.append(nome[jo[i * 4 + maior]])
	return [pv, pn, alfa, dono]
