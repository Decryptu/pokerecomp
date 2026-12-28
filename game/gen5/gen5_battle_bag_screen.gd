class_name Gen5BattleBagScreen
extends Gen4BattleBagScreen

## The bag on the lower screen of a battle in Generation 5 (`select_bag_main.c`): each button has a map of its own, and
## goes down by the colours it is drawn in.

enum File { TILES, COLOURS, BACK, PAGES, BUTTONS } ## The members of [constant ARCHIVE]; the sequels have Black 2's colours after the others'.
enum Sheet { HEALTH, STATUS, BALLS, BATTLE, ITEM, PREVIOUS, NEXT, CANCEL, USE }
enum Word { NO_AIM = 44, NO_ROOM, OUT_OF_SIGHT = 47, NOT_CHARGED = 49, NOT_NOW, NO_FOCUS, DEVICE } ## Of the `battle_bag` bank.
const LOOKS_HERE: Array = [Vector2i.ZERO, Vector2i.ZERO, Vector2i.ZERO, Vector2i.ZERO]
const PRESSED: Array[int] = [0]
const KINDS_HERE: Dictionary = {
	&"health": [Vector2i(16, 8), Sheet.HEALTH, LOOKS_HERE, PRESSED], &"status": [Vector2i(16, 8), Sheet.STATUS, LOOKS_HERE, PRESSED],
	&"balls": [Vector2i(16, 8), Sheet.BALLS, LOOKS_HERE, PRESSED], &"battle": [Vector2i(16, 8), Sheet.BATTLE, LOOKS_HERE, PRESSED],
	&"item": [Vector2i(16, 6), Sheet.ITEM, LOOKS_HERE, PRESSED], &"previous": [Vector2i(5, 5), Sheet.PREVIOUS, LOOKS_HERE, PRESSED],
	&"next": [Vector2i(5, 5), Sheet.NEXT, LOOKS_HERE, PRESSED], &"cancel": [Vector2i(5, 5), Sheet.CANCEL, LOOKS_HERE, PRESSED],
	&"use": [Vector2i(25, 5), Sheet.USE, LOOKS_HERE, PRESSED],
}
const USE_HERE: Array = [Rect2i(8, 152, 200, 40), Vector2i(1, 19), &"use", Rect2i(6, 156, 204, 40)]
const CANCEL_HERE: Array = [Rect2i(216, 152, 40, 40), Vector2i(27, 19), &"cancel", Rect2i(216, 154, 40, 40)]
const SCREENS_HERE: Dictionary = {
	&"menu": {
		"origin": Vector2i(0, 0), "ways": [[0, 1, 0, 2], [0, 4, 1, 3], [2, 3, 0, 2], [2, 5, 1, 3], [1, 4, 4, 5], [BACK | 3, 5, 4, 5]],
		"buttons": [
			[Rect2i(0, 8, 128, 64), Vector2i(0, 1), &"health", Rect2i(-2, 12, 132, 60)], [Rect2i(0, 80, 128, 64), Vector2i(0, 10), &"status", Rect2i(-2, 84, 132, 60)],
			[Rect2i(128, 8, 128, 64), Vector2i(16, 1), &"balls", Rect2i(126, 12, 132, 60)], [Rect2i(128, 80, 128, 64), Vector2i(16, 10), &"battle", Rect2i(126, 84, 132, 60)],
			USE_HERE, CANCEL_HERE,
		],
	},
	&"pocket": {
		"origin": Vector2i(32, 0),
		"ways": [[0, 2, 0, 1], [1, 3, 0, 1], [0, 4, 2, 3], [1, 5, 2, 3], [2, 8, 4, 5], [3, 8, 4, 5], [6, 6, 6, 6], [7, 7, 7, 7], [BACK | 5, 8, 8, 8]],
		"buttons": [
			[Rect2i(0, 8, 128, 48), Vector2i(0, 1), &"item", Rect2i(-2, 5, 132, 54)], [Rect2i(128, 8, 128, 48), Vector2i(16, 1), &"item", Rect2i(126, 5, 132, 54)],
			[Rect2i(0, 56, 128, 48), Vector2i(0, 7), &"item", Rect2i(-2, 53, 132, 54)], [Rect2i(128, 56, 128, 48), Vector2i(16, 7), &"item", Rect2i(126, 53, 132, 54)],
			[Rect2i(0, 104, 128, 48), Vector2i(0, 13), &"item", Rect2i(-2, 101, 132, 54)], [Rect2i(128, 104, 128, 48), Vector2i(16, 13), &"item", Rect2i(126, 101, 132, 54)],
			[Rect2i(0, 152, 40, 40), Vector2i(0, 19), &"previous"], [Rect2i(40, 152, 40, 40), Vector2i(5, 19), &"next"], CANCEL_HERE,
		],
	},
	&"use": {"origin": Vector2i(0, 32), "ways": [[0, 0, 0, 1], [1, 1, 0, 1]], "buttons": [USE_HERE, CANCEL_HERE]},
}
const CONTROL_ROW: int = 1 ## The first of the three that a button's looks take,
const ITEM_ROW: int = 4 ## for those with an item or a pocket too.
const CONTROLS: Array[StringName] = [&"previous", &"next", &"cancel", &"use"]
const WORDS_ROW: int = 12
const WORDS_INKS := Vector3i(15, 2, 0)
const OWN_ROWS: int = 11
const LABELS: Array = [[0, 1], [2, 3], [7], [6]]
const PLACES_HERE: Dictionary = {
	&"last": Vector2i(36, 180), &"last_label": Rect2i(6, 21, 18, 2), &"use_label": Rect2i(8, 21, 11, 2), &"pocket_line": 1, &"button_line": 1,
	&"page": Rect2i(21, 20, 5, 3), &"count": Vector2i(5, 3),
}
const ICONS_HERE: Array[Vector2i] = [Vector2i(36, 45), Vector2i(164, 45), Vector2i(36, 93), Vector2i(164, 93), Vector2i(36, 141), Vector2i(164, 141)]
const MESSAGE_HERE := Rect2i(1, 19, 30, 4)
const LENT: Array = [4, 30] ## Poké Balls, for the lesson.
const FINGER_ROW: int = 9
const POCKETS: Array[int] = [Gen5Bag.Pocket.ITEMS, Gen5Bag.Pocket.MEDICINE, Gen5Bag.Pocket.BERRIES]

