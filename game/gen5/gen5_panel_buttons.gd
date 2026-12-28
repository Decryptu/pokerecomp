class_name Gen5PanelButtons
extends RefCounted

## The buttons of one screen of a battle's touch panel (`btlv_scd.c`): where the pen meets each, the
## colours that light up with it, and where the pad leads a cursor from one to the next.

enum Way { UP, DOWN, LEFT, RIGHT }
enum Reach { CHOSEN, OWN_CHOSEN, ALLY, FOE, AROUND, FOES_AROUND, PARTY, USER, ALL, RANDOM_FOE, FIELD, FOE_SIDE, OWN_SIDE, DEPENDS } ## `MOVE_TARGET_*`

class Stop: ## Of the cursor.
	var button: int
	var ways: Array[int]
	var corners: Array[Vector2i]

	func _init(on: int, leads: Array[int], at: Array[Vector2i]) -> void:
		button = on
		ways = leads
		corners = at


const NOWHERE: int = -99
const LAST_TURN: int = 50 ## To the first of the two buttons that turn, or to the second if the cursor came from it.
const FIGHT: int = 0
const BAG: int = 1
const POKEMON: int = 2
const RUN: int = 3
const BACK: int = 4 ## After the four moves,
const TURN_LEFT: int = 5 ## and then what a rotation battle has, or a triple one in this one's place.
const TURN_RIGHT: int = 6
const COMMANDS: Array[Rect2i] = [Rect2i(0, 24, 255, 120), Rect2i(0, 144, 80, 48), Rect2i(176, 144, 79, 48), Rect2i(88, 152, 80, 40)]
const COMMAND_ROWS: Array[int] = [0x3, 0x4, 0x8, 0x10]
const COMMAND_WAYS: Array[Array] = [[NOWHERE, -1, 1, 2], [0, NOWHERE, NOWHERE, 3], [0, NOWHERE, 3, NOWHERE], [0, NOWHERE, 1, 2]]
const MOVES: Array[Rect2i] = [Rect2i(0, 32, 128, 48), Rect2i(128, 32, 127, 48), Rect2i(0, 80, 128, 48), Rect2i(128, 80, 127, 48)]
const LEAVE := Rect2i(176, 144, 79, 48)
const SHIFT := Rect2i(0, 144, 80, 48)
const TURNS: Array[Rect2i] = [Rect2i(0, 152, 80, 40), Rect2i(80, 152, 80, 40)]
const STRUGGLE := Rect2i(64, 56, 128, 48)
const MOVE_ROWS: Array[int] = [0x200, 0x400, 0x800, 0x1000, 0x10, 0x4, 0x8]
const ANSWERS: Array[Rect2i] = [Rect2i(0, 32, 255, 48), Rect2i(0, 80, 255, 48)]
const ANSWER_ROWS: Array[int] = [0x4, 0x8]
const PLACES: Array[Array] = [ ## Of the targets, by battler, where two stand on a side and where three do.
	[Rect2i(0, 88, 128, 40), Rect2i(128, 32, 127, 56), Rect2i(128, 88, 127, 40), Rect2i(0, 32, 128, 56)],
	[Rect2i(8, 88, 80, 40), Rect2i(168, 32, 80, 56), Rect2i(88, 88, 80, 40), Rect2i(88, 32, 80, 56), Rect2i(168, 88, 80, 40), Rect2i(8, 32, 80, 56)],
]
const FIRST_ROW: int = 7 ## Of the targets' colours, from the leftmost foe on.
const LEAVE_ROW: int = 0x10
const ALONE: Array[Reach] = [Reach.USER, Reach.RANDOM_FOE, Reach.DEPENDS]

var areas: Array[Rect2i] = []
var rows: Array[int] = []
var stops: Array[Stop] = []
var enabled: Array[bool] = []
var back: int = NOWHERE ## What B stands for.
var leaves: int = NOWHERE ## The button that sounds like leaving.


