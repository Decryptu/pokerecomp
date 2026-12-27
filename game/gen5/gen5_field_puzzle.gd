class_name Gen5FieldPuzzle
extends NdsFieldPuzzle
## The machinery of one zone (`GIMMICK_OVERLAY_INFO`): the archive `gimmick_table` names it, and it goes with the zone.
## A script command that no helper knows is asked of the function of the same name here, with its operands, and waits
## for it if it takes time: such functions wait on [signal NdsField.passed], which goes on beside scripts and tasks alike.

const FILES: Dictionary[StringName, Dictionary] = { ## By family and number, as [constant PATH] ends; read only in their own zones.
	Gen5Layout.FIRST: {
		1: &"skyarrow", 2: &"coaster", 3: &"nacrene", 4: &"striaton", 5: &"mistralton", 6: &"castelia_doors", 7: &"driftveil_mine",
		8: &"driftveil_cage", 9: &"icirrus", 10: &"opelucid", 11: &"trains", 12: &"gate", 13: &"gate", 14: &"gate", 15: &"gate", 16: &"gate",
		17: &"gate", 18: &"gate", 19: &"gate", 20: &"gate", 21: &"gate", 22: &"gate", 23: &"gate", 24: &"gate", 25: &"stones", 26: &"stones",
		27: &"stones", 28: &"statue", 29: &"lift", 30: &"gate", 31: &"updraft", 32: &"subway", 33: &"subway", 34: &"subway", 35: &"subway",
		36: &"subway", 37: &"subway", 38: &"subway", 39: &"subway", 40: &"subway", 41: &"gate", 42: &"gate", 43: &"gate", 44: &"gate",
		45: &"vehicles", 46: &"apparition", 47: &"apparition", 48: &"apparition", 51: &"subway", 52: &"liberty", 53: &"dragon_stone", 54: &"nuvema",
	},
	Gen5Layout.SECOND: {
		1: &"skyarrow", 2: &"nimbasa", 5: &"mistralton_wind", 6: &"castelia", 7: &"driftveil", 8: &"driftveil_lift", 9: &"icirrus", 10: &"dragons",
		11: &"trains", 12: &"gate", 13: &"stones", 14: &"statue", 15: &"lift", 16: &"subway", 17: &"subway", 18: &"subway", 19: &"subway",
		20: &"subway", 21: &"subway", 22: &"subway", 23: &"subway", 24: &"subway", 25: &"vehicles", 26: &"apparition", 27: &"apparition",
		28: &"apparition", 31: &"subway", 32: &"nuvema", 35: &"tower", 36: &"stadium", 37: &"virbank", 38: &"humilau", 39: &"shauntal",
		40: &"grimsley", 41: &"marshal", 42: &"caitlin", 43: &"frigate", 44: &"badges", 45: &"deck", 46: &"champion", 47: &"frigate_gates",
		48: &"coaster", 49: &"posters", 50: &"marine", 52: &"chasm", 53: &"aspertia", 54: &"humilau_sea", 55: &"ruins", 56: &"league_center",
		57: &"apparition", 58: &"dragon_stone",
	},
}
const ZONES: Dictionary[StringName, Dictionary] = { ## Those without a number.
	Gen5Layout.FIRST: {
		0: &"city", 52: &"boat", 140: &"ascent", 141: &"ascent", 142: &"ascent", 143: &"ascent", 241: &"abyss",
		279: &"forest", 424: &"city",
	},
	Gen5Layout.SECOND: {52: &"boat", 241: &"abyss", 279: &"forest", 490: &"avenue", 491: &"avenue"},
}
const FOREST: int = 279 ## The Entralink, before the nine maps of the forest.
const FOREST_END: int = 289
const ABYSS: int = 241 ## The Abyssal Ruins, under water and inside.
const ABYSS_END: int = 249
const PATH: StringName = &"gen5/gen5_field_puzzle_%s"
const TILE: float = 16.0
const KEY: String = "gimmick" ## In [member Gen5Field.memory].
const LASTING_KEY: String = "gimmicks"
const HARD: int = 0x800000 ## The kind of square of a floor that moves.
const WIPE_STEPS: int = 6
const FOG_ROWS: int = 32
const JUMP: int = 0x34 ## `ACTION_COMMAND_JUMP_1`, up.
const BUBBLE: int = 0x4B
const HALF: float = 8.0 ## Units, as scripts count heights.
const STRIP: Dictionary = {"kind": "strip", "archive": &"gimmick", "tiles": 6, "map": 7}
const STRIP_COLOURS: Array[int] = [4, 5] ## Of Black 2, and of White 2.

