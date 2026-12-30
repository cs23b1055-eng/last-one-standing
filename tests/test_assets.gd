extends SceneTree

var errors: Array[String] = []

func _initialize() -> void:
	var dir := DirAccess.open("res://")
	var files: Array[String] = []
	_collect("res://", files)
	for f in files:
		var res := load(f)
		if res == null:
			errors.append("FAILED TO LOAD: " + f)
			print("FAIL: " + f)
		else:
			print("OK: " + f)
	print("=== %d errors ===" % errors.size())
	quit(errors.size() > 0)

func _collect(path: String, out: Array[String]) -> void:
	var d := DirAccess.open(path)
	if d == null:
		return
	d.list_dir_begin()
	var name := d.get_next()
	while name != "":
		var full := path.path_join(name)
		if d.current_is_dir():
			if name != ".godot" and name != "export" and name != "tests":
				_collect(full, out)
		elif name.ends_with(".tscn") or name.ends_with(".gd") or name.ends_with(".svg"):
			out.append(full)
		name = d.get_next()
	d.list_dir_end()
