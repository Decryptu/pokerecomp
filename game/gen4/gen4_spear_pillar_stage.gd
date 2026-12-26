class_name Gen4SpearPillarStage
extends RefCounted

## A stage of the Spear Pillar's cutscene. The first and the last have the same floor, people and shadows, and the two
## bubbles Dialga and Palkia stand in.

const ARCHIVE: StringName = &"demo_tengan_gra"
const FLOOR: int = 46
const SHOCKWAVE: int = 24
const SHADOW: int = 65
const BUBBLES: Array[int] = [66, 68]
const BUBBLES_AT: Array[Vector3] = [Vector3(-50, 0, -50), Vector3(50, 0, -50)]
const PLAYERS: Array[int] = [61, 63] ## A boy's and a girl's.
const PLAYER_AT := Vector3(1, 0, 140)
const CYRUS: int = 13
const CYRUS_AT := Vector3(1, 0, 60)
const SHADOW_SIZE := Vector3(1.2, 1.0, 1.2)
const PERSON_SPEED: float = 0.25
const BUBBLE_SPEED: float = 0.5
const EYE := {&"distance": 0x13C805, &"angle": -0x29FE, &"half_view": 0xC01, &"clip": Vector2(10, 1008)}
const PAN: int = 80 ## Dialga is heard on the left, Palkia on the right.

var page: Gen4SpearPillarPage: ## Which owns the stage, so that the stage must not keep it.
	get:
		return _owner.get_ref()
var bubbles: Array[Gen4SpearPillarModel] = []
var player: Gen4SpearPillarModel
var cyrus: Gen4SpearPillarModel
var shadows: Array[Gen4SpearPillarModel] = [] ## Dialga's, Palkia's, the player's and Cyrus's.
var _owner: WeakRef


func _init(owner: Gen4SpearPillarPage) -> void:
	_owner = weakref(owner)


func run() -> void:
	pass


func step() -> void: ## What goes on by itself, once [method run] has had its turn.
	for index: int in shadows.size():
		var who: Gen4SpearPillarModel = [bubbles[0], bubbles[1], player, cyrus][index]
		shadows[index].actor.at = who.actor.at - (Vector3(1, 0, 2) if index > 1 else Vector3(0, 0, 2))


func _bubbles() -> void:
	for index: int in BUBBLES.size():
		bubbles.append(page.act(BUBBLES[index], [BUBBLES[index] + 1], BUBBLES_AT[index]))
		bubbles[index].playing = true
		bubbles[index].looping = true
		bubbles[index].speed = BUBBLE_SPEED


func _people() -> void:
	player = _person(PLAYERS[page.state.gender], PLAYER_AT)
	cyrus = _person(CYRUS, CYRUS_AT)
	for index: int in 4:
		shadows.append(page.act(SHADOW))
		shadows[index].actor.size = SHADOW_SIZE


func _person(model: int, at: Vector3) -> Gen4SpearPillarModel:
	var out: Gen4SpearPillarModel = page.act(model, [model + 1], at)
	out.speed = PERSON_SPEED
	return out
