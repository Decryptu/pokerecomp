class_name Gen4BattlePanelScreens
extends RefCounted

## What stands where on the battle's bottom screen (`sBattleMenuConfigs`), for [Gen4BattlePanelMenu].
## A screen has `maps`, which of [constant UI] its first two backgrounds show over the Poké Ball's outline,
## their `priorities`, its `buttons`, and the `grid` of their numbers the cursor goes over.

enum Map { LOGO, ACTIONS, MOVE_SHADES, MOVES, TARGETS, TARGET_LINES, YES_NO, STOP, NONE = -1 }
enum Part { TOUCH, TILES, TEXT, TEXT_HEARTGOLD, INKS, ROW } ## Pixels, tiles, the middle of its text, ink with shadow and edge, and the row of the sprites' colours.

const ARCHIVE: StringName = &"batt_bg"
const UI: Dictionary = { ## Members by family. Diamond has one set of colours; the Battle Frontier a logo, tiles and colours of its own.
	&"diamond": {"maps": [37, 31, 35, 32, 33, 36, 34], "tiles": 17, "colours": 195},
	&"platinum": {"maps": [49, 42, 47, 43, 44, 48, 45, 46], "tiles": 28, "colours": 242, "grounds": 243, "touch": 267, "void": [284, 285], "frontier": [170, 169, 340, 341]},
	&"heartgold": {"maps": [43, 36, 41, 37, 38, 42, 39, 40], "tiles": 28, "colours": 246, "grounds": 247, "touch": 271, "void": [288, 289], "frontier": [174, 173, 349, 350]},
}
const GROUNDS: int = 17 ## Backgrounds with colours of their own; the one after them is the Distortion World's.

