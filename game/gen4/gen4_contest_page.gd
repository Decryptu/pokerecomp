class_name Gen4ContestPage
extends Gen4ToldPage
## One round of a Super Contest (`overlay017`).

const SCENE: int = 6 ## `SOUND_SCENE_CONTEST`.
const SONG: String = "SEQ_CON_TEST"
const OPENS := Vector2i(31, 31) ## In what shapes the upper and the lower screen come, of [constant Gen4Wipe.ROWS].
const CLOSES := Vector2i(32, 32) ## And how they go.

var contest: Gen4SuperContest
var art: Gen4ContestArt


func _init(of: Gen4SuperContest) -> void:
	super(of.data, of.state)
	contest = of
	art = Gen4ContestArt.new(data)


func begin(song: bool = true, shapes: Vector2i = OPENS) -> void:
	if song:
		sounds.append({"kind": "scene", "scene": SCENE, "id": SONG})
	wipe_in_turn(false, top, bottom, shapes)


func end(answer: Dictionary = {}, shapes: Vector2i = CLOSES) -> void:
	wipe_in_turn(true, bottom, top, Vector2i(shapes.y, shapes.x), finish.bind(answer))
