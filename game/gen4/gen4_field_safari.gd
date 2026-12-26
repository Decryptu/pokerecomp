class_name Gen4FieldSafari
extends RefCounted
## Johto's Safari Zone on the map: the lands of the six areas [Gen4SafariAreas] keeps, and who lives where the player is.

const MAP: int = 357
const MATRIX: int = 212
const FIRST_LAND: int = 652 ## The `land_data` members of the twelve areas, in their order.
const HOURS: Array[int] = [0, 1, 1, 2, 2] ## By [enum Gen4FieldClock.Part].


static func lay(field: Gen4Field, layout: Gen4Matrix) -> void: ## `PlaceSafariZoneAreas`
	var chosen: PackedByteArray = Gen4SafariAreas.new(field.files, field.state).numbers()
	for index: int in chosen.size():
		layout.lands[layout.cell(index % Gen4SafariAreas.ACROSS + 1, index / Gen4SafariAreas.ACROSS + 1)] = FIRST_LAND + chosen[index]


static func place_of(x: int, z: int) -> int: ## Which of the six areas a square is in (`ov02_0224E31C`).
	var out: int = (x - Gen4Matrix.BLOCK) / Gen4Matrix.BLOCK + (z - Gen4Matrix.BLOCK) / Gen4Matrix.BLOCK * Gen4SafariAreas.ACROSS
	return out if out >= 0 and out < Gen4SafariAreas.AREAS else 0


static func rows(field: Gen4Field, kind: int) -> Array[Vector2i]: ## Species and level by slot, for one of [enum Gen4FieldWild.Kind].
	var tile: Vector3i = field.player.body.tile
	return Gen4SafariAreas.new(field.files, field.state).slots(place_of(tile.x, tile.z), kind, HOURS[field.clock.part()])
