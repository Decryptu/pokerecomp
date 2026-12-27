class_name Gen4PokedexText
extends RefCounted

## The words of the Pokédex (`pokedex_text.c`): its own message bank, and what it says of a species in any of
## the languages its entries come in. Species 0 stands for one that was only seen.

enum Entry {
	SEEN = 0, OBTAINED = 1, SWITCH = 5, SEARCH = 7, HEIGHT = 9, WEIGHT = 10, MALE = 13, FEMALE = 14, WEST_SEA = 15, PLANT_CLOAK = 17, ONE_FORM = 20,
	ENGLISH = 22, CHECK = 29, NEXT = 33, BACK = 34, AREA_UNKNOWN = 35, MORNING = 36, CHORUS = 41, PAN = 42, HEIGHT_CHECK = 43, WEIGHT_CHECK = 44,
	HEIGHT_BUTTON = 45, WEIGHT_BUTTON = 46, NAME = 47, TYPE = 48, FORM = 49, ORDER = 50, OK = 51, DASH = 53, ABC = 54, NORMAL = 64, NUMERICAL = 81,
	BY_NAME = 87, BY_TYPE = 88, BY_BODY = 89, BY_ORDER = 90, NONE_FOUND = 93, SEARCHING = 94, PLAYER_HEIGHT = 95, PLAYER_WEIGHT = 97, NO_NAME = 99,
	NO_NUMBER = 100, ANOTHER_FORM = 101, INFO = 102, QUIT = 107, CANCEL = 108, RESULTS = 109, REGISTERED = 110, NORMAL_FORME = 111, LAND_FORME = 115,
	ALTERED_FORME = 117, ROTOM = 119, JAPANESE = 125, NO_LETTERS = 126, NO_TYPE = 127,
} ## Of Platinum's bank.
const BANKS: Dictionary[StringName, int] = {&"diamond": 614, &"platinum": 697, &"heartgold": 802}
const DIAMOND_LACKS: Array[Vector2i] = [Vector2i(101, 1), Vector2i(125, 11)] ## From an entry on, how much earlier Diamond and Pearl have it.
const GIRATINA: int = 487
const ACROSS: int = 32 ## Letters to a line of a mod's entry.
const ALTERED_SIZE: Dictionary[StringName, Array] = {&"platinum": [710, 708], &"heartgold": [815, 813]} ## Banks of heights and weights.
const ORDER: Array[int] = [2, 3, 5, 4, 7, 1] ## The languages of the buttons, the game's own first.
const NAMES: Dictionary[StringName, Array] = {&"platinum": [712, 713, 714, 715, 716, 717], &"heartgold": [817, 818, 819, 820, 821, 822]} ## By [constant ORDER].
const CATEGORIES: Dictionary[StringName, Array] = {&"platinum": [718, 719, 720, 721, 722, 723], &"heartgold": [823, 824, 825, 826, 827, 828]}
const ENTRIES: Dictionary[StringName, Array] = {&"platinum": [0, 701, 702, 703, 704, 705], &"heartgold": [0, 806, 807, 808, 809, 810]}
const DIAMOND_ENTRIES: int = 617 ## Diamond and Pearl have only the species of trades in other languages: six languages to a species.
const DIAMOND_NAMES: int = 622
const DIAMOND_CATEGORIES: int = 623
const LANGUAGE_NAMES: Dictionary[int, int] = {2: 22, 3: 23, 5: 24, 4: 25, 7: 26, 1: 125} ## The entry that names each one's Pokédex.


static func texts(data: GameData) -> PackedStringArray:
	return data.gen4_text(BANKS[Gen4Layout.family(data.id)])


static func say(data: GameData, entry: int) -> String: ## One of Sinnoh's [enum Entry].
	var at: int = entry
	if Gen4Layout.family(data.id) == &"diamond":
		if entry == Entry.NO_NUMBER:
			return "---"
		for later: Vector2i in DIAMOND_LACKS:
			if entry >= later.x:
				at = entry - later.y
	return texts(data)[at]


