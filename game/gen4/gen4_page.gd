class_name Gen4Page
extends RefCounted

## Something that owns both Nintendo DS screens: it is handed the buttons one 30 Hz step at a
## time and keeps two [Gen4Surface]s up to date. Rows in [member sounds] go to the speaker.

const STEPS_PER_SECOND: int = 30

var data: GameData
var files: Gen4Files
var top := Gen4Surface.new()
var bottom := Gen4Surface.new()
var scenes: Array[Node3D] = [null, null] ## What is rendered behind each of them, if anything; the page frees it.
var finished: bool = false
var result: Dictionary = {} ## What the page answers its caller once [member finished].
var sounds: Array[Dictionary] = []


func _init(game_data: GameData) -> void:
	data = game_data
	files = data.gen4_files()


func step(_pad: Gen4Pad) -> void:
	pass


func finish(answer: Dictionary = {}) -> void:
	finished = true
	result = answer


func sound(id: int) -> void: ## `Sound_PlayEffect`, by the cartridge's `SEQ_SE_*` number.
	sounds.append({"kind": "sound", "id": id})


func music(id: int) -> void:
	sounds.append({"kind": "music", "id": id})


func take_sounds() -> Array[Dictionary]:
	var out: Array[Dictionary] = sounds
	sounds = []
	return out


func close() -> void: ## Its surfaces and scenes are nodes, which nothing else frees.
	for node: Variant in [top, bottom, scenes[0], scenes[1]]:
		if is_instance_valid(node):
			(node as Node).queue_free()
