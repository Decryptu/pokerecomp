class_name Gen4FieldPuzzleLift
extends Gen4FieldPuzzle
## The platform lifts of Iron Island and the Pokémon League (`platform_lift.c`).

const MAPS: Array[int] = [291, 293, 294, 176, 178, 180, 182, 184, 185] ## In the order of their table.
const DOORS: Array[int] = [26, 48, 15, 15, 15, 15, 15, 23, 18] ## Coming in on this row is coming in below.
const ISLAND: int = 3 ## The first three are Iron Island's.
const SIZE: int = 24 ## Of a row: two heights, a square, whether it only goes up, whether the land lacks its prop.
const MODELS: Array[int] = [258, 502]
const LONE := Vector3(16 * 19 + 8, 0, 16 * 44 + 8) ## Where the prop goes that the land lacks.
const LEAGUE_RIDE: StringName = &"SEQ_SE_DP_ELEBETA4"
const TAG: int = 0
const PLATE: int = 0

var _row: PackedByteArray


func begin(_how: int) -> void:
	var which: int = MAPS.find(field.map)
	var below: bool = field.features.entrance.y == DOORS[which]
	kept["lift"] = which
	kept["league"] = which >= ISLAND
	kept["floor"] = 0 if below else 1
	kept["unused"] = below or which < ISLAND


func enter() -> void:
	_row = Gen4Tables.of(field.data.gen4_files(), &"platform_lifts").slice(int(kept["lift"]) * SIZE, (int(kept["lift"]) + 1) * SIZE)
	if _row.decode_u32(20) != 0:
		field.props.add(TAG, MODELS[0], LONE)
	else:
		field.props.hold(field.ground, MODELS, TAG)
	var at: Vector3 = field.props.place_of(TAG)
	at.y = _height(int(kept["floor"]))
	field.props.move(TAG, at)
	_lay()


func _height(level: int) -> float: ## Units, of the floor below or above.
	return _row.decode_s32(level * 4) / float(Gen4Object.UNIT)


func _lay() -> void:
	field.ground.set_plate(PLATE, Rect2i(_row.decode_s32(8), _row.decode_s32(12), 3, 2), _row.decode_s32(int(kept["floor"]) * 4))


func work(_which: int = 0) -> void: ## `PlatformLift_Trigger`
	var up: bool = int(kept["floor"]) == 0
	if not up and _row.decode_u32(16) != 0:
		return
	var island: bool = int(kept["lift"]) < ISLAND
	kept["floor"] = 1 if up else 0
	await raise_player(TAG, _height(int(kept["floor"])), 2.0 if up and not island else 1.0, RIDE if island else LEAGUE_RIDE, _lay)
