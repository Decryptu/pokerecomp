class_name Gen4FieldPuzzleDistortionGround
extends Gen4FieldGround
## The land of one of the Distortion World's floors. They lie on top of each other in one space, so each is read from
## its own corner (`LandDataManager_GetOffset`); its props are not used (`LandDataManager_SetSkipMapProps`).

var corner := Vector3i.ZERO ## Tiles.


static func under(field: Gen4Field) -> Gen4FieldGround: ## Of the map the field is on.
	var layout: Gen4Matrix = Gen4Matrix.parse(field.files.member(&"map_matrix", field.header.matrix))
	var out := Gen4FieldPuzzleDistortionGround.new(field.files, layout, Gen4FieldTiles.new(field.family, field.files.member(&"table/tile_flags")))
	var floor: Gen4FieldPuzzleDistortionFloor = Gen4FieldPuzzleDistortionFloor.open(field.files, field.map)
	out.corner = floor.corner if floor != null else Vector3i.ZERO
	out.bottom = out.corner.y * TILE
	return out


func drawn() -> Gen4Matrix: ## Nothing: the floors that are there are shown one by one.
	return Gen4Matrix.new()


func loaded(x: int, z: int) -> bool:
	return matrix.land((x - corner.x) >> 5, (z - corner.z) >> 5) >= 0


func behaviour(x: int, z: int) -> int:
	var here: Gen4Land = land((x - corner.x) >> 5, (z - corner.z) >> 5)
	return Gen4FieldTiles.NONE if here == null else here.behaviour((x - corner.x) & 31, (z - corner.z) & 31)


func blocked(x: int, z: int) -> bool:
	var here: Gen4Land = land((x - corner.x) >> 5, (z - corner.z) >> 5)
	return here != null and here.blocked((x - corner.x) & 31, (z - corner.z) & 31)


func height(y: int, x: int, z: int) -> int:
	on_plate = false
	var at: Vector3i = Vector3i(x, y, z) - corner * TILE
	var block: Array = _block(at.x >> 21, at.z >> 21)
	if block.is_empty():
		return NO_HEIGHT
	var found: int = (block[1] as Gen4Heights).height((at.x & 0x1FFFFF) - 0x100000, (at.z & 0x1FFFFF) - 0x100000, at.y)
	return NO_HEIGHT if found == NO_HEIGHT else found + corner.y * TILE


func props_in(_area: Rect2i) -> Array[Dictionary]:
	return []
