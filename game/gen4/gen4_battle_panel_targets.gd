class_name Gen4BattlePanelTargets
extends RefCounted

## Which places the target buttons of a double battle offer, by the range of the move and the battler that uses it.
## The places are the player's left, the foe's right, the player's right and the foe's left: battlers 0 to 3.

const PLACES: Array = [ ## By `targetingLayout` (`GetTargetSlotFlags`).
	[0, 1, 2, 3], [1, 3], [1, 2, 3], [0, 1, 2, 3], [0], [0, 2], [2], [0, 1, 3], [1, 2, 3], [0, 1, 3], [0, 2], [1, 3],
]
const TOGETHER: Array[int] = [1, 2, 3, 5, 7] ## Layouts whose buttons go down as one.
const LAYOUTS: Dictionary[int, Array] = { ## By `RANGE_*`, for the player's left battler and the right one.
	0: [8, 9], 1: [4, 6], 2: [4, 6], 0x10: [4, 6], 4: [1, 1], 0x80: [1, 1], 8: [2, 7], 0x100: [6, 4], 0x40: [3, 3], 0x200: [10, 10], 0x20: [5, 5], 0x400: [11, 11],
}
const FIRST: Array[int] = [3, 1, 0, 2] ## Where the cursor starts, by who is there.
const CLEARED: Array = [ ## For a place not offered: what to add to its button's tiles, where, and the row its colours leave.
	[0x238, Rect2i(0, 11, 15, 7), 6], [0x235, Rect2i(17, 1, 15, 9), 12], [0x232, Rect2i(17, 11, 15, 7), 13], [0x23B, Rect2i(0, 1, 15, 9), 5],
]
const CLEARED_ROW: int = 14
const LINE: int = 0x2A4 ## The tile that joins the buttons that go together, which HeartGold does without.
const LINES: Array = [ ## Two places and what lies between them.
	[0, 2, Rect2i(15, 12, 2, 5)], [0, 3, Rect2i(2, 10, 11, 1)], [1, 2, Rect2i(19, 10, 11, 1)], [1, 3, Rect2i(15, 3, 2, 5)],
]
const ICONS: Dictionary[int, Vector2i] = {1: Vector2i(196, 56), 3: Vector2i(60, 56)}


static func layout_of(in_range: int, battler: int) -> int:
	return (LAYOUTS.get(in_range, [0, 0]) as Array)[battler >> 1]


static func joined(layout: int) -> Array: ## The areas of [constant LINE] in it.
	var places: Array = PLACES[layout]
	return LINES.filter(func(row: Array) -> bool: return layout in TOGETHER and row[0] in places and row[1] in places).map(func(row: Array) -> Rect2i: return row[2])
