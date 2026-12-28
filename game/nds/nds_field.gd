class_name NdsField
extends RefCounted
## What the overworlds of the DS games share: rows for whoever draws them, questions that wait for an answer, and
## tasks. A page calls a field thirty times a second and does what the rows of [method take] say. While [member asking]
## is on, the last row of a kind that asks wants an [method answer].

signal ticked ## Once a frame, for whatever goes on through several.
signal passed ## Every frame, for what goes on beside scripts and tasks alike.

const AWAY: Array[String] = ["screen", "party", "bag", "naming"] ## The field is taken down for these, as for any row that says `leaves`.

var data: GameData
var state: Gen4State
var files: Gen4Files
var family: StringName
var pad := Gen4Pad.new()
var frame: int = 0
var asking: bool = false
var question: Dictionary = {} ## The row [method ask] put; empty for a script that turned [member asking] on itself.
var answered: Variant = null
var sounding: Callable ## Asked whether `&"effect"`, `&"fanfare"` or `&"cry"` still plays.
var _rows: Array[Dictionary] = []
var _tasks: int = 0
var _fade: int = 0
var _away: bool = false
var _then := Callable()


func _init(game: GameData, saved: Gen4State, of_family: StringName) -> void:
	data = game
	state = saved
	files = game.gen4_files()
	family = of_family


func take() -> Array[Dictionary]: ## The rows since the last call.
	var out: Array[Dictionary] = _rows.duplicate()
	_rows.clear()
	return out


func put(row: Dictionary) -> void:
	_rows.append(row)
	_away = _away or row.kind in AWAY or row.get("leaves", false)


## For tasks, which go on in the frame after the answer. Others give what to call with it, at once.
func ask(row: Dictionary, then: Callable = Callable()) -> Variant:
	put(row)
	question = row
	asking = true
	_then = then
	while asking and not then.is_valid():
		await ticked
	return answered


func answer(value: Variant = null) -> void: ## What the page found out, or null when it only had to finish.
	answered = value
	question = {}
	asking = false
	if _away:
		_away = false
		_come_back()
	if _then.is_valid():
		var then: Callable = _then
		_then = Callable()
		then.call(value)


func _come_back() -> void: ## The field is set up again after another screen.
	pass


func run_task(task: Callable) -> void: ## `FieldSystem_CreateTask`: starts with this frame's tasks, or the next one's.
	var keeper: Object = task.get_object() ## Machinery lives until its task ends, even one that leads out of its zone.
	_tasks += 1
	await ticked
	await task.call()
	keeper = null
	_tasks -= 1


func tasks() -> int: ## How many go on.
	return _tasks


func wait(frames: int) -> void:
	for left: int in frames:
		await ticked


func go_on(frames: int) -> void: ## As [method wait], beside whatever else runs.
	for left: int in frames:
		await passed


func sound(id: Variant) -> void:
	put({"kind": "sound", "id": id})


func sounds(kind: StringName) -> bool:
	return sounding.is_valid() and sounding.call(kind)


func start_fade(out: bool, count: int, frames: int, wipe: int, white: bool = false) -> void: ## `StartScreenFade`
	_fade = Gen4Wipe.last(wipe, count) * frames + 1
	put({"kind": "fade", "out": out, "steps": count, "frames": frames, "type": wipe, "white": white})


func fading() -> bool:
	return _fade > 0


func wait_fade() -> void:
	while fading():
		await ticked


func able_mons() -> int:
	var out: int = 0
	for mon: Dictionary in state.party:
		out += 1 if int(mon.hp) > 0 and not mon.egg else 0
	return out


func knower_of(move: int) -> int: ## `Party_HasMonWithMove`: a party slot, or -1.
	for slot: int in state.party.size():
		if not state.party[slot].egg and move in state.party[slot].moves:
			return slot
	return -1


func has_room() -> bool: ## For one more Pokémon, in the party or a box.
	return state.party.size() < Gen4State.MOST_PARTY or state.free_box() >= 0
