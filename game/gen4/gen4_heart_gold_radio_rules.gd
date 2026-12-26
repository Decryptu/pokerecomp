class_name Gen4HeartGoldRadioRules
extends RefCounted

## What the Pokégear's radio receives: the stations by place, where each lies on the dial, who is on the air at an hour,
## and what a programme may tell by now (`src/application/pokegear/radio/`).

enum Air { JOHTO, KANTO, KANTO_EXPANDED, SILENT, ALPH, ROCKET, MAHOGANY } ## `RADIO_STATION_SELECTION_*`
enum Strength { NONE, STATIC, CLEAR }
enum Show { MUSIC, TALK, SEARCH_PARTY, DRAMA, PASSWORD, PROFILES, TOWNS, FLUTE, UNOWN, ROCKET, MAHOGANY, COMMERCIALS } ## `RADIO_STATION_*`
enum Song { NONE, MARCH, LULLABY, HOENN, SINNOH, FLUTE, UNOWN } ## What `RadioMusicIsPlaying` asks about.
const NOBODY: int = 0xFF ## No station.
const ANY: int = 0xFF
const DIAL := Vector2i(128, 92)
const DIAL_RADIUS: int = 52
const GRAB: int = 8 ## How near the pen takes hold of the mark.
const FOUR: Array = [ ## By station: the middle, how near it is clear and how near it is heard.
	[Vector2i(112, 76), 4, 16], [Vector2i(152, 76), 4, 20], [Vector2i(96, 108), 4, 16], [Vector2i(136, 116), 4, 20], [Vector2i(128, 48), 4, 8],
]
const HEARD: Array[int] = [4, 3, 5, 0] ## How many of those, by [enum Air], up to the silent one.
const ALONE: Dictionary[int, Array] = {Air.ALPH: [5, 4, 16], Air.ROCKET: [6, 38, 52], Air.MAHOGANY: [7, 38, 52]} ## A single station in the middle.
const ALPH_MAPS: Array[int] = [315, 323, 490, 491, 492]
const MAHOGANY_MAPS: Array[int] = [87, 133, 140, 396, 397, 246, 368, 116, 247, 248, 249, 45, 142, 245, 88, 294, 295]
const SONGS: Dictionary[StringName, int] = {
	&"SEQ_GS_RADIO_MARCH": Song.MARCH, &"SEQ_GS_P_RADIO_MARCH": Song.MARCH, &"SEQ_GS_RADIO_KOMORIUTA": Song.LULLABY, &"SEQ_GS_P_RADIO_KOMORIUTA": Song.LULLABY,
	&"SEQ_GS_RADIO_R_101": Song.HOENN, &"SEQ_GS_RADIO_R_201": Song.SINNOH, &"SEQ_GS_HUE": Song.FLUTE, &"SEQ_GS_P_HUE": Song.FLUTE, &"SEQ_GS_RADIO_UNKNOWN": Song.UNOWN,
}
const HELP: Dictionary[int, String] = {Song.MARCH: "march", Song.LULLABY: "lullaby", Song.HOENN: "hoenn", Song.SINNOH: "sinnoh", Song.UNOWN: "unown"} ## What wild Pokémon heed.

const POWER: int = 0x118 ## `FLAG_RESTORED_POWER`
const EXPANSION: int = 0x11F ## `FLAG_GOT_EXPN_CARD`
const HIDEOUT_CLEARED: int = 0xCA
const TOWER_CLEARED: int = 0xC6
const TAKEOVER: int = 0x99B
const POKEDEX: int = 0x6B
const WELL_CLEARED: int = 0x7B
const PLAIN_BADGE: int = 2
const VERMILION: int = Gen4FieldFlags.FLY_POINTS + 5
const GOLDENROD: int = Gen4FieldFlags.FLY_POINTS + 15
const ECRUTEAK: int = Gen4FieldFlags.FLY_POINTS + 16
const OLIVINE: int = Gen4FieldFlags.FLY_POINTS + 17
const CIANWOOD: int = Gen4FieldFlags.FLY_POINTS + 18
const MAHOGANY: int = Gen4FieldFlags.FLY_POINTS + 19
const BLACKTHORN: int = Gen4FieldFlags.FLY_POINTS + 21
const CLIFFS: int = Gen4FieldFlags.FLY_POINTS + 25 ## Of Routes 47 and 48.

