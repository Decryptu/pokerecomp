class_name Gen5Geonet
extends Gen4Geonet
## The countries and regions of Unova's globe (`pml_country_region.c`), kept in the record of [Gen5ScriptUnity].

const RECORD_KEY: String = "unity"


func _read_lands(files: Gen4Files) -> void:
	_places_from = &"geonet_place"
	var table: PackedByteArray = Gen5Tables.of(files, &"geonet_regions")
	var first: int = table.size() - RECORDS * RECORD
	var address: int = Gen5Tables.ROWS[&"geonet_regions"][_data.id][1]
	for index: int in range(1, RECORDS):
		var row: int = first + index * RECORD
		_lands.append(_land_at(table, row, address, table[row + 8]))
	var world := Land.new()
	world.bank = table.decode_u16(first + 2)
	world.list = _countries(Gen5Tables.of(files, &"geonet_countries"))
	_lands.push_front(world)


static func _countries(listed: PackedByteArray) -> PackedByteArray:
	return PackedByteArray(Array(listed.to_int32_array())) if listed[1] == 0 else listed


func _kept(state: Gen4State) -> Dictionary:
	return state.extra.get_or_add(RECORD_KEY, {})


func settle(state: Gen4State, country: int, region: int) -> void: ## `UnityTower_SetOwnRegion`
	_kept(state).merge({"country": country, "region": region}, true)


static func new_day(state: Gen4State) -> void:
	age((state.extra.get(RECORD_KEY, {}) as Dictionary).get("seen", []))
