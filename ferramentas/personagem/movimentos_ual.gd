extends SceneTree
# uso: -- pasta armas i n  (renderiza as cenas i, i+n, ...)
var CENAS := [
 ["Parado, arma pronta", "sword", [["Sword_Idle",0,1.6,1]]],
 ["Correr e disparar", "sword", [["Jog_Fwd_Loop",0,1.86,1],["Sprint_Loop",0,1.34,1]]],
 ["Pular e aterrissar", "sword", [["Idle_Loop",0,.25,1],["Jump_Start",0,.80,1.5],["Jump_Loop",0,.30,1],["Jump_Land",0,.9,1.2]]],
 ["Pular e atacar", "sword", [["Idle_Loop",0,.25,1],["Jump_Start",0,.85,1.5],["Sword_Attack",.10,1.53,1.15]]],
 ["Rolar", "sword", [["Sprint_Loop",0,.67,1],["Roll",0,1.25,1.35],["Sprint_Loop",0,.67,1]]],
 ["Golpe leve 1, 2 e 3", "sword", [["Sword_Idle",0,.4,1],["Sword_Regular_A",0,.43,1],["Sword_Regular_B",0,.53,1],["Sword_Regular_C",0,1.6,1.1]]],
 ["Golpe forte", "sword", [["Sword_Idle",0,.4,1],["Sword_Attack",0,1.53,1]]],
 ["Combo forte", "sword", [["Sword_Heavy_Combo",0,4.3,1.15]]],
 ["Correr e atacar", "sword", [["Sprint_Loop",0,1.0,1],["Sword_Dash",0,1.57,1.1]]],
 ["Aparar e contra-atacar", "sword", [["Sword_Idle",0,.4,1],["Sword_Block",0,.75,1],["Sword_Regular_B",0,.53,1.1],["Sword_Regular_B_Rec",0,.7,1]]],
 ["Levar pancada e levantar", "sword", [["Sword_Idle",0,.4,1],["Hit_Knockback",0,.83,1],["LayToIdle",0,1.5,1]]],
 ["Morrer", "sword", [["Hit_Chest",0,.2,1],["Death01",0,2.3,1.1]]],
 ["Cortar árvore", "axe", [["TreeChopping_Loop",0,1.94,1]]],
]
const FPS := 30.0
func ab(p):
	var d := GLTFDocument.new(); var s := GLTFState.new(); d.append_from_file(p, s); return d.generate_scene(s)
