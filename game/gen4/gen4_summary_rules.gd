class_name Gen4SummaryRules
extends RefCounted

## What a Pokémon's summary shows and lets the player do, apart from how either region draws it.

enum Page { INFO, MEMO, SKILLS, BATTLE, CONDITION, CONTEST, RIBBONS, EXIT }
enum Mode { NORMAL, LOCKED, SELECT, FEED, CHANGE } ## `SUMMARY_MODE_*`: SELECT chooses a move, FEED a Pokémon for a Poffin, and CHANGE shows what it did.
const CONTEST_PAGES: Array[int] = [Page.CONDITION, Page.CONTEST, Page.RIBBONS]
const EGG_PAGES: Array[int] = [Page.MEMO, Page.EXIT]
const MODE_PAGES: Dictionary = {
	Mode.SELECT: [Page.BATTLE, Page.CONTEST], Mode.FEED: [Page.CONDITION, Page.EXIT], Mode.CHANGE: [Page.CONDITION],
}
const CONTEST_HALL: int = 0x978 ## The flag of having been to one.
const PARTY: int = 6
const MOVES: int = 4
const LAST_MOVE: int = MOVES ## The place under the four, a new move's or the way out.
const MOST_HEARTS: int = 6
const HEART: int = 10 ## Points of appeal.
const EFFECT_ROW: int = 26
const FIRST_EFFECT_TEXT: int = 45 ## Before the first effect's, which is number 1.
const RIBBONS: int = 80
const RIBBON_ROW: int = 12
const RIBBONS_ACROSS: int = 4
const CONTEST_RIBBON: int = 33 ## The row of the first that Sinnoh's contests give.
const RIBBON_WORDS: Array = [[25, &"sinnoh"], [78, &"hoenn"], [123, &"contest"]] ## `MON_DATA_*` of a word's first bit.
const GIFT_RIBBON: int = 0x8000 ## Its description is one the giver chose.
const GIFT_TEXTS: int = 146
const DEX_NUMBERS: Dictionary = {&"heartgold": &"johtozukan"}
const DEX_NUMBERS_ELSEWHERE: StringName = &"pokezukan"
const FLAVORS: int = 5
const MOST: int = 255 ## Of a contest condition, of sheen and of friendship.
const SHEEN_STARS: int = 12


static func mode_of(how: Dictionary) -> Mode:
	if how.has("poffin"):
		return Mode.CHANGE
	if bool(how.get("feed", false)):
		return Mode.FEED
	if how.has("move"):
		return Mode.SELECT
	return Mode.LOCKED if bool(how.get("locked", false)) else Mode.NORMAL


static func pages(how: Dictionary, contests: bool) -> Array[int]: ## `PokemonSummaryScreen_FlagVisiblePages`, without what waits for a first visit to a contest hall.
	var mode: Mode = mode_of(how)
	var out: Array[int] = []
	out.assign(how.get("pages", MODE_PAGES.get(mode, Page.values())))
	if not contests and mode != Mode.FEED and mode != Mode.CHANGE:
		out = out.filter(func(page: int) -> bool: return page not in CONTEST_PAGES)
	return out


static func shown(all: Array[int], egg: bool) -> Array[int]:
	return all.filter(func(page: int) -> bool: return not egg or page in EGG_PAGES)


static func first_page(mode: Mode, egg: bool) -> int:
	match mode:
		Mode.SELECT:
			return Page.BATTLE
		Mode.FEED, Mode.CHANGE:
			return Page.CONDITION
	return Page.MEMO if egg else Page.INFO


static func turned(all: Array[int], egg: bool, from: int, by: int) -> int: ## The page [param by] of -1 or 1 leads to, round both ends.
	var page: int = from
	for turn: int in Page.size():
		page = posmod(page + by, Page.size())
		if page in shown(all, egg):
			return page
	return from


static func next_mon(list: Array, from: int, by: int, eggs: bool) -> int: ## `TryAdvancePartyMonIndex`: -1 past either end of [param list].
	var at: int = from + by
	while at >= 0 and at < list.size():
		var mon: Dictionary = list[at]
		if int(mon.get("species", 0)) != 0 and (eggs or not bool(mon.get("egg", false))):
			return at
		at += by
	return -1


static func moves_by_place(mon: Dictionary, wanted: int) -> Array: ## The four, 0 where there is none, then the one that wants a place.
	var out: Array = (mon["moves"] as Array).duplicate()
	out.resize(LAST_MOVE)
	out = out.map(func(move: Variant) -> int: return int(move) if move != null else 0)
	out.append(wanted)
	return out


