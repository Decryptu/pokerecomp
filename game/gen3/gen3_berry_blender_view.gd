class_name Gen3BerryBlenderView
extends RefCounted # The Berry Blender on the screen: the machine, its turning middle, the arrows, and the berries, marks and countdown that fly over them.

const CENTER := Vector2i(120, 80)
const TEXTURE := Rect2i(56, 16, 128, 128) # The part of the middle's picture that is drawn on, about [constant CENTER].
const DISC_RADIUS: int = 56
const FAR: int = 80 # The middle's scale while it falls in, 256 once it lies in the machine.
const LANDED: int = 256
const BANK: int = 8 # The machine's palette.
const BAR_AT := Vector2i(11, 0)
const BAR_CELLS: int = 8
const BAR_TILES: Array[int] = [0xE1, 0xF1] # An empty cell's two; one more for each of eight pixels filled.
const DIGIT_TILE: int = 0x72
const DIGITS_AT: Array[Vector2i] = [Vector2i(17, 17), Vector2i(16, 17), Vector2i(14, 17), Vector2i(13, 17), Vector2i(12, 17)] # From the hundredths up.
const ARROWS_AT: Array[Vector2i] = [Vector2i(72, 32), Vector2i(168, 32), Vector2i(72, 128), Vector2i(168, 128)]
const OUTWARD: Array[Vector2i] = [Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1)]
const ARROW_FRAMES: Dictionary = {&"off": [[0, 5]], &"on": [[16, 5]], &"flash": [[48, 2], [32, 5], [48, 3], [16, 5]]} # `[tile, frames]`.
const MARKS: Dictionary = { # By [enum Gen3BerryBlender.Score].
	Gen3BerryBlender.Score.BEST: [[8, 4], [12, 4], [8, 4], [12, 4], [8, 4]],
	Gen3BerryBlender.Score.GOOD: [[0, 20]],
	Gen3BerryBlender.Score.MISS: [[4, 20]],
}
const SPARKLE: Array = [[0, 3], [1, 4], [3, 5], [1, 4], [0, 3]]
const THROWS: Array = [[Vector2i(-10, 20), 2, 1], [Vector2i(250, 20), -2, 1], [Vector2i(-10, 140), 2, -1], [Vector2i(250, 140), -2, -1]] # `sBerrySpriteData`: where from, and the speeds across and down.
const BOUNCE: int = 10
const BOUNCES: int = 3
const BERRY_CELL: int = 64 # A berry's sprite, with six tiles a side in its middle.
const COUNTDOWN: Array[int] = [32, 16, 0] # The tiles of 3, 2 and 1.
const FALLS: Dictionary = {&"number": [-16, 88, "ball_bounce_1"], &"start": [0, 92, "pin"]} # Where it falls from and stops, and the sound of that.
const STAND: int = 20
const BOTTOM: int = 176

var arrow: int = 0
var scale: int = FAR
var shake := Vector2i.ZERO
var falling: bool = false # The middle is in front of the machine, and hidden before that.
var landed: bool = false
var bar: int = 0 # Of 1000.
var rpm: int = 0
var icons: Array[Vector2i] = [] # The ranking's three marks, by where they are.
var sounds: Array[Dictionary] = []
var counted: bool = false # START has left the screen.
var _assets: Gen3Assets
var _berries: Gen3Assets
var _arrows: Array[Dictionary] = []
var _marks: Array[Dictionary] = []
var _sparkles: Array[Dictionary] = []
var _thrown: Array[Dictionary] = []
var _count: Dictionary = {}
var _disc: PackedInt32Array
var _images: Dictionary = {}


func _init(data: GameData) -> void:
	_assets = data.gen3_assets(&"berry_blender")
	_berries = data.gen3_assets(&"berry_tag")
	reset()


