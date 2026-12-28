class_name Gen5WorldGround
extends Gen4WorldGround
## The same ground for Unova's zones, told in Generation 4's squares. A zone's rails are one block more, all of it open, off the edge of every matrix.

const RAILS: int = 500 ## The column of that block.
const RAIL_LAND: int = -2
const JOINT: int = 0xFE ## A square from which one steps onto a rail.
const CUT: int = 16 ## Bits of a land's number; above them, the part of one that is longer than [constant SIDE].
const LATER_LEDGES: int = 0x3A ## Between the numbers of a ledge, and of a wall on one side, in both generations.
const LATER_WALLS: int = 0x21
const UNDER_BRIDGE: int = 0x73 ## A bridge with water below.
const MACHINES: Array[StringName] = [ ## Whose zone is taken for one ground: they carry the player about.
	&"coaster", &"nimbasa", &"nacrene", &"striaton", &"mistralton", &"mistralton_wind", &"castelia_doors", &"castelia", &"driftveil", &"driftveil_mine",
	&"driftveil_cage", &"driftveil_lift", &"icirrus", &"opelucid", &"dragons", &"virbank", &"humilau", &"lift", &"statue", &"stones", &"frigate",
	&"frigate_gates", &"aspertia", &"shauntal", &"grimsley", &"marshal", &"caitlin", &"champion", &"ascent", &"tower",
]

var _game: StringName
var _types: PackedByteArray
var _terrain: Gen5Terrain
var _zones: Gen5FieldLands
var _later: Dictionary[int, Array] = {} ## Land to those that an event of the story puts in its place.
var _rails: Dictionary[int, Gen5Rails] = {}
var homes: Dictionary[int, int] = {} ## `scr_seq` member to the zone whose own it is.


func _init(files: Gen4Files, game: StringName, maps: Dictionary[int, Dictionary]) -> void:
	_game = game
	super(files, Gen5Layout.family(game), maps)


func _begin(files: Gen4Files) -> void:
	_types = Gen5Tables.of(files, &"map_types")
	_terrain = Gen5Terrain.new(files)
	_zones = Gen5FieldLands.new(files, Gen5State.new(), _game)
	for zone: int in _maps:
		homes[int(_maps[zone]["header"]["scripts"])] = zone


func machine(files: Gen4Files, number: int) -> StringName:
	return Gen5FieldPuzzle.ZONES[_family].get(number, Gen5FieldPuzzle.FILES[_family].get(Gen5FieldPuzzle.number_of(files, number), &""))


func carries(files: Gen4Files, number: int) -> bool: ## Whether one gets about it in ways that its squares do not tell, a room that the story rebuilds too.
	return machine(files, number) in MACHINES or not shares_matrix(number) and Gen5Matrix.changes(files, matrix_of(number))


func zone_of(number: int) -> int:
	return _zones.zone_of(number)


func side_of(number: int) -> int: ## Squares of a block of that zone.
	return _types.decode_u32(int(_maps[number]["header"]["type"]) * Gen5FieldGround.TYPE_ROW) >> 16


func _matrix(files: Gen4Files, number: int, member: int) -> Gen4Matrix:
	var from: Gen5Matrix = _zones.matrix(member, 0)
	for at: int in from.headers.size():
		from.headers[at] = zone_of(from.headers[at])
	for event: int in Gen5Matrix.EVENT_MARKS.size() if Gen5Matrix.changes(files, member) else 0:
		var state := Gen5State.new()
		Gen5Matrix.mark(state, event, true)
		var then: Gen5Matrix = Gen5Matrix.of(files, member, 0, _game in [RomRegistry.WHITE, RomRegistry.WHITE2], state)
		for at: int in mini(from.lands.size(), then.lands.size()):
			if from.lands[at] != then.lands[at] and Gen4Matrix.NO_LAND not in [from.lands[at], then.lands[at]] \
					and then.lands[at] not in _later.get_or_add(from.lands[at], []):
				_later[from.lands[at]].append(then.lands[at])
	var parts: int = side_of(number) / SIDE
	if parts == 1:
		return from
	var out := Gen4Matrix.new()
	out.width = from.width * parts
	out.height = from.height * parts
	for at: int in out.width * out.height:
		var block := Vector2i(at % out.width, at / out.width)
		var land: int = from.land(block.x / parts, block.y / parts)
		out.lands.append(land if land < 0 else (parts << 8 | block.y % parts << 4 | block.x % parts) << CUT | land)
	return out


