class_name Gen4HeartGoldRadioShows
extends RefCounted

## Makes up the radio's programmes (`src/application/pokegear/radio/shows/`): who speaks, the song under it, and what is
## told this time, by what the player has done so far.

const Rules = preload("res://game/gen4/gen4_heart_gold_radio_rules.gd")
const VARIETY: StringName = &"SEQ_GS_RADIO_VARIETY"
const BANKS: Array[int] = [416, 414, 419, 413, 411, 420, 415, 417, 410, 418, 409, 412] ## By [enum Gen4HeartGoldRadioRules.Show].
const SONGS: Array[StringName] = [
	&"", &"SEQ_GS_OHKIDO_RABO", VARIETY, VARIETY, &"SEQ_GS_AIKOTOBA", &"SEQ_GS_RADIO_TRAINER", &"SEQ_GS_RADIO_PT", &"SEQ_GS_HUE", &"SEQ_GS_RADIO_UNKNOWN",
	&"SEQ_GS_SENKYO_R", &"SEQ_GS_KAIDENPA", &"",
]
const SILENT: Array[int] = [Rules.Show.FLUTE, Rules.Show.UNOWN, Rules.Show.MAHOGANY] ## A song and nobody who speaks.
const HOST: int = 1
const OPENING: int = 2
const CLOSING: int = 3
const FIRST: int = 4 ## Of what differs from one time to the next.
const DRAMAS: int = 22
const PROFILES: int = 16
const TOLD: int = 3 ## People in a programme about them.

const PASSWORD_BANK: int = 66
const PASSWORDS := Vector2i(40, 30) ## The first text, and how many.
const VAR_PASSWORD: int = 0x4033
const HEARD_PASSWORD: int = 0xAB6
const BLUE_CARD: int = 472
const NO_CARD: int = 5 ## What is said to those without one.

const GB_SOUNDS: int = 502
const DAYS: int = 3 ## The first weekday's text.
const HOENN_DAY: int = 10
const SINNOH_DAY: int = 11
const NO_GB_SOUNDS: int = 12
const MARCH: StringName = &"SEQ_GS_RADIO_MARCH"
const LULLABY: StringName = &"SEQ_GS_RADIO_KOMORIUTA"
const DAY_SONGS: Array[StringName] = [MARCH, MARCH, LULLABY, MARCH, LULLABY, MARCH, LULLABY]
const GB_SONGS: Array[StringName] = [
	&"SEQ_GS_P_TITLE", &"SEQ_GS_P_OPENING_TITLE_G", &"SEQ_GS_P_ENDING", &"SEQ_GS_P_ENDING2", &"SEQ_GS_P_SENKYO", &"SEQ_GS_P_E_MINAKI", &"SEQ_GS_P_IBUKI",
	&"SEQ_GS_P_EYE_J_SHOUJO", &"SEQ_GS_P_EYE_J_SHOUNEN", &"SEQ_GS_P_EYE_J_AYASHII", &"SEQ_GS_P_EYE_BOUZU", &"SEQ_GS_P_EYE_MAIKO", &"SEQ_GS_P_EYE_ROCKET",
	&"SEQ_GS_P_EYE_K_SHOUJO", &"SEQ_GS_P_EYE_K_SHOUNEN", &"SEQ_GS_P_EYE_K_AYASHII", &"SEQ_GS_P_VS_ROCKET", &"SEQ_GS_P_AIKOTOBA", &"SEQ_GS_P_RADIO_JINGLE",
	&"SEQ_GS_P_OHKIDO_RABO", &"SEQ_GS_P_RADIO_MARCH", &"SEQ_GS_P_RADIO_KOMORIUTA", &"SEQ_GS_P_HUE", &"SEQ_GS_P_POKEMON_THEME", &"SEQ_GS_P_OHKIDO",
]

