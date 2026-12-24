class_name Gen3ItemUse
extends RefCounted # What using an item does, by the function `gItems` points it to in each cartridge.

const PARTY: Array[StringName] = [&"medicine", &"reduce_ev", &"sacred_ash", &"pp_recovery", &"pp_up", &"rare_candy", &"machine", &"stone"] # Those that pick a Pokémon first.


static func kind(data: GameData, item: int) -> StringName: # A row of [constant Gen3BagAssets.FIELD_USES]; `none` for what the field refuses.
	var row: Dictionary = data.item(item)
	if row.has("field_use"): # A mod's own.
		return &"stone" if not (row["evolution"] as Dictionary).is_empty() else &"field_move" if int(row["field_move"]) != 0 else StringName(row["field_use"])
	var named: StringName = _named(data, "field_uses", item, Gen3BagAssets.FIELD_USES)
	if named == &"none" and Gen3Bag.kind_of_pocket(data.id, int(row.get("pocket", 0))) == &"machines":
		return &"machine" # FireRed's TM CASE teaches without asking the item.
	return named


static func battle_kind(data: GameData, item: int) -> StringName: # A row of [constant Gen3BagAssets.BATTLE_USES].
	return _named(data, "battle_uses", item, Gen3BagAssets.BATTLE_USES)


static func _named(data: GameData, run: String, item: int, uses: Dictionary) -> StringName:
	var rows: PackedByteArray = data.gen3_assets(&"bag_ui").bytes(run)
	return StringName(uses.keys()[rows[item]]) if item >= 0 and item < rows.size() else &"none"