var field: Gen5Field
var number: int = -1
var haze: Dictionary = {} ## `{offset, slope, table, colour}`, the last two if it has them: a fog of its own, empty for the zone's.
var glow: int = -1 ## A colour that all the light turns to, once the place is seen.
var _clearing: Dictionary = {} ## `{from, to, frame, frames}`: a fog that becomes another.
var lasting: Dictionary ## As [member kept], but for the whole journey.
var things: Array[Gen5Thing] = []


static func number_of(files: Gen4Files, zone: int) -> int:
	var rows: PackedInt32Array = files.member(&"gimmick_table").to_int32_array()
	for at: int in range(0, rows.size() - 1, 2):
		if rows[at] == zone:
			return rows[at + 1]
	return -1


## Null for a zone without. What it kept is there again when a game goes on, and gone when the zone is entered anew.
static func of(on: Gen5Field, anew: bool = true) -> Gen5FieldPuzzle:
	var which: int = number_of(on.files, on.zone)
	var record: Dictionary = on.memory.get(KEY, {})
	if anew or int(record.get("zone", -1)) != on.zone:
		record = {"zone": on.zone, "kept": {}}
		on.memory[KEY] = record
	var place: int = FOREST if on.zone in range(FOREST, FOREST_END) else ABYSS if on.zone in range(ABYSS, ABYSS_END) else on.zone
	var name: StringName = FILES[on.family].get(which, ZONES[on.family].get(place, &""))
	if name.is_empty():
		return null
	var out: Gen5FieldPuzzle = Gen4Code.of(StringName(PATH % name)).new()
	out.field = on
	out.number = which
	out.kept = record.kept
	out.lasting = (on.memory.get_or_add(LASTING_KEY, {}) as Dictionary).get_or_add(str(which), {})
	return out


static func bit(record: Dictionary, name: String, index: int) -> bool: ## Whether [method set_bit] put it in [member kept] or [member lasting].
	return int(record.get(name, 0)) >> index & 1 == 1


static func set_bit(record: Dictionary, name: String, index: int, on: bool = true) -> void:
	var rest: int = int(record.get(name, 0)) & ~(1 << index)
	record[name] = rest | int(on) << index


func step() -> void:
	for thing: Gen5Thing in things:
		thing.step()
	if not _clearing.is_empty():
		_drift()


func lay(archive: StringName, index: int = 0) -> void: ## Its models, all at the origin until they are placed.
	var scene: Dictionary = Gen5Scenes.of(field.files, archive, index)
	for row: Array in scene.things:
		things.append(Gen5Thing.from(field.files, scene, row))


func build(archive: StringName, model: int, movements: Array = []) -> Gen5Thing: ## One from single files, after those there are.
	var files: Array = ([model] + movements).map(func(member: int) -> Array: return [archive, member])
	things.append(Gen5Thing.from(field.files, {"files": files}, [0, 0, 0, range(1, files.size()).map(func(file: int) -> Array: return [file, 0])]))
	return things.back()


func place(index: int, at: Vector3, shown: bool = true) -> Gen5Thing: ## In units.
	things[index].at = at
	things[index].shown = shown
	return things[index]


func table(name: StringName) -> PackedByteArray:
	return Gen5Tables.of(field.files, name)


static func spot(bytes: PackedByteArray, at: int) -> Vector3: ## A `VecFx32`, in units.
	return Vector3(bytes.decode_s32(at), bytes.decode_s32(at + 4), bytes.decode_s32(at + 8)) / Gen4Object.UNIT


static func signed(value: int) -> int: ## Scripts' numbers have 16 bits.
	return value - 0x10000 if value >= 0x8000 else value


static func over(x: int, height: int, z: int) -> Vector3: ## The middle of a square, as scripts give it.
	return Vector3(x * TILE + TILE / 2.0, height * HALF, z * TILE + TILE / 2.0)


func toss(thing: Gen5Thing, from: Vector3, to: Vector3, rise: float, frames: int) -> void: ## Up and down on straight lines, half of [param rise] high.
	for frame: int in range(1, frames + 1):
		var near: int = frame if frame < (frames + 1) / 2 else frames - frame
		thing.at = from.lerp(to, float(frame) / frames) + Vector3.UP * rise * near / frames
		await field.passed


func narrow() -> void: ## The picture to a strip between two bars, for as long as the player is here.
	field.put(STRIP.merged({"colours": STRIP_COLOURS[int(field.data.id == RomRegistry.WHITE2)]}))


func played(thing: Gen5Thing, motion: int = 0) -> void: ## Until that animation is over.
	while thing.going(motion):
		await field.passed


func darken(on: bool, slowness: int = 2) -> void: ## Both screens, until it is over (`FieldFadeTask_Create`).
	field.fade_screens(Gen5FieldFade.BLACK, 0 if on else Gen5FieldFade.FULL, Gen5FieldFade.FULL if on else 0, slowness)
	while field.fading():
		await field.passed


