class_name Gen4FieldPuzzleJohtoSafari
extends Gen4FieldPuzzle
## What the player set up in the Safari Zone (`MapPropManager_LoadFromSafariZone`), and where there is room for more
## (`ov02_0224E35C` to `ov02_0224EF6C`). Something new goes before the player, on ground as high as theirs.

enum Room { FREE, FULL, NOTHING_FOR_WATER, NONE } ## The answers of [method room].
enum Refusal { NONE, NO_ROOM, NOT_ON_LAND, NOT_ON_WATER, FULL } ## Why the list does not give an object.

const PLACES := Rect2i(32, 32, 96, 64) ## The six areas.
const PUT_SCRIPT: int = 8800
const REMOVE_SCRIPT: int = 8801
const BLOCK_UNITS: int = 512
const BARE: Array[int] = [0x00, 0x21, 0xA4] ## Plain ground, sand and mud (`sub_0205BAD0`).

var areas: Gen4SafariAreas
var _tags: Array[PackedInt32Array] = [] ## The props of each area's objects, in their order.
var _next: int = 0


func enter() -> void:
	areas = Gen4SafariAreas.new(field.files, field.state)
	_tags.clear()
	_next = 0
	for place: int in Gen4SafariAreas.AREAS:
		_tags.append(PackedInt32Array())
		for row: Array in areas.objects(place):
			_show(place, row)


func _show(place: int, row: Array) -> void:
	var object: int = int(row[0])
	var size: Vector2i = Gen4SafariAreas.size_of(object)
	var block := Vector2i(place % Gen4SafariAreas.ACROSS + 1, place / Gen4SafariAreas.ACROSS + 1) * BLOCK_UNITS
	var at := Vector3(block.x + 16 * int(row[1]) + 8 * size.x, int(row[2]), block.y + 16 * int(row[3]) + 8 * (2 - size.y))
	field.props.add(_next, Gen4SafariAreas.model(object, field.state.gender), at)
	_tags[place].append(_next)
	_next += 1


func stops(x: int, z: int, _height: int) -> int:
	return SHUT if _found(x, z).x >= 0 else UNSAID


func _found(x: int, z: int) -> Vector2i: ## Which of its area's objects covers a square, and what it is; -1 for none.
	if areas == null or not PLACES.has_point(Vector2i(x, z)):
		return Vector2i(-1, 0)
	var rows: Array = areas.objects(Gen4FieldSafari.place_of(x, z))
	for index: int in rows.size():
		var row: Array = rows[index]
		var size: Vector2i = Gen4SafariAreas.size_of(int(row[0]))
		if Rect2i(Vector2i(int(row[1]), int(row[3]) - size.y + 1), size).has_point(Vector2i(x & 31, z & 31)):
			return Vector2i(index, int(row[0]))
	return Vector2i(-1, 0)


func _ahead() -> Vector2i:
	var to: Vector3i = field.player.body.ahead(field.player.body.facing)
	return Vector2i(to.x, to.z)


func ahead() -> Vector2i: ## `ov02_0224E754`: as [method _found], for the square the player faces.
	return _found(_ahead().x, _ahead().y)


func look() -> int:
	var to: Vector2i = _ahead()
	if not field.state.flag(Gen4FieldFlags.SAFARI) or not PLACES.has_point(to):
		return Gen4FieldFeatures.NO_SCRIPT
	if ahead().x >= 0:
		return REMOVE_SCRIPT
	return PUT_SCRIPT if areas.unlocked() > 0 and _free(to) else Gen4FieldFeatures.NO_SCRIPT


# --- Room for more ---------------------------------------------------------------------------------------------

func _surfs() -> bool:
	return field.player.ride == Gen4FieldPlayer.Ride.SURF


func _free(at: Vector2i) -> bool: ## Bare ground, or water from the water, as high as where the player stands.
	var ground: Gen4FieldGround = field.ground
	if ground.blocked(at.x, at.y) or _found(at.x, at.y).x >= 0:
		return false
	var tile: int = ground.behaviour(at.x, at.y)
	if not (ground.tiles.surfable(tile) if _surfs() else tile in BARE):
		return false
	var height: int = field.player.body.position.y
	return ground.height(height, Gen4FieldGround.centre(at.x), Gen4FieldGround.centre(at.y)) == height


func left() -> int: ## How many more the area around the player can hold.
	var tile: Vector3i = field.player.body.tile
	return Gen4SafariAreas.MOST_OBJECTS - areas.objects(Gen4FieldSafari.place_of(tile.x, tile.z)).size()


func refusals() -> PackedInt32Array: ## By object (`ov108_021EA52C`).
	var out := PackedInt32Array()
	for object: int in Gen4SafariAreas.OBJECTS.size():
		var afloat: bool = object == Gen4SafariAreas.FOUNTAIN
		if left() <= 0:
			out.append(Refusal.FULL)
		elif afloat != _surfs():
			out.append(Refusal.NOT_ON_LAND if afloat else Refusal.NOT_ON_WATER)
		else:
			out.append(Refusal.NONE if spot(Gen4SafariAreas.size_of(object)).x >= 0 else Refusal.NO_ROOM)
	return out


func room() -> Room: ## `ov02_0224E698`: why nothing can be set up here at all.
	if left() <= 0:
		return Room.FULL
	if not _surfs():
		return Room.FREE
	if not areas.choices().has(Gen4SafariAreas.FOUNTAIN):
		return Room.NOTHING_FOR_WATER
	return Room.FREE if spot(Vector2i(2, 2)).x >= 0 else Room.NONE


## Where something of [param size] would stand, by the left square of its lowest row; before the player, or else moved
## one square to either side of that. Negative without room.
func spot(size: Vector2i) -> Vector2i: ## `ov02_0224E828`, `ov02_0224EB48`, `ov02_0224EE4C`
	var way: int = field.player.body.facing
	var upright: bool = way == Gen4Object.Way.NORTH or way == Gen4Object.Way.SOUTH
	var to: Vector2i = _ahead()
	var corner: Vector2i = to
	if way == Gen4Object.Way.NORTH:
		corner.y -= size.y - 1
	elif way == Gen4Object.Way.WEST:
		corner.x -= size.x - 1
	var aside: int = size.x if upright else size.y
	for moved: int in aside:
		var first: Vector2i = corner - (Vector2i(moved, 0) if upright else Vector2i(0, aside - 1 - moved))
		if _all_free(Rect2i(first, size)):
			return Vector2i(first.x, first.y + size.y - 1)
	return Vector2i(-1, -1)


func _all_free(squares: Rect2i) -> bool:
	for index: int in squares.get_area():
		if not _free(squares.position + Vector2i(index % squares.size.x, index / squares.size.x)):
			return false
	return true


# --- What the scripts do ---------------------------------------------------------------------------------------

func put(object: int) -> void: ## `ov108_021E8C64`: it is the area of the player's own square that keeps it.
	var tile: Vector3i = field.player.body.tile
	var place: int = Gen4FieldSafari.place_of(tile.x, tile.z)
	var at: Vector2i = spot(Gen4SafariAreas.size_of(object))
	var row: Array = [object, at.x & 31, field.player.body.position.y / Gen4Object.UNIT & 0xFF, at.y & 31]
	areas.add(place, row)
	_show(place, row)


func remove(index: int) -> void: ## `ScrCmd_720`
	var to: Vector2i = _ahead()
	var place: int = Gen4FieldSafari.place_of(to.x, to.y)
	if index < _tags[place].size():
		field.props.take_away(_tags[place][index])
		_tags[place].remove_at(index)
		areas.remove(place, index)
