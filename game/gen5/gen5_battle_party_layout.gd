class_name Gen5BattlePartyLayout
extends RefCounted

## What stands where on Generation 5's party screens in battle (`select_party_list_cursor.c`): Generation 4's, with other
## maps, a narrower button to shift and cursors that say themselves how wide they are.

const Text := Gen4BattlePartyLayout.Text
const Part := Gen4BattleSubScreen.Part
const Kind := Gen4BattleSubScreen.Kind
enum Member { FIRST_SHEET = 16, SECOND_SHEET, TILES, COLOURS, COLOURS_BLACK2 }
const MAPS: Dictionary = {&"select": [15, 14], &"confirm": [13, 12]}
const SHIFT: Array = [Rect2i(52, 24, 152, 108), Vector2i(0, 1), &"shift", Rect2i(46, 22, 164, 116)]
const SHIFT_SIZE := Vector2i(30, 17)
const HOPS: Array[int] = [0]
const CURSORS: Dictionary = { ## From where a button is touched.
	&"fighter": Rect2i(-2, -1, 4, 2), &"other": Rect2i(-2, -1, 4, 2), &"previous": Rect2i(-2, 4, -4, -4), &"next": Rect2i(-2, 4, -4, -4), &"place": Rect2i(-6, -8, 12, 16),
}
const WORDS: Dictionary[int, int] = { ## Generation 4's texts as this one numbers them.
	Text.CHOOSE: 6, Text.USE_ON: 7, Text.PP_LABEL: 20, Text.SHIFT: 21, Text.MALE: 22, Text.FEMALE: 23, Text.SUMMARY: 24, Text.CHECK_MOVES: 25, Text.NO_ITEM: 30,
	Text.LEVEL: 33, Text.NEXT_LEVEL: 35, Text.HP: 38, Text.ATTACK: 42, Text.DEFENSE: 44, Text.SP_ATTACK: 46, Text.SP_DEFENSE: 48, Text.SPEED: 50, Text.POWER: 58,
	Text.DASHES: 60, Text.ACCURACY: 61, Text.CATEGORY: 63, Text.PHYSICAL: 64, Text.STATUS: 65, Text.SPECIAL: 66, Text.FORGET: 68, Text.GIVE_UP: 69, Text.HIDDEN_MOVE: 70,
	Text.IN_BATTLE: 86, Text.NO_ENERGY: 87, Text.EGG: 89, Text.PARTNERS: 90, Text.NO_EFFECT: 91, Text.ALREADY_CHOSEN: 103, Text.WHICH_MOVE: 104, Text.EMBARGO: 105,
}
enum Word { NEXT_FIGHTER = 9, FAINTED = 26, FIGHTS, CHOSEN } ## What only this generation says.

static var _screens: Dictionary = {}


static func screens() -> Dictionary:
	if _screens.is_empty():
		_screens = Gen4BattlePartyLayout.SCREENS.duplicate(true)
		for which: StringName in _screens:
			_screens[which]["maps"] = MAPS.get(which, _screens[which]["maps"])
			_screens[which]["buttons"] = (_screens[which]["buttons"] as Array).map(_button)
	return _screens


static func _button(row: Array) -> Array:
	if row[Part.KIND] == SHIFT[Part.KIND]:
		return SHIFT
	var by: Rect2i = CURSORS.get(row[Part.KIND], Rect2i())
	var touch: Rect2i = row[Part.TOUCH]
	return row.slice(0, Part.CURSOR) + [Rect2i(touch.position + by.position, touch.size + by.size)]


static func kinds() -> Dictionary:
	var out: Dictionary = Gen4BattlePartyLayout.KINDS.duplicate(true)
	for kind: StringName in out:
		if not (out[kind][Kind.HOPS] as Array).is_empty():
			out[kind][Kind.HOPS] = HOPS
	out[&"shift"][Kind.SIZE] = SHIFT_SIZE
	return out
