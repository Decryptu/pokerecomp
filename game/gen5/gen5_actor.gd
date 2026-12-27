class_name Gen5Actor
extends Gen4Object
## One person or thing of a zone, the player included. As Generation 4's, whose `tile.y` counts halves of a tile, with
## a place on the rails of the zones that have some.

var rail: bool = false ## [member line], [member front] and [member side] say where it is, the last two in sixteenths of a tile.
var line: int = 0
var front: int = 0
var side: int = 0
var glide: Gen5ActorGlide = null ## Whoever moves it meanwhile.


static func from_row(row: Dictionary, zone: int) -> Gen5Actor:
	var out := Gen5Actor.new()
	out.read_event(row, zone)
	if row.get("rail", false):
		out.set_rail(row.line, row.front, row.side)
	return out


static func from_saved(row: Dictionary) -> Gen5Actor:
	var out := Gen5Actor.new()
	out.restore(row)
	var on: Array = row.get("rail", [])
	if on.size() == 3:
		out.set_rail(int(on[0]), int(on[1]), int(on[2]))
	return out


func grid() -> Vector3i: ## As scripts count: whole tiles upwards too.
	return Vector3i(tile.x, position.y >> 16, tile.z)


func put_on_grid(square: Vector3i, way: int) -> void:
	put(Vector3i(square.x, square.y * 2, square.z), way)
	no_ground = true


func stand_at(place: Vector3i, on_ground: bool) -> void: ## Wherever that is in 20.12, its square follows.
	position = place
	tile = Vector3i(place.x >> 16, place.y >> 15, place.z >> 16)
	before = tile
	starts = on_ground


func finished() -> bool:
	return glide == null and super()


func set_rail(on_line: int, along: int, across: int) -> void:
	rail = true
	line = on_line
	front = along
	side = across


func to_dict() -> Dictionary:
	return super().merged({"rail": [line, front, side] if rail else []})