const ALWAYS: int = 0
const JOHTO_ONLY: int = 1
const KANTO_ONLY: int = 2
const BOTH: int = 3
const COMMERCIALS: Array[Vector4i] = [ ## `sCommercialsData`: how many in turn, the flag they wait for, where, and on which station.
	Vector4i(5, ALWAYS, BOTH, ANY), Vector4i(4, ALWAYS, JOHTO_ONLY, ANY), Vector4i(2, ALWAYS, BOTH, 2), Vector4i(4, POKEDEX, BOTH, ANY),
	Vector4i(3, ECRUTEAK, JOHTO_ONLY, 3), Vector4i(2, ECRUTEAK, JOHTO_ONLY, 2), Vector4i(1, ECRUTEAK, BOTH, 2), Vector4i(1, CIANWOOD, BOTH, 2),
	Vector4i(1, CIANWOOD, JOHTO_ONLY, 3), Vector4i(6, OLIVINE, BOTH, 1), Vector4i(1, Gen4FieldFlags.CLEARED, BOTH, 3), Vector4i(5, VERMILION, KANTO_ONLY, 3),
	Vector4i(1, POWER, BOTH, 3),
]
const TOWNS: Array[Vector2i] = [ ## How many people in turn, and the flag they wait for.
	Vector2i(7, ALWAYS), Vector2i(1, GOLDENROD), Vector2i(1, MAHOGANY), Vector2i(1, BLACKTHORN), Vector2i(10, VERMILION),
]


static func air_at(map: int, header: Dictionary, state: Gen4State) -> Air: ## `Radio_GetAvailableChannels`
	if not header["radio"]:
		return Air.SILENT
	if map in ALPH_MAPS:
		return Air.ALPH
	if header["kanto"]:
		if not state.flag(POWER):
			return Air.SILENT
		return Air.KANTO_EXPANDED if state.flag(EXPANSION) else Air.KANTO
	if map in MAHOGANY_MAPS and not state.flag(HIDEOUT_CLEARED):
		return Air.MAHOGANY
	return Air.ROCKET if state.flag(TAKEOVER) else Air.JOHTO


static func within(spot: Vector2i, middle: Vector2i, radius: int) -> bool: ## `TouchscreenHitbox_PointIsIn`, of a circle.
	return (spot - middle).length_squared() < radius * radius


static func tuned(there: Air, spot: Vector2i) -> Vector2i: ## `Radio_GetTunedStationID`: the station and its [enum Strength]; the first in turn that is heard at all.
	if ALONE.has(there):
		var row: Array = ALONE[there]
		return _heard(row[0], DIAL, row[1], row[2], spot)
	for station: int in HEARD[there]:
		var out: Vector2i = _heard(station, FOUR[station][0], FOUR[station][1], FOUR[station][2], spot)
		if out.x != NOBODY:
			return out
	return Vector2i(NOBODY, Strength.NONE)


static func _heard(station: int, middle: Vector2i, clear: int, far: int, spot: Vector2i) -> Vector2i:
	if not within(spot, middle, far):
		return Vector2i(NOBODY, Strength.NONE)
	return Vector2i(station, Strength.CLEAR if within(spot, middle, clear) else Strength.STATIC)


static func on_air(station: int, hour: int) -> Show: ## `RadioShow_TranslateStationID`
	match station:
		1: return Show.TALK
		2: return [Show.PROFILES, Show.TOWNS][hour % 2]
		3: return [Show.SEARCH_PARTY, Show.DRAMA, Show.PASSWORD][hour % 3]
		4: return Show.FLUTE
		5: return Show.UNOWN
		6: return Show.ROCKET
		7: return Show.MAHOGANY
	return Show.MUSIC


static func _known(flag: int, state: Gen4State) -> bool:
	return flag == ALWAYS or state.flag(flag)


static func commercials(state: Gen4State, kanto: bool, station: int) -> Array[int]: ## `RadioShow_Commercials_Init`
	var out: Array[int] = []
	var number: int = 0
	for row: Vector4i in COMMERCIALS:
		if _known(row.y, state) and row.z & (KANTO_ONLY if kanto else JOHTO_ONLY) != 0 and row.w in [ANY, station]:
			out.append_array(range(number, number + row.x))
		number += row.x
	return out


static func towns(state: Gen4State) -> Array[int]: ## `RadioShow_ThatTownThesePeople_Init`
	var out: Array[int] = []
	var number: int = 0
	for row: Vector2i in TOWNS:
		if _known(row.y, state):
			out.append_array(range(number, number + row.x))
		number += row.x
	return out


static func search_parties(state: Gen4State) -> Array[int]: ## `RadioShow_PokemonSearchParty_Init`
	var badges: int = state.badge_count()
	var vermilion: bool = state.flag(VERMILION)
	var known: Array[bool] = [
		true, true, state.flag(WELL_CLEARED), state.badges >> PLAIN_BADGE & 1 != 0, state.flag(TOWER_CLEARED), badges >= 8, badges >= 9,
		vermilion, vermilion, vermilion, badges >= 16, badges >= 16, badges >= 16,
	]
	var out: Array[int] = []
	out.assign(range(known.size()).filter(func(episode: int) -> bool: return known[episode]))
	return out


static func another(many: int, last: int, below: Callable) -> int: ## One of so many, but not the one told last.
	var out: int = below.call(many)
	return (out + 1) % many if out == last else out


static func some(from: Array[int], many: int, below: Callable) -> Array[int]: ## So many of them, none twice.
	var out: Array[int] = []
	while out.size() < many:
		var one: int = from[below.call(from.size())]
		if one not in out:
			out.append(one)
	return out