func _place(files: Gen4Files, number: int, member: int) -> void:
	super(files, number, member)
	var rails: Gen5Rails = Gen5FieldRails.of_zone(files, number)
	if rails != null:
		_rails[number] = rails
		_blocks[number].append_array([RAILS, 0, RAIL_LAND])
		_lands[RAIL_LAND] = []


func _survey(files: Gen4Files, member: int) -> Array:
	var behaviours := PackedByteArray()
	var kinds := PackedByteArray()
	var heights := PackedInt32Array()
	var layers: Dictionary[int, PackedInt32Array] = {}
	behaviours.resize(SQUARES)
	kinds.resize(SQUARES)
	heights.resize(SQUARES)
	if member != RAIL_LAND:
		kinds.fill(WALL)
		var part: int = member >> CUT
		var number: int = member & (1 << CUT) - 1
		var lands: Array = ([number] + _later.get(number, [])).map(func(one: int) -> Gen5Land: return Gen5Land.parse(files.member(&"land_data", one)))
		var side: int = SIDE * maxi(part >> 8, 1)
		var corner := Vector2i(part & 0xF, part >> 4 & 0xF) * SIDE
		for at: int in SQUARES:
			_tell(_levels_at(lands, side, corner + Vector2i(at % SIDE, at / SIDE)), at, behaviours, kinds, heights, layers)
	return [behaviours, kinds, heights, layers]


func _levels_at(lands: Array, side: int, cell: Vector2i) -> Array[Vector2i]: ## A height and a square for each ground there, the lowest first.
	var out: Array[Vector2i] = []
	for land: Gen5Land in lands:
		for ground: PackedByteArray in land.grounds:
			var level: Vector2i = _terrain.sample(ground, land.own_planes, Gen4FieldGround.centre(cell.x), Gen4FieldGround.centre(cell.y), side)
			if Gen5FieldTiles.kind(level.y) != Gen5FieldTiles.NONE and not out.has(level):
				out.append(level)
	out.sort()
	return out


func _tell(levels: Array[Vector2i], at: int, behaviours: PackedByteArray, kinds: PackedByteArray, heights: PackedInt32Array, layers: Dictionary) -> void:
	var open: Array[Vector2i] = levels.filter(func(level: Vector2i) -> bool: return _crossed(level.y))
	var one: Vector2i = open[-1] if not open.is_empty() else levels[-1] if not levels.is_empty() else Vector2i(0, Gen5FieldTiles.NOWHERE)
	behaviours[at] = _behaviour(Gen5FieldTiles.kind(one.y))
	heights[at] = one.x
	if open.is_empty():
		return
	kinds[at] = _square_kind(one.y)
	if open.size() > 1 and absi(open[0].x - one.x) >= Gen4FieldGround.STEP_LIMIT:
		layers[at] = PackedInt32Array([open[0].x, one.x])
		if _square_kind(open[0].y) & ~APART == WATER and kinds[at] & ~APART == PLAIN:
			behaviours[at] = UNDER_BRIDGE
		kinds[at] |= APART


static func _crossed(square: int) -> bool: ## On foot, over a boulder in its hole, or by water, whose edges are leapt over.
	var what: int = Gen5FieldTiles.kind(square)
	return what in Gen5FieldTiles.SURF_EDGES or what == Gen5FieldTiles.HOLE or not Gen5FieldTiles.shut(square) and not Gen5FieldTiles.LEDGES.has(what)


static func _behaviour(what: int) -> int:
	if Gen5FieldTiles.LEDGES.has(what):
		return what - LATER_LEDGES
	if Gen5FieldTiles.SHUT_SIDES.any(func(side: Array) -> bool: return side.has(what)):
		return what - LATER_WALLS
	return COUNTER if what == Gen5FieldTiles.COUNTER else JOINT if what in Gen5FieldRails.JOINTS else 0


