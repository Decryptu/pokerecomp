class_name Gen4Athlete
extends RefCounted

## One of the Pokémon of a Pokéathlon as its pictures walk, with its shadow and the ring of its team
## (`ov96_021EA854` and those after it). It is moved by the point of the ground it stands on.

const WALKING: StringName = &"a/1/4/9"
const SMALL_CELLS: Array[int] = [2, 1, 0] ## Characters, cells, sequences.
const BIG_CELLS: Array[int] = [5, 4, 3]
const SHARED: StringName = &"a/1/5/3"
const RINGS: Array[int] = [6, 5, 4]
const SHADOWS: Array[int] = [9, 8, 7]
const NUMBERS: StringName = &"a/1/7/0"
const FIRST: int = 297 ## `mmodel` member of the first Pokémon that follows.
const SMALL: int = 32
const BELOW: int = 12 ## How far in the order the rings are behind the pictures, and the shadows behind the rings.
const UNSHADED: Array[int] = [50, 51] ## Diglett and Dugtrio.
const REACH: int = 80 ## Pixels the pen can be from its middle.
enum Way { UP, DOWN, LEFT, RIGHT }
enum Pace { WALK = 0, RUN = 4, DASH = 8, REST = 12, CHEER = 16, TURN = 20, SPIN = 21, SHIVER = 22, LAND = 26 } ## The first sequence of each; those up to CHEER and the last two have one for every [enum Way].
enum Size { HIGH = 5, BODY, MARK, RING } ## Bytes of its performance member.

var mon: Dictionary
var team: int
var number: int ## Of the three.
var picture: Gen4TallSprite
var shadow: Gen4TallSprite
var ring: Gen4TallSprite
var half: int ## Of its picture's side.
var blank: int = 0 ## Rows over its head.
var sunk: int = 0 ## How far its picture reaches under the middle of its ring.
var is_high: bool ## What spins over a dazed one is put further up.
var ground := Vector2i.ZERO
var way: Way = Way.DOWN
var pace: Pace = Pace.WALK
var body: int = 0 ## Its middle's height over its feet,
var girth: int = 0 ## and its radius: the circle others touch.
var high: int = 0 ## Pixels over the ground, which leave its shadow behind.
var _files: Gen4Files
var _colours := Gen4Palette.new(Gen4Palette.ROW)
var _greys := Gen4Palette.new(Gen4Palette.ROW)


func _init(data: GameData, screens: Array[Gen4Surface], run: Gen4AthleticsRun, of_team: int, which: int, priority: int, order: int) -> void:
	_files = data.gen4_files()
	team = of_team
	number = which
	mon = run.teams[team]["mons"][number]
	var row: PackedByteArray = run.member(mon)
	is_high = row[Size.HIGH] != 0
	sunk = 2 + row[Size.RING]
	var textures: NdsTexture = NdsTexture.open(_files.member(&"mmodel", FIRST + Gen4FieldFollower.picture(data, mon)))
	var size: Vector2i = textures.size(0)
	var shape: Array[int] = SMALL_CELLS if size.x <= SMALL else BIG_CELLS
	var cells: Gen4Cells = Gen4Cells.open(_files, WALKING, shape[0], shape[1], shape[2])
	cells.pixels = PackedByteArray()
	for frame: int in textures.count():
		cells.pixels.append_array(Nds2d.image_to_tiles(Image.create_from_data(size.x, size.y, false, Image.FORMAT_R8, textures.indices(frame))))
	half = size.x / 2
	blank = _rows_over(textures.indices(0), size.x)
	picture = Gen4TallSprite.new(screens, cells, Way.DOWN, Vector2i.ZERO, priority, order)
	_colours.put(textures.colours(int(Gen4Mon.is_shiny(mon)), textures.format(0), true), 0, Gen4Palette.ROW)
	_greys.put(Gen4MoveGround.greyed(_colours.bytes))
	fade(false)
	stand(Vector2i.ZERO)


