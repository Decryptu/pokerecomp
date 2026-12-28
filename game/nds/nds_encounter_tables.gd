class_name NdsEncounterTables
extends RefCounted
## What the wild Pokémon's tables of the DS games share: a member of `enc_data` with what [method Gen2ModHost.patch_encounter] changed in it, kept until mods change.

static var _patched: Dictionary[int, PackedByteArray] = {}
static var _patched_for: Array = [] ## The cartridge and the overlay's revision.


static func with_patches(data: GameData, key: int, bytes: PackedByteArray, written: Callable) -> PackedByteArray: ## [param written] is given a copy to change.
	var overlay: Gen2ContentOverlay = Gen2ContentOverlay.shared()
	if not overlay.patches(Gen2ContentOverlay.KIND_ENCOUNTER):
		return bytes
	var stamp: Array = [data.get_instance_id(), overlay.revision]
	if stamp != _patched_for:
		_patched_for = stamp
		_patched.clear()
	if not _patched.has(key):
		_patched[key] = written.call(bytes.duplicate())
	return _patched[key]


static func changed(data: GameData, method: StringName, map: int, own: Dictionary, variant: int = 0) -> Dictionary: ## The row of a method if mods changed it. A patch with another number of slots than the cartridge's is left out.
	var now: Dictionary = data.world_encounter(method, 0, map, variant) if not own.is_empty() else {}
	return {} if own.is_empty() or now == own or (now["slots"] as Array).size() != (own["slots"] as Array).size() else now


static func chance(odds: Array, slot: int) -> int: ## Of odds that add up.
	return int(odds[slot]) - (int(odds[slot - 1]) if slot > 0 else 0)


static func write_levels(bytes: PackedByteArray, place: Dictionary, slot: Dictionary, own: Dictionary) -> void: ## Slots may share levels, so that only one that changed is written.
	for key: String in ["min_level", "max_level"]:
		if int(slot.get(key, own[key])) != int(own[key]):
			bytes[place["low" if key == "min_level" else "high"]] = int(slot[key])