static func number(data: GameData, species: int, national: bool) -> int: ## A mod's species are counted on from the cartridge's last.
	if Gen4Pics.is_added(species):
		return Gen4PokedexOrder.members(data.gen4_files(), Gen4PokedexOrder.NATIONAL if national else Gen4PokedexOrder.REGIONAL).find(species) + 1
	if national:
		return species
	if Gen4Layout.family(data.id) == &"heartgold":
		return Gen4PokedexOrder.members(data.gen4_files(), Gen4PokedexOrder.REGIONAL).find(species) + 1
	var numbers: PackedByteArray = data.gen4_files().member(&"pokezukan", 0)
	return numbers.decode_u16(species * 2) if species * 2 + 1 < numbers.size() else 0


static func name(data: GameData, species: int) -> String:
	return String(data.species(species)["name"])


static func _added(data: GameData, species: int, field: String) -> String: ## What a mod says of its own.
	return String(data.species(species)["dex"][field])


static func category(data: GameData, species: int) -> String:
	if Gen4Pics.is_added(species):
		return _added(data, species, "category")
	return data.gen4_text(Gen4Records.bank_number(data.id, &"dex_categories"))[species]


static func entry_of(data: GameData, species: int) -> String:
	if Gen4Pics.is_added(species):
		return "\n".join(Gen2TextLayout.wrap_lines(" ".join(data.species(species)["dex"]["pages"]).replace("\n", " "), ACROSS))
	return data.gen4_text(Gen4Records.bank_number(data.id, &"dex_entries"))[species]


static func height(data: GameData, species: int, form: int = 0) -> String:
	return _size(data, species, form, 0, &"dex_heights")


static func weight(data: GameData, species: int, form: int = 0) -> String:
	return _size(data, species, form, 1, &"dex_weights")


static func _size(data: GameData, species: int, form: int, which: int, bank: StringName) -> String: ## `Pokedex_SetupGiratina`: only its first form is the one with a bank of its own.
	var family: StringName = Gen4Layout.family(data.id)
	if Gen4Pics.is_added(species):
		return _added(data, species, "height" if which == 0 else "weight")
	if species == GIRATINA and form == 0 and ALTERED_SIZE.has(family):
		return data.gen4_text(ALTERED_SIZE[family][which])[species]
	return data.gen4_text(Gen4Records.bank_number(data.id, bank))[species]


static func foreign(data: GameData, species: int, language: int) -> Dictionary: ## `{name, category, entry}` in another language, "" for what the cartridge does not hold.
	var family: StringName = Gen4Layout.family(data.id)
	var place: int = ORDER.find(language)
	if Gen4Pics.is_added(species):
		return {"name": "", "category": "", "entry": ""}
	if family != &"diamond":
		return {
			"name": data.gen4_text(NAMES[family][place])[species], "category": data.gen4_text(CATEGORIES[family][place])[species],
			"entry": data.gen4_text(ENTRIES[family][place])[species],
		}
	var at: int = _diamond_row(data, species)
	if at < 0:
		return {"name": "", "category": "", "entry": ""}
	at = at * Gen4PokedexRecords.LANGUAGES.size() + Gen4PokedexRecords.LANGUAGES.find(language)
	return {"name": data.gen4_text(DIAMOND_NAMES)[at], "category": data.gen4_text(DIAMOND_CATEGORIES)[at], "entry": data.gen4_text(DIAMOND_ENTRIES)[at]}


static func _diamond_row(data: GameData, species: int) -> int: ## The English name of each starts with its number.
	var names: PackedStringArray = data.gen4_text(DIAMOND_NAMES)
	var languages: int = Gen4PokedexRecords.LANGUAGES.size()
	for row: int in names.size() / languages:
		if names[row * languages + 1].left(3).to_int() == species:
			return row
	return -1
