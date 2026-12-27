class_name Gen5FieldPuzzleBoat
extends Gen5FieldPuzzle
## The Royal Unova: a [Gen5Boat] that sails while the player walks about, from one script to the other.

const ARRIVAL: int = 1 ## The script at the end of the cruise.
const BELL: StringName = &"SEQ_SE_FLD_78"
const NOBODY: int = 10

var boat: Gen5Boat


func enter() -> void:
	_board()


func _board() -> void: ## The zone's first scripts ask before the machinery is there.
	if boat == null:
		boat = Gen5Boat.new(kept, table(&"boat_guests"), field.state.random)


func step() -> void:
	super()
	if not boat.sailing():
		return
	if field.idle() and boat.tick():
		field.run_script(ARRIVAL)
	if boat.bell():
		field.sound(BELL)


func boat_create(values: PackedInt32Array) -> void:
	_board()
	if not boat.sailing():
		boat.set_sail(int(field.clock.now.call().weekday), values.is_empty() or field.state.flag(values[0]))


func boat_free(_values: PackedInt32Array) -> void:
	kept.clear()


func boat_get_info(values: PackedInt32Array) -> int:
	return boat.tell(values[0] as Gen5Boat.Told) if boat.sailing() else 0


func boat_advance_clock(values: PackedInt32Array) -> void:
	boat.pass_time(values[0], values[1] != 0)


func boat_set_trainer_info(values: PackedInt32Array) -> void:
	if values[1] == Gen5Boat.Room.BEATEN and values[3] == 1:
		boat.beat(values[0])


func boat_stop_clock(_values: PackedInt32Array) -> void:
	if boat.sailing():
		boat.moor()


func boat_get_room_value(values: PackedInt32Array) -> int:
	_board()
	var what := values[1] as Gen5Boat.Room
	if boat.sailing() and Gen5Boat.COLUMNS.has(what):
		return boat.room(values[0], what, values[2] if what == Gen5Boat.Room.WORD else 0)
	return NOBODY if what == Gen5Boat.Room.LOOK else 0


func pleasure_boat_get_room_info(values: PackedInt32Array) -> int: ## The sequels' name for the same.
	return boat_get_room_value(values)


func call_royal_unova_view(_values: PackedInt32Array) -> int: ## Whether they looked until the cruise was over.
	field.ask({"kind": "screen", "screen": "royal_unova", "from": int(kept.get("clock", 0))}, func(frame: int) -> void:
		if frame > 0:
			boat.look_out(frame))
	while field.asking:
		await field.passed
	return int(field.answered == 0)