var _fight: Gen5Battle
var _asked: Dictionary


func _init(over: Gen4Page, with: Gen4State, request: Dictionary, keys: bool) -> void:
	_asked = request
	super(over, with, request["battler"], keys)


func _dressed() -> Gen4BattleSkin:
	return Gen5BattleSkin.new(page, state)


func _join() -> void:
	_fight = (page as Gen5BattlePage).battle
	kinds = KINDS_HERE
	screens = SCREENS_HERE
	places = PLACES_HERE
	icons = ICONS_HERE
	labels = LABELS
	message_area = MESSAGE_HERE
	inks = [WORDS_INKS, WORDS_INKS]
	rows = [WORDS_ROW, WORDS_ROW]
	var later: int = int(Gen5Layout.family(data.id) == Gen5Layout.SECOND)
	for button: int in Sheet.size():
		sheets.append(Nds2d.screen(files.unpacked(ARCHIVE, File.BUTTONS + later + button)))
	for layer: Array in [[Layer.BACK, File.BACK, 3], [Layer.BUTTONS, File.PAGES, 2]]:
		surface.layer(layer[0]).load_tiles(files, ARCHIVE, File.TILES)
		surface.layer(layer[0]).load_map(files, ARCHIVE, int(layer[1]) + later)
		surface.set_priority(layer[0], layer[2])
	surface.colours.load(files, ARCHIVE, File.COLOURS + int(data.id == &"black2"), 0, OWN_ROWS)
	surface.colours.put(Gen5Font.colours_of(data, Gen5Font.Colours.TALK), WORDS_ROW * Gen4Palette.ROW)
	if _lesson():
		_memory = {}
		pocket = 0
		_finger = Gen5BattleFinger.new(page, FINGER_ROW, Gen5BattleFinger.ON_BAG)


func pick() -> int:
	if not _asked.get("only_balls", false):
		return await super()
	pocket = Pocket.BALLS
	_open(&"pocket", _place().y)
	await fade(true)
	var item: int = await _browse()
	await shut()
	return item


func _lesson() -> bool:
	return _fight.type == Gen5BattleIds.TUTORIAL


func _carried() -> Array: ## All but what the others are about to use.
	if _lesson():
		return [LENT]
	var out: Array = []
	for from: int in POCKETS:
		for row: Array in Gen4Bag.contents(state, from):
			var left: int = int(row[1]) - (_asked["reserved"] as Array).count(int(row[0]))
			if left > 0:
				out.append([int(row[0]), left])
	return out


func row_of(button: int, look: Look) -> int:
	var first: int = CONTROL_ROW if _buttons[button][Part.KIND] in CONTROLS else ITEM_ROW
	return first + (2 if button in off else int(look == Look.DOWN))


func past_edge(way: int) -> int: ## The pages turn at the sides.
	if _screen != &"pocket" or cursor.at >= PAGE or Gen4BattleCursor.WAYS[way] not in [PokeButton.LEFT, PokeButton.RIGHT]:
		return NOTHING
	return PREVIOUS if Gen4BattleCursor.WAYS[way] == PokeButton.LEFT else NEXT


func _after_turn(_button: int) -> int:
	return cursor.at


func for_pokemon() -> bool: ## All but a ball and what gets one away asks for whom it is.
	return pocket != Pocket.BALLS


func aims(item: int) -> bool:
	return for_pokemon() and not _gets_away(item)


func _gets_away(item: int) -> bool:
	return int(data.item(item)["battle_usage"]) == Gen5BattleBag.ESCAPE


func _why_not(item: int) -> String: ## `BattleBagMain_CheckUse`
	if pocket == Pocket.BALLS and not _lesson() and _no_ball() >= 0:
		return _texts[_no_ball()]
	return _texts[Word.NOT_NOW] if _gets_away(item) and _fight.type != Gen5BattleIds.WILD else ""


func _no_ball() -> int: ## Why none can be thrown, or -1.
	if not bool(_asked.get("first", true)):
		return Word.NO_FOCUS
	if state.free_box() < 0 and state.party.size() >= Gen5BattleIds.PARTY_SIZE:
		return Word.NO_ROOM
	var wild: bool = _fight.type == Gen5BattleIds.WILD
	if wild and range(1, _fight.places.size(), 2).filter(func(place: int) -> bool: return _fight.places[place] != Gen5BattleIds.NOBODY).size() > 1:
		return Word.NO_AIM
	if wild and bool(_asked.get("foe_hidden", false)):
		return Word.OUT_OF_SIGHT
	return Word.DEVICE if bool(_fight.setup.get("no_ball", false)) else NOTHING


func _draw_plates() -> void:
	pass