static func next_move(moves: Array, from: int, by: int, last: int = LAST_MOVE) -> int: ## Round the known moves and [constant LAST_MOVE], which a smaller [param last] leaves out.
	var at: int = from
	while true:
		at = posmod(at + by, last + 1)
		if at == from or at == LAST_MOVE or at < moves.size() and int(moves[at]) != 0:
			break
	return at


static func is_hidden_move(data: GameData, move: int) -> bool: ## `Item_IsHMMove`
	for item: int in range(Gen4BagRules.FIRST_HM, Gen4Records.FIRST_TM + Gen4Records.TMHM_COUNT):
		if Gen4BagRules.machine_move(data, item) == move:
			return true
	return false


static func can_forget(data: GameData, move: int, wanted: int) -> bool: ## A hidden machine's move stays, but for the man who deletes moves: he has no other to put there.
	return wanted == 0 or not is_hidden_move(data, move)


static func hearts(files: Gen4Files, effect: int) -> int: ## `Contest_GetMoveEffectAppeal`
	var table: PackedByteArray = files.member(&"table/contest_effects")
	return clampi(table.decode_s16(effect * EFFECT_ROW + 4) / HEART, 0, MOST_HEARTS) if (effect + 1) * EFFECT_ROW <= table.size() else 0


static func contest_text(data: GameData, effect: int) -> String: ## `Contest_GetMoveEffectDescriptionMessageID`
	var texts: PackedStringArray = data.gen4_names(&"contest_effects")
	return texts[mini(FIRST_EFFECT_TEXT + effect, texts.size() - 1)]


static func sheen_stars(sheen: int) -> int:
	return SHEEN_STARS if sheen == MOST else (SHEEN_STARS << 8) / MOST * sheen >> 8


static func is_cured(mon: Dictionary) -> bool: ## `Pokemon_HasCuredPokerus`
	return int(mon["pokerus"]) & 0xF == 0 and int(mon["pokerus"]) & 0xF0 != 0


static func status(mon: Dictionary) -> int: ## A [enum Gen4PartyPanels.Status]; Pokérus only shows on one with nothing worse.
	var out: int = Gen4PartyPanels.status_icon(mon)
	return Gen4PartyPanels.Status.POKERUS if out == Gen4PartyPanels.Status.NONE and int(mon["pokerus"]) & 0xF != 0 else out


static func picture(data: GameData, mon: Dictionary) -> Array: ## [method Gen4Pics.of] a Pokémon as its record is.
	var species: int = int(mon["species"])
	if bool(mon["egg"]):
		return Gen4Pics.of(data, Gen4Pics.EGG, 0, Gen4Pics.Face.FRONT, false, int(species == Gen4Pics.MANAPHY))
	return Gen4Pics.of(data, species, Gen4Mon.gender(data, mon), Gen4Pics.Face.FRONT, Gen4Mon.is_shiny(mon), int(mon["form"]), int(mon["personality"]))


static func liked_flavor(mon: Dictionary) -> int: ## [constant FLAVORS] for a nature that likes them all the same.
	var out: int = FLAVORS
	for flavor: int in FLAVORS:
		if Gen4Mon.flavor_affinity(int(mon["personality"]), flavor) == 1:
			out = flavor
	return out


static func dex_number(data: GameData, state: Gen4State, species: int) -> int: ## The national number, or the region's until the player has the National Dex.
	var national: bool = bool((state.extra.get("dex", {}) as Dictionary).get("national", false))
	if national or Gen4Pics.is_added(species):
		return Gen4PokedexText.number(data, species, national)
	var numbers: PackedByteArray = data.gen4_files().member(DEX_NUMBERS.get(Gen4Layout.family(data.id), DEX_NUMBERS_ELSEWHERE), 0)
	return numbers.decode_u16(species * 2) if species * 2 + 1 < numbers.size() else 0


static func exp_filled(data: GameData, mon: Dictionary, width: int) -> int: ## Pixels of a bar [param width] long, on the way to the next level.
	var level: int = int(mon["level"])
	if level >= Gen4Mon.MAX_LEVEL:
		return 0
	var from: int = Gen4Mon.exp_for_level(data, int(mon["species"]), level)
	return Gen4PartyPanels.filled(int(mon["exp"]) - from, Gen4Mon.exp_for_level(data, int(mon["species"]), level + 1) - from, width)


# --- Ribbons --------------------------------------------------------------------------------------------------

