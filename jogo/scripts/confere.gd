extends SceneTree
## Carrega todos os scripts e acusa erros de compilação.
func _init() -> void:
	for f in DirAccess.get_files_at("res://scripts"):
		if f.ends_with(".gd") and f != "confere.gd" and not (load("res://scripts/" + f) as GDScript).can_instantiate(): print("FALTA ", f)
	quit()