func _add(area: Rect2i, lit: int) -> void:
	areas.append(area)
	rows.append(lit)
	enabled.append(true)


func _stop(button: int, ways: Array) -> void:
	stops.append(Stop.new(button, Array(ways, TYPE_INT, &"", null), _corners([areas[button]])))


static func _corners(over: Array) -> Array[Vector2i]:
	var whole: Rect2i = over[0]
	for area: Rect2i in over:
		whole = whole.merge(area)
	return [whole.position, Vector2i(whole.end.x, whole.position.y), Vector2i(whole.position.x, whole.end.y), whole.end]


static func command(later: bool) -> Gen5PanelButtons: ## [param later]: there is a choice before to go back to, in Run's place.
	var out := Gen5PanelButtons.new()
	for index: int in COMMANDS.size():
		out._add(COMMANDS[index], COMMAND_ROWS[index])
		out._stop(index, COMMAND_WAYS[index])
	if later:
		out.back = RUN
		out.leaves = RUN
	return out


static func dreamt() -> Gen5PanelButtons: ## The bag, or leaving a Pokémon of the Entree Forest.
	var out := Gen5PanelButtons.new()
	for index: int in 2:
		out._add(COMMANDS[[BAG, RUN][index]], COMMAND_ROWS[[BAG, RUN][index]])
		out._stop(index, [NOWHERE, NOWHERE, 0 if index == 1 else NOWHERE, 1 if index == 0 else NOWHERE])
	return out


static func moves(more: Array[int], struggle: bool = false, shift: bool = false) -> Gen5PanelButtons: ## [param more] has which of the last buttons are there.
	var out := Gen5PanelButtons.new()
	for index: int in MOVES.size():
		out._add(STRUGGLE if struggle else MOVES[index], 0 if struggle else MOVE_ROWS[index])
	for area: Rect2i in [LEAVE, SHIFT if shift else TURNS[0], TURNS[1]]:
		out._add(area, MOVE_ROWS[out.rows.size()])
	var under: int = [BACK, TURN_LEFT, LAST_TURN][more.size()]
	for index: int in MOVES.size():
		var ways: Array = [index - 2 if index > 1 else NOWHERE, index + 2, index - 1 if index & 1 else NOWHERE, index + 1 if index & 1 == 0 else NOWHERE]
		if index > 1:
			ways[Way.DOWN] = under if index == 2 else BACK
		out._stop(index, [NOWHERE, -TURN_LEFT, NOWHERE, NOWHERE] if struggle else ways)
	out._stop(BACK, [0 if struggle else -2 if more.is_empty() else 3, NOWHERE, BACK + more.size() if not more.is_empty() else NOWHERE, NOWHERE])
	for index: int in more.size():
		var last: bool = index == more.size() - 1
		out._stop(more[index], [0 if struggle else 2, NOWHERE, NOWHERE if index == 0 else TURN_LEFT, BACK if last else TURN_RIGHT])
	for index: int in [TURN_LEFT, TURN_RIGHT]:
		out.enabled[index] = index in more
	out.back = BACK
	out.leaves = BACK
	return out


static func answers(can_cancel: bool) -> Gen5PanelButtons:
	var out := Gen5PanelButtons.new()
	for index: int in ANSWERS.size():
		out._add(ANSWERS[index], ANSWER_ROWS[index])
		out._stop(index, [index - 1 if index > 0 else NOWHERE, 1 - index if index == 0 else NOWHERE, NOWHERE, NOWHERE])
	out.back = 1 if can_cancel else NOWHERE
	return out


# --- Targets ---------------------------------------------------------------------------------------------------------

static func in_order(count: int) -> Array[int]: ## The battlers of two sides of [param count] as they are seen, foes first, each side from the left.
	var out: Array[int] = []
	for index: int in count:
		out.append((count - 1 - index) * 2 + 1)
	for index: int in count:
		out.append(index * 2)
	return out


