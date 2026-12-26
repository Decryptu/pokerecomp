class_name Gen4FieldPuzzleDistortionData
extends RefCounted
## The constants of Platinum's overlay 9, read where they lie: the table `distortion` holds all of them, and what
## points at another row does so by its address. Squares are whole tiles, heights too, counted over all the floors.

const BASE: int = 0x02251210
const LINKS: int = 0x022530A4 ## `sDistWorldMapConnectionList`: a map, the one above, the one below.
const EVENTS: int = 0x02252D38 ## `sMapEvents`
const PEOPLE: int = 0x02252EB4 ## `sMapObjectEvents`
const LIFTS: int = 0x02252C38 ## `sMovingPlatformsMapTemplates`
const PATHS: int = 0x02253830 ## `sElevatorPlatformPaths`
const PROPS: int = 0x02252548 ## `sSimplePropsMapTemplates`
const PITS: int = 0x0225311C ## `sBoulderFallLocations`
const ANIMATED: int = 0x022531D0 ## `sPropAnimInfoByKind`
const OFFSETS: int = 0x02253298 ## `sPropInitialPosOffsetByKind`
const SCALES: int = 0x022533C4 ## `sPropScaleByKind`
const MODELS: int = 0x02252FD0 ## `sProp3DModelNARCIndexByKind`
const MOVES: int = 0x022514A4 ## `sPropAnimSetNARCIndexByKind`
const CLOUDS: int = 0x02253680 ## `sSkyCloudsTemplates`
const CLOUD_ROW: int = 48
const CLOUD_COUNT: int = 9
const CLOUD_TURNS: int = 0x02252C08 ## `sSkyCloudsRotAngleDeltas`
const CLOUD_GROUPS: int = 4

const NOWHERE: int = 593 ## `MAP_HEADER_COUNT`, which ends the lists.
const FLOORS: int = 10
const LIFT_FLOORS: int = 8 ## Rows of [constant LIFTS], which nothing ends.
const UNITS: float = 4096.0
const LAST_COMMAND: int = 18 ## `EVENT_CMD_END`

var bytes: PackedByteArray


func _init(files: Gen4Files) -> void:
	bytes = Gen4Tables.of(files, &"distortion")


func half(address: int) -> int:
	return bytes.decode_s16(address - BASE)


func word(address: int) -> int:
	return bytes.decode_u32(address - BASE)


func number(address: int) -> int:
	return bytes.decode_s32(address - BASE)


func vector(address: int) -> Vector3i: ## `VecFx32`
	return Vector3i(number(address), number(address + 4), number(address + 8))


func square(address: int) -> Vector3i: ## Three halves.
	return Vector3i(half(address), half(address + 2), half(address + 4))


func above(map: int) -> int:
	return _link(map, 4)


func below(map: int) -> int:
	return _link(map, 8)


func _link(map: int, which: int) -> int:
	for row: int in FLOORS:
		if word(LINKS + row * 12) == map:
			return word(LINKS + row * 12 + which)
	return NOWHERE


func _list(table: int, map: int, rows: int = FLOORS) -> int: ## Where the rows of a map begin, 0 for none.
	for row: int in rows:
		if word(table) == NOWHERE:
			break
		if word(table) == map:
			return word(table + 4)
		table += 8
	return 0


func _pointed(table: int, map: int, rows: int = FLOORS) -> PackedInt32Array: ## The addresses a map's own list gives, up to the first 0.
	var out := PackedInt32Array()
	var at: int = _list(table, map, rows)
	while at != 0 and word(at) != 0:
		out.append(word(at))
		at += 4
	return out


## `DistWorldEvent`: what happens to whoever comes to a square, `{at, when, value, commands}`.
func events(map: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var at: int = _list(EVENTS, map)
	while at != 0 and word(at + 12) != 0:
		out.append({"at": Vector3i(half(at), half(at + 2), number(at + 4)), "when": half(at + 8), "value": half(at + 10), "commands": word(at + 12)})
		at += 16
	return out


func commands(address: int) -> Array[Vector2i]: ## The kind of each, and where what it needs is.
	var out: Array[Vector2i] = []
	while word(address) != LAST_COMMAND:
		out.append(Vector2i(word(address), word(address + 4)))
		address += 8
	return out


## `DistWorldObjectEvent`: `{when, value, turned, angle, row}`, the last as [Gen4Events] gives them.
func people(map: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for at: int in _pointed(PEOPLE, map):
		out.append({
			"when": half(at), "value": half(at + 2), "turned": half(at + 4) != 0, "angle": half(at + 6), "row": Gen4Events.object_at(bytes, at + 8 - BASE),
		})
	return out


## `DistWorldMovingPlatformTemplate`: `{index, at, path, dir, there, kind, flag}`.
func lifts(map: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for at: int in _pointed(LIFTS, map, LIFT_FLOORS):
		out.append({
			"index": half(at), "at": square(at + 2), "path": half(at + 8), "dir": half(at + 10), "there": word(at + 12), "kind": word(at + 16),
			"flag": word(at + 20),
		})
	return out


## `DistWorldElevatorPlatformPath`: `{next, by, change, speed, sets, clears}`, the speed in 20.12.
func path(index: int) -> Dictionary:
	var at: int = PATHS + index * 32
	return {"next": half(at + 2), "by": square(at + 4), "change": square(at + 10), "speed": vector(at + 16), "sets": half(at + 28), "clears": half(at + 30)}


func props(map: int) -> Array[Dictionary]: ## `DistWorldSimplePropTemplate`: no map has more than one.
	var at: int = _list(PROPS, map)
	if at == 0:
		return []
	return [{"kind": half(at + 4), "at": square(at + 6), "when": half(at + 12), "value": half(at + 14)}]


func pits() -> Array[Dictionary]: ## `DistWorldBoulderFallLocation`: `{map, at, flag}`, the flag of a pit that is no goal below 0.
	var out: Array[Dictionary] = []
	var at: int = PITS
	while word(at) != NOWHERE:
		out.append({"map": word(at), "at": Vector2i(half(at + 4), half(at + 6)), "flag": number(at + 8)})
		at += 12
	return out


func model(kind: int) -> int: ## A member of `fldeff`.
	return number(MODELS + kind * 4)


func moves(kind: int) -> PackedInt32Array: ## The animations that go with it there.
	if number(ANIMATED + kind * 8 + 4) != 0:
		return PackedInt32Array()
	return PackedInt32Array([number(MOVES + half(ANIMATED + kind * 8 + 2) * 4)])


func offset(kind: int) -> Vector3i:
	return vector(OFFSETS + kind * 12)


func scale(kind: int) -> Vector3:
	return Vector3(vector(SCALES + kind * 12)) / UNITS


func clouds() -> Array[Dictionary]: ## `sSkyCloudsTemplates`: angles and speeds in 4096ths of a degree.
	var out: Array[Dictionary] = []
	for index: int in CLOUD_COUNT:
		var at: int = CLOUDS + index * CLOUD_ROW
		out.append({
			"kind": number(at), "group": number(at + 4), "angle": number(at + 8), "turned": number(at + 12), "away": number(at + 16), "speed": number(at + 20),
			"middle": Vector2(number(at + 24), number(at + 28)) / NdsFixed.ONE, "scale": number(at + 36) / float(NdsFixed.ONE),
		})
	return out


func turning(sky: int, group: int) -> int: ## `sSkyCloudsRotAngleDeltas`
	return number(CLOUD_TURNS + (sky * CLOUD_GROUPS + group) * 4)
