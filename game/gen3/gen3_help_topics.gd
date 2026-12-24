class_name Gen3HelpTopics
extends RefCounted # help_system.c's contexts: what FireRed's HELP system can be asked, by where the player is and what they have done.

enum Context {
	NONE, TITLE, NEW_GAME, NAMING, POKEDEX, PARTY, SUMMARY_INFO, SUMMARY_SKILLS, SUMMARY_MOVES, BAG, CARD_FRONT, CARD_BACK, SAVE, OPTIONS, PLAYERS_HOUSE, LAB, CENTER, MART, GYM,
	INDOORS, OVERWORLD, DUNGEON, SURFING, WILD_BATTLE, TRAINER_BATTLE, DOUBLE_BATTLE, SAFARI_BATTLE, PC, STORAGE, PC_ITEMS, PC_MAILBOX, PC_MISC, BEDROOM_PC, BEDROOM_ITEMS, BEDROOM_MAILBOX,
}
enum Topic { WHAT_TO_DO, HOW_TO, TERMS, THE_GAME, MATCHUPS, EXIT }

const OFF: int = -1 # `HelpSystem_Disable`: L and R only buzz.
const POKEMON_GET: int = 0x828
const POKEDEX_GET: int = 0x829
const FIRST_BADGE: int = 0x820
const VIRIDIAN_CITY: int = 0x891
const VIRIDIAN_FOREST: int = 0x8A4
const NEEDS: Array[Dictionary] = [ # `IsHelpSystemSubmenuEnabled`: the flag each question waits for; the others are always there.
	{0x2CF: [4], VIRIDIAN_CITY: [6, 10, 16, 19, 22, 35, 36], 0x895: [7], VIRIDIAN_FOREST: [11, 24], POKEMON_GET: [9, 13, 14, 15, 17, 18, 20, 26, 29, 31, 37],
		POKEDEX_GET: [21, 23], FIRST_BADGE: [12, 25, 27, 30, 32, 33], 0x29B: [39], 0x892: [44]},
	{POKEDEX_GET: [1, 30, 37], POKEMON_GET: [2, 3, 5, 7, 8, 9, 13, 32, 33, 35, 43, 44], FIRST_BADGE: [15], 0x271: [18], 0x82C: [48]},
	{POKEMON_GET: [1, 2, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 16, 19, 20, 21], VIRIDIAN_FOREST: [3, 15, 18, 39]},
	{FIRST_BADGE: [5], 0x821: [6]},
	{},
]
const HIDDEN_MOVES: Array = [[28, 40], [16, 17], [36, 37], [], []] # The questions that wait for a first HM.
const HM_FLAGS: Array[int] = [0x237, 0x238, 0x239, 0x23A, 0x23B, 0x2EF, 0x1F1]
const SWITCHING: Array[int] = [4, 34] # How to switch Pokémon, once there are two.
const MAP_QUESTION: int = 14
const TOWN_MAP: int = 361
const DEFEATED_BROCK: int = 0x4B0
const KNOWS_BILL: int = 0x834 # `FLAG_SYS_NOT_SOMEONES_PC`.
const GREETED: int = 0x83C # `FLAG_SYS_SAW_HELP_SYSTEM_INTRO`.
const TANOBY_OPEN: int = 0x849
const LAST_DUNGEON: int = 15 # The Tanoby chambers.
const KANTO_LAST: int = 151
const HOUSE: Array[Vector2i] = [Vector2i(4, 0), Vector2i(4, 1)]
const LAB_MAP := Vector2i(4, 3)
const LINE_ENDS: Array[int] = [0xFA, 0xFB] # The prompts, which only end a line here.

var events: Gen3EventData
var context: int
var _assets: Gen3Assets


func _init(data: GameData, event_data: Gen3EventData, where: int) -> void:
	_assets = data.gen3_assets(&"help")
	events = event_data
	context = where


