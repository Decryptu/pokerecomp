class_name Gen4FieldPuzzleHearthomeDp
extends Gen4FieldPuzzle
## The lift between two floors of rooms in Diamond's and Pearl's Hearthome Gym (`ov06_0224186C`). Its sums are scripts.

const MODEL: int = 258
const TAG: int = 0
const PLATE: int = 0
const AREA := Rect2i(8, 13, 3, 2)
const PLACE := Vector3(152, 0, 216)
const TOP: int = 160 ## Units.
const DOOR: int = 22 ## The row of each room's lower door.
const OPEN: int = 0x98D ## A flag, from the cave of Celestic Town: until then the lift stays above.


func begin(_how: int) -> void: ## `InitHearthomeGym`: whoever comes in above finds it there.
	kept["up"] = field.features.entrance.y != DOOR or not field.state.flag(OPEN)


func enter() -> void:
	field.props.add(TAG, MODEL, PLACE + Vector3(0, _height(), 0))
	_lay()


func _height() -> int:
	return TOP if kept["up"] else 0


func _lay() -> void:
	field.ground.set_plate(PLATE, AREA, _height() * Gen4Object.UNIT)


func work(_which: int = 0) -> void: ## `MoveHearthomeGymElevator`: the way is the player's to tell.
	kept["up"] = field.player.body.position.y == 0
	await raise_player(TAG, _height(), 1.0, RIDE, _lay)
