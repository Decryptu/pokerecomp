class_name Gen4HeartGoldStartMenuRules
extends RefCounted

## Which icons HeartGold's START menu has, where they stand and how the cursor goes among them
## (`start_menu.c`, `overlay_27`). A menu is a list of actions by place: four rows of the first column,
## four of the second, then this project's own rows, `&""` where nothing stands.

enum Kind { NORMAL, SAFARI, CONTEST, PARK, PARTNERS, UNION, CLUB }

const PLACES: Dictionary = {
	Kind.NORMAL: [&"pokedex", &"pokemon", &"bag", &"pokegear", &"trainer", &"save", &"options"],
	Kind.SAFARI: [&"retire", &"pokedex", &"pokemon", &"bag", &"pokegear", &"trainer", &"options"],
	Kind.CONTEST: [&"retire", &"pokedex", &"pokemon", &"pokegear", &"trainer", &"options"],
	Kind.PARK: [&"retire", &"pokedex", &"pokemon", &"pokegear", &"trainer", &"options"],
	Kind.PARTNERS: [&"pokemon", &"trainer", &"options"],
	Kind.UNION: [&"pokedex", &"pokemon", &"bag", &"pokegear", &"trainer", &"options"],
	Kind.CLUB: [&"pokemon", &"bag", &"pokegear", &"trainer", &"options"],
}
const GIVEN: Dictionary = { ## The flag each waits for (`FieldSystem_ShouldDrawStartMenuIcon`).
	&"pokedex": 0x6B, &"pokemon": 0x6A, &"bag": 0x11B, &"pokegear": 0x9C, &"trainer": 0x11C, &"save": 0x11D, &"options": 0x11E,
}
const CHECKED_SCRIPTS: Array[Vector2i] = [Vector2i(2800, 2999), Vector2i(7000, 8799), Vector2i(10000, 10149)] ## Items lying about and what is not a person, from and to.
const CHECKED_LOOKS: Array[Vector2i] = [ ## Sprites of things.
	Vector2i(0x54, 0x57), Vector2i(0xB7, 0xB7), Vector2i(0xD2, 0xD2), Vector2i(0xEA, 0xEA), Vector2i(0xFB, 0x101), Vector2i(0x106, 0x106),
	Vector2i(0x11F, 0x124), Vector2i(0x15D, 0x15E), Vector2i(0x178, 0x178), Vector2i(0x17B, 0x17D), Vector2i(0x18C, 0x194), Vector2i(0x196, 0x196),
	Vector2i(0x199, 0x19D),
]
const ANGLERS: Array[int] = [0xBC, 0xBD] ## The player's own look with a rod.
const WATCHED: int = 3 ## The trainer type of what is only looked at.
const CONTEST: int = 0x993 ## `FLAG_SYS_BUG_CONTEST_ACTIVE`
const CLUBS: Array[int] = [4, 5] ## The Colosseum's rooms.
const PARTNER_ROOM: int = 271 ## The Battle Tower's, among the maps.
const ROWS: int = 4
const OWN: int = 2 * ROWS ## The first place that is not the cartridge's.
const LAST_ROW: int = 2 ## Of the second column, whose fourth icon is never chosen.


static func kind(state: Gen4State, map: int) -> Kind: ## `ov27_0225BD50`
	if state.flag(Gen4FieldFlags.SAFARI):
		return Kind.SAFARI
	if state.flag(CONTEST):
		return Kind.CONTEST
	if state.flag(Gen4FieldFlags.PARKS[&"heartgold"]):
		return Kind.PARK
	if map == Gen4FieldPuzzleUnion.MAPS[&"heartgold"]:
		return Kind.UNION
	if map in CLUBS:
		return Kind.CLUB
	return Kind.PARTNERS if map == PARTNER_ROOM else Kind.NORMAL


static func places(state: Gen4State, map: int) -> Array[StringName]:
	var out: Array[StringName] = []
	for action: StringName in PLACES[kind(state, map)]:
		out.append(action if not GIVEN.has(action) or state.flag(GIVEN[action]) else &"")
	out.resize(OWN)
	return out


static func first(menu: Array[StringName], wanted: StringName) -> int: ## Where the cursor opens: where it stood, or on the first icon.
	var at: int = menu.find(wanted) if wanted != &"" else -1
	while at < 0 or menu[at] == &"":
		at += 1
	return at


## `ov27_0225B0C4`: up and down go round a column, left and right to the same row of the next one.
static func moved(menu: Array[StringName], at: int, way: Vector2i) -> int:
	if way.y != 0:
		var from: int = _column(at) * ROWS
		var count: int = ROWS if at < OWN else menu.size() - OWN
		var to: int = at
		for turn: int in count:
			to = from + posmod(to - from + way.y, count)
			if menu[to] != &"":
				return to
	elif way.x != 0:
		return _across(menu, at, way.x)
	return at


static func _across(menu: Array[StringName], at: int, way: int) -> int: ## Past a column with nothing in that row.
	var column: int = _column(at)
	var row: int = at - column * ROWS
	for turn: int in 2:
		column = posmod(column + way, 3)
		var to: int = column * ROWS + mini(row % ROWS, LAST_ROW if column == 1 else ROWS - 1)
		if column == 2:
			to = OWN + mini(row, menu.size() - OWN - 1)
		if menu[to] != &"":
			return to
	return at


static func _column(at: int) -> int:
	return mini(at / ROWS, 2)


static func registered(state: Gen4State, map: int, which: int) -> int: ## The item on that button, 0 while the button is not shown.
	return int(state.registered[which]) if kind(state, map) in [Kind.NORMAL, Kind.SAFARI] and which < state.registered.size() else 0


## What the A button is said to do (`ov27_0225A594`), one of [enum Gen4HeartGoldLowerMenuButtons.Says]:
## [param before] stays while a script runs without a message box.
static func says(field: Gen4Field, boxed: bool, free: bool, before: int) -> int:
	if boxed:
		return Gen4HeartGoldLowerMenuButtons.Says.NEXT
	if not free:
		if field.player.body.gfx in ANGLERS:
			return Gen4HeartGoldLowerMenuButtons.Says.FISHING
		if before >= 0 and before != Gen4HeartGoldLowerMenuButtons.Says.NEXT:
			return before
	var who: Gen4Object = field.input.facing_object()
	if who == null or who.trainer == WATCHED or _among(CHECKED_SCRIPTS, who.script_id) or _among(CHECKED_LOOKS, who.gfx):
		return Gen4HeartGoldLowerMenuButtons.Says.CHECK
	return Gen4HeartGoldLowerMenuButtons.Says.TALK


static func _among(spans: Array[Vector2i], number: int) -> bool:
	return spans.any(func(span: Vector2i) -> bool: return number >= span.x and number <= span.y)