const PLACES: int = 5
const SEEN: int = 4
const REMARK: int = 5
const REMARKS := Vector2i(6, 19) ## The first text of either half.
const PHRASES: int = 13
const OUTBREAK: int = 32
const NOT_TOLD: Array[int] = [449, 513, 487, 315, 490, 491, 492, 237, 238, 239, 242, 243, 298, 357] ## `sFilterLandmarks`
const CLIFF_ROUTES: Array[int] = [151, 152]
const METHODS: Array[StringName] = [&"grass", &"surf", &"rock_smash", &"old_rod", &"good_rod", &"super_rod"]

var _field: Gen4Field
var _state: Gen4State
var _below: Callable
var _last: Rules.Show = Rules.Show.COMMERCIALS ## Before any.
var _episode: int = 0
var _texts: PackedStringArray


func _init(field: Gen4Field, below: Callable) -> void:
	_field = field
	_state = field.state
	_below = below


func show_of(station: int) -> Gen4HeartGoldRadioShow: ## `RadioShow_BeginSegment`
	return _make(Rules.on_air(station, int(_field.clock.now.call()["hour"])))


func commercial(station: int) -> Gen4HeartGoldRadioShow:
	var out: Gen4HeartGoldRadioShow = _open(Rules.Show.COMMERCIALS)
	out.host = ""
	out.texts = [_texts[OPENING + _one(Rules.commercials(_state, _field.header["kanto"], station))]]
	out.stays = true
	return out


func _one(from: Array[int]) -> int:
	return from[_below.call(from.size())]


func _open(which: Rules.Show) -> Gen4HeartGoldRadioShow:
	_texts = _field.data.gen4_text(BANKS[which])
	var out := Gen4HeartGoldRadioShow.new()
	out.title = _texts[0]
	out.host = _texts[HOST] if which not in SILENT else ""
	out.song = SONGS[which]
	return out


func _make(which: Rules.Show) -> Gen4HeartGoldRadioShow:
	if which != _last:
		_episode = 0
	_last = which
	var out: Gen4HeartGoldRadioShow = _open(which)
	if which in SILENT:
		return out
	if which == Rules.Show.ROCKET:
		out.texts = [_texts[OPENING]]
		out.again = 0
		return out
	out.texts = [_texts[OPENING]]
	if which == Rules.Show.MUSIC:
		_play_the_day(out)
		return out
	out.closing = _texts[CLOSING]
	match which:
		Rules.Show.TALK: out.texts.append_array(_talk())
		Rules.Show.PASSWORD: _tell_password(out)
		_: out.texts.append_array(_told(which))
	return out


func _told(which: Rules.Show) -> PackedStringArray: ## The programmes that tell something of a list.
	var numbers: Array[int] = []
	match which:
		Rules.Show.SEARCH_PARTY:
			var known: Array[int] = Rules.search_parties(_state)
			_episode = Rules.another(known.size(), _episode, _below)
			numbers = [known[_episode]]
		Rules.Show.DRAMA:
			_episode = Rules.another(DRAMAS, _episode, _below)
			numbers = [_episode]
		Rules.Show.TOWNS: numbers = Rules.some(Rules.towns(_state), TOLD, _below)
		_: numbers = Rules.some(Array(range(PROFILES), TYPE_INT, &"", null), TOLD, _below)
	var out: PackedStringArray = []
	for number: int in numbers:
		out.append(_texts[FIRST + number])
	return out


func _tell_password(out: Gen4HeartGoldRadioShow) -> void: ## `RadioShow_BuenasPassword_Init`
	var number: int = _state.variable(VAR_PASSWORD) % PASSWORDS.y
	var has_card: bool = Gen4Bag.count(_field.data, _state, BLUE_CARD) > 0
	out.texts.append(Gen4Text.filled(_texts[FIRST if has_card else NO_CARD], {0: _field.data.gen4_text(PASSWORD_BANK)[PASSWORDS.x + number]}))
	if has_card:
		out.told = _state.set_flag.bind(HEARD_PASSWORD)


# --- Pokémon Music ---------------------------------------------------------------------------------------------

