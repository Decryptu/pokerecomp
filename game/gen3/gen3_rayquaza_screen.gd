class_name Gen3RayquazaScreen
extends Gen3Screen # rayquaza_scene.c: Groudon and Kyogre fight above Sootopolis and, in the `full` scene, Rayquaza comes to part them. Options: `full`, and `random`, a [Gen3Random]. [member result] is empty.

const GAP: int = 2 # The black frames between two scenes: `Task_SetNextAnim`, then the next one's first task.

static var AFTER: Array = [Gen3RayquazaFlight, Gen3RayquazaDescent, Gen3RayquazaCharge, Gen3RayquazaChase]

var part: Gen3RayquazaPart # Null in the gap.
var _data: GameData
var _options: Dictionary
var _left: Array = []
var _gap: int = 0


func _init(data: GameData, options: Dictionary = {}) -> void:
	_data = data
	_options = options
	part = Gen3RayquazaDuo.new(data, options)
	if options.get("full", false):
		_left = AFTER.duplicate()


func frame(held: Array[int], pressed: Array[int]) -> void:
	if finished:
		return
	if part == null:
		_gap -= 1
		if _gap > 0:
			return
		if _left.is_empty():
			finish()
			return
		part = (_left.pop_front() as GDScript).new(_data, _options)
	part.frame(held, pressed)
	sounds.append_array(part.take_sounds())
	if part.finished:
		part = null
		_gap = GAP


func picture() -> Image:
	return part.picture() if part != null else super()
