class_name Vampiro
extends Node3D
## O que o Colar Vampírico faz com quem o fecha no pescoço. Vive no jogador; o relógio da sede
## (Jogo.d.sede, em segundos) vai para o save. Ganha noite, perde o Sol.

const SEDE := 1200.0             ## 20 minutos sem beber de gente
const AVISOS := [900.0, 1080.0, 1170.0]
const VOO := 14.0
const PAUSA_VOO := 9.0
const VE := 16.0                 ## metros que o ouvido alcança atrás da parede
const FRASCO := {"morcego": "sangue_morcego", "slime": "seiva_slime", "cobrinha": "veneno_puro"}

var dono: Jogador
var ao_sol := 0.0                ## há quanto tempo o Sol bate nele
var voando := 0.0
var espera := 0.0
var presa: Npc
var _corpo: ModeloMorcego
var _luzes: Array[MeshInstance3D] = []
var _t := 0.0
var _exposto := false
var _pinga := 0.0
var _fumo := 0.0

static func ativo() -> bool: return FabricaItem.efeito(Jogo.equipado("anel"), "vampirico") > 0.0
static func forte() -> bool: return ativo() and Morcego.noite()

static func sede() -> float: return clampf(float(Jogo.d.get("sede", 0.0)) / SEDE, 0.0, 1.0)

# ---------------------------------------------------------------- frasco
## Matou com frasco vazio na bolsa: o frasco enche do que o bicho tinha por dentro.
static func encher_frasco(m: Mob) -> void:
	if m.amigo > 0.0 or Jogo.qtd("frasco_vazio") <= 0: return
	var q: String = m.def.get("fluido", FRASCO.get(m.id, "sangue_bicho"))
	Jogo.tirar("frasco_vazio"); Jogo.dar(q, 1, true)
	Efeitos.fio(m.global_position + Vector3.UP * m.altura * 0.5, Jogo.jogador, 0.95)
	Jogo.avisar("O frasco encheu: %s." % str(Dados.material(q).nome), Color(Dados.material(q).cor).lightened(0.35))

# ---------------------------------------------------------------- números que o corpo usa
func vel() -> float: return 1.24 if forte() else 1.05 if ativo() else 1.0
func dano() -> float: return 1.25 if forte() else 1.0
## Fogo, luz e coisa sagrada doem mais.
static func fraqueza(nat: Dictionary) -> float:
	return 1.0 + 0.9 * minf(1.0, float(nat.get("fogo", 0.0)) + float(nat.get("sagrado", 0.0))) if ativo() else 1.0

func nasceu() -> void:
	if Jogo.d.marcas.has("vampiro"): return
	Jogo.d.marcas["vampiro"] = true
	Jogo.d.sede = 0.0
	Som.tocar("succao", 0.7); Som.tocar("asa", 0.7)
	Efeitos.estouro(dono.global_position + Vector3.UP * 1.3, Color("#8a1030"), 26, 3.4, 0.10, -1.0)
	Efeitos.clarao(dono.global_position + Vector3.UP * 1.3, Color("#ff2a48"), 2.4, 0.5)
	Jogo.avisar("O fecho sumiu dentro da corrente. O colar não abre mais.", Color("#ff8a9a"))
	Caderno.anotar("forja", "vampiro", "Colar Vampírico: de noite corro mais, bato mais, plano no ar, escuto coração atrás da parede e viro morcego. O Sol queima sem capacete ou sombra. Fogo e coisa sagrada doem mais. A cada vinte minutos preciso beber de gente.")

# ---------------------------------------------------------------- a cada quadro
func passar(delta: float) -> void:
	espera -= delta
	if voando > 0.0 and dono.estado != "morcego": pousar()
	if not ativo():
		_apagar(); return
	if dono.morto: return
	Jogo.d.sede = float(Jogo.d.get("sede", 0.0)) + delta
	var s: float = Jogo.d.sede
	for a: float in AVISOS: if s >= a and s - delta < a: Jogo.avisar(["A garganta secou.", "Dá para ouvir o sangue dos outros.", "Falta pouco. Beba de alguém."][AVISOS.find(a)], Color("#ff8a9a"))
	_pinga += delta
	if s >= SEDE and _pinga > 1.0:
		_pinga = 0.0
		dono.sofrer(1.2, false)
		Efeitos.estouro(dono.global_position + Vector3.UP * 1.4, Color("#a01028"), 4, 1.4, 0.05, 6.0)
		if int(s) % 20 == 0: Jogo.avisar("Sede. Só o sangue de gente apaga.", Color("#ff6a7a"))
	_t -= delta
	if _t <= 0.0:
		_t = 0.25
		_exposto = no_sol()
		_escutar()
	if _exposto: _queimar(delta)
	else: ao_sol = maxf(0.0, ao_sol - delta * 2.0)
	for i in _luzes.size():
		if _luzes[i].visible:
			var b := pow(maxf(0.0, sin(Time.get_ticks_msec() * 0.0052 + i * 1.7)), 6.0)
			_luzes[i].scale = Vector3.ONE * (0.75 + 0.45 * b)