func reset() -> void: # `DoBerryBlending`: no berries in and every arrow off.
	arrow = 0
	scale = FAR
	shake = Vector2i.ZERO
	falling = false
	landed = false
	bar = 0
	rpm = 0
	counted = false
	icons = []
	_arrows.clear()
	_marks.clear()
	_sparkles.clear()
	_thrown.clear()
	_count = {}
	for corner: int in ARROWS_AT.size():
		_arrows.append({"kind": &"off", "age": 0})


func light(corner: int, kind: StringName) -> void: # `StartSpriteAnim` on an arrow: a [constant ARROW_FRAMES] row.
	_arrows[corner] = {"kind": kind, "age": 0}


func throw(corner: int, berry: int) -> void: # `CreateBerrySprite`: [param berry] counts from 0.
	var row: Array = THROWS[corner]
	var spin := Gen3AffineAnim.new()
	spin.anims = [Gen3AffineAnim.sequence(_assets.bytes("berry_spin_%d" % (corner & 1)))]
	_thrown.append({"berry": berry, "at": row[0], "ground": (row[0] as Vector2i).y, "bounce": BOUNCE, "up": BOUNCE, "bounces": 0, "across": row[1], "down": row[2], "spin": spin})


func strike(corner: int, score: int, random: Gen3Random) -> void: # `CreateScoreSymbolSprite` and its one or two sparkles, which rise from where the arrow points.
	_marks.append({"score": score, "at": ARROWS_AT[corner] - OUTWARD[corner] * 10, "age": 0})
	for _sparkle: int in random.next() % 2 + 1:
		var angle: int = (arrow + random.next() % 20) & 0xFF
		var way := Vector2i(16 - random.next() % 32, 0)
		way.y = 16 - random.next() % 32
		_sparkles.append({"at": CENTER + Vector2i(Gen3Trig.sine(angle + 64) / 4, Gen3Trig.sine(angle) / 4), "way": way, "age": 0})


func count_down() -> void:
	_count = {"kind": &"number", "number": 0, "y": 0, "state": 0, "wait": 0}


func step() -> void: # `AnimateSprites`.
	for lit: Dictionary in _arrows:
		lit["age"] += 1
	_thrown = _thrown.filter(_fly)
	_marks = _marks.filter(_last.bind(MARKS))
	_sparkles = _sparkles.filter(_last.bind({}))
	if not _count.is_empty():
		_fall()


func _last(sprite: Dictionary, rows: Dictionary) -> bool: # Whether a sprite is still there: its animation's frames, and the one that finds it over.
	sprite["age"] += 1
	var frames: int = 0
	for row: Array in rows.get(sprite.get("score", -1), SPARKLE):
		frames += int(row[1])
	return int(sprite["age"]) <= frames + 1


func _fly(berry: Dictionary) -> bool: # `SpriteCB_Berry`.
	berry["at"] += Vector2i(berry["across"], int(berry["down"]) - int(berry["up"]))
	berry["ground"] += berry["down"]
	berry["up"] -= 1
	if int(berry["ground"]) < (berry["at"] as Vector2i).y:
		berry["bounce"] -= 1
		berry["up"] = berry["bounce"]
		berry["bounces"] += 1
		if int(berry["bounces"]) > BOUNCES:
			return false
		sounds.append({"kind": "sound", "name": "ball_tray_exit"})
	(berry["spin"] as Gen3AffineAnim).animate()
	return true


func _fall() -> void: # `SpriteCB_CountdownNumber` and `SpriteCB_Start`: down, a stand, and out below.
	var row: Array = FALLS[_count["kind"]]
	match int(_count["state"]):
		0:
			_count["y"] += 8
			if int(_count["y"]) > int(row[1]):
				_count["y"] = row[1]
				_count["state"] = 1
				sounds.append({"kind": "sound", "name": row[2]})
		1:
			_count["wait"] += 1
			if int(_count["wait"]) > STAND:
				_count["state"] = 2
		2:
			_count["y"] += 4
			if int(_count["y"]) > BOTTOM:
				_next_count(row[0])


