extends SceneTree
## godot --headless --path . --script res://testes/compilar_sombras.gd   (nenhum SHADER ERROR = certo)
func _initialize() -> void:
	for f in DirAccess.get_files_at("res://recursos/sombreadores"):
		if f.get_extension() == "gdshader":
			print("== ", f)
			(load("res://recursos/sombreadores/" + f) as Shader).get_shader_uniform_list()
	quit()