func _init(): _vai.call_deferred()
func _vai():
	var A := OS.get_cmdline_user_args(); var S := A[0]; var ini := int(A[2]); var pas := int(A[3])
	var we := WorldEnvironment.new(); var e := Environment.new(); we.environment = e; root.add_child(we)
	var ceu := ProceduralSkyMaterial.new(); ceu.sky_top_color = Color("#5f86cc"); ceu.sky_horizon_color = Color("#f0c9a0"); ceu.ground_horizon_color = Color("#f0c9a0"); ceu.sun_angle_max = 0.0
	e.sky = Sky.new(); e.sky.sky_material = ceu; e.background_mode = Environment.BG_SKY; e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color("#98a0cc"); e.ambient_light_energy = .62; e.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	var sol := DirectionalLight3D.new(); sol.light_color = Color("#ffeed4"); sol.light_energy = 1.1; sol.shadow_enabled = true; sol.directional_shadow_max_distance = 18; root.add_child(sol); sol.rotation_degrees = Vector3(-46, -140, 0)
	var con := DirectionalLight3D.new(); con.light_color = Color("#8fb4ff"); con.light_energy = .6; root.add_child(con); con.rotation_degrees = Vector3(-24, 60, 0)
	var ch := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(200,200); ch.mesh = pm; var cm := ShaderMaterial.new(); cm.shader = Shader.new()
	cm.shader.code = "shader_type spatial; varying vec3 w; void vertex(){ w=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; } void fragment(){ vec2 q=abs(fract(w.xz)-.5); float l=smoothstep(.475,.49,max(q.x,q.y)); ALBEDO=mix(vec3(.13,.20,.09),vec3(.24,.33,.16),l); ROUGHNESS=1.0; SPECULAR=0.0; }"
	ch.material_override = cm; root.add_child(ch)
	var cam := Camera3D.new(); cam.fov = 26; root.add_child(cam); cam.make_current()
	var bon: Node3D = ab(S + "/u1.glb"); root.add_child(bon); var ap: AnimationPlayer = bon.find_children("*","AnimationPlayer",true,false)[0]
	var b2: Node3D = ab(S + "/u2.glb"); var lib: AnimationLibrary = ap.get_animation_library(""); var l2: AnimationLibrary = (b2.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer).get_animation_library("")
	for a in l2.get_animation_list(): if not lib.has_animation(a): lib.add_animation(a, l2.get_animation(a).duplicate(true))
	b2.free()
	var raiz := {}
	for a in lib.get_animation_list():
		var an := lib.get_animation(a); an.loop_mode = Animation.LOOP_LINEAR if a.ends_with("_Loop") else Animation.LOOP_NONE
		for t in range(an.get_track_count()-1,-1,-1):
			if an.track_get_type(t)==Animation.TYPE_POSITION_3D and String(an.track_get_path(t)).ends_with(":root"):
				var g := []; for i in 61: g.append(an.position_track_interpolate(t, an.length*i/60.0).z)
				raiz[a] = g; an.remove_track(t)
	ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	var mm := ShaderMaterial.new(); mm.shader = Shader.new(); mm.shader.code = "shader_type spatial; void fragment(){ float r=pow(1.0-clamp(dot(NORMAL,VIEW),0.0,1.0),3.0); ALBEDO=vec3(.62,.40,.22); ROUGHNESS=.85; SPECULAR=.2; EMISSION=vec3(.35,.45,.7)*r*.5; }"
	for m: MeshInstance3D in bon.find_children("*","MeshInstance3D",true,false): m.material_override = mm
	var sk: Skeleton3D = bon.find_children("*","Skeleton3D",true,false)[0]
	var at := BoneAttachment3D.new(); at.bone_name = "hand_r"; sk.add_child(at)
	var armas := {}
	for w in {"sword":"sword_1handed","axe":"axe_1handed"}:
		var n: Node3D = ab(A[1] + "/" + {"sword":"sword_1handed","axe":"axe_1handed"}[w] + ".gltf"); at.add_child(n); n.position = Vector3(-.035,.098,.003); n.rotation_degrees = Vector3(90,0,0); n.scale = Vector3.ONE*.62; armas[w] = n
	for c in range(ini, CENAS.size(), pas):
		var ce = CENAS[c]; for w in armas: armas[w].visible = w == ce[1]
		var base := 0.0; var q := 0; var foco := 0.0; var perto := A.size() > 4; ap.stop(); bon.position = Vector3.ZERO
		var solo := 0.0; var noar := false
		for sg in ce[2]:
			var nome: String = sg[0]; var an := ap.get_animation(nome); ap.play(nome, 0.0 if q == 0 else .10); ap.seek(sg[1], true)
			var g = raiz.get(nome, null); var t: float = sg[1]
			while t < sg[2]:
				var dz := 0.0
				if g != null:
					var v := int(t/an.length) if an.loop_mode else 0; var f := (fmod(t, an.length) if an.loop_mode else minf(t, an.length))/an.length*60.0; var i := mini(int(f),59)
					dz = lerpf(g[i], g[i+1], f-i) - g[0] + v*(g[60]-g[0])
				var y := 0.0
				if ce[0].begins_with("Pular"):
					var T := .55 if ce[0].ends_with("aterrissar") else .68
					if (nome == "Jump_Start" and t > .42) or solo > 0.0: solo += 1.0/FPS
					if solo > 0.0 and solo < T: y = 4.0*.95*(solo/T)*(1.0-solo/T)
					if nome.begins_with("Jump"): dz = 0
				bon.position = Vector3(0, y, base+dz)
				foco = base+dz if q == 0 else lerpf(foco, base+dz, .22)
				cam.position = Vector3(-6.6, 1.75, foco+2.6); cam.look_at(Vector3(0, 1.12, foco+(-.55 if c in [10,11] else .1)))
				if perto: var mp := (sk.global_transform * sk.get_bone_global_pose(sk.find_bone('hand_r'))).origin; cam.fov = 12; cam.position = mp + Vector3(-1.6,.7,2.0).rotated(Vector3.UP, float(A[4])); cam.look_at(mp)
				await process_frame; await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_jpg("%s/q/%02d_%04d.jpg" % [S, c, q], .92); q += 1
				var dt: float = sg[3]/FPS; ap.advance(dt); t += dt
			if g != null:
				var v2 := int(sg[2]/an.length) if an.loop_mode else 0; var f2 := (fmod(sg[2], an.length) if an.loop_mode else minf(sg[2], an.length))/an.length*60.0
				if not nome.begins_with("Jump"): base += lerpf(g[mini(int(f2),59)], g[mini(int(f2)+1,60)], f2-int(f2)) - g[0] + v2*(g[60]-g[0])
		print(c, " ", ce[0], " ", q)
	quit()
