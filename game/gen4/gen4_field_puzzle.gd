class_name Gen4FieldPuzzle
extends RefCounted
## What moves on one map and keeps a state of its own (`dynamic_map_features.c`, HeartGold's `unk_020648EC.c`). The
## map's init script names it, [Gen4FieldFeatures] makes the class of [constant FILES] and lets it go with the map.
## These are the questions it is asked; a mechanism answers the ones it cares about.

const FREE: int = 0 ## Answers of [method stops].
const SHUT: int = 1
const UNSAID: int = -1 ## The ground decides.

const FIRST_GAMES: String = "_dp" ## Where Diamond and Pearl have another mechanism than Platinum.
const RIDE: StringName = &"SEQ_SE_DP_ELEBETA"
const ARRIVAL: StringName = &"SEQ_SE_DP_KI_GASYAN"

const FILES: Dictionary[StringName, String] = { ## Read only on their own maps.
	&"pastoria": "res://game/gen4/gen4_field_puzzle_pastoria.gd",
	&"hearthome": "res://game/gen4/gen4_field_puzzle_hearthome.gd",
	&"hearthome_dp": "res://game/gen4/gen4_field_puzzle_hearthome_dp.gd",
	&"canalave": "res://game/gen4/gen4_field_puzzle_canalave.gd",
	&"veilstone": "res://game/gen4/gen4_field_puzzle_veilstone.gd",
	&"veilstone_dp": "res://game/gen4/gen4_field_puzzle_veilstone_dp.gd",
	&"sunyshore": "res://game/gen4/gen4_field_puzzle_sunyshore.gd",
	&"lift": "res://game/gen4/gen4_field_puzzle_lift.gd",
	&"eterna": "res://game/gen4/gen4_field_puzzle_eterna.gd",
	&"tram": "res://game/gen4/gen4_field_puzzle_tram.gd",
	&"villa": "res://game/gen4/gen4_field_puzzle_villa.gd",
	&"distortion": "res://game/gen4/gen4_field_puzzle_distortion.gd",
	&"underground": "res://game/gen4/gen4_field_puzzle_underground.gd",
	&"union": "res://game/gen4/gen4_field_puzzle_union.gd",
	&"club": "res://game/gen4/gen4_field_puzzle_club.gd",
	&"violet": "res://game/gen4/gen4_field_puzzle_johto_violet.gd",
	&"azalea": "res://game/gen4/gen4_field_puzzle_johto_azalea.gd",
	&"ecruteak": "res://game/gen4/gen4_field_puzzle_johto_ecruteak.gd",
	&"cianwood": "res://game/gen4/gen4_field_puzzle_johto_cianwood.gd",
	&"vermilion": "res://game/gen4/gen4_field_puzzle_johto_vermilion.gd",
	&"blackthorn": "res://game/gen4/gen4_field_puzzle_johto_blackthorn.gd",
	&"fuchsia": "res://game/gen4/gen4_field_puzzle_johto_fuchsia.gd",
	&"viridian": "res://game/gen4/gen4_field_puzzle_johto_viridian.gd",
	&"sinjoh": "res://game/gen4/gen4_field_puzzle_johto_sinjoh.gd",
	&"safari": "res://game/gen4/gen4_field_puzzle_johto_safari.gd",
}

var field: Gen4Field
var kept: Dictionary ## Saved with the game: numbers, texts, arrays and dictionaries of them.


## Null for a name without a class.
static func make(what: StringName, on: Gen4Field, record: Dictionary) -> Gen4FieldPuzzle:
	var first: StringName = StringName(String(what) + FIRST_GAMES)
	var name: StringName = first if on.family == &"diamond" and FILES.has(first) else what
	if not FILES.has(name):
		return null
	var out: Gen4FieldPuzzle = load(FILES[name]).new()
	out.field = on
	out.kept = record
	return out


func begin(_how: int) -> void: ## The init script's command, on a map entered anew: [member kept] is empty, the ground not laid yet.
	pass


func enter() -> void: ## The map and its people are there, just entered or read from a save: time for props and plates.
	pass


func leave() -> void: ## Another map is next.
	pass


func step() -> void: ## Every frame, once people have moved.
	pass


func stops(_x: int, _z: int, _height: int) -> int: ## The player, from walking onto a square from that height.
	return UNSAID


func jumps(_x: int, _z: int, _way: int) -> bool: ## The player leaps over that square.
	return false


func refuses(_to: Vector3i, _way: int) -> bool: ## A leap over that square, which the land allows.
	return false


func bumps(_x: int, _z: int) -> bool: ## They walk against that square, and the puzzle makes the sound itself.
	return false


func on_idle() -> bool: ## The player may act: whether something begins before they do.
	return false


func on_step() -> bool: ## They came to another square: whether something begins.
	return false


func on_way(_way: int) -> bool: ## They are about to go that way, or turn to it: whether something begins instead.
	return false


func on_push(_way: int) -> bool: ## They hold a way that is before them: whether something begins.
	return false


func way_through(_door: Vector2i, way: int) -> int: ## How the player stands behind a door they walk into.
	return way


func fought(_trainer: Gen4Object) -> bool: ## A trainer came up to the player, or was beaten: whether the puzzle says how they move from now on.
	return false


func look() -> int: ## The script for A before a square of the puzzle's.
	return Gen4FieldFeatures.NO_SCRIPT


func talks(_who: Gen4Object) -> bool: ## A before somebody of the puzzle's own.
	return false


func told(_what: StringName, _value: int) -> void: ## What a script's command changes at once.
	pass


func come_back() -> void: ## From a battle or a full screen, after the map's own script.
	pass


func work(_which: int = 0) -> void: ## What a script's command sets going: the script waits until it returns.
	await field.ticked


## Takes the player up or down on a prop, [param speed] units a frame (`FieldTask_PlatformLiftGoUp` and its like).
## [param moved] is told each height, [param there] is the time to move the plate.
func raise_player(tag: int, to: float, speed: float, noise: StringName, there: Callable, moved: Callable = Callable()) -> void:
	var body: Gen4Object = field.player.body
	var at: Vector3 = field.props.place_of(tag)
	body.flies = true
	field.sound(noise)
	while at.y != to:
		await field.ticked
		at.y = move_toward(at.y, to, speed)
		body.position.y = int(at.y) * Gen4Object.UNIT
		field.props.move(tag, at)
		if moved.is_valid():
			moved.call(at.y)
	field.put({"kind": "stop_sound", "id": noise})
	await field.ticked
	if there.is_valid():
		there.call()
	body.flies = false
	field.settle(body)
	field.sound(ARRIVAL)
	await field.ticked