## Sol direto: dia, céu aberto e nada entre o corpo e ele. Capacete ou aba de ferro resolvem.
func no_sol() -> bool:
	var h := float(Jogo.d.hora)
	if h < 6.3 or h > 17.8 or not Jogo.equipado("cabeca").is_empty(): return false
	if Jogo.clima()[0] in ["neblina", "nublado"]: return false
	var de := dono.global_position + Vector3.UP * 1.55
	var sol: Vector3 = Jogo.mundo.ambiente.sol.global_basis.z.normalized()
	if sol.y < 0.02: return false
	var q := PhysicsRayQueryParameters3D.create(de, de + sol * 46.0, 1, [dono.get_rid()])
	if not get_world_3d().direct_space_state.intersect_ray(q).is_empty(): return false
	# Copa não tem corpo físico: quem está perto do tronco está na sombra.
	for n: NoColeta in get_tree().get_nodes_in_group("coleta"):
		if str(n.def.get("forma", "")) == "arvore" and n.vivo() and Vector2(n.global_position.x - de.x, n.global_position.z - de.z).length() < 1.9 * float(n.tamanho): return false
	return true

func _queimar(delta: float) -> void:
	if ao_sol <= 0.0: Jogo.avisar("O Sol morde. Sombra, capacete ou noite.", Color("#ffb36a"))
	ao_sol += delta
	_fumo -= delta
	if _fumo <= 0.0:
		_fumo = 0.22
		var p := dono.global_position + Vector3(randf_range(-0.25, 0.25), randf_range(0.8, 1.6), randf_range(-0.2, 0.2))
		Efeitos.estouro(p, Color("#ff8a2a") if randf() < 0.4 else Color("#5a4a4e"), 3, 0.9, 0.08, -2.2)
	if ao_sol > 1.2: dono.sofrer(2.4 * delta * (2.0 if voando > 0.0 else 1.0), false)

# ---------------------------------------------------------------- ouvir através da parede
static func _brilho() -> StandardMaterial3D:
	return Malha.guardado("coracao_vampiro", func() -> Material:
		var g := Gradient.new()
		g.colors = PackedColorArray([Color(1, 0.75, 0.6, 1.0), Color(0.93, 0.05, 0.16, 0.95), Color(0.36, 0.0, 0.10, 0.55), Color(0.30, 0.0, 0.08, 0.0)])
		g.offsets = PackedFloat32Array([0.0, 0.22, 0.5, 1.0])
		var t := GradientTexture2D.new()
		t.gradient = g; t.fill = GradientTexture2D.FILL_RADIAL; t.fill_from = Vector2(0.5, 0.5); t.fill_to = Vector2(0.5, 0.0); t.width = 64; t.height = 64
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		m.billboard_keep_scale = true
		m.no_depth_test = true; m.disable_fog = true; m.render_priority = 8
		m.albedo_texture = t
		return m)

## Coração de quem está escondido por parede, tronco ou pedra. No máximo seis, e só de perto.
func _escutar() -> void:
	var vivos: Array = []
	if forte() or sede() > 0.7:
		for n: Node in get_tree().get_nodes_in_group("alvo") + get_tree().get_nodes_in_group("gente"):
			if n is Node3D and n.vivo() and not vivos.has(n) and n.global_position.distance_to(dono.global_position) < VE and _tapado(n): vivos.append(n)
	while _luzes.size() < mini(vivos.size(), 6):
		var mi := MeshInstance3D.new()
		var q := QuadMesh.new(); q.size = Vector2.ONE * 1.5
		mi.mesh = q; mi.material_override = _brilho(); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.top_level = true
		add_child(mi); _luzes.append(mi)
	for i in _luzes.size():
		_luzes[i].visible = i < vivos.size()
		if i < vivos.size(): _luzes[i].global_position = vivos[i].global_position + Vector3.UP * float(vivos[i].altura) * 0.66

