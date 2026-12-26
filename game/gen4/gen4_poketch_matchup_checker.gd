class_name Gen4PoketchMatchupChecker
extends Gen4PoketchApp
## `matchup_checker`: how well two of the party would do at the day care, told by two Luvdisc that swim towards
## each other as far as they like it.

enum Act { SWIM, BACK, WAIT, SOUND, TURN, LOVE } ## Commands of [constant TALES]; the first three take the steps that follow.

const LEFT: int = 0
const RIGHT: int = 1
const CHECK: int = 0 ## The zone of the button; those of the two Pokémon follow.
const BUTTON := Vector2i(112, 148)
const UP: int = 9
const DOWN: int = 10
const METER := Vector2i(112, 32)
const FULL: int = 4 ## The meter's sequence; the ones before it fill none to three of its hearts.
const FISH: Array[Vector2i] = [Vector2i(48, 88), Vector2i(176, 88)]
const LOOKS_RIGHT: int = 5
const LOOKS_LEFT: int = 6
const IN_LOVE: int = 7 ## The left one's; the right one's follows.
const PLACES: Array[Vector2i] = [Vector2i(48, 140), Vector2i(176, 140)]
const FACES_LEFT: int = 4
const FACES_RIGHT: int = 5
const FIRST_ROW: int = 1
const APART: StringName = &"SEQ_SE_DP_POKETCH_013"
const NEARER: StringName = &"SEQ_SE_DP_POKETCH_012"
const TOGETHER: StringName = &"SEQ_SE_DP_POKETCH_014"
const TALES: Array[Array] = [ ## For each [enum Gen4FieldDaycare.Bond].
	[Act.SWIM, 16, Act.SOUND, NEARER, Act.SWIM, 16, Act.SOUND, NEARER, Act.SWIM, 16, Act.SOUND, NEARER, Act.WAIT, 16, Act.SOUND, TOGETHER, Act.LOVE, 0, Act.WAIT, 16],
	[Act.SWIM, 16, Act.SOUND, NEARER, Act.SWIM, 16, Act.SOUND, NEARER],
	[Act.SWIM, 16, Act.SOUND, NEARER],
	[Act.SWIM, 16, Act.WAIT, 16, Act.TURN, 0, Act.SOUND, APART, Act.BACK, 16],
]

var _party: Array[Dictionary] = [] ## All but the eggs.
var _chosen: Array[int] = [0, 0]
var _icons: Array[Gen4Sprite] = [null, null]
var _fish: Array[Gen4Sprite] = []
var _meter: Gen4Sprite
var _button: Gen4Sprite
var _down: bool = false
var _tale: Array = [] ## What is being told, from [member _next] on.
var _next: int = 0
var _way: int = 0
var _left: int = 0 ## Steps of the command that goes on.
var _off: int = 0 ## How far the Luvdisc are from their places.


func open() -> void:
	paper(71, 70)
	colour_icons(FIRST_ROW)
	for mon: Dictionary in state.party:
		if not bool(mon.egg):
			_party.append(mon)
	var pair: bool = _party.size() > 1
	_chosen[RIGHT] = int(pair)
	var look: Gen4Cells = cells(74, 72, 73)
	_button = add(look, UP if pair else DOWN, BUTTON)
	_meter = add(look, 0, METER, 1)
	for side: int in 2:
		_fish.append(add(look, LOOKS_RIGHT + side, FISH[side]))
	_fish[RIGHT].visible = pair
	for side: int in mini(_party.size(), 2):
		_show(side)
	buttons.add(92, 128, 132, 168)
	buttons.add(24, 130, 72, 164)
	buttons.add(152, 130, 200, 164)


func _show(side: int) -> void: ## `UpdateMonIcon`
	if _icons[side] != null:
		remove(_icons[side])
	var mon: Dictionary = _party[_chosen[side]]
	var turned: bool = side == LEFT and not bool(Gen4Mon.record(watch.data, int(mon.species), int(mon.form)).no_flip)
	_icons[side] = icon(int(mon.species), int(mon.form), false, FACES_RIGHT if turned else FACES_LEFT, PLACES[side], 0, FIRST_ROW)


func step() -> void:
	if not _tale.is_empty():
		_tell()
	elif _down:
		_let_go()
	elif buttons.took(Gen4PoketchButtons.Event.TOUCH):
		if buttons.button != CHECK:
			_change(buttons.button - 1)
		elif _party.size() > 1:
			_down = true
			_button.play(DOWN)
			sound(PUSHED)
		else:
			sound(REFUSED)


func _change(side: int) -> void: ## To the next one that is not at the other side.
	if _party.size() <= 2:
		return
	for tries: int in 2:
		_chosen[side] = (_chosen[side] + 1) % _party.size()
		if _chosen[side] != _chosen[1 - side]:
			break
	var mon: Dictionary = _party[_chosen[side]]
	cry(int(mon.species), int(mon.form))
	_show(side)
	_settle()


func _settle() -> void: ## `ResetIndicatorPositions`
	_off = 0
	for side: int in 2:
		_fish[side].play(LOOKS_RIGHT + side)
		_fish[side].position = Vector2(FISH[side])
	_meter.play(0)


func _let_go() -> void:
	if buttons.event not in [Gen4PoketchButtons.Event.DRAG, Gen4PoketchButtons.Event.TAP]:
		return
	_down = false
	_button.play(UP)
	if buttons.event == Gen4PoketchButtons.Event.TAP:
		var bond: int = watch.field().daycare.bond(_party[_chosen[LEFT]], _party[_chosen[RIGHT]])
		_settle()
		_meter.play(Gen4FieldDaycare.Bond.NONE - bond)
		_tale = TALES[bond]
		_next = 0
		_begin()


func _tell() -> void: ## `RunAnimationSequence`
	if _left > 0:
		_left -= 1
		_off += _way
		for side: int in 2:
			_fish[side].position.x = FISH[side].x + (_off if side == LEFT else -_off)
	if _left == 0:
		_begin()


func _begin() -> void: ## Commands up to one that takes time; a wait ends a step after its last.
	while _next < _tale.size():
		var act: Act = _tale[_next]
		var what: Variant = _tale[_next + 1]
		_next += 2
		match act:
			Act.SWIM, Act.BACK, Act.WAIT:
				_way = 1 if act == Act.SWIM else -1 if act == Act.BACK else 0
				_left = int(what) + int(act == Act.WAIT)
				return
			Act.SOUND: sound(what)
			Act.TURN:
				_fish[LEFT].play(LOOKS_LEFT)
				_fish[RIGHT].play(LOOKS_RIGHT)
			Act.LOVE:
				_fish[LEFT].play(IN_LOVE)
				_fish[RIGHT].play(IN_LOVE + 1)
				_meter.play(FULL)
	_tale = []
