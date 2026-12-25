class_name Gen4TransitionWild
extends Gen4TransitionEffect

## How Diamond, Pearl and Platinum go into a battle with a wild Pokémon
## (`overlay005/encounter_effect_core.c`), by the ground and by whether it is the stronger. The two of
## the legendary ones are HeartGold's too (overlay 116).

enum Kind { GRASS, STRONG_GRASS, WATER, STRONG_WATER, CAVE, STRONG_CAVE, MYTHICAL = 25, LEGENDARY = 26 }
const JOHTO_MYTHICAL: int = 34
const JOHTO_LEGENDARY: Array[int] = [35, 36]
const NEARER: Dictionary[int, float] = {Kind.LEGENDARY: -2350.0, 35: -660.0, 36: -550.0} ## How far the camera goes.
const MYTHICAL_DISTANCE: int = 0x29AEC1
const MYTHICAL_VIEWS: Array[Array] = [ ## `sLegendaryEncounterCameraParams`: the pitch, the turn, the angle seen, and the frames waited before.
	[0xD602, 0x0000, 0x5C1, 4], [0xCF02, 0xFF00, 0x601, 4], [0xE602, 0x1000, 0x691, 4], [0xD602, 0x0A00, 0x711, 3],
	[0xE102, 0xF000, 0x780, 3], [0xC602, 0x0000, 0x751, 3], [0xE002, 0xF000, 0x800, 3], [0xD602, 0x0000, 0x802, 3],
	[0xD002, 0x1000, 0x800, 3], [0xD902, 0xF500, 0x751, 3], [0xD002, 0x0A00, 0x4C1, 2], [0xE002, 0xF000, 0x3C1, 2],
	[0xD002, 0xF000, 0x650, 1], [0xE002, 0xA000, 0x241, 1], [0xE1A2, 0x0500, 0x500, 1], [0xD602, 0x0000, 0x241, 1],
]


func play(kind: int) -> void:
	await ticked
	match kind:
		Kind.GRASS, Kind.STRONG_GRASS:
			await _grass(kind == Kind.STRONG_GRASS)
		Kind.WATER, Kind.STRONG_WATER:
			await _water(kind == Kind.STRONG_WATER)
		Kind.CAVE, Kind.STRONG_CAVE:
			await _cave(kind == Kind.STRONG_CAVE)
		Kind.MYTHICAL, JOHTO_MYTHICAL:
			await _mythical()
		_:
			await _legendary(NEARER[kind])
	await ticked


func _grass(strong: bool) -> void:
	await after_flash(WHITE if strong else DARK)
	var thick: int = 2 if strong else 5
	var ajar: float = -3.0 if strong else -2.0
	slice(thick, 7, 0.0, ajar, -12.0)
	var back: Gen4Tween = pull(50.0, 30.0, 6)
	await follow([back], look_from.bind(back))
	slice(thick, 6, ajar, EDGE, 30.0)
	var close: Gen4Tween = pull(-50.0, -255.0, 6) if strong else pull(-30.0, -100.0, 6)
	await follow([close], look_from.bind(close))
	while not gone:
		await ticked


func _water(strong: bool) -> void:
	flash(WHITE if strong else DARK)
	await wait(11)
	wave(3 if strong else 2, 15 if strong else 12)
	await wait(14)
	await wipe_away(30, 8)


func _cave(strong: bool) -> void:
	await after_flash(WHITE if strong else DARK)
	await ticked
	wipe(16, 12)
	var close: Gen4Tween = pull(-800.0, -5.0, 12) if strong else pull(-400.0, -2.0, 12)
	while not gone:
		await ticked
		close.step()
		look_from(close)


func _mythical() -> void:
	_leave_white()
	await after_flash(WHITE, WHITE, 1)
	await ticked
	lens.blend(3, 15)
	for each: Array in MYTHICAL_VIEWS:
		await wait(int(each[3]) + 1)
		if view != null:
			view.camera.set_half_view(each[2] * Gen4MapViewCamera.TURN)
			view.camera.set_distance(MYTHICAL_DISTANCE / Gen4MapViewCamera.UNITS)
			view.camera.set_angles(Vector3(each[0], each[1], 0.0) * Gen4MapViewCamera.TURN)
	await ticked
	await wipe_away(0, 10, true)


func _legendary(nearer: float) -> void:
	_leave_white()
	await after_flash(WHITE, WHITE, 1)
	await ticked
	lens.blend(5, 13)
	var from: int = roundi(view.camera.half_view / Gen4MapViewCamera.TURN) if view != null else 0
	var wider: Gen4Tween = Gen4Tween.whole(from, from + 0x100, 40)
	await follow([wider], func() -> void:
		if view != null:
			view.camera.set_half_view(wider.value * Gen4MapViewCamera.TURN))
	await wait(6)
	var close: Gen4Tween = pull(nearer, 0.5, 8)
	await follow([close], look_from.bind(close))
	await ticked
	await wipe_away(0, 60, true)


func _leave_white() -> void:
	leaves = WHITE
	leaves_below = DARK if family == &"diamond" else WHITE
