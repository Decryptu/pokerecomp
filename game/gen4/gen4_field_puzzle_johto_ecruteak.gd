class_name Gen4FieldPuzzleJohtoEcruteak
extends Gen4FieldPuzzleJohto
## Ecruteak Gym in the dark (`ecruteak.c`): black fog hides all but the people and the candle that each trainer holds.
## `out` has a flag for each candle.

const CANDLE: int = 128
const LAMPS: PackedInt32Array = [124, 125, CANDLE] ## The light of Morty's place, of the entrance and of a candle.
const HOLDERS: Array[int] = [2, 3, 4, 5] ## `obj_T27GYM0101_itako` and the next three.
const WITHOUT: int = 250 ## `SPRITE_ITAKO_`
const SLOPE: int = 10 ## `GX_FOGSLOPE_0x0020`
const LEAD: float = 256.0 ## `FX32_CONST(0.0625)`, how far people are drawn before the floor.
const PAUSE: int = 31
const SMALLEST: int = 4

var _bearer: Gen4Object = null ## Walks up to the player with a candle.


func begin(_how: int) -> void:
	kept["out"] = [false, false, false, false]


func enter() -> void:
	var table := PackedByteArray()
	table.resize(32)
	table.fill(127)
	field.put({"kind": "fog", "colour": Color.BLACK, "slope": SLOPE, "offset": 0, "table": table, "people": false, "lead": LEAD})
	field.put({"kind": "lamps", "models": LAMPS})
	for candle: int in HOLDERS.size():
		var holder: Gen4Object = field.crowd.find(HOLDERS[candle])
		if holder != null and not kept.out[candle]:
			field.props.add(PROP + candle, CANDLE, spot(holder.position))


func step() -> void: ## `SysTask_MoveCandleToFollowMapObject`
	if _bearer != null:
		field.props.move(PROP + HOLDERS.find(_bearer.id), spot(_bearer.position))


func carry(who: Gen4Object) -> void: ## `EcruteakGymmick_BindCandleToTrainerObject`
	_bearer = who if who != null and who.id in HOLDERS else null


func put_down() -> void:
	_bearer = null


func put_out(who: Gen4Object) -> void: ## `EcruteakGymmick_ExtinguishCandle`
	var candle: int = HOLDERS.find(who.id) if who != null else -1
	if candle < 0:
		return
	await field.wait(PAUSE)
	field.sound(&"SEQ_SE_GS_ROUSOKU_KIERU")
	for part: int in range(2, SMALLEST + 1):
		await field.ticked
		field.props.stretch(PROP + candle, Vector3.ONE / part)
	await field.ticked
	field.props.take_away(PROP + candle)
	kept.out[candle] = true
	who.gfx = WITHOUT
	await field.ticked