func _play_the_day(out: Gen4HeartGoldRadioShow) -> void: ## `RadioShow_PokemonMusic_Setup`
	out.day = int(_field.clock.now.call()["weekday"])
	var today: Array = day_song(out.day, Gen4HeartGoldPhoneScripts.national(_state), Gen4Bag.count(_field.data, _state, GB_SOUNDS) > 0)
	out.song = today[0] if today[0] != &"" else GB_SONGS[_below.call(GB_SONGS.size())]
	out.texts.append(_texts[today[1]])
	out.again = 1


static func day_song(weekday: int, national: bool, gb_sounds: bool) -> Array: ## The song, none for one of the Game Boy's, and the text about it.
	match weekday:
		0: return [&"", DAYS] if gb_sounds else [MARCH, NO_GB_SOUNDS]
		3 when national: return [&"SEQ_GS_RADIO_R_101", HOENN_DAY]
		4 when national: return [&"SEQ_GS_RADIO_R_201", SINNOH_DAY]
	return [DAY_SONGS[weekday], DAYS + weekday]


# --- Pokémon Talk ----------------------------------------------------------------------------------------------

func _talk() -> PackedStringArray: ## `RadioShow_PokemonTalk_Init`, `RadioShow_PokemonTalk_Print`
	var out: PackedStringArray = []
	if _field.memory.get("swarms", false):
		var wild: Gen4FieldWild = _field.encounters.wild
		out.append(_about(OUTBREAK, int(_field.header_of(wild.swarm_map())["label"]), wild.swarm_species()))
	var pace: int = (int(_below.call(3)) + 1) * 2
	var phrases := Vector2i(int(_below.call(PHRASES)), int(_below.call(PHRASES)))
	for found: Vector2i in _seen():
		out.append(_about(SEEN, found.x, found.y))
		out.append(Gen4Text.filled(_texts[REMARK], {1: _species(found.y), 2: _texts[REMARKS.x + phrases.x], 3: _texts[REMARKS.y + phrases.y]}))
		phrases = Vector2i((phrases.x + pace) % PHRASES, (phrases.y + pace) % PHRASES)
	return out


func _species(number: int) -> String:
	return _field.data.gen4_names(&"species_names")[number]


func _about(text: int, label: int, species: int) -> String:
	return Gen4Text.filled(_texts[text], {0: _field.data.gen4_names(&"locations")[label], 1: _species(species)})


func _seen() -> Array[Vector2i]: ## `RadioShow_PokemonTalk_SampleMapAreasAndEncounters`: labels of places and who may be met there.
	var maps: Array[int] = _places()
	var labels: Array[int] = []
	var out: Array[Vector2i] = []
	while out.size() < PLACES:
		var map: int = _one(maps)
		var label: int = _field.header_of(map)["label"]
		if label not in labels:
			labels.append(label)
			out.append(Vector2i(label, _somebody(map)))
	return out


func _places() -> Array[int]:
	var out: Array[int] = []
	var cliffs: bool = _state.flag(Rules.CLIFFS)
	for map: int in _field.data.map_count():
		var header: Dictionary = _field.header_of(map)
		if int(header["encounters"]) >= 0 and header["kanto"] == _field.header["kanto"] and map not in NOT_TOLD and (cliffs or map not in CLIFF_ROUTES):
			out.append(map)
	return out


func _somebody(map: int) -> int: ## `RadioShow_PokemonTalk_SampleSpeciesFromMapEncounters`: rather one not caught yet.
	var all: Array[int] = []
	for method: StringName in METHODS:
		for slot: Dictionary in Gen4EncounterTables.row(_field.data, method, map).get("slots", []):
			if int(slot["species"]) not in all and slot.get("when", &"") not in Gen4FieldGoldWild.RADIO:
				all.append(int(slot["species"]))
	var missing: Array[int] = all.filter(func(species: int) -> bool: return not _state.dex_caught.has(species))
	return pick(all, missing, _below)


static func pick(all: Array[int], missing: Array[int], below: Callable) -> int:
	var from: Array[int] = all if missing.is_empty() or missing.size() == 1 and int(below.call(1000)) < 500 else missing
	return from[below.call(from.size())]