func topics() -> Array[int]:
	var out: Array[int] = []
	var flags: PackedByteArray = _assets.bytes("topics")
	for topic: int in _assets.bytes("order"):
		if flags[context * Topic.size() + topic] == 1:
			out.append(topic)
	return out


func questions(topic: int) -> Array[int]: # `SetHelpSystemSubmenuItems`; Brock beaten, every basic term follows the context's own.
	var basic: PackedByteArray = _assets.bytes("basic_terms") if topic == Topic.TERMS and events.flag_get(DEFEATED_BROCK) else PackedByteArray()
	basic = basic.slice(0, basic.find(0xFF)) if 0xFF in basic else basic
	var out: Array[int] = []
	for question: int in _assets.bytes("list_%d_%d" % [context, topic]):
		if question not in basic and _open(topic, question):
			out.append(question)
	out.append_array(Array(basic))
	return out


func _open(topic: int, question: int) -> bool:
	if question in HIDDEN_MOVES[topic]:
		return HM_FLAGS.any(events.flag_get)
	if topic == Topic.HOW_TO and question in SWITCHING:
		return events.dex_caught.keys().filter(func(national: Variant) -> bool: return int(national) <= KANTO_LAST).size() > 1
	if topic == Topic.HOW_TO and question == MAP_QUESTION:
		return events.bag != null and events.bag.has(TOWN_MAP, 1)
	for flag: int in NEEDS[topic]:
		if question in NEEDS[topic][flag]:
			return events.flag_get(flag)
	return true


func text(name: String) -> PackedByteArray: # `HelpSystemRenderText`'s two names filled in.
	var source: PackedByteArray = _assets.bytes(name)
	var out := PackedByteArray()
	var at: int = 0
	while at < source.size() and source[at] != Gen3Text.EOS:
		if source[at] == Gen3Text.PLACEHOLDER:
			at += 1
			var filled: PackedByteArray = Gen3Text.encode(events.player_name) if source[at] == 1 else _assets.bytes("bill" if events.flag_get(KNOWS_BILL) else "someone")
			out.append_array(filled.slice(0, filled.find(Gen3Text.EOS)))
		else:
			out.append(Gen3Text.NEWLINE if source[at] in LINE_ENDS else source[at])
		at += 1
	out.append(Gen3Text.EOS)
	return out


static func of_map(data: GameData, group: int, number: int, events_now: Gen3EventData, surfing: bool) -> int: # `SetHelpContextForMap`.
	var assets: Gen3Assets = data.gen3_assets(&"help")
	var map := Vector2i(group, number)
	if surfing:
		return Context.SURFING
	if _in_dungeon(assets.bytes("dungeons"), map, events_now):
		return Context.DUNGEON
	if int(data.world_map_header(group, number).get("map_type", 0)) not in Gen3FieldMusic.MAP_TYPES_INDOORS:
		return Context.OVERWORLD
	if map in HOUSE or map == LAB_MAP:
		return Context.PLAYERS_HOUSE if map in HOUSE else Context.LAB
	for row: Array in [["centers", Context.CENTER], ["marts", Context.MART], ["gyms", Context.GYM]]:
		if _lists(assets.bytes(row[0]), map):
			return row[1]
	return Context.INDOORS


static func _lists(maps: PackedByteArray, map: Vector2i) -> bool: # Halfwords, `MAP_UNDEFINED` last.
	for at: int in range(0, maps.size() - 2, 2):
		if maps[at] == map.y and maps[at + 1] == map.x:
			return true
	return false


static func _in_dungeon(rows: PackedByteArray, map: Vector2i, events_now: Gen3EventData) -> bool: # Each is a group, its first map and how many follow.
	for index: int in rows.size() / 3:
		var first: int = rows[index * 3 + 1]
		if rows[index * 3] == map.x and map.y >= first and map.y < first + rows[index * 3 + 2]:
			return index != LAST_DUNGEON or events_now.flag_get(TANOBY_OPEN)
	return false
