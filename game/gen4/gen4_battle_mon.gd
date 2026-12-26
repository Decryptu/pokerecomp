class_name Gen4BattleMon
extends RefCounted

## A Pokémon on the battlefield (`PokemonSprite`): where it stands, how it is stretched and turned, and
## its shadow. Move animations change the numbers below by hand, as the cartridge's do; [method settle]
## shows them.

const WHOLE: int = 0x100
const HALF: int = 40
const PLACES: Array[Vector3i] = [ ## `gEncounterCoords`: off the screen, by battler type; the last two are a contest's, where they perform.
	Vector3i(336, 112, -512), Vector3i(-80, 50, -640), Vector3i(316, 112, -512), Vector3i(-60, 50, -100), Vector3i(356, 120, 0), Vector3i(-100, 42, -640),
	Vector3i(216, 112, -512), Vector3i(80, 42, -640),
]
const ENDS: Array[int] = [64, 192, 40, 216, 80, 176, 216, 80] ## `gBattlerEncounterX`.
const SHADOW_DEPTH: int = -1000
const SHADOW_FLOOR: int = 36 ## Under the middle of a picture without an offset.
const SHADOW_SIZE := Vector2i(64, 16)
const SHADOW_FROM_END: int = -2 ## The `otherpoke` member with the three shadows, their colours after it.

var data: GameData
var stage: Gen4Stage
var type: int ## `BATTLER_TYPE_*`: 0 and 1 alone, 2 to 5 in pairs; an odd one is the foe's.
var mon: Dictionary
var actor: Gen4Actor
var shadow: Gen4Actor
var motion: Gen4PicMotion
var centre: Vector2i
var offset := Vector2i.ZERO
var stretch := Vector2i(WHOLE, WHOLE)
var pivot := Vector2i.ZERO
var turn := Vector3.ZERO ## Radians about X, Y and Z.
var lift: int = 0 ## `shadow.height`: how far above the ground it hovers.
var picture_y: int = 0 ## How much lower its picture is drawn (`LoadPokemonSpriteYOffset`).
var shadow_size: int = 0 ## None, small, medium, large.
var shadow_from := Vector2i.ZERO
var shadow_at := Vector2i.ZERO
var shadow_follows: Array[bool] = [true, true] ## Along X, and along Y.
var shadow_stretches: bool = true
var hidden: bool = false
var shadowless: bool = false ## While a move that needs it so is shown.
var _colours: PackedByteArray ## Untouched.
var _fade: Dictionary = {}


func _init(source: GameData, on: Gen4Stage, battler_type: int, look: Dictionary) -> void:
	data = source
	stage = on
	type = battler_type
	actor = stage.add(Gen4Actor.new())
	actor.depth = PLACES[type].z
	centre = Vector2i(PLACES[type].x, PLACES[type].y)
	shadow = stage.add(Gen4Actor.new())
	shadow.depth = SHADOW_DEPTH
	wear(look)
	centre.y += picture_y
	if foe():
		read_shadow()
	settle()


func foe() -> bool:
	return type & 1 != 0


func face() -> int:
	return Gen4Pics.Face.FRONT if foe() else Gen4Pics.Face.BACK


func wear(look: Dictionary) -> void: ## The picture of [param look], in place of the one it had.
	mon = look
	show_picture(Gen4Pics.picture(data, look, face()), Gen4Pics.height(data, look, face()))


func show_picture(drawn: Array, lower: int) -> void: ## Any cells with their colours, drawn so many pixels [param lower].
	_colours = (drawn[1] as PackedByteArray).slice(0, Gen4Palette.ROW * 4)
	picture_y = lower
	var palette := Gen4Palette.new(Gen4Palette.ROW)
	palette.put(_colours)
	actor.palette = palette
	actor.show_cells(drawn[0])


func colours() -> PackedByteArray: ## Of its picture, untouched by a fade.
	return _colours


func read_shadow() -> void:
	var row: Vector3i = Gen4Pics.stance(data, int(mon["species"]))
	lift = row.x
	shadow_from = Vector2i(row.y, SHADOW_FLOOR - picture_y)
	shadow_size = row.z
	shadow_at.y = PLACES[type].y + SHADOW_FLOOR
	var files: Gen4Files = data.gen4_files()
	var member: int = files.count(&"otherpoke") + SHADOW_FROM_END
	var sheet: Image = Image.create_from_data(Gen4Pics.WIDTH * 2, Gen4Pics.HEIGHT, false, Image.FORMAT_R8, Gen4Pics.pixels(data, &"otherpoke", member))
	var sources: Array[PackedByteArray] = []
	for size: int in 3:
		sources.append(sheet.get_region(Rect2i(Vector2i(0, size * SHADOW_SIZE.y), SHADOW_SIZE)).get_data())
	shadow.palette = Gen4Palette.new(Gen4Palette.ROW)
	shadow.palette.put(Nds2d.palette(files.unpacked(&"otherpoke", member + 1)), 0, Gen4Palette.ROW)
	shadow.show_cells(Gen4Cells.pictures(sources, SHADOW_SIZE.x, SHADOW_SIZE.y))


func shrink_to_feet() -> void: ## `PokemonSprite_CalcScaledYOffset`: its feet stay where they are while it grows.
	var reach: int = HALF - lift
	offset.y = reach - (reach * stretch.y >> 8)


func animate() -> void: ## `PokemonSprite_InitAnim` with `PokemonSprite_LoadAnim`: what it does as it comes out.
	settle()
	motion = Gen4PicMotion.new(data, int(mon["species"]), actor, not foe(), int(mon.get("personality", 0)) % 25, _colours)


func animating() -> bool:
	return motion != null and not motion.finished


## `PokemonSprite_StartFade`: from one mix with [param colour] to another in sixteenths, one [param every] steps.
func fade(from: int, to: int, every: int, colour: Color) -> void:
	_fade = {"now": from, "goal": to, "every": every, "wait": 0, "colour": colour}


func fading() -> bool:
	return not _fade.is_empty()


func step() -> void:
	if animating():
		motion.step()
		if motion.took_fade(): # A picture has one fade at a time, the last begun.
			_fade = {}
	if not _fade.is_empty():
		_step_fade()
	settle()


func _step_fade() -> void:
	if int(_fade["wait"]) > 0:
		_fade["wait"] -= 1
		return
	_fade["wait"] = _fade["every"]
	actor.palette.blend(0, Gen4Palette.ROW, _fade["colour"], _fade["now"], _colours)
	if int(_fade["now"]) == int(_fade["goal"]):
		_fade = {}
	else:
		_fade["now"] += signi(int(_fade["goal"]) - int(_fade["now"]))


func settle() -> void: ## What the numbers say, on the stage.
	actor.shown = not hidden
	if not animating():
		var from := Vector2(offset.x, offset.y - lift)
		actor.position = Vector2(centre + pivot) + (from - Vector2(pivot)).rotated(turn.z)
		actor.rotation = turn.z
		actor.lean = Vector2(turn.x, turn.y)
		actor.scale = Vector2(stretch) / WHOLE
	shadow.shown = shadow_size > 0 and not hidden and not shadowless
	if not shadow.shown:
		return
	if shadow_follows[0]:
		shadow_at.x = (int(actor.position.x) if animating() else centre.x + offset.x) + shadow_from.x
	if shadow_follows[1]:
		shadow_at.y = centre.y + offset.y + shadow_from.y
	shadow.play(shadow_size - 1)
	shadow.position = shadow_at
	shadow.scale = Vector2(stretch) / WHOLE if shadow_stretches else Vector2.ONE


func close() -> void:
	stage.remove(actor)
	stage.remove(shadow)