const RED := Vector3i(1, 2, 3)
const YELLOW := Vector3i(4, 5, 6)
const GREEN := Vector3i(7, 8, 9)
const BLUE := Vector3i(10, 11, 12)
const CANCEL: Array = [Rect2i(8, 152, 240, 40), Rect2i(1, 18, 30, 6), Vector2i(128, 178), Vector2i(128, 175), BLUE, 2]
const RUN: Array = [Rect2i(88, 152, 80, 40), Rect2i(11, 18, 10, 6), Vector2i(128, 178), Vector2i(128, 176), BLUE, 2]
const SCREENS: Dictionary = {
	&"blank": {"maps": [Map.NONE, Map.NONE], "priorities": [2, 1, 3], "buttons": [], "grid": []},
	&"action": {
		"maps": [Map.ACTIONS, Map.MOVE_SHADES], "priorities": [2, 3, 3], "grid": [[0, 0, 0], [1, 3, 2]],
		"buttons": [
			[Rect2i(0, 24, 255, 120), Rect2i(2, 4, 28, 12), Vector2i(128, 84), Vector2i(128, 83), RED, 2],
			[Rect2i(0, 144, 80, 48), Rect2i(0, 17, 10, 7), Vector2i(40, 170), Vector2i(40, 169), YELLOW, 2],
			[Rect2i(176, 144, 79, 48), Rect2i(22, 17, 10, 7), Vector2i(216, 170), Vector2i(216, 168), GREEN, 2], RUN,
		],
	},
	&"park": {
		"maps": [Map.ACTIONS, Map.NONE], "priorities": [2, 3, 3], "grid": [[0], [1]],
		"buttons": [[Rect2i(24, 40, 208, 88), Rect2i(2, 4, 28, 12), Vector2i(128, 84), Vector2i(128, 83), RED, 2], RUN],
	},
	&"move": {
		"maps": [Map.MOVES, Map.NONE], "priorities": [2, 1, 3], "grid": [[0, 1], [2, 3], [4, 4]],
		"buttons": [
			[Rect2i(0, 24, 128, 56), Rect2i(0, 2, 16, 8), Vector2i(64, 46), Vector2i(64, 45), GREEN, 3],
			[Rect2i(128, 24, 127, 56), Rect2i(16, 2, 16, 8), Vector2i(192, 46), Vector2i(192, 44), GREEN, 3],
			[Rect2i(0, 88, 128, 56), Rect2i(0, 10, 16, 8), Vector2i(64, 110), Vector2i(64, 108), GREEN, 3],
			[Rect2i(128, 88, 127, 56), Rect2i(16, 10, 16, 8), Vector2i(192, 110), Vector2i(192, 107), GREEN, 3], CANCEL,
		],
	},
	&"target": { ## The first four by place: the player's left, the foe's right, the player's right, the foe's left.
		"maps": [Map.TARGETS, Map.TARGET_LINES], "priorities": [2, 1, 3], "grid": [[3, 1], [0, 2], [4, 4]],
		"buttons": [
			[Rect2i(0, 88, 120, 56), Rect2i(0, 10, 15, 8), Vector2i(60, 116), Vector2i(60, 116), YELLOW, 6],
			[Rect2i(136, 8, 119, 72), Rect2i(17, 0, 15, 10), Vector2i(196, 32), Vector2i(196, 32), RED, 6],
			[Rect2i(136, 88, 119, 56), Rect2i(17, 10, 15, 8), Vector2i(196, 116), Vector2i(196, 116), YELLOW, 6],
			[Rect2i(0, 8, 120, 72), Rect2i(0, 0, 15, 10), Vector2i(60, 32), Vector2i(60, 32), RED, 6], CANCEL,
		],
	},
	&"yes_no": {
		"maps": [Map.YES_NO, Map.NONE], "priorities": [2, 1, 3], "grid": [[0], [1]],
		"buttons": [
			[Rect2i(8, 40, 240, 56), Rect2i(0, 4, 32, 8), Vector2i(128, 68), Vector2i(128, 67), RED, 2],
			[Rect2i(8, 112, 240, 56), Rect2i(0, 13, 32, 8), Vector2i(128, 140), Vector2i(128, 139), BLUE, 2],
		],
	},
	&"stop": { ## Of a [Gen4RecordedBattlePage].
		"maps": [Map.STOP, Map.NONE], "priorities": [2, 3, 3], "grid": [],
		"buttons": [[Rect2i(0, 152, 255, 40), Rect2i(0, 18, 32, 6), Vector2i(128, 178), Vector2i(128, 178), RED, 2]],
	},
}
const PRESSED: Array[int] = [0x180, 0xC0] ## How much further the tiles of a button going down lie, a step each.
const PRESSED_NO: Array[int] = [10, 5]

var files: Gen4Files
var tiles: int
var _members: Dictionary
var _maps: Dictionary = {}


func _init(from: Gen4Files, family: StringName, frontier: bool) -> void:
	files = from
	_members = UI[family].duplicate()
	if frontier and _members.has("frontier"):
		var own: Array = _members["frontier"]
		_members = {"maps": [own[0]] + (_members["maps"] as Array).slice(1), "tiles": own[1], "colours": own[2], "touch": own[3]}
	tiles = _members["tiles"]


func map(which: Map) -> Dictionary: ## `{entries, width}`.
	if not _maps.has(which):
		_maps[which] = Nds2d.screen(files.unpacked(ARCHIVE, _members["maps"][which]))
	return _maps[which]


func colours(ground: int) -> PackedByteArray: ## The sixteen rows: the first is the background's own.
	var out := Gen4Palette.new()
	out.load(files, ARCHIVE, _members["colours"])
	if _members.has("grounds"):
		out.load(files, ARCHIVE, _of_ground("grounds", 0, ground), 0, 1)
	return out.bytes


func touched_colours(ground: int) -> PackedByteArray: ## What the first row turns to while the pen hurries a text; the Frontier's eighth too, its second here. Diamond has none.
	return Nds2d.palette(files.unpacked(ARCHIVE, _of_ground("touch", 1, ground))) if _members.has("touch") else PackedByteArray()


func _of_ground(kind: String, which: int, ground: int) -> int:
	if ground == GROUNDS and _members.has("void"):
		return _members["void"][which]
	return int(_members[kind]) + (ground if ground < GROUNDS and _members.has("void") else 0)