func _tapado(n: Node3D) -> bool:
	var de: Vector3 = dono.camera.cam.global_position
	var q := PhysicsRayQueryParameters3D.create(de, n.global_position + Vector3.UP * float(n.altura) * 0.6, 1, [dono.get_rid()])
	return not get_world_3d().direct_space_state.intersect_ray(q).is_empty()

func ouvidos() -> int: return _luzes.filter(func(l: MeshInstance3D) -> bool: return l.visible).size()

func _apagar() -> void:
	for l in _luzes: l.visible = false
	ao_sol = 0.0; _exposto = false

# ---------------------------------------------------------------- morcego
func virar_morcego() -> bool:
	if not ativo() or voando > 0.0: return false
	if espera > 0.0: Jogo.avisar("As asas ainda doem."); return false
	voando = VOO
	if _corpo == null:
		_corpo = ModeloMorcego.new(); add_child(_corpo)
		var def: Dictionary = Dados.mobs.morcego.duplicate()
		def.escala = 0.42; def.cores = ["#3a2a3c", "#1c141f", "#8a1f38", "#5a3444", "#ff3a3a"]
		_corpo.montar(def)
	_corpo.visible = true
	_trocar()
	dono.modelo.visible = false
	dono.velocity.y = 6.0
	return true

func pousar() -> void:
	voando = 0.0; espera = PAUSA_VOO
	if _corpo: _corpo.visible = false
	dono.modelo.visible = true
	_trocar()

func _trocar() -> void:
	Som.tocar("asa", 1.1)
	Efeitos.estouro(dono.global_position + Vector3.UP, Color("#2a1626"), 22, 3.6, 0.16, -1.5)
	Efeitos.estouro(dono.global_position + Vector3.UP, Color("#c81e3c"), 10, 4.4, 0.06, 2.0)

func bater_asas(delta: float, v: float) -> void:
	voando = maxf(0.001, voando - delta)
	_corpo.position = Vector3(0, 1.0 + 0.08 * sin(voando * 7.0), 0)
	_corpo.rotation.x = lerpf(_corpo.rotation.x, clampf(dono.velocity.y * 0.06, -0.5, 0.5), delta * 6.0)
	_corpo.animar("voar", v, delta)

# ---------------------------------------------------------------- beber de gente
static func pode_beber(n: Npc) -> bool: return ativo() and n.vivo() and n.reacao.tipo != "crianca"

func beber_de(n: Npc) -> void:
	if not pode_beber(n): return
	presa = n
	var d := (n.global_position - dono.global_position) * Vector3(1, 0, 1)
	dono.rotation.y = atan2(-d.x, -d.z)
	n.rotation.y = dono.rotation.y + PI
	dono.velocity = Vector3.ZERO
	dono.global_position = n.global_position - d.normalized() * 0.50 + Vector3.UP * 0.02
	dono._ir("beber", 1.7)
	n.reacao.mudar("mordido", 1.75)
	n.dizer("...!", "medo", Color("#ff9aa8"))
	Som.tocar("succao", 0.9)

func gole() -> void:
	if is_instance_valid(presa):
		Efeitos.fio(presa.global_position + Vector3.UP * presa.altura * 0.84, dono, 1.35)
		Efeitos.estouro(presa.global_position + Vector3.UP * presa.altura * 0.82, Color("#c01830"), 6, 1.6, 0.05, 7.0)

func bebeu() -> void:
	Jogo.d.sede = 0.0
	dono.curar(28.0)
	Som.tocar("succao", 1.2)
	Conquistas.contar("goles")
	if not is_instance_valid(presa): return
	if not Par.eh(presa.id): Gente.lembrar(presa.id, "mordeu")
	else: presa.dizer("Só porque é você.", "triste", Color("#ff9ab0"))
	var viram := Gente.quem_viu(presa)
	for o: Npc in viram:
		Gente.lembrar(o.id, "viu_morder")
		o.reacao.viu(presa, false)
	Jogo.avisar("Ninguém viu." if viram.is_empty() else "%s viu tudo." % str(viram[0].def.nome) if viram.size() == 1 else "%d pessoas viram." % viram.size(), Color("#ff8a9a"))
	presa = null
