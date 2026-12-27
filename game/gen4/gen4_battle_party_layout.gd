class_name Gen4BattlePartyLayout
extends RefCounted

## What stands where on the battle's party screens (`battle_party_buttons.c`, `battle_party_sprites.c`), as
## [Gen4BattleSubScreen] reads buttons, kinds of button and the cursor's neighbours.

const ARCHIVE: StringName = &"b_plist_gra"
enum Member { FIRST_SHEET = 20, SECOND_SHEET, TILES, COLOURS, HEARTS }
const BACK: int = Gen4BattleCursor.PREVIOUS
const HOPS: Array[int] = [-4, 2, 2]
const SLOT_HOPS: Array[int] = [-3, 1, 2]
const STILL: Array[int] = []
const KINDS: Dictionary = {
	&"fighter": [Vector2i(16, 6), 0, [Vector2i(0, 0), Vector2i(0, 6), Vector2i(0, 12), Vector2i(0, 18)], SLOT_HOPS],
	&"other": [Vector2i(16, 6), 0, [Vector2i(16, 0), Vector2i(16, 6), Vector2i(16, 12), Vector2i(16, 18)], SLOT_HOPS],
	&"cancel": [Vector2i(5, 5), 0, [Vector2i(26, 24), Vector2i(26, 29), Vector2i(26, 34), Vector2i(26, 39)], HOPS],
	&"confirm": [Vector2i(26, 5), 0, [Vector2i(0, 24), Vector2i(0, 29), Vector2i(0, 34)], HOPS],
	&"page": [Vector2i(13, 5), 0, [Vector2i(0, 39), Vector2i(0, 44), Vector2i(13, 39), Vector2i(13, 44)], HOPS],
	&"previous": [Vector2i(5, 5), 0, [Vector2i(0, 49), Vector2i(5, 49), Vector2i(10, 49), Vector2i(15, 49)], HOPS],
	&"next": [Vector2i(5, 5), 0, [Vector2i(0, 54), Vector2i(5, 54), Vector2i(10, 54), Vector2i(15, 54)], HOPS],
	&"contest": [Vector2i(9, 5), 0, [Vector2i(20, 49), Vector2i(20, 54), Vector2i(20, 59)], HOPS],
	&"place": [Vector2i(5, 2), 0, [Vector2i(0, 59), Vector2i(5, 59), Vector2i(10, 59)], STILL],
	&"shift": [Vector2i(32, 17), 1, [Vector2i(0, 0), Vector2i(0, 17), Vector2i(0, 34)], HOPS],
	&"move": [Vector2i(16, 6), 1, [Vector2i(0, 51), Vector2i(16, 51), Vector2i(0, 57), Vector2i(16, 57)], HOPS],
}
const CANCEL: Array = [Rect2i(216, 152, 40, 40), Vector2i(27, 19), &"cancel"]
const PREVIOUS: Array = [Rect2i(0, 152, 40, 40), Vector2i(0, 19), &"previous"]
const NEXT: Array = [Rect2i(40, 152, 40, 40), Vector2i(5, 19), &"next"]
const PAGE: Array = [Rect2i(96, 152, 104, 40), Vector2i(12, 19), &"page"]
const CONTEST: Array = [Rect2i(184, 0, 72, 40), Vector2i(23, 0), &"contest", Rect2i(192, 8, 56, 16)]
const FIRST: Array = [Rect2i(0, 48, 128, 48), Vector2i(0, 6), &"move"]
const SECOND: Array = [Rect2i(128, 48, 128, 48), Vector2i(16, 6), &"move"]
const THIRD: Array = [Rect2i(0, 96, 128, 48), Vector2i(0, 12), &"move"]
const FOURTH: Array = [Rect2i(128, 96, 128, 48), Vector2i(16, 12), &"move"]
const SCREENS: Dictionary = { ## `maps` are those under the buttons and behind them.
	&"party": {
		"maps": [1, 0], "ways": [[6, 2, 6, 1], [4, 3, 0, 2], [0, 4, 1, 3], [1, 5, 2, 4], [2, 1, 3, 5], [3, 6, 4, 6], [5, 0, 5, 0]],
		"buttons": [
			[Rect2i(0, 0, 128, 48), Vector2i(0, 0), &"fighter"], [Rect2i(128, 8, 128, 48), Vector2i(16, 1), &"other"],
			[Rect2i(0, 48, 128, 48), Vector2i(0, 6), &"other"], [Rect2i(128, 56, 128, 48), Vector2i(16, 7), &"other"],
			[Rect2i(0, 96, 128, 48), Vector2i(0, 12), &"other"], [Rect2i(128, 104, 128, 48), Vector2i(16, 13), &"other"], CANCEL,
		],
	},
	&"select": {
		"maps": [19, 18], "ways": [[0, BACK | 1, 0, 0], [0, 1, 1, 2], [0, 2, 1, 3], [0, 3, 2, 3]],
		"buttons": [[Rect2i(8, 8, 240, 136), Vector2i(1, 1), &"shift"], [Rect2i(0, 152, 104, 40), Vector2i(0, 19), &"page"], [Rect2i(104, 152, 104, 40), Vector2i(13, 19), &"page"], CANCEL],
	},
	&"summary": {"maps": [5, 4], "ways": [[0, 0, 0, 1], [1, 1, 0, 2], [2, 2, 1, 3], [3, 3, 2, 3]], "buttons": [PREVIOUS, NEXT, PAGE, CANCEL]},
	&"moves": {
		"maps": [3, 2], "buttons": [FIRST, SECOND, THIRD, FOURTH, PREVIOUS, NEXT, PAGE, CANCEL],
		"ways": [[0, 2, 0, 1], [1, 3, 0, 1], [0, BACK | 4, 2, 3], [1, BACK | 7, 2, 3], [2, 4, 4, 5], [2, 5, 4, 6], [3, 6, 5, 7], [3, 7, 6, 7]],
	},
	&"about": {
		"maps": [7, 6], "ways": [[0, 2, 0, 1], [1, 3, 0, 4], [0, 2, 2, 3], [1, 3, 2, 4], [4, 4, BACK | 3, 4]],
		"buttons": [
			[Rect2i(88, 152, 40, 16), Vector2i(11, 19), &"place", Rect2i(92, 157, 32, 8)], [Rect2i(128, 152, 40, 16), Vector2i(16, 19), &"place", Rect2i(132, 157, 32, 8)],
			[Rect2i(88, 168, 40, 16), Vector2i(11, 21), &"place", Rect2i(92, 173, 32, 8)], [Rect2i(128, 168, 40, 16), Vector2i(16, 21), &"place", Rect2i(132, 173, 32, 8)], CANCEL,
		],
	},
	&"restore": {"maps": [9, 8], "ways": [[0, 2, 0, 1], [1, 3, 0, 1], [0, 4, 2, 3], [1, 4, 2, 3], [BACK | 3, 4, 4, 4]], "buttons": [FIRST, SECOND, THIRD, FOURTH, CANCEL]},
	&"learn": {
		"maps": [11, 10], "ways": [[5, 2, 0, 1], [5, 3, 0, 1], [0, 4, 2, 3], [1, 6, 2, 3], [2, 4, 4, 6], [5, BACK | 1, 0, 5], [3, 6, 4, 6]],
		"buttons": [FIRST, SECOND, THIRD, FOURTH, [Rect2i(64, 144, 128, 48), Vector2i(8, 18), &"move"], CONTEST, CANCEL],
	},
	&"confirm": {"maps": [15, 14], "ways": [[1, 0, 0, 2], [1, BACK | 2, 0, 1], [1, 2, 0, 2]], "buttons": [[Rect2i(0, 152, 208, 40), Vector2i(0, 19), &"confirm"], CONTEST, CANCEL]},
}
const CONTEST_MAPS: Dictionary = {&"learn": [13, 12], &"confirm": [17, 16]} ## While the moves are told as contests have them.
enum Text {
	CHOOSE = 6, USE_ON, PP_LABEL = 14, SHIFT, MALE, FEMALE, SUMMARY, CHECK_MOVES, NO_ITEM, LEVEL = 23, NEXT_LEVEL = 25, HP = 28, ATTACK = 32, DEFENSE = 34, SP_ATTACK = 36, SP_DEFENSE = 38, SPEED = 40,
	POWER = 48, DASHES = 50, ACCURACY = 51, CATEGORY = 53, PHYSICAL, STATUS, SPECIAL, APPEAL, FORGET, GIVE_UP, HIDDEN_MOVE,
	IN_BATTLE = 76, NO_ENERGY, TRAPPED, EGG, PARTNERS, NO_EFFECT, HP_RESTORED, POISON, PARALYSIS, BURN, THAWED, PP_RESTORED, REVIVED, HEALTHY, CONFUSION, INFATUATION, WOKE, ALREADY_CHOSEN, WHICH_MOVE, EMBARGO,
} ## Of the `battle_party` bank.
const CURES: Dictionary = {
	&"heal_sleep": Text.WOKE, &"heal_poison": Text.POISON, &"heal_burn": Text.BURN, &"heal_freeze": Text.THAWED, &"heal_paralysis": Text.PARALYSIS, &"heal_confusion": Text.CONFUSION,
	&"heal_attract": Text.INFATUATION,
}


static func contests_among(buttons: Array) -> int: ## The one that tells of contests, or -1.
	return buttons.find_custom(func(button: Array) -> bool: return button[Gen4BattleSubScreen.Part.KIND] == CONTEST[Gen4BattleSubScreen.Part.KIND])