static func ribbons(files: Gen4Files, mon: Dictionary) -> Array[int]: ## Rows of the ribbon table, in the order they are shown.
	var out: Array[int] = []
	for number: int in RIBBONS:
		if has_ribbon(mon, int(ribbon(files, number)["data"])):
			out.append(number)
	return out


static func ribbon(files: Gen4Files, number: int) -> Dictionary: ## `sRibbonData`
	var row: PackedByteArray = files.member(&"table/ribbons").slice(number * RIBBON_ROW, (number + 1) * RIBBON_ROW)
	if row.size() < RIBBON_ROW:
		return {"data": -1, "member": 0, "row": 0, "name": 0, "description": 0}
	return {
		"data": ribbon_data(files, row.decode_s32(0)), "member": row.decode_u16(4), "row": row.decode_u16(6), "name": row.decode_u16(8), "description": row.decode_u16(10),
	}


static func ribbon_data(files: Gen4Files, own: int) -> int: ## The cartridge's [param own] `MON_DATA_*` as [constant RIBBON_WORDS] counts them: Diamond's contests begin at 122.
	var table: PackedByteArray = files.member(&"table/ribbons")
	if table.size() < (CONTEST_RIBBON + 1) * RIBBON_ROW:
		return own
	var first: int = table.decode_s32(CONTEST_RIBBON * RIBBON_ROW)
	return own + int(RIBBON_WORDS[2][0]) - first if own >= first else own


static func has_ribbon(mon: Dictionary, data: int) -> bool: ## [param data] a `MON_DATA_*_RIBBON`.
	var words: Dictionary = mon.get("ribbons", {})
	for index: int in range(RIBBON_WORDS.size() - 1, -1, -1):
		if data >= int(RIBBON_WORDS[index][0]):
			return int(words.get(String(RIBBON_WORDS[index][1]), 0)) >> (data - int(RIBBON_WORDS[index][0])) & 1 != 0
	return false


static func ribbon_text(state: Gen4State, description: int) -> int: ## The entry of a ribbon's description; a gift's is kept in the save.
	if description & GIFT_RIBBON == 0:
		return description
	var gifts: Array = state.extra.get("special_ribbons", [])
	var slot: int = description & 0xFF
	return GIFT_TEXTS + (int(gifts[slot]) if slot < gifts.size() else 0)


## `ChangeSelectedRibbon`: [param from] is a place among the two rows shown and the rows scrolled past, [param by] a
## step along a row or down a column, and [param most] how many ribbons there are.
static func ribbon_moved(from: Vector2i, by: Vector2i, most: int) -> Vector2i:
	var place: int = from.x
	var top: int = from.y
	var first: int = top * RIBBONS_ACROSS
	var last_place: int = most % RIBBONS_ACROSS + RIBBONS_ACROSS - 1
	if by.x > 0 and place % RIBBONS_ACROSS < RIBBONS_ACROSS - 1 and first + place + 1 < most:
		place += 1
	elif by.x < 0 and place % RIBBONS_ACROSS > 0:
		place -= 1
	elif by.y > 0 and place < RIBBONS_ACROSS:
		if first + place + RIBBONS_ACROSS < most:
			place += RIBBONS_ACROSS
		elif most > RIBBONS_ACROSS and most % RIBBONS_ACROSS != 0:
			place = last_place
	elif by.y > 0 and first + RIBBONS_ACROSS * 2 < most:
		top += 1
		if first + RIBBONS_ACROSS + place >= most:
			place = last_place
	elif by.y < 0 and place >= RIBBONS_ACROSS:
		place -= RIBBONS_ACROSS
	elif by.y < 0 and top > 0:
		top -= 1
	return Vector2i(place, top)


# --- Poffins --------------------------------------------------------------------------------------------------

## `PoffinCase_UpdateMonContestStats`: [param poffin] is spicy, dry, sweet, bitter, sour and smooth. Answers which of
## the five conditions rose.
static func feed(mon: Dictionary, poffin: Array) -> Array[int]:
	var contest: Array = mon["contest"]
	var raised: Array[int] = []
	for index: int in mini(poffin.size(), contest.size()):
		var points: float = float(poffin[index])
		var liking: int = Gen4Mon.flavor_affinity(int(mon["personality"]), index) if index < FLAVORS else 0
		var before: int = int(contest[index])
		contest[index] = mini(before + int(points * (1.0 + 0.1 * liking) + 0.0001), MOST)
		if index < FLAVORS and int(contest[index]) != before:
			raised.append(index)
	mon["friendship"] = mini(int(mon["friendship"]) + 1, MOST)
	return raised
