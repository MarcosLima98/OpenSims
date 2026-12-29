extends SceneTree
## Carrega todos os scripts e acusa erros de compilação. Termina com código 1 se algum falhar.
func _init() -> void:
	var ruins := 0
	for pasta in ["res://scripts/", "res://scripts/partes/"]:
		for f in DirAccess.get_files_at(pasta):
			if not f.ends_with(".gd") or f == "confere.gd": continue
			var s := load(pasta + f) as GDScript
			if s == null or not s.can_instantiate(): print("FALTA ", pasta + f); ruins += 1
	print("CONFERE ", "falhou" if ruins else "tudo certo"); quit(1 if ruins else 0)
