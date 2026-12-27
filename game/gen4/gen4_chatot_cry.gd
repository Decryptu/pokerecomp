class_name Gen4ChatotCry
extends RefCounted

## What the player's Chatot was taught to say (`chatot_cry.c`), a second of sound with two samples to a byte.

const KEY: String = "chatot_cry"
const SPECIES: int = 441
const SIZE: int = 1000 ## Bytes.
const RATE: float = 2000.0
const LOUDNESS_AT: int = 15 ## The byte that stands for the whole.
const LOUD: int = 30
const SHOWN_VOLUME: int = 100 ## Where a page shows it.
const OWN_VOLUME: int = -1 ## [constant Gen4AudioCries.ARCHIVE_VOLUME], whose class would bring the sound into the launcher.


static func store(state: Gen4State, samples: PackedByteArray) -> void: ## `ChatotCry_StoreAudio`, of signed 8-bit samples.
	var kept := PackedByteArray()
	kept.resize(SIZE)
	kept.fill(0x88)
	for index: int in mini(samples.size(), SIZE * 2):
		var level: int = samples.decode_s8(index) / 16 + 8
		kept[index / 2] = level | 0x80 if index & 1 == 0 else kept[index / 2] & 15 | level << 4
	state.extra[KEY] = Marshalls.raw_to_base64(kept)


static func samples_of(kept: String) -> PackedByteArray: ## `ChatotCry_GetUpsampledAudio`
	var out := PackedByteArray()
	for pair: int in Marshalls.base64_to_raw(kept):
		out.append(((pair & 15) - 8) * 16 & 0xFF)
		out.append(((pair >> 4) - 8) * 16 & 0xFF)
	return out


static func loudness(state: Gen4State) -> int: ## `Sound_GetChatterActivationParameter`, 0 to 2.
	var kept: PackedByteArray = Marshalls.base64_to_raw(String(state.extra.get(KEY, "")))
	if kept.size() != SIZE:
		return 0
	var level: int = kept.decode_s8(LOUDNESS_AT)
	return 1 if level < -LOUD else 2 if level >= LOUD else 0


static func forget(state: Gen4State) -> void: ## `ChatotCry_ResetStatus`, once a Pokémon has left the party.
	if not state.party.any(func(mon: Dictionary) -> bool: return int(mon.species) == SPECIES):
		state.extra.erase(KEY)


static func row_for(mon: Dictionary, delay: int) -> Dictionary: ## The cry of any [param mon] a page shows.
	var volume: int = SHOWN_VOLUME if int(mon["species"]) == SPECIES else OWN_VOLUME
	return {"kind": "cry", "species": int(mon["species"]), "form": int(mon["form"]), "delay": delay, "volume": volume}
