class_name Gen4FieldPuzzle
extends NdsFieldPuzzle
## What moves on one map and keeps a state of its own (`dynamic_map_features.c`, HeartGold's `unk_020648EC.c`). The
## map's init script names it, [Gen4FieldFeatures] makes the class of [constant FILES] and lets it go with the map.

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


func look() -> int: ## The script for A before a square of the puzzle's.
	return Gen4FieldFeatures.NO_SCRIPT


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