func add_ring(screens: Array[Gen4Surface], priority: int, order: int) -> void:
	ring = _shared(screens, RINGS, team, priority, order + BELOW)
	shadow = _shared(screens, SHADOWS, int(half * 2 > SMALL), priority, order + BELOW * 2)
	shadow.visible = not UNSHADED.has(int(mon["species"]))
	stand(ground)


func _shared(screens: Array[Gen4Surface], shape: Array[int], sequence: int, priority: int, order: int) -> Gen4TallSprite:
	var out := Gen4TallSprite.new(screens, Gen4Cells.open(_files, SHARED, shape[0], shape[1], shape[2]), sequence, Vector2i.ZERO, priority, order)
	var colours := Gen4Palette.new()
	colours.load(_files, SHARED, 0)
	out.dress(colours)
	return out


static func _rows_over(pixels: PackedByteArray, across: int) -> int: ## `ov96_021E9104`
	for index: int in pixels.size():
		if pixels[index] != 0:
			return index / across
	return 0


func take_girth(run: Gen4AthleticsRun, member: int) -> void: ## From the numbers of an event.
	var at: int = (run.member(mon)[Size.BODY] - 1) * 8
	var numbers: PackedByteArray = _files.member(NUMBERS, member)
	body = numbers.decode_s32(at)
	girth = numbers.decode_s32(at + 4)


func stand(at: Vector2i, up: int = 0) -> void: ## `ov96_021EAF94`, [param up] over the ground.
	ground = at
	high = up
	picture.at = Vector2i(at.x - half, at.y - up + sunk - half * 2)
	if ring != null:
		ring.at = at - Vector2i(0, up)
		shadow.at = at


func stretch(by: Vector2, over: int = 1) -> void: ## `ov96_021EB10C`: what is [param over] pixels over its picture's end stays there.
	picture.about = Vector2(half, half * 2 - over)
	picture.scale = by


func shrink(by: Vector2) -> void: ## The same about its middle.
	picture.about = Vector2(half, half + blank / 2)
	picture.scale = by


func fade(on: bool) -> void: ## Whether it is without its colours.
	picture.dress(_greys if on else _colours)


func middle() -> Vector2i: ## `ov96_021EB0A4`
	return Vector2i(ground.x, ground.y - high + sunk - half + blank / 2)


func circle() -> Vector2i: ## The middle of [member girth].
	return Vector2i(ground.x, ground.y - high + sunk - body)


func touches(other: Vector2, radius: float) -> bool:
	return Vector2(circle()).distance_to(other) <= girth + radius


func look(to_way: Way, at_pace: Pace = pace) -> void:
	way = to_way
	pace = at_pace
	var each_way: bool = pace <= Pace.CHEER or pace >= Pace.SHIVER
	picture.play(pace + (way if each_way else 0))


func restart() -> void: ## A motion that is played once, from its beginning.
	picture.play(picture.parts[0].sequence, true)


func show(on: bool) -> void:
	picture.visible = on
	if ring != null:
		ring.visible = on
		shadow.visible = on and not UNSHADED.has(int(mon["species"]))


func arrange(priority: int, order: int) -> void:
	picture.arrange(priority, order)
	if ring != null:
		ring.arrange(priority, order + BELOW)
		shadow.arrange(priority, order + BELOW * 2)


static func facing(to: Vector2i) -> Way: ## `VEC_AngleBetween`, by quarters.
	var ahead: Vector2i = Gen4Fixed.unit(to)
	if absi(ahead.x) >= absi(ahead.y):
		return Way.RIGHT if ahead.x > 0 else Way.LEFT
	return Way.DOWN if ahead.y > 0 else Way.UP


static func nearest(of: Array[Gen4Athlete], pen: Vector2i, skipped: Callable = Callable()) -> int: ## The one the pen reaches, -1 if none.
	var out: int = -1
	var least: float = REACH
	for index: int in of.size():
		var far: float = Vector2(of[index].middle()).distance_to(pen)
		if far < least and not (skipped.is_valid() and skipped.call(index)):
			least = far
			out = index
	return out