func come_round(thing: Gen5Thing, motion: int = 0) -> void: ## Until one that goes on and on is at its end.
	while thing.motions[motion].at < thing.motions[motion].frames - 1:
		await field.passed


func only(index: int, which: Array, loops: bool = false) -> Gen5Thing: ## Shows it with these of its animations, from their start.
	things[index].shown = true
	for motion: int in things[index].motions.size():
		things[index].motions[motion].on = false
		if motion in which:
			things[index].play(motion, loops)
	return things[index]


func wipe(out: bool) -> void: ## The upper screen alone (`GFL_WipeSet`).
	field.start_fade(out, WIPE_STEPS, 1, 0 if out else 1)
	while field.fading():
		await field.passed


static func clear_air() -> Dictionary: ## A [member haze] that is none, where the zone has one.
	var none := PackedByteArray()
	none.resize(FOG_ROWS)
	return {"offset": 0, "slope": 0, "table": none}


func body() -> Gen5Actor:
	return field.player.body


func act(action: int, who: Gen5Actor = body()) -> void: ## The player or somebody else does one of their movements to the end.
	while not who.ready():
		await field.passed
	who.order(action)
	while not who.finished():
		await field.passed
	who.drop_action()


func jump_ahead() -> void:
	await act(Gen4ObjectAction.towards(body().facing, JUMP))


## Carries whoever stands on a thing up or down, [param speed] units a frame, below 0 for down.
func carry(thing: Gen5Thing, riders: Array[Gen5Actor], to: float, speed: float) -> void:
	for rider: Gen5Actor in riders:
		rider.flies = true
	while thing.at.y != to:
		thing.at.y = move_toward(thing.at.y, to, absf(speed))
		for rider: Gen5Actor in riders:
			set_height(rider, thing.at.y)
		await field.passed
	for rider: Gen5Actor in riders:
		rider.flies = false


## The camera jumps up and down, [param by] units at first (`DriftveilGym_InitShake` and its like).
func shake(by: float, times: int) -> void:
	for turn: int in times * 2:
		field.camera.nudge.y += by
		by = -by
		await field.go_on(2)
	field.camera.nudge.y = 0.0


## The fog becomes this one (`FIELD_FOG_FADE_Init`), or the zone's own when told nothing.
func fog(frames: int, offset: int = 0, slope: int = 0) -> void:
	var own: Dictionary = Gen5ZoneWeather.fog(field.files, field.zone)
	var to: Dictionary = {"offset": offset, "slope": slope} if slope != 0 else own
	_clearing = {}
	if frames > 0:
		_clearing = {"from": own if haze.is_empty() else haze, "to": to, "frame": 0, "frames": frames}
	else:
		haze = to


func _drift() -> void:
	_clearing.frame += 1
	var part: Callable = func(name: String) -> int:
		return int(_clearing.from[name]) + (int(_clearing.to[name]) - int(_clearing.from[name])) * int(_clearing.frame) / int(_clearing.frames)
	haze = {"offset": part.call("offset"), "slope": part.call("slope")}
	if _clearing.frame == _clearing.frames:
		_clearing = {}


func hum(id: StringName, volume: int = NdsSound.NONE) -> void:
	field.put({"kind": "ambience", "id": id, "volume": volume})


func swell(id: StringName, volume: int) -> void: ## Of one that goes on.
	field.put({"kind": "ambience_volume", "id": id, "volume": volume})


func hush(id: StringName) -> void:
	field.put({"kind": "stop_ambience", "id": id})


## The voices that a song has here, by number, and with [param volume] how loud they are all to be.
func sing(song: StringName, voices: Dictionary, volume: int = NdsSound.NONE, frames: int = 0) -> void:
	for which: int in voices:
		if voices[which]:
			field.voices[which] = true
		else:
			field.voices.erase(which)
	var row: Dictionary = {"kind": "song_voices", "song": song, "on": voices}
	if volume != NdsSound.NONE:
		row.merge({"volume": volume, "frames": frames})
	field.put(row)


func set_height(who: Gen5Actor, units: float) -> void:
	who.stand_at(Vector3i(who.position.x, int(units * Gen4Object.UNIT), who.position.z), false)


static func where(who: Gen5Actor) -> Vector3: ## In units.
	return Vector3(who.position) / Gen4Object.UNIT


func who_stands(x: int, z: int) -> Gen5Actor: ## At any height.
	for who: Gen4Object in field.crowd.list:
		if who.tile.x == x and who.tile.z == z and who.id != Gen4Object.PLAYER:
			return who as Gen5Actor
	return null