func _next_count(top: int) -> void:
	if _count["kind"] == &"start":
		_count = {}
		counted = true
	elif int(_count["number"]) + 1 < COUNTDOWN.size():
		_count = {"kind": &"number", "number": int(_count["number"]) + 1, "y": top, "state": 0, "wait": 0}
	else:
		_count = {"kind": &"start", "y": 0, "state": 0, "wait": 0}


func draw(canvas: Gen3Canvas) -> void: # What is under the windows.
	if landed:
		_draw_disc(canvas)
	canvas.draw_wrapped(_machine(), shake)
	if not falling or landed:
		_draw_sprites(canvas)
	else:
		_draw_sprites(canvas)
		_draw_disc(canvas)


func draw_over(canvas: Gen3Canvas) -> void: # The sprites in front of them.
	for berry: Dictionary in _thrown:
		var spin: Gen3AffineAnim = berry["spin"]
		var cell := Vector2i(BERRY_CELL, BERRY_CELL)
		canvas.draw(Gen3Trig.sampled(_berry(int(berry["berry"])), cell, spin.matrix(), Rect2i(Vector2i.ZERO, cell * 2)), (berry["at"] as Vector2i) - cell)
	for mark: Dictionary in _marks:
		var age: int = mark["age"]
		var rise: int = mini(age * 2, 12) if mark["score"] == Gen3BerryBlender.Score.BEST else age / 3
		canvas.draw(_symbol(_tile(MARKS[mark["score"]], age), mark["score"]), (mark["at"] as Vector2i) - Vector2i(8, 8 + rise))
	for score: int in icons.size():
		canvas.draw(_symbol(_tile(MARKS[score], 1), score), icons[score] - Vector2i(8, 8))


static func _tile(rows: Array, age: int) -> int: # What an animation shows on its [param age]th frame; the last row stays.
	for row: Array in rows:
		age -= int(row[1])
		if age <= 0:
			return row[0]
	return rows[-1][0]


func _draw_sprites(canvas: Gen3Canvas) -> void:
	if not _count.is_empty():
		var start: bool = _count["kind"] == &"start"
		var picture: Image = _sheet("start_tiles", "misc_palette", 0, Vector2i(8, 4)) if start else _sheet("countdown_tiles", "misc_palette", COUNTDOWN[_count["number"]], Vector2i(4, 4))
		canvas.draw(picture, Vector2i(CENTER.x, int(_count["y"]) - (20 if start else 16)) - picture.get_size() / 2)
	for corner: int in _arrows.size():
		canvas.draw(_arrow(_tile(ARROW_FRAMES[_arrows[corner]["kind"]], _arrows[corner]["age"]), corner), ARROWS_AT[corner] - Vector2i(16, 16) - shake)
	for sparkle: Dictionary in _sparkles:
		var way: Vector2i = sparkle["way"] * int(sparkle["age"]) / 8
		canvas.draw(_sheet("particle_tiles", "misc_palette", _tile(SPARKLE, sparkle["age"]), Vector2i.ONE), (sparkle["at"] as Vector2i) + way - Vector2i(4, 4))


func _draw_disc(canvas: Gen3Canvas) -> void: # `DrawBlenderCenter`: BG 2, turned and drawn back from the machine.
	if _disc.is_empty():
		var whole: Image = Gen3Canvas.tilemap8(_assets.bytes("center_tiles"), _assets.bytes("center_map"), Gen3Canvas.colors(_assets.bytes("center_palette")), Vector2i(32, 32))
		_disc = whole.get_region(TEXTURE).get_data().to_int32_array()
	var across: int = Gen3Trig.sine((arrow >> 8) + 64) * scale >> 8
	var along: int = Gen3Trig.sine(arrow >> 8) * scale >> 8
	var middle: Vector2i = CENTER - shake
	var reach: int = DISC_RADIUS * 256 / scale + 1
	var box: Rect2i = Rect2i(middle - Vector2i(reach, reach), Vector2i(reach, reach) * 2).intersection(Rect2i(Vector2i.ZERO, Gen3Canvas.SIZE))
	canvas.draw(Gen3Trig.sampled(_disc, TEXTURE.size, Vector4i(across, -along, along, across), box, middle), box.position)