static func _square_kind(square: int) -> int:
	var what: int = Gen5FieldTiles.kind(square)
	if what == Gen5FieldTiles.WATERFALL:
		return FALL | APART
	if what == Gen5FieldTiles.HOLE:
		return NEEDS.find(Gen4FieldMoves.Id.STRENGTH) | APART
	if Gen5FieldTiles.has(square, Gen5FieldTiles.Flag.WATER) or what in Gen5FieldTiles.SURF_EDGES:
		return WATER
	return PLAIN | APART if Gen5FieldTiles.SHUT_SIDES.any(func(side: Array) -> bool: return side.has(what)) else PLAIN


func _land_at(map: int, cell: Vector2i) -> Array:
	return _lands.get(RAIL_LAND, []) if cell.x >> 5 >= RAILS else super(map, cell)


func leads_out(_map: int, _cell: Vector2i) -> bool: ## [method events] leaves out those that do not.
	return true


static func on_rail(line: int, along: int) -> Vector2i: ## A square of a zone's rails.
	return Vector2i(RAILS * SIDE + (line & SIDE - 1), along & SIDE - 1)


func events(files: Gen4Files, number: int) -> Gen4Events:
	var header: Dictionary = _maps[number]["header"]
	var from: Gen5Events = Gen5Events.parse(files.member(&"zone_event", header["events"]))
	var out := Gen4Events.new()
	out.signs.assign(from.signs.map(_placed))
	out.objects.assign(from.people.map(_placed))
	out.triggers.assign(from.triggers.map(_placed))
	out.warps.assign(from.warps.map(_door))
	for warp: Dictionary in from.warps: # Every other square of a wide one leads there too.
		for beside: int in range(1, maxi(int(warp.get("width", 1)), int(warp.get("length", 1)))):
			var step: Vector2i = Vector2i.RIGHT if int(warp["width"]) > 1 else Vector2i.DOWN
			out.warps.append(_door(warp.merged({"x": int(warp["x"]) + step.x * beside, "z": int(warp["z"]) + step.y * beside}, true)))
	_read_starts(files.member(&"scr_seq", header["init_scripts"]), out)
	return out


static func _placed(row: Dictionary) -> Dictionary:
	if not row["rail"]:
		return row
	var at: Vector2i = on_rail(row["line"], row["front"])
	return row.merged({"x": at.x, "z": at.y, "width": 1, "length": 1}, true)


func _door(warp: Dictionary) -> Dictionary:
	return _placed(warp).merged({"map": _zones.zone_of(int(warp["zone"])) if Gen5Events.leads(warp) else -1})


## Scenes stand for the ones Generation 4 starts by a variable, the others each for one of its own.
static func _read_starts(bytes: PackedByteArray, into: Gen4Events) -> void:
	var scenes: Array = Gen5Script.scenes(bytes)
	if not scenes.is_empty():
		into.init_scripts[Gen4Events.Init.FRAME] = scenes
	for when: Gen5Script.When in [Gen5Script.When.ZONE_INIT, Gen5Script.When.ZONE_LOAD, Gen5Script.When.COME_BACK]:
		for script: int in Gen5Script.zone_scripts(bytes, when):
			into.init_scripts[Gen4Events.Init.FRAME + 1 + into.init_scripts.size()] = script


func joints(map: int) -> Array[Vector2i]: ## The squares of a zone beside which one gets on and off its rails.
	var out: Array[Vector2i] = []
	if not _rails.has(map):
		return out
	var blocks: PackedInt32Array = _blocks[map]
	for index: int in range(0, blocks.size(), 3):
		var ground: PackedByteArray = _lands[blocks[index + 2]][0]
		var at: int = ground.find(JOINT)
		while at >= 0:
			out.append(Vector2i(blocks[index], blocks[index + 1]) * SIDE + Vector2i(at % SIDE, at / SIDE))
			at = ground.find(JOINT, at + 1)
	var rails: Gen5Rails = _rails[map]
	for line: int in rails.lines.size():
		for along: int in int(rails.lines[line].length) / Gen5Rails.STEP + 1:
			for aside: int in range(-rails.rows_wide(Vector3i(line, along, 0)), rails.rows_wide(Vector3i(line, along, 0)) + 1):
				var place := Vector3i(line, along, aside)
				if Gen5FieldTiles.kind(rails.square(place)) in Gen5FieldRails.JOINTS:
					var foot: Vector3 = rails.position(Gen5Rails.spot(place)) / 16.0
					out.append(Vector2i(floori(foot.x), floori(foot.z)))
	return out
