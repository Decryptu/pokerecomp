class_name Gen5KeyPage
extends Gen5LinkPage
## A key of the sequels' Key System is won (`KeySystemFlow_SequenceGameClear`): it opens its lock, or passes by when that was open.

enum Told { EASY = 89, CHALLENGE, TREEHOLLOW, TOWER, IRON = 103, ICEBERG, EASY_AGAIN = 107, CHALLENGE_AGAIN, IRON_AGAIN, ICEBERG_AGAIN }
const OPENED: Dictionary[Gen5Keys.Kind, Vector3i] = { ## What it opens, and what is told, the first time and later.
	Gen5Keys.Kind.EASY: Vector3i(Text.EASY, Told.EASY, Told.EASY_AGAIN),
	Gen5Keys.Kind.CHALLENGE: Vector3i(Text.CHALLENGE, Told.CHALLENGE, Told.CHALLENGE_AGAIN),
	Gen5Keys.Kind.IRON: Vector3i(Text.IRON, Told.IRON, Told.IRON_AGAIN),
	Gen5Keys.Kind.ICEBERG: Vector3i(Text.ICEBERG, Told.ICEBERG, Told.ICEBERG_AGAIN),
}
const CITY_TOLD: Dictionary[StringName, Told] = {RomRegistry.BLACK2: Told.TOWER, RomRegistry.WHITE2: Told.TREEHOLLOW}
const PASS_IN := Rect2i(128, -32, 0, 136)
const PASS_OUT := Rect2i(128, 104, 0, 184)

var _kind: Gen5Keys.Kind


func _init(game_data: GameData, game_state: Gen4State, kind: Gen5Keys.Kind) -> void:
	super(game_data, game_state)
	_kind = kind
	Gen4Talk.drop(_title)
	top.drop(Layer.PICTURE)


func _tell() -> void:
	sounds.append({"kind": "push_music", "id": SONG, "frames": 0})
	shade(DARK, 0, 0)
	await shaded()
	if _kind == Gen5Keys.Kind.CITY:
		await _pass(CITY_KEY_ROWS[data.id], CITY_TOLD[data.id])
	elif Gen5Keys.usable(state, _kind):
		await _pass(KEY_ROWS[_kind], OPENED[_kind].z)
	else:
		await _unlock(_texts[OPENED[_kind].x], KEY_ROWS[_kind], _texts[OPENED[_kind].y], null)
	Gen5Keys.win(state, _kind)
	shade(0, DARK, 0)
	await shaded()
	sounds.append({"kind": "pop_music", "out": 0, "in": 0})
	finish({})


func _pass(row: int, told: int) -> void:
	var key: Gen4Sprite = _new_key(row)
	await _fall(key, PASS_IN)
	await _say(_box(top, TALK), _texts[told])
	await _move([key], PASS_OUT, 40)