func _machine() -> Image: # BG 1, with the bar and the speed written into its map.
	var filled: int = bar * BAR_CELLS * 8 / Gen3BerryBlender.FULL
	var state := Vector2i(filled, rpm)
	if _images.get("state") != state:
		var map: PackedByteArray = _assets.bytes("outer_map")
		for cell: int in BAR_CELLS:
			for row: int in 2:
				_put(map, BAR_AT + Vector2i(cell, row), BAR_TILES[row] + clampi(filled - cell * 8, 0, 8))
		var rest: int = rpm
		for at: Vector2i in DIGITS_AT:
			_put(map, at, DIGIT_TILE + rest % 10)
			rest /= 10
		_images["state"] = state
		_images["machine"] = _paint_machine(map)
	return _images["machine"]


static func _put(map: PackedByteArray, at: Vector2i, tile: int) -> void:
	map.encode_u16((at.y * 32 + at.x) * 2, tile | BANK << 12)


func _paint_machine(map: PackedByteArray) -> Image: # Only the rows the numbers are in change.
	var colors: PackedInt32Array = Gen3Canvas.colors(_assets.bytes("outer_palette"))
	var tiles: PackedByteArray = _assets.bytes("outer_tiles")
	if not _images.has("empty"):
		_images["empty"] = Gen3Canvas.tilemap(tiles, _assets.bytes("outer_map"), colors, Vector2i(32, 32), {"bank": BANK})
	var out: Image = (_images["empty"] as Image).duplicate()
	for part: Rect2i in [Rect2i(BAR_AT, Vector2i(BAR_CELLS, 2)), Rect2i(DIGITS_AT[-1], Vector2i(6, 1))]:
		var image: Image = Gen3Canvas.tilemap(tiles, map, colors, part.size, {"bank": BANK, "stride": 32, "from": part.position})
		out.blit_rect(image, Rect2i(Vector2i.ZERO, image.get_size()), part.position * 8)
	return out


func _sheet(name: String, palette: String, tile: int, cells: Vector2i) -> Image:
	var key: Array = [name, tile]
	if not _images.has(key):
		_images[key] = Gen3Canvas.tiles(_assets.bytes(name), Gen3Canvas.colors(_assets.bytes(palette)), cells.x, tile, cells.x * cells.y)
	return _images[key]


func _arrow(tile: int, corner: int) -> Image: # One picture, turned about for its corner.
	var key: Array = ["arrow", tile, corner]
	if not _images.has(key):
		var image: Image = _sheet("arrow_tiles", "arrow_palette", tile, Vector2i(4, 4)).duplicate()
		if OUTWARD[corner].x < 0:
			image.flip_x()
		if OUTWARD[corner].y < 0:
			image.flip_y()
		_images[key] = image
	return _images[key]


func _symbol(tile: int, score: int) -> Image: # The miss is drawn the other way round.
	var image: Image = _sheet("symbol_tiles", "misc_palette", tile, Vector2i(2, 2))
	return image if score != Gen3BerryBlender.Score.MISS else Gen3Canvas.flipped(image)


func _berry(number: int) -> PackedInt32Array:
	var key: Array = ["berry", number]
	if not _images.has(key):
		var canvas := Gen3Canvas.new(Gen3Canvas.CLEAR, Vector2i(BERRY_CELL, BERRY_CELL))
		canvas.draw(Gen3Canvas.tiles(_berries.bytes("picture_%d" % number), Gen3Canvas.colors(_berries.bytes("colors_%d" % number)), 6), Vector2i(8, 8))
		_images[key] = canvas.image.get_data().to_int32_array()
	return _images[key]
