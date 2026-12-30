extends Node
## Móveis prontos CC0 (Avramania Medieval, Fool's Foundry Tavern Kit): lê os GLB da pasta ELENCO (fora do projeto)
## e grava em recursos/moveis/ só a forma, com o pé em y = 0 e a cor média de cada triângulo.
##   ELENCO=<pasta> godot --headless res://ferramentas/preparar_moveis.tscn
## Na cor do vértice: rgb = cor da peça original; a = de que é feito (1 madeira, 2 metal, 3 pano e resto). Quem pinta é o Moveis.

const SAIDA := "res://recursos/moveis/"
## nome no jogo: [arquivo, altura desejada em metros (0 = como veio), giro em graus]
const LISTA := {
	"bau": ["mdvl_interiors_chest_01.glb", 0, 0], "bau_tampa": ["mdvl_interiors_chest_lid_01.glb", 0, 0],
	"cama": ["FF_Tavern_Bed.gltf", 0, 0], "cama_nobre": ["mdvl_interiors_bed_01.glb", 0, 0],
	"mesa": ["mdvl_interiors_table_01.glb", 0, 0], "mesa_longa": ["FF_Tavern_Table_Long.gltf", 0, 0], "mesa_redonda": ["FF_Tavern_Table_Round.gltf", 0, 0],
	"cadeira": ["mdvl_interiors_chair_01.glb", 0, 0], "banco": ["mdvl_interiors_bench_01.glb", 0, 0], "banqueta": ["FF_Tavern_Stool_Three.gltf", 0, 0],
	"bancada": ["mdvl_interiors_workbench_01.glb", 0, 0], "bigorna": ["mdvl_interiors_anvil_01.glb", 0, 0],
	"caldeirao": ["mdvl_interiors_cauldron_01.glb", 0, 0], "barril": ["FF_Tavern_Barrel.gltf", 0, 0], "barril_agua": ["FF_Tavern_Barrel_Open_Water.gltf", 0, 0],
	"caixa": ["mdvl_props_crate_01.glb", 0, 0], "saco": ["mdvl_props_sack_01.glb", 0, 0], "cesto": ["mdvl_props_basket_01.glb", 0, 0],
	"estante": ["FF_Tavern_Shelf_Empty.gltf", 0, 0], "armario": ["FF_Tavern_Cupboard.gltf", 0, 0], "prateleira": ["mdvl_interiors_shelf_01.glb", 0, 0],
	"vela": ["mdvl_interiors_candle_01.glb", 0, 0], "lanterna": ["mdvl_interiors_lantern_01.glb", 0, 0], "tocha": ["FF_Tavern_Torch_Wall.gltf", 0, 0],
	"tapete": ["mdvl_interiors_rug_01.glb", 0, 0], "tapete_redondo": ["FF_Tavern_Rug.gltf", 0, 0], "lenha": ["mdvl_interiors_woodpile_01.glb", 0, 0],
	"armeiro": ["mdvl_weapons_rack_01.glb", 0, 0], "quadro": ["mdvl_interiors_painting_01.glb", 0, 0], "planta": ["mdvl_interiors_pottedplant_01.glb", 0, 0],
	"balde": ["FF_Tavern_Bucket.gltf", 0, 0], "livros": ["FF_Tavern_Book_Stack.gltf", 0, 0], "cepo": ["FF_Tavern_Stump_Axe.gltf", 0, 0], "corda": ["FF_Tavern_Rope_Coil.gltf", 0, 0],
	"cabideiro": ["FF_Tavern_Coat_Rack.gltf", 0, 0], "caneca": ["mdvl_food_ale_mug_01.glb", 0, 0], "pao": ["mdvl_food_loaf_01.glb", 0, 0], "queijo": ["mdvl_food_cheese_wheel_01.glb", 0, 0],
	"moedas": ["mdvl_food_coin_stack_01.glb", 0, 0], "almofada": ["mdvl_interiors_cushion_01.glb", 0, 0], "cortina": ["mdvl_interiors_curtain_01.glb", 0, 0], "balanca": ["mdvl_food_scales_01.glb", 0, 0],
	"braseiro": ["mdvl_castle_brazier_01.glb", 0, 0], "ervas": ["mdvl_food_herb_bundle_01.glb", 0, 0], "frasco": ["mdvl_food_potion_01.glb", 0, 0], "cocho": ["mdvl_props_water_trough_01.glb", 0, 0],
}

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SAIDA))
	for n: String in LISTA: passar(n, LISTA[n][0], LISTA[n][1], LISTA[n][2])
	print("FIM moveis")
	get_tree().quit()