static func reached(count: int, from: int, reach: int) -> Array[int]: ## Everyone a move that asks for no target goes to.
	var out: Array[int] = []
	for battler: int in in_order(count):
		var foe: bool = battler & 1 != 0
		var column: int = count - 1 - battler / 2 if foe else battler / 2
		var near: bool = absi(column - from / 2) < 2 and battler != from
		var is_in: bool = battler == from
		match reach:
			Reach.CHOSEN, Reach.AROUND:
				is_in = near
			Reach.OWN_CHOSEN:
				is_in = (near or is_in) and not foe
			Reach.ALLY:
				is_in = near and not foe
			Reach.FOE, Reach.FOES_AROUND:
				is_in = near and foe
			Reach.PARTY, Reach.OWN_SIDE:
				is_in = not foe
			Reach.ALL, Reach.FIELD:
				is_in = true
			Reach.FOE_SIDE:
				is_in = foe
		if is_in:
			out.append(battler)
	return out


static func targets(count: int, among: Array[int], one: bool) -> Gen5PanelButtons: ## [param among] as [method in_order] has them: [param one] of them, or all at once.
	var out := Gen5PanelButtons.new()
	var order: Array[int] = in_order(count)
	for battler: int in order.size():
		out._add(PLACES[count - 2][battler], 1 << FIRST_ROW + order.find(battler))
		out.enabled[battler] = battler in among
	out._add(LEAVE, LEAVE_ROW)
	var leave: int = order.size()
	if one:
		for index: int in among.size():
			out._stop(among[index], out._ways_from(among, index, count))
		out._stop(leave, [-2 if among.size() == 3 else -mini(1, among.size() - 1), NOWHERE, NOWHERE, NOWHERE])
	else:
		var lit: int = 0
		for battler: int in among:
			lit |= out.rows[battler]
		for battler: int in among:
			out.rows[battler] = lit
		out._stop(among[0], [NOWHERE, 1, NOWHERE, NOWHERE])
		out.stops[0].corners = out._outline(among)
		out._stop(leave, [0, NOWHERE, NOWHERE, NOWHERE])
	out.back = leave
	out.leaves = leave
	return out


func _ways_from(among: Array[int], index: int, count: int) -> Array:
	var battler: int = among[index]
	var opposite: int = among.find((count * 2 - 1) - battler)
	var before: int = index - 1 if index > 0 and among[index - 1] & 1 == battler & 1 else NOWHERE
	var after: int = index + 1 if index + 1 < among.size() and among[index + 1] & 1 == battler & 1 else NOWHERE
	if battler & 1:
		return [NOWHERE, opposite if opposite >= 0 else among.size(), before, after]
	return [opposite if opposite >= 0 else NOWHERE, among.size(), before, after]


func _outline(among: Array[int]) -> Array[Vector2i]: ## Around them all, with the corners where one row is shorter than the other.
	var foes: Array = among.filter(func(battler: int) -> bool: return battler & 1 != 0).map(func(battler: int) -> Rect2i: return areas[battler])
	var own: Array = among.filter(func(battler: int) -> bool: return battler & 1 == 0).map(func(battler: int) -> Rect2i: return areas[battler])
	var out: Array[Vector2i] = _corners(foes if own.is_empty() or not foes.is_empty() else own)
	if foes.is_empty() or own.is_empty():
		return out
	var under: Array[Vector2i] = _corners(own)
	var inner: Array[Vector2i] = [Vector2i.ONE * NOWHERE, Vector2i.ONE * NOWHERE]
	for side: int in 2:
		if under[2 + side].x == out[2 + side].x:
			out[2 + side] = under[2 + side]
		else:
			inner[side] = under[2 + side]
	if own.size() == 2 and (own[0] as Rect2i).end.x < (own[1] as Rect2i).position.x:
		inner = [Vector2i((own[1] as Rect2i).position.x, under[2].y), Vector2i((own[0] as Rect2i).end.x, under[2].y)]
	return out + inner
