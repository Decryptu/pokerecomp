class_name Gen5AvenueCounter
extends Gen5Counter

## Choosing one of Join Avenue's people (`scrcmd_resort_shop.c`), with the camera turned on them. [Gen5AvenueTill] and [Gen5AvenueOrder] do more.

enum Watch { PLAYER, SHOP, STILL }

const Hide = Gen5FieldPuzzleAvenue.Hide
const Text = Gen5AvenueView.Text
const YAWS: Array[int] = [0x8000, 0, 0x3FFF, 0xC000]
const MOVES: Array[Vector3] = [Vector3(-70, 0, 0), Vector3(70, 0, 0), Vector3(0, 0, -70), Vector3(0, 0, 70)]
const STREET_ENDS := Vector2i(32, 80) ## Squares.
const EAST: int = 17
const GATE: int = 65

var _row: Dictionary
var _view: Gen5AvenueView ## [member _shown].
var _limited: bool = true


func _init(over: Gen4Page, field: Gen5Field, row: Dictionary) -> void: ## [param row] is the script's.
	super(over, null, {})
	_field = field
	_row = row
	field.fade(true)
	_doing = _once_faded.bind(_open)


func _once_faded(_pad: Gen4Pad, then: Callable) -> void:
	if not _field.fades.running():
		then.call()


func _open() -> void:
	_look_at(_watch())
	_hide(Hide.CUSTOMERS)
	_view = _make_view()
	_shown = _view
	_view.lay(_entries())
	_field.fade(false)
	_doing = _once_faded.bind(_begin)


func _watch() -> Watch:
	return Watch.PLAYER


func _make_view() -> Gen5AvenueView:
	return Gen5AvenueView.new(page)


func _begin() -> void:
	_doing = _browse


func _look_at(from: Watch) -> void: ## `JoinAvenueShop_SetCamera`
	var camera: Gen5FieldCamera = _field.camera
	var way: int = _way(from)
	camera.take()
	_limited = camera.limited
	camera.limited = false
	camera.unbind()
	camera.yaw = YAWS[way]
	camera.target += MOVES[way]


func _way(from: Watch) -> int:
	match from:
		Watch.SHOP:
			var who: Array[int] = (_field.puzzle as Gen5FieldPuzzleAvenue).person_of(_field.host.target)
			return 2 if not who.is_empty() and who[1] % 2 == 1 else 3
		Watch.STILL:
			return 1
	var body: Gen4Object = _field.player.body
	var ahead: Vector2i = Vector2i(body.tile.x, body.tile.z) + Gen4Object.STEPS[body.facing]
	if not Rect2i(Vector2i.ZERO, STREET_ENDS).has_point(ahead):
		return 0
	return 3 if ahead.x >= EAST and ahead.y < GATE else 1


func _hide(how: Hide) -> void:
	if _field.puzzle is Gen5FieldPuzzleAvenue:
		(_field.puzzle as Gen5FieldPuzzleAvenue).hide(how, _field.host.target)


func _entries() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for one: Dictionary in _row.people:
		var keeps: bool = int(one.shop) >= 0
		var number: Dictionary = {1: str(out.size() + 1)}
		out.append({"name": _view.text(Text.SHOP_ROW if keeps else Text.ASSISTANT_ROW, number.merged({0: one.name})), "right": "", "look": one.look,
			"about": _view.text(Text.KEEPER + int(one.shop) if keeps else Text.ASSISTANT + out.size(), (one.words as Dictionary).merged(number))})
	return out


func _ask_for(place: int) -> void:
	var one: Dictionary = _row.people[place]
	var words: Dictionary = {0: one.name, 2: one.who}
	_tell(Gen4Text.filled(_row.question, words), _await_answer.bind(func() -> void:
		_tell(Gen4Text.filled(_row.done, words), _finish.bind(place))))


func _back_to_goods() -> void:
	_view.entries = _entries()
	super()


func _leave() -> void:
	_finish(null)


func _finish(with: Variant) -> void:
	answer = with
	_field.fade(true)
	_doing = _once_faded.bind(_go_back)


func _go_back() -> void:
	_shown.close()
	_shown = null
	_hide(Hide.NOBODY)
	_field.camera.limited = _limited
	_field.camera.go_back(1)
	_field.camera.rebind()
	_field.camera.give_back()
	_field.fade(false)
	_doing = _once_faded.bind(func() -> void: done = true)