func passar(nome: String, arq: String, alto: float, giro: float) -> void:
	var g := GLTFDocument.new(); var s := GLTFState.new()
	if g.append_from_file(OS.get_environment("ELENCO") + "/" + arq, s) != OK: push_error("não abriu " + arq); return
	var raiz := g.generate_scene(s); add_child(raiz)
	var v := PackedVector3Array(); var n := PackedVector3Array(); var c := PackedColorArray(); var conta := {1: 0, 2: 0, 3: 0}
	for mi: MeshInstance3D in raiz.find_children("*", "MeshInstance3D", true, false):
		var t := mi.global_transform; var bn := t.basis.inverse().transposed()
		for q in mi.mesh.get_surface_count():
			var a := mi.mesh.surface_get_arrays(q); var mt := mi.mesh.surface_get_material(q) as BaseMaterial3D
			var im: Image = null
			if mt and mt.albedo_texture:
				im = mt.albedo_texture.get_image(); if im.is_compressed(): im.decompress()
			var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] else PackedInt32Array(range(a[Mesh.ARRAY_VERTEX].size()))
			for i in range(0, ix.size(), 3):
				var cor := mt.albedo_color if mt else Color.WHITE
				if im:
					var soma := Vector3.ZERO; var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]; var meio := (uv[ix[i]] + uv[ix[i + 1]] + uv[ix[i + 2]]) / 3.0
					for k in 4:
						var u := meio if k == 3 else uv[ix[i + k]].lerp(meio, 0.4)
						var px := im.get_pixel(clampi(int(fposmod(u.x, 1.0) * im.get_width()), 0, im.get_width() - 1), clampi(int(fposmod(u.y, 1.0) * im.get_height()), 0, im.get_height() - 1)); soma += Vector3(px.r, px.g, px.b)
					cor *= Color(soma.x / 4.0, soma.y / 4.0, soma.z / 4.0)
				elif a[Mesh.ARRAY_COLOR]: cor *= (a[Mesh.ARRAY_COLOR] as PackedColorArray)[ix[i]]
				var z := 2 if cor.s < 0.20 and cor.v < 0.72 else 1 if cor.h > 0.02 and cor.h < 0.125 and cor.s > 0.28 and cor.v < 0.86 else 3
				conta[z] += 1
				# O jogo tem a frente anti-horária ao contrário do glTF? Não: guarda a ordem e a normal do arquivo.
				for k in 3:
					v.append(t * (a[Mesh.ARRAY_VERTEX] as PackedVector3Array)[ix[i + k]]); n.append((bn * (a[Mesh.ARRAY_NORMAL] as PackedVector3Array)[ix[i + k]]).normalized()); c.append(Color(cor.r, cor.g, cor.b, z / 4.0))
	raiz.free()
	var cx := AABB(v[0], Vector3.ZERO)
	for p in v: cx = cx.expand(p)
	if not nome.begins_with("bau"):
		var e := alto / cx.size.y if alto > 0.0 else 1.0; var gi := Basis(Vector3.UP, deg_to_rad(giro)); var o := Vector3(cx.get_center().x, cx.position.y, cx.get_center().z)
		for i in v.size(): v[i] = gi * ((v[i] - o) * e); n[i] = gi * n[i]
	var arr := []; arr.resize(Mesh.ARRAY_MAX); arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_NORMAL] = n; arr[Mesh.ARRAY_COLOR] = c
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	ResourceSaver.save(m, SAIDA + nome + ".res", ResourceSaver.FLAG_COMPRESS)
	print("%-15s tri %5d  %s  min %s  mad/met/resto %s" % [nome, v.size() / 3, cx.size.snappedf(0.01), cx.position.snappedf(0.01), conta.values()])
