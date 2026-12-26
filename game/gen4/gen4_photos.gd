class_name Gen4Photos
extends RefCounted
## The photos that Cameron takes in Johto and Kanto (`photo_album.c`), oldest first in `state.extra[KEY]`. Each tells the
## spot, `map`, `x` and `z`; the `icon` it has in the album; `trainer`, `gender` and `ride`, the player's as they were;
## `lead`, the nickname of the first Pokémon able to fight; `date` as `[year from 2000, month, day]`, `weekday`, `hour` and
## `minute`; `unseen`, props left out; `someone`, the sprite of whoever stands with them, or 0; and the `party`, in which
## an Egg has the species 0.

const KEY: String = "photos"
const MOST: int = 36
const SPOTS: StringName = &"photo_data"
const SPOT: Dictionary[String, int] = {"map": 0, "icon": 2, "x": 4, "z": 6, "someone": 10} ## Of a record there.
const UNSEEN_AT: int = 12
const UNSEEN: int = 2
const TEXTS: int = 0 ## The album's bank,
const TOLD: int = 10 ## and its text for a single Pokémon; the next is for more.
const CENTURY: int = 2000


static func all(state: Gen4State) -> Array:
	return state.extra.get(KEY, [])


static func full(state: Gen4State) -> bool:
	return all(state).size() >= MOST


static func pose(data: GameData, state: Gen4State, number: int, ride: int, now: Dictionary) -> Dictionary: ## `Photo_InitFromArcData`: photo [param number] of the cartridge's spots, [param now] as [method Time.get_datetime_dict_from_system] tells it.
	var spot: PackedByteArray = data.gen4_files().member(SPOTS, number)
	var lead: Dictionary = Gen4FieldFollower.leader(state.party)
	var out: Dictionary = {"trainer": state.player_name, "gender": state.gender, "ride": ride, "lead": String(lead.get("nickname", "")), "unseen": [], "party": []}
	for name: String in SPOT:
		out[name] = spot.decode_u16(SPOT[name])
	for index: int in UNSEEN:
		out["unseen"].append(spot.decode_u16(UNSEEN_AT + index * 2))
	for mon: Dictionary in ([lead] if int(out["someone"]) != 0 else state.party):
		out["party"].append(_seen(data, mon))
	return dated(out, now)


static func dated(photo: Dictionary, now: Dictionary) -> Dictionary:
	photo["date"] = [int(now.year) - CENTURY, int(now.month), int(now.day)]
	for name: String in ["weekday", "hour", "minute"]:
		photo[name] = int(now[name])
	return photo


static func _seen(data: GameData, mon: Dictionary) -> Dictionary:
	if mon.is_empty() or mon.egg:
		return {"species": 0, "form": 0, "shiny": false, "gender": 0}
	return {"species": int(mon.species), "form": int(mon.form), "shiny": Gen4Mon.is_shiny(mon), "gender": int(Gen4Mon.gender(data, mon) == 1)}


static func keep(state: Gen4State, photo: Dictionary) -> void:
	if not full(state):
		(state.extra.get_or_add(KEY, []) as Array).append(photo)


static func told(data: GameData, state: Gen4State, photo: Dictionary) -> String: ## What the album writes under it (`formatPhotoFlavorText`), with the name the player has now.
	var place: int = int(data.world_map_header(0, int(photo["map"]))["label"])
	var date: Array = photo["date"]
	var several: bool = (photo["party"] as Array).filter(func(mon: Dictionary) -> bool: return int(mon["species"]) != 0).size() > 1
	return Gen4Text.filled(data.gen4_text(TEXTS)[TOLD + int(several)], {
		0: state.player_name, 1: data.gen4_names(&"locations")[place], 2: photo["lead"], 3: "%04d" % (int(date[0]) + CENTURY), 4: "%02d" % int(date[1]), 5: "%02d" % int(date[2]),
	})
