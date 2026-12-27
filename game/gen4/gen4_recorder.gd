class_name Gen4Recorder
extends RefCounted

## What the Vs. Recorder keeps in [member Gen4State.extra]: its colour and four battles, the first the player's own
## (`unk_0202F1D4.c`). Also its menu (`unk_0208C010.c`) and what its files are in the archive.

enum Act { LIST, LEAVE, BACK, WATCH, RECORD, DELETE }
const KEY: String = "recorder"
const COLOUR: String = "colour"
const VIDEOS: String = "videos"
const BATTLE: String = "battle" ## Of a video, for one that was fought here: a [Gen4BattleRecording].
const CARTRIDGE: String = "cartridge" ## The same of one that a cartridge kept, whose own bytes stay in the save.
const MOST_STREAK: int = 9999
const SLOTS: int = 4
const OWN: int = 0
const ARCHIVE: StringName = &"batt_rec_gra"
const COLOURS: int = 7
const BANKS: Dictionary = {&"platinum": 10, &"heartgold": 13}
const OWNER: int = 7 ## The text with the name of whose video it is.
const PARK: int = 0x9B0 + 53 ## `FIRST_ARRIVAL_BATTLE_PARK`, without which there is no Frontier record.
const MENUS: Dictionary = { ## `[text, icon, act, the list it opens or the battle it is about]`
	"first": [[0, 0, Act.LIST, "videos"], [2, 4, Act.LEAVE]],
	"root": [[0, 0, Act.LIST, "videos"], [1, 3, Act.RECORD], [2, 4, Act.LEAVE]],
	"videos": [[4, 6, Act.WATCH, 0], [5, 7, Act.LIST, "others"], [6, 1, Act.LIST, "delete"], [3, 5, Act.BACK]],
	"others": [[8, 7, Act.WATCH, 1], [8, 7, Act.WATCH, 2], [8, 7, Act.WATCH, 3], [3, 5, Act.BACK]],
	"delete": [[39, 6, Act.DELETE, 0], [40, 7, Act.LIST, "delete others"], [3, 5, Act.BACK]],
	"delete others": [[41, 7, Act.DELETE, 1], [41, 7, Act.DELETE, 2], [41, 7, Act.DELETE, 3], [3, 5, Act.BACK]],
}
const EMPTY: Array[int] = [8, 41] ## The texts that make room for a name.
const PAIRS: Array[int] = [14, 17, 20, 23, 26, 29, 32] ## The kinds of battles that four fought.

var state: Gen4State


func _init(of: Gen4State) -> void:
	state = of


func colour() -> int:
	var out: int = int(_kept().get(COLOUR, 0))
	return out if out < COLOURS else 0


func set_colour(to: int) -> void:
	(state.extra.get_or_add(KEY, {}) as Dictionary)[COLOUR] = to


func video(slot: int) -> Dictionary: ## Empty when nothing is saved there.
	return (_kept().get(VIDEOS, {}) as Dictionary).get(slot, {})


func keep(slot: int, battle: Dictionary) -> void:
	((state.extra.get_or_add(KEY, {}) as Dictionary).get_or_add(VIDEOS, {}) as Dictionary)[slot] = battle


func record(battle: Gen4BattleRecording, kind: int, streak: int) -> void: ## The player's own (`sub_0202F41C`).
	keep(OWN, {"kind": kind, "streak": mini(streak, MOST_STREAK), "number": 0, "team": battle.team(kind in PAIRS), BATTLE: battle.packed()})


func erase(slot: int) -> void:
	(_kept().get(VIDEOS, {}) as Dictionary).erase(slot)


static func in_pairs(battle: Dictionary) -> bool:
	return int(battle["kind"]) in PAIRS


func profile(battle: Dictionary) -> Dictionary: ## `sub_02030AA0`: the player's own as it is now, for a battle that does not say whose it is.
	if battle.has("name"):
		return battle
	var born: Array = state.extra.get("birthday", [])
	var favorite: Dictionary = state.extra.get("favorite", {})
	return {"name": state.player_name, "gender": state.gender, "month": born[0] if not born.is_empty() else 1, "appearance": 0, "country": 0, "region": 0,
		"species": favorite.get("species", 0), "form": favorite.get("form", 0), "egg": favorite.get("egg", false), "greeting": state.extra.get("battle_greeting", "")}


static func quote(who: Dictionary, data: GameData) -> String:
	return String(who["words"]) if who.has("words") else greeting(String(who["greeting"]), data).text(data)


static func greeting(kept: String, data: GameData) -> Gen4Sentence:
	var bytes: PackedByteArray = kept.hex_decode()
	if bytes.size() == Gen4Sentence.SIZE:
		return Gen4Sentence.read(bytes, 0)
	return Gen4Sentence.create(Gen4Sentence.Kind.UNION, 0, Gen4Words.first_of(data, Gen4Words.GREETING_BANK) + Gen4ScriptScreens.REGARDS)


func _kept() -> Dictionary:
	return state.extra.get(KEY, {})


func menu() -> String:
	return "root" if state.flag(PARK) else "first"


static func sine(degrees: int) -> int: ## `CalcSineDegrees_Wraparound`, handed its degrees in 16 bits.
	return NdsFixed.sine(_index(degrees))


static func cosine(degrees: int) -> int:
	return NdsFixed.cosine(_index(degrees))


static func _index(degrees: int) -> int:
	return ((degrees & 0xFFFF) % 360 << 16) / 360


static func swing(degrees: int) -> int: ## The sine of an angle that the recorder turned into the console's units first, although it is asked for in degrees.
	return sine(degrees * 0xFFFF / 360)
