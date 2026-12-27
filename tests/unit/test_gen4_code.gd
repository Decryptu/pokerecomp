extends GutTest

const STARTS: Array[String] = ["res://game/main/main.gd", "res://autoload/game_runtime.gd"]
const MOST: int = 80 ## Of the thousands of scripts of Generations 4 and 5, for the launcher.


func _paths() -> Dictionary[String, String]: # By class.
	var out: Dictionary[String, String] = {}
	for row: Dictionary in ProjectSettings.get_global_class_list():
		out[String(row["class"])] = row["path"]
	return out


func test_the_launcher_compiles_little_of_the_ds_generations_and_finds_the_rest() -> void:
	var paths: Dictionary[String, String] = _paths()
	var names := RegEx.create_from_string("\\b[A-Z]\\w+\\b")
	var asked := RegEx.create_from_string("Gen4Code\\.of\\(&\"([^\"]+)\"\\)")
	var met: Dictionary[String, bool] = {}
	var next: Array[String] = STARTS.duplicate()
	while not next.is_empty():
		var path: String = next.pop_back()
		if met.has(path):
			continue
		met[path] = true
		for line: String in FileAccess.get_file_as_string(path).split("\n"):
			var code: String = line.get_slice("#", 0)
			for found: RegExMatch in names.search_all(code):
				var to: String = paths.get(found.get_string(), "")
				if to != "" and not met.has(to):
					next.append(to)
			for found: RegExMatch in asked.search_all(code):
				assert_true(ResourceLoader.exists("res://game/%s.gd" % found.get_string(1)), "%s asks for %s" % [path, found.get_string(1)])
	for part: Dictionary in Gen4Code.PARTS.values():
		for file: StringName in part.values():
			assert_true(ResourceLoader.exists(Gen4Code.PATH % file), file)
	var later: Array = met.keys().filter(func(path: String) -> bool: return "gen4" in path or "gen5" in path or "/nds/" in path)
	assert_between(later.size(), 1, MOST, "A class named where the launcher reaches it is compiled with all it names: ask Gen4Code for it.")
