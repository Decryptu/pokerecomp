class_name Gen4StartMenu
extends RefCounted

## The field's START menu: [Gen4SinnohStartMenu] over the top screen, [Gen4HeartGoldStartMenu] on the
## bottom one. [method step] answers the chosen action, [constant CLOSE], or nothing.

const CLOSE: StringName = &"close"
const LAUNCHER: StringName = &"launcher" ## Not the cartridge's: the HOME row every generation's menu has.
const LAUNCHER_LABEL: String = "HOME"

var at: int = 0
var heard: Variant = null ## The effect the last [method step] is heard by.
var _actions: Array[StringName] = []


func note(_page: Gen4Page, _park: bool, _count: int) -> void: ## The balls left in the Safari Zone or in Pal Park.
	pass


func action() -> StringName: ## Under the cursor, for the next opening.
	return _actions[at]


func step(_pad: Gen4Pad) -> StringName:
	return CLOSE


func close() -> void:
	pass
